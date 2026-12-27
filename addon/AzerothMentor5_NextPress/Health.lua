-- NextPress 2.0.0 - Health watcher: suggests a defensive (emergency tier) or a heal (heal tier) when your health drops.
-- Classic Era: reads your health and picks directly.
-- Retail / Forever: health is hidden from addons, so NextPress picks the best READY defensive and heal (cooldowns are
-- readable) and lets the game decide visibility: UnitHealthPercent(player, curve) evaluates a step curve on the hidden
-- value and returns an alpha the icon accepts (SetAlpha takes hidden values). The addon never sees your health.
local ns = AzerothMentor5NS
local NP = ns.NP
local H = {}
NP.Health = H
local API, Pr = NP.API, NP.Profiles

H.mode = nil          -- "read" | "curve" | "off"
H.curveError = nil
local curves = { key = nil, e = nil, h = nil }

local pickT = { e = {}, h = {} }   -- AM-PERF: one reusable result table per tier instead of a new one every tick
-- AM-PERF: the answer only changes with cooldowns, items and combat state, so it is reused for 0.3 s (it was recomputed on every 0.1 s tick, twice)
local pcache = { e = { at = -9 }, h = { at = -9 } }
function H.Pick(tier, ctx)
  local c = pcache[tier]
  local now = GetTime()
  if now - c.at < 0.3 and now >= c.at and c.combat == ctx.combat and c.hit ~= nil then return c.hit or nil end
  local r = H.PickNow(tier, ctx)
  c.at, c.combat, c.hit = now, ctx.combat, r or false
  return r
end
function H.ResetPick() pcache.e.at, pcache.h.at = -9, -9 end
function H.PickNow(tier, ctx)
  for _, r in ipairs(Pr.Defensives()) do
    if (r.tier or "e") == tier and not r.off then
      local ok, _, item = NP.Engine.Check(r, ctx)
      if ok then
        local t = pickT[tier] or {}; pickT[tier] = t
        t.spell, t.item, t.rule, t.tier = r.spell, item, r, tier
        return t
      end
    end
  end
end

-- 5.0.392 PRO LAYER (rows live in the class data as .pro): tier "p" shows when enough enemies are on you and your health is below the pro limit,
-- tier "m" shows when your mana is out and you are in a fight. Both are checked like any other rule (cooldown, known, usable, mana reading).
local proT = { p = {}, m = {} }
local pcachePro = { p = { at = -9 }, m = { at = -9 } }
function H.PickPro(tier, ctx)
  local c = pcachePro[tier]; local now = GetTime()
  if now - c.at < 0.3 and now >= c.at and c.pack == (ctx.pack or 0) and c.hit ~= nil then return c.hit or nil end
  local hit
  local cfg = NP.db.health
  if cfg.pro ~= false and ctx.combat and (tier ~= "p" or (ctx.pack or 0) >= (tonumber(cfg.packN) or 3)) then
    local d = Pr.ClassData(); local list = d and d.pro
    if list then
      for _, r in ipairs(list) do
        if r.tier == tier and not r.off then
          local ok, _, item = NP.Engine.Check(r, ctx)
          if ok then local t = proT[tier]; t.spell, t.item, t.rule, t.tier = r.spell, item, r, tier; hit = t; break end
        end
      end
    end
  end
  c.at, c.pack, c.hit = now, ctx.pack or 0, hit or false
  return hit
end

local function makeCurve(points)
  if not (C_CurveUtil and C_CurveUtil.CreateColorCurve and CreateColor) then return nil end
  local c = C_CurveUtil.CreateColorCurve()
  if Enum and Enum.LuaCurveType and Enum.LuaCurveType.Step and c.SetType then c:SetType(Enum.LuaCurveType.Step) end
  for _, p in ipairs(points) do c:AddPoint(p[1], CreateColor(1, 1, 1, p[2])) end
  return c
end
-- e/h are percents (0-100); the curve x axis is a 0-1 fraction of max health.
local function buildCurves(e, h, haveE)
  -- 4.6.223: compared as numbers; building a text key on every tick made garbage
  if curves.ok and curves.ke == e and curves.kh == h and curves.kv == (haveE and true or false) then return true end
  local key = e .. ":" .. h .. ":" .. tostring(haveE)
  if curves.key == key then curves.ok, curves.ke, curves.kh, curves.kv = true, e, h, haveE and true or false; return true end
  local ok, err = pcall(function()
    curves.e = makeCurve({ { 0, 1 }, { e / 100, 0 } })
    if haveE then curves.h = makeCurve({ { 0, 0 }, { e / 100, 1 }, { h / 100, 0 } })
    else curves.h = makeCurve({ { 0, 1 }, { h / 100, 0 } }) end
  end)
  if not ok or not curves.e then H.curveError = tostring(err or "C_CurveUtil missing"); return false end
  curves.key = key
  curves.ok, curves.ke, curves.kh, curves.kv = true, e, h, haveE and true or false
  return true
end
local function buildPackCurve(p)
  if curves.p and curves.kp == p then return true end
  local ok = pcall(function() curves.p = makeCurve({ { 0, 1 }, { p / 100, 0 } }) end)
  if ok and curves.p then curves.kp = p; return true end
  return false
end
-- 4.6.230: the curve answer is a new color object each time; it is asked for at most 4 times a second per icon (the icon only needs to follow health that fast)
local curveAt = {}
local function curveAlpha(frame, curve)
  local now = GetTime()
  if curveAt[frame] and now - curveAt[frame] < 0.25 and now >= curveAt[frame] then return end
  curveAt[frame] = now
  local color = UnitHealthPercent("player", true, curve)
  frame:SetAlpha(select(4, color:GetRGBA()))
end

-- Called every tick by Core with the two display slots. Returns nothing; shows/hides the slots itself.
function H.Update(slotE, slotH, ctx)
  local cfg = NP.db.health
  local D = NP.Display
  if not cfg.enabled or not NP.db.display.showDef or (cfg.onlyCombat and not ctx.combat) then
    H.mode = "off"; D.HideSlot(slotE); D.HideSlot(slotH); return
  end
  local pe, ph = H.Pick("e", ctx), H.Pick("h", ctx)
  local pp, pm = H.PickPro("p", ctx), H.PickPro("m", ctx)   -- 5.0.392: too many enemies, mana out
  local packHp = tonumber(NP.db.health.packHp) or 60
  -- the healing helper already shows heals for you, so the heal tier is not repeated here
  if NP.Heal and NP.Heal.CoversSelf() then ph = nil end
  local hp = API.HealthPct("player", true)      -- only a number the game itself gives: the game's own curve below follows your health closer than 5% steps
  if hp then
    H.mode = "read"
    D.HideSlot(slotH)
    local pick = (hp < cfg.emergency and pe) or (hp < packHp and pp) or (hp < cfg.heal and ph) or nil
    if hp < cfg.emergency and not pe then pick = pp or ph end
    if not pick then pick = pm end      -- nothing to survive right now: the mana fix (a pro drinks, taps or evokes before the next pull)
    if pick then
      D.ShowSlot(slotE, pick, (pick.tier == "e" or pick.tier == "p") and "defBorder" or "healBorder"); slotE.f:SetAlpha(1)
      if cfg.sound and H.lastShown ~= (pick.spell or pick.item) then PlaySound(SOUNDKIT and SOUNDKIT.RAID_WARNING or 8959, "Master") end
      H.lastShown = pick.spell or pick.item
    else D.HideSlot(slotE); H.lastShown = nil end
    return
  end
  -- hidden health: curve path
  if not UnitHealthPercent or not buildCurves(cfg.emergency, cfg.heal, pe ~= nil) then
    H.mode = "off"
    if not H.warned then H.warned = true; NP.Bugs.Add("warning", "health", "Health is hidden and the curve API is not available: " .. tostring(H.curveError)) end
    D.HideSlot(slotE); D.HideSlot(slotH); return
  end
  H.mode = "curve"
  if pe then D.ShowSlot(slotE, pe, "defBorder"); local ok, err = pcall(curveAlpha, slotE.f, curves.e); if not ok then D.HideSlot(slotE); H.curveError = tostring(err) end
  else D.HideSlot(slotE) end
  if pp and buildPackCurve(packHp) then   -- too many enemies: the pro answer takes the second icon while your health is under the pro limit
    D.ShowSlot(slotH, pp, "defBorder"); local ok, err = pcall(curveAlpha, slotH.f, curves.p); if not ok then D.HideSlot(slotH); H.curveError = tostring(err) end
  elseif pm then D.ShowSlot(slotH, pm, "healBorder"); slotH.f:SetAlpha(1)   -- mana is out (the rule itself reads or guesses your mana)
  elseif ph then D.ShowSlot(slotH, ph, "healBorder"); local ok, err = pcall(curveAlpha, slotH.f, curves.h); if not ok then D.HideSlot(slotH); H.curveError = tostring(err) end
  else D.HideSlot(slotH) end
end
-- ---------- 5.0.724 EXACT (Dev mode only): your mana / energy / rage, your health and the target's health in a fight, in steps of 5% ----------
-- The game hides these numbers, but it does fill a status bar with them. For every step there is one invisible bar that the game fills half (value below the step) or all the way
-- (at the step or above). A small frame hangs on the bar's fill, and that frame's "my size changed" event is not hidden. Mentor empties all bars to a known half, hands the game the
-- live value a few frames later, and notes which bars moved: they form a row like a thermometer. Nothing is carried over from one reading to the next, so an error cannot build up.
-- Two control bars go with each row: one that must move every time and one that never may. A reading is thrown away when a control is wrong, when the row has a gap or when the target
-- changed on the way, so a failure means "not known" and never "empty". It runs only in a fight, and only while NextPress runs.
local X = { rows = {}, good = 0, bad = 0, why = {}, err = 0 }
NP.Sense = X
local STEP, LOW, FULL, HOLD, WAIT, EVERY = 5, 1, 2, 3, 4, .25
local gen, phase, frames, nextAt, driver, root, onUntil = 0, "idle", 0, 0, nil, nil, 0
function X.Allowed()
  if not (ns.DevMode and ns.DevMode()) or ns.Settings.Get("nextpress", "exact") == false or X.err >= 3 then return false end
  return NP.MODERN and _G.UnitHealthPercent and _G.UnitPowerPercent and _G.C_CurveUtil and _G.C_CurveUtil.CreateCurve and _G.Enum and _G.Enum.LuaCurveType and _G.Enum.LuaCurveType.Step ~= nil and true or false
end
local curve = {}
local function curveAt(p)      -- LOW under p percent, FULL from p on; 0 = always FULL, 101 = always LOW
  if curve[p] then return curve[p] end
  local c = _G.C_CurveUtil.CreateCurve(); c:SetType(_G.Enum.LuaCurveType.Step)
  if p == 0 or p == 101 then c:AddPoint(0, p == 0 and FULL or LOW); c:AddPoint(1, p == 0 and FULL or LOW)
  else c:AddPoint(0, LOW); c:AddPoint(p / 100 - .0005, LOW); c:AddPoint(p / 100, FULL) end
  curve[p] = c; return c
end
local function newBar(p)
  if not root then root = CreateFrame("Frame", nil, _G.UIParent); root:SetSize(20, 2); root:SetPoint("BOTTOMLEFT"); root:SetAlpha(0); root:EnableMouse(false) end
  local b = CreateFrame("StatusBar", nil, root); b:SetSize(20, 2); b:SetPoint("BOTTOMLEFT"); b:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8"); b:SetMinMaxValues(0, 2); b:SetValue(LOW)
  local r = { p = p, bar = b, moved = false }
  local tail = CreateFrame("Frame", nil, b); tail:SetPoint("TOPLEFT", b, "TOPLEFT"); tail:SetPoint("BOTTOMRIGHT", b:GetStatusBarTexture(), "BOTTOMRIGHT")
  tail:SetScript("OnSizeChanged", function() if phase == "wait" then r.moved = true end end)
  return r
end
local ASK = {
  power = function(c) return _G.UnitPowerPercent("player", nil, false, c) end,
  mana = function(c) return _G.UnitPowerPercent("player", 0, false, c) end,
  me = function(c) return _G.UnitHealthPercent("player", true, c) end,
  target = function(c) return _G.UnitHealthPercent("target", true, c) end,
}
local function row(k)
  local w = X.rows[k]; if w then return w end
  w = { bars = {}, cross = {} }; for p = STEP, 100, STEP do w.bars[#w.bars + 1] = newBar(p) end
  w.yes, w.no = newBar(0), newBar(101); X.rows[k] = w; return w
end
local function wanted(k)
  if k == "target" then return NP.P(_G.UnitExists, "target") == true and NP.P(_G.UnitIsDead, "target") ~= true end
  if k == "mana" then local m = NP.num(NP.P(_G.UnitPowerMax, "player", 0)); return m and m > 0 end
  if k == "power" then local t = NP.num(NP.P(_G.UnitPowerType, "player")); X.kind = t; return t == 1 or t == 3 end
  return true
end
local ORDER = { "mana", "power", "me", "target" }
local function each(w, fn) for _, b in ipairs(w.bars) do fn(b) end fn(w.yes); fn(w.no) end
local function miss(k, why) X.bad = X.bad + 1; X.why[why] = (X.why[why] or 0) + 1 end
local function read(k, w)
  if not w.yes.moved then return miss(k, "no answer") elseif w.no.moved then return miss(k, "false answer") end
  local v = 0
  for i, b in ipairs(w.bars) do if b.moved then if (i - 1) * STEP ~= v then return miss(k, "gap") end v = i * STEP end end
  -- a jump of more than two steps is believed when the next reading says about the same
  if w.v and math.abs(v - w.v) > 2 * STEP and not (w.pend and math.abs(v - w.pend) <= 2 * STEP) then w.pend = v; return miss(k, "jump, asked again") end
  w.pend = nil; X.good = X.good + 1
  local now = GetTime()
  if k == "target" then
    if w.v and v > w.v then wipe(w.cross) end      -- it was healed
    if w.v and v < w.v then w.cross[#w.cross + 1] = { now, v + STEP }; if #w.cross > 5 then table.remove(w.cross, 1) end end
  end
  w.v, w.at, w.lastV = v, now, v
end
local function step()
  frames = frames + 1
  if phase == "idle" then
    local now = GetTime(); if now < nextAt then return end
    -- after a fight it goes on slowly while you are still getting mana or health back (Life Tap and drinking between pulls), 90 seconds at most
    if API.InCombat() then X.fightAt = now; X.slow = false
    elseif now > onUntil then
      local a, b = X.rows.mana, X.rows.me; X.slow = true
      if now - (X.fightAt or 0) > 90 or ((not a or not a.use or (a.v or 0) >= 95) and (not b or (b.v or 0) >= 95)) then X.Stop(); return end
    end
    X.gen0 = gen; X.kind = nil
    for _, k in ipairs(ORDER) do local ok, y = pcall(wanted, k); local use = ok and y and true or false; if use then row(k) end; local w = X.rows[k]; if w then w.use = use; if use then each(w, function(b) b.bar:SetValue(LOW); b.moved = false end) else w.v = nil end end end
    phase, frames = "hold", 0
  elseif phase == "hold" and frames >= HOLD then
    phase, frames = "wait", 0
    for _, k in ipairs(ORDER) do local w = X.rows[k]; if w and w.use then each(w, function(b) b.bar:SetValue(ASK[k](curveAt(b.p))) end) end end
  elseif phase == "wait" and frames >= WAIT then
    phase = "idle"; nextAt = GetTime() + (X.slow and 1 or EVERY)
    for _, k in ipairs(ORDER) do local w = X.rows[k]; if w and w.use and (k ~= "target" or gen == X.gen0) then read(k, w) end end
  end
end
local function onFrame()
  local ok, e = pcall(step)
  if not ok then X.err = X.err + 1; X.last = tostring(e); phase = "idle"; nextAt = GetTime() + 2; if X.err >= 3 then X.Stop(); ns.Err("NextPress Exact", e) end end
end
function X.Start(secs)
  if not X.Allowed() then return end
  onUntil = secs and GetTime() + secs or 0
  driver = driver or CreateFrame("Frame"); if X.on then return end
  X.on = true; X.slow = false; phase, nextAt = "idle", 0; driver:SetScript("OnUpdate", onFrame)
end
function X.Stop() if X.on then X.on = false; driver:SetScript("OnUpdate", nil) end phase = "idle"; for _, w in pairs(X.rows) do w.v, w.pend = nil, nil; wipe(w.cross) end end
function X.Target() gen = gen + 1; local w = X.rows.target; if w then w.v, w.pend = nil, nil; wipe(w.cross) end end
-- the step a value is in: v means "at least v percent and less than v + 5" (100 = full); nil when there is no fresh reading
function X.Get(k) local w = X.on and X.rows[k]; if w and w.v and GetTime() - w.at < (X.slow and 2.5 or 1.2) and X.Allowed() then return w.v end return nil end
-- half a point above the step: "below 25" and "25 or less" both come out right
function X.Pct(k) local v = X.Get(k); return v and (v >= 100 and 100 or v + .5) or nil end
-- seconds until the target is dead, from how fast it falls through the steps
function X.TTD()
  local v = X.Get("target"); local w = X.rows.target; local c = w and w.cross; if not v or #c < 2 then return nil end
  local a, b = c[1], c[#c]; local dt, now = b[1] - a[1], GetTime(); if dt < .8 or a[2] <= b[2] then return nil end
  local rate = (a[2] - b[2]) / dt; local since = now - b[1]
  if since > 2 * STEP / rate then rate = STEP / since end      -- it slowed down
  return math.max(.3, b[2] / rate - since)
end
function X.Report()
  if not (ns.DevMode and ns.DevMode()) then return nil end
  local L = { ("exact: allowed %s, running %s, readings good %d, thrown away %d, errors %d%s"):format(tostring(X.Allowed()), tostring(X.on == true), X.good, X.bad, X.err, X.last and (" (" .. X.last .. ")") or "") }
  local t = {}; for k, n in pairs(X.why) do t[#t + 1] = k .. " " .. n end; if #t > 0 then L[1] = L[1] .. " | thrown away: " .. table.concat(t, ", ") end
  for _, k in ipairs(ORDER) do local w = X.rows[k]; if w then L[#L + 1] = ("  %s: now %s, last fight reading %s"):format(k, w.v and (w.v .. "%") or "not known", w.lastV and (w.lastV .. "%") or "none") end end
  local d = X.TTD(); if d then L[#L + 1] = ("  target dead in about %.0f s"):format(d) end
  return table.concat(L, "\n")
end
function X.Hook()
  ns.Ev.On("PLAYER_REGEN_DISABLED", "npsense", function() X.Start() end)
  ns.Ev.On("PLAYER_TARGET_CHANGED", "npsense", X.Target)
  if API.InCombat() then X.Start() end
end
ns.Mark("NextPress/Health")

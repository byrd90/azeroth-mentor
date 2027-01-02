-- Dies (5.0.683, part of Dot next): a green tick (done) on every mob your damage-over-time spells will finish off by themselves, so you can move on to the next one instead of wasting a cast.
-- The game hides a mob's health from addons, so Mentor never reads it: it works out how much damage your running spells still have to deal, turns that into a share of the mob's full health,
-- and hands the game a step curve (UnitHealthPercent). The game itself then shows the tick only while the mob's health is below that share. The line on the health bar is the same share, drawn.
-- The damage of a spell comes from its own description when you cast it, scaled by what the Lab measured for you where it knows the spell. It leans low: a tick means it dies.
-- 5.0.730: your Curse of the Elements on the mob counts for magic damage (the percent comes from its own text; another curse of yours takes its place).
-- Not counted: heals on the mob, procs without a cast, the faster ticks while you channel Wrack (they stop when you walk away). Nothing runs until one of your damage-over-time spells is ticking.
local ns = AzerothMentor5NS
local K = {}
ns.Dies = K
local S, A = ns.Settings, ns.Api
local CLASSES = { WARLOCK = true, PRIEST = true, HUNTER = true, DRUID = true, MAGE = true, ROGUE = true, SHAMAN = true, WARRIOR = true }
local function get(k) return S.Get("dothint", k) end
local DONE = "Interface\\RaidFrame\\ReadyCheck-Ready"
local CROSS = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_7"
local dots, marks, curves, spells = {}, {}, {}, {}      -- dots[guid][spell name] = { total, dur, tick, t0, id }
local lastCast
function K.Class() local _, t = A.Safe(_G.UnitClass, "player"); return type(t) == "string" and t or nil end
function K.Applies() return CLASSES[K.Class() or ""] == true end

-- ---------- what a spell deals over time ----------
function K.Parse(d)      -- "... 324 Shadow damage over 18 sec" -> { total, dur, tick }
  if type(d) ~= "string" then return nil end
  local t = d:lower():gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("(%d),(%d)", "%1%2")
  if t:find("channel", 1, true) then return nil end
  local total, dur = t:match("(%d+)%s+[%a ]-damage over (%d+%.?%d*) sec"); local ev = t:match("every (%d+%.?%d*) sec")
  if not total then
    local per, e, d2 = t:match("(%d+)%s+[%a ]-damage every (%d+%.?%d*) sec[%a%.]* for (%d+%.?%d*) sec")
    if per then total, dur, ev = tonumber(per) * math.floor(tonumber(d2) / tonumber(e)), d2, e end
  end
  total, dur = tonumber(total), tonumber(dur); if not (total and dur) or total <= 0 or dur < 3 or dur > 60 then return nil end
  ev = tonumber(ev); if not ev or ev <= 0 or ev > dur then ev = 3; if dur % 3 ~= 0 then ev = 2 end end
  local magic = false; for _, s in ipairs({ "shadow", "fire", "nature", "frost", "arcane", "holy" }) do if t:find(s .. " damage", 1, true) then magic = true end end
  return { total = total, dur = dur, tick = ev, magic = magic }
end
-- a curse that raises the magic damage a mob takes: 1.08 for "... increasing Magic damage taken by 8%"; nil for any other text
function K.CurseMult(d)
  if type(d) ~= "string" then return nil end
  local p = tonumber((d:lower():match("magic damage taken by (%d+)%%"))); return p and p > 0 and p <= 30 and 1 + p / 100 or nil
end
local curse = {}      -- [guid] = { mult, till }
-- finishing moves list a line per combo point; those are left out (the points spent are not known afterwards)
local CHANNEL = { ["Drain Life"] = 1, ["Drain Soul"] = 1, ["Mind Flay"] = 1, ["Rain of Fire"] = 1, ["Blizzard"] = 1, ["Hellfire"] = 1, ["Hurricane"] = 1, ["Volley"] = 1, ["Arcane Missiles"] = 1, ["Consecration"] = 1, ["Flamestrike"] = 1 }
local function spellOf(id)
  local s = spells[id]; if s ~= nil then return s or nil end
  local nm = A.SpellName(id); if not nm then return nil end
  if CHANNEL[nm] then spells[id] = false; return nil end
  local d = _G.C_Spell and _G.C_Spell.GetSpellDescription and A.Safe(_G.C_Spell.GetSpellDescription, id)
  if type(d) ~= "string" or A.IsSecret(d) or d == "" then return nil end
  if d:find("[Ff]inishing move") then spells[id] = false; return nil end
  local x = K.Parse(d); if not x then spells[id] = false; return nil end
  x.name, x.id, x.from = nm, id, "text"
  local F = ns.LabFacts; local ok, f = false, nil; if F and F.Spell then ok, f = pcall(F.Spell, nm) end      -- only when the Lab is already loaded; never loaded for this
  if ok and type(f) == "table" and f.id == id and f.dot and (tonumber(f.dot.total) or 0) > x.total and f.dot.total < x.total * 2.5 then x.total, x.from = f.dot.total, "your fights" end
  spells[id] = x; return x
end
local function guidOf(u) local g = A.Safe(_G.UnitGUID, u); return type(g) == "string" and not A.IsSecret(g) and g or nil end
function K.Left(g)      -- damage still to come on that mob
  local now, sum = A.Now(), 0
  local c = curse[g]; if c and now >= c.till then curse[g] = nil; c = nil end
  for nm, e in pairs(dots[g] or {}) do
    local gone = now - e.t0
    if gone >= e.dur then dots[g][nm] = nil else sum = sum + e.total * ((c and e.magic) and c.mult or 1) * (math.floor(e.dur / e.tick + .01) - math.floor(gone / e.tick + .1)) / math.max(1, math.floor(e.dur / e.tick + .01)) end
  end
  if dots[g] and next(dots[g]) == nil then dots[g] = nil end
  return sum
end

-- ---------- the marks ----------
local function curveFor(pct)      -- 1 below pct % of health, 0 above
  local c = curves[pct]; if c then return c end
  c = C_CurveUtil.CreateColorCurve(); if _G.Enum and Enum.LuaCurveType and Enum.LuaCurveType.Step and c.SetType then c:SetType(Enum.LuaCurveType.Step) end
  c:AddPoint(0, CreateColor(1, 1, 1, 1)); c:AddPoint(pct / 100, CreateColor(1, 1, 1, 0)); curves[pct] = c; return c
end
local function setBelow(f, unit, pct)
  if _G.UnitHealthPercent and _G.C_CurveUtil and C_CurveUtil.CreateColorCurve then return (pcall(function() f:SetAlpha(select(4, _G.UnitHealthPercent(unit, true, curveFor(pct)):GetRGBA())) end)) end
  local h, x = A.Num(A.Safe(_G.UnitHealth, unit)), A.Num(A.Safe(_G.UnitHealthMax, unit)); f:SetAlpha(h and x and x > 0 and h / x * 100 < pct and 1 or 0); return true
end
local function barIn(f, depth)      -- the health bar inside a nameplate or target frame, whichever addon drew it: its widest, tallest visible status bar
  local best, bs
  local function look(x, d)
    if d > 4 or not x or not x.GetChildren then return end
    for _, c in ipairs({ x:GetChildren() }) do
      local ok = pcall(function()
        if c.IsForbidden and c:IsForbidden() then return end
        if not A.Yes(c.IsShown, c) then return end
        if c.GetObjectType and c:GetObjectType() == "StatusBar" then local w, h = A.Num(A.Safe(c.GetWidth, c)), A.Num(A.Safe(c.GetHeight, c)); local s = w and h and w > 30 and w * h or 0; if s > (bs or 0) then best, bs = c, s end end
        look(c, d + 1)
      end)
      if not ok then return end
    end
  end
  look(f, 1); return best
end
local function targetFrame() for _, n in ipairs({ "EllesmereUIUnitFrames_Target", "ElvUF_Target", "SUFUnittarget", "TargetFrame" }) do local f = _G[n]; if type(f) == "table" and f.IsShown and A.Yes(f.IsShown, f) then return f end end end
local function mark(host)
  local m = marks[host]
  if not m then
    m = CreateFrame("Frame", nil, host); m:SetSize(20, 20); m:EnableMouse(false); m.sk = CreateFrame("Frame", nil, m); m.sk:SetAllPoints(); m.sk:EnableMouse(false)
    m.t = m.sk:CreateTexture(nil, "OVERLAY"); m.t:SetAllPoints()
    m.fs = m:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall"); m.fs:SetTextColor(1, .55, .35)
    m.band = CreateFrame("Frame", nil, m); m.band:EnableMouse(false); m.band.t = m.band:CreateTexture(nil, "OVERLAY"); m.band.t:SetAllPoints(); m.band.t:SetColorTexture(1, 1, 1, 0)
    m.band.e = m.band:CreateTexture(nil, "OVERLAY", nil, 1); m.band.e:SetPoint("TOPRIGHT", 1, 3); m.band.e:SetPoint("BOTTOMRIGHT", 1, -3); m.band.e:SetWidth(2); m.band.e:SetColorTexture(1, 1, 1, .95)      -- 5.0.698: one thin line that sticks out of the bar
    marks[host] = m
  end
  return m
end
local function paint(host, unit, left, isFrame)
  local m = mark(host); local mx = A.Num(A.Safe(_G.UnitHealthMax, unit)); m.used = true
  local pct = mx and mx > 0 and math.floor(left / mx * 100) or 0
  if pct < 1 then m:Hide(); return end
  pct = math.min(pct, 100)
  local size = tonumber(get("dieSize")) or 22; m:SetSize(size, size); m:ClearAllPoints()
  local now = A.Now(); if not m.barAt or now - m.barAt > 4 then m.barAt = now; m.bar = nil end
  m.bar = not isFrame and ns.Loaded.world and ns.PlateStyle and ns.PlateStyle.BarOf(host) or m.bar or barIn(host, 1)
  local at = m.bar or host; local side = get("dieSide")
  if side == "right" then m:SetPoint("LEFT", at, "RIGHT", 3, 0) elseif side == "top" then m:SetPoint("BOTTOM", at, "TOP", 0, isFrame and 2 or 12) else m:SetPoint("RIGHT", at, "LEFT", -3, 0) end
  m.t:SetTexture(get("dieIcon") == "cross" and CROSS or get("dieIcon") == "coin" and "Interface\\Icons\\INV_Misc_Coin_01" or DONE)
  m:SetFrameLevel(math.min(9000, (A.Num(A.Safe(at.GetFrameLevel, at)) or 1) + 5)); m:Show()
  if get("dieSkull") ~= false then m.sk:Show(); setBelow(m.sk, unit, pct) else m.sk:Hide() end
  m.fs:ClearAllPoints(); m.fs:SetPoint("TOP", m, "BOTTOM", 0, -1); m.fs:SetText(get("dieText") and ("%d"):format(left) or "")
  local bw = m.bar and A.Num(A.Safe(m.bar.GetWidth, m.bar))
  if get("dieBand") ~= false and bw and bw > 10 then m.band:ClearAllPoints(); m.band:SetPoint("TOPLEFT", m.bar, "TOPLEFT"); m.band:SetPoint("BOTTOMLEFT", m.bar, "BOTTOMLEFT"); m.band:SetWidth(math.max(2, bw * pct / 100)); m.band:Show() else m.band:Hide() end
end
local function hideAll() for _, m in pairs(marks) do m:Hide() end end
local running = false
function K.Update()
  for _, m in pairs(marks) do m.used = false end
  local any = false
  for g in pairs(dots) do if K.Left(g) > 0 then any = true end end
  if any then
    local P = _G.C_NamePlate; local list = P and P.GetNamePlates and A.Safe(P.GetNamePlates)
    if type(list) == "table" and get("diePlates") ~= false then for i = 1, 60 do local p = list[i]; if type(p) ~= "table" then break end
      local u = p.namePlateUnitToken or (p.UnitFrame and p.UnitFrame.unit); local g = type(u) == "string" and guidOf(u)
      if g and dots[g] and not A.Yes(_G.UnitIsDead, u) then local left = K.Left(g); if left > 0 then pcall(paint, p, u, left) end end
    end end
    local tf = get("dieFrame") ~= false and targetFrame(); local g = tf and guidOf("target")
    if g and dots[g] and not A.Yes(_G.UnitIsDead, "target") then local left = K.Left(g); if left > 0 then pcall(paint, tf, "target", left, true) end end
  end
  for _, m in pairs(marks) do if not m.used then m:Hide() end end
  if not any then running = false; ns.Sched.Stop("dies") end
end
local function start() if not running then running = true; ns.Sched.Every("dies", .25, K.Update) end K.Update() end
local function onCast(_, unit, _, id)
  if type(id) ~= "number" or A.IsSecret(id) then return end
  local nm = A.SpellName(id)
  if type(nm) == "string" and nm:find("^Curse of ") then      -- one curse of yours per mob: the new one takes the place of the old one
    local g = guidOf("target")
    if g then
      lastCast = { g = g, curse = true, old = curse[g], t = A.Now() }
      local d = _G.C_Spell and _G.C_Spell.GetSpellDescription and A.Safe(_G.C_Spell.GetSpellDescription, id); local m = not A.IsSecret(d) and K.CurseMult(d) or nil
      curse[g] = m and { mult = m, till = A.Now() + 300 } or nil
      if m then if dots[g] then start() end return end
    end
  end
  local x = spellOf(id); if not x then return end
  local g = guidOf("target"); if not g or not A.Yes(_G.UnitCanAttack, "player", "target") then return end
  dots[g] = dots[g] or {}
  local was = lastCast and lastCast.curse and lastCast.g == g and A.Now() - lastCast.t < .1 and lastCast or nil
  lastCast = { g = g, name = x.name, old = dots[g][x.name], t = A.Now(), was = was }
  dots[g][x.name] = { total = x.total, dur = x.dur, tick = x.tick, t0 = A.Now(), id = id, magic = x.magic and x.from == "text" }      -- measured damage may already hold the curse
  start()
end
local FAIL = { MISS = true, RESIST = true, IMMUNE = true, DODGE = true, PARRY = true, EVADE = true, DEFLECT = true }
local function onCombat(_, unit, action)      -- your cast did not land: put back what was there before
  if unit ~= "target" or A.IsSecret(action) or not FAIL[action] or not lastCast or A.Now() - lastCast.t > 1 then return end
  if guidOf("target") ~= lastCast.g then return end
  if lastCast.curse then curse[lastCast.g] = lastCast.old; lastCast = nil; return end
  if lastCast.was then curse[lastCast.g] = lastCast.was.old end
  if dots[lastCast.g] then dots[lastCast.g][lastCast.name] = lastCast.old end; lastCast = nil
end
local on = false
function K.Apply()
  local want = ns.Modules.IsOn("dothint") and K.Applies() and get("dies") ~= false
  if want and not on then
    on = true; ns.Ev.OnUnit("UNIT_SPELLCAST_SUCCEEDED", "player", "dies", onCast); ns.Ev.OnUnit("UNIT_COMBAT", "target", "dies", onCombat)
    ns.Ev.On("SPELLS_CHANGED", "dies", function() spells = {} end); ns.Ev.On("PLAYER_ENTERING_WORLD", "dies", function() dots = {}; curse = {}; hideAll() end)
  elseif not want and on then
    on = false; for _, e in ipairs({ "UNIT_SPELLCAST_SUCCEEDED", "UNIT_COMBAT", "SPELLS_CHANGED", "PLAYER_ENTERING_WORLD" }) do ns.Ev.Off(e, "dies") end
    ns.Sched.Stop("dies"); running = false; dots = {}; hideAll()
  elseif on then K.Update() end
end
function K.Test(g, list) dots[g] = list; start() end      -- for the test harness
function K.Report()
  local L = { ("Dies: on %s, listening %s, class %s, curves %s"):format(tostring(get("dies") ~= false), tostring(on), tostring(K.Class()), tostring(_G.UnitHealthPercent ~= nil and _G.C_CurveUtil ~= nil)) }
  local mx = A.Safe(_G.UnitHealthMax, "target"); L[#L + 1] = "target's full health readable: " .. (mx == nil and "no target" or A.IsSecret(mx) and "no (hidden here, so no tick)" or tostring(mx)) .. ", id readable: " .. tostring(guidOf("target") ~= nil) .. ", target frame: " .. tostring((targetFrame() or {}).GetName and targetFrame():GetName() or "none")
  for id, s in pairs(spells) do if s then L[#L + 1] = ("  %s (%d): %d over %s sec, tick %s, from %s"):format(s.name, id, s.total, tostring(s.dur), tostring(s.tick), s.from) end end
  local n = 0; for g in pairs(dots) do n = n + 1; L[#L + 1] = ("  running on %s: %d damage left%s"):format(g:match("%-(%d+)%-%x+$") or "?", K.Left(g), curse[g] and (", curse x%.2f"):format(curse[g].mult) or "") end
  if n == 0 then L[#L + 1] = "  nothing running. Put a damage-over-time spell on a mob, then run this again." end
  return table.concat(L, "\n")
end
ns.Mark("Helpers/Dies")

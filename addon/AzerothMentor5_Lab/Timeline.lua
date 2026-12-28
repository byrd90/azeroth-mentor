-- Lab Timeline (5.0): capture v2 and the audit.
--  Capture: every fight the lab sees gets a compact cast timeline (cast start, cast done, failed, interrupted) and the real times your own debuffs
--  landed, were refreshed and faded on the target. It runs only while a fight is on (events are registered at the pull and released at the end),
--  so it costs nothing when idle. The timeline is stored with the fight's damage per spell (ns.db.dmgLab.tl, the newest 60 fights).
--  Calibration: what your own casts measured (damage per cast with its error range, real cast times, how long a debuff really lasted).
--  Audit: each fight played against what was possible: standing still, interrupted casts, debuffs left to run out, debuffs refreshed too early,
--  cooldowns used late. Every loss is an estimate in damage: seconds lost times the damage per second that fight was making.
local ns = AzerothMentor5NS.L4
local T = {}
ns.LabTimeline = T

local MAXTL, MAXEV = 60, 220
local SKIP = { Attack = true, ["Auto Shot"] = true }
local function DL() return ns.DamageLab end
local function now() return (_G.GetTime and _G.GetTime()) or 0 end
local function num(v) if type(v) == "number" and not (_G.issecretvalue and _G.issecretvalue(v)) then return v end return nil end
local function spellName(id)
  id = num(id); if not id then return nil end
  if _G.C_Spell and _G.C_Spell.GetSpellInfo then local ok, i = pcall(_G.C_Spell.GetSpellInfo, id); if ok and type(i) == "table" and type(i.name) == "string" then return i.name end end
  if AzerothMentor5NS.Api.Old.GetSpellInfo then local ok, n = pcall(AzerothMentor5NS.Api.Old.GetSpellInfo, id); if ok and type(n) == "string" then return n end end
  return nil
end
local function facts(name)
  local F = ns.LabFacts
  if not (F and F.Spell) then return nil end
  local ok, f = pcall(F.Spell, name)
  if ok and type(f) == "table" then return f end
  return nil
end

-- ---------------------------------------------------------------------------------------------------------------------
-- capture
-- ---------------------------------------------------------------------------------------------------------------------
local act, frame

local function idx(name)
  local i = act.ix[name]
  if not i then i = #act.n + 1; act.n[i] = name; act.ix[name] = i end
  return i
end
local function ev(kind, name, extra)
  if not act or #act.e >= MAXEV then return end
  act.e[#act.e + 1] = ("%d %d %s%s"):format(math.floor((now() - act.t0) * 10 + .5), idx(name), kind, extra or "")
end

-- is my debuff on the target? returns present (true/false), when it ends. nil = the game would not say
local function auraOf(name)
  local C = _G.C_UnitAuras
  if C and C.GetAuraDataBySpellName then
    local ok, d = pcall(C.GetAuraDataBySpellName, "target", name, "HARMFUL|PLAYER")
    if not ok then return nil end
    if type(d) == "table" then return true, num(d.expirationTime) or 0 end
    return false
  end
  if _G.AuraUtil and _G.AuraUtil.FindAuraByName then
    local ok, n, _, _, _, _, exp = pcall(_G.AuraUtil.FindAuraByName, name, "target", "HARMFUL|PLAYER")
    if not ok then return nil end
    if n then return true, num(exp) or 0 end
    return false
  end
  return nil
end

local function sampleAuras(quiet)
  if not act then return end
  for name in pairs(act.track) do
    local p, exp = auraOf(name)
    if p ~= nil then
      local prev = act.au[name]
      if quiet then act.au[name] = p and exp or false
      else
        if p then
          if not prev then ev("+", name)
          elseif exp > prev + 0.5 then ev("r", name, tostring(math.max(0, math.floor((prev - now()) * 10 + .5)))) end
          act.au[name] = exp
        elseif prev then ev("-", name); act.au[name] = false end
      end
    end
  end
end

local function onEvent(_, e, a1, _, spellID)
  if not act then return end
  if e == "UNIT_AURA" then sampleAuras(false); return end
  if e == "PLAYER_TARGET_CHANGED" then
    ev("T", "(target)")
    for name in pairs(act.track) do act.au[name] = nil end
    sampleAuras(true)
    return
  end
  local nm = spellName(spellID)
  if not nm or SKIP[nm] then return end
  if e == "UNIT_SPELLCAST_START" then ev("b", nm)
  elseif e == "UNIT_SPELLCAST_SUCCEEDED" then
    ev("s", nm)
    if not act.track[nm] then
      local f = facts(nm)
      if f and f.dot then act.track[nm] = true; act.au[nm] = false end
    end
  elseif e == "UNIT_SPELLCAST_FAILED" then ev("f", nm)
  elseif e == "UNIT_SPELLCAST_INTERRUPTED" then ev("i", nm) end
end
T.Feed = onEvent   -- the smoke test feeds it fake events

local function register(on)
  if not frame then
    if not (_G.CreateFrame and on) then return end
    frame = _G.CreateFrame("Frame"); frame:SetScript("OnEvent", ns.Prof and ns.Prof("LabTimeline:OnEvent", onEvent, true) or onEvent)
  end
  if on then
    for _, e in ipairs({ "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_SUCCEEDED", "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_INTERRUPTED" }) do pcall(frame.RegisterUnitEvent, frame, e, "player") end
    pcall(frame.RegisterUnitEvent, frame, "UNIT_AURA", "target")
    pcall(frame.RegisterEvent, frame, "PLAYER_TARGET_CHANGED")
  else pcall(frame.UnregisterAllEvents, frame) end
end

function T.Begin(cur)
  if not cur then return end
  act = { t0 = now(), n = {}, ix = {}, e = {}, track = {}, au = {}, cur = cur }
  register(true)
end
function T.End(cur)
  if not act then return end
  register(false)
  if cur and #act.e > 0 then cur.tl = { n = act.n, e = table.concat(act.e, ";") } end
  act = nil
end

-- called when the fight's damage is known: keeps the timeline with the damage per spell
function T.Store(cur)
  local d = DL(); local L = d and d.Store and d.Store()
  if not (L and cur and type(cur.tl) == "table" and cur.tl.e and cur.tl.e ~= "") then return end
  L.tl = L.tl or {}
  local sp = {}
  for nm, amt in pairs(cur.dmg and cur.dmg.spells or {}) do if type(nm) == "string" and type(amt) == "number" then sp[nm] = math.floor(amt + .5) end end
  local lv; if d.LevelDiff then local ok, v = pcall(d.LevelDiff, cur); if ok then lv = v end end
  L.tl[#L.tl + 1] = { dur = cur.dmg and cur.dmg.dur or cur.dur, done = cur.dmg and cur.dmg.done, lv = lv, pk = cur.pk, gp = cur.gp, arm = cur.arm, n = cur.tl.n, e = cur.tl.e, sp = sp, dummy = cur.dummy or nil }
  while #L.tl > MAXTL do table.remove(L.tl, 1) end
end

-- ---------------------------------------------------------------------------------------------------------------------
-- reading a stored timeline
-- ---------------------------------------------------------------------------------------------------------------------
local function parse(row)
  local out, names = {}, row.n or {}
  for part in tostring(row.e or ""):gmatch("[^;]+") do
    local t, i, k, x = part:match("^(%d+) (%d+) (%a)(%d*)$")
    if t then out[#out + 1] = { t = tonumber(t) / 10, n = names[tonumber(i)] or "?", k = k, x = tonumber(x) } end
  end
  return out
end

-- the global cooldown as the fights show it: the quickest start-to-start gap after an instant spell (kept between 1 and 2.5 seconds)
local function observedGcd(rows)
  local gaps = {}
  for _, row in ipairs(rows) do
    local last
    for _, e in ipairs(parse(row)) do
      if e.k == "b" or e.k == "s" then
        if last and e.t - last.t > 0.3 and e.t - last.t < 3 then gaps[#gaps + 1] = e.t - last.t end
        last = (e.k == "s") and e or nil
      end
    end
  end
  if #gaps < 8 then return 1.5 end
  table.sort(gaps)
  return math.max(1, math.min(2.5, gaps[math.max(1, math.floor(#gaps * .08))]))
end

-- one fight against what was possible
local function auditFight(row, G, wand, F, caster)
  local evs = parse(row)
  local r = { idle = 0, idleN = 0, pause = 0, intr = 0, intrN = 0, press = 0, early = {}, earlyN = {}, down = {}, downN = {}, cdLate = {}, casts = {}, castTime = {}, dotSeen = {}, nc = 0 }
  local lastB, casts = {}, {}
  for _, e in ipairs(evs) do
    if e.k == "b" then lastB[e.n] = e.t
    elseif e.k == "s" then
      local b = lastB[e.n]; lastB[e.n] = nil
      e.b = b or e.t
      casts[#casts + 1] = { n = e.n, b = e.b, s = e.t, inst = (b == nil) }
      r.casts[e.n] = (r.casts[e.n] or 0) + 1; r.nc = r.nc + 1
      if b then local c = r.castTime[e.n] or { 0, 0 }; c[1] = c[1] + (e.t - b); c[2] = c[2] + 1; r.castTime[e.n] = c end
    elseif e.k == "i" then
      local b = lastB[e.n]
      if b then r.intr = r.intr + (e.t - b); r.intrN = r.intrN + 1; lastB[e.n] = nil end
    elseif e.k == "f" then r.press = r.press + 1 end
  end
  for k = 1, #casts - 1 do
    local c, nx = casts[k], casts[k + 1]
    if c.n ~= wand and nx.n ~= wand then
      local ready = math.max(c.s, c.b + G)
      local gap = nx.b - ready
      if gap > 6 then r.pause = r.pause + gap
      elseif gap > (caster and 1.6 or 0.45) then r.idle = r.idle + (gap - (caster and 1.2 or 0.2)); r.idleN = r.idleN + 1 end   -- a caster waits for damage-over-time ticks, mana and the cast bar: the first 1.2 s of a pause is normal and not counted
    end
  end
  -- debuffs: a fade followed by a late recast is time without it; a refresh with time left is time thrown away
  local fade, up = {}, {}
  for _, e in ipairs(evs) do
    if e.k == "T" then fade, up = {}, {}
    elseif e.k == "+" then fade[e.n] = nil; up[e.n] = e.t; r.dotSeen[e.n] = true
    elseif e.k == "-" then
      fade[e.n] = e.t
      if up[e.n] then r.life = r.life or {}; r.life[e.n] = math.max(r.life[e.n] or 0, e.t - up[e.n]); up[e.n] = nil end
    elseif e.k == "r" then
      up[e.n] = nil; r.dotSeen[e.n] = true
      local left = (e.x or 0) / 10
      if left > 1.5 then r.early[e.n] = (r.early[e.n] or 0) + left; r.earlyN[e.n] = (r.earlyN[e.n] or 0) + 1 end
    elseif e.k == "s" then
      local ft = fade[e.n]
      if ft then
        local d = (e.b or e.t) - ft
        if d > 0.4 then r.down[e.n] = (r.down[e.n] or 0) + math.min(d, 20); r.downN[e.n] = (r.downN[e.n] or 0) + 1 end
        fade[e.n] = nil
      end
    end
  end
  -- cooldowns: how long a spell sat ready before the next cast
  local prev = {}
  for _, c in ipairs(casts) do
    local f = F(c.n); local cd = f and f.cd or 0
    if cd >= 5 then
      local p = prev[c.n]
      if p then local delay = c.b - (p + cd); if delay > 1.5 and delay < 40 then r.cdLate[c.n] = (r.cdLate[c.n] or 0) + math.min(delay, 30) end end
      prev[c.n] = c.s
    end
  end
  return r
end

-- ---------------------------------------------------------------------------------------------------------------------
-- calibration (step 2): what your own casts measured, with how sure the number is
-- ---------------------------------------------------------------------------------------------------------------------
function T.Calibration()
  local L = ns.db and ns.db.dmgLab; local F = ns.LabFacts
  local out = {}
  if not (L and F and F.BuildKey2) then return out end
  local bk = L.facts and L.facts[F.BuildKey2()]
  local rows = L.tl or {}
  local obsCast, life = {}, {}
  for _, row in ipairs(rows) do
    local a = auditFight(row, 1.5, nil, function() return nil end)
    for nm, c in pairs(a.castTime) do local o = obsCast[nm] or { 0, 0 }; o[1] = o[1] + c[1]; o[2] = o[2] + c[2]; obsCast[nm] = o end
    for nm, v in pairs(a.life or {}) do life[nm] = math.max(life[nm] or 0, v) end
  end
  for nm, f in pairs(bk or {}) do
    if type(f) == "table" and (f.n or 0) >= 3 then
      local mean = f.sx / f.n
      local var = math.max(0, f.sxx / f.n - mean * mean) * f.n / math.max(f.n - 1, 1)
      local sd = math.sqrt(var); local se = sd / math.sqrt(f.n)
      local rel = mean > 0 and se / mean or 1
      local need = mean > 0 and math.max(0, math.ceil((1.96 * sd / (0.05 * mean)) ^ 2 - f.n)) or 0
      local sf = facts(nm)
      local oc = obsCast[nm]
      out[#out + 1] = { name = nm, mean = mean, sd = sd, se = se, rel = rel, n = f.n, need = need,
        cast = oc and oc[2] > 0 and oc[1] / oc[2] or nil, castBook = sf and sf.cast or nil,
        dotSeen = life[nm], dotBook = sf and sf.dot and sf.dot.dur or nil }
    end
  end
  table.sort(out, function(a, b) if a.n ~= b.n then return a.n > b.n end return a.name < b.name end)
  return out
end

-- ---------------------------------------------------------------------------------------------------------------------
-- audit (step 3)
-- ---------------------------------------------------------------------------------------------------------------------
function T.AuditData()
  local d, L = DL(), ns.db and ns.db.dmgLab
  local rows = {}
  for _, row in ipairs(L and L.tl or {}) do if not row.dummy then rows[#rows + 1] = row end end   -- a training dummy fight is not a fight to audit (it still calibrates damage per cast)
  local res = { fights = 0, secs = 0, done = 0, cats = {}, total = 0, pct = 0, idleSecs = 0, idleN = 0, press = 0, unusedDot = {}, gcd = 1.5, tracked = #rows }
  if #rows == 0 then return res end
  local G = observedGcd(rows); res.gcd = G
  local wand = d and d.WandName and d.WandName() or nil
  local _, cls; if _G.UnitClass then _, cls = _G.UnitClass("player") end
  local caster = (wand ~= nil) or cls == "MAGE" or cls == "WARLOCK" or cls == "PRIEST"      -- casters stand and cast: short pauses are normal for them
  res.caster = caster
  local F = facts
  -- damage per cast over all stored fights (a debuff's cast carries its ticks)
  local dmg, cnt = {}, {}
  for _, row in ipairs(rows) do
    local a = auditFight(row, G, wand, F, caster)
    for nm, c in pairs(a.casts) do cnt[nm] = (cnt[nm] or 0) + c; dmg[nm] = (dmg[nm] or 0) + (row.sp and row.sp[nm] or 0) end
  end
  local pc = {}; for nm, c in pairs(cnt) do if c > 0 and (dmg[nm] or 0) > 0 then pc[nm] = dmg[nm] / c end end
  local cat = { idle = { secs = 0, n = 0, loss = 0, by = {} }, intr = { secs = 0, n = 0, loss = 0, by = {} }, late = { secs = 0, n = 0, loss = 0, by = {} }, early = { secs = 0, n = 0, loss = 0, by = {} }, cd = { secs = 0, n = 0, loss = 0, by = {} } }
  local function add(c, nm, secs, n, loss) local x = cat[c]; x.secs = x.secs + secs; x.n = x.n + (n or 0); x.loss = x.loss + loss; if nm then x.by[nm] = (x.by[nm] or 0) + loss end end
  for _, row in ipairs(rows) do
    local dur = tonumber(row.dur) or 0
    if dur >= 8 then
      local a = auditFight(row, G, wand, F, caster)
      if a.nc >= 3 then
        local spellDmg = 0; for nm, v in pairs(row.sp or {}) do if not SKIP[nm] then spellDmg = spellDmg + v end end
        local busy = math.max(3, dur - a.idle - a.pause)
        local rate = spellDmg / busy
        res.fights = res.fights + 1; res.secs = res.secs + dur; res.done = res.done + (tonumber(row.done) or spellDmg)
        res.idleSecs = res.idleSecs + a.idle; res.idleN = res.idleN + a.idleN; res.press = res.press + a.press
        add("idle", nil, a.idle, a.idleN, a.idle * rate)
        add("intr", nil, a.intr, a.intrN, a.intr * rate)
        for nm, s in pairs(a.down) do
          local f = F(nm); local dur2 = f and f.dot and f.dot.dur or 15
          add("late", nm, s, a.downN[nm], s * ((pc[nm] or 0) / math.max(dur2, 1)))
        end
        for nm, s in pairs(a.early) do
          local f = F(nm); local dur2 = f and f.dot and f.dot.dur or 15
          add("early", nm, s, a.earlyN[nm], s * ((pc[nm] or 0) / math.max(dur2, 1)))
        end
        for nm, s in pairs(a.cdLate) do
          local f = F(nm); local cd = f and f.cd or 0
          add("cd", nm, s, 1, cd > 0 and s * ((pc[nm] or 0) / cd) or 0)
        end
        if dur >= 15 and row.arm ~= "off" and d and d.Candidates then   -- (fights where the lab hid a spell are left out: it was hidden on purpose) a debuff you have and never put on in a long fight
          for _, sp in ipairs(d.Candidates()) do
            local f = F(sp)
            if f and f.dot and not a.casts[sp] then res.unusedDot[sp] = (res.unusedDot[sp] or 0) + 1 end
          end
        end
      end
    end
  end
  local order = { { "idle", "Standing still between casts", "You waited for the next spell longer than the global cooldown needs. Press the next spell the moment the cooldown ends (the icon already shows it). For casters (Mage, Warlock, Priest) the first 1.2 seconds of any pause is normal and is not counted, and wand time is left out." },
    { "late", "A debuff ran out before you put it back", "The debuff faded and the next cast came late. Recast it as it ends." },
    { "early", "A debuff was recast with time left", "Recasting early throws the remaining time away. Wait until it has about one global cooldown left." },
    { "cd", "A cooldown sat ready", "The spell was ready and you cast it later. Use it as soon as it is ready unless something better is needed." },
    { "intr", "Casts that were interrupted or cancelled", "Time spent on a cast that did not finish (moving, being hit, or stopping it yourself)." } }
  for _, o in ipairs(order) do
    local c = cat[o[1]]
    if c.n > 0 or c.secs > 0 then
      local top, tl = nil, 0
      for nm, v in pairs(c.by) do if v > tl then top, tl = nm, v end end
      res.cats[#res.cats + 1] = { key = o[1], title = o[2], tip = o[3], secs = c.secs, n = c.n, loss = c.loss, top = top }
      res.total = res.total + c.loss
    end
  end
  table.sort(res.cats, function(a, b) return a.loss > b.loss end)
  res.pct = (res.done + res.total) > 0 and res.total / (res.done + res.total) * 100 or 0
  return res
end

local function fmt(n) n = tonumber(n) or 0; if n >= 10000 then return ("%.1fk"):format(n / 1000) end return ("%d"):format(math.floor(n + .5)) end

function T.AuditLines()
  local a = T.AuditData(); local o = {}
  if a.tracked == 0 then
    o[1] = "No timelines yet. The lab records one for every fight from now on. Fight a few mobs, then open this page again."
    return o
  end
  if a.fights == 0 then o[1] = ("%d timelines stored but none is long enough (8 seconds, 3 casts). Fight longer mobs."):format(a.tracked); return o end
  o[#o + 1] = ("AUDIT  %d fights, %.0f seconds, %s damage"):format(a.fights, a.secs, fmt(a.done))
  o[#o + 1] = ("Estimated damage left on the table: %s (about %.0f%% more if all of it were fixed). These are estimates: seconds lost times the damage per second of that fight."):format(fmt(a.total), a.pct)
  o[#o + 1] = ("Global cooldown seen in your fights: %.2f s"):format(a.gcd)
  o[#o + 1] = ""
  for i, c in ipairs(a.cats) do
    o[#o + 1] = ("%d.  %s: %.0f s in %d places, about %s damage%s"):format(i, c.title, c.secs, c.n, fmt(c.loss), c.top and ("  (most: " .. c.top .. ")") or "")
    o[#o + 1] = "     " .. c.tip
  end
  if a.press > 0 then o[#o + 1] = ""; o[#o + 1] = ("Presses that did nothing (spell not ready, out of range or no mana): %d. Not counted as a loss."):format(a.press) end
  local un = {}; for sp, n in pairs(a.unusedDot) do un[#un + 1] = ("%s (in %d long fights)"):format(sp, n) end
  table.sort(un)
  if #un > 0 then o[#o + 1] = "Never cast in a fight of 15 seconds or more: " .. table.concat(un, ", ") end
  o[#o + 1] = ""; o[#o + 1] = "HOW SURE ARE THE NUMBERS"
  for _, c in ipairs(T.Calibration()) do
    o[#o + 1] = ("%s: %s per cast, plus or minus %.0f%% (%d casts)%s"):format(c.name, fmt(c.mean), c.rel * 100, c.n, c.need > 0 and (", about " .. c.need .. " more casts for plus or minus 5%") or "")
  end
  return o
end

AzerothMentor5NS.Mark("Lab/Timeline")

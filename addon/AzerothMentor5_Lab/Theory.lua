-- Rotation Lab, theorycraft (5.0): works out what to press from the tooltips, your talents and your character sheet, the way a careful player does,
-- instead of waiting for noisy fights. Lab/Tooltip.lua reads the spells and talents; this file
--   1. reads your stats (spell power, attack power, crit, hit, haste, weapon, regeneration) through guarded calls; a stat the game does not give is
--      listed as unreadable and a marked assumption is used;
--   2. turns every spell model into an expected value: base x hit chance x (1 + crit chance x (crit multiplier - 1)), per cast, per second of cast or
--      global cooldown time, per point of resource, and says whether you run out of TIME or of RESOURCE first at this fight length;
--   3. builds a first priority list in the NextPress rule format, runs it and a few alternatives (the guide list among them) through the lab's own
--      simulator (ns.LabSim) seeded with these numbers, and lets the optimizer (ns.LabOpt) tune the thresholds;
--   4. shows what +10 of each stat does for that rotation (stat weights, estimates), and what the game text did not explain (coming soon list).
-- Everything is a SUGGESTION: nothing here writes a rotation list of yours. Apply stores the list as the suggested list for this spec, which the
-- engine uses only when you have no list of your own and no list the lab proved in real fights. Nothing runs idle: work happens on Build, or
-- once after your talents, spells, level or gear changed while a built theory exists (coalesced, out of combat, in small slices).
-- Compute(input) is pure (no game calls): the offline tool and the tests use it with their own input.
local ns = AzerothMentor5NS.L4
local Th = {}
ns.LabTheory = Th

local floor, ceil, max, min, sqrt, abs = math.floor, math.ceil, math.max, math.min, math.sqrt, math.abs
local pairs, ipairs, type, tostring, tonumber = pairs, ipairs, type, tostring, tonumber
local function Tip() return ns.LabTip end
local function secret(v) return (ns.IsSecret and ns.IsSecret(v)) or (type(_G.issecretvalue) == "function" and _G.issecretvalue(v) == true) or false end
local function n1(v) if type(v) == "number" and not secret(v) then return v end end
local function round5(x) return floor(x / 5 + 0.5) * 5 end
local function avg(r) return r and (r.min + r.max) / 2 or nil end

Th.T_DEFAULT = 30
local CASTER = { MAGE = true, PRIEST = true, WARLOCK = true }
local SCH = { holy = 2, fire = 3, nature = 4, frost = 5, shadow = 6, arcane = 7 }

-- ---------------------------------------------------------------------------------------------------------------------
-- 1. your stats. Th.ReadStats() -> stats, with stats.read = { names read } and stats.missing = { names the game did not give }
-- ---------------------------------------------------------------------------------------------------------------------
function Th.ReadStats()
  local Api = AzerothMentor5NS.Api
  local st = { sp = {}, scrit = {}, read = {}, missing = {}, d = {} }
  local function call(fname, ...)
    local fn = _G[fname]
    if type(fn) ~= "function" then return nil end
    if Api and Api.Safe then return Api.Safe(fn, ...) end
    local ok, a, b, c, d = pcall(fn, ...); if ok then return a, b, c, d end
  end
  local function note(label, v) if v ~= nil then st.read[#st.read + 1] = label else st.missing[#st.missing + 1] = label end return v end
  st.level = n1((call("UnitLevel", "player"))) or 1
  local names = { "str", "agi", "sta", "int", "spi" }
  local okStat = true
  for i = 1, 5 do local base, eff = call("UnitStat", "player", i); st[names[i]] = n1(eff) or n1(base); if not st[names[i]] then okStat = false end end
  note("primary stats", okStat or nil)
  do local b, p, ng = call("UnitAttackPower", "player"); b = n1(b); st.ap = note("attack power", b and (b + (n1(p) or 0) + (n1(ng) or 0)) or nil) end
  do local b, p, ng = call("UnitRangedAttackPower", "player"); b = n1(b); st.rap = note("ranged attack power", b and (b + (n1(p) or 0) + (n1(ng) or 0)) or nil) end
  local anySp, anyCrit
  for sch, idx in pairs(SCH) do
    st.sp[sch] = n1((call("GetSpellBonusDamage", idx))); if st.sp[sch] then anySp = true end
    st.scrit[sch] = n1((call("GetSpellCritChance", idx))); if st.scrit[sch] then anyCrit = true end
  end
  note("spell power per school", anySp); note("spell crit per school", anyCrit)
  st.healp = note("healing power", n1((call("GetSpellBonusHealing"))))
  st.crit = note("melee crit", n1((call("GetCritChance"))))
  st.rcrit = note("ranged crit", n1((call("GetRangedCritChance"))))
  st.hit = n1((call("GetHitModifier"))) or n1((call("GetCombatRatingBonus", 6))); note("melee hit", st.hit)
  st.shit = n1((call("GetSpellHitModifier"))) or n1((call("GetCombatRatingBonus", 8))); note("spell hit", st.shit)
  st.haste = n1((call("GetHaste"))) or n1((call("UnitSpellHaste", "player"))); note("haste", st.haste)
  do local mh, oh = call("UnitAttackSpeed", "player"); st.mhSpeed, st.ohSpeed = note("attack speed", n1(mh)), n1(oh) end
  do local lo, hi = call("UnitDamage", "player"); st.mhLo, st.mhHi = n1(lo), n1(hi); note("weapon damage", st.mhLo and st.mhHi) end
  do local sp, lo, hi = call("UnitRangedDamage", "player"); sp, lo, hi = n1(sp), n1(lo), n1(hi); if sp and sp > 0 and lo and hi and hi > 0 then st.rSpeed, st.rLo, st.rHi = sp, lo, hi end; note("ranged or wand damage", st.rSpeed) end
  st.expertise = note("expertise", n1((call("GetExpertise"))))
  st.defense = note("defense", n1((call("UnitDefense", "player"))))
  st.arp = note("armor penetration", n1((call("GetArmorPenetration"))))
  do local b, c = call("GetManaRegen"); st.regen, st.regenC = n1(b), n1(c); note("mana regeneration", st.regen) end
  st.powerRegen = note("power regeneration", n1((call("GetPowerRegen"))))
  st.mana = n1((call("UnitPowerMax", "player", 0)))
  return st
end
local stats, statsAt
function Th.Stats(force)
  -- kept for a minute (a prior asked for by the Facts store must not re-read the character sheet per spell); gear and talent events drop it at once
  local now = _G.GetTime and _G.GetTime() or 0
  if stats and statsAt and now - statsAt > 60 and not (_G.InCombatLockdown and _G.InCombatLockdown()) then stats = nil end
  if force or not stats then statsAt = now; local ok, s = pcall(Th.ReadStats); stats = ok and s or { sp = {}, scrit = {}, read = {}, missing = { "everything (read failed)" }, d = {}, level = 1 } end
  return stats
end

-- the chance to miss a target of your level (plus = 0) or three levels above (plus = 3), in percent, after your hit
local SPELL_MISS, MELEE_MISS = { [0] = 4, 5, 6, 17 }, { [0] = 5, 5.5, 6, 8 }
function Th.Miss(kind, st, plus)
  plus = plus or 0
  local d = st.d or {}
  if kind == "spell" then return max(1, SPELL_MISS[plus] - (st.shit or 0) - (d.hit or 0)) end
  return max(0, MELEE_MISS[plus] - (st.hit or 0) - (d.hit or 0))
end
-- expected-value multiplier of one cast: hit x (1 + crit x (crit multiplier - 1)). Returns mult, crit %, hit share, crit multiplier, kind, assumed
function Th.EV(m, st, plus)
  local d = st.d or {}
  local kind = "spell"
  if m.school == "physical" or m.weapon then kind = (m.weapon and m.weapon.kind == "ranged" or (m.rangeMin and not m.melee)) and "ranged" or "melee" end
  local crit, assumed
  if kind == "spell" then
    crit = m.school and st.scrit and st.scrit[m.school]
    if not crit then for _, v in pairs(st.scrit or {}) do if not crit or v > crit then crit = v end end end
  elseif kind == "ranged" then crit = st.rcrit or st.crit else crit = st.crit end
  if not crit then crit = 5; assumed = true end
  crit = crit + (m.critAdd or 0) + (d.crit or 0) + (d.critFromInt or 0)
  if crit < 0 then crit = 0 elseif crit > 100 then crit = 100 end
  local cm = 1 + ((kind == "spell") and 0.5 or 1) * (m.critBonus or 1)
  local hit = 1 - max(kind == "spell" and 1 or 0, Th.Miss(kind == "spell" and "spell" or "melee", st, plus) - (m.hitAdd or 0)) / 100
  return hit * (1 + crit / 100 * (cm - 1)), crit, hit, cm, kind, assumed
end

-- spell power coefficient of a spell (how much of your spell power one cast gets): the standard cast-time rule, an ASSUMPTION until calibrated
function Th.Coef(m)
  local cast = m.cast or 0
  if m.channel then cast = m.channelDur or (m.dot and m.dot.dur) or 3 end
  local y = max(1.5, min(3.5, cast)) / 3.5
  local dir, dot = 0, 0
  local hasDir = (m.direct or m.heal) and not m.weapon
  if m.channel then dot = y
  elseif (m.dot or m.hot) and hasDir then
    local x = min(((m.dot or m.hot).dur or 15) / 15, 1)
    dir, dot = y * y / (x + y), x * x / (x + y)
  elseif m.dot or m.hot then dot = min(((m.dot or m.hot).dur or 15) / 15, 1)
  elseif hasDir then dir = y end
  if m.aoe then dir, dot = dir / 3, dot / 3 end
  return dir, dot
end
-- calibration: does the tooltip number already contain your spell power? Learned by itself when your spell power changes between two reads of the same
-- rank at the same level: the number moved (included, with the real coefficient) or it did not (not included). Kept in the saved lab data.
local function calStore() local db = ns.db; if not db then return nil end db.theory = db.theory or {}; db.theory.cal = db.theory.cal or {}; return db.theory.cal end
function Th.Calibrate(raw, st, store)
  store = store or calStore()
  if not (store and raw and raw.name) or raw.weapon then return nil end
  local v = (avg(raw.direct) or avg(raw.heal) or 0) + ((raw.dot and raw.dot.total) or (raw.hot and raw.hot.total) or 0)
  if v <= 0 then return nil end
  local sp = (raw.heal or raw.hot) and st.healp or (raw.school and st.sp and st.sp[raw.school])
  if not sp then return store[raw.name] end
  local c = store[raw.name] or {}
  if c.v and c.rank == raw.rank and c.lv == st.level and abs(sp - c.sp) >= 5 then
    if abs(v - c.v) >= 0.5 then
      local k = (v - c.v) / (sp - c.sp)
      if k > 0 and k <= 3.5 then c.inc = true; c.k = k   -- 5.0.391: a spell power coefficient is positive and never above about 3.5; Rain of Fire read -3.98 (a talent or area change moved the number, not your spell power), so such a read is thrown away and taken again next time
      else c.inc, c.k, c.n = nil, nil, nil end
    else c.inc = false; c.k = nil end
    if c.n ~= nil or c.inc ~= nil then c.n = (c.n or 0) + 1 end
  end
  if c.rank ~= raw.rank or c.lv ~= st.level then c.inc, c.k, c.n = nil, nil, nil end
  c.v, c.sp, c.rank, c.lv = v, sp, raw.rank, st.level
  store[raw.name] = c
  return c
end

-- ---------------------------------------------------------------------------------------------------------------------
-- 2. one spell model + stats -> the Facts shape the simulator reads (ns.LabFacts.Spell), with expected values
-- ---------------------------------------------------------------------------------------------------------------------
function Th.SpellFacts(m, st, cal, plain)
  if type(m) ~= "table" then return nil end
  st = st or { sp = {}, scrit = {}, d = {} }
  local d = st.d or {}
  local f = { name = m.name, id = m.id, known = true, cast = m.cast or 0, gcd = 1.5, cd = m.cd or 0, costs = {}, src = "tip", tip = true, kind = m.kind, note = {} }
  if m.cost and m.cost.n and m.cost.n > 0 then f.costs[m.cost.type] = m.cost.n; if m.cost.type == "ENERGY" then f.gcd = 1 end end
  local mult, crit, hit, cm, kind, assumed = Th.EV(m, st, st.plus)
  f.ev = { mult = mult, crit = crit, hit = hit, critMult = cm, kind = kind }
  if assumed then f.note[#f.note + 1] = "crit chance not readable: 5% assumed" end
  -- base damage
  local direct = avg(m.direct)
  local conf = m.conf and (m.conf.direct or m.conf.dot or m.conf.heal or m.conf.hot) or "mid"
  if m.weapon then
    local w = m.weapon
    local lo, hi, speed = st.mhLo, st.mhHi, st.mhSpeed
    if w.kind == "ranged" then lo, hi, speed = st.rLo, st.rHi, st.rSpeed end
    local swing = lo and hi and (lo + hi) / 2 or nil
    if swing and d.ap and speed then swing = swing + d.ap / 14 * speed end   -- the sheet's weapon damage already holds your attack power; only the what-if adds to it
    local x = (w.plus or 0)
    if (w.pct or 0) > 0 then
      if swing then x = x + w.pct * swing else f.note[#f.note + 1] = "weapon damage not readable: only the bonus is counted"; conf = "low" end
    end
    direct = (direct or 0) + x * (m.weaponMult or 1)
    if w.next then f.gcd = 0; f.cd = max(f.cd, speed or 2.5); f.nextMelee = true end   -- it rides your next swing: at most one per swing, off the global cooldown
  elseif m.nextMelee then f.gcd = 0; f.cd = max(f.cd, st.mhSpeed or 2.5); f.nextMelee = true end
  if m.apPct then
    local ap = (kind == "ranged" and st.rap or st.ap)
    if ap then direct = (direct or 0) + m.apPct * (ap + (d.ap or 0)) else f.note[#f.note + 1] = "attack power not readable"; conf = "low" end
  end
  -- spell power: only added when the calibration KNOWS the tooltip leaves it out; a what-if always adds its share
  local dotTotal = m.dot and m.dot.total
  if kind == "spell" and not m.weapon then
    local kd, kt = Th.Coef(m)
    local c = cal and cal[m.name]
    if c and c.k then local s = kd + kt; if s > 0 then kd, kt = c.k * kd / s, c.k * kt / s end end
    local sp = (m.school and st.sp and st.sp[m.school]) or 0
    local eff = ((c and c.inc == false) and sp or 0) + (d.sp or 0)
    if eff ~= 0 then
      if direct then direct = direct + kd * eff end
      if dotTotal then dotTotal = dotTotal + kt * eff end
    end
    f.coef = { direct = kd, dot = kt, calibrated = (c and c.k) and true or false, inTip = c and c.inc }
  end
  if direct and direct > 0 then
    f.base = direct
    f.dmg = direct * mult
    if not plain then
      local spread = m.direct and (m.direct.max - m.direct.min) or 0
      local c = crit / 100
      f.sd = f.dmg * sqrt((spread * spread / 12) / (direct * direct) + c * (1 - c) * (cm - 1) ^ 2 + hit * (1 - hit))
    end
  end
  if dotTotal and dotTotal > 0 and m.dot.dur then
    f.dot = { total = dotTotal * hit, dur = m.dot.dur, tick = m.dot.tick or (m.channel and 1 or 3) }
    if m.channel then f.channel = true; f.cast = 0 end
  end
  if m.heal or m.hot then
    local hk = 1 + (st.scrit and st.scrit.holy or 5) / 100 * 0.5
    f.heal = (avg(m.heal) or 0) * hk + (m.hot and m.hot.total or 0)
    f.kind = "heal"
  end
  if m.buff and (m.buff.dmgMult or m.buff.hasteMult) then f.buff = { dur = m.buff.dur or m.dur or 10, dmgMult = m.buff.dmgMult, hasteMult = m.buff.hasteMult } end
  if m.combo then f.gains = { COMBO = m.combo } end
  if m.finisher then f.spendAll = "COMBO" end
  if m.reactive and m.reactive.below then f.litBelow = m.reactive.below end
  if m.aoe then f.aoe = true end
  if m.charges and m.charges > 1 and f.cd > 0 then f.charges = m.charges end
  f.conf = conf
  f.kind = (f.dmg and "direct") or (f.dot and "dot") or (f.heal and "heal") or (f.buff and "buff") or "util"
  return f
end

-- the pools and the fight the simulator plays, from the input (pure)
local function rageK(level) local c = 0.0091107836 * level * level + 3.225598133 * level + 4.2652911; return 7.5 / c end
function Th.PlayerFor(input, st)
  local d = st.d or {}
  local p = { class = input.class, level = input.level or st.level or 1, power = {}, hasteMult = 1 + (d.haste or 0) / 100, drinkSecs = 18 }
  local src = input.player and input.player.power or {}
  local mana = (src.MANA and src.MANA.max) or st.mana
  if mana and mana > 0 then
    local base = (src.MANA and src.MANA.regen) or st.regen or mana / 100
    local cast = (src.MANA and src.MANA.regenCasting) or st.regenC or base * 0.3
    if d.spi and st.spi and st.spi > 0 then local k = (st.spi + d.spi) / st.spi; base, cast = base * k, cast * k end
    p.power.MANA = { max = mana + (d.int or 0) * 15, regen = base, regenCasting = cast }
  end
  if input.class == "ROGUE" or input.class == "DRUID" then p.power.COMBO = { max = 5, start = 0 } end
  p.power.RAGE = { max = 100, perDamage = rageK(p.level) }
  p.power.ENERGY = { max = 100, regen = 10 }
  p.power.FOCUS = { max = 100, regen = 5 }
  return p
end
function Th.FightFor(input, st)
  local d = st.d or {}
  local mf = input.fight
  local T = input.fightLen or (mf and mf.ttd and (mf.ttd.n or 0) >= 5 and mf.ttd.mean) or Th.T_DEFAULT
  local auto, autoSrc = (mf and mf.auto and mf.auto > 0) and mf.auto or nil, "measured"
  if not auto then
    autoSrc = "sheet"
    local ev = Th.EV({ school = "physical", weapon = { kind = input.class == "HUNTER" and "ranged" or "melee" } }, st, st.plus)
    if input.class == "HUNTER" and st.rLo and st.rSpeed then auto = (st.rLo + st.rHi) / 2 / st.rSpeed * ev
    elseif not CASTER[input.class] and (input.class ~= "DRUID" or input.form) and st.mhLo and st.mhSpeed and st.mhSpeed > 0 then auto = (st.mhLo + st.mhHi) / 2 / st.mhSpeed * ev
    else auto, autoSrc = 0, "none" end
  end
  if d.ap and auto > 0 then auto = auto + d.ap / 14 end
  if d.haste and auto > 0 then auto = auto * (1 + d.haste / 100) end
  -- fights are never all the same length: without measured fights a 20% spread, so one cast more or less fitting does not decide a ranking
  return { ttd = { mean = T, sd = (not input.fightLen and mf and mf.ttd and (mf.ttd.n or 0) >= 5 and mf.ttd.sd) or T * 0.2 }, idle = 0, packs = input.packs or 1, auto = auto, autoSrc = autoSrc }, T
end

-- ---------------------------------------------------------------------------------------------------------------------
-- 3. the spell table and the first list (pure)
-- ---------------------------------------------------------------------------------------------------------------------
local function castable(m, input)
  local need
  for _, r in ipairs(m.requires or {}) do if r:find("form") or r:find("stealth") then need = r end end
  if input.form then
    if not need then return (m.cost and (m.cost.type == "ENERGY" or m.cost.type == "RAGE")) and true or false end
    for _, fname in ipairs(input.form) do if need:find(fname:lower(), 1, true) then return true end end
    return false
  end
  if need and need:find("stealth") then return false end
  return need == nil
end
local function supply(ctype, player, fight, T)
  local p = player.power[ctype]; if not p then return nil end
  if ctype == "MANA" then return p.max + (p.regenCasting or 0) * T end
  if ctype == "RAGE" then return (p.perDamage or 0) * (fight.auto or 0) * T end
  return (p.start or p.max or 0) + (p.regen or 0) * T
end
function Th.Rows(input, st, player, fight, T, cal)
  local rows = {}
  for name, m in pairs(input.models or {}) do
    if type(m) == "table" and not m.passive and castable(m, input) then
      local f = Th.SpellFacts(m, st, cal)
      local dpc = (f.dmg or 0) + (f.dot and f.dot.total or 0)
      local hpc = f.heal
      if dpc > 0 or (hpc and hpc > 0) or f.buff then
        local slot = f.channel and max(f.dot.dur, f.gcd) or f.nextMelee and f.cd or max(f.cast, f.gcd > 0 and f.gcd or 1.5)
        local ctype, cost
        for t, n in pairs(f.costs) do ctype, cost = t, n end
        local r = { name = name, m = m, f = f, dpc = dpc, hpc = hpc, slot = slot, ctype = ctype, cost = cost, conf = f.conf, kind = f.kind }
        local val = dpc > 0 and dpc or (hpc or 0)
        r.per = val; r.dps = val / slot; r.dpr = (cost and cost > 0) and val / cost or nil
        -- pressed back to back (as a filler) only the hit counts: the running ticks of a damage-over-time are thrown away by the recast
        local fv = (f.channel and dpc) or f.dmg or 0
        r.fdps = fv / slot; r.fdpr = (cost and cost > 0) and fv / cost or nil
        -- with only this spell: how many casts does the fight's time allow, and how many does the resource allow
        local byTime = T / slot; if f.cd > slot then byTime = 1 + floor(T / f.cd) end
        local sup = ctype and supply(ctype, player, fight, T)
        r.byTime, r.byRes = byTime, (sup and cost and cost > 0) and sup / cost or nil
        r.limit = (r.byRes and r.byRes < byTime) and "resource" or "time"
        rows[#rows + 1] = r
      end
    end
  end
  table.sort(rows, function(a, b) if a.dps ~= b.dps then return a.dps > b.dps end return a.name < b.name end)
  return rows
end

local STRUCT = { "behind", "creature", "proc", "need", "needBuff", "form", "stack", "maxStack", "note", "st" }
local function guideRow(guide, name) for _, r in ipairs(guide or {}) do if r.spell == name and not r.off then return r end end end
local function newRow(input, name, extra)
  local r = { spell = name }
  local g = guideRow(input.guide, name)
  if g then for _, k in ipairs(STRUCT) do if g[k] ~= nil then r[k] = g[k] end end end
  for k, v in pairs(extra or {}) do r[k] = v end
  return r
end
local function fmt(x) if not x then return "-" end if x >= 100 then return ("%d"):format(floor(x + 0.5)) end return ("%.1f"):format(x) end

-- Th.BuildList(input, rows, ctx, variant) -> list, why (one reason per row), info
--   variant: { noDots, filler = "time"|"eff", wand = false|"low"|"high" }
function Th.BuildList(input, rows, ctx, variant)
  variant = variant or {}
  local T, player = ctx.T, ctx.player
  local list, why = {}, {}
  local function put(r, reason) list[#list + 1] = r; why[#why + 1] = reason end
  local by = {}; for _, r in ipairs(rows) do by[r.name] = r end
  local dmg = {}; for _, r in ipairs(rows) do if r.dpc > 0 then dmg[#dmg + 1] = r end end
  local info = { skipped = {} }
  -- the filler: no cooldown, not a pure damage-over-time, not a finisher or a reactive button
  local fillers, builders = {}, {}
  local late = {}   -- a Hunter's melee buttons: only when something is in your face, so after everything else
  if input.class == "HUNTER" then
    local keep = {}
    for _, r in ipairs(dmg) do if r.m.melee then late[#late + 1] = r else keep[#keep + 1] = r end end
    dmg = keep
  end
  for _, r in ipairs(dmg) do
    local m, f = r.m, r.f
    if m.combo and not m.finisher and f.cd <= 1.5 then builders[#builders + 1] = r
    elseif not m.finisher and not m.reactive and not m.aoe and not f.nextMelee and f.cd <= r.slot + 0.01 and (f.dmg or f.channel) then fillers[#fillers + 1] = r end
  end
  local timeF, effF
  for _, r in ipairs(fillers) do if not timeF or r.fdps > timeF.fdps then timeF = r end end
  for _, r in ipairs(fillers) do if r.fdpr and timeF and r.fdps >= timeF.fdps * 0.6 and (not effF or r.fdpr > effF.fdpr) then effF = r end end
  local builder
  for _, r in ipairs(builders) do if not builder or (r.dpr or 0) > (builder.dpr or 0) then builder = r end end
  local limited = false
  if timeF and timeF.cost and timeF.cost > 0 then local sup = supply(timeF.ctype, player, ctx.fight, T); limited = sup ~= nil and sup / timeF.cost < T / timeF.slot end
  local filler = timeF
  if (variant.filler == "eff" or (variant.filler == nil and limited)) and effF then filler = effF end
  local base = filler or builder
  local baseDps, baseDpr = base and base.fdps or 0, base and base.fdpr or 0
  info.filler, info.timeFiller, info.effFiller, info.builder, info.limited = filler and filler.name, timeF and timeF.name, effF and effF.name, builder and builder.name, limited
  -- rows of the guide that theory does not rank (buffs, pets, forms, spells you do not know yet) stay, in their order
  local ranked = {}
  for _, r in ipairs(dmg) do ranked[r.name] = true end
  for _, r in ipairs(late) do ranked[r.name] = true end
  local keptTop, keptRest, seenRanked, hasGuide = {}, {}, false, {}
  for _, g in ipairs(input.guide or {}) do
    if g.spell then hasGuide[g.spell] = true end
    local wandRow = g.spell == "Shoot" and input.wand and variant.wand ~= nil
    if g.spell and ranked[g.spell] then seenRanked = true
    elseif not wandRow and not (g.heal and input.role == "HEALER" and by[g.spell or ""]) then
      if seenRanked then keptRest[#keptRest + 1] = g else keptTop[#keptTop + 1] = g end
    end
  end
  -- healer: a heal-per-mana list first (not simulated: the simulator has no one to heal)
  if input.role == "HEALER" then
    local big, eff, hot, fast
    for _, r in ipairs(rows) do
      if r.hpc and r.hpc > 0 then
        if r.m.hot and not r.m.heal then if not hot or (r.dpr or 0) > (hot.dpr or 0) then hot = r end
        else
          if not big or r.hpc > big.hpc then big = r end
          if not fast or r.dps > fast.dps then fast = r end
          if r.dpr and (not eff or r.dpr > eff.dpr) then eff = r end
        end
      end
    end
    if big then put(newRow(input, big.name, { heal = 50 }), ("Biggest heal: %s per cast, %s per second, %s per mana. For someone below half health."):format(fmt(big.hpc), fmt(big.dps), fmt(big.dpr))) end
    if fast and fast ~= big then put(newRow(input, fast.name, { heal = 70 }), ("Fastest heal: %s healing per second of cast time (%s per cast, %s per mana). When the big one is too slow."):format(fmt(fast.dps), fmt(fast.hpc), fmt(fast.dpr))) end
    if eff and eff ~= big and eff ~= fast then put(newRow(input, eff.name, { heal = 85 }), ("Most healing per mana: %s per mana (%s per cast). The top-off heal."):format(fmt(eff.dpr), fmt(eff.hpc))) end
    if hot then put(newRow(input, hot.name, { heal = 90, hot = hot.name }), ("Heal over time: %s over %d seconds, %s per mana."):format(fmt(hot.hpc), hot.m.hot.dur or 0, fmt(hot.dpr))) end
  end
  for _, g in ipairs(keptTop) do put(g, "Kept from the guide list: the tooltips give theory no damage number to rank it by.") end
  -- damage cooldowns the guide does not already hold
  for _, r in ipairs(rows) do
    if r.f.buff and r.dpc == 0 and r.f.cd >= 30 and not hasGuide[r.name] and not r.m.finisher then
      put({ spell = r.name, cd = true }, ("Cooldown: %s for %d seconds. Press it early in a fight."):format(r.f.buff.dmgMult and ("%+d%% damage"):format(floor((r.f.buff.dmgMult - 1) * 100 + 0.5)) or ("%+d%% speed"):format(floor(((r.f.buff.hasteMult or 1) - 1) * 100 + 0.5)), r.f.buff.dur))
    end
  end
  -- reactive buttons (they light up): free value when they are lit
  for _, r in ipairs(dmg) do
    if r.m.reactive and not r.m.finisher then
      put(newRow(input, r.name, { react = true }), r.m.reactive.below and ("Lights up below %d%% health: %s per cast, %s per second of global cooldown."):format(r.m.reactive.below, fmt(r.dpc), fmt(r.dps))
        or ("Lights up after %s: %s per cast for %s %s."):format(tostring(r.m.reactive.after), fmt(r.dpc), fmt(r.cost), (r.ctype or "resource"):lower()))
    end
  end
  -- finishing moves
  local fin
  for _, r in ipairs(rows) do
    if r.m.finisher then
      if r.f.buff and r.dpc == 0 then put(newRow(input, r.name, { buff = r.name, dur = r.f.buff.dur, refresh = 2, cpMin = 1 }), ("Finisher buff: %s for up to %d seconds. Keep it up."):format(r.f.buff.hasteMult and ("%+d%% attack speed"):format(floor((r.f.buff.hasteMult - 1) * 100 + 0.5)) or "a damage buff", r.f.buff.dur))
      elseif r.dpc > 0 and (not fin or r.dpc > fin.dpc) then fin = r end
    end
  end
  if fin then
    local cp = (input.level or 60) < 30 and 3 or 5
    local e = { cpMin = cp }
    if fin.f.dot and not fin.f.dmg then e.debuff, e.dur, e.refresh = fin.name, fin.f.dot.dur, 0 end
    put(newRow(input, fin.name, e), ("Best finisher: %s damage at full combo points. Spend at %d or more."):format(fmt(fin.dpc), cp))
  end
  -- damage over time and cooldown hits, best value per second of your time first
  local mid = {}
  for _, r in ipairs(dmg) do
    local m, f = r.m, r.f
    local dump = f.nextMelee and r.ctype == "RAGE" and (m.cd or 0) == 0   -- Heroic Strike style: handled last, as the rage dump
    if not m.finisher and not m.reactive and r ~= filler and r ~= builder and not (m.combo and f.cd <= 1.5) and not dump then
      if f.dot and not f.channel and not m.aoe then
        local eff = f.dot.total * min(1, T / f.dot.dur)
        local v = ((f.dmg or 0) + eff) / r.slot
        local vr = r.cost and r.cost > 0 and ((f.dmg or 0) + eff) / r.cost or nil
        if variant.noDots then info.skipped[#info.skipped + 1] = r.name .. ": left out in this variant (no damage over time)"
        elseif v > baseDps or (limited and vr and vr > baseDpr) or not base then
          -- below this share of the fight left, the ticks that still land are worth less than the filler in the same time
          local tStar = base and baseDps > 0 and (baseDps * r.slot - (f.dmg or 0)) * f.dot.dur / f.dot.total or 0
          local pct = max(0, min(60, round5(100 * tStar / T)))
          local e = { debuff = r.name, dur = floor(f.dot.dur + 0.5), refresh = f.cast > 0 and ceil(f.cast) or 1 }
          if pct >= 10 then e.tAbove = pct end
          mid[#mid + 1] = { v = v, row = newRow(input, r.name, e), why = ("Keep it up: %s damage over %d seconds for one %s-second slot (%s per second of your time; the filler makes %s)%s."):format(fmt((f.dmg or 0) + f.dot.total), f.dot.dur, fmt(r.slot), fmt(v), fmt(baseDps), pct >= 10 and (". Not below " .. pct .. "% target health: too few ticks would land") or "") }
        else info.skipped[#info.skipped + 1] = ("%s: %s per second of your time, the filler makes %s"):format(r.name, fmt(v), fmt(baseDps)) end
      elseif f.cd > 1.5 and f.dmg and not m.aoe then
        if r.dps > baseDps or (limited and r.dpr and r.dpr >= baseDpr) or not base then
          local e = {}
          local gated = limited and r.ctype == "MANA" and r.dpr and r.dpr < baseDpr * 0.8
          if gated then e.manaAbove = 35 end
          if f.nextMelee and r.ctype == "RAGE" then e.spare = { "RAGE", round5(r.cost + 15) } end
          mid[#mid + 1] = { v = r.dps, row = newRow(input, r.name, e), why = ("On cooldown (%s s): %s per cast, %s per second of your time against the filler's %s%s."):format(fmt(f.cd), fmt(r.dpc), fmt(r.dps), fmt(baseDps), gated and "; only above 35% mana, it costs more per damage" or "") }
        else info.skipped[#info.skipped + 1] = ("%s: %s per second of your time, the filler makes %s"):format(r.name, fmt(r.dps), fmt(baseDps)) end
      end
    end
  end
  table.sort(mid, function(a, b) if a.v ~= b.v then return a.v > b.v end return a.row.spell < b.row.spell end)
  for _, x in ipairs(mid) do put(x.row, x.why) end
  for _, r in ipairs(dmg) do
    if r.m.aoe and not r.m.reactive and not r.m.finisher then put(newRow(input, r.name, { aoe = true }), ("Two or more enemies: %s per enemy per cast."):format(fmt(r.dpc))) end
  end
  for _, g in ipairs(keptRest) do put(g, "Kept from the guide list (no tooltip number to rank it by, or a spell you do not have yet).") end
  -- builder, filler, wand, rage dump
  if builder then put(newRow(input, builder.name, { cpMax = 4 }), ("Builder: %s damage for %s %s, and a combo point."):format(fmt(builder.dpc), fmt(builder.cost), (builder.ctype or ""):lower())) end
  local wandF = input.wand and ctx.wandFacts
  if filler then
    local manaMax = player.power.MANA and player.power.MANA.max
    if wandF and variant.wand and filler.ctype == "MANA" and manaMax and manaMax > 0 then
      local afford = min(95, ceil(filler.cost / manaMax * 100 / 5) * 5 + 5)
      local x = variant.wand == "high" and max(afford, 35) or afford
      put({ spell = "Shoot", manaBelow = x }, ("Wand below %d%% mana: %s damage per shot for no mana (%s per second)."):format(x, fmt(wandF.dmg), fmt(wandF.dmg / max(wandF.gcd, 0.5))))
    end
    put(newRow(input, filler.name), (filler == effF and filler ~= timeF) and ("Filler: the most damage per mana (%s) that still makes %s per second. You run out of mana before time with %s."):format(fmt(filler.fdpr), fmt(filler.fdps), tostring(timeF.name))
      or ("Filler: the most damage per second of cast time, %s (%s per cast)."):format(fmt(filler.fdps), fmt(filler.dpc)))
  end
  for _, r in ipairs(dmg) do
    if r.f.nextMelee and (r.m.cd or 0) == 0 and r.ctype == "RAGE" and not r.m.reactive then
      local sp = round5(r.cost + 25)
      put(newRow(input, r.name, { spare = { "RAGE", sp } }), ("Rage dump: +%s damage on your next swing for %s rage. Only with %d rage or more, so the buttons above are never starved."):format(fmt(r.dpc), fmt(r.cost), sp))
    end
  end
  info.late = {}; for _, r in ipairs(late) do info.late[r.name] = true end
  for _, r in ipairs(late) do put(newRow(input, r.name, r.m.reactive and { react = true } or nil), ("Melee range only: %s per cast. Last, for when an enemy is on you."):format(fmt(r.dpc))) end
  return list, why, info
end

-- ---------------------------------------------------------------------------------------------------------------------
-- 4. Th.Compute(input) -> result (pure; input.sim / input.opt are the simulator and optimizer, or nil for the paper list only)
--   input: class, level, role, form, models = { name = model }, stats, guide, fight (measured profile or nil), fightLen, packs, wand, player,
--          cal (calibration table), yield(label, share) (progress; may suspend), optSeconds, fights
-- ---------------------------------------------------------------------------------------------------------------------
Th.DELTAS = { { "sp", "Spell power", 10 }, { "ap", "Attack power", 10 }, { "crit", "Crit chance %", 1 }, { "hit", "Hit chance %", 1 }, { "haste", "Haste %", 1 }, { "int", "Intellect", 10 }, { "spi", "Spirit", 10 } }
local function withDelta(st, d)
  local s = {}; for k, v in pairs(st) do s[k] = v end
  s.d = {}; for k, v in pairs(st.d or {}) do s.d[k] = v end
  for k, v in pairs(d or {}) do s.d[k] = (s.d[k] or 0) + v end
  return s
end
Th.WithDelta = withDelta
local function wandFacts(st)
  if not (st.rLo and st.rHi and st.rSpeed) then return nil end
  local sp = st.rSpeed / (1 + ((st.d and st.d.haste) or 0) / 100)
  return { name = "Shoot", known = true, wand = true, kind = "direct", cast = 0, cd = 0, gcd = sp, costs = {}, dmg = (st.rLo + st.rHi) / 2 * (1 - Th.Miss("melee", st, st.plus) / 100), src = "tip" }
end
local function override(input, st, plain)
  local memo = {}
  local player = Th.PlayerFor(input, st)
  local fight = Th.FightFor(input, st)
  local wf = input.wand and wandFacts(st) or nil
  return { fight = fight, player = player, OnUseGear = input.gear and function() return input.gear end or nil,
    Spell = function(name)
      local f = memo[name]
      if f == nil then
        local m = input.models[name]
        if name == "Shoot" and wf then f = wf
        elseif type(m) == "table" then f = Th.SpellFacts(m, st, input.cal, plain) else f = false end
        memo[name] = f
      end
      return f or nil
    end }, player, fight, wf
end
local function copyList(l) local o = {}; for i, r in ipairs(l) do o[i] = r end return o end

function Th.Compute(input)
  local yield = input.yield or function() end
  local st = input.stats or { sp = {}, scrit = {}, d = {}, read = {}, missing = {} }
  st.d = st.d or {}
  local over, player, fight, wf = override(input, st)
  local T = fight.ttd.mean
  local ctx = { T = T, player = player, fight = fight, st = st, wandFacts = wf }
  local res = { class = input.class, level = input.level, role = input.role, T = T, packs = fight.packs, auto = fight.auto, autoSrc = fight.autoSrc, notes = {}, stats = st }
  yield("Numbers", 0.3)
  res.rows = Th.Rows(input, st, player, fight, T, input.cal)
  local wandV = (input.wand and wf) and "low" or nil
  local list, why, info = Th.BuildList(input, res.rows, ctx, { wand = wandV })
  res.info, res.list, res.why, res.source = info, list, why, "theory"
  res.limit = info.limited and "resource" or "time"
  if input.role == "TANK" then res.notes[#res.notes + 1] = "COMING SOON: a threat and rage model for tanks. This list is ranked by damage only; your tank list in the guide is the safer choice." end
  if input.role == "HEALER" then res.notes[#res.notes + 1] = "Heal rows are ranked on paper (healing per cast, per second, per mana). COMING SOON: simulating them (the simulator has no one to heal)." end
  if input.class == "HUNTER" then res.notes[#res.notes + 1] = "COMING SOON: pet damage and the Auto Shot timer. Auto Shot is counted as steady background damage." end
  if fight.autoSrc == "sheet" then res.notes[#res.notes + 1] = ("Auto attacks: %.1f damage per second from your character sheet (no fights measured yet)."):format(fight.auto) end
  -- the simulator: rank the paper list against the guide and a few variants on the same fights
  local LS, LO = input.sim, input.opt
  if LS and LS.Run and #list > 0 and input.role ~= "HEALER" then
    local nF = input.fights or 40
    local cands = { { name = "Theory", list = list, why = why, info = info } }
    local function variant(label, v)
      local l, w, i = Th.BuildList(input, res.rows, ctx, v)
      cands[#cands + 1] = { name = label, list = l, why = w, info = i }
    end
    local hasDot = false; for _, r in ipairs(list) do if r.debuff and not r.cpMin then hasDot = true end end
    if hasDot then variant("No damage over time", { noDots = true, wand = wandV }) end
    if info.effFiller and info.timeFiller and info.effFiller ~= info.timeFiller then variant(info.limited and "Fastest filler" or "Cheapest filler", { filler = info.limited and "time" or "eff", wand = wandV }) end
    if wandV then variant("Wand earlier", { wand = "high" }); variant("No wand", { wand = false }) end
    if input.guide and #input.guide > 0 then cands[#cands + 1] = { name = "Guide", list = input.guide, guide = true } end
    local best
    for i, c in ipairs(cands) do
      yield("Simulating " .. c.name, 0.3 + 0.3 * i / #cands)
      local ok, r = pcall(LS.Run, c.list, { seed = 11, fights = nF, facts = over, objective = "dps" })
      if ok and type(r) == "table" then c.dps, c.se, c.casts = r.dps, r.se, r.casts; if not best or c.dps > best.dps * 1.005 then best = c end
      else c.err = tostring(r) end
    end
    res.cands = cands
    if best then
      res.simDps = best.dps
      if best.guide then
        res.list, res.source = copyList(best.list), "guide"
        res.why = {}; for i = 1, #res.list do res.why[i] = "From the guide list: in the simulator, with your tooltip numbers, it beat every list theory built." end
      else res.list, res.why, res.info, res.source = best.list, best.why, best.info, best.name == "Theory" and "theory" or ("theory, variant: " .. best.name) end
      -- time or resource: the same list with bottomless pools. A clear gain means the resource is what holds you back.
      local free = {}; for k, v in pairs(over) do free[k] = v end
      free.player = { class = player.class, level = player.level, hasteMult = player.hasteMult, drinkSecs = 0, power = {} }
      for pn, pd in pairs(player.power) do free.player.power[pn] = (pn == "COMBO") and pd or { max = 1e7, start = 1e7, regen = 0 } end
      local ok, r = pcall(LS.Run, res.list, { seed = 11, fights = nF, facts = free, objective = "dps" })
      if ok and type(r) == "table" and r.dps > 0 then
        res.freeDps = r.dps
        res.limit = (r.dps - best.dps) / r.dps > 0.05 and "resource" or "time"
      end
      -- the optimizer tunes thresholds and order on the same numbers
      if LO and input.role ~= "TANK" and (input.optSeconds or 0.3) > 0 then
        yield("Tuning", 0.7)
        local o
        local opts = { facts = over, seed = 5, fights = 120, searchFights = 40, maxSeconds = input.optSeconds or 0.3 }
        if input.sliced and LO.Start and LO.Step then
          local job = LO.Start(res.list, opts, function(x) o = x end)
          local guard = 0
          while LO.Step(job) and guard < 100000 do guard = guard + 1; yield("Tuning", 0.75) end
        else local ok2, x = pcall(LO.Search, res.list, opts); o = ok2 and x or nil end
        if type(o) == "table" and o.accepted and type(o.rules) == "table" then
          local oldWhy, oldList = res.why, res.list
          local nw = {}
          for i, r in ipairs(o.rules) do
            local reason
            for j, r0 in ipairs(oldList) do if r0 == r then reason = oldWhy[j]; break end end
            if not reason then for j, r0 in ipairs(oldList) do if r0.spell == r.spell and r0.item == r.item then reason = oldWhy[j] .. " (tuned by the simulator)"; break end end end
            nw[i] = reason or "Added by the simulator."
          end
          -- the simulator cannot value a row theory kept for a reason it does not model (a buff, a pet, a spell without numbers): such a row is never switched off by it
          local rules = {}
          for i, r in ipairs(o.rules) do
            rules[i] = r
            local mm = r.spell and input.models[r.spell]
            local r0
            for _, x in ipairs(oldList) do if x.spell == r.spell and x.item == r.item and not x.off then r0 = x; break end end
            if r.off and r0 and (nw[i]:find("^Kept from the guide") or (mm and mm.kind == "buff")) then   -- also buffs: the simulator does not speed up or strengthen your auto attacks
              rules[i] = r0; nw[i] = (nw[i]:gsub(" %(tuned by the simulator%)$", "")); res.tunedKept = true
            elseif r0 and r0.cpMin and r.cpMin and r.cpMin < r0.cpMin then   -- the simulator does not scale a bleed finisher by combo points: never spend fewer than theory said
              local c = {}; for k, v in pairs(r) do c[k] = v end; c.cpMin = r0.cpMin; rules[i] = c; res.tunedKept = true
            elseif r.off then nw[i] = nw[i] .. " SWITCHED OFF by the simulator: with these numbers it lowers your damage." end
          end
          local lateSet = res.info and res.info.late or {}
          if next(lateSet) then   -- melee-only rows stay last whatever the simulator thinks (it does not know about range)
            local a, b, wa, wb = {}, {}, {}, {}
            for i, r in ipairs(rules) do if r.spell and lateSet[r.spell] then b[#b + 1] = r; wb[#wb + 1] = nw[i] else a[#a + 1] = r; wa[#wa + 1] = nw[i] end end
            for i, r in ipairs(b) do a[#a + 1] = r; wa[#wa + 1] = wb[i] end
            rules, nw = a, wa; res.tunedKept = true
          end
          o.rules = rules
          res.list, res.why, res.tuned, res.tunedGain = o.rules, nw, o.moves, o.gain
          if o.best and o.best.dps then res.simDps = o.best.dps end
        end
      end
    end
  elseif not LS then res.notes[#res.notes + 1] = "The simulator is not loaded: this is the paper list only."
  end
  -- stat weights: the same list, the same fights, one stat moved (no spread, so small effects are not lost in the noise)
  if LS and LS.Run and #res.list > 0 and input.role ~= "HEALER" and input.weights ~= false then
    local function dpsWith(d)
      local o2 = override(input, withDelta(st, d), true)
      local ok, r = pcall(LS.Run, res.list, { seed = 23, fights = (input.fights or 40) * 2, facts = o2, objective = "dps" })
      return ok and type(r) == "table" and r.dps or nil
    end
    local d0 = dpsWith(nil)
    res.weights = {}
    for i, dl in ipairs(Th.DELTAS) do
      yield("Stat weights", 0.8 + 0.2 * i / #Th.DELTAS)
      local d1 = d0 and dpsWith({ [dl[1]] = dl[3] })
      if d1 then res.weights[#res.weights + 1] = { key = dl[1], label = dl[2], amount = dl[3], gain = d1 - d0, per1 = (d1 - d0) / dl[3], rel = d0 > 0 and (d1 - d0) / d0 or 0 } end
    end
    res.weightBase = d0
    if input.whatIf and d0 then local d1 = dpsWith(input.whatIf); if d1 then res.whatIf = { d = input.whatIf, base = d0, dps = d1 } end end
  end
  yield("Done", 1)
  return res
end

-- ---------------------------------------------------------------------------------------------------------------------
-- 5. in the game: gather the input, build (sliced), keep the result, suggest, fall back
-- ---------------------------------------------------------------------------------------------------------------------
local function NP() return AzerothMentor5NS.NP end
local function store() local db = ns.db; if not db then return nil end db.theory = db.theory or {}; db.theory.sug = db.theory.sug or {}; return db.theory end
local function classTok() local _, c = ns.Pcall(_G.UnitClass, "player"); return c or "?" end
local function scope()
  local V = ns.LabVersions
  if V and V.Scope then local ok, s = pcall(V.Scope); if ok and type(s) == "table" then return s end end
  return { band = 0, th = 0 }
end
function Th.Gather()
  local T = Tip(); local n = NP()
  if not (T and n and n.API and n.Profiles) then return nil, "NextPress is not ready" end
  if _G.InCombatLockdown and ns.Pcall(_G.InCombatLockdown) == true then return nil, "in a fight: tooltips are read out of combat only" end
  local Pr = n.Profiles
  local spec = ns.Pcall(Pr.ActiveSpec)
  local key = ns.Pcall(Pr.ActiveSpecKey)
  local guide = key and ns.Pcall(Pr.DefaultRules, key) or {}
  local st = Th.Stats(true)
  local input = { class = classTok(), level = st.level, specKey = key, specName = spec and spec.name, role = spec and spec.role, form = spec and spec.form, guide = guide, stats = st,
    models = {}, cal = calStore(), sim = ns.LabSim, opt = ns.LabOpt, names = {}, sliced = true }
  local seen = {}
  local function add(nm) if type(nm) == "string" and not seen[nm] and #input.names < 160 then seen[nm] = true; input.names[#input.names + 1] = nm end end
  for _, nm in ipairs(ns.Pcall(n.API.KnownNames) or {}) do add(nm) end
  for _, r in ipairs(guide or {}) do if r.spell and r.spell ~= "@blizzard" and ns.Pcall(n.API.Known, r.spell) then add(r.spell) end end
  local LF = ns.LabFacts
  if LF then
    local ok, f = pcall(LF.Fight); if ok then input.fight = f; if f and f.ttd and (f.ttd.n or 0) >= 5 then input.packs = f.packs end end
    local okp, p = pcall(LF.Player); if okp then input.player = p end
    input.wand = LF.WandClass and LF.WandClass() and ns.Pcall(n.API.Known, "Shoot") and true or false
    if LF.OnUseGear then local okg, g = pcall(LF.OnUseGear); if okg then input.gear = g end end
  end
  return input
end
-- reads the tooltips of input.names from index i0 (a few per slice); returns the next index or nil when done
function Th.ReadSome(input, i0, count)
  local T = Tip()
  for i = i0, min(#input.names, i0 + count - 1) do
    local nm = input.names[i]
    local ok, m = pcall(T.Model, nm)
    if ok and m then
      input.models[nm] = m
      local raw = T.Raw(nm); if raw then pcall(Th.Calibrate, raw, input.stats, input.cal) end
    end
  end
  if i0 + count <= #input.names then return i0 + count end
end

local job
Th.progress = nil
local function finish(res, err)
  job = nil
  Th.progress = nil
  if res then
    res.at = (_G.time and _G.time()) or 0; res.scope = scope(); res.specKey = res.specKey
    Th.last = res; Th.stale = nil; Th.err = nil
    local s = store()
    if s and res.specKey then
      local c = classTok(); s.sug[c] = s.sug[c] or {}
      local cur = s.sug[c][res.specKey]
      if cur and cur.state == "auto" then cur.list, cur.scope, cur.at = res.list, res.scope, res.at end   -- an automatic fallback follows the newest build; an applied list waits for Apply
    end
    if ns.LabFacts and ns.LabFacts.Clear then pcall(ns.LabFacts.Clear) end
  else Th.err = tostring(err or "failed") end
  if Th.onAuto then local fa = Th.onAuto; Th.onAuto = nil; pcall(fa, res) end
  if Th.onDone then pcall(Th.onDone, res, err) end
end
-- Th.Start(): builds in small slices on a timer (live progress in Th.progress). Th.BuildNow(): all at once (reports, tests, the offline tool).
function Th.Start()
  if job then return true end
  Th.Listen()
  local input, why = Th.Gather()
  if not input then Th.err = why; if Th.onDone then pcall(Th.onDone, nil, why) end return false, why end
  Th.err = nil
  local co = coroutine.create(function()
    local i = 1
    pcall(Tip().Mods)
    while i do
      Th.progress = { label = "Reading tooltips", share = 0.3 * i / max(1, #input.names) }
      i = Th.ReadSome(input, i, 6)
      coroutine.yield()
    end
    input.yield = function(label, share) Th.progress = { label = label, share = share }; coroutine.yield() end
    local res = Th.Compute(input)
    res.specKey, res.specName, res.soon = input.specKey, input.specName, Tip().Soon()
    return res
  end)
  job = co
  local function step()
    if job ~= co then return end
    if _G.InCombatLockdown and ns.Pcall(_G.InCombatLockdown) == true then _G.C_Timer.After(2, step); return end   -- a pull pauses the build
    local t0 = _G.debugprofilestop and _G.debugprofilestop() or 0
    repeat
      local ok, res = coroutine.resume(co)
      if not ok then finish(nil, res); return end
      if coroutine.status(co) == "dead" then finish(res); return end
    until not _G.debugprofilestop or _G.debugprofilestop() - t0 >= 4
    if Th.onProgress then pcall(Th.onProgress) end
    _G.C_Timer.After(0.02, step)
  end
  if not (_G.C_Timer and _G.C_Timer.After) then job = nil; return Th.BuildNow() ~= nil end   -- no timer on this client: all at once
  _G.C_Timer.After(0, step)
  return true
end
function Th.Busy() return job ~= nil end
function Th.BuildNow(whatIf)
  local input, why = Th.Gather()
  if not input then return nil, why end
  input.sliced = false; input.whatIf = whatIf
  pcall(Tip().Mods)
  local i = 1; while i do i = Th.ReadSome(input, i, 200) end
  local ok, res = pcall(Th.Compute, input)
  if not ok then return nil, res end
  res.specKey, res.specName, res.soon = input.specKey, input.specName, Tip().Soon()
  if not whatIf then job = nil; local od = Th.onDone; Th.onDone = nil; finish(res); Th.onDone = od end
  return res
end

-- the suggested list: Apply stores the built list for this spec; the engine uses it only without a list of your own or a proven lab list
function Th.Apply()
  local res, s = Th.last, store()
  if not (res and s and res.specKey and type(res.list) == "table" and #res.list > 0) then return false, "Build a theory first." end
  local c = classTok(); s.sug[c] = s.sug[c] or {}
  s.sug[c][res.specKey] = { list = res.list, scope = res.scope or scope(), at = res.at, state = "applied", source = res.source, dps = res.simDps }
  local n = NP(); if n and n.Engine and n.Engine.Invalidate then pcall(n.Engine.Invalidate) end
  return true
end
function Th.Suggested(key)
  local s = store(); local c = s and s.sug[classTok()]
  return c and key and c[key] or nil
end
-- what the engine asks (NextPress Profiles.RulesLive): the suggested list for this spec, or nil
function Th.Active(key)
  local sg = Th.Suggested(key)
  if not (sg and type(sg.list) == "table" and #sg.list > 0 and (sg.state == "applied" or sg.state == "auto")) then return nil end
  local sc = scope()
  if not (sg.scope and sg.scope.band == sc.band and sg.scope.th == sc.th) then return nil end   -- another level band or talent build: back to the guide until you build again
  local n = NP(); local Pr = n and n.Profiles
  if Pr and Pr.IsCustom and Pr.IsCustom(key) then return nil end
  return sg.list
end
function Th.Reset()
  local s = store()
  if s then local c = s.sug[classTok()]; if c then for k in pairs(c) do c[k] = nil end end s.mm = nil end
  Th.last, Th.stale, Th.err = nil, nil, nil
  if Tip() then Tip().Invalidate() end
  stats = nil
  if ns.LabFacts and ns.LabFacts.Clear then pcall(ns.LabFacts.Clear) end
  local n = NP(); if n and n.Engine and n.Engine.Invalidate then pcall(n.Engine.Invalidate) end
end
-- day one: a spec whose guide list holds no spell you know gets the theory list by itself (marked "auto"; your own list and proven lists still win)
function Th.AutoFallback()
  local n = NP(); local Pr = n and n.Profiles
  if not (Pr and n.API and ns.db) then return end
  local key = ns.Pcall(Pr.ActiveSpecKey); if not key then return end
  if Th.Suggested(key) or (Pr.IsCustom and Pr.IsCustom(key)) then return end
  local knownRows = 0
  for _, r in ipairs(ns.Pcall(Pr.DefaultRules, key) or {}) do if r.spell and ns.Pcall(n.API.Known, r.spell) then knownRows = knownRows + 1 end end
  if knownRows > 0 then return end
  Th.onAuto = function(res)
    local s = store()
    if res and s and res.specKey and #res.list > 0 then
      local c = classTok(); s.sug[c] = s.sug[c] or {}
      s.sug[c][res.specKey] = { list = res.list, scope = res.scope, at = res.at, state = "auto", source = res.source, dps = res.simDps }
      if n.Engine and n.Engine.Invalidate then pcall(n.Engine.Invalidate) end
    end
  end
  Th.Listen()
  if not Th.Start() then Th.onAuto = nil end
end

-- ---------------------------------------------------------------------------------------------------------------------
-- 6. the prior for the Facts store, and the cross-check against what your fights measured
-- ---------------------------------------------------------------------------------------------------------------------
-- Th.Prior(name) -> Facts-shaped table from the tooltip (expected values with your stats), or nil. Reads one tooltip the first time (never in a fight).
function Th.Prior(name)
  local T = Tip(); if not T then return nil end
  local ok, m = pcall(T.Model, name)
  if not (ok and m) then return nil end
  local ok2, f = pcall(Th.SpellFacts, m, Th.Stats(), calStore())
  if ok2 then return f, m end
end
-- measured damage per cast against the tooltip's: more than 25% apart with 10+ samples is a hidden mechanic, a wrong parse, or gear the text leaves out
local mmMemo, mmKey
function Th.Mismatches()
  local T, LF = Tip(), ns.LabFacts
  if not (T and LF and LF.Measured) then return {} end
  local L = ns.db and ns.db.dmgLab
  local key = tostring(T.rev) .. ":" .. tostring(L and L.factsRev or 0)
  if mmMemo and mmKey == key then return mmMemo end
  local out = {}
  local st = Th.Stats()
  for name, m in pairs(T.Cached()) do
    if m and (m.direct or m.dot) and not (m.weapon and not st.mhLo) and not m.finisher and not m.execPerRage then
      local mean, _, n = LF.Measured(name)
      local f = mean and n and n >= 10 and Th.SpellFacts(m, st, calStore()) or nil
      local tip = f and ((f.dmg or 0) + (f.dot and f.dot.total or 0)) or 0
      if tip > 0 then
        local rel = mean / tip - 1
        local bad
        if f.aoe then bad = false                                  -- an area spell hits however many enemies were in it: more damage than the one-target tooltip is normal
        elseif f.dot then bad = rel > 0.25                         -- a damage-over-time measured low is mobs dying before the last tick (ramping curses most of all), never a wrong tooltip
          if rel < -0.4 and f.conf ~= "low" then   -- 5.0.234: not a wrong tooltip, but the theory list over-values it: your fights end before the ticks are done
            out[#out + 1] = { key = name, kind = "short", rel = rel, n = n, mean = mean, tip = tip,
              text = ("DOT CUT SHORT %s: your fights measured %d damage per cast (%d samples), the tooltip says %d if it ticks to the end (%+.0f%%). The mobs die first, so the list should trust the measured number, not the tooltip."):format(name, floor(mean + 0.5), n, floor(tip + 0.5), rel * 100) }
          end
        else bad = abs(rel) > 0.25 end
        if bad and f.conf ~= "low" then
          out[#out + 1] = { key = name, kind = "tip", rel = rel, n = n, mean = mean, tip = tip,
            text = ("TOOLTIP MISMATCH %s: your fights measured %d damage per cast (%d samples), the tooltip with your stats says %d (%+.0f%%). A hidden mechanic, gear the text leaves out, or a tooltip read wrong."):format(name, floor(mean + 0.5), n, floor(tip + 0.5), rel * 100) }
        end
      end
    end
  end
  table.sort(out, function(a, b) return a.key < b.key end)
  mmMemo, mmKey = out, key
  local s = store(); if s then s.mm = {}; for _, x in ipairs(out) do s.mm[x.key] = { rel = x.rel, n = x.n } end end
  return out
end

-- ---------------------------------------------------------------------------------------------------------------------
-- 7. events (registered only once a theory exists): talents, spells, level, gear -> one coalesced look; rebuild only when something really changed
-- ---------------------------------------------------------------------------------------------------------------------
local sig, listening
local function signature()
  local F = ns.LabFacts
  local pts, th = 0, 0; if F and F.TalentHash then local ok, a, b = pcall(F.TalentHash); if ok then pts, th = a or 0, b or 0 end end
  local gh = 0; if F and F.GearHash then local ok, a = pcall(F.GearHash); if ok then gh = a or 0 end end
  local n = NP(); local names = n and n.API and n.API.KnownNames and ns.Pcall(n.API.KnownNames) or {}
  local lv = n1((ns.Pcall(_G.UnitLevel, "player"))) or 0
  return ("%d:%d:%d:%d:%d"):format(pts, th, gh, #names, lv)
end
function Th.Check()
  local now = signature()
  if sig == now then return false end
  sig = now
  if Tip() then Tip().Invalidate() end
  stats = nil
  if ns.LabFacts and ns.LabFacts.Clear then pcall(ns.LabFacts.Clear) end
  if Th.last then   -- a theory was built: keep it current (sliced). In a fight nothing is read: look again a little later.
    Th.stale = true
    if not Th.Start() then sig = nil; local Ev = AzerothMentor5NS.Ev; if Ev and Ev.Coalesce then Ev.Coalesce("labtheory", 15, function() pcall(Th.Check) end) end end
  end
  return true
end
function Th.OnEvent()
  if not listening then return end
  local Ev = AzerothMentor5NS.Ev
  if Ev and Ev.Coalesce then Ev.Coalesce("labtheory", 3, function() pcall(Th.Check) end) end
end
function Th.Listen()
  if listening then return end
  listening = true; sig = signature()
  local Ev = AzerothMentor5NS.Ev
  if Ev and Ev.On then for _, e in ipairs({ "CHARACTER_POINTS_CHANGED", "TRAIT_CONFIG_UPDATED", "PLAYER_TALENT_UPDATE", "PLAYER_EQUIPMENT_CHANGED" }) do Ev.On(e, "labtheory", Th.OnEvent) end end
end

-- ---------------------------------------------------------------------------------------------------------------------
-- 8. the report (text; also what Copy copies)
-- ---------------------------------------------------------------------------------------------------------------------
local function ruleLine(r)
  local n = NP(); local Pr = n and n.Profiles
  if Pr and Pr.RuleToLine then local ok, l = pcall(Pr.RuleToLine, r); if ok then return l end end
  local p = { r.spell or "item" }
  local ks = {}; for k in pairs(r) do if k ~= "spell" then ks[#ks + 1] = k end end; table.sort(ks)
  for _, k in ipairs(ks) do local v = r[k]; p[#p + 1] = k .. "=" .. (type(v) == "table" and table.concat(v, ":") or tostring(v)) end
  return table.concat(p, " ; ")
end
Th.RuleLine = ruleLine
function Th.StatLines(st)
  local o = {}
  local function a(label, v, f) if v then o[#o + 1] = ("  %s: " .. (f or "%s")):format(label, v) end end
  a("Level", st.level, "%d")
  if st.str then o[#o + 1] = ("  Strength %d, Agility %d, Stamina %d, Intellect %d, Spirit %d"):format(st.str or 0, st.agi or 0, st.sta or 0, st.int or 0, st.spi or 0) end
  a("Attack power", st.ap, "%d"); a("Ranged attack power", st.rap, "%d")
  local sp = {}; for sch, v in pairs(st.sp or {}) do sp[#sp + 1] = ("%s %d"):format(sch, v) end; table.sort(sp)
  if #sp > 0 then o[#o + 1] = "  Spell power: " .. table.concat(sp, ", ") end
  local sc = {}; for sch, v in pairs(st.scrit or {}) do sc[#sc + 1] = ("%s %.1f%%"):format(sch, v) end; table.sort(sc)
  if #sc > 0 then o[#o + 1] = "  Spell crit: " .. table.concat(sc, ", ") end
  a("Healing power", st.healp, "%d"); a("Melee crit", st.crit, "%.1f%%"); a("Ranged crit", st.rcrit, "%.1f%%")
  a("Melee hit bonus", st.hit, "%.1f%%"); a("Spell hit bonus", st.shit, "%.1f%%"); a("Haste", st.haste, "%.1f%%")
  if st.mhLo then o[#o + 1] = ("  Weapon: %.0f to %.0f every %.2f s"):format(st.mhLo, st.mhHi, st.mhSpeed or 0) end
  if st.rLo then o[#o + 1] = ("  Ranged or wand: %.0f to %.0f every %.2f s"):format(st.rLo, st.rHi, st.rSpeed or 0) end
  a("Mana regeneration per second", st.regen, "%.1f"); a("While casting", st.regenC, "%.1f")
  o[#o + 1] = ("  Miss chance, same level: spells %.0f%%, melee %.1f%%. Three levels above: spells %.0f%%, melee %.1f%%."):format(Th.Miss("spell", st, 0), Th.Miss("melee", st, 0), Th.Miss("spell", st, 3), Th.Miss("melee", st, 3))
  o[#o + 1] = "  Readable here: " .. (#(st.read or {}) > 0 and table.concat(st.read, ", ") or "nothing")
  o[#o + 1] = "  NOT readable here (an assumption is used, or the stat is left out): " .. (#(st.missing or {}) > 0 and table.concat(st.missing, ", ") or "none")
  return o
end
function Th.Lines(res)
  res = res or Th.last
  local o = {}
  if not res then
    o[1] = Th.Busy() and ("Building: " .. tostring(Th.progress and Th.progress.label or "...")) or "No theory built yet. Press Build: Mentor reads your spell and talent tooltips and your character sheet, and works out a rotation from them."
    if Th.err then o[#o + 1] = "Last try: " .. tostring(Th.err) end
    return o
  end
  o[#o + 1] = ("THEORY for %s %s, level %s. %d second fight, %s enemy. ESTIMATES from tooltips and your character sheet, not measurements."):format(tostring(res.class), tostring(res.specName or res.specKey or ""), tostring(res.level), floor(res.T + 0.5), (res.packs or 1) > 1.2 and ("%.1f"):format(res.packs) or "one")
  o[#o + 1] = ("You are %s-limited at this fight length%s."):format(res.limit, res.freeDps and res.simDps and (" (%.1f damage per second; %.1f with a bottomless resource)"):format(res.simDps, res.freeDps) or "")
  if Th.stale then o[#o + 1] = "Your talents, spells, level or gear changed since this was built: it is being rebuilt." end
  for _, nn in ipairs(res.notes or {}) do o[#o + 1] = nn end
  o[#o + 1] = ""; o[#o + 1] = "SPELLS (expected value per cast with your crit and hit; per second of cast or global cooldown time; per point of resource):"
  for _, r in ipairs(res.rows or {}) do if r.per > 0 then
    local ev = r.f.ev or {}
    o[#o + 1] = ("  %s: %s %s per cast, %s per second, %s per %s, %s-limited (%s confidence; crit %.1f%% x%.2f, hit %.0f%%%s)"):format(r.name, fmt(r.per), r.dpc > 0 and "damage" or "healing", fmt(r.dps), fmt(r.dpr),
      (r.ctype or "resource"):lower(), r.limit, tostring(r.conf or "mid"), ev.crit or 0, ev.critMult or 1, (ev.hit or 1) * 100, r.f.coef and (r.f.coef.calibrated and "; spell power coefficient measured" or "; spell power coefficient assumed") or "")
    for _, t in ipairs(r.m.talents or {}) do o[#o + 1] = "      talent: " .. t end
    for _, t in ipairs(r.f.note or {}) do o[#o + 1] = "      note: " .. t end
  end end
  o[#o + 1] = ""; o[#o + 1] = ("SUGGESTED LIST (%s%s):"):format(tostring(res.source), res.simDps and (", %.1f damage per second in the simulator"):format(res.simDps) or ", not simulated")
  for i, r in ipairs(res.list or {}) do o[#o + 1] = ("  %d. %s"):format(i, ruleLine(r)); o[#o + 1] = "      " .. tostring(res.why and res.why[i] or "") end
  if res.tuned and #res.tuned > 0 then o[#o + 1] = ("  Tuned by the simulator (%+.1f%%): %s%s"):format((res.tunedGain or 0) * 100, table.concat(res.tuned, "; "), res.tunedKept and ". NOT all taken: buffs, guide rows, finisher points and melee-only rows are kept as theory set them (the simulator cannot value those)" or "") end
  if res.info and #(res.info.skipped or {}) > 0 then o[#o + 1] = ""; o[#o + 1] = "LEFT OUT:"; for _, s in ipairs(res.info.skipped) do o[#o + 1] = "  " .. s end end
  if res.cands then
    o[#o + 1] = ""; o[#o + 1] = "LISTS COMPARED in the simulator (same fights, tooltip numbers):"
    for _, c in ipairs(res.cands) do o[#o + 1] = ("  %s: %s"):format(c.name, c.dps and ("%.1f damage per second (plus or minus %.1f)"):format(c.dps, (c.se or 0) * 1.96) or ("failed: " .. tostring(c.err))) end
  end
  if res.weights then
    o[#o + 1] = ""; o[#o + 1] = ("STAT WEIGHTS for this list (ESTIMATES; base %.1f damage per second):"):format(res.weightBase or 0)
    for _, w in ipairs(res.weights) do
      o[#o + 1] = ("  +%d %s: %+.2f damage per second (%+.2f%%), so +1 is about %+.3f"):format(w.amount, w.label, w.gain, w.rel * 100, w.per1)
    end
    o[#o + 1] = "  A weight below zero means a threshold in the list (a mana or rage gate) no longer fits that stat: build again after such a gear change."
    o[#o + 1] = "  Stamina: n/a (no damage). Intellect counts as 15 mana per point only; its crit share is not known here. Spirit scales your regeneration in proportion (an approximation)."
    o[#o + 1] = "  Spell power uses each spell's coefficient: measured when Mentor has seen the tooltip number move with your spell power, else the cast-time rule (assumed)."
    if res.whatIf then
      local p = {}; for k, v in pairs(res.whatIf.d) do p[#p + 1] = ("%+g %s"):format(v, k) end; table.sort(p)
      o[#o + 1] = ("  WHAT IF %s: %.1f -> %.1f damage per second (%+.2f%%)"):format(table.concat(p, ", "), res.whatIf.base, res.whatIf.dps, res.whatIf.base > 0 and (res.whatIf.dps / res.whatIf.base - 1) * 100 or 0)
    end
  end
  o[#o + 1] = ""; o[#o + 1] = "YOUR STATS:"
  for _, l in ipairs(Th.StatLines(res.stats or {})) do o[#o + 1] = l end
  local mm = Th.Mismatches()
  o[#o + 1] = ""; o[#o + 1] = "TOOLTIP AGAINST YOUR FIGHTS:"
  if #mm == 0 then o[#o + 1] = "  No mismatch found (needs 10 measured samples of a spell)." end
  for _, x in ipairs(mm) do o[#o + 1] = "  " .. x.text end
  local soon = res.soon or (Tip() and Tip().Soon()) or {}
  o[#o + 1] = ""; o[#o + 1] = ("COMING SOON, tooltip text not understood yet (%d):"):format(#soon)
  for _, s in ipairs(soon) do o[#o + 1] = ("  [%s] %s: %s"):format(s.kind, tostring(s.from), tostring(s.text)) end
  local sg = res.specKey and Th.Suggested(res.specKey)
  o[#o + 1] = ""; o[#o + 1] = "In use: " .. (sg and ((sg.state == "applied" and "this theory list was applied as the suggested list" or "theory list in use by itself (the guide has no spell you know)") .. (Th.Active(res.specKey) and "." or ", but it is waiting: your own list wins, or your level band or talents changed.")) or "no. Press Apply to make this the suggested list (your own list and lists proven in fights still win).")
  return o
end
function Th.Report(whatIf)
  local res = Th.last
  if whatIf or not res then local r, why = Th.BuildNow(whatIf); if r then res = r elseif not res then return "Theory report: " .. tostring(why) end end
  return table.concat(Th.Lines(res), "\n")
end

-- let the NextPress engine see the suggested list (the engine does not know Mentor's namespace), like Lab/Versions does
do local n = NP(); if n then n.LabTheory = Th end end

AzerothMentor5NS.Mark("Lab/Theory")

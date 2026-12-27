-- Rotation Lab, model layer (LAB_DESIGN.md 2(b), patches 5 and 9): a class-generic discrete-event fight simulator.
-- It plays a NextPress rule list (the DSL rows of NextPress/Profiles.lua) against measured Facts (ns.LabFacts) and returns
-- the predicted damage per second, or the seconds per kill including recovery (levelling objective).
-- Nothing runs at load time: the file only defines functions. No class-specific code: everything comes from Facts and the rows.
--
-- WHY A SMALL EVALUATOR AND NOT THE REAL NextPress.Engine: the real engine reads GetTime, NP.db, NP.API and hidden-aura
-- fallbacks, so driving it means swapping NP.API for every candidate (np_sim.lua does this) - slow, global, and unsafe while the
-- player is in the world. The evaluator below follows the engine's rule semantics ("first row that passes, in list order")
-- for the fields that matter to damage, with the auras always readable (the sim knows the truth).
--
-- RULE FIELDS MODELED
--   spell, item (r.item id or id list -> ns.LabFacts.Item(id); unknown item = row ignored), off, cd (major-cooldown flag,
--   opts.useCDs), aoe / st (aoe = this fight has 2+ mobs), combat (combat=false rows never fire in a fight; their buff is
--   assumed precast), notKnown / needKnown (known = Facts know the spell), minLevel / maxLevel (Player.level),
--   pmin / spare / pbelow (any power type), manaBelow / manaAbove (mana %), cpMin / cpMax (a COMBO pool when the player
--   has one), exec / execBlind / tAbove (target health %), buff / debuff / debuffAny / dur / refresh / stack (auras with
--   duration, stacks, DoT ticks and clipping), need (a target debuff must be up), needBuff, maxStack, proc / react (the
--   button lights up: Facts.procChance per cast of another spell, or Facts.litBelow = target health % below which it is lit;
--   with neither, a default 10% per cast), hpAbove (always passes: health is not modeled).
-- RULE FIELDS IGNORED (row treated as described)
--   heal, hpBelow, tier, hot, needHot, noSelfDebuff/noTargetDebuff (heal rows never fire, the others pass), form, behind,
--   creature (pass), imbue, pet=false, tooClose, shardsBelow (never fire in a fight), orBuff and buff groups,
--   @blizzard (Retail Blizzard pick: not modelable, skipped), note, lab fields, out-of-range / movement range checks.
-- FACTS FIELDS USED (see ns.LabFacts): Spell/Item: cast, gcd (0 = off the GCD), cd, charges, costs, dmg, sd, dot{total,dur,tick},
--   buff{dur,dmgMult,hasteMult} (a debuff row's buff means "target takes more damage" and is applied the same way),
--   procChance, litBelow, litDur, aoe, cdGroup (shared cooldown name, e.g. potions), gains{POWER=n} (e.g. a mana tap),
--   spendAll="COMBO" (finisher: damage scales with points spent / max). Fight: ttd{mean,sd}, idle, packs, auto, hp.
--   Player: level, power{TYPE={max,regen,regenCasting,perDamage,start}}, drinkSecs, hasteMult.
-- SIMPLIFICATIONS: health, threat, range, misses/crits beyond Facts sd, resists, pet AI are not modeled; mana uses the
--   simplified 5-second rule (regenCasting inside 5 s of the last mana spend); costs are paid at cast start; casts may
--   run into a movement window; DoTs hit the main target only; aoe spells scale by mobs / average packs.
local ns = AzerothMentor5NS.L4
ns = ns or {}
local LabSim = {}
ns.LabSim = LabSim

local floor, sqrt, log, cos, huge = math.floor, math.sqrt, math.log, math.cos, math.huge
local pairs, ipairs, type, tostring, next = pairs, ipairs, type, tostring, next
local clock = (_G.debugprofilestop and function() return _G.debugprofilestop() / 1000 end) or (os and os.clock) or function() return 0 end
LabSim.clock = clock

-- ---------------------------------------------------------------------------------------------------------------------
-- deterministic random numbers (Park-Miller; exact in doubles and in 64-bit integers, no bit ops)
-- ---------------------------------------------------------------------------------------------------------------------
local RM = 2147483647
local function seedOf(a, b, c) return ((floor(a) * 7919 + floor(b) * 104729 + floor(c) * 1299709) % (RM - 1)) + 1 end
local function rnd(s) local x = (s.x * 16807) % RM; s.x = x; return x / RM end
local function gauss(s) local u1 = rnd(s); local u2 = rnd(s); return sqrt(-2 * log(u1)) * cos(6.283185307179586 * u2) end
local function strHash(str) local h = 7; for i = 1, #str do h = (h * 31 + str:byte(i)) % 1000003 end return h end
LabSim.SeedOf, LabSim.Rnd, LabSim.Gauss, LabSim.Hash = seedOf, rnd, gauss, strHash
function LabSim.NewRng(a, b, c) return { x = seedOf(a or 1, b or 0, c or 0) } end

-- ---------------------------------------------------------------------------------------------------------------------
-- facts: ns.LabFacts, with an optional override table (used by the optimizer's bootstrap)
--   opts.facts = { spells = { [name] = facts|false }, items = { [id] = facts|false }, fight = {...}, player = {...},
--                  Spell = fn, Item = fn, OnUseGear = fn }
-- ---------------------------------------------------------------------------------------------------------------------
function LabSim.Facts(over)
  local LF = ns.LabFacts
  local o = over or {}
  local F = {}
  function F.spell(name)
    local m = o.spells; if m and m[name] ~= nil then return m[name] or nil end
    if o.Spell then local s = o.Spell(name); if s then return s end end
    if LF and LF.Spell then return LF.Spell(name) or nil end
  end
  function F.item(id)
    local m = o.items; if m and m[id] ~= nil then return m[id] or nil end
    if o.Item then local s = o.Item(id); if s then return s end end
    if LF and LF.Item then return LF.Item(id) or nil end
  end
  function F.gear()
    if o.OnUseGear then return o.OnUseGear() or {} end
    if LF and LF.OnUseGear then return LF.OnUseGear() or {} end
    return {}
  end
  F.fight = o.fight or (LF and LF.Fight and LF.Fight()) or nil
  F.player = o.player or (LF and LF.Player and LF.Player()) or nil
  return F
end

-- a spell the character has: Facts know an id, a measured or parsed effect, or say known = true
local function knownFacts(f)
  if not f or f.known == false then return false end
  return f.known == true or f.id ~= nil or f.dmg ~= nil or f.dot ~= nil or f.buff ~= nil or (f.kind ~= nil and f.kind ~= "util") or f.item ~= nil
end
LabSim.Known = knownFacts

-- ---------------------------------------------------------------------------------------------------------------------
-- compile a rule list into entries (facts resolved once per Run)
-- ---------------------------------------------------------------------------------------------------------------------
local NEVER = { heal = true, hpBelow = true, hot = true, imbue = true, tooClose = true, shardsBelow = true, needHot = true }
local function firstItem(it) if type(it) == "table" then return it[1] end return it end

local function compile(rules, F)
  local player = F.player or {}
  local level = player.level
  local known = {}
  local function isKnown(name)
    local k = known[name]
    if k == nil then k = knownFacts(F.spell(name)); known[name] = k end
    return k
  end
  local list, procs = {}, {}
  for i, r in ipairs(rules or {}) do
    local e = { r = r, i = i }
    local f, name
    if r.item and not r.spell then
      local id = firstItem(r.item)
      if type(r.item) == "table" then   -- first item of the list the Facts know (the engine picks the first one in your bags)
        for _, x in ipairs(r.item) do local g = F.item(x); if g then id = x; break end end
      end
      f = id and F.item(id); name = "item:" .. tostring(id)
      if not f then e.never = "item unknown" end
    elseif r.spell then
      name = r.spell; f = F.spell(name)
      if r.spell == "@blizzard" then e.never = "Blizzard pick (not modelable)"
      elseif not knownFacts(f) then e.never = "not known" end
    else e.never = "empty row" end
    e.name, e.f = name, f
    if not e.never then
      if r.combat == false then e.never = "out of combat only"
      elseif r.pet == false then e.never = "pet call"
      elseif r.notKnown and isKnown(r.notKnown) then e.never = "has " .. tostring(r.notKnown)
      elseif r.needKnown and not isKnown(r.needKnown) then e.never = "needs " .. tostring(r.needKnown)
      elseif level and r.minLevel and level < r.minLevel then e.never = "below level"
      elseif level and r.maxLevel and level > r.maxLevel then e.never = "above level"
      elseif r.tier and r.tier ~= "" and not (r.item and f and (f.buff or f.dmg)) then e.never = "defensive / heal tier"
      else for k in pairs(NEVER) do if r[k] ~= nil and r[k] ~= false then e.never = "not modeled: " .. k; break end end end
    end
    -- precast: long buffs (5 min+) and out-of-combat buff rows are up at the pull when the character has the spell
    local bname = r.buff or (f and f.buff and not r.debuff and name) or nil
    if bname and f and knownFacts(f) and not r.off and ((r.dur or (f.buff and f.buff.dur) or 0) >= 300 or r.combat == false) then
      local ok = not (r.notKnown and isKnown(r.notKnown)) and not (r.needKnown and not isKnown(r.needKnown))
        and not (level and r.minLevel and level < r.minLevel) and not (level and r.maxLevel and level > r.maxLevel)
      if ok then e.precast = true end
    end
    if f then
      e.cast = f.cast or 0
      e.gcd = f.gcd; if e.gcd == nil then e.gcd = 1.5 end
      if r.item and not r.spell and f.gcd == nil then e.gcd = 0 end   -- items are off the GCD unless the Facts say otherwise
      e.cd = f.cd or 0
      e.charges = (f.charges and f.charges > 1) and f.charges or nil
      e.cdGroup = f.cdGroup
      local cs = {}
      for t, n in pairs(f.costs or {}) do if type(n) == "number" and n > 0 then cs[#cs + 1] = { t = t, n = n } end end
      table.sort(cs, function(a, b) return a.t < b.t end)
      e.costs = cs
      e.dmg, e.sd = f.dmg, f.sd
      e.aoeScale = (r.aoe or f.aoe) and true or nil
      if f.channel and f.dot and (f.dot.total or 0) > 0 then
        -- 5.0.187: a channel keeps you casting for its whole length and its damage arrives during it. It was modelled as an instant damage-over-time, so a channel
        -- with no "keep the debuff up" rule (Rain of Fire, Mind Flay) was recast every global cooldown and every recast threw the running ticks away: about 0 damage.
        local dur = f.dot.dur or r.dur or 3
        if e.cast < dur then e.cast = dur end
        e.dmg = (e.dmg or 0) + f.dot.total
      elseif f.dot and (f.dot.total or 0) > 0 then
        local dur = f.dot.dur or r.dur or 15; local tick = f.dot.tick or 3
        if tick <= 0 then tick = 3 end
        local nT = floor(dur / tick + 1e-6); if nT < 1 then nT = 1 end
        e.dot = { dur = nT * tick, tick = tick, per = f.dot.total / nT }
      end
      e.debuffName = r.debuff or (e.dot and name) or nil
      e.auraDur = r.dur or (e.dot and e.dot.dur) or (f.buff and f.buff.dur) or 15
      if f.buff then e.buffName = r.buff or r.debuff or name; e.buffDur = f.buff.dur or r.dur or 10; e.dmgMult = f.buff.dmgMult or 1; e.hasteMult = f.buff.hasteMult or 1
      elseif r.buff then e.buffName = r.buff; e.buffDur = r.dur or 10; e.dmgMult = 1; e.hasteMult = 1 end
      if e.buffName and r.debuff and f.buff then e.buffName = "debuff:" .. r.debuff end
      e.gains = f.gains; e.spendAll = f.spendAll
      if r.proc or r.react then
        e.lit = true; e.litBelow = f.litBelow; e.litDur = f.litDur or 10
        e.procChance = f.procChance or ((not f.litBelow) and 0.1) or nil
        if e.procChance and not e.never then procs[#procs + 1] = e end
      end
      e.h = strHash(name)
    end
    list[#list + 1] = e
  end
  return list, procs
end
LabSim.Compile = compile

-- per-row view for the optimizer: { live = can ever fire in a fight, name, mana = costs mana, dot, debuff, buff, why }
function LabSim.Rows(rules, opts)
  local F = LabSim.Facts(opts and opts.facts)
  local list = compile(rules, F)
  local out = {}
  for i, e in ipairs(list) do
    out[i] = { live = not e.never, why = e.never, name = e.name, f = e.f, dot = e.dot ~= nil, debuff = e.debuffName ~= nil,
      buff = e.buffName ~= nil, mana = false, dmg = e.dmg, precast = e.precast }
    for _, c in ipairs(e.costs or {}) do if c.t == "MANA" then out[i].mana = true end end
  end
  return out
end

-- ---------------------------------------------------------------------------------------------------------------------
-- one fight
-- ---------------------------------------------------------------------------------------------------------------------
local S = {}          -- the fight state (reused, no garbage per fight)
local auras = {}      -- name -> { exp, stacks, per, nextTick, tick, dmgMult, hasteMult, isDot }
local auraList = {}
local cdAt, groupAt, litAt, chargesN = {}, {}, {}, {}
local pools, pmax, pregen, pregenC, pperDmg = {}, {}, {}, {}, {}
local poolNames = {}
local function wipe(t) for k in pairs(t) do t[k] = nil end end

local function getAura(name)
  local a = auras[name]
  if not a then a = { exp = 0, stacks = 0 }; auras[name] = a; auraList[#auraList + 1] = a end
  return a
end
local function auraLeft(name) local a = auras[name]; if a and a.exp > S.t then return a.exp - S.t, a.stacks end return 0, 0 end
local function dmgMult()
  local m = 1
  for i = 1, #auraList do local a = auraList[i]; if a.dmgMult and a.exp > S.t then m = m * a.dmgMult end end
  return m
end
local function hasteMult()
  local m = S.haste
  for i = 1, #auraList do local a = auraList[i]; if a.hasteMult and a.exp > S.t then m = m * a.hasteMult end end
  return m
end
local function addDmg(x)
  if x <= 0 then return end
  S.dmg = S.dmg + x
  for i = 1, #poolNames do local p = poolNames[i]; local k = pperDmg[p]; if k then local v = pools[p] + k * x; if v > pmax[p] then v = pmax[p] end pools[p] = v end end
  if S.hp and not S.dead and S.dmg >= S.hp then S.dead = true; S.deathT = S.t end
end
local function regenRate(p)
  local r = pregen[p] or 0
  if p == "MANA" and pregenC[p] and (S.t - S.lastManaSpend) < 5 then r = pregenC[p] end
  local k = pperDmg[p]; if k then r = r + k * S.auto end
  return r
end
-- move time forward to t1 without any player action: regen, auto damage, DoT ticks
local function segment(t1)
  local dt = t1 - S.t
  if dt <= 0 then return end
  for i = 1, #poolNames do
    local p = poolNames[i]
    local r = pregen[p] or 0
    if p == "MANA" and pregenC[p] then
      local free = S.lastManaSpend + 5
      if S.t < free then local a = (free < t1 and free or t1) - S.t; r = (pregenC[p] * a + (pregen[p] or 0) * (dt - a)) / dt end
    end
    if r ~= 0 then local v = pools[p] + r * dt; if v > pmax[p] then v = pmax[p] end if v < 0 then v = 0 end pools[p] = v end
  end
  if S.auto > 0 then
    local x = S.auto * dt * dmgMult()
    if S.hp and not S.dead and S.dmg + x >= S.hp then local need = S.hp - S.dmg; S.t = S.t + dt * need / x; addDmg(need); S.dmg = S.hp; return end
    addDmg(x)
  end
  S.t = t1
end
local function advance(t1)
  if t1 > S.endT then t1 = S.endT end
  while not S.dead do
    local nt, nd = huge, nil
    for i = 1, #auraList do local a = auraList[i]; if a.isDot and a.exp > S.t - 1e-9 and a.nextTick <= a.exp + 1e-9 and a.nextTick < nt then nt, nd = a.nextTick, a end end
    if not nd or nt > t1 then break end
    segment(nt); if S.dead then return end
    S.t = nt
    addDmg(nd.per * (nd.stacks > 0 and nd.stacks or 1))
    nd.nextTick = nd.nextTick + nd.tick
  end
  if not S.dead then segment(t1) end
end

local function targetPct()
  if S.hp then local v = 100 * (1 - S.dmg / S.hp); return v < 0 and 0 or v end
  local v = 100 * (1 - S.t / S.ttd); return v < 0 and 0 or v
end
-- the time when the target falls below pct (only known ahead of time in the fixed-length dps fight)
local function pctTime(pct) if S.hp then return nil end return S.ttd * (1 - pct / 100) end

local wake
local function soon(t) if t and t > S.t and t < wake then wake = t end end
local function resWake(p, need)
  local have = pools[p]
  local r = regenRate(p)
  if r > 0 then soon(S.t + (need - have) / r + 1e-3) end
  if p == "MANA" and pregenC[p] then soon(S.lastManaSpend + 5) end
end
local function power(p) return pools[p] end
local function manaPct() local m = pools.MANA; if not m then return nil end return m / pmax.MANA * 100 end

local function lit(e)
  if e.litBelow and targetPct() < e.litBelow then return true end
  local u = litAt[e.name]; return u ~= nil and u > S.t
end

-- does row e fire now? (the engine's E.Check for the modeled fields)
local function check(e)
  if e.never then return false end
  local r = e.r
  if r.off then return false end
  if r.cd and not S.useCDs then return false end
  if r.aoe and not S.aoe then return false end
  if r.st and S.aoe then return false end
  -- resources
  local cs = e.costs
  for i = 1, #cs do local c = cs[i]; local v = pools[c.t]; if v and v < c.n then resWake(c.t, c.n); return false end end
  if r.pmin then local v = power(r.pmin[1]); if v and v < r.pmin[2] then resWake(r.pmin[1], r.pmin[2]); return false end end
  if r.spare then local v = power(r.spare[1]); if not v or v < r.spare[2] then if v then resWake(r.spare[1], r.spare[2]) end return false end end
  if r.pbelow then local v = power(r.pbelow[1]); if not v or v >= r.pbelow[2] then return false end end
  if r.manaBelow then local v = manaPct(); if not v or v >= r.manaBelow then return false end end
  if r.manaAbove then local v = manaPct(); if v and v <= r.manaAbove then resWake("MANA", (r.manaAbove + 0.5) / 100 * pmax.MANA); return false end end
  if r.cpMin then local v = pools.COMBO; if not v or v < r.cpMin then return false end end
  if r.cpMax then local v = pools.COMBO; if v and v > r.cpMax then return false end end
  -- target health
  if r.exec then if targetPct() >= r.exec then soon(pctTime(r.exec)); return false end end
  if r.tAbove then if targetPct() <= r.tAbove then return false end end
  -- lights / procs
  if r.needBuff then
    if auraLeft(r.needBuff) <= 0 and not (r.proc and lit(e)) then return false end
  elseif e.lit then
    if not lit(e) then if e.litBelow then soon(pctTime(e.litBelow)) end return false end
  end
  -- auras
  if e.buffName and r.buff then
    local left, n = auraLeft(e.buffName)
    if left > (r.refresh or 0) and (not r.stack or n >= r.stack) then soon(S.t + left - (r.refresh or 0) + 1e-3); return false end
  end
  if r.debuff then
    local left, n = auraLeft(r.debuff)
    if r.stack then
      if n >= r.stack and left > (r.refresh or 0) then soon(S.t + left - (r.refresh or 0) + 1e-3); return false end
    elseif left > (r.refresh or 0) then soon(S.t + left - (r.refresh or 0) + 1e-3); return false end
  end
  if r.need then if auraLeft(r.need) <= 0 then return false end end
  if r.maxStack then local _, n = auraLeft(e.debuffName or e.name); if n >= r.maxStack then return false end end
  -- cooldowns (charges: usable while a charge is left)
  if e.charges then
    if (chargesN[e.name] or e.charges) <= 0 then soon(cdAt[e.name]); return false end
  else
    local c = cdAt[e.name]; if c and c > S.t + 1e-9 then soon(c); return false end
  end
  if e.cdGroup then local g = groupAt[e.cdGroup]; if g and g > S.t + 1e-9 then soon(g); return false end end
  return true
end

local function choose(list)
  wake = S.t + 1.0
  for i = 1, #list do local e = list[i]; if check(e) then return e end end
  return nil
end

-- the spell lands (cast finished, or instant)
local function land(e, procList, spent, rngs)
  if S.dead or S.t >= S.endT then return end
  local m = dmgMult()
  local f = e.f
  if e.dmg then
    local x = e.dmg
    if e.sd and e.sd > 0 then x = x + e.sd * gauss(rngs[e.h]); if x < 0 then x = 0 end end
    if e.aoeScale then x = x * S.mobs / S.packs end
    if e.spendAll and spent then x = x * spent end
    addDmg(x * m)
  end
  if e.dot then
    local a = getAura(e.debuffName)
    local up = a.exp > S.t
    a.isDot, a.tick, a.per = true, e.dot.tick, e.dot.per * m
    if (e.r.stack or e.r.maxStack) and up then local cap = e.r.stack or e.r.maxStack; a.stacks = a.stacks < cap and a.stacks + 1 or cap else a.stacks = 1 end
    a.exp = S.t + e.dot.dur
    a.nextTick = S.t + e.dot.tick       -- recast while up: the running tick is lost (clipping)
  elseif e.debuffName then
    local a = getAura(e.debuffName)
    local up = a.exp > S.t
    if (e.r.stack or e.r.maxStack) and up then local cap = e.r.stack or e.r.maxStack; a.stacks = a.stacks < cap and a.stacks + 1 or cap else a.stacks = 1 end
    a.exp = S.t + e.auraDur
  end
  if e.buffName then
    local a = getAura(e.buffName)
    if e.r.stack and a.exp > S.t then a.stacks = a.stacks < e.r.stack and a.stacks + 1 or e.r.stack else a.stacks = 1 end
    a.exp = S.t + e.buffDur
    a.dmgMult = (e.dmgMult ~= 1) and e.dmgMult or nil
    a.hasteMult = (e.hasteMult ~= 1) and e.hasteMult or nil
  end
  if e.gains then for p, n in pairs(e.gains) do if pools[p] then local v = pools[p] + n; if v > pmax[p] then v = pmax[p] end pools[p] = v end end end
  if e.lit then litAt[e.name] = nil end
  for i = 1, #procList do
    local pe = procList[i]
    if pe.name ~= e.name and rnd(rngs[pe.h]) < pe.procChance then litAt[pe.name] = S.t + pe.litDur end
  end
  if f then S.casts[e.name] = (S.casts[e.name] or 0) + 1 end
end

local function installPools(cfg)
  wipe(pools); wipe(pmax); wipe(pregen); wipe(pregenC); wipe(pperDmg)
  for i = #poolNames, 1, -1 do poolNames[i] = nil end
  for i, p in ipairs(cfg.names) do
    poolNames[i] = p
    pmax[p], pregen[p], pregenC[p], pperDmg[p] = cfg.max[p], cfg.regen[p], cfg.regenC[p], cfg.perDmg[p]
  end
  S.poolStart, S.useCDs = cfg.start, cfg.useCDs
end

-- fight i: everything drawn here comes from the fight's own stream, so every rule list sees the same fight (common random numbers)
local function setupFight(i, seed, fight, player, objective, refDps, rngs, list)
  local rs = { x = seedOf(seed, i, 1) }
  local ttd = fight.ttd or {}
  local mean, sd = ttd.mean or 20, ttd.sd or 0
  local t = mean
  if sd > 0 then
    for _ = 1, 12 do t = mean + sd * gauss(rs); if t >= 3 then break end end
  end
  if t < 3 then t = 3 end
  S.ttd = t
  local packs = fight.packs or 1; if packs < 1 then packs = 1 end
  local extra = packs - 1; local k = floor(extra); if rnd(rs) < extra - k then k = k + 1 end
  S.mobs, S.packs = 1 + k, packs
  S.aoe = S.mobs >= 2
  S.idle = fight.idle or 0; if S.idle > 0.9 then S.idle = 0.9 end
  S.phase = rnd(rs) * 10
  S.auto = fight.auto or 0
  S.haste = player.hasteMult or 1
  S.t, S.dmg, S.dead, S.deathT = 0, 0, false, nil
  S.lastManaSpend = -99
  if objective == "spk" then
    S.hp = (fight.hp and fight.hp > 0) and fight.hp or (t * refDps)
    if S.hp <= 0 then S.hp = 1 end
    S.endT = (fight.cap or 600)
  else S.hp = nil; S.endT = t end
  wipe(cdAt); wipe(groupAt); wipe(litAt); wipe(chargesN)
  for _, a in ipairs(auraList) do a.exp = 0; a.stacks = 0; a.dmgMult = nil; a.hasteMult = nil; a.isDot = nil end
  for _, p in ipairs(poolNames) do pools[p] = S.poolStart[p] end
  for _, e in ipairs(list) do if e.h and not rngs[e.h] then rngs[e.h] = { x = 1 } end end
  for h, r in pairs(rngs) do r.x = seedOf(seed, i, h + 7) end
  -- precast long buffs
  for _, e in ipairs(list) do
    if e.precast and e.buffName then
      local a = getAura(e.buffName); a.exp = huge; a.stacks = 1
      a.dmgMult = (e.dmgMult and e.dmgMult ~= 1) and e.dmgMult or nil
      a.hasteMult = (e.hasteMult and e.hasteMult ~= 1) and e.hasteMult or nil
    end
  end
end

-- returns the time until the end of the movement window we are in, or nil
local function moving()
  if S.idle <= 0 then return nil end
  local x = (S.t - S.phase) % 10
  local w = S.idle * 10
  if x < w then return S.t + (w - x) end
end

local function fightOnce(list, procList, opts, rngs)
  local guard = 0
  local latency = opts.latency or 0.05
  local maxDec = opts.maxDecisions or 5000
  while S.t < S.endT and not S.dead and guard < maxDec do
    guard = guard + 1
    local mv = moving()
    if mv then advance(mv)
    else
      local e = choose(list)
      if e then
        local t0 = S.t
        local h = hasteMult()
        -- pay
        local spent
        for _, c in ipairs(e.costs) do
          if pools[c.t] then pools[c.t] = pools[c.t] - c.n; if c.t == "MANA" then S.lastManaSpend = S.t end end
        end
        if e.spendAll and pools[e.spendAll] then spent = pools[e.spendAll] / (pmax[e.spendAll] or 1); pools[e.spendAll] = 0 end
        -- cooldowns start at the press
        if e.charges then
          local n = (chargesN[e.name] or e.charges) - 1; chargesN[e.name] = n
          if not cdAt[e.name] or cdAt[e.name] <= S.t then cdAt[e.name] = S.t + e.cd end
        elseif e.cd > 0 then cdAt[e.name] = S.t + e.cd end
        if e.cdGroup then groupAt[e.cdGroup] = S.t + (e.cd > 0 and e.cd or 60) end
        local castT = e.cast / h
        if castT > 0 then advance(S.t + castT) end
        land(e, procList, spent, rngs)
        local g = 0
        if e.gcd > 0 then g = e.gcd / h; if g < 1 then g = 1 end end
        local free = t0 + g; if free < S.t then free = S.t end
        advance(free + latency)
      else
        local w = wake
        if w <= S.t then w = S.t + 0.05 end
        advance(w)
      end
      -- charges come back one at a time
      if next(chargesN) then
        for _, e2 in ipairs(list) do
          if e2.charges and chargesN[e2.name] and chargesN[e2.name] < e2.charges and cdAt[e2.name] and cdAt[e2.name] <= S.t then
            chargesN[e2.name] = chargesN[e2.name] + 1
            cdAt[e2.name] = (chargesN[e2.name] < e2.charges) and (cdAt[e2.name] + e2.cd) or nil
          end
        end
      end
    end
  end
  if not S.dead then advance(S.endT) end
end

-- ---------------------------------------------------------------------------------------------------------------------
-- LabSim.Run(rules, opts) -> result
--   opts: seed (1), fights (200), objective "dps"|"spk", facts (override table, see LabSim.Facts), maxSeconds (budget, nil = none),
--         refDps (spk: mob health = sampled ttd x refDps; default Fight.hp, else Fight.dps, else this list's own dps),
--         useCDs (true), latency (0.05 s per press), onFight(i) (called after each fight; the optimizer yields there)
--   result: { dps, sd, se, n, perFight = {dps per fight}, spk, spkSd, perSpk = {seconds per kill incl. recovery}, objective,
--             score (higher is better: dps, or -spk), casts = { [name] = casts per fight } }
--   returns nil, reason when there are no Facts.
-- ---------------------------------------------------------------------------------------------------------------------
function LabSim.Run(rules, opts)
  opts = opts or {}
  local F = opts._F or LabSim.Facts(opts.facts)
  local fight, player = F.fight, F.player
  if not fight or not player then return nil, "no facts" end
  local objective = opts.objective == "spk" and "spk" or "dps"
  local seed = floor(opts.seed or 1)
  local n = floor(opts.fights or 200); if n < 1 then n = 1 end
  local refDps = opts.refDps or fight.dps
  if objective == "spk" and not (fight.hp and fight.hp > 0) and not (refDps and refDps > 0) then
    local r0 = LabSim.Run(rules, { seed = seed, fights = n < 50 and n or 50, facts = opts.facts, _F = F, useCDs = opts.useCDs, latency = opts.latency, onFight = opts.onFight })
    refDps = (r0 and r0.dps > 0) and r0.dps or 1
  end
  local list, procList = compile(rules, F)
  -- pools: a per-Run config, installed again before every fight (a time-sliced optimizer may run another Run between two fights)
  local cfg = { names = {}, max = {}, regen = {}, regenC = {}, perDmg = {}, start = {}, useCDs = opts.useCDs ~= false }
  for p, d in pairs(player.power or {}) do
    if type(d) == "table" and (d.max or 0) > 0 then
      cfg.names[#cfg.names + 1] = p
      cfg.max[p], cfg.regen[p], cfg.regenC[p], cfg.perDmg[p] = d.max, d.regen, d.regenCasting, d.perDamage
      cfg.start[p] = d.start or ((d.perDamage or p == "COMBO") and 0) or d.max
    end
  end
  table.sort(cfg.names)
  local rngs = {}
  local perFight, perSpk = {}, {}
  local casts = {}
  local sum, sum2, ssum, ssum2 = 0, 0, 0, 0
  local t0 = opts.maxSeconds and clock()
  local done = 0
  local drink = player.drinkSecs or 0
  for i = 1, n do
    installPools(cfg)
    setupFight(i, seed, fight, player, objective, refDps or 1, rngs, list)
    S.casts = casts
    fightOnce(list, procList, opts, rngs)
    local dur = S.dead and S.deathT or S.endT
    if not dur or dur <= 0 then dur = 0.01 end
    local dps = S.dmg / dur
    local spk = dur
    if objective == "spk" and pools.MANA and pmax.MANA > 0 then
      local miss = S.poolStart.MANA - pools.MANA; if miss > 0 then spk = spk + miss / pmax.MANA * drink end
    end
    perFight[i], perSpk[i] = dps, spk
    sum, sum2, ssum, ssum2 = sum + dps, sum2 + dps * dps, ssum + spk, ssum2 + spk * spk
    done = i
    if opts.onFight then opts.onFight(i) end
    if t0 and clock() - t0 >= opts.maxSeconds then break end
  end
  local mean, smean = sum / done, ssum / done
  local var = done > 1 and (sum2 - done * mean * mean) / (done - 1) or 0; if var < 0 then var = 0 end
  local svar = done > 1 and (ssum2 - done * smean * smean) / (done - 1) or 0; if svar < 0 then svar = 0 end
  for k, v in pairs(casts) do casts[k] = v / done end
  return { dps = mean, sd = sqrt(var), se = sqrt(var / done), n = done, perFight = perFight, spk = smean, spkSd = sqrt(svar), perSpk = perSpk,
    objective = objective, score = objective == "spk" and -smean or mean, casts = casts, refDps = refDps, seed = seed }
end

do local n = ns; if n and n.Mark then n.Mark("Lab/Sim") end end

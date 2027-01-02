-- NextPress 2.0.0 - Engine: walks the active priority list top to bottom and returns the first rules that pass
-- (main icon, next icon, up-next queue). One engine for every version; what differs is only what the game lets
-- it read. Every condition has a fixed answer for "hidden" values (RULES.md, rule 4):
--   permissive (hidden = pass): cooldown ready, usable, in range, pmin, manaAbove, cpMax, tAbove, hpAbove, creature
--   strict     (hidden = fail): proc, react, spare, pbelow, manaBelow, cpMin, exec, hpBelow, heal, needBuff, imbue
--   buffs / debuffs / need / maxStack: hidden auras fall back to timers from your own casts (dur / refresh).
local ns = AzerothMentor5NS
local NP = ns.NP
local E = {}
NP.Engine = E
local API, Pr = NP.API, NP.Profiles
local GetTime = GetTime

E.state = { shown = nil, shownAt = 0, why = {} }
local cache = { key = nil, rules = nil, durBy = {} }
-- 5.0.784: shouts and roars land on every enemy around you, so "Switch target" never applies to them. A Bear was told to switch target
-- for Demoralizing Roar whenever a second enemy in the fight had not been roared at yet.
local AREA_DEBUFF = { ["Demoralizing Roar"] = true, ["Demoralizing Shout"] = true, ["Thunder Clap"] = true, ["Piercing Howl"] = true, ["Challenging Roar"] = true, ["Challenging Shout"] = true, ["Howl of Terror"] = true, ["Frost Nova"] = true }
function E.Invalidate() cache.key = nil; if NP.Health and NP.Health.ResetPick then NP.Health.ResetPick() end end

local PLAIN = { spell = true, note = true, off = true, noPowerFor = true }
local function compile()
  -- AM-PERF: which spec and which list are worked out at most twice a second (every change that matters calls Invalidate: spells, form, your list, a lab list);
  -- it used to walk the specs and ask the game for your form on every decision, several times per tick
  local now = GetTime()
  if cache.key and not cache.dirty and cache.at and now - cache.at < 0.5 and now >= cache.at then return cache end
  local key = Pr.ActiveSpecKey()
  local rules = Pr.RulesLive(key)
  cache.at = now
  if cache.key == key and cache.rules == rules and not cache.dirty then return cache end
  cache.key, cache.rules, cache.dirty = key, rules, false
  wipe(cache.durBy)
  -- the filler (last plain spell row YOU KNOW) is the stand-in for "out of mana" when the mana number is hidden. It used to take the last plain row even when
  -- the spell was not learned yet (Mind Flay at level 10), and a spell you do not have is never "greyed out for mana", so the wand rule could not fire.
  local filler, fillerAny
  for i = #rules, 1, -1 do
    local r = rules[i]
    if r.spell and r.spell ~= "Shoot" and r.spell ~= "@blizzard" and not r.off then
      local plain = true; for k in pairs(r) do if not PLAIN[k] then plain = false; break end end
      if plain then fillerAny = fillerAny or r.spell; if API.Known(r.spell) then filler = r.spell; break end end
    end
  end
  cache.filler = filler or fillerAny
  for _, r in ipairs(rules) do r.noPowerFor = nil end   -- older builds wrote the filler into the rule rows (and so into your saved lists); it lives in the engine now
  cache.needHP = false; for _, r in ipairs(rules) do if r.manaBelow and r.hpAbove then cache.needHP = true end end   -- Life Tap style rules: remember your health before the fight (it is hidden in combat)
  for _, r in ipairs(rules) do
    if r.dur then
      if r.debuff then cache.durBy[r.debuff] = r.dur end
      if r.buff then cache.durBy[r.buff] = r.dur end
      if r.spell then cache.durBy[r.spell] = cache.durBy[r.spell] or r.dur end
    end
  end
  return cache
end

-- Buffs that do the same job: if one of them is on you, the rule's buff is not requested.
local GROUPS = {
  { "Blessing of Might", "Blessing of Wisdom", "Blessing of Kings",
    "Greater Blessing of Might", "Greater Blessing of Wisdom", "Greater Blessing of Kings" },
  { "Devotion Aura", "Retribution Aura", "Concentration Aura", "Shadow Resistance Aura", "Frost Resistance Aura", "Fire Resistance Aura" },
  { "Seal of Righteousness", "Seal of Command", "Seal of the Crusader", "Seal of Light", "Seal of Wisdom", "Seal of Justice", "Seal of Fury",
    "Seal of Vengeance", "Seal of Blood", "Seal of Corruption", "Seal of Truth", "Seal of Insight" },
  { "Mark of the Wild", "Gift of the Wild" },
  { "Arcane Intellect", "Arcane Brilliance", "Dalaran Brilliance", "Dalaran Intellect" },
  { "Power Word: Fortitude", "Prayer of Fortitude" },
  { "Divine Spirit", "Prayer of Spirit" },
  { "Shadow Protection", "Prayer of Shadow Protection" },
  { "Demon Skin", "Demon Armor" },
  { "Frost Armor", "Ice Armor", "Mage Armor" },
  { "Rockbiter Weapon", "Flametongue Weapon", "Frostbrand Weapon", "Windfury Weapon" },
}
local ALT = {}
for _, g in ipairs(GROUPS) do for _, n in ipairs(g) do ALT[n] = g end end
E.BUFF_GROUPS = GROUPS
local altMemo = {}   -- AM-PERF: the alternatives list for a buff never changes, so it is built once
function E.BuffAlternatives(buff, extra)
  local am = altMemo[buff]; if not am then am = {}; altMemo[buff] = am end
  local ak = extra or false
  if am[ak] then return am[ak] end
  local out = {}; am[ak] = out
  for _, n in ipairs(ALT[buff] or {}) do if n ~= buff then out[#out + 1] = n end end
  if type(extra) == "table" then for _, n in ipairs(extra) do out[#out + 1] = n end elseif type(extra) == "string" then out[#out + 1] = extra end
  return out
end

local function inList(v, list)
  if type(list) ~= "table" then return v == list end
  for _, x in ipairs(list) do if x == v then return true end end
  return false
end
-- timer view of an aura we applied with `spell` (used when the game hides the aura)
local function timerState(spell, dur, refresh, perTarget)
  local c = API.LastCast(spell)
  if not c or not dur then return false, 0, 0 end
  if perTarget and c.tkey ~= API.TargetKey() then return false, 0, 0 end
  local left = dur - (GetTime() - c.t)
  if left <= 0 then return false, 0, 0 end
  return true, left, c.n or 1
end

local function itemPick(item)
  if type(item) == "table" then
    for _, id in ipairs(item) do local n = API.ItemCount(id); if n and n > 0 then return id end end
    return nil
  end
  local n = API.ItemCount(item)
  if n == nil or n > 0 then return item end
end

-- 5.0.684: is a damage-over-time spell still worth its cast on this target? How long the target has left comes from its health where that is readable, else from how long your last targets lasted
-- (alone and in a group kept apart). The damage it would still deal in that time is held against your filler for the same casting time. No numbers = no opinion.
function E.TooLate(r, ctx)
  local dur = tonumber(r.dur) or 0
  if dur < 9 or r.stack or r.debuffAny or not r.spell or not cache.filler or cache.filler == r.spell or (API.lab and API.lab.on == r.spell) then return false end
  local left = API.TTD() or (API.LifeLeft and API.LifeLeft(ctx.group)); if not left or left >= dur then return false end
  local LF = ns.LabFacts; if not (LF and LF.Spell) then return false end
  local ok1, a = pcall(LF.Spell, r.spell); local ok2, f = pcall(LF.Spell, cache.filler)
  if not (ok1 and ok2 and type(a) == "table" and type(f) == "table" and a.dot and (tonumber(a.dot.total) or 0) > 0 and (tonumber(f.dmg) or 0) > 0) then return false end
  local cast = math.max(a.cast or 0, a.gcd or 1.5); local share = math.max(0, math.min(1, (left - (a.cast or 0)) / (a.dot.dur or dur)))
  if r.spell:find("Agony") then share = share ^ 1.4 end      -- it starts slow
  return ((a.kind == "direct" and a.dmg or 0) + a.dot.total * share) / cast < f.dmg / math.max(f.cast or 0, f.gcd or 1.5) * .9
end
-- ctx: { combat, enemy, aoe, useCDs, why }
-- returns pass(bool), reason(string|nil)
-- AM-PERF: the "why this rule did not pass" texts are made once and reused (they were rebuilt on every tick for every rule)
local rcache = {}
local function R(pre, name, post, lower)
  post = post or ""
  local t = rcache[pre]; if not t then t = {}; rcache[pre] = t end
  local u = t[name]; if not u then u = {}; t[name] = u end
  local s = u[post]; if not s then s = pre .. (lower and tostring(name):lower() or tostring(name)) .. post; u[post] = s end
  return s
end
local bNames, bLen = {}, 0   -- AM-PERF: scratch list of buff names
function E.Check(r, ctx)
  local lowPower = false
  if r.off then return false, "off" end
  if API.lab and r.spell and API.lab.skip == r.spell then return false, "rotation lab: off this fight" end
  do   -- rules the player accepted from the rotation lab (never applied without a yes)
    local LR = API.labRules
    if LR and r.spell then
      if LR.drop and LR.drop[r.spell] and not (API.lab and API.lab.on == r.spell) then return false, "your accepted lab rule: leave it out" end
      if LR.hold and LR.hold[r.spell] and LR.holdUntil and GetTime() < LR.holdUntil then return false, "your accepted lab rule: cast it after the other one" end
    end
  end
  if API.lab and r.spell and API.lab.hold == r.spell and API.lab.holdUntil and GetTime() < API.lab.holdUntil then return false, "rotation lab: held back for the order test" end
  -- 5.0.220: the levelling wand row (Shoot before the filler) is not suggested again while the wand is already firing: cast once, the icon goes to the next spell and stays there
  -- (it used to flip back to Wand when the wand's own lock ended, a moment before the next spell could be cast)
  if r.spell and r.maxLevel and API.AUTO_REPEAT and API.AUTO_REPEAT[r.spell] and API.Shooting(r.spell) then return false, "already shooting" end
  -- 5.0.479: the levelling wand row is not offered while another spell is being cast: casting stops the wand, so it used to flash back to Shoot for the whole cast and flip to the filler again after it
  if r.spell == "Shoot" and r.maxLevel then local cn = NP.P(_G.UnitCastingInfo, "player"); if type(cn) == "string" and cn ~= "" and cn ~= "Shoot" then return false, "casting another spell" end end
  -- 5.0.684: the wand never goes above a real spell unless mana says so. The levelling wand rows (maxLevel) sat above the filler and answered all fight long, in groups too: his recordings
  -- show Shoot offered where a Shadow Bolt does about three times the damage per second. In a group the row is silent; alone it waits for low mana. "Wand: Always" brings the old way back.
  if r.spell == "Shoot" and r.maxLevel and not r.manaBelow then
    local w = NP.db and NP.db.rotation and NP.db.rotation.wand
    if w ~= "always" then
      if ctx.group or w == "never" then return false, "a spell does more" end
      local v = API.PowerPct("MANA")
      if v then if v >= 35 then return false, "mana is fine" end
      else local _, hi = API.PowerBounds("MANA"); local mx = NP.num(NP.P(_G.UnitPowerMax, "player", 0)); if not (hi and mx and mx > 0 and hi / mx * 100 <= 35) then return false, "mana is fine" end end
    end
  end
  -- 5.0.674: a wand only fires while you stand still, so it is not offered while you run
  if r.spell == "Shoot" and API.OnTheMove() then return false, "moving" end
  -- 5.0.240: a channelled area spell that is running is not suggested again (the icon goes on to the next spell instead of sitting on Rain of Fire)
  if r.aoe and r.spell then local ch = NP.P(_G.UnitChannelInfo, "player"); if type(ch) == "string" and ch == r.spell then return false, "already channelling" end end
  if r.cd and not ctx.useCDs then return false, "cooldowns off" end
  if r.aoe and not ctx.aoe then return false, "AoE mode off" end
  if r.packMin and not NP.char.aoe and (ctx.pack or 0) < r.packMin then return false, "not enough enemies" end
  -- 5.0.241: an area spell is shown only when it does more damage per second than your filler on the enemies that are really there (tooltip numbers with your stats)
  if r.aoe and r.spell and cache.filler and r.spell ~= cache.filler then
    local LF = ns.LabFacts
    if LF and LF.Spell then
      local okA, fa = pcall(LF.Spell, r.spell); local okF, ff = pcall(LF.Spell, cache.filler)
      if okA and okF and type(fa) == "table" and type(ff) == "table" then
        local per, dur
        if fa.dot and fa.dot.total and fa.dot.dur and fa.dot.dur > 0 then per, dur = fa.dot.total, fa.dot.dur
        elseif fa.dmg then per, dur = fa.dmg, math.max(fa.cast or 0, fa.gcd or 1.5) end
        local fd = ff.dmg or (ff.dot and ff.dot.total)
        local ft = math.max(ff.cast or 0, ff.gcd or 1.5)
        if per and dur and fd and fd > 0 then
          local n = math.min(math.max(ctx.pack or 0, 2), 8)
          if per * n / dur <= fd / ft then return false, ("%d enemies: the filler does more per second"):format(n) end
        end
      end
    end
  end
  if r.st and ctx.aoe then return false, "AoE mode on" end
  if r.combat == true and not ctx.combat then return false, "out of combat" end
  if r.combat == false and ctx.combat then return false, "in combat" end
  if r.notKnown and API.Known(r.notKnown) then return false, R("has ", r.notKnown) end
  if r.needTalent then
    local T, has = r.needTalent, false      -- one spell id, or a list of which one is enough
    if type(T) == "table" then for i = 1, #T do if NP.P(_G.IsPlayerSpell, T[i]) == true then has = true; break end end else has = NP.P(_G.IsPlayerSpell, T) == true end
    if not has then return false, "without the talent" end
  end
  -- 2.3.0 level-aware rows: the same list grows with you while leveling
  if r.needKnown and not API.Known(r.needKnown) then return false, R("needs ", r.needKnown) end
  if r.minLevel or r.maxLevel then
    local lv = ctx.level or NP.num(NP.P(UnitLevel, "player")) or 0
    if r.minLevel and lv < r.minLevel then return false, R("below level ", r.minLevel) end
    if r.maxLevel and lv > r.maxLevel then return false, R("above level ", r.maxLevel) end
  end
  -- 5.0.647: a row marked moving = true is only for when you are on the move (an instant spell while you cannot stand and cast)
  if r.moving then
    local sp = NP.num(NP.P(_G.GetUnitSpeed, "player"))
    if not (sp and sp > 0) then return false, "standing still" end
  end

  if r.item and not r.spell then
    local id = itemPick(r.item)
    if not id then return false, "none in bags" end
    if API.ItemReady(id) == false then return false, "item cooldown" end
    return true, nil, id
  end
  local s = r.spell
  if not s or not API.Known(s) then return false, "not known" end

  local selfRule = r.self or r.buff or r.heal or r.hot or r.imbue or r.tier
  if not selfRule and ctx.enemy == false and not ctx.pretendTarget then return false, "no enemy target" end
  if r.form and not inList(API.FormName(), r.form) then return false, "wrong form" end
  if r.behind and GetTime() < (API.notBehindUntil or 0) then return false, "not behind target" end
  -- tooClose=Spell: skip when that (melee) spell is already in range, e.g. Charge has a minimum range
  -- (several names allowed; "on next swing" spells like Heroic Strike always report in range, so use real melee
  -- instants such as Rend / Hamstring)
  if r.tooClose and ctx.enemy and not ctx.pretendTarget then
    local list = r.tooClose
    if type(list) == "table" then
      for _, m in ipairs(list) do
        if API.Known(m) and API.InRange(m) == true then return false, R("too close (", m, " in range)") end
      end
    elseif API.Known(list) and API.InRange(list) == true then return false, R("too close (", list, " in range)") end
  end

  -- resources
  -- 5.0.187: rage and energy are hidden in a fight too. A hidden number is answered from what your own spells prove (API.PowerGuess: a usable 30-rage spell means
  -- 30 or more); only when even that says nothing does the fixed answer apply (pmin passes, spare and pbelow fail). Before this, Heroic Strike (spare rage),
  -- Bloodrage and Enrage (rage low) could never be offered in a fight: 109 of 109 audit samples said "rage not low" while Maul was out of rage in 43 of them.
  if r.pmin then
    local v = API.Power(r.pmin[1])
    if v then if v < r.pmin[2] then return false, R("low ", r.pmin[1], nil, true) end
    elseif API.PowerGuess("min", r.pmin[1], r.pmin[2]) == false then return false, R("low ", r.pmin[1], nil, true) end
  end
  if r.spare then
    local v = API.Power(r.spare[1])
    if v then if v < r.spare[2] then return false, R("no spare ", r.spare[1], nil, true) end
    elseif API.PowerGuess("spare", r.spare[1], r.spare[2]) ~= true then return false, R("no spare ", r.spare[1], nil, true) end
  end
  if r.pbelow then
    local v = API.Power(r.pbelow[1])
    if v then if v >= r.pbelow[2] then return false, R("", r.pbelow[1], " not low", true) end
    elseif API.PowerGuess("below", r.pbelow[1], r.pbelow[2]) ~= true then return false, R("", r.pbelow[1], " not low", true) end
  end
  if r.manaBelow then
    local v = API.PowerPct("MANA")
    local now = (_G.GetTime and _G.GetTime()) or 0
    cache.lowMana = cache.lowMana or {}
    local key = r.spell or "?"
    if v then
      -- 5.0.234: a readable value turns the rule on below the limit and off again only 10 points above it (no flip-flop around the line)
      if v < r.manaBelow then cache.lowMana[key] = now + 8 elseif v >= r.manaBelow + 10 then cache.lowMana[key] = nil end
      if v >= r.manaBelow and not (cache.lowMana[key] and cache.lowMana[key] > now) then return false, "mana not low" end
    else
      -- hidden mana: is the filler greyed out for lack of mana? Once yes, it stays yes for 8 s (the grey flickers as mana ticks)
      local u, np; local nf = cache.filler; if nf then u, np = API.Usable(nf) end
      do   -- 5.0.482: the cost ladder (your spells greyed out for mana or not) says mana is LESS THAN the cheapest greyed spell: a percent that is certainly below the limit turns the rule on (the Mana check showed this works on Forever)
        local lo2, hi2 = API.PowerBounds("MANA"); local okM, mx = pcall(function() local m = NP.P(_G.UnitPowerMax, "player", 0); return type(m) == "number" and m or nil end)
        if hi2 and okM and mx and mx > 0 and hi2 / mx * 100 <= r.manaBelow then u, np = false, true end
      end
      if u == false and np then cache.lowMana[key] = now + 8
      elseif not (cache.lowMana[key] and cache.lowMana[key] > now) and not (API.RelaxOK and r.spell and API.RelaxOK(r.spell, "mana")) then return false, "mana not low" end
    end
  end
  if r.manaAbove then
    local v = API.PowerPct("MANA")
    if v and v <= r.manaAbove then return false, "mana low" end
    if not v then   -- 5.0.482: hidden mana: a spell greyed out for mana that costs no more than the limit means mana is below it
      local _, hi2 = API.PowerBounds("MANA"); local okM, mx = pcall(function() local m = NP.P(_G.UnitPowerMax, "player", 0); return type(m) == "number" and m or nil end)
      if hi2 and okM and mx and mx > 0 and hi2 / mx * 100 <= r.manaAbove then return false, "mana low" end
    end
  end
  -- mana saver: when mana runs low, damage spells that cost a lot are left out (the filler, heals, buffs, procs and the mana-restoring rules stay), so the fight does not end with an empty bar
  local rot = NP.db and NP.db.rotation
  if rot and rot.saveMana and r.spell and not r.manaBelow and not r.proc and not r.react and not selfRule and r.spell ~= cache.filler then
    local v = API.PowerPct("MANA")
    if v and v < (tonumber(rot.saveAt) or 35) + (ctx.inGroup and 10 or 0) then
      local c = API.ManaCostPct(r.spell)
      if c and c >= (tonumber(rot.saveCost) or 6) then return false, "saving mana" end
    end
  end
  if r.cpMin or r.cpMax then
    local cp = API.Combo()
    if r.cpMin and (not cp or cp < r.cpMin) then return false, "combo points" end
    if r.cpMax and cp and cp > r.cpMax then return false, "combo points full" end
  end
  -- health
  if r.shardsBelow then
    local n = API.ItemCount(6265); if n and n >= r.shardsBelow then return false, "enough shards" end
    local free = API.FreeBagSlots and API.FreeBagSlots(); if free and free <= 0 then return false, "bags full" end
  end
  if r.exec then
    local h = API.HealthPct("target")
    if h then if h >= r.exec then return false, "target not low" end
    elseif r.execBlind then
      local c = API.LastCast(r.execBlindSpell or "Corruption")
      -- 5.0.604: the wait is no longer a fixed 9 seconds (his recordings: Drain Soul offered 10s into fights that lasted 20 to 130s). With the target's health hidden,
      -- it now waits for about three quarters of how long your recent fights have lasted, and never less than the rule's own number.
      local wait = r.execBlind
      local lens = NP.db and NP.db.fightLens
      if type(lens) == "table" and #lens >= 4 then
        local t = {}; for i2 = 1, #lens do t[i2] = lens[i2] end; table.sort(t)
        wait = math.max(wait, t[math.ceil(#t / 2)] * .72)
      end
      if not (c and c.tkey == API.TargetKey() and (GetTime() - (c.first or c.t)) >= wait) then return false, "target not low" end
    else return false, "target not low" end
  end
  -- 5.0.500: a long cast is not started on a target that will be dead before it lands (a 3 s Shadow Bolt on a mob with 1 s left): the next rule is used instead
  if r.spell and ctx.combat and r.killGate ~= false and API.TTD and API.CastTime then
    local ct = API.CastTime(r.spell)
    if ct and ct >= 1.2 then local ttd = API.TTD(); if ttd and ttd < ct - 0.15 then return false, "target dies first" end end
  end
  if r.tAbove then local h = API.HealthPct("target"); if h and h <= r.tAbove then return false, "target dying" end end
  if r.hpBelow then local h = API.HealthPct("player"); if (not h and not (API.RelaxOK and r.spell and API.RelaxOK(r.spell, "hp"))) or (h and h >= r.hpBelow) then return false, "health fine" end end
  if r.hpAbove then local h = API.HealthPct("player"); if h and h <= r.hpAbove then return false, "health low" end; if not h and r.manaBelow then   -- health is hidden in combat: trust the last reading from before the fight when it was comfortably high (Life Tap costs health)
      local c = API.LastHealth and API.LastHealth(60)
      if not (c and c > r.hpAbove + 15) then return false, "health unreadable" end
    end end
  if r.heal then
    local unit = (API.FriendlyTarget() and "target") or "player"
    local h = API.HealthPct(unit)
    if (not h and not (API.RelaxOK and r.spell and API.RelaxOK(r.spell, "heal"))) or (h and h >= r.heal) then return false, "no one to heal" end
    if r.noTargetDebuff then local d = API.Aura(unit, r.noTargetDebuff, false); if d then return false, r.noTargetDebuff end end
    if r.hot then
      local p, left = API.Aura(unit, r.hot, false)
      if p == nil then p, left = timerState(s, r.dur, 0, true) end
      if p and left > (r.refresh or 0) then return false, "HoT running" end
    end
  end
  if r.noSelfDebuff then local d = API.Aura("player", r.noSelfDebuff, false); if d then return false, r.noSelfDebuff end end
  if r.needBuff then
    local b = API.Aura("player", r.needBuff, false)
    if not b and not (r.proc and API.Glowing(s)) then return false, R("no ", r.needBuff) end
  elseif r.proc then
    if not API.Glowing(s) then return false, "no proc" end
  end
  if r.creature then local c = API.CreatureType(); if c and not inList(c, r.creature) then return false, "wrong target type" end end
  if r.imbue then if API.MainHandImbued() ~= false then return false, "weapon imbued" end end
  if r.pet == false and API.HasPet() then return false, "pet out" end
  if r.pet == false and r.spell then   -- which pet to call
    local pref = NP.db and NP.db.rotation and NP.db.rotation.pet
    local want = pref and pref ~= "auto" and ("Summon " .. pref) or nil
    if want and r.spell ~= want and API.Known(want) then return false, "you chose " .. pref end
    if r.chosenOnly and r.spell ~= want then return false, "only when chosen" end
  end

  -- auras (real when readable, else timers from own casts)
  if r.buff then
    -- 2.3.2: right after login / a loading screen the client has not sent your buffs yet; do not ask to recast them
    if GetTime() - (API.worldAt or -99) < 4 then return false, "loading (buffs not read yet)" end
    if not r.stack and API.Casting(s, false) then return false, "buff up" end   -- you are casting it right now
    local p, left, n = API.Aura("player", r.buff, false)
    local alts = E.BuffAlternatives(r.buff, r.orBuff)
    if p == nil then
      -- buffs hidden (combat on Retail / Forever): 1) what we saw before the fight, 2) long buffs (auras, blessings,
      -- armors, 5 min+) are assumed still on, 3) short rotation buffs use the timer from your own cast
      local names = bNames; names[1] = r.buff; local nn = 1
      for _, a in ipairs(alts) do nn = nn + 1; names[nn] = a end
      for i = nn + 1, bLen do names[i] = nil end
      bLen = nn
      local mleft, mname = API.BuffMemory(names)
      if mleft and mleft > (r.refresh or 0) and not r.stack then return false, R("", mname or r.buff, " up (seen before combat)") end
      if (r.dur or 0) >= 300 and not r.stack then return false, "buffs hidden in combat (assumed on)" end
      p, left, n = timerState(s, r.dur, r.refresh, false)
    end
    if p and left > (r.refresh or 0) and (not r.stack or (n or 1) >= r.stack) then return false, "buff up" end
    -- any equivalent buff already on you counts (Greater Blessing, another Blessing / Aura / Seal you chose,
    -- Gift of the Wild, Arcane Brilliance, Prayer of Fortitude, another Armor ...) plus the rule's own orBuff list
    if not p then
      for _, a in ipairs(alts) do
        local q, l2 = API.Aura("player", a, false)
        if q and (l2 or 0) > (r.refresh or 0) then return false, R("", a, " up") end
      end
    end
  end
  if r.debuff and ctx.combat and E.TooLate(r, ctx) then return false, "it dies too soon" end
  if r.debuff then
    if not r.stack and API.Casting(s, true) then return false, "debuff up" end   -- you are casting it on this target right now (the timer only starts when it lands)
    local p, left, n = API.Aura("target", r.debuff, not r.debuffAny)
    if p == nil then p, left, n = timerState(s, r.dur, r.refresh, true) end
    if r.stack then
      if p and (n or 1) >= r.stack and left > (r.refresh or 0) then return false, "stacked" end
    elseif p and left > (r.refresh or 0) then return false, "debuff up" end
  end
  if r.need then
    local p = API.Aura("target", r.need, true)
    if p == nil then
      local d = cache.durBy[r.need]
      if d then p = timerState(r.need, d, 0, true) else p = true end
    end
    if not p then return false, R("needs ", r.need) end
    if r.late then      -- 5.0.835: late = N: only in its last N seconds (Conflagrate uses up Immolate)
      local _, l = API.Aura("target", r.need, true); if type(l) ~= "number" then local _, l2 = timerState(r.need, cache.durBy[r.need], 0, true); l = l2 end
      if l and l > r.late then return false, R("", r.need, " still has time") end
    end
  end
  if r.before then      -- 5.0.835: before = Spell: only when that damage over time has to be cast anyway (Amplify Curse, then Bane of Agony)
    if not API.Known(r.before) then return false, R("needs ", r.before) end
    local p = API.Aura("target", r.before, true); if p == nil then p = timerState(r.before, cache.durBy[r.before], 0, true) end
    if p then return false, R("", r.before, " is running") end
  end
  if r.maxStack then
    local _, _, n = timerState(s, r.dur or 15, 0, true)
    if n and n >= r.maxStack then return false, "ramped" end
  end

  -- the button itself
  if r.react then
    -- reactive buttons (Execute, Overpower, Revenge...): usable when readable, else the button glow
    local u = API.Usable(s)
    if u == false or (u == nil and API.Glowing(s) ~= true) then return false, "not lit" end
  else
    local u, noPower = API.Usable(s)
    if u == false and not noPower then return false, "not usable" end
    if u == false and noPower then lowPower = true end
  end
  if API.Ready(s) == false and not ctx.ignoreCD then return false, "cooldown" end
  if not selfRule and ctx.enemy and not ctx.pretendTarget then if API.InRange(s) == false then return false, "out of range" end end
  if API.SWING and API.SWING[s] and ctx.enemy and not ctx.pretendTarget and API.InMelee and API.InMelee() == false then return false, "not in melee range" end
  -- 2.2.5: everything passes except power (out of mana...): kept as a fallback pick, drawn tinted
  if lowPower then return false, "no power" end
  return true
end

-- 5.0.237: how many enemies in the fight stand on your nameplates (area spells in groups: nobody turns AoE mode on by hand). Looked at twice a second at most.
local packN, packAt = 0, 0
local function packCount()
  local now = GetTime and GetTime() or 0
  if now - packAt < 0.5 then return packN end
  packAt = now; packN = 0
  local P = _G.C_NamePlate
  local list = P and P.GetNamePlates and NP.P(P.GetNamePlates)
  if type(list) ~= "table" then return 0 end
  for i = 1, 40 do
    local pl = list[i]; if type(pl) ~= "table" then break end
    local u = pl.namePlateUnitToken or (pl.UnitFrame and pl.UnitFrame.unit)
    if type(u) == "string" and NP.P(_G.UnitCanAttack, "player", u) == true and NP.P(_G.UnitIsDead, u) ~= true and NP.P(_G.UnitAffectingCombat, u) == true then packN = packN + 1 end
  end
  return packN
end
-- AM-PERF: a ring of context tables (the tick holds up to three at once)
local ctxRing, ctxAt = { {}, {}, {}, {} }, 0
function E.Context()
  local db = NP.db
  ctxAt = ctxAt % #ctxRing + 1
  local c = ctxRing[ctxAt]
  c.pretendTarget = nil
  c.combat, c.enemy, c.aoe, c.level = API.InCombat(), API.EnemyTarget(), NP.char.aoe, NP.num(NP.P(UnitLevel, "player"))
  c.pack = c.combat and packCount() or 0
  local need = tonumber(db.rotation.aoeCount) or 3
  if NP.aoeLearn and NP.aoeLearn < need then need = NP.aoeLearn end      -- 5.0.646: learned for this character by the rule audit (you kept casting area spells with fewer enemies)
  if not c.aoe and db.rotation.autoAoe ~= false and c.pack >= need then c.aoe = true end
  c.group = NP.P(_G.IsInGroup) == true
  if API.LifeNote then API.LifeNote(c.combat, c.enemy, c.group) end
  c.useCDs, c.blizzard = db.rotation.useCDs ~= false, db.rotation.blizzard ~= false
  c.inGroup = db.rotation.saveMana and _G.IsInGroup and _G.IsInGroup() == true or false
  if cache.needHP and not c.combat then API.HealthPct("player") end
  return c
end

-- Returns an ordered list of picks: { {spell=, id=, item=, rule=, src="list"|"blizzard"}, ... } (max n).
local dSeen, dLow = {}, {}
local dFar = {}
-- AM-PERF: two output buffers with their pick tables, used in turn
local dBufs, dBufAt = { { ents = {} }, { ents = {} } }, 0
local PICK_FIELDS = { "spell", "id", "item", "rule", "src", "oor", "oom", "noTarget", "waiting", "switch", "switchInfo" }
local function pick(buf, nextIdx)
  local e = buf.ents[nextIdx]
  if not e then e = {}; buf.ents[nextIdx] = e else for _, f in ipairs(PICK_FIELDS) do e[f] = nil end end
  return e
end
-- 5.0.262: the notice shown for a few seconds when you change target in a fight: does the new target have your damage-over-time, or what it still needs
function E.TargetNotice()
  if not API.InCombat() or API.EnemyTarget() ~= true then return nil end
  local c = compile(); if not c or not c.rules then return nil end
  local nm = NP.P(_G.UnitName, "target"); if type(nm) ~= "string" or NP.secret(nm) then nm = "New target" end
  local now, tk, need, seen = GetTime(), API.TargetKey(), {}, {}
  for _, r in ipairs(c.rules) do
    if r.debuff and r.dur and r.dur >= 12 and r.spell and not r.off and not seen[r.spell] then
      seen[r.spell] = true
      local lc = API.LastCast(r.spell)
      if not (lc and lc.tkey == tk and r.dur - (now - (lc.t or 0)) > (r.refresh or 2)) then need[#need + 1] = r.spell end
    end
  end
  if #seen == 0 and next(seen) == nil then return nil end
  if #need == 0 then return "Target: " .. nm .. "  |cff80ff80your DoTs are on|r" end
  return "Target: " .. nm .. "  |cffffd060needs " .. table.concat(need, ", ") .. "|r"
end
-- 5.0.279 (teaching): the rules that sit above the pressed one and why each did not pass, in plain words: { { name, text }, ... } (at most `max`)
local SKIPQUIET = { ["off"] = true, ["not known"] = true, ["not for this game"] = true, ["only when chosen"] = true, ["AoE mode off"] = true, ["AoE mode on"] = true, ["loading (buffs not read yet)"] = true, ["cooldowns off"] = true, ["no proc"] = true, ["pet out"] = true, ["out of combat"] = true, ["in combat"] = true, ["health unreadable"] = true }
local SKIPTEXT = { ["buff up"] = "already active", ["cooldown"] = "on cooldown", ["no power"] = "not enough mana", ["it dies too soon"] = "the target dies before it pays off", ["mana is fine"] = "mana is fine, a spell does more", ["target dying"] = "target is nearly dead, not worth it", ["target dies first"] = "the target dies before this cast would land", ["mana low"] = "mana is not low enough yet", ["mana not low"] = "mana is fine", ["health fine"] = "health is fine", ["health low"] = "health is low", ["no enemy target"] = "no enemy targeted", ["target not low"] = "target is not low yet", ["saving mana"] = "saving mana" }
function E.Skipped(pick, ctx, max)
  local c = compile(); ctx = ctx or E.Context()
  local out, seen = {}, {}
  for _, r in ipairs(c.rules) do
    if r == pick.rule then break end
    if r.spell and r.spell ~= "@blizzard" and not seen[r.spell] then
      local ok, reason = E.Check(r, ctx)
      if not ok and type(reason) == "string" and not SKIPQUIET[reason] and not reason:find("^your accepted lab") and not reason:find("^rotation lab") then
        local txt = SKIPTEXT[reason] or reason
        if reason == "debuff up" and r.debuff then
          local p, left = API.Aura("target", r.debuff, not r.debuffAny)
          if p == nil then p, left = timerState(r.spell or r.debuff, r.dur, r.refresh, true) end
          txt = (p and left and left > 0) and ("on your target, " .. math.floor(left) .. "s left") or "already on your target"
        end
        seen[r.spell] = true; out[#out + 1] = { name = r.spell, text = txt }
        if #out >= (max or 3) then break end
      end
    end
  end
  return out
end
function E.Decide(n, ctx, why)
  local c = compile()
  ctx = ctx or E.Context()
  dBufAt = dBufAt % 2 + 1
  local buf = dBufs[dBufAt]
  local out, seen, lowPower = buf, dSeen, dLow   -- AM-PERF: scratch tables reused
  for i = #out, 1, -1 do out[i] = nil end
  local used = 0
  wipe(seen); wipe(lowPower); wipe(dFar)
  local wandWait
  do   -- rotation lab: a spell the rotation has never used is shown on its own for a trial fight, until it has been cast twice
    local lb = API.lab
    if lb and lb.try and lb.tryRule and (lb.cast or 0) < 2 and n > 0 then
      local okT = E.Check(lb.tryRule, ctx)
      if okT then seen[lb.try] = true; used = used + 1; local e = pick(buf, used); e.spell, e.item, e.rule, e.src, e.oor = lb.try, nil, lb.tryRule, "list", nil; out[#out + 1] = e end
    end
  end
  local dotSkip, dotSkipSpell, dotSkipDur      -- a damage-over-time row skipped only because it is already on the target (or the target is nearly dead)
  for i, r in ipairs(c.rules) do
    if #out >= n then break end
    if r.spell == "@blizzard" then
      if why then why[i] = r.off and "off" or "not for this game" end
    else
      local ok, reason, itemID = E.Check(r, ctx)
      local key = r.spell or ("item" .. tostring(itemID))
      -- 2.2.1: a row that passes everything except range is still shown (red, "out of range"), so the icon
      -- keeps telling you what to press instead of going blank while you walk to the target
      local oor = (not ok) and reason == "out of range"
      if oor and not seen[key] then      -- 5.0.689: it waits behind everything you can press from where you stand (a Hunter at range gets the shots, not a red Raptor Strike)
        if #dFar < n then used = used + 1; local e = pick(buf, used); e.spell, e.item, e.rule, e.src, e.oor = r.spell, itemID, r, "list", true; dFar[#dFar + 1] = e end
      elseif ok and not seen[key] then
        seen[key] = true
        used = used + 1; local e = pick(buf, used); e.spell, e.item, e.rule, e.src, e.oor = r.spell, itemID, r, "list", nil
        out[#out + 1] = e
      elseif r.debuff and r.dur and r.dur >= 12 and not dotSkip and ctx.combat and (reason == "debuff up" or reason == "target dying") and not AREA_DEBUFF[r.debuff] then dotSkip, dotSkipSpell, dotSkipDur = r.debuff, r.spell, r.dur
      elseif reason == "already shooting" and #out == 0 and not seen[key] then
        -- 5.0.604: the wand is the filler and it is firing: say "keep attacking" instead of offering the next filler (Shadow Bolt), whose cast would stop the wand and flip the icon back and forth
        seen[key] = true
        used = used + 1; local e = pick(buf, used); e.spell, e.item, e.rule, e.src, e.oor = r.spell, nil, r, "list", nil; e.waiting = true
        out[#out + 1] = e
      elseif reason == "cooldown" and r.spell == "Shoot" and not wandWait then wandWait = r
      elseif reason == "no power" and not seen[key] and #lowPower < n then
        used = used + 1; local e = pick(buf, used); e.spell, e.item, e.rule, e.src, e.oom = r.spell, itemID, r, "list", true
        lowPower[#lowPower + 1] = e
      end
      if why then why[i] = ok and "PASS" or reason end
    end
  end
  for _, p in ipairs(dFar) do
    if #out >= n then break end
    local key = p.spell or ("item" .. tostring(p.item))
    if not seen[key] then seen[key] = true; out[#out + 1] = p end
  end
  if dotSkip and out[1] and out[1].rule and not out[1].rule.debuff and not out[1].item and NP.db.rotation.switchHint ~= false then
    local need, info = API.OtherNeedsDot(dotSkip, (out[1].rule.tAbove or 25), dotSkipDur, dotSkipSpell)
    if need then out[1].switch, out[1].switchInfo = dotSkipSpell, info end   -- the DoT is on this target: the useful press is on another enemy
  end
  if #out == 0 and wandWait and not seen[wandWait.spell] then
    seen[wandWait.spell] = true; used = used + 1
    local e = pick(buf, used); e.spell, e.rule, e.src, e.waiting = wandWait.spell, wandWait, "list", true
    out[#out + 1] = e
  end
  -- out-of-power rows go after everything you can press now (a usable Life Tap / wand / filler wins), so the
  -- icon shows "Out of mana" instead of disappearing when nothing else is left
  for _, p in ipairs(lowPower) do
    if #out >= n then break end
    local key = p.spell or ("item" .. tostring(p.item))
    if not seen[key] then seen[key] = true; out[#out + 1] = p end
  end
  return out
end

-- Called when the player casts something. If the game hides which spell it was (Forever/Retail in
-- some content), the cast is credited to the spell NextPress was showing at that moment.

-- 3.65.7: what the engine believes is on your target (your debuffs) and on you (your buffs), for the fight recording.
-- "14s" = read from the game, "14s~" = worked out from your own cast timers (the game hides auras in combat), "-" = not up.
function E.Snapshot()
  local c = compile()
  local deb, buf, seenD, seenB = {}, {}, {}, {}
  for _, r in ipairs(c.rules) do
    if r.debuff and not seenD[r.debuff] then
      seenD[r.debuff] = true
      local p, left = API.Aura("target", r.debuff, not r.debuffAny); local est = false
      if p == nil then p, left = timerState(r.spell or r.debuff, r.dur, r.refresh, true); est = true end
      deb[#deb + 1] = r.debuff .. " " .. (p and (math.floor(left or 0) .. "s" .. (est and "~" or "")) or "-")
    end
    if r.buff and not seenB[r.buff] then
      seenB[r.buff] = true
      local p, left = API.Aura("player", r.buff, false); local est = false
      if p == nil then p, left = timerState(r.spell or r.buff, r.dur, r.refresh, false); est = true end
      buf[#buf + 1] = r.buff .. " " .. (p and (math.floor(left or 0) .. "s" .. (est and "~" or "")) or "-")
    end
  end
  return table.concat(deb, ","), table.concat(buf, ",")
end
function E.OnCast(spellID)
  local name = (spellID and not NP.secret(spellID)) and API.Name(spellID) or nil
  if name then
    API.castReadable = true
    local lb = API.lab; if lb and lb.try and name == lb.try then lb.cast = (lb.cast or 0) + 1 end
    API.RecordCast(name, false)
  else
    if API.castReadable == nil then API.castReadable = false end
    local st = E.state
    if st.shown and (GetTime() - st.shownAt) < 2.5 then API.RecordCast(st.shown, true) end
  end
end
ns.Mark("NextPress/Engine")

-- 5.0.604: how long your recent fights lasted (the last 10, kept with your rotation settings), used when the target's health cannot be read
do
  local t0
  local EV = AzerothMentor5NS and AzerothMentor5NS.Ev
  if EV and EV.On then
    EV.On("PLAYER_REGEN_DISABLED", "npfightlen", function() t0 = GetTime() end)
    EV.On("PLAYER_REGEN_ENABLED", "npfightlen", function()
      if not t0 then return end
      local d = GetTime() - t0; t0 = nil
      if d < 6 or d > 300 or not NP.db then return end
      local l = NP.db.fightLens; if type(l) ~= "table" then l = {}; NP.db.fightLens = l end
      l[#l + 1] = math.floor(d + .5); while #l > 10 do table.remove(l, 1) end
    end)
  end
end

-- Rotation Lab, reference order (5.0): a small hand-written "known good" priority per spec, and a check that compares it with the list the engine runs,
-- the list your fights proved and the list theory built. It only REPORTS: no list is ever changed here.
-- The reference is ours: written from our own guide data and from the general patterns every priority helper agrees on (keep damage over time up,
-- lit buttons before the filler, burst on cooldown, resource gates on dumps and finishers). No text or list of another addon is copied. Only spells
-- Forever has are named; a spell you do not know is simply left out of the comparison, so one list serves from about level 10 to 60.
-- Categories: upkeep (a buff or debuff to keep up), proc (press when it lights up), burst (a cooldown), filler (rotational hits, best first), gate (only
-- with enough or too little of a resource: dumps, finishers, mana savers).
-- Nothing runs idle: Compare is pure and is only called by a report, the Reference tab, or the rule check after a fight (memoized).
local ns = AzerothMentor5NS.L4
local Ref = {}
ns.LabRef = Ref

local floor, abs = math.floor, math.abs
local CAT = { u = "upkeep", p = "proc", b = "burst", f = "filler", g = "gate" }
-- "Spell:c" in priority order. Keys are the spec keys of NextPress/Data_Forever.lua.
local DATA = {
  WARRIOR = {
    arms = "Battle Shout:u, Sweeping Strikes:b, Victory Rush:p, Execute:p, Mortal Strike:f, Overpower:p, Rend:u, Slam:f, Spearing Strike:f, Heroic Strike:g",
    fury = "Battle Shout:u, Death Wish:b, Recklessness:b, Execute:p, Victory Rush:p, Bloodthirst:f, Reckless Swings:b, Whirlwind:f, Cleave:g, Heroic Strike:g",
    prot = "Shield Block:u, Thunder Clap:u, Shield Slam:f, Revenge:p, Demoralizing Shout:u, Sunder Armor:u, Heroic Strike:g, Battle Shout:u",
    level = "Battle Shout:u, Victory Rush:p, Execute:p, Overpower:p, Rend:u, Slam:f, Heroic Strike:g",
  },
  PALADIN = {
    ret = "Seal of Command:u, Seal of Righteousness:u, Hammer of Wrath:p, Holy Strike:f, Judgement:f, Consecration:g, Exorcism:f",
    prot = "Righteous Fury:u, Seal of Fury:u, Holy Shield:u, Hammer of the Righteous:f, Holy Strike:f, Judgement:f, Consecration:g",
    holy = "Holy Shock:f, Holy Light:f, Flash of Light:f, Judgement:f, Holy Strike:f",
  },
  HUNTER = {
    bm = "Aspect of the Hawk:u, Hunter's Mark:u, Serpent Sting:u, Bestial Wrath:b, Mongoose Bite:p, Raptor Strike:f, Summon Hawk:f, Multi-Shot:g, Arcane Shot:g, Aimed Shot:f",
    mm = "Aspect of the Hawk:u, Hunter's Mark:u, Serpent Sting:u, Aimed Shot:f, Sniper Shot:f, Arcane Shot:g",
    surv = "Aspect of the Hawk:u, Mongoose Bite:p, Counterattack:p, Strider Kick:f, Serpent Sting:u, Raptor Strike:f",
  },
  ROGUE = {
    combat = "Slice and Dice:u, Adrenaline Rush:b, Blade Flurry:b, Riposte:p, Shank:f, Eviscerate:g, Sinister Strike:f",
    assa = "Slice and Dice:u, Cold Blood:b, Shank:f, Eviscerate:g, Mutilate:f, Sinister Strike:f",
    sub = "Premeditation:b, Ambush:p, Slice and Dice:u, Rupture:u, Ghostly Strike:f, Shank:f, Hemorrhage:u, Eviscerate:g, Backstab:f",
  },
  PRIEST = {
    shadow = "Shadowform:u, Shadow Word: Pain:u, Devouring Plague:u, Shadow Word: Death:p, Mind Blast:f, Mind Flay:f, Shoot:g",
    disc = "Penance:f, Holy Fire:u, Mind Blast:f, Shadow Word: Pain:u, Smite:f, Shoot:g",
    holy = "Holy Fire:u, Shadow Word: Pain:u, Mind Blast:f, Smite:f, Shoot:g",
  },
  SHAMAN = {
    enh = "Lightning Shield:u, Rage of the Farseer:b, Stormstrike:f, Lightning Bolt:p, Earth Shock:g, Flame Shock:g",
    ele = "Lightning Shield:u, Lightning Mastery:b, Flame Shock:u, Lightning Bolt:f",
    resto = "Water Shield:u, Riptide:f, Healing Wave:f, Lesser Healing Wave:f, Flame Shock:u, Lightning Bolt:f",
    level = "Lightning Shield:u, Stormstrike:f, Flame Shock:g, Earth Shock:g, Lightning Bolt:f",
  },
  MAGE = {
    arcane = "Arcane Power:b, Evocation:g, Shoot:g, Arcane Wrath:f, Arcane Missiles:f, Arcane Blast:f",
    fire = "Combustion:b, Scorch:u, Pyroblast:p, Fire Blast:f, Fireball:f, Shoot:g",
    frost = "Ice Barrier:u, Ice Lance:p, Evocation:g, Fire Blast:p, Frostbolt:f, Fireball:f, Shoot:g",
  },
  WARLOCK = {
    -- longest damage over time first, the short one last, Shadow Bolt as the filler (its lit row is the same button), Life Tap and the wand as mana gates
    affli = "Bane of Agony:u, Corruption:u, Siphon Life:u, Immolate:u, Wrack:f, Drain Soul:p, Shadow Bolt:f, Life Tap:g, Shoot:g",
    destro = "Immolate:u, Corruption:u, Bane of Agony:u, Conflagrate:f, Shadowburn:p, Drain Soul:p, Incinerate:f, Shadow Bolt:f, Life Tap:g, Shoot:g",
    demo = "Corruption:u, Bane of Agony:u, Immolate:u, Drain Soul:p, Shadow Bolt:f, Life Tap:g, Shoot:g",
  },
  DRUID = {
    cat = "Rip:u, Rake:u, Shred:f, Claw:f, Ferocious Bite:g",
    bear = "Primal Bite:f, Demoralizing Roar:u, Maul:g, Swipe:g",
    balance = "Moonkin Form:u, Moonfire:u, Insect Swarm:u, Starfire:p, Wrath:f",
    resto = "Rejuvenation:f, Swiftmend:f, Regrowth:f, Healing Touch:f, Moonfire:u, Wrath:f",
  },
}
Ref.DATA = DATA

local parsed = {}
-- Ref.List(class, specKey) -> { { spell, cat } } in order (first mention of a spell wins its place), or nil
function Ref.List(class, key)
  local c = DATA[class]; local s = c and c[key]
  if not s then return nil end
  local id = class .. "/" .. key
  if parsed[id] then return parsed[id] end
  local out, seen = {}, {}
  for piece in (s .. ","):gmatch("([^,]*),") do
    local nm, cat = piece:match("^%s*(.-):(%a)%s*$")
    if nm and CAT[cat] and not seen[nm] then seen[nm] = true; out[#out + 1] = { spell = nm, cat = CAT[cat] } end
  end
  parsed[id] = out
  return out
end

-- fields that make a row a "gate": it waits for a resource level
local GATE = { "manaAbove", "manaBelow", "spare", "pmin", "pbelow", "cpMin", "hpAbove" }
local function gated(r) for _, k in ipairs(GATE) do if r[k] ~= nil then return k end end end
-- Ref.Compare(ref, list, known) -> result (pure)
--   known(name) -> does the player have the spell (nil = everything counts)
--   result: { n (spells compared), rho (Spearman rank correlation, nil under 3 spells), far = { { spell, ref, got } }, missing = { upkeep spells },
--             gates = { { spell, ref = bool, got = field|nil } }, agree (bool), lines = { text } }
function Ref.Compare(ref, list, known)
  local res = { n = 0, far = {}, missing = {}, gates = {}, lines = {} }
  if type(ref) ~= "table" or type(list) ~= "table" then return res end
  -- where a spell sits when a list has several rows of it: a filler or a gated dump is judged by its LAST row that is not a "when it lights up" row (Shadow
  -- Bolt on a proc and as the filler counts as the filler; an early level-limited or out-of-combat row does not count); anything else by its first such row
  local refCat = {}; for _, e in ipairs(ref) do refCat[e.spell] = e.cat end
  -- side rows (two-or-more-enemies rows, rows for a level range) are not what a spell's place or gate is judged by when the spell has a main row
  local function side(r) return r.aoe or r.maxLevel ~= nil or r.minLevel ~= nil end
  local main = {}
  for _, r in ipairs(list) do if r.spell and not r.off and not side(r) then main[r.spell] = true end end
  local pos, plain = {}, {}
  local n = 0
  local allGated = {}   -- gated only when every judged row of the spell waits for a resource
  for _, r in ipairs(list) do
    if r.spell and not r.off then
      n = n + 1
      if not (side(r) and main[r.spell]) then
        local lit = r.proc or r.react
        local last = refCat[r.spell] == "filler" or refCat[r.spell] == "gate"
        if not pos[r.spell] or (not lit and (last or not plain[r.spell])) then pos[r.spell] = n; plain[r.spell] = plain[r.spell] or not lit end
        local g = gated(r)
        if g == "cpMin" and refCat[r.spell] == "upkeep" then g = nil end   -- a finisher buff or bleed needs combo points by nature: not a resource gate
        if allGated[r.spell] == nil then allGated[r.spell] = g or false elseif not g then allGated[r.spell] = false end
      end
    end
  end
  local common = {}
  for _, e in ipairs(ref) do
    if not known or known(e.spell) then
      if pos[e.spell] then common[#common + 1] = e
      elseif e.cat == "upkeep" then res.missing[#res.missing + 1] = e.spell end
    end
  end
  -- ranks among the spells both lists hold
  local order = {}
  for i, e in ipairs(common) do order[i] = e end
  table.sort(order, function(a, b) return pos[a.spell] < pos[b.spell] end)
  local got = {}; for i, e in ipairs(order) do got[e.spell] = i end
  local m = #common
  res.n = m
  local d2 = 0
  for i, e in ipairs(common) do
    local d = got[e.spell] - i
    d2 = d2 + d * d
    if abs(d) > 2 then res.far[#res.far + 1] = { spell = e.spell, ref = i, got = got[e.spell] } end
    local g = allGated[e.spell] or nil
    if (e.cat == "gate") ~= (g ~= nil) then res.gates[#res.gates + 1] = { spell = e.spell, ref = e.cat == "gate", got = g } end
  end
  if m >= 3 then res.rho = 1 - 6 * d2 / (m * (m * m - 1)) end
  res.agree = m >= 3 and res.rho >= 0.8 and #res.far == 0 and #res.missing == 0
  local L = res.lines
  if m < 3 then L[#L + 1] = ("Only %d spell(s) you know are in both lists: too few to compare."):format(m)
  else L[#L + 1] = ("Order agreement %.2f over %d spells (1 = the same order, 0 = unrelated, below 0 = reversed)."):format(res.rho, m) end
  for _, x in ipairs(res.far) do L[#L + 1] = ("%s: place %d in the reference, place %d here (more than two apart)."):format(x.spell, x.ref, x.got) end
  for _, s in ipairs(res.missing) do L[#L + 1] = ("%s: the reference keeps it up, this list does not have it."):format(s) end
  for _, x in ipairs(res.gates) do
    L[#L + 1] = x.ref and ("%s: the reference holds it behind a resource gate, this list presses it freely."):format(x.spell) or ("%s: this list holds it behind a gate (%s), the reference presses it freely."):format(x.spell, tostring(x.got))
  end
  if m >= 3 and #res.far == 0 and #res.missing == 0 and #res.gates == 0 then L[#L + 1] = "No difference worth a flag." end
  return res
end

-- ---------------------------------------------------------------------------------------------------------------------
-- in the game: the three lists of the active spec against the reference
-- ---------------------------------------------------------------------------------------------------------------------
local function NP() return AzerothMentor5NS.NP end
local function classTok() local _, c = ns.Pcall(_G.UnitClass, "player"); return c end
local function fightCount()
  local L = ns.db and ns.db.dmgLab; local D = ns.DamageLab
  local n = 0
  for _, r in ipairs(L and L.log or {}) do if not r.dummy and (not (D and D.Mine) or D.Mine(r)) then n = n + 1 end end
  return n
end
local memo, memoKey
-- Ref.Check() -> { class, key, ref, parts = { { name, res } }, fights, trust } or nil, why
function Ref.Check()
  local n = NP(); local Pr = n and n.Profiles
  if not (Pr and n.API) then return nil, "NextPress is not ready" end
  local cls, key = classTok(), ns.Pcall(Pr.ActiveSpecKey)
  local ref = cls and key and Ref.List(cls, key)
  if not ref then return nil, ("COMING SOON: no reference order for %s %s yet."):format(tostring(cls), tostring(key)) end
  local live = ns.Pcall(Pr.RulesLive or Pr.Rules, key)
  local L = ns.db and ns.db.dmgLab
  local v = L and L.vers and L.vers[key]
  local proven = v and type(v.list) == "table" and v.list or nil
  local Th = ns.LabTheory
  local theory = Th and ((Th.last and Th.last.specKey == key and Th.last.list) or (Th.Suggested and (Th.Suggested(key) or {}).list)) or nil
  local names = ns.Pcall(n.API.KnownNames) or {}
  local mk = ("%s/%s/%s/%s/%s/%d"):format(tostring(cls), tostring(key), tostring(live), tostring(proven), tostring(theory), #names)
  if memo and memoKey == mk then return memo end
  local function known(nm) return ns.Pcall(n.API.Known, nm) and true or false end
  local out = { class = cls, key = key, ref = ref, parts = {}, fights = fightCount() }
  if type(live) == "table" then out.parts[#out.parts + 1] = { name = "Live", what = "the list the rotation helper runs now", res = Ref.Compare(ref, live, known) } end
  if proven then out.parts[#out.parts + 1] = { name = "Proven", what = "the list your fights proved", res = Ref.Compare(ref, proven, known) } end
  if theory then out.parts[#out.parts + 1] = { name = "Theory", what = "the list theory built from your tooltips", res = Ref.Compare(ref, theory, known) } end
  for _, p in ipairs(out.parts) do if p.name == "Theory" and p.res.agree and out.fights < 30 then out.trust = true end end
  memo, memoKey = out, mk
  return out
end
function Ref.Lines()
  local c, why = Ref.Check()
  if not c then return { "Reference: " .. tostring(why) } end
  local o = { ("REFERENCE ORDER for %s %s. A hand-written priority to check the lists against. It reports only: no list is changed."):format(tostring(c.class), tostring(c.key)) }
  local n = NP()
  local t = {}
  for i, e in ipairs(c.ref) do
    local k = n and n.API and ns.Pcall(n.API.Known, e.spell)
    t[#t + 1] = ("  %d. %s (%s)%s"):format(i, e.spell, e.cat, k and "" or "   not known yet")
  end
  for _, l in ipairs(t) do o[#o + 1] = l end
  for _, p in ipairs(c.parts) do
    o[#o + 1] = ""; o[#o + 1] = (p.name .. " (" .. p.what .. "):"):upper()
    for _, l in ipairs(p.res.lines) do o[#o + 1] = "  " .. l end
  end
  local have = {}; for _, p in ipairs(c.parts) do have[p.name] = true end
  if not have.Proven then o[#o + 1] = ""; o[#o + 1] = "Proven: no list proven in your fights for this spec yet." end
  if not have.Theory then o[#o + 1] = ""; o[#o + 1] = "Theory: not built yet (Rotation Lab > Theory > Build)." end
  o[#o + 1] = ""
  if c.trust then o[#o + 1] = ("Reference and theory agree, and only %d fights are measured: the theory list can be trusted before fights confirm it."):format(c.fights)
  elseif have.Theory then o[#o + 1] = ("Fights measured for this class: %d."):format(c.fights) end
  return o
end
function Ref.Report() return table.concat(Ref.Lines(), "\n") end
-- for the rule check: at most four short lines about the LIVE list
function Ref.Findings()
  local c = Ref.Check()
  local out = {}
  if not c then return out end
  local p = c.parts[1]
  if not (p and p.name == "Live" and p.res.n >= 3) then return out end
  local r = p.res
  local function add(key, text) if #out < 4 then out[#out + 1] = { key = key, kind = "ref", text = "REFERENCE DIFFERS " .. text } end end
  for _, x in ipairs(r.far) do add(x.spell, ("%s: place %d in the reference order, place %d in your live list."):format(x.spell, x.ref, x.got)) end
  for _, s in ipairs(r.missing) do add(s, ("%s: the reference keeps it up, your live list does not have it."):format(s)) end
  for _, x in ipairs(r.gates) do add(x.spell, x.ref and ("%s: the reference waits for a resource level, your live list does not."):format(x.spell) or ("%s: your live list waits for a resource level (%s), the reference does not."):format(x.spell, tostring(x.got))) end
  return out
end

AzerothMentor5NS.Mark("Lab/Reference")

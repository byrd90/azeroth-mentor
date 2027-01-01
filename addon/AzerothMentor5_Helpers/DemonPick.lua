-- DemonPick (Warlock): which demon to have out, from your group and the dungeon you are in. Every demon starts with a base score for what it does; the group (is there a tank, a healer,
-- crowd control, a Priest's Stamina buff, another Warlock's Imp) and the dungeon (casters, undead, humanoids, fire) add or take away points, each with a reason in plain words.
-- The best one you know is the pick; the others get their strongest reason. Advice only: nothing is summoned for you. Read from the group when the card is built, nothing runs between events.
-- The dungeon notes are Mentor's own advice for the Classic dungeons (not verified in game); a dungeon not listed just uses the group.
local ns = AzerothMentor5NS
local DP = {}
ns.DemonPick = DP
local S, A = ns.Settings, ns.Api
local function get(k) return S.Get("pet", k) end
local function known(name) return name and A.SpellName(name) ~= nil end

-- what each demon brings, in a few words (shown for the ones that lose)
DP.BASE = {
  Felguard = { 3.5, "hits hard and holds enemies (Demonology)" },
  Voidwalker = { 3, "holds enemies for you (Torment, Suffering) and shields you (Sacrifice)" },
  Imp = { 2, "Blood Pact: Stamina for the whole group, and it stays out of melee" },
  Succubus = { 2, "Lash of Pain for damage, and Seduction puts a humanoid to sleep" },
  Felhunter = { 1.5, "Spell Lock interrupts a caster, Devour Magic strips a buff" },
}
DP.ORDER = { "Felguard", "Voidwalker", "Succubus", "Felhunter", "Imp" }

-- dungeon notes: flags per dungeon (matched by name, first match wins). caster = casters and healers, undead, humanoid, fire = enemies that shrug off fire, note = one plain line
local TRAITS = {
  { "ragefire", { caster = true, humanoid = true, note = "Searing Blade cultists cast at you" } },
  { "wailing caverns", { caster = true, note = "druids and beasts: heals and roots to interrupt" } },
  { "deadmines", { humanoid = true, note = "mostly Defias humans" } },
  { "drowned city", { undead = true, caster = true, note = "undead trolls and pirates; Waterbolt Volley can be interrupted" } },
  { "shadowfang", { undead = true, note = "undead and worgen" } },
  { "stockade", { humanoid = true, note = "prisoners and guards, all humanoid" } },
  { "blackfathom", { caster = true, note = "naga and Twilight casters" } },
  { "razorfen kraul", { caster = true, note = "Death's Head casters among the quillboar" } },
  { "razorfen downs", { undead = true, caster = true, note = "undead and Death's Head casters" } },
  { "scarlet monastery (graveyard)", { undead = true, note = "the graveyard is undead" } },
  { "scarlet monastery (library)", { caster = true, humanoid = true, note = "Scarlet casters" } },
  { "scarlet monastery (armory)", { humanoid = true, note = "Scarlet melee" } },
  { "scarlet monastery (cathedral)", { caster = true, humanoid = true, note = "Scarlet monks and healers" } },
  { "scarlet monastery", { caster = true, humanoid = true, note = "Scarlet casters and healers" } },
  { "zul'farrak", { caster = true, humanoid = true, note = "troll witch doctors heal and shield" } },
  { "sunken temple", { caster = true, humanoid = true, note = "Atal'ai priests cast and heal" } },
  { "blackrock depths", { fire = true, humanoid = true, note = "fire elementals and dwarves" } },
  { "lower blackrock spire", { humanoid = true, note = "orcs and ogre mages" } },
  { "upper blackrock spire", { humanoid = true, note = "orcs and dragonkin" } },
  { "scholomance", { undead = true, caster = true, note = "necromancers and undead" } },
  { "stratholme", { undead = true, caster = true, note = "undead and Crimson healers" } },
}
function DP.TraitsFor(name)
  local n = tostring(name or ""):lower()
  for _, t in ipairs(TRAITS) do if n:find(t[1], 1, true) then return t[2], t[1] end end
end
-- the dungeon you stand in: name (nil outside), its flags
function DP.Dungeon()
  local ok, name, typ = pcall(function() local n, t = _G.GetInstanceInfo(); return n, t end)
  if not ok or (typ ~= "party" and typ ~= "raid") or type(name) ~= "string" or A.IsSecret(name) then return nil end
  if get("dungeonTraits") == false then return name, nil end
  return name, (DP.TraitsFor(name))
end

local TANK = { WARRIOR = true, PALADIN = true, DRUID = true }
local HEAL = { PRIEST = true, PALADIN = true, DRUID = true, SHAMAN = true }
local CC = { MAGE = "Polymorph", ROGUE = "Sap", HUNTER = "Freezing Trap", PRIEST = "Shackle Undead", DRUID = "Hibernate" }
-- the group around you: classes, roles, pets
function DP.Group()
  local g = { size = 1, members = {}, tank = false, tankKnown = false, healer = false, cc = false, priest = false, impOther = false, warlockOther = false }
  if not (_G.IsInGroup and A.Yes(_G.IsInGroup)) then return g end
  local n = tonumber(A.Safe(_G.GetNumSubgroupMembers)) or 4
  g.size = n + 1
  for i = 1, math.min(4, n) do
    local u = "party" .. i
    if A.Yes(_G.UnitExists, u) then
      local _, cls = A.Safe(_G.UnitClass, u); cls = A.Str(cls)
      local role = A.Str(A.Safe(_G.UnitGroupRolesAssigned, u)); if role == "NONE" then role = nil end
      local fam = A.Str(A.Safe(_G.UnitCreatureFamily, "partypet" .. i))
      -- 5.0.821: a role is often missing or left on "damage" in a group made by hand, so a druid tank counted as no tank. A druid with a rage bar is a bear: that settles it
      local bear = cls == "DRUID" and A.Num(A.Safe(_G.UnitPowerType, u)) == 1
      g.members[#g.members + 1] = { class = cls, role = role, pet = fam, bear = bear or nil, name = A.Str(A.Safe(_G.UnitName, u)) }
      if role then g.tankKnown = true end
      if role == "TANK" or bear then g.tank = true; g.tankName = g.tankName or g.members[#g.members].name end
      if role == "HEALER" or (not role and not bear and cls and HEAL[cls]) then g.healer = true end
      if cls and CC[cls] then g.cc = true; g.ccName = g.ccName or CC[cls] end
      if cls == "PRIEST" then g.priest = true end
      if cls == "WARLOCK" then g.warlockOther = true; if fam == "Imp" then g.impOther = true end end
    end
  end
  -- nobody marked as tank: a Warrior, Paladin or Druid who is not the healer is the one who will do it
  if not g.tank then for _, m in ipairs(g.members) do if m.class and TANK[m.class] and m.role ~= "HEALER" then g.tank, g.tankName, g.tankGuess = true, m.name, true; break end end end
  local said = S.Get("stones", "tank"); if said == "yes" then g.tank = true elseif said == "no" then g.tank, g.tankName = false, nil end      -- what you set yourself wins
  return g
end

-- the scoring. returns pick, why (one line), rows (strings for the others), ctx for the report
function DP.Advise()
  local _, c = A.Safe(_G.UnitClass, "player"); if A.Str(c) ~= "WARLOCK" then return nil end
  local have = {}
  for _, n in ipairs(DP.ORDER) do if n == "Imp" or known("Summon " .. n) then have[n] = true end end
  local score, why = {}, {}
  local function add(n, pts, text) if not have[n] then return end score[n] = (score[n] or 0) + pts; why[n] = why[n] or {}; why[n][#why[n] + 1] = { pts, text } end
  for n in pairs(have) do add(n, DP.BASE[n][1], DP.BASE[n][2]) end
  local g = DP.Group(); local dname, tr = DP.Dungeon()
  local grouped = g.size > 1
  -- the group
  if not grouped then add("Voidwalker", 3, "you are on your own: it holds enemies off you")
  elseif not g.tank then add("Voidwalker", 4, "no tank in the group: it holds enemies for everyone"); add("Felguard", 1, "no tank: it can hold too")
  else local tn = g.tankName or "the tank"; add("Imp", 1, tn .. " is tanking, so a buff pet is safe to bring"); add("Voidwalker", -1.5, tn .. " already holds enemies") end
  if grouped and not g.healer then add("Voidwalker", 2, "no healer: Consume Shadows heals it and Sacrifice shields you") end
  if grouped and not g.priest then add("Imp", 2, "no Priest, so Blood Pact is the group's Stamina buff")
  elseif grouped then add("Imp", -1, "a Priest already brings Stamina; Blood Pact only helps with a better rank") end
  if g.impOther then add("Imp", -3, "another Warlock's Imp already gives Blood Pact; they do not stack") end
  if grouped and not g.cc then add("Succubus", 1.5, "no crowd control in the group: Seduction holds one humanoid")
  elseif g.cc then add("Succubus", -.5, (g.ccName or "crowd control") .. " is already in the group") end
  if g.size == 2 then add("Voidwalker", 1, "a pair: it takes some of the hits") end
  -- the dungeon
  if tr then
    if tr.caster then add("Felhunter", 3, "casters and healers here: Spell Lock interrupts, Devour Magic strips a buff") end
    if tr.undead then add("Succubus", -2.5, "undead cannot be seduced"); add("Felhunter", -.5, "less to dispel on undead") end
    if tr.humanoid and not tr.undead then add("Succubus", 1.5, "humanoids here: Seduction works") end
    if tr.fire then add("Imp", -3, "fire-proof enemies: Firebolt does almost nothing") end
  end
  local best, bs
  for _, n in ipairs(DP.ORDER) do if have[n] and (not bs or (score[n] or 0) > bs) then best, bs = n, score[n] or 0 end end
  if not best then return nil end
  -- 5.0.236: a small lead is not worth a Soul Shard and a recast: keep the demon that is already out unless the pick is clearly better (1 point or more)
  do
    local cur = A.Str(A.Safe(_G.UnitCreatureFamily, "pet"))
    if cur and cur ~= best and have[cur] and (score[cur] or 0) >= (score[best] or 0) - 1 then best = cur end
  end
  -- the strongest reason that is about this group or dungeon (the demon's own base text only when nothing else applies)
  local function reasonOf(n)
    local l = why[n] or {}; local bestR
    for _, r in ipairs(l) do
      if not (r[1] == DP.BASE[n][1] and r[2] == DP.BASE[n][2]) and (not bestR or math.abs(r[1]) > math.abs(bestR[1])) then bestR = r end
    end
    return bestR and bestR[2] or DP.BASE[n][2]
  end
  local line = reasonOf(best)
  local rows = {}
  if dname and tr and tr.note then rows[#rows + 1] = ("%s: %s."):format(dname, tr.note) end
  for _, n in ipairs(DP.ORDER) do
    if have[n] and n ~= best then rows[#rows + 1] = ("%s: %s."):format(n, reasonOf(n)) end
  end
  return best, line, rows, { score = score, group = g, dungeon = dname, traits = tr, have = have }
end

-- is a switch worth telling about? the demon out now against the pick
function DP.Current() return A.Str(A.Safe(_G.UnitCreatureFamily, "pet")) end
function DP.Report()
  local pick, why, rows, ctx = DP.Advise()
  if not pick then return "Demon pick check\nNot a Warlock, or no demon spell known." end
  local L = { "Demon pick check", ("Pick: %s - %s"):format(pick, why), "Out now: " .. tostring(DP.Current()) }
  local g = ctx.group
  L[#L + 1] = "Tank: " .. (g.tank and ((g.tankName or "yes") .. (g.tankGuess and " (by class, no role set)" or "")) or "none found") .. " | your setting: " .. tostring(S.Get("stones", "tank"))
  L[#L + 1] = ("Group: %d | tank %s | healer %s | crowd control %s | Priest %s | other Warlock %s (Imp %s) | roles assigned %s"):format(g.size, tostring(g.tank), tostring(g.healer), tostring(g.cc), tostring(g.priest), tostring(g.warlockOther), tostring(g.impOther), tostring(g.tankKnown))
  for i, m in ipairs(g.members) do L[#L + 1] = ("  party%d: %s %s %s%s pet %s"):format(i, tostring(m.name or "?"), tostring(m.class), tostring(m.role or "no role"), m.bear and " bear" or "", tostring(m.pet or "-")) end
  local tr = ctx.traits; local tf = {}; if tr then for k, v in pairs(tr) do if v == true then tf[#tf + 1] = k end end table.sort(tf) end
  L[#L + 1] = ("Dungeon: %s | notes: %s"):format(tostring(ctx.dungeon or "none (not in a dungeon)"), tr and table.concat(tf, ", ") or "none for this one")
  local sc = {}; for _, n in ipairs(DP.ORDER) do if ctx.have[n] then sc[#sc + 1] = ("%s %.1f"):format(n, ctx.score[n] or 0) end end
  L[#L + 1] = "Scores: " .. table.concat(sc, ", ")
  for _, r in ipairs(rows) do L[#L + 1] = "  " .. r end
  return table.concat(L, "\n")
end
function DP.Preview()
  ns.Preview.Show("demonpick", "Demon pick preview", function(p)
    p:Box(0, 0, 340, 96, .09, .09, .12, .96); p:Icon(6, 6, 24, "Interface\\Icons\\Spell_Shadow_SummonFelHunter"); p:Text(36, 6, "Bring your Felhunter", 1, 1, 1)
    p:Text(36, 26, "casters and healers here: Spell Lock interrupts.", .8, .8, .85, 296); p:Text(36, 44, "Scholomance: necromancers and undead.", .7, .7, .75, 296); p:Text(36, 62, "Succubus: undead cannot be seduced.", .7, .7, .75, 296)
  end)
end
S.Define("pet", {
  { key = "dungeonTraits", default = true, class = "WARLOCK", kind = "check", label = "Use the dungeon", tip = "Take the dungeon into account when picking a demon (casters, undead, humanoids, fire-proof enemies). Mentor's own advice for the Classic dungeons.", tab = "Cards" },
  { key = "dungeonSwitch", default = true, class = "WARLOCK", kind = "check", label = "Remind", tip = "Remind on group change. In a dungeon, when someone joins or leaves and another demon would suit the new group better, the demon card comes back once with the reason (and a summon button).", tab = "Cards" },
})
ns.Mark("Helpers/DemonPick")

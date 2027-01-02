local ns = AzerothMentor5NS
-- Warlock: what the class is, how it fights, its stats and its spells, on WoW Forever. Levels come from Finish.lua (the live spell book), talents and builds from
-- ForeverTalents.lua, stat values from Items/Weights.lua, the press order from NextPress/Data_Forever.lua. 5.0.835: the Classic talent trees, keys and macros are gone.
local Core = _G.AzerothMentor
if not Core or not Core.RegisterClass then return end
local I = "Interface\\Icons\\"

Core.RegisterClass("WARLOCK", {
  name = "Warlock",
  -- 1.10.0 kill-order notes (only shown to Warlocks)
  killOrderNotes = {
    Demon = "Warlock: Banish can hold one Demon. Then don't hit it.",
    Elemental = "Warlock: Banish can hold one Elemental. Then don't hit it.",
    any = "Warlock: Fear makes an enemy run - it can bring more friends. In a group, don't Fear unless the tank says so.",
  },
  -- 1.9.0 leveling tips (shown only to Warlocks). Sources: docs/LEVELING_RESEARCH.md.
  levelTips = {
    "Let your pet go first, or put Corruption and Bane of Agony on and let them work.",
    "Wand (Shoot) at the end saves mana. Drain Life gives you health back. A cheap level 5 wand from the Auction House (about 2 silver) lasts until about level 15.",
    "One monster: Immolate and Bane of Agony, then wand it. That is high damage for almost no mana.",
    "Several monsters on you: only put Bane of Agony on each. Skip Immolate, because every hit knocks your cast back. Fear can handle two or three monsters at once.",
    "Life Tap turns health into mana. Then eat to get the health back - eating is faster than drinking.",
    "At level 10 get the Voidwalker. It holds monsters on itself so you take less damage.",
    "Keep a few Soul Shards (Drain Soul as a monster dies). Don't fill your bags with them.",
  },
  hasTank = false,
  -- 1.7.1: Warlock goals. "Hard to kill" is honest: Drain Life, Siphon Life and Soul Link heal or protect you,
  -- but Warlocks have no taunt, so it is never called tanking.
  talentGoals = {
    { key = "SOLO", label = "Leveling / Solo", desc = "damage-over-time spells, drains and your Voidwalker. Very safe alone." },
    { key = "DPS", label = "Damage (Affliction)", desc = "Damage-over-time spells that hit harder and longer, then Shadow Bolt. Best with a group." },
    { key = "TANK", label = "Hard to kill (Demonology)", desc = "Soul Link and a tough demon. You are hard to kill, but you do less damage. Not a tank for groups." },
  },
  defaultGoal = "SOLO",
  -- made-up trainer persona (not a real NPC)
  -- 1.8.0 Target coach: what to press on a normal enemy (only spells you know are shown; first known spell in a step wins)
  castOrder = {
    steps = {
      { spells = { { "Corruption", 172 }, { "Immolate", 348 } }, why = "Start with damage over time: it keeps hurting while you do other things." },
      { spells = { { "Bane of Agony", 980 } }, why = "Hurts more and more the longer it runs." },
      { pet = true, label = "Pet: Attack", icon = "Interface\\Icons\\Spell_Shadow_SummonImp", why = "Send your demon in so the enemy hits it, not you." },
      { spells = { { "Shadow Bolt", 686 }, { "Shoot", 5019 } }, why = "Shadow Bolt for big damage, or your wand to save mana." },
      { spells = { { "Drain Life", 689 } }, why = "Getting low? Drain Life hurts it and heals you." },
    },
    after = { { spells = { { "Life Tap", 1454 } }, why = "After the fight: trade some health for mana, then eat." } },
    situational = {
      { spell = "Banish", id = 710, types = { Demon = true, Elemental = true }, why = "A demon or elemental? Banish locks it away for a while." },
      { spell = "Fear", id = 5782, notTypes = { Undead = true, Mechanical = true }, why = "Second enemy? Fear makes one run away. Careful: it may bring friends." },
    },
  },
  manaTip = "Low mana - Life Tap if your health is high, or sit and drink",
  deathTip = "Send your Voidwalker in first, put your damage-over-time spells up from range, and Drain Life if you get low.",
  runawayTip = "Send your demon at the enemy, then run back the way you came. Death Coil or Fear can buy time.",
  roleText = {
    TANK = { "You are the hard-to-kill build (not a real tank).", "Your Voidwalker takes the hits. Soul Link shares damage with it, and you drain health back.", "You cannot protect friends. In a group, let the real tank pull and keep your demon off their enemies." },
    DPS = { "You do DAMAGE.", "Curses and damage-over-time spells on the tank's target. Let the tank hit first; don't Fear in dungeons.", "Put your Imp on Passive or Defensive so it doesn't pull. Hand out Healthstones." },
  },
  overview = {
    "Warlocks are dark casters who curse enemies, burn them with fire and shadow, and command demons.",
    "You wear cloth, so let your demon (Voidwalker) hold the enemy while your damage-over-time spells work.",
    "Three talent trees: Affliction (curses and drains), Demonology (stronger demons and you), Destruction (big fire and shadow hits).",
    "Core idea while leveling: damage-over-time spells on the enemy, your pet holds it, wand or Drain Life to finish. Life Tap for mana instead of drinking.",
  },
  statsCare = { Stamina = true, Intellect = true },
  statNotes = {
    Stamina = "Warlocks love Stamina: more health means more Life Taps and a safer drain-tank.",
    Intellect = "A bigger mana pool and a little spell crit. About a third of Spell power.",
    Spirit = "Weak for Warlocks. Life Tap gets stronger with Spirit.",
  },
  statPriority = {
    "Spell power or Shadow damage first. Fire damage too for Destruction and Demonology.",
    "Then Stamina (Life Tap turns it into mana), Intellect, and a better wand while leveling.",
    "At 60: Crit, Hit, Haste.",
    "Cloth only. Strength and Agility do nothing for you.",
  },

  abilities = {
    { group = "Damage", name = "Shadow Bolt", id = 686, level = 1, desc = "A dark bolt of shadow damage.", when = "Your main hit. Use it when your damage-over-time spells are up.", kid = "Throw a ball of darkness." },
    { group = "Damage", name = "Immolate", id = 348, level = 1, desc = "Fire hit plus fire damage over 15 sec.", when = "On every enemy that lives longer than a few seconds.", kid = "Set the enemy on fire." },
    { group = "Damage", name = "Corruption", id = 172, level = 4, desc = "Shadow damage over 18 sec.", when = "First thing on every enemy.", kid = "Slow shadow damage that keeps hurting." },
    { group = "Damage", name = "Bane of Agony", id = 980, level = 8, desc = "Shadow damage over 24 sec that gets stronger at the end. A bane and a curse can be on one enemy together.", when = "On every enemy that isn't almost dead.", kid = "A curse that hurts more and more." },
    { group = "Damage", name = "Drain Soul", id = 1120, level = 10, desc = "Channeled shadow damage. If the target dies while you drain, you get a Soul Shard.", when = "When the enemy is almost dead, to get a shard.", kid = "Catch the enemy's soul in a purple stone." },
    { group = "Damage", name = "Drain Life", id = 689, level = 14, desc = "Channeled: steals health from the enemy to you.", when = "When you're hurt and the enemy is busy with your demon.", kid = "Suck health back from the enemy." },
    { group = "Damage", name = "Searing Pain", id = 5676, level = 18, desc = "Fast fire hit that makes a lot of threat.", when = "Rarely in groups (pulls aggro). Fine solo.", kid = "A quick fire zap." },
    { group = "Damage", name = "Rain of Fire", id = 5740, level = 20, desc = "Fire rains on an area for 8 sec (channeled).", when = "Many weak enemies together, in groups only when the tank is ready.", kid = "Fire falls from the sky on a group." },
    { group = "Damage", name = "Drain Mana", id = 5138, level = 24, desc = "Steals mana from the enemy.", when = "Against enemy casters.", kid = "Steal the enemy's blue magic." },
    { group = "Damage", name = "Hellfire", id = 1949, level = 30, desc = "Burns everything near you - and you too.", when = "Groups of enemies around you, with a healer. Careful!", kid = "Fire all around you. It hurts you too!" },
    { group = "Damage", name = "Soul Fire", id = 6353, level = 48, desc = "Huge, slow fire hit. Costs a Soul Shard.", when = "Opener on a big enemy.", kid = "A giant fireball made from a soul." },
    { group = "Damage", name = "Death Coil", id = 6789, level = 42, desc = "Damage that heals you and makes the enemy run in horror for 3 sec.", when = "Emergency: escape or stop a caster.", kid = "Scare an enemy away and heal yourself." },
    { group = "Curses", name = "Curse of Weakness", id = 702, level = 4, desc = "The enemy hits less hard.", when = "Against strong melee enemies if no other curse is needed.", kid = "Make the enemy weaker." },
    { group = "Curses", name = "Curse of Recklessness", id = 704, level = 14, desc = "Lowers the enemy's armor; it won't run away in fear.", when = "Stops runners (humanoids that flee at low health).", kid = "The enemy won't run away." },
    { group = "Curses", name = "Curse of Tongues", id = 1714, level = 26, desc = "Enemy spells cast much slower.", when = "Against enemy casters.", kid = "The enemy talks slowly when casting." },
    { group = "Curses", name = "Curse of the Elements", id = 440892, level = 20, desc = "Enemy takes more fire and frost damage.", when = "In groups with mages or other Warlocks.", kid = "The enemy takes more magic damage." },
    { group = "Curses", name = "Bane of Doom", id = 603, level = 60, desc = "Huge shadow damage after 1 minute.", when = "Long boss fights only.", kid = "A very slow, very big curse." },
    { group = "Survival", name = "Life Tap", id = 1454, level = 6, desc = "Turns some of your health into mana.", when = "Out of mana but health is high. Then heal with Drain Life.", kid = "Trade red health for blue mana." },
    { group = "Survival", name = "Fear", id = 5782, level = 8, desc = "Makes one enemy run away for up to 20 sec. Damage can break it.", when = "Solo only. In dungeons, a feared enemy can run into more enemies!", kid = "Make one enemy run away scared." },
    { group = "Survival", name = "Health Funnel", id = 755, level = 12, desc = "Gives your health to your demon.", when = "Your Voidwalker is low and you're healthy.", kid = "Share your health with your pet." },
    { group = "Survival", name = "Howl of Terror", id = 5484, level = 40, desc = "Fears up to 5 enemies near you.", when = "Emergency when several enemies hit you (solo).", kid = "Scare all nearby enemies away." },
    { group = "Survival", name = "Shadow Ward", id = 6229, level = 32, desc = "Absorbs shadow damage.", when = "Against shadow casters.", kid = "A shield against shadow magic." },
    { group = "Survival", name = "Banish", id = 710, level = 28, desc = "Freezes a demon or elemental for up to 30 sec. It can't be hurt either.", when = "Crowd control on demons/elementals in dungeons.", kid = "Lock a demon in a magic bubble." },
    { group = "Survival", name = "Subjugate Demon", id = 1098, level = 30, desc = "Controls a demon for a while.", when = "Advanced: borrow a strong demon.", kid = "Make an enemy demon work for you." },
    { group = "Demons", name = "Summon Imp", id = 688, level = 1, desc = "A small fire demon that shoots firebolts and gives Blood Pact (+Stamina).", when = "Groups (Blood Pact for everyone) and early levels.", kid = "A tiny fire friend." },
    { group = "Demons", name = "Summon Voidwalker", id = 697, level = 10, desc = "A tough demon that holds enemies for you. Needs a Soul Shard.", when = "Questing alone. Your best friend while leveling.", kid = "A big purple bodyguard." },
    { group = "Demons", name = "Summon Succubus", id = 712, level = 20, desc = "A damage demon that can Seduce (stun) a humanoid.", when = "Damage while soloing with Drain Life, or crowd control.", kid = "A fast fighter that can put people to sleep." },
    { group = "Demons", name = "Summon Felhunter", id = 691, level = 30, desc = "A demon that eats enemy magic and silences casters.", when = "Against casters and in PvP.", kid = "A magic-eating dog." },
    { group = "Demons", name = "Inferno", id = 1122, level = 50, desc = "Calls a huge Infernal from the sky. You need Subjugate Demon to keep it under control.", when = "Advanced. Outdoors only.", kid = "A giant rock monster falls from the sky." },
    { group = "Demons", name = "Ritual of Doom", id = 18540, level = 60, desc = "Summons a Doomguard with 4 helpers. Dangerous.", when = "Advanced raid trick.", kid = "A very big, very scary demon." },
    { group = "Demons", name = "Summon Felsteed", id = 5784, level = 40, desc = "Your class mount (from a quest).", when = "Riding from level 40.", kid = "A fire horse!" },
    { group = "Stones", name = "Create Healthstone", id = 6201, level = 10, desc = "Makes a stone that heals instantly. Costs a Soul Shard.", when = "Before dungeons: one for each friend.", kid = "A green candy that heals you." },
    { group = "Stones", name = "Create Soulstone", id = 693, level = 18, desc = "Makes a stone that lets someone come back to life after dying.", when = "Put it on the healer before a dungeon boss.", kid = "A stone that saves a life once." },
    { group = "Stones", name = "Create Firestone", id = 6366, level = 28, desc = "A weapon stone: more spell crits and Fire damage.", when = "When most of your damage is Fire.", kid = "A hot stone for fire spells." },
    { group = "Stones", name = "Create Spellstone", id = 2362, level = 36, desc = "A weapon stone: faster casting and more Shadow damage.", when = "When most of your damage is Shadow.", kid = "A shield stone against magic." },
    { group = "Utility", name = "Ritual of Summoning", id = 698, level = 20, desc = "Brings a party member to you with the help of 2 others. Costs a Soul Shard.", when = "When a friend is far away from the dungeon.", kid = "Pull a friend through a magic portal." },
    { group = "Utility", name = "Unending Breath", id = 5697, level = 16, desc = "Breathe underwater for 10 min.", when = "Underwater quests. Cast it on friends too.", kid = "Breathe under water." },
    { group = "Utility", name = "Eye of Kilrogg", id = 126, level = 22, desc = "A flying eye you control to scout.", when = "Look ahead safely.", kid = "A flying eyeball to peek around." },
    { group = "Utility", name = "Sense Demons", id = 5500, level = 24, desc = "Shows demons on the minimap.", when = "Demon quests.", kid = "See demons on your map." },
    { group = "Utility", name = "Shoot", id = 5019, level = 1, desc = "Shoot with your wand. Costs no mana.", when = "Finish enemies and save mana.", kid = "Your free magic stick." },
    { group = "Buffs", name = "Demon Skin", id = 687, level = 1, desc = "More armor and health regen for 30 min.", when = "Keep it on until you learn Demon Armor.", kid = "Tough demon skin." },
    { group = "Buffs", name = "Demon Armor", id = 706, level = 20, desc = "Lots more armor, shadow resistance and health regen.", when = "Keep it on all the time.", kid = "Even tougher demon armor." },
    { group = "Buffs", name = "Detect Invisibility", id = 132, level = 26, desc = "See invisible enemies.", when = "Only where invisible enemies are.", kid = "See hidden things." },
    { group = "Talent spells", name = "Amplify Curse", id = 18288, level = 20, talent = true, desc = "Your next Bane of Agony or Curse of Weakness is much stronger.", when = "Right before Bane of Agony on a tough enemy.", kid = "Make a curse stronger." },
    { group = "Talent spells", name = "Siphon Life", id = 18265, level = 30, talent = true, desc = "Steals health over 30 sec.", when = "On every enemy while drain-tanking.", kid = "Slowly steal health." },
    { group = "Talent spells", name = "Fel Domination", id = 18708, level = 25, talent = true, desc = "Your next demon is summoned almost instantly.", when = "When your pet dies in a fight.", kid = "Call your pet super fast." },
    { group = "Talent spells", name = "Demonic Sacrifice", id = 18788, level = 20, talent = true, desc = "Sacrifice your demon for a strong buff.", when = "Raids, or when you don't need a pet.", kid = "Trade your pet for a power-up." },
    { group = "Talent spells", name = "Soul Link", id = 19028, level = 30, talent = true, desc = "Your demon takes 30% of your damage.", when = "Keep it on while soloing.", kid = "Your pet takes some hits for you." },
    { group = "Talent spells", name = "Shadowburn", id = 17877, level = 20, talent = true, desc = "Instant shadow hit. Gives a shard if the target dies soon.", when = "Finishing blow.", kid = "A fast finishing zap." },
    { group = "Talent spells", name = "Conflagrate", id = 1293817, level = 25, talent = true, desc = "Instant fire burst that uses up Immolate.", when = "After Immolate.", kid = "Make the fire explode." },
  },
  buffs = {
    { name = "Demon Armor", id = 706, self = true, accept = { "Demon Armor", "Demon Skin" }, short = "Missing: Demon Armor", desc = "+Armor and health regen. Keep it on (Demon Skin before level 20)." },
    { name = "Demon Skin", id = 687, self = true, accept = { "Demon Skin", "Demon Armor" }, short = "Missing: Demon Skin", desc = "+Armor. Replaced by Demon Armor at 20.", ["until"] = 20 },
    { name = "Blood Pact", id = 6307, self = true, party = true, toggle = "bloodPact", accept = { "Blood Pact" }, petSpell = "Summon Imp", short = "Blood Pact (Imp)?", desc = "Imp buff: +Stamina for you and your party. Summon the Imp in groups." },
    { name = "Detect Lesser Invisibility", id = 132, self = true, toggle = "detectInvis", accept = { "Detect Lesser Invisibility", "Detect Invisibility", "Detect Greater Invisibility" }, short = "Detect Invisibility?", desc = "Only where invisible enemies are. Turn on in Reminders settings." },
    { name = "Unending Breath", id = 5697, self = true, toggle = "underwater", accept = { "Unending Breath" }, short = "Unending Breath?", desc = "Only for underwater quests." },
  },
})
do local _, n = ...; if n then n.stage = "data:Class_Warlock" end end

-- WoW Forever additions (3.35.0): sources are Blizzard deep dives, talentsforever.com, wowtbc.gg
do
  local C = _G.AzerothMentor
  local P = C and C.classes and C.classes.WARLOCK
  if P then
    P.forever = P.forever or { verified = "Community information. Check spell tooltips and your trainer in the live game." }
    local F = P.forever
    F.changes = F.changes or {}; F.abilities = F.abilities or {}; F.talentNotes = F.talentNotes or {}
    local seen = {}; for _, a in ipairs(F.abilities) do seen[a.name] = true end
    for _, a in ipairs(P.abilities or {}) do seen[a.name] = true end
    local function A(group, name, level, desc, when, icon, note) if not seen[name] then seen[name] = true; F.abilities[#F.abilities + 1] = { group = group, name = name, level = level, desc = desc, when = when, icon = "Interface\\Icons\\" .. icon, note = note or "New on Forever" } end end
    local function TN(name, text) if not F.talentNotes[name] then F.talentNotes[name] = text end end
    A("Curses", "Bane of Agony", nil, "Banes and Curses are now separate, so you can run one Bane and one Curse on an enemy.", "On every enemy you fight.", "Spell_Shadow_CurseOfSargeras")
    A("Spells", "Incinerate", 40, "A new Destruction fire spell.", "A fire filler.", "Spell_Fire_FlameBolt")
    TN("Wrack", "Forever: new Affliction talent. Check the current effect in your talent window.")
    TN("Bane of Havoc", "Forever: new Destruction ability.")
    TN("Demonic Pact", "Forever: new Demonology talent (from level 40). Summoning a different demon no longer ends Demonic Sacrifice, so you can sacrifice the Imp and keep a Succubus out.")
  end
end

-- WoW Forever additions (3.35.3): sources are Blizzard deep dives, talentsforever.com, wowtbc.gg
do
  local C = _G.AzerothMentor
  local P = C and C.classes and C.classes.WARLOCK
  if P then
    P.forever = P.forever or { verified = "Community information. Check spell tooltips and your trainer in the live game." }
    local F = P.forever
    F.changes = F.changes or {}; F.abilities = F.abilities or {}; F.talentNotes = F.talentNotes or {}
    local seen = {}; for _, a in ipairs(F.abilities) do seen[a.name] = true end
    for _, a in ipairs(P.abilities or {}) do seen[a.name] = true end
    local function A(group, name, level, desc, when, icon, note) if not seen[name] then seen[name] = true; F.abilities[#F.abilities + 1] = { group = group, name = name, level = level, desc = desc, when = when, icon = "Interface\\Icons\\" .. icon, note = note or "New on Forever" } end end
    local function TN(name, text) if not F.talentNotes[name] then F.talentNotes[name] = text end end
  end
end

-- WoW Forever additions (3.35.5): sources are Blizzard deep dives, talentsforever.com, wowtbc.gg
do
  local C = _G.AzerothMentor
  local P = C and C.classes and C.classes.WARLOCK
  if P then
    P.forever = P.forever or { verified = "Community information. Check spell tooltips and your trainer in the live game." }
    local F = P.forever
    F.changes = F.changes or {}; F.abilities = F.abilities or {}; F.talentNotes = F.talentNotes or {}
    local seen = {}; for _, a in ipairs(F.abilities) do seen[a.name] = true end
    for _, a in ipairs(P.abilities or {}) do seen[a.name] = true end
    local function A(group, name, level, desc, when, icon, note) if not seen[name] then seen[name] = true; F.abilities[#F.abilities + 1] = { group = group, name = name, level = level, desc = desc, when = when, icon = "Interface\\Icons\\" .. icon, note = note or "New on Forever" } end end
    local function TN(name, text) if not F.talentNotes[name] then F.talentNotes[name] = text end end
    TN("Wrack", "Forever: its damage doubled in the Nov 2 notes.")
    TN("Shadow and Flame", "Forever: now 4/8/12/16/20% damage (it was 2/4/6/8/10%).")
  end
end
do local n = select(2, ...); if n and n.Mark then n.Mark("Data/Class_Warlock") end end

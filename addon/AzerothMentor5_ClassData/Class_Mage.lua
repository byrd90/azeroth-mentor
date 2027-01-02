local ns = AzerothMentor5NS
-- Mage: what the class is, how it fights, its stats and its spells, on WoW Forever. Levels come from Finish.lua (the live spell book), talents and builds from
-- ForeverTalents.lua, stat values from Items/Weights.lua, the press order from NextPress/Data_Forever.lua. 5.0.835: the Classic talent trees, keys and macros are gone.
local Core = _G.AzerothMentor
if not Core or not Core.RegisterClass then return end
local I = "Interface\\Icons\\"

Core.RegisterClass("MAGE", {
  name = "Mage",
  -- 1.10.0 kill-order notes (only shown to Mages)
  killOrderNotes = {
    Humanoid = "Mage: Polymorph (sheep) can hold one person. Then nobody should hit it.",
    Beast = "Mage: Polymorph (sheep) works on beasts too. Then nobody should hit it.",
    any = "Mage: Frost Nova freezes the enemies near you. Step back, then hit the Skull.",
  },
  -- 1.9.0 leveling tips (shown only to Mages). Sources: docs/LEVELING_RESEARCH.md.
  levelTips = {
    "Make your own water and food (Conjure). Do it in town so you never pay for drinks.",
    "Frost is the easy way to level: Frostbolt slows the monster so it reaches you late.",
    "Monster too close? Frost Nova freezes it. Step back, then cast again.",
    "Finish weak monsters with your wand to save mana. A cheap level 5 wand from the Auction House (about 2 silver) is a big upgrade and lasts until about level 15.",
    "Drink to full mana before a big fight. Mages run out of mana fast.",
  },
  hasTank = false,
  -- 1.7.1: Mage goals (no healing, no tanking)
  talentGoals = {
    { key = "SOLO", label = "Leveling / Solo (Frost)", desc = "Easiest, safest way to level alone: slow and freeze enemies." },
    { key = "DPS", label = "Damage (Fire)", desc = "Big hits and crits. Best with a group." },
    { key = "ARCANE", label = "Mana-friendly (Arcane)", desc = "More mana, fewer drinking breaks, big bursts." },
  },
  defaultGoal = "SOLO",
  -- made-up trainer persona (not a real NPC)
  -- 1.8.0 Target coach: what to press on a normal enemy (only spells you know are shown; first known spell in a step wins)
  castOrder = {
    steps = {
      { spells = { { "Frostbolt", 116 }, { "Fireball", 133 } }, why = "Start from far away. Frostbolt also makes it walk slowly." },
      { spells = { { "Frostbolt", 116 }, { "Fireball", 133 } }, why = "Hit it again while it walks to you." },
      { spells = { { "Frost Nova", 122 } }, why = "When it gets close: freeze it, then take a few steps back." },
      { spells = { { "Fire Blast", 2136 } }, why = "A quick instant hit to finish it." },
      { spells = { { "Shoot", 5019 } }, why = "Low on mana? Your wand is free." },
    },
    after = { { spells = { { "Conjure Water", 5504 } }, why = "After the fight: sit and drink your water to get mana back." } },
    situational = {
      { spell = "Polymorph", id = 118, types = { Humanoid = true, Beast = true, Critter = true }, why = "Two enemies? Turn one into a sheep, fight the other." },
    },
  },
  manaTip = "Low mana - wand, then sit and drink your conjured water after the fight",
  deathTip = "Start from max range with Frostbolt. When the enemy reaches you, Frost Nova and step back, then keep casting.",
  runawayTip = "Frost Nova, then Blink away and run. Ice Block (talent) is your last chance.",
  roleText = {
    DPS = { "You do DAMAGE.", "Let the tank hit first. Polymorph only the target the group marks for you (the Moon).", "Before the run, make food and water for everyone. Watch your threat - Ice Block drops it." },
  },
  overview = {
    "Mages are cloth casters who throw Frost, Fire and Arcane magic.",
    "You hit hard from far away but you are fragile: keep enemies away with Frostbolt slows, Frost Nova and Blink.",
    "Three trees: Frost (slows and safety - easiest for leveling), Fire (big hits and crits), Arcane (more mana and burst).",
    "You make your own food and water, and later teleports and portals to the big cities - friends love you for it.",
  },
  statsCare = { Intellect = true, Spirit = true, Stamina = true },
  statNotes = {
    Intellect = "Mana and a little spell crit (60 points for 1%). Arcane wants it as much as Spell power; Fire and Frost want Spell power first.",
    Spirit = "Mana back faster between fights (less drinking). Good while leveling.",
    Stamina = "Still matters: more health means one more Frostbolt before you're in danger.",
  },
  statPriority = {
    "Spell power first, for every tree. While leveling also a better wand, Intellect and Stamina.",
    "At 60: Hit, Crit, Haste.",
    "Arcane only: Intellect is worth as much as Spell power, and Spirit helps.",
    "Fire: Crit most. Frost: Hit and Spell power.",
    "Cloth only. Strength and Agility do nothing for you.",
  },

  abilities = {
    { group = "Damage", name = "Fireball", id = 133, level = 1, desc = "A ball of fire, plus a little burn over time.", when = "Your first spell. Later, the main Fire spell.", kid = "Throw a ball of fire." },
    { group = "Damage", name = "Frostbolt", id = 116, level = 4, desc = "Frost damage that slows the enemy's movement.", when = "Main leveling spell: the enemy walks slowly, so you get more casts.", kid = "An ice arrow that makes the enemy slow." },
    { group = "Damage", name = "Fire Blast", id = 2136, level = 6, desc = "Instant fire damage. Short cooldown.", when = "To finish an enemy or hit while moving.", kid = "A quick fire pop." },
    { group = "Damage", name = "Arcane Missiles", id = 5143, level = 8, desc = "Channeled purple missiles over 5 sec.", when = "When the enemy is frozen or far away. Hits interrupt it unless you have the talent.", kid = "Shoot many magic sparks." },
    { group = "Damage", name = "Scorch", id = 2948, level = 22, desc = "Fast, small fire hit.", when = "While moving, or to stack Improved Scorch (Fire).", kid = "A quick little burn." },
    { group = "Damage", name = "Shoot", id = 5019, level = 1, desc = "Use your wand. Free - no mana.", when = "When mana is low, or to finish an almost-dead enemy.", kid = "Zap with your magic stick. It's free!" },
    { group = "Area damage", name = "Arcane Explosion", id = 1449, level = 14, desc = "Hits every enemy close around you. Instant.", when = "Many enemies at your feet (after Frost Nova). Costs a lot of mana.", kid = "A magic boom all around you." },
    { group = "Area damage", name = "Flamestrike", id = 2120, level = 16, desc = "Fire on an area you click, plus a burn on the ground.", when = "Groups of enemies standing still (tank is holding them).", kid = "Fire falls on a spot you choose." },
    { group = "Area damage", name = "Blizzard", id = 10, level = 20, desc = "Ice rains on an area for 8 sec (channeled).", when = "Many enemies together. With the talent it slows them - kiting packs.", kid = "Make it snow ice on the enemies." },
    { group = "Area damage", name = "Cone of Cold", id = 120, level = 26, desc = "Frost cone in front of you that slows.", when = "Enemies close in front of you.", kid = "Blow cold air at the enemies." },
    { group = "Control", name = "Polymorph", id = 118, level = 8, desc = "Turns a humanoid or beast into a sheep for a while. Any damage breaks it.", when = "Two enemies: sheep one, fight the other. In groups: only the target with the Moon mark.", kid = "Turn an enemy into a sheep! Don't hit the sheep." },
    { group = "Control", name = "Frost Nova", id = 122, level = 10, desc = "Freezes enemies near you in place for 8 sec.", when = "An enemy reached you: freeze it, step away, keep casting.", kid = "Freeze the enemies' feet to the ground." },
    { group = "Control", name = "Counterspell", id = 2139, level = 24, desc = "Interrupts a spell and locks that school for a while.", when = "An enemy caster starts a heal or a big spell.", kid = "Stop the enemy's magic!" },
    { group = "Escape", name = "Blink", id = 1953, level = 20, desc = "Teleports you 20 yards forward. Breaks stuns and roots.", when = "After Frost Nova, to get far away. Face the way you want to go!", kid = "Jump forward like magic." },
    { group = "Escape", name = "Ice Block", id = 11958, level = 25, talent = true, desc = "Frozen in ice: no damage for 10 sec. Clears threat-ish problems.", when = "You're about to die, or you pulled aggro in a group.", kid = "Hide inside an ice cube." },
    { group = "Escape", name = "Mana Shield", id = 1463, level = 20, desc = "Damage takes mana instead of health.", when = "Emergency when you have mana but low health.", kid = "Your blue bar protects your red bar." },
    { group = "Mana", name = "Evocation", id = 12051, level = 20, desc = "Channel 8 sec to get lots of mana back. Long cooldown.", when = "Out of mana in a long fight, when it's safe.", kid = "Breathe in magic to fill your blue bar." },
    { group = "Mana", name = "Conjure Mana Agate", id = 759, level = 28, desc = "Makes a mana gem. Use it for instant mana (Jade 38, Citrine 48, Ruby 58).", when = "Make one before every hard fight. Use it in the fight.", kid = "A green stone full of mana." },
    { group = "Buffs", name = "Arcane Intellect", id = 1459, level = 1, desc = "+Intellect (more mana) for an hour.", when = "Keep it on you and every caster in your group.", kid = "Make yourself and friends smarter." },
    { group = "Buffs", name = "Frost Armor", id = 168, level = 1, desc = "+Armor; enemies that hit you get slowed.", when = "Early levels. Replaced by Ice Armor at 30.", kid = "Icy armor that slows enemies." },
    { group = "Buffs", name = "Ice Armor", id = 7302, level = 30, desc = "More armor and frost resistance; slows attackers.", when = "Solo questing (safe).", kid = "Thick ice armor." },
    { group = "Buffs", name = "Mage Armor", id = 6117, level = 34, desc = "Resist magic and keep half of your mana regen while casting.", when = "Groups and long fights - more mana.", kid = "Armor that helps your mana." },
    { group = "Buffs", name = "Arcane Brilliance", id = 23028, level = 56, desc = "Arcane Intellect for your whole group. Needs Arcane Powder.", when = "Raids and big groups.", kid = "Smart buff for everybody." },
    { group = "Buffs", name = "Dampen Magic", id = 604, level = 12, desc = "Less magic damage taken, but healing is weaker too.", when = "Rarely. Usually leave it off.", kid = "A buff you rarely need." },
    { group = "Buffs", name = "Amplify Magic", id = 1008, level = 18, desc = "More magic damage taken, but healing is stronger too.", when = "Sometimes in raids. Usually leave it off.", kid = "A buff you rarely need." },
    { group = "Food and water", name = "Conjure Water", id = 5504, level = 4, desc = "Makes water that brings mana back. Better ranks at 10, 20, 30, 40, 50, 60.", when = "Before questing and for your whole group.", kid = "Make magic water. Free!" },
    { group = "Food and water", name = "Conjure Food", id = 587, level = 6, desc = "Makes food that brings health back.", when = "Before questing and for warriors and rogues in your group.", kid = "Make magic bread. Free!" },
    { group = "Utility", name = "Remove Lesser Curse", id = 475, level = 18, desc = "Removes a curse from you or a friend.", when = "Someone has a curse debuff (purple border).", kid = "Take off a bad curse." },
    { group = "Utility", name = "Slow Fall", id = 130, level = 12, desc = "You fall slowly and take no fall damage. Needs a Light Feather.", when = "Jumping off cliffs, or to save a friend.", kid = "Float down like a feather." },
    { group = "Teleports", name = "Teleport: Stormwind", id = 3561, level = 20, faction = "Alliance", desc = "Teleports you to Stormwind. Needs a Rune of Teleportation.", when = "Going home to train or sell.", kid = "Zap yourself to Stormwind." },
    { group = "Teleports", name = "Teleport: Ironforge", id = 3562, level = 20, faction = "Alliance", desc = "Teleports you to Ironforge. Needs a Rune of Teleportation.", when = "Going home to train or sell.", kid = "Zap yourself to Ironforge." },
    { group = "Teleports", name = "Teleport: Darnassus", id = 3565, level = 30, faction = "Alliance", desc = "Teleports you to Darnassus. Needs a Rune of Teleportation.", when = "Going to Darnassus.", kid = "Zap yourself to the tree city." },
    { group = "Teleports", name = "Teleport: Orgrimmar", id = 3567, level = 20, faction = "Horde", desc = "Teleports you to Orgrimmar. Needs a Rune of Teleportation.", when = "Going home to train or sell.", kid = "Zap yourself to Orgrimmar." },
    { group = "Teleports", name = "Teleport: Undercity", id = 3563, level = 20, faction = "Horde", desc = "Teleports you to Undercity. Needs a Rune of Teleportation.", when = "Going home to train or sell.", kid = "Zap yourself to Undercity." },
    { group = "Teleports", name = "Teleport: Thunder Bluff", id = 3566, level = 30, faction = "Horde", desc = "Teleports you to Thunder Bluff. Needs a Rune of Teleportation.", when = "Going to Thunder Bluff.", kid = "Zap yourself to Thunder Bluff." },
    { group = "Portals", name = "Portal: Stormwind", id = 10059, level = 40, faction = "Alliance", desc = "Opens a portal to Stormwind your group can click. Needs a Rune of Portals.", when = "Taking friends home after a dungeon.", kid = "A magic door to Stormwind for everyone." },
    { group = "Portals", name = "Portal: Ironforge", id = 11416, level = 40, faction = "Alliance", desc = "Portal to Ironforge for your group. Needs a Rune of Portals.", when = "Taking friends home.", kid = "A magic door to Ironforge." },
    { group = "Portals", name = "Portal: Darnassus", id = 11419, level = 50, faction = "Alliance", desc = "Portal to Darnassus for your group. Needs a Rune of Portals.", when = "Taking friends home.", kid = "A magic door to the tree city." },
    { group = "Portals", name = "Portal: Orgrimmar", id = 11417, level = 40, faction = "Horde", desc = "Portal to Orgrimmar for your group. Needs a Rune of Portals.", when = "Taking friends home after a dungeon.", kid = "A magic door to Orgrimmar." },
    { group = "Portals", name = "Portal: Undercity", id = 11418, level = 40, faction = "Horde", desc = "Portal to Undercity for your group. Needs a Rune of Portals.", when = "Taking friends home.", kid = "A magic door to Undercity." },
    { group = "Portals", name = "Portal: Thunder Bluff", id = 11420, level = 50, faction = "Horde", desc = "Portal to Thunder Bluff for your group. Needs a Rune of Portals.", when = "Taking friends home.", kid = "A magic door to Thunder Bluff." },
    { group = "Talent spells", name = "Cold Snap", id = 12472, level = 30, talent = true, desc = "Resets your Frost cooldowns (Frost Nova, Ice Block...).", when = "Emergency: Frost Nova again, or a second Ice Block.", kid = "Get your ice spells back." },
    { group = "Talent spells", name = "Ice Barrier", id = 11426, level = 40, talent = true, desc = "An ice shield that soaks damage.", when = "Before every pull when solo.", kid = "An ice bubble around you." },
    { group = "Talent spells", name = "Presence of Mind", id = 12043, level = 30, talent = true, desc = "Your next spell is instant.", when = "Emergency, or with a big slow spell.", kid = "Your next spell is super fast." },
    { group = "Talent spells", name = "Arcane Power", id = 12042, level = 40, talent = true, desc = "Spells hit 30% harder but cost more mana, for 15 sec.", when = "Big fights and bosses.", kid = "Power up for a short time." },
    { group = "Talent spells", name = "Pyroblast", id = 11366, level = 20, talent = true, desc = "Huge, slow fire hit plus a burn.", when = "Opener from far away.", kid = "A giant fireball." },
    { group = "Talent spells", name = "Blast Wave", id = 11113, level = 30, talent = true, desc = "Fire wave around you: damage, knock-back-ish slow.", when = "Enemies at your feet.", kid = "A fire wave pushes enemies." },
    { group = "Talent spells", name = "Combustion", id = 11129, level = 40, talent = true, desc = "Your fire spells crit more until 3 crits.", when = "Boss fights.", kid = "Make your fire super hot." },
  },
  buffs = {
    { name = "Arcane Intellect", id = 1459, self = true, party = true, accept = { "Arcane Intellect", "Arcane Brilliance" }, short = "Missing: Arcane Intellect", desc = "+Intellect for an hour. Give it to every caster." },
    { name = "Frost Armor", id = 168, self = true, accept = { "Frost Armor", "Ice Armor", "Mage Armor" }, short = "Missing: armor (Frost/Ice/Mage)", desc = "Keep one armor on: Frost Armor early, Ice Armor solo, Mage Armor in groups." },
  },
})
do local _, n = ...; if n then n.stage = "data:Class_Mage" end end

-- WoW Forever additions (3.35.0): sources are Blizzard deep dives, talentsforever.com, wowtbc.gg
do
  local C = _G.AzerothMentor
  local P = C and C.classes and C.classes.MAGE
  if P then
    P.forever = P.forever or { verified = "Community information. Check spell tooltips and your trainer in the live game." }
    local F = P.forever
    F.changes = F.changes or {}; F.abilities = F.abilities or {}; F.talentNotes = F.talentNotes or {}
    local seen = {}; for _, a in ipairs(F.abilities) do seen[a.name] = true end
    for _, a in ipairs(P.abilities or {}) do seen[a.name] = true end
    local function A(group, name, level, desc, when, icon, note) if not seen[name] then seen[name] = true; F.abilities[#F.abilities + 1] = { group = group, name = name, level = level, desc = desc, when = when, icon = "Interface\\Icons\\" .. icon, note = note or "New on Forever" } end end
    local function TN(name, text) if not F.talentNotes[name] then F.talentNotes[name] = text end end
    A("Spells", "Frostfire Bolt", 40, "A bolt that is both Fire and Frost. Ranks come at 50 and 60.", "Your main filler after level 40.", "Spell_Fire_FrostResistTotem")
    A("Spells", "Arcane Blast", nil, "Rank 1 comes from the Arcane talent tree. Ranks 2 to 5 come at 30, 40, 50 and 60.", "Arcane damage filler.", "Spell_Arcane_Blast")
    A("Spells", "Ice Lance", nil, "Rank 1 comes from the Frost talent tree. More ranks come from 28 to 56.", "Hit a frozen enemy.", "Spell_Frost_FrostBlast")
    A("Utility", "Comprehend Scroll", 6, "Reads an untranslated scroll.", "When you find a scroll you cannot read.", "INV_Scroll_03")
    A("Utility", "Teleport: Dalaran", 50, "A teleport to Dalaran. The game files list it for Alliance races only, and the trainer does not sell it. Where you learn it is not known yet.", "A fast trip to the Dalaran dungeon area.", "Spell_Arcane_TeleportStormWind")
    TN("Heating Up", "Forever: new Fire talent. Check the current effect in your talent window.")
    TN("Fingers of Frost", "Forever: new Frost talent. Check the current effect in your talent window.")
    TN("Missile Barrage", "Forever: new Arcane talent. Check the current effect in your talent window.")
  end
end

-- WoW Forever additions (3.35.3): sources are Blizzard deep dives, talentsforever.com, wowtbc.gg
do
  local C = _G.AzerothMentor
  local P = C and C.classes and C.classes.MAGE
  if P then
    P.forever = P.forever or { verified = "Community information. Check spell tooltips and your trainer in the live game." }
    local F = P.forever
    F.changes = F.changes or {}; F.abilities = F.abilities or {}; F.talentNotes = F.talentNotes or {}
    local seen = {}; for _, a in ipairs(F.abilities) do seen[a.name] = true end
    for _, a in ipairs(P.abilities or {}) do seen[a.name] = true end
    local function A(group, name, level, desc, when, icon, note) if not seen[name] then seen[name] = true; F.abilities[#F.abilities + 1] = { group = group, name = name, level = level, desc = desc, when = when, icon = "Interface\\Icons\\" .. icon, note = note or "New on Forever" } end end
    local function TN(name, text) if not F.talentNotes[name] then F.talentNotes[name] = text end end
    A("Spells", "Arcane Wrath", nil, "A 16-point Arcane talent: a Fireball-like hit with a 3.5 second cast.", "", "Spell_Arcane_StarFire")
  end
end


-- WoW Forever additions (3.35.5): sources are Blizzard deep dives, talentsforever.com, wowtbc.gg
do
  local C = _G.AzerothMentor
  local P = C and C.classes and C.classes.MAGE
  if P then
    P.forever = P.forever or { verified = "Community information. Check spell tooltips and your trainer in the live game." }
    local F = P.forever
    F.changes = F.changes or {}; F.abilities = F.abilities or {}; F.talentNotes = F.talentNotes or {}
    local seen = {}; for _, a in ipairs(F.abilities) do seen[a.name] = true end
    for _, a in ipairs(P.abilities or {}) do seen[a.name] = true end
    local function A(group, name, level, desc, when, icon, note) if not seen[name] then seen[name] = true; F.abilities[#F.abilities + 1] = { group = group, name = name, level = level, desc = desc, when = when, icon = "Interface\\Icons\\" .. icon, note = note or "New on Forever" } end end
    local function TN(name, text) if not F.talentNotes[name] then F.talentNotes[name] = text end end
    TN("Incineration", "Forever: Fire talent with up to 5 points for 10% crit on affected spells.")
    TN("Precision", "Forever: Arcane Focus merged into it.")
  end
end
do local n = select(2, ...); if n and n.Mark then n.Mark("Data/Class_Mage") end end

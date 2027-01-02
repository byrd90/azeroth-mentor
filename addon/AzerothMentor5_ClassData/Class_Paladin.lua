local ns = AzerothMentor5NS
-- Paladin: what the class is, how it fights, its stats and its spells, on WoW Forever. Levels come from Finish.lua (the live spell book), talents and builds from
-- ForeverTalents.lua, stat values from Items/Weights.lua, the press order from NextPress/Data_Forever.lua. 5.0.835: the Classic talent trees, keys and macros are gone.
local Core = _G.AzerothMentor
if not Core or not Core.RegisterClass then return end
local function A(group, name, level, desc, when, extra) local a = { group = group, name = name, level = level, desc = desc, when = when }; if extra then for k, v in pairs(extra) do a[k] = v end end return a end
local I = "Interface\\Icons\\"
local F = Core.compat and Core.compat:IsForever() or false  -- this file only loads on Era and Forever
Core.RegisterClass("PALADIN", {
  name = "Paladin",
  hasTank = true,
  killOrderNotes = {
    Undead = "Paladin: Exorcism and Holy Wrath hit undead hard. Turn Undead can hold one.",
    Humanoid = "Paladin: Hammer of Justice stuns a caster or a runner. Kill the healer first.",
    any = "Paladin: Judgement the Skull, then hit it. Consecration helps if three or more are on you.",
  },
  levelTips = {
    "Seal of Righteousness, then Judgement, then melee. Reseal when it runs out.",
    "Keep a Blessing on yourself (Blessing of Might early on).",
    "Holy Light heals you between fights. Do not skip it when you are below half health.",
    "Divine Protection and Lay on Hands save you; learn them early.",
    "You are slow to kill at low levels. Wear the best armor you can find. Plate arrives at 40.",
  },
  talentGoals = {
    { key = "SOLO", label = "Leveling / Solo (Retribution)", desc = "Two-handed weapon, Seal of Command, strong healing between fights." },
    { key = "HEAL", label = "Healing (Holy)", desc = "Big heals, Holy Shock and Illumination. Plate armor healer." },
    { key = "TANK", label = "Tank (Protection)", desc = "Shield, Righteous Fury and Holy Shield. The shield tank for groups." },
  },
  defaultGoal = "SOLO",
  castOrder = {
    steps = {
      { spells = { { "Seal of Righteousness", 20154 }, { "Seal of Righteousness", 21084 }, { "Seal of Command", 20375 } }, why = "Seal first: your hits add holy damage." },
      { spells = { { "Holy Strike" } }, why = "From level 6: a holy weapon hit, every time it is ready." },
      { spells = { { "Judgement", 20271 } }, why = "Judge the seal for a big hit." },
      { spells = { { "Exorcism", 879 } }, why = "Undead or demon? Exorcism hits hard." },
      { spells = { { "Holy Light", 635 }, { "Flash of Light", 19750 } }, why = "Hurt? Heal yourself after the fight." },
    },
    after = { { spells = { { "Holy Light", 635 } }, why = "After the fight: Holy Light until your health is full." } },
    situational = { { spell = "Hammer of Justice", id = 853, types = {}, why = "Stuns an enemy for 6 seconds. Use it on a caster or a runner." } },
  },
  manaTip = "Mana low? Seal and Judge, and drink after the fight. Blessing of Wisdom helps.",
  deathTip = "Fight one enemy at a time. Heal after each fight. Use Divine Protection or Lay on Hands before you drop low.",
  runawayTip = "Hammer of Justice stuns one enemy. Divine Shield makes you safe for a moment but you cannot fight.",
  roleText = {
    TANK = { "You are the TANK.", "Righteous Fury ON. Pull, Judge, and keep Holy Shield up. Use Consecration on groups.", "Follow the Skull. Judging Seal of Fury is your taunt." },
    HEAL = { "You are the HEALER.", "Holy Light on the tank, Flash of Light in emergencies. Judge for Light and Wisdom.", "Blessings on the group. Drink between fights. Say 'mana' when you need a pause." },
    DPS = { "You do DAMAGE.", "Seal and Judge, then melee. Let the tank hit first.", "Righteous Fury OFF, so you do not steal enemies." },
  },
  overview = {
    "Paladins are plate-armor fighters with holy magic. You can tank, heal or fight with a two-handed weapon.",
    "Three trees: Holy (healing), Protection (shield tank), Retribution (two-handed damage).",
    "Seals add holy damage to your hits. Judgement uses a seal for a big strike. Blessings and Auras help the whole group.",
    "Paladins use mana. You can heal yourself between fights, so you rarely need bandages.",
  },
  statsCare = { Strength = true, Intellect = true, Stamina = true },
  statNotes = {
    Strength = "Attack Power for Retribution, and block value for Protection.",
    Intellect = "Mana and spell crit: the best stat for healing. Retribution: a talent turns part of it into spell damage.",
    Stamina = "Health. A tank's best stat.",
  },
  statPriority = {
    "Retribution: a slow two-hander, Strength, then Spell power (it lifts every Holy hit) and Intellect.",
    "At 60 add Hit, Crit and Haste.",
    "Healing: Intellect, Mana per 5, Crit (it gives mana back), +Healing. Spirit last.",
    "Tank: Stamina, Armor, Dodge, Parry, Defense, and Spell power for threat.",
    "Armor: mail, and plate from level 40. A cloth or leather piece with spell power can still be right.",
  },

  abilities = {
    A("Seals", "Seal of Righteousness", 1, "Your melee hits add holy damage for 30 seconds.", "Your default seal when leveling."),
    A("Seals", "Seal of the Crusader", 6, "Faster, weaker swings. Judge it and the enemy takes more Holy damage.", "Long fights, in a group."),
    A("Seals", "Seal of Command", 20, "Strong extra holy hits. Retribution talent.", "Retribution main seal.", { talent = true }),
    A("Seals", "Seal of Justice", 22, "Chance to stun with hits.", "Against runners."),
    A("Seals", "Seal of Light", 30, "Heals you when you hit.", "Leveling and healing support."),
    A("Seals", "Seal of Wisdom", 38, "Gives mana when you hit.", "Mana saving."),
    A("Attacks", "Judgement", 4, "Uses your seal for a big strike and a debuff on the enemy. It does not use up the seal.", "Every time it is ready."),
    A("Attacks", "Hammer of Justice", 8, "Stuns for 6 seconds.", "A caster or a runner."),
    A("Attacks", "Exorcism", 20, "Holy damage to undead and demons only.", "Undead and demon enemies."),
    A("Attacks", "Holy Wrath", 50, "Hurts all undead and demons near you.", "Undead dungeons."),
    A("Attacks", "Consecration", 20, "Holy ground that damages enemies standing in it. The first 4 take the most.", "Three or more enemies near you."),
    A("Healing", "Holy Light", 1, "Your main heal. Big, slow, great value.", "Heal yourself after fights; heal the tank."),
    A("Healing", "Flash of Light", 20, "A faster, smaller heal.", "Emergencies."),
    A("Healing", "Lay on Hands", 10, "Heals a friend (or you) for everything you have. 20 minute cooldown.", "When someone is about to die."),
    A("Healing", "Redemption", 12, "Brings a dead player back (out of combat).", "After a wipe."),
    A("Healing", "Holy Shock", 30, "Instant holy damage or heal. Holy talent.", "Quick heal or damage.", { talent = true }),
    A("Healing", "Cleanse", 42, "Removes poison, disease and magic effects.", "Whenever a friend has a bad effect."),
    A("Healing", "Purify", 8, "Removes poison and disease.", "Before you learn Cleanse."),
    A("Defense", "Divine Protection", 6, "You take no damage for a few seconds. Cannot attack. Causes Forbearance.", "Before a big hit."),
    A("Defense", "Divine Shield", 34, "Immune to everything and cannot attack for a few seconds.", "A real emergency."),
    A("Defense", "Blessing of Protection", 10, "A friend takes no physical damage for 10 seconds but cannot attack.", "Save a friend being hit hard."),
    A("Defense", "Righteous Fury", 10, "Holy threat goes up. Tanks use it.", "Tanking only."),
    A("Defense", "Holy Shield", 30, "Block chance and damage back for a while. Protection talent.", "Always up when tanking.", { talent = true }),
    A("Blessings", "Blessing of Might", 4, "More Attack Power for an hour.", "Melee fighters."),
    A("Blessings", "Blessing of Wisdom", 14, "More mana regeneration.", "Casters and healers."),
    A("Blessings", "Blessing of Freedom", 18, "Frees a friend from slows and roots.", "When someone is rooted."),
    A("Blessings", "Blessing of Kings", 20, "More stats for an hour. Your trainer teaches it.", "Everyone, if Might or Wisdom is not better."),
    A("Blessings", "Blessing of Sacrifice", 46, "You take part of a friend's damage.", "Help a friend survive."),
    A("Auras", "Devotion Aura", 1, "More armor for the party.", "Default aura."),
    A("Auras", "Retribution Aura", 16, "Enemies that hit your friends take holy damage.", "Dungeon groups."),
    A("Auras", "Concentration Aura", 22, "Spells are harder to interrupt.", "Against casters."),
    A("Auras", "Shadow Resistance Aura", 28, "Shadow resistance for the party.", "Shadow bosses."),
    A("Auras", "Frost Resistance Aura", 32, "Frost resistance for the party.", "Frost bosses."),
    A("Auras", "Fire Resistance Aura", 36, "Fire resistance for the party.", "Fire bosses."),
    A("Utility", "Summon Warhorse", 40, "Your Paladin mount, from a class quest.", "Ride it everywhere.", { note = "Class quest at level 40" }),
    A("Utility", "Turn Undead", 24, "Frightens an undead enemy.", "Crowd control on undead."),
    A("Utility", "Sense Undead", 20, "Shows undead nearby on the minimap.", "In undead zones."),
    A("Utility", "Divine Intervention", 30, "You give your life to save a friend; they are protected and healed.", "A last resort in a raid."),
  },
  buffs = {
    { name = "Blessing of Might", id = 19740, self = true, party = true, accept = { "Blessing of Might", "Greater Blessing of Might", "Blessing of Wisdom", "Greater Blessing of Wisdom", "Blessing of Kings", "Greater Blessing of Kings" }, short = "Missing: a Blessing", desc = "Keep a Blessing on yourself and your group." },
    { name = "Devotion Aura", id = 465, self = true, accept = { "Devotion Aura", "Retribution Aura", "Concentration Aura" }, short = "Missing: an Aura", desc = "Keep an Aura on." },
  },
})
-- WoW Forever: Holy Strike, Seal of Fury, Judgement does not consume seals, Consecration and Kings baseline at 20.
local P = Core.classes.PALADIN
if P then
  P.forever = {
    verified = "Community information (Warcraft Tavern). Check spell tooltips and your trainer in the live game.",
    talentNotes = {
      ["Improved Seal of Fury"] = "Forever: improves Seal of Fury, the Paladin tank taunt tool.",
      ["Swift Judgement"] = "Forever: a Protection talent; take it last in the level 30 build.",
      ["Templar's Bulwark"] = "Forever: Protection talent near the bottom of the tree.",
      ["Twist of Light"] = "Forever: Retribution capstone. A simpler Seal Twisting.",
      ["Sanctified Judgement"] = "Forever: gives Retribution mana from Judgement.",
      ["Reverence"] = "Forever: Holy mana talent.",
      ["Voice of Truth"] = "Forever: Holy talent.",
      ["Infusion of Light"] = "Forever: makes your Holy Shock help your heals.",
      ["Holy Conduit"] = "Forever: Retribution talent leading to Seal of Command.",
    },

    abilities = {
      A("Healing", "Light's Vigil", 40, "Your next Holy Shock on a friend has no cooldown and heals more. One per party.", "Healers: a big heal.", { icon = I .. "Spell_Holy_SearingLight", note = "New on Forever (reported as a Holy talent and a trained spell; check in your game)" }),
      A("Attacks", "Holy Strike", 6, "A melee strike with holy damage. 10 second cooldown.", "Use whenever ready.", { icon = I .. "Spell_Holy_HolyBolt", note = "Returns on Forever" }),
      A("Seals", "Seal of Fury", 10, "Small holy damage and a shield from your hits. Its Judgement taunts for a few seconds.", "Tanks: your only taunt.", { icon = I .. "Spell_Holy_SealOfWrath", note = "Returns on Forever" }),
    },
  }
end
do local _, n = ...; if n then n.stage = "data:Class_Paladin" end end

-- WoW Forever additions (3.35.0): sources are Blizzard deep dives, talentsforever.com, wowtbc.gg
do
  local C = _G.AzerothMentor
  local P = C and C.classes and C.classes.PALADIN
  if P then
    P.forever = P.forever or { verified = "Community information. Check spell tooltips and your trainer in the live game." }
    local F = P.forever
    F.changes = F.changes or {}; F.abilities = F.abilities or {}; F.talentNotes = F.talentNotes or {}
    local seen = {}; for _, a in ipairs(F.abilities) do seen[a.name] = true end
    for _, a in ipairs(P.abilities or {}) do seen[a.name] = true end
    local function A(group, name, level, desc, when, icon, note) if not seen[name] then seen[name] = true; F.abilities[#F.abilities + 1] = { group = group, name = name, level = level, desc = desc, when = when, icon = "Interface\\Icons\\" .. icon, note = note or "New on Forever" } end end
    local function TN(name, text) if not F.talentNotes[name] then F.talentNotes[name] = text end end
    TN("Twist of Light", "Forever: Retribution talent.")
  end
end

-- WoW Forever additions (3.35.3): sources are Blizzard deep dives, talentsforever.com, wowtbc.gg
do
  local C = _G.AzerothMentor
  local P = C and C.classes and C.classes.PALADIN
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
  local P = C and C.classes and C.classes.PALADIN
  if P then
    P.forever = P.forever or { verified = "Community information. Check spell tooltips and your trainer in the live game." }
    local F = P.forever
    F.changes = F.changes or {}; F.abilities = F.abilities or {}; F.talentNotes = F.talentNotes or {}
    local seen = {}; for _, a in ipairs(F.abilities) do seen[a.name] = true end
    for _, a in ipairs(P.abilities or {}) do seen[a.name] = true end
    local function A(group, name, level, desc, when, icon, note) if not seen[name] then seen[name] = true; F.abilities[#F.abilities + 1] = { group = group, name = name, level = level, desc = desc, when = when, icon = "Interface\\Icons\\" .. icon, note = note or "New on Forever" } end end
    local function TN(name, text) if not F.talentNotes[name] then F.talentNotes[name] = text end end
    TN("Oath of Light", "Forever: new Holy talent.")
    TN("Shieldsworn", "Forever: new Protection talent.")
    TN("Stoicism", "Forever: new Protection talent. Shortens stun and charm.")
    TN("Unsealed Wrath", "Forever: Retribution talent that replaced Twist of Light.")
  end
end
do local n = select(2, ...); if n and n.Mark then n.Mark("Data/Class_Paladin") end end

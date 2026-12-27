-- NextPress 2.0.0 - default rotations and defensives for WOW FOREVER (1.60.x). Loaded only on Forever (rule 1).
-- Sources (checked Nov 2026): mmonster.co Forever Rotation Trainer (level 20 and 60 priorities with Forever costs and
-- cooldowns), metabot.gg / Blizzard class deep-dive summaries for new Forever abilities (Victory Rush baseline,
-- Spearing Strike, Holy Strike, Seal of Fury, Mutilate, Venom, Arcane Blast, Arcane Wrath, Ice Lance, Lava Burst,
-- Bane of Agony, Wrack, Incinerate, Primal Bite, Shifting Power ...). Level 60 was not playable in the beta, so the
-- level-60 parts are pre-launch theory: edit them in Options > Rotation once live logs settle.
-- HOW IT WORKS ON FOREVER: Forever runs the modern client with Midnight's hidden combat values and no Blizzard rotation
-- assistant. Cooldowns and "usable" are readable; auras, health and some resources are not in combat. So buffs and
-- DoTs use timers from your own casts (dur / refresh), procs use the button glow, Execute-style buttons use "usable".
-- Spells you have not learned yet are skipped, so the same list works while leveling.
local ns = AzerothMentor5NS
local NP = ns.NP
NP:ForVersion("FOREVER", function(D)
  NP.dataSource = "mmonster.co Forever Rotation Trainer (level 20/60, pre-launch for 60) + Forever class change notes"
  local function S(s, x) local t = x or {}; t.spell = s; return t end
  local function C(s, x) local t = x or {}; t.spell = s; t.cd = true; return t end
  local HS = { item = { 19013, 19012, 9421, 19011, 19010, 5510, 19009, 19008, 5509, 19007, 19006, 5511, 19005, 19004, 5512 }, tier = "e", note = "Healthstone" }
  local POT = { item = { 13446, 3928, 1710, 929, 858, 118 }, tier = "e", note = "Healing Potion" }

  D.WARRIOR = {
    specs = {
      { key = "prot", name = "Protection", role = "TANK", test = "Shield Slam", stance = "Defensive Stance", rules = {
        S("Charge", { combat = false, tooClose = { "Rend", "Hamstring", "Sunder Armor" } }), S("Bloodrage", { combat = true, pbelow = { "RAGE", 20 } }), S("Shield Block", { combat = true }), S("Thunder Clap", { debuff = "Thunder Clap", dur = 30, refresh = 3 }),
        S("Revenge", { react = true }), S("Shield Slam"), S("Victory Rush", { react = true }), S("Demoralizing Shout", { debuff = "Demoralizing Shout", dur = 45, refresh = 3 }),
        S("Sunder Armor", { debuff = "Sunder Armor", dur = 30, refresh = 5, stack = 5 }), S("Cleave", { aoe = true, spare = { "RAGE", 40 } }), S("Heroic Strike", { spare = { "RAGE", 40 } }),
        S("Battle Shout", { buff = "Battle Shout", dur = 180, refresh = 10 }) } },
      { key = "fury", name = "Fury", role = "DPS", test = "Bloodthirst", rules = {
        S("Charge", { combat = false, tooClose = { "Rend", "Hamstring", "Sunder Armor" } }),
        S("Battle Shout", { buff = "Battle Shout", dur = 180, refresh = 10 }), S("Bloodrage", { pbelow = { "RAGE", 30 } }), C("Death Wish"),
        C("Recklessness", { exec = 20 }), S("Whirlwind", { aoe = true }), S("Execute", { react = true }), S("Victory Rush", { react = true }), S("Bloodthirst"), S("Whirlwind"),
        S("Cleave", { aoe = true, spare = { "RAGE", 40 } }), S("Heroic Strike", { spare = { "RAGE", 20 }, notKnown = "Execute" }), S("Heroic Strike", { spare = { "RAGE", 30 }, maxLevel = 39 }), S("Heroic Strike", { spare = { "RAGE", 50 } }) } },
      { key = "arms", name = "Arms", role = "DPS", test = "Mortal Strike", rules = {
        S("Charge", { combat = false, tooClose = { "Rend", "Hamstring", "Sunder Armor" } }),
        S("Battle Shout", { buff = "Battle Shout", dur = 180, refresh = 10 }), S("Bloodrage", { pbelow = { "RAGE", 30 } }), C("Sweeping Strikes", { aoe = true }),
        S("Overpower", { react = true }), S("Whirlwind", { aoe = true }), S("Victory Rush", { react = true }), S("Execute", { react = true }), S("Mortal Strike"), S("Rend", { debuff = "Rend", dur = 21, refresh = 2, tAbove = 25 }),
        S("Spearing Strike"), S("Slam"), S("Cleave", { aoe = true, spare = { "RAGE", 30 } }), S("Heroic Strike", { spare = { "RAGE", 20 }, notKnown = "Execute" }), S("Heroic Strike", { spare = { "RAGE", 30 }, maxLevel = 39 }), S("Heroic Strike", { spare = { "RAGE", 50 } }) } },
      { key = "level", name = "Leveling", role = "DPS", rules = {
        S("Charge", { combat = false, tooClose = { "Rend", "Hamstring", "Sunder Armor" } }),
        S("Battle Shout", { buff = "Battle Shout", dur = 180, refresh = 10 }), S("Bloodrage", { pbelow = { "RAGE", 20 } }), S("Victory Rush", { react = true }),
        S("Execute", { react = true }), S("Overpower", { react = true }), S("Rend", { debuff = "Rend", dur = 21, refresh = 2, tAbove = 30 }), S("Slam"),
        S("Thunder Clap", { aoe = true, debuff = "Thunder Clap", dur = 30, refresh = 3 }), S("Cleave", { aoe = true, spare = { "RAGE", 25 } }),
        S("Heroic Strike", { spare = { "RAGE", 20 }, notKnown = "Execute" }), S("Heroic Strike", { spare = { "RAGE", 40 } }) } },
    },
    defensives = { S("Shield Wall", { tier = "e" }), S("Last Stand", { tier = "e" }), POT, HS, S("Victory Rush", { tier = "h", react = true }) },
  }
  local EXO = { 415068, 415069, 415070, 415071, 415072, 415073 }      -- the ranks of Exorcism that work on every creature, not only Undead and Demons
  D.PALADIN = {
    specs = {
      { key = "holy", name = "Holy (healing)", role = "HEALER", test = "Holy Shock", rules = {
        S("Holy Shock", { heal = 80 }), S("Holy Light", { heal = 50 }), S("Flash of Light", { heal = 85 }), S("Judgement"), S("Holy Strike") } },
      { key = "prot", name = "Protection", role = "TANK", test = "Holy Shield", rules = {
        S("Righteous Fury", { buff = "Righteous Fury", dur = 1800, refresh = 60, combat = false }), S("Seal of Fury", { buff = "Seal of Fury", dur = 30, refresh = 0 }),
        S("Judgement"), S("Consecration", { manaAbove = 30 }), S("Holy Shock"), S("Holy Shield", { buff = "Holy Shield", dur = 10, refresh = 1 }), S("Holy Strike"),
        S("Exorcism", { needTalent = EXO, manaAbove = 20 }), S("Exorcism", { creature = { "Undead", "Demon" }, manaAbove = 20 }) } },
      { key = "ret", name = "Retribution", role = "DPS", rules = {
        S("Retribution Aura", { buff = "Retribution Aura", dur = 99999, refresh = 0 }), S("Devotion Aura", { buff = "Devotion Aura", dur = 99999, refresh = 0, notKnown = "Retribution Aura" }),
        S("Blessing of Might", { buff = "Blessing of Might", dur = 3600, refresh = 60, combat = false }),
        S("Seal of Command", { buff = "Seal of Command", dur = 30, refresh = 0 }),
        S("Seal of Righteousness", { buff = "Seal of Righteousness", dur = 30, refresh = 0, notKnown = "Seal of Command" }),
        S("Judgement", { manaAbove = 40, maxLevel = 39 }), S("Judgement", { minLevel = 40 }), S("Hammer of Wrath", { react = true }), S("Holy Strike"), S("Consecration", { aoe = true, manaAbove = 20 }),
        S("Exorcism", { needTalent = EXO, manaAbove = 20 }), S("Exorcism", { creature = { "Undead", "Demon" }, manaAbove = 10 }), S("Consecration", { manaAbove = 60 }) } },
    },
    defensives = { S("Divine Shield", { tier = "e" }), S("Lay on Hands", { tier = "e" }), S("Divine Protection", { tier = "e" }), POT, HS,
      S("Holy Light", { tier = "h" }), S("Flash of Light", { tier = "h" }) },
  }
  D.HUNTER = {
    specs = {
      { key = "surv", name = "Survival", role = "DPS", test = "Strider Kick", rules = {
        S("Call Pet", { self = true, pet = false, combat = false }), S("Aspect of the Monkey", { buff = "Aspect of the Monkey", dur = 99999, refresh = 0, notKnown = "Aspect of the Hawk" }),
        S("Aspect of the Hawk", { buff = "Aspect of the Hawk", dur = 3600, refresh = 0 }), S("Mongoose Bite", { react = true }), S("Counterattack", { react = true }),
        S("Hunter's Mark", { debuff = "Hunter's Mark", dur = 120, refresh = 0, tAbove = 40 }), C("Rapid Fire"), S("Volley", { aoe = true, packMin = 4, manaAbove = 30 }), S("Raptor Strike"), S("Strider Kick"),
        S("Multi-Shot", { aoe = true }), S("Serpent Sting", { debuff = "Serpent Sting", dur = 15, refresh = 2, tAbove = 30 }), S("Summon Hawk"), S("Arcane Shot"), S("Aimed Shot"), S("Multi-Shot", { manaAbove = 40 }) } },
      { key = "mm", name = "Marksmanship", role = "DPS", test = "Sniper Shot", rules = {
        S("Call Pet", { self = true, pet = false, combat = false }), S("Aspect of the Monkey", { buff = "Aspect of the Monkey", dur = 99999, refresh = 0, notKnown = "Aspect of the Hawk" }),
        S("Aspect of the Hawk", { buff = "Aspect of the Hawk", dur = 3600, refresh = 0 }), S("Hunter's Mark", { debuff = "Hunter's Mark", dur = 120, refresh = 0 }),
        S("Serpent Sting", { debuff = "Serpent Sting", dur = 15, refresh = 2, tAbove = 30 }), C("Rapid Fire"), S("Mongoose Bite", { react = true }), S("Raptor Strike"), S("Volley", { aoe = true, packMin = 4, manaAbove = 30 }), S("Multi-Shot", { aoe = true }), S("Aimed Shot"), S("Sniper Shot"),
        S("Summon Hawk"), S("Arcane Shot"), S("Multi-Shot", { manaAbove = 40 }) } },
      { key = "bm", name = "Beast Mastery", role = "DPS", rules = {
        S("Call Pet", { self = true, pet = false, combat = false }), S("Aspect of the Monkey", { buff = "Aspect of the Monkey", dur = 99999, refresh = 0, notKnown = "Aspect of the Hawk" }),
        S("Aspect of the Hawk", { buff = "Aspect of the Hawk", dur = 3600, refresh = 0 }), S("Hunter's Mark", { debuff = "Hunter's Mark", dur = 120, refresh = 0 }),
        S("Serpent Sting", { debuff = "Serpent Sting", dur = 15, refresh = 2, tAbove = 30 }), C("Bestial Wrath"), C("Rapid Fire"), S("Mongoose Bite", { react = true }), S("Raptor Strike"), S("Volley", { aoe = true, packMin = 4, manaAbove = 30 }), S("Multi-Shot", { aoe = true }),
        S("Summon Hawk"), S("Arcane Shot"), S("Aimed Shot"), S("Multi-Shot", { manaAbove = 40 }) } },
    },
    defensives = { S("Feign Death", { tier = "e" }), S("Deterrence", { tier = "e" }), POT, HS },
  }
  D.ROGUE = {
    specs = {
      { key = "assa", name = "Assassination", role = "DPS", test = "Mutilate", rules = {
        S("Slice and Dice", { buff = "Slice and Dice", dur = 15, refresh = 2, cpMin = 1 }), C("Cold Blood"), S("Shank", { cpMax = 4 }),
        S("Eviscerate", { cpMin = 5 }), S("Eviscerate", { cpMin = 3, needKnown = "Mutilate" }), S("Eviscerate", { cpMin = 3, maxLevel = 29 }), S("Mutilate", { cpMax = 3 }), S("Sinister Strike", { cpMax = 4, notKnown = "Mutilate" }) } },
      { key = "sub", name = "Subtlety", role = "DPS", test = "Premeditation", rules = {
        C("Premeditation"), S("Ambush", { react = true, behind = true }), S("Rupture", { debuff = "Rupture", dur = 16, refresh = 2, cpMin = 5, tAbove = 30 }),
        S("Hemorrhage", { debuff = "Hemorrhage", dur = 15, refresh = 2 }), S("Eviscerate", { cpMin = 5 }), S("Eviscerate", { cpMin = 3, maxLevel = 29 }), S("Backstab", { cpMax = 4, behind = true }),
        S("Hemorrhage", { cpMax = 4 }) } },
      { key = "combat", name = "Combat / leveling", role = "DPS", rules = {
        S("Slice and Dice", { buff = "Slice and Dice", dur = 15, refresh = 2, cpMin = 1 }), C("Adrenaline Rush"), C("Blade Flurry"), S("Riposte", { react = true }),
        S("Eviscerate", { cpMin = 5 }), S("Eviscerate", { cpMin = 3, maxLevel = 29 }),
        S("Backstab", { cpMax = 4, behind = true, off = true, note = "dagger, from behind" }), S("Sinister Strike", { cpMax = 4 }) } },
    },
    defensives = { S("Evasion", { tier = "e" }), S("Vanish", { tier = "e" }), POT, HS },
  }
  D.PRIEST = {
    specs = {
      { key = "shadow", name = "Shadow", role = "DPS", test = "Shadowform", rules = {
        S("Shadowform", { buff = "Shadowform", dur = 99999, refresh = 0 }), S("Power Word: Fortitude", { buff = "Power Word: Fortitude", dur = 3600, refresh = 60, combat = false }),
        S("Inner Fire", { buff = "Inner Fire", dur = 600, refresh = 30, combat = false }), S("Shadow Word: Pain", { debuff = "Shadow Word: Pain", dur = 24, refresh = 2, tAbove = 20 }),
        S("Devouring Plague"), S("Shadow Word: Death", { exec = 20 }), S("Shoot", { manaBelow = 35, maxLevel = 39 }), S("Mind Blast"), S("Shadow Word: Death", { hpAbove = 50 }), S("Starshards", { manaAbove = 30 }), S("Mind Flay"), S("Smite", { notKnown = "Mind Flay" }), S("Shoot", { manaBelow = 10 }) } },
      { key = "disc", name = "Discipline", role = "HEALER", test = "Penance", rules = {
        S("Power Word: Fortitude", { buff = "Power Word: Fortitude", dur = 3600, refresh = 60, combat = false }), S("Penance"),
        S("Holy Fire", { debuff = "Holy Fire", dur = 10, refresh = 0 }), S("Mind Blast"), S("Shadow Word: Pain", { debuff = "Shadow Word: Pain", dur = 18, refresh = 2, tAbove = 20 }),
        S("Smite"), S("Shoot", { manaBelow = 10 }) } },
      { key = "holy", name = "Holy / leveling", role = "DPS", rules = {
        S("Power Word: Fortitude", { buff = "Power Word: Fortitude", dur = 3600, refresh = 60, combat = false }),
        S("Inner Fire", { buff = "Inner Fire", dur = 600, refresh = 30, combat = false }), S("Holy Fire", { debuff = "Holy Fire", dur = 10, refresh = 0 }),
        S("Shadow Word: Pain", { debuff = "Shadow Word: Pain", dur = 18, refresh = 2, tAbove = 20 }),
        S("Mind Blast", { manaAbove = 35, maxLevel = 39 }), S("Mind Blast", { minLevel = 40 }), S("Shoot", { maxLevel = 39 }), S("Smite"), S("Shoot", { manaBelow = 10 }) } },
    },
    defensives = { S("Desperate Prayer", { tier = "e" }), S("Power Word: Shield", { tier = "e", noSelfDebuff = "Weakened Soul" }), POT, HS,
      S("Flash Heal", { tier = "h" }), S("Renew", { tier = "h" }) },
  }
  D.SHAMAN = {
    specs = {
      { key = "enh", name = "Enhancement", role = "DPS", test = "Stormstrike", rules = {
        S("Lightning Shield", { buff = "Lightning Shield", dur = 600, refresh = 30 }), S("Windfury Weapon", { imbue = true, combat = false }), C("Rage of the Farseer"),
        S("Lightning Bolt", { proc = true, note = "Maelstrom x5" }), S("Fire Nova", { aoe = true, manaAbove = 30 }), S("Stormstrike"), S("Flame Shock", { debuff = "Flame Shock", dur = 12, refresh = 1, manaAbove = 30 }),
        S("Earth Shock", { manaAbove = 30 }), S("Chain Lightning", { aoe = true, proc = true }), S("Fire Nova", { manaAbove = 60 }), S("Lightning Bolt", { notKnown = "Stormstrike" }) } },
      { key = "ele", name = "Elemental", role = "DPS", test = "Lightning Mastery", rules = {   -- 4.6.197: Elemental Mastery is called Lightning Mastery on Forever
        S("Lightning Shield", { buff = "Lightning Shield", dur = 600, refresh = 30 }), C("Lightning Mastery"), S("Flame Shock", { debuff = "Flame Shock", dur = 12, refresh = 1 }),
        S("Chain Lightning", { aoe = true }), S("Fire Nova", { aoe = true }), S("Chain Lightning", { manaAbove = 60 }), S("Lightning Bolt") } },   -- 5.0.0-beta404: Lava Burst is not on Forever
      { key = "resto", name = "Restoration", role = "HEALER", test = "Riptide", rules = {
        S("Water Shield", { buff = "Water Shield", dur = 600, refresh = 30, combat = false }), S("Riptide", { heal = 90 }), S("Healing Wave", { heal = 50 }), S("Lesser Healing Wave", { heal = 75 }), S("Chain Heal", { aoe = true, heal = 80 }),
        S("Flame Shock", { debuff = "Flame Shock", dur = 12, refresh = 1 }), S("Lightning Bolt") } },
      { key = "level", name = "Leveling", role = "DPS", rules = {
        S("Lightning Shield", { buff = "Lightning Shield", dur = 600, refresh = 30 }), S("Rockbiter Weapon", { imbue = true, combat = false, notKnown = "Windfury Weapon" }),
        S("Windfury Weapon", { imbue = true, combat = false }), S("Stormstrike"), S("Searing Totem", { combat = true, manaAbove = 50 }), S("Flame Shock", { debuff = "Flame Shock", dur = 12, refresh = 1, manaAbove = 40 }),
        S("Earth Shock", { manaAbove = 70 }), S("Lightning Bolt") } },
    },
    defensives = { POT, HS, S("Healing Wave", { tier = "h" }), S("Lesser Healing Wave", { tier = "h" }) },
  }
  D.MAGE = {
    specs = {
      { key = "arcane", name = "Arcane", role = "DPS", test = "Arcane Power", rules = {
        S("Mage Armor", { buff = "Mage Armor", dur = 1800, refresh = 30, combat = false }), S("Arcane Intellect", { buff = "Arcane Intellect", dur = 3600, refresh = 60, combat = false }),
        C("Arcane Power"), S("Evocation", { manaBelow = 15 }), S("Shoot", { manaBelow = 8 }), S("Arcane Missiles", { proc = true, note = "Missile Barrage" }), S("Arcane Explosion", { aoe = true, manaAbove = 30 }), S("Arcane Blast", { maxStack = 3, dur = 18 }),
        S("Arcane Wrath", { need = "Arcane Blast" }), S("Fire Blast", { manaAbove = 30 }), S("Arcane Blast"), S("Arcane Missiles", { notKnown = "Arcane Blast" }), S("Frostbolt", { notKnown = "Arcane Missiles" }) } },
      { key = "fire", name = "Fire", role = "DPS", test = "Combustion", rules = {
        S("Mage Armor", { buff = "Mage Armor", dur = 1800, refresh = 30, combat = false }), S("Arcane Intellect", { buff = "Arcane Intellect", dur = 3600, refresh = 60, combat = false }),
        C("Combustion"), S("Scorch", { debuff = "Fire Vulnerability", dur = 30, refresh = 5, stack = 5, needKnown = "Combustion" }), S("Pyroblast", { proc = true, note = "Heating Up" }),
        S("Flamestrike", { aoe = true }), S("Fire Blast"), S("Arcane Missiles", { proc = true, note = "Missile Barrage" }), S("Fireball"), S("Shoot", { manaBelow = 8 }) } },
      { key = "frost", name = "Frost / leveling", role = "DPS", rules = {
        S("Ice Armor", { buff = "Ice Armor", dur = 1800, refresh = 30, combat = false }), S("Frost Armor", { buff = "Frost Armor", dur = 1800, refresh = 30, combat = false, notKnown = "Ice Armor" }),
        S("Arcane Intellect", { buff = "Arcane Intellect", dur = 3600, refresh = 60, combat = false }), S("Ice Barrier", { buff = "Ice Barrier", dur = 60, refresh = 0 }),
        S("Ice Lance", { proc = true, note = "Fingers of Frost" }), S("Evocation", { manaBelow = 10, combat = true }), S("Fire Blast", { exec = 15 }), S("Fire Blast", { moving = true, note = "instant: use it while you are moving" }), S("Blizzard", { aoe = true }), S("Cone of Cold", { aoe = true, manaAbove = 30 }),
        S("Arcane Explosion", { aoe = true, manaAbove = 30 }), S("Shoot", { manaBelow = 20, maxLevel = 39 }), S("Frostbolt"), S("Fireball", { notKnown = "Frostbolt" }),
        S("Shoot", { manaBelow = 8 }) } },
    },
    defensives = { S("Ice Block", { tier = "e" }), S("Mana Shield", { tier = "e" }), S("Ice Barrier", { tier = "h" }), POT, HS },
  }
  D.WARLOCK = {
    specs = {
      { key = "destro", name = "Destruction", role = "DPS", test = "Conflagrate", rules = {
        S("Summon Felguard", { self = true, pet = false, combat = false, chosenOnly = true }), S("Summon Felhunter", { self = true, pet = false, combat = false, chosenOnly = true }), S("Summon Succubus", { self = true, pet = false, combat = false, chosenOnly = true }), S("Summon Voidwalker", { self = true, pet = false, combat = false }), S("Summon Imp", { self = true, pet = false, combat = false }),
        S("Demon Armor", { buff = "Demon Armor", dur = 1800, refresh = 30, combat = false }), S("Demon Skin", { buff = "Demon Skin", dur = 1800, refresh = 30, combat = false, notKnown = "Demon Armor" }), S("Life Tap", { combat = false, manaBelow = 60, hpAbove = 70 }),
        S("Rain of Fire", { aoe = true, manaAbove = 20 }), S("Hellfire", { aoe = true, manaAbove = 40, note = "costs you health; stand next to them" }), S("Immolate", { debuff = "Immolate", dur = 15, refresh = 2, tAbove = 25 }),
        S("Corruption", { debuff = "Corruption", dur = 18, refresh = 1, tAbove = 25 }), S("Bane of Agony", { debuff = "Bane of Agony", dur = 24, refresh = 1, tAbove = 30 }), S("Curse of Agony", { debuff = "Curse of Agony", dur = 24, refresh = 1, tAbove = 30, notKnown = "Bane of Agony" }),
        S("Conflagrate", { need = "Immolate" }), S("Shadowburn", { exec = 20 }), S("Drain Soul", { exec = 25, shardsBelow = 5, execBlind = 9, execBlindSpell = "Corruption" }), S("Life Tap", { manaBelow = 25, hpAbove = 50 }),
        S("Shadow Bolt", { needBuff = "Shadow and Flame" }), S("Incinerate", { need = "Immolate" }), S("Shoot", { maxLevel = 39 }), S("Shadow Bolt"), S("Shoot", { manaBelow = 8 }) } },
      { key = "affli", name = "Affliction", role = "DPS", test = "Siphon Life", rules = {
        S("Summon Felguard", { self = true, pet = false, combat = false, chosenOnly = true }), S("Summon Felhunter", { self = true, pet = false, combat = false, chosenOnly = true }), S("Summon Succubus", { self = true, pet = false, combat = false, chosenOnly = true }), S("Summon Voidwalker", { self = true, pet = false, combat = false }), S("Summon Imp", { self = true, pet = false, combat = false }),
        S("Demon Armor", { buff = "Demon Armor", dur = 1800, refresh = 30, combat = false }), S("Demon Skin", { buff = "Demon Skin", dur = 1800, refresh = 30, combat = false, notKnown = "Demon Armor" }),
        S("Life Tap", { combat = false, manaBelow = 60, hpAbove = 70 }),   -- 5.0.187: between pulls your mana and health are readable, so this one is reliable (in a fight both are hidden and the Life Tap row can rarely pass); Demonology already had it
        S("Shadow Bolt", { proc = true, note = "Shadow Trance" }),
           -- 5.0.187: the Warlock lists had no AoE row at all; the recordings show 40 Rain of Fire casts the icon never offered (AoE mode only)
        S("Rain of Fire", { aoe = true, manaAbove = 20 }), S("Hellfire", { aoe = true, manaAbove = 40, note = "costs you health; stand next to them" }), 
        S("Corruption", { debuff = "Corruption", dur = 18, refresh = 1, tAbove = 20 }), S("Bane of Agony", { debuff = "Bane of Agony", dur = 24, refresh = 1, tAbove = 25 }),
        S("Curse of Agony", { debuff = "Curse of Agony", dur = 24, refresh = 1, tAbove = 25, notKnown = "Bane of Agony" }),
        S("Immolate", { debuff = "Immolate", dur = 15, refresh = 2, tAbove = 30 }), S("Siphon Life", { debuff = "Siphon Life", dur = 30, refresh = 1, tAbove = 25 }), S("Wrack", { need = "Corruption" }),
        S("Drain Soul", { exec = 25, shardsBelow = 5, execBlind = 9, execBlindSpell = "Corruption" }), S("Life Tap", { manaBelow = 25, hpAbove = 50 }), S("Drain Life", { hpBelow = 50 }), S("Shoot", { maxLevel = 39 }), S("Shadow Bolt"), S("Shoot", { manaBelow = 8 }) } },
      { key = "demo", name = "Demonology / leveling", role = "DPS", rules = {
        S("Summon Felguard", { self = true, pet = false, combat = false, chosenOnly = true }), S("Summon Felhunter", { self = true, pet = false, combat = false, chosenOnly = true }), S("Summon Succubus", { self = true, pet = false, combat = false, chosenOnly = true }), S("Summon Voidwalker", { self = true, pet = false, combat = false }), S("Summon Imp", { self = true, pet = false, combat = false }),
        S("Demon Armor", { buff = "Demon Armor", dur = 1800, refresh = 30, combat = false }), S("Demon Skin", { buff = "Demon Skin", dur = 1800, refresh = 30, combat = false, notKnown = "Demon Armor" }),
        S("Life Tap", { combat = false, manaBelow = 60, hpAbove = 70 }), S("Rain of Fire", { aoe = true, manaAbove = 20 }), S("Hellfire", { aoe = true, manaAbove = 40, note = "costs you health; stand next to them" }), 
        -- 5.0.684: the two Demonology talents the simulators (wowsims) build this list on; each row stays silent without its talent
        S("Soul Fire", { proc = true, note = "Decimation" }), S("Searing Pain", { debuff = "Demonic Brand", dur = 10, refresh = 2.5, needTalent = 1293695, note = "Demonic Brand: your demon hits harder" }),
        S("Corruption", { debuff = "Corruption", dur = 18, refresh = 1, tAbove = 20 }), S("Bane of Agony", { debuff = "Bane of Agony", dur = 24, refresh = 1, tAbove = 25 }),
        S("Curse of Agony", { debuff = "Curse of Agony", dur = 24, refresh = 1, tAbove = 25, notKnown = "Bane of Agony" }),
        S("Immolate", { debuff = "Immolate", dur = 15, refresh = 2, tAbove = 30 }), S("Drain Soul", { exec = 25, shardsBelow = 5, execBlind = 9, execBlindSpell = "Corruption" }), S("Life Tap", { manaBelow = 25, hpAbove = 50 }), S("Drain Life", { hpBelow = 45 }),
        S("Shoot", { maxLevel = 39 }), S("Shadow Bolt"), S("Shoot", { manaBelow = 8 }) } },
    },
    defensives = { S("Death Coil", { tier = "e" }), POT, HS, S("Drain Life", { tier = "h" }) },
  }
  D.DRUID = {
    specs = {
      { key = "cat", name = "Feral (Cat Form)", role = "DPS", form = { "Cat Form" }, rules = {
        S("Shifting Power", { pbelow = { "ENERGY", 30 } }), S("Ferocious Bite", { cpMin = 5, exec = 25 }),
        S("Rip", { debuff = "Rip", dur = 12, refresh = 0, cpMin = 3, tAbove = 40, notKnown = "Ferocious Bite" }), S("Ferocious Bite", { cpMin = 4, maxLevel = 39 }),
        S("Rip", { debuff = "Rip", dur = 12, refresh = 0, cpMin = 5, tAbove = 25 }), S("Rake", { debuff = "Rake", dur = 9, refresh = 0, cpMax = 4 }),
        S("Shred", { cpMax = 4, behind = true, note = "from behind" }), S("Claw", { cpMax = 4 }), S("Ferocious Bite", { cpMin = 5 }) } },
      { key = "bear", name = "Feral (Bear Form)", role = "TANK", form = { "Bear Form", "Dire Bear Form" }, rules = {
        S("Enrage", { combat = true, pbelow = { "RAGE", 15 } }), S("Swipe", { aoe = true, notKnown = "Lacerate" }), S("Primal Bite"), S("Lacerate"), S("Demoralizing Roar", { debuff = "Demoralizing Roar", dur = 30, refresh = 3 }),
        S("Swipe", { aoe = true }), S("Maul", { pmin = { "RAGE", 15 } }), S("Swipe", { spare = { "RAGE", 60 } }) } },
      { key = "resto", name = "Restoration", role = "HEALER", test = "Swiftmend", noForm = true, rules = {
        S("Rejuvenation", { heal = 95, hot = "Rejuvenation", dur = 12 }), S("Swiftmend", { heal = 55 }), S("Regrowth", { heal = 60 }), S("Healing Touch", { heal = 45 }),
        S("Wild Growth", { aoe = true, heal = 85 }), S("Moonfire", { debuff = "Moonfire", dur = 12, refresh = 1 }), S("Wrath") } },
      { key = "balance", name = "Balance / caster", role = "DPS", noForm = true, rules = {
        S("Mark of the Wild", { buff = "Mark of the Wild", dur = 3600, refresh = 60, combat = false }), S("Thorns", { buff = "Thorns", dur = 600, refresh = 30, combat = false }), S("Moonkin Form", { buff = "Moonkin Form", dur = 99999, refresh = 0 }),
        S("Moonfire", { debuff = "Moonfire", dur = 12, refresh = 1, tAbove = 20 }), S("Insect Swarm", { debuff = "Insect Swarm", dur = 12, refresh = 1, tAbove = 20 }),
        S("Hurricane", { aoe = true, packMin = 4, manaAbove = 30 }), S("Starfire", { proc = true, note = "Eclipse" }), S("Wrath"), S("Starfire", { notKnown = "Wrath" }) } },
    },
    defensives = { S("Barkskin", { tier = "e" }), S("Frenzied Regeneration", { tier = "e" }), POT, HS, S("Regrowth", { tier = "h" }), S("Rejuvenation", { tier = "h" }) },
  }

  -- Healing helper lists (healers and off-healers; spells not learned yet are skipped). Tiers: e emergency, b big, s top-off.
  -- Forever adds Penance, Binding Heal, Prayer of Mending, Riptide, Wild Growth and a 10 s Holy Shock (mmonster / Forever notes).
  local function HR(s, t, x) local r = x or {}; r.spell = s; r.tier = t; return r end
  D.PRIEST.heals = { HR("Power Word: Shield", "e", { noTargetDebuff = "Weakened Soul" }), HR("Penance", "e"), HR("Flash Heal", "e"),
    HR("Greater Heal", "b"), HR("Heal", "b", { notKnown = "Greater Heal" }), HR("Lesser Heal", "b", { notKnown = "Heal" }), HR("Flash Heal", "b"),
    HR("Renew", "s", { hot = "Renew" }), HR("Prayer of Mending", "s"), HR("Lesser Heal", "s") }
  D.PALADIN.heals = { HR("Holy Shock", "e"), HR("Flash of Light", "e"), HR("Lay on Hands", "e"), HR("Holy Light", "b"), HR("Flash of Light", "b"),
    HR("Flash of Light", "s") }
  D.SHAMAN.heals = { HR("Riptide", "e"), HR("Lesser Healing Wave", "e"), HR("Healing Wave", "b"), HR("Lesser Healing Wave", "b"), HR("Riptide", "s"),
    HR("Healing Wave", "s") }
  D.DRUID.heals = { HR("Swiftmend", "e", { needHot = { "Rejuvenation", "Regrowth" } }), HR("Regrowth", "e"), HR("Healing Touch", "b"), HR("Regrowth", "b"),
    HR("Rejuvenation", "s", { hot = "Rejuvenation" }), HR("Wild Growth", "s"), HR("Healing Touch", "s") }

  -- 5.0.392 PRO LAYER: what a top player does in the two situations a plain health bar cannot see. Kept apart from the editable defensive list so it never
  -- gets lost when a character has its own saved list. tier "p" = too many enemies on you (with health getting low), tier "m" = your mana is out.
  -- Spells you have not learned yet are skipped. The first READY row of a tier is the one shown.
  local MANA = { item = { 13444, 13443, 6149, 3827, 3385, 2455 }, tier = "m", manaBelow = 15, note = "Mana Potion" }
  local function P(s, x) local t = x or {}; t.spell = s; t.tier = "p"; return t end
  local function M(s, x) local t = x or {}; t.spell = s; t.tier = "m"; t.manaBelow = t.manaBelow or 15; return t end
  local function MP() local t = {}; for k, v in pairs(MANA) do t[k] = v end return t end
  D.WARRIOR.pro   = { P("Shield Wall"), P("Intimidating Shout"), P("Demoralizing Shout"), P("Last Stand") }
  D.PALADIN.pro   = { P("Divine Protection"), P("Hammer of Justice"), P("Blessing of Protection"), M("Divine Plea"), MP() }
  D.HUNTER.pro    = { P("Deterrence"), P("Frost Trap"), P("Feign Death"), MP() }
  D.ROGUE.pro     = { P("Evasion"), P("Blind"), P("Vanish") }
  D.PRIEST.pro    = { P("Power Word: Shield", { noSelfDebuff = "Weakened Soul" }), P("Psychic Scream"), P("Fade"), MP() }
  D.SHAMAN.pro    = { P("Stoneclaw Totem"), P("Earthbind Totem"), P("Healing Wave"), MP() }
  D.MAGE.pro      = { P("Ice Barrier"), P("Frost Nova"), P("Mana Shield"), M("Evocation", { manaBelow = 10 }), MP() }
  D.WARLOCK.pro   = { P("Howl of Terror"), P("Death Coil"), M("Life Tap", { manaBelow = 15, hpAbove = 70 }), M("Dark Pact", { manaBelow = 10 }), MP() }
  D.DRUID.pro     = { P("Barkskin"), P("Entangling Roots"), P("Nature's Grasp"), M("Innervate", { manaBelow = 15 }), MP() }
end)
ns.Mark("NextPress/Data_Forever")

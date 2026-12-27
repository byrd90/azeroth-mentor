local ns = AzerothMentor5NS
-- Azeroth Mentor: Rogue module (Classic Era / WoW Forever) by byrd90. v1.47.0
-- Sources: Classic Era talent names and ranks (Wowhead Classic talent calculator, from memory), WoW Forever changes from
-- gamer-guides "WoW Forever Rogue Talents & Changes" and Warcraft Tavern "Rogue Class Guide" (pre-launch builds).
-- NOT checked in game: talent grid positions are approximate (talents are matched by NAME at runtime), builds follow common guides.
local Core = _G.AzerothMentor
if not Core or not Core.RegisterClass then return end
local function T(name, row, col, max, req) return { name = name, row = row, col = col, max = max, req = req } end
local function A(group, name, level, desc, when, extra) local a = { group = group, name = name, level = level, desc = desc, when = when }; if extra then for k, v in pairs(extra) do a[k] = v end end return a end
local I = "Interface\\Icons\\"
Core.RegisterClass("ROGUE", {
  name = "Rogue",
  hasTank = false,
  killOrderNotes = {
    Humanoid = "Rogue: Sap one, kill the caster first. Kick any spell that is cast.",
    Beast = "Rogue: Open from Stealth. Gouge if it hits hard, then finish it.",
    any = "Rogue: One enemy at a time. Sap the extra one, then open on the one you want.",
  },
  levelTips = {
    "Stealth, sneak up behind an enemy, and open with Ambush or Cheap Shot.",
    "Build combo points with Sinister Strike, then spend them with Eviscerate.",
    "Slice and Dice makes you attack faster in long fights. Use it with 2 or more combo points.",
    "Kick stops a spell. Gouge or Evasion helps if you take too much damage. Vanish is your escape.",
    "Learn Poisons at level 20 (a quest). Use Instant Poison for leveling.",
  },
  talentGoals = {
    { key = "SOLO", label = "Leveling / Solo (Combat)", desc = "Swords or maces, dual wield, Blade Flurry and Adrenaline Rush. Steady and safe." },
    { key = "DPS", label = "Dungeon damage (Assassination)", desc = "Daggers, Malice, Lethality and Cold Blood. High burst damage." },
  },
  defaultGoal = "SOLO",
  guide = { name = "Shade Vessa (trainer)", icon = I .. "Ability_Stealth" },
  castOrder = {
    steps = {
      { spells = { { "Stealth", 1784 } }, why = "Sneak up first. You attack harder from Stealth." },
      { spells = { { "Ambush", 8676 }, { "Cheap Shot", 1833 }, { "Garrote", 703 } }, why = "Open from Stealth. Ambush needs a dagger and to be behind." },
      { spells = { { "Sinister Strike", 1752 }, { "Backstab", 53 } }, why = "Build combo points." },
      { spells = { { "Slice and Dice", 5171 } }, why = "Faster attacks in long fights. Use with 2 or more points." },
      { spells = { { "Eviscerate", 2098 } }, why = "Spend your combo points for big damage." },
    },
    after = { { spells = { { "Stealth", 1784 } }, why = "After the fight: Stealth again, and check your poisons." } },
    situational = { { spell = "Kick", id = 1766, types = {}, why = "Stops a spell for a few seconds. Use it on a caster." }, { spell = "Gouge", id = 1776, types = {}, why = "Stuns an enemy for a moment so you can heal or run." } },
  },
  coach = {
    { spell = "Evasion", when = "lowhealth", tip = "Health low: use Evasion, or Vanish to escape." },
    { spell = "Kick", when = "ready", tip = "Kick is ready: stop a spell cast." },
    { spell = "Slice and Dice", when = "ready", tip = "Long fight: Slice and Dice makes you attack faster." },
  },
  manaTip = "Rogues use Energy, which comes back by itself. Wait a moment and you can use your attacks again.",
  deathTip = "Open from Stealth, kill one enemy at a time, and use Vanish or Evasion before you drop low.",
  runawayTip = "Vanish makes enemies lose you. Sprint is a quick burst of speed. Gouge can stun one enemy.",
  roleText = {
    DPS = { "You do DAMAGE.", "Open from Stealth and build combo points, then spend them on Eviscerate.", "Let the tank pick up first. Do not pull more than you can handle. Kick spells." },
  },
  overview = {
    "Rogues are quick fighters with daggers or swords. You sneak, strike from behind, and use combo points on finishing moves.",
    "Three trees: Assassination (poisons and burst), Combat (steady damage with two weapons), Subtlety (stealth and surprise).",
    "Rogues use Energy, not mana. Energy comes back fast, so you attack in quick bursts.",
    "You can wear leather armor. You have no heal, so bandages and food matter more than for other classes.",
  },
  statsCare = { Agility = true, Strength = true, Stamina = true },
  statNotes = {
    Agility = "More Attack Power, critical strikes and dodge. Your best stat.",
    Strength = "A little Attack Power. Less useful than Agility.",
    Stamina = "More health. Always welcome.",
  },
  statPriority = {
    "Leveling: Agility, Stamina, Strength. Use fast weapons in your off hand and slower in your main hand for Ambush and Backstab (dagger).",
    "Dungeons: Agility, then hit rating, then Strength.",
    "Armor: leather. Ignore Intellect and Spirit.",
    "Poisons use a weapon charge, so carry a stack in your bags.",
  },
  talents = {
    { name = "Assassination", talents = {
      T("Improved Eviscerate", 0, 0, 3), T("Remorseless Attacks", 0, 1, 2), T("Malice", 0, 2, 5),
      T("Ruthlessness", 1, 0, 3), T("Murder", 1, 1, 2), T("Improved Slice and Dice", 1, 2, 3),
      T("Relentless Strikes", 2, 0, 1, { 1, 0 }), T("Improved Expose Armor", 2, 1, 2), T("Lethality", 2, 2, 5),
      T("Vile Poisons", 3, 1, 5), T("Improved Poisons", 3, 2, 5),
      T("Cold Blood", 4, 0, 1), T("Improved Kidney Shot", 4, 1, 3),
      T("Seal Fate", 5, 2, 5), T("Vigor", 6, 1, 1),
    } },
    { name = "Combat", talents = {
      T("Improved Gouge", 0, 0, 3), T("Improved Sinister Strike", 0, 1, 2), T("Lightning Reflexes", 0, 2, 5),
      T("Deflection", 1, 1, 5), T("Precision", 1, 2, 5),
      T("Endurance", 2, 0, 2), T("Riposte", 2, 1, 1), T("Improved Sprint", 2, 2, 2), T("Improved Kick", 2, 3, 2),
      T("Dagger Specialization", 3, 0, 5), T("Dual Wield Specialization", 3, 1, 5), T("Mace Specialization", 3, 2, 5), T("Blade Flurry", 3, 3, 1),
      T("Sword Specialization", 4, 0, 5), T("Fist Weapon Specialization", 4, 1, 5), T("Weapon Expertise", 4, 2, 2),
      T("Aggression", 5, 1, 3), T("Adrenaline Rush", 6, 1, 1),
    } },
    { name = "Subtlety", talents = {
      T("Master of Deception", 0, 1, 5), T("Opportunity", 0, 2, 5),
      T("Sleight of Hand", 1, 0, 2), T("Elusiveness", 1, 1, 2), T("Camouflage", 1, 2, 5),
      T("Initiative", 2, 0, 3), T("Ghostly Strike", 2, 1, 1), T("Improved Ambush", 2, 2, 3),
      T("Setup", 3, 0, 3), T("Improved Sap", 3, 1, 3), T("Serrated Blades", 3, 2, 3),
      T("Heightened Senses", 4, 0, 2), T("Preparation", 4, 1, 1), T("Dirty Deeds", 4, 2, 2),
      T("Hemorrhage", 5, 1, 1), T("Premeditation", 6, 1, 1),
    } },
  },

  abilities = {
    A("Stealth", "Stealth", 1, "Sneak so enemies do not see you. You move slowly while sneaking.", "Before you pull and between fights."),
    A("Stealth", "Pick Pocket", 4, "Steal coins and small items from an enemy while sneaking.", "On humanoids, before you kill them."),
    A("Stealth", "Distract", 22, "Makes enemies look away from you for a moment.", "To sneak past a guard."),
    A("Stealth", "Vanish", 22, "Disappear and drop out of combat. Reappear in Stealth.", "When a fight is lost."),
    A("Attacks", "Sinister Strike", 1, "A fast strike that gives a combo point.", "Your main attack."),
    A("Attacks", "Backstab", 4, "Big damage from behind with a dagger. Gives a combo point.", "Dagger users, behind the enemy."),
    A("Attacks", "Ambush", 18, "Huge damage from Stealth, behind the enemy, with a dagger.", "Your opener."),
    A("Attacks", "Cheap Shot", 26, "Stuns an enemy from Stealth. Gives combo points.", "Opening when you cannot be behind."),
    A("Attacks", "Garrote", 14, "A bleed from Stealth, from behind. Gives combo points.", "A quiet opener."),
    A("Attacks", "Hemorrhage", 30, "A strong strike that makes the enemy take more damage. Subtlety talent.", "A filler for Subtlety.", { talent = true }),
    A("Finishers", "Eviscerate", 1, "Spends combo points for big damage.", "At 4 or 5 points."),
    A("Finishers", "Slice and Dice", 10, "You attack faster for a while.", "In long fights, with 2 or more points."),
    A("Finishers", "Expose Armor", 14, "Lowers the enemy's armor.", "On a boss in a group."),
    A("Finishers", "Rupture", 20, "Damage over time. Spends combo points.", "On a slow target."),
    A("Finishers", "Kidney Shot", 30, "Stuns an enemy, longer with more combo points.", "A big stun for casters and runners."),
    A("Control", "Gouge", 6, "Stuns an enemy briefly. It turns away from you.", "To get breathing room."),
    A("Control", "Sap", 10, "Puts a humanoid to sleep for a while. Only from Stealth.", "To remove one enemy."),
    A("Control", "Blind", 34, "An enemy wanders confused.", "An emergency control."),
    A("Control", "Kick", 12, "Stops a spell. The spell school is locked for a moment.", "Every dangerous cast."),
    A("Defense", "Evasion", 8, "You dodge much more for a while.", "When enemies hit you hard."),
    A("Defense", "Feint", 16, "Lowers the threat you cause.", "In a group, if you are pulling the enemy."),
    A("Defense", "Sprint", 10, "Run much faster for a few seconds.", "To close or to escape."),
    A("Poisons", "Instant Poison", 20, "A chance to add nature damage on a hit. Needs the poison quest.", "Main hand while leveling.", { note = "Class quest at level 20" }),
    A("Poisons", "Crippling Poison", 20, "A chance to slow the enemy.", "Against runners."),
    A("Poisons", "Mind-numbing Poison", 24, "Slows enemy spell casting.", "Against casters."),
    A("Poisons", "Deadly Poison", 30, "Damage over time that stacks.", "In dungeons."),
    A("Poisons", "Wound Poison", 32, "Reduces healing on the enemy.", "In player fights."),
    A("Utility", "Pick Lock", 16, "Opens locked chests and doors.", "On any lockbox."),
    A("Utility", "Safe Fall", 40, "You do not take fall damage.", "Always on."),
    A("Utility", "Disarm Trap", 30, "Safely disarms a trap.", "When you see one."),
    A("Talent", "Cold Blood", 25, "Your next strike or finisher is a sure critical hit. Assassination talent.", "Before a big finisher.", { talent = true }),
    A("Talent", "Blade Flurry", 30, "You attack faster and hit one more enemy. Combat talent.", "Against two or more enemies.", { talent = true }),
    A("Talent", "Adrenaline Rush", 40, "Your Energy comes back much faster. Combat talent.", "For burst damage.", { talent = true }),
    A("Talent", "Preparation", 30, "Resets the cooldown of your escape tools. Subtlety talent.", "After using Vanish or Evasion.", { talent = true }),
  },
  buffs = {},
  roleTips = {
    DPS = { "Open from Stealth, then build and spend combo points.", "Kick every spell you can. Sap the extra enemy.", "Feint if you pull the enemy away from the tank." },
  },
  keybinds = {
    { key = "1", spell = "Sinister Strike / Backstab / Mutilate", id = 1752, why = "From the Forever key guide: core ability." },
    { key = "2", spell = "Eviscerate / Slice and Dice", id = 2098, why = "From the Forever key guide: core ability." },
    { key = "3", spell = "Rupture", why = "From the Forever key guide: core ability." },
    { key = "Q", spell = "Stealth / Cheap Shot / Garrote", id = 1784, why = "From the Forever key guide: core ability." },
    { key = "E", spell = "Kick", id = 1766, why = "From the Forever key guide: core ability." },
    { key = "F", spell = "Kidney Shot / Blind", id = 408, why = "From the Forever key guide: core ability." },
    { key = "SHIFT-1", spell = "Evasion / Cloak of Shadows", id = 5277, why = "From the Forever key guide: defensive, a modifier key keeps it away from your fight keys." },
    { key = "SHIFT-Q", spell = "Sprint / Vanish", id = 2983, why = "From the Forever key guide: utility." },
    { key = "Z", spell = "", why = "From the Forever key guide: poisons." },
    { key = "R", spell = "Sap", id = 6770, why = "Sleep a humanoid." },
    { key = "T", spell = "Ambush", id = 8676, why = "Opener with a dagger." },
    { key = "7", spell = "Feint", id = 1966, why = "Lower your threat." },
  },
  tips = {
    { title = "Stealth and openers", lines = { "Press Stealth before you pull. Walk up behind the enemy.", "A dagger lets you use Ambush. Without one, use Cheap Shot or Garrote.", "Do not stealth past enemies with a friend who is not stealthed." } },
    { title = "Combo points", lines = { "Sinister Strike or Backstab gives a combo point. Eviscerate spends them.", "More points means a bigger finisher. If you are about to lose the fight, use what you have.", "Combo points only stay on the target they were built on." } },
    { title = "Poisons", lines = { "At level 20 a quest teaches Poisons. You buy them from a poison vendor.", "Apply one to each weapon. They wear off, so check them after a few fights." } },
    { title = "Your Energy", lines = { "Energy comes back all the time. If you run out, wait a moment.", "Slice and Dice and your cooldowns are worth keeping ready." } },
  },
  goals = {
    { id = "ro_stealth", text = "Open a fight from Stealth", signal = "ro_stealth", need = 3, min = 1 },
    { id = "ro_finish", text = "Use Eviscerate", signal = "ro_finish", need = 3, min = 1 },
    { id = "ro_kick", text = "Interrupt a spell with Kick", signal = "ro_kick", need = 1, min = 12 },
    { id = "ro_poison", text = "Put a poison on a weapon", signal = "ro_poison", need = 1, min = 20 },
  },
})
-- WoW Forever (pre-launch): Mutilate, Venom, Hack and Slash, Cutthroat, Thousand Cuts; smooth energy.
local P = Core.classes.ROGUE
if P then
  P.forever = {
    verified = "Community information (gamer-guides and Warcraft Tavern). Check spell tooltips and your trainer in the live game.",
    talentNotes = {
      ["Hack and Slash"] = "Forever: replaces the weapon specialization talents. It works with any weapon.",
      ["Adrenaline Rush"] = "Forever: Combat capstone. More Energy regeneration for 15 seconds.",
      ["Seal Fate"] = "Forever: a critical strike from a Combo Point move can add an extra Combo Point.",
      ["Improved Poisons"] = "Forever: poisons hit more often and may not use a charge.",
      ["Thousand Cuts"] = "Forever: Subtlety capstone for Rupture and Hemorrhage or Backstab.",
      ["Cutthroat"] = "Forever: Backstab can make your next Ambush work without Stealth.",
      ["Serrated Blades"] = "Forever: your attacks ignore some armor and Rupture is stronger.",
      ["Dirty Deeds"] = "Forever: cheaper Cheap Shot and Garrote. Garrote works from the front.",
      ["Flawless Execution"] = "Forever: a new Combat talent.",
      ["Quietus"] = "Forever: Subtlety bonus against enemies with low health.",
    },

    changes = {
      ["Ambush"] = { desc = "Huge damage from behind with a dagger. Forever: Cutthroat can make it work without Stealth.", note = "Forever change" },
      ["Expose Armor"] = { desc = "Lowers the enemy's armor. Forever: Improved Expose Armor gives 2 combo points back at 5 points.", note = "Forever change" },
    },
    abilities = {
      A("Attacks", "Mutilate", 40, "Strikes with both daggers, 2 combo points, and extra damage to a poisoned enemy. Assassination talent.", "Your main builder with daggers.", { talent = true, icon = I .. "Ability_Rogue_ShadowStrikes", note = "New on Forever" }),
      A("Finishers", "Venom", 30, "Raises your poison damage and chance for a few seconds, longer with more combo points. Assassination talent.", "Spend 5 combo points on it.", { talent = true, icon = I .. "Ability_Rogue_DualWeild", note = "New on Forever" }),
    },
  }
end
-- class macros
local MC = Core.macros
if MC and MC.CLASS then
  MC.CLASS.ROGUE = { name = "Rogue", list = {
    { name = "AM Sneak Open", title = "Stealth, then Ambush", why = "One button: Stealth if you are not sneaking, Ambush if you are.",
      body = "#showtooltip\n/cast [nostealth] Stealth; Ambush" },
    { name = "AM Kick", title = "Kick the mouseover enemy", why = "Kicks the enemy under your mouse first, then your target.",
      body = "#showtooltip Kick\n/cast [@mouseover,harm,nodead][] Kick" },
    { name = "AM Sap", title = "Sap the mouseover enemy", why = "Saps the enemy under your mouse first. Only from Stealth.",
      body = "#showtooltip Sap\n/cast [@mouseover,harm,nodead][] Sap" },
    { name = "AM Evasion", title = "Evasion with a warning", why = "Tells the group before you dodge. Useful when you pull too much.",
      body = "#showtooltip Evasion\n/p Evasion!\n/cast Evasion" },
    { name = "AM Finisher", title = "Eviscerate and keep attacking", why = "Starts your auto attack and spends your combo points.",
      body = "#showtooltip Eviscerate\n/startattack\n/cast Eviscerate" },
  } }
  table.insert(MC.ORDER, "ROGUE")
end
do local _, n = ...; if n then n.stage = "data:Class_Rogue" end end

-- WoW Forever additions (3.35.0): sources are Blizzard deep dives, talentsforever.com, wowtbc.gg (pre-launch)
do
  local C = _G.AzerothMentor
  local P = C and C.classes and C.classes.ROGUE
  if P then
    P.forever = P.forever or { verified = "Community information. Check spell tooltips and your trainer in the live game." }
    local F = P.forever
    F.changes = F.changes or {}; F.abilities = F.abilities or {}; F.talentNotes = F.talentNotes or {}
    local seen = {}; for _, a in ipairs(F.abilities) do seen[a.name] = true end
    for _, a in ipairs(P.abilities or {}) do seen[a.name] = true end
    local function A(group, name, level, desc, when, icon, note) if not seen[name] then seen[name] = true; F.abilities[#F.abilities + 1] = { group = group, name = name, level = level, desc = desc, when = when, icon = "Interface\\Icons\\" .. icon, note = note or "New on Forever" } end end
    local function CH(name, desc, note) if not F.changes[name] then F.changes[name] = { desc = desc, note = note or "Forever change" } end end
    local function TN(name, text) if not F.talentNotes[name] then F.talentNotes[name] = text end end
    A("Weapons", "Axes", nil, "Rogues can now use one-handed axes.", "", "INV_Axe_02")
    CH("Energy", "Energy now comes back 1 point every 0.1 seconds, which is 10 a second.")
    TN("Hack and Slash", "Forever: new Rogue talent. Check the current effect in your talent window.")
    TN("Cutthroat", "Forever: new Assassination talent. Check the current effect in your talent window.")
  end
end

-- WoW Forever additions (3.35.3): sources are Blizzard deep dives, talentsforever.com, wowtbc.gg (pre-launch)
do
  local C = _G.AzerothMentor
  local P = C and C.classes and C.classes.ROGUE
  if P then
    P.forever = P.forever or { verified = "Community information. Check spell tooltips and your trainer in the live game." }
    local F = P.forever
    F.changes = F.changes or {}; F.abilities = F.abilities or {}; F.talentNotes = F.talentNotes or {}
    local seen = {}; for _, a in ipairs(F.abilities) do seen[a.name] = true end
    for _, a in ipairs(P.abilities or {}) do seen[a.name] = true end
    local function A(group, name, level, desc, when, icon, note) if not seen[name] then seen[name] = true; F.abilities[#F.abilities + 1] = { group = group, name = name, level = level, desc = desc, when = when, icon = "Interface\\Icons\\" .. icon, note = note or "New on Forever" } end end
    local function CH(name, desc, note) if not F.changes[name] then F.changes[name] = { desc = desc, note = note or "Forever change" } end end
    local function TN(name, text) if not F.talentNotes[name] then F.talentNotes[name] = text end end
    CH("Sap", "No longer sets off weapon effects.")
    CH("Cold Blood", "Used up when Mutilate crits.")
  end
end

-- WoW Forever additions (3.35.5): sources are Blizzard deep dives, talentsforever.com, wowtbc.gg (pre-launch)
do
  local C = _G.AzerothMentor
  local P = C and C.classes and C.classes.ROGUE
  if P then
    P.forever = P.forever or { verified = "Community information. Check spell tooltips and your trainer in the live game." }
    local F = P.forever
    F.changes = F.changes or {}; F.abilities = F.abilities or {}; F.talentNotes = F.talentNotes or {}
    local seen = {}; for _, a in ipairs(F.abilities) do seen[a.name] = true end
    for _, a in ipairs(P.abilities or {}) do seen[a.name] = true end
    local function A(group, name, level, desc, when, icon, note) if not seen[name] then seen[name] = true; F.abilities[#F.abilities + 1] = { group = group, name = name, level = level, desc = desc, when = when, icon = "Interface\\Icons\\" .. icon, note = note or "New on Forever" } end end
    local function CH(name, desc, note) if not F.changes[name] then F.changes[name] = { desc = desc, note = note or "Forever change" } end end
    local function TN(name, text) if not F.talentNotes[name] then F.talentNotes[name] = text end end
    A("Attacks", "Shank", 24, "A cheap off-hand strike that cannot miss and gives you Energy. A higher rank comes later and gives more Energy (check your trainer).", "Use it to get Energy back between your big attacks.", "Ability_Rogue_Shank")
    A("Passive", "Poised", 18, "Out of combat at full Energy, your next Energy ability costs less.", "Start fights with a strong hit.", "Ability_Rogue_Sprint")
    CH("Deadly Poison", "Poison damage scales about twice as well with Attack Power.")
    CH("Instant Poison", "Poison damage scales about twice as well with Attack Power.")
    TN("Venom", "Passive: Shank raises your poison damage by 30% and poison chance by 20% for 6 seconds.")
    TN("Boot Knife", "Adds 2 combo points.")
    TN("Flash of Steel", "Makes Shank come back sooner and give more Energy.")
    TN("Death Mark", "Subtlety capstone: stores part of your damage and releases it after 6 seconds.")
  end
end
do local n = select(2, ...); if n and n.Mark then n.Mark("Data/Class_Rogue") end end

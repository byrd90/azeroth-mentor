local ns = AzerothMentor5NS
-- Warrior: what the class is, how it fights, its stats and its spells, on WoW Forever. Levels come from Finish.lua (the live spell book), talents and builds from
-- ForeverTalents.lua, stat values from Items/Weights.lua, the press order from NextPress/Data_Forever.lua. 5.0.835: the Classic talent trees, keys and macros are gone.
local Core = _G.AzerothMentor
if not Core or not Core.RegisterClass then return end
local function A(group, name, level, desc, when, extra) local a = { group = group, name = name, level = level, desc = desc, when = when }; if extra then for k, v in pairs(extra) do a[k] = v end end return a end
local I = "Interface\\Icons\\"
Core.RegisterClass("WARRIOR", {
  name = "Warrior",
  hasTank = true,
  killOrderNotes = {
    Humanoid = "Warrior: Hamstring or Intimidating Shout can stop a runner. Kill the healer or caster first.",
    any = "Warrior: Charge the Skull first, then Thunder Clap if three or more are on you.",
  },
  levelTips = {
    "Rage is your energy. It builds when you hit and get hit, so you start every fight at zero.",
    "Use Heroic Strike when you have spare Rage. Do not let Rage sit full.",
    "Buy the best weapon you can: a slow two-handed weapon is great for Arms.",
    "Bandages heal you between fights and cost almost nothing. Learn First Aid.",
    "Rest after a fight until your health is high. You need no mana, only health.",
  },
  talentGoals = {
    { key = "SOLO", label = "Leveling / Solo (Arms)", desc = "Hit hard with a big two-handed weapon. Mortal Strike heals less, so bandage often." },
    { key = "DPS", label = "Damage (Fury)", desc = "Fast hits, Enrage and Bloodthirst. Best in groups with good gear." },
    { key = "TANK", label = "Tank (Protection)", desc = "Hold enemies with a shield." },
  },
  defaultGoal = "SOLO",
  castOrder = {
    steps = {
      { spells = { { "Charge", 100 } }, why = "Charge starts the fight and gives you your first Rage." },
      { spells = { { "Rend", 772 }, { "Heroic Strike", 78 } }, why = "Rend makes the enemy bleed while you hit it." },
      { spells = { { "Victory Rush" } }, why = "Right after a kill: free, and it heals you (level 20)." },
      { spells = { { "Mortal Strike", 12294 }, { "Bloodthirst", 23881 }, { "Overpower", 7384 } }, why = "Your big attack, when it is ready." },
      { spells = { { "Heroic Strike", 78 } }, why = "Spend spare Rage on Heroic Strike." },
      { spells = { { "Execute", 5308 } }, why = "When the enemy is almost dead, Execute finishes it." },
    },
    after = { { spells = { { "Bandage", 746 } }, why = "After the fight: bandage until your health is full." } },
    situational = { { spell = "Thunder Clap", id = 6343, types = {}, why = "Three or more enemies? Thunder Clap slows all of them." } },
  },
  manaTip = "Warriors use Rage, not mana. Hit and get hit to build Rage.",
  deathTip = "Fight one enemy at a time. Bandage between fights. Use Charge or Intercept to start, and Shield Wall or Last Stand if you are tanking.",
  runawayTip = "Intimidating Shout makes enemies run, or Hamstring them and run. Do not run from a boss: use your defensive cooldown.",
  roleText = {
    TANK = { "You are the TANK.", "Use Defensive Stance. Pull with Charge or a ranged pull, then Taunt and Sunder Armor to keep enemies on you.", "Mark order: follow the Skull. Put Thunder Clap on groups. Shield Block when a big hit comes." },
    DPS = { "You do DAMAGE.", "Let the tank hit first so enemies do not run at you. Use Berserker Stance for Fury; Battle Stance for Arms.", "Do not use Taunt in a group." },
  },
  overview = {
    "Warriors are armored fighters who use Rage. You hit hard in melee and can tank in a shield.",
    "Three trees: Arms (big two-handed hits), Fury (fast hits, Enrage), Protection (shield tank).",
    "You use stances: Battle (normal), Defensive (take less damage, more threat) and Berserker (more crits, take more damage).",
    "Rage builds when you hit and when you are hit, and fades when the fight ends, so every fight starts at zero.",
  },
  statsCare = { Strength = true, Agility = true, Stamina = true },
  statNotes = {
    Strength = "More Strength means more Attack Power and more block value. The main stat for most warriors.",
    Agility = "Critical strikes (20 points for 1%) and dodge. Close to Strength at 60, much less while you level.",
    Stamina = "Health. The most valuable stat for a tank.",
  },
  statPriority = {
    "A big, slow weapon first: its damage per second beats any other stat.",
    "Then Strength, Agility, Stamina. Crit and hit are worth more the closer you get to 60.",
    "At 60: Hit until your attacks stop missing, Crit, Strength, Expertise, Haste.",
    "Tank: Stamina, Armor, Dodge, Parry, Defense, then Strength and Hit for threat.",
    "Armor: mail, and plate from level 40. Intellect and Spirit do nothing for you.",
  },

  abilities = {
    A("Attacks", "Heroic Strike", 1, "A stronger hit that costs Rage and replaces your next swing.", "Spend spare Rage. Do not use it if you are out of Rage for your other buttons."),
    A("Attacks", "Rend", 4, "A bleed for 21 seconds. Costs Rage.", "Open with it on enemies that live more than 10 seconds. Do not use on bleed-immune enemies."),
    A("Attacks", "Charge", 4, "Rush to an enemy, stun it for a moment and gain Rage. Battle Stance, out of combat.", "Start a fight, or catch a runner."),
    A("Attacks", "Overpower", 12, "A strong hit that cannot be dodged. Only usable just after the enemy dodges you.", "Whenever the button lights up."),
    A("Attacks", "Execute", 24, "Huge damage on an enemy under 20% health. Uses all your Rage.", "Finish enemies and bosses."),
    A("Attacks", "Slam", 20, "A 1.5 second cast that hits hard. 15 second cooldown.", "Right after a swing, when it is ready."),
    A("Attacks", "Whirlwind", 36, "Hits enemies nearby with both of your weapons. Berserker Stance.", "Many enemies, or on cooldown for Fury."),
    A("Attacks", "Mortal Strike", 40, "Big hit that lowers healing on the target. Arms talent.", "On cooldown."),
    A("Attacks", "Bloodthirst", 40, "Big hit that also speeds you up for a while. Fury talent.", "On cooldown."),
    A("Tanking", "Sunder Armor", 10, "Lowers armor and builds threat. Stacks to five.", "First thing a tank uses on each enemy."),
    A("Tanking", "Taunt", 10, "Forces an enemy to attack you. Defensive Stance.", "When an enemy goes for someone else."),
    A("Tanking", "Shield Block", 16, "Blocks the next 2 hits within 7 seconds. Needs a shield.", "Before a big hit."),
    A("Tanking", "Revenge", 14, "A strong hit after you block, dodge or parry. Defensive Stance.", "Every time it lights up."),
    A("Tanking", "Thunder Clap", 6, "Slows enemies near you and builds threat.", "At the start of a pull with many enemies."),
    A("Tanking", "Disarm", 18, "Takes an enemy's weapon for a short time.", "Against hard-hitting melee enemies."),
    A("Tanking", "Shield Wall", 28, "60% less damage for 12 seconds. 15 minute cooldown. Defensive Stance.", "A big hit is coming."),
    A("Tanking", "Concussion Blow", 30, "Stuns for 5 seconds. Protection talent.", "Stop a dangerous enemy for a moment."),
    A("Utility", "Battle Shout", 1, "More Attack Power for the group for 3 minutes.", "Before every pull. Keep it on."),
    A("Utility", "Bloodrage", 10, "Gives Rage now and over 10 seconds.", "Right before a pull."),
    A("Utility", "Hamstring", 8, "Slows an enemy so it cannot run.", "Catch runners."),
    A("Utility", "Intimidating Shout", 22, "Frightens enemies for a short time.", "To escape."),
    A("Utility", "Demoralizing Shout", 14, "Lowers enemy damage.", "On packs when tanking."),
    A("Utility", "Berserker Rage", 30, "Breaks fear and stun effects.", "When you are feared."),
    A("Utility", "Intercept", 30, "Rush to an enemy. Berserker Stance. Stuns for a moment.", "Reach a runner or caster."),
    A("Utility", "Pummel", 38, "Stops a spell. Berserker Stance.", "Interrupt casters."),
    A("Utility", "Retaliation", 20, "Hits back at melee attackers for 15 seconds. Battle Stance.", "When surrounded by melee enemies."),
    A("Utility", "Recklessness", 50, "Crits for 15 seconds. Berserker Stance.", "Burst time. You take more damage."),
    A("Stances", "Battle Stance", 1, "The normal stance. Charge and Overpower work here.", "Default for Arms."),
    A("Stances", "Defensive Stance", 10, "Take less damage and make more threat.", "When tanking."),
    A("Stances", "Berserker Stance", 30, "More crit chance, more damage taken.", "Fury damage."),
  },
  buffs = {
    { name = "Battle Shout", id = 6673, self = true, party = true, accept = { "Battle Shout" }, short = "Missing: Battle Shout", desc = "More Attack Power for you and your group." },
  },
})
-- WoW Forever (pre-launch, Blizzard deep dive): talents start at level 10; Rage normalized to weapon speed; crits give 75% more Rage.
local P = Core.classes.WARRIOR
if P then
  P.forever = {
    verified = "Community information (Blizzard deep dive, Oct 2, 2026). Check spell tooltips and your trainer in the live game.",
    talentNotes = {
      ["Weaponmaster"] = "New: replaces the Axe, Mace, Sword and Polearm specializations.",
      ["Vanguard"] = "New Protection talent: Charge works in Defensive Stance.",
      ["Raging Blows"] = "New Fury talent: Whirlwind also hits with your off-hand and Cleave costs less Rage.",
      ["Spearing Strike"] = "New Arms ability: dismounts the target. 15 Rage, 20 second cooldown.",
      ["Bloodthrill"] = "Arms: hits on a bleeding enemy can light up Overpower.",
      ["Anger Management"] = "Gives a little Rage every few seconds in combat.",
      ["Boundless Rage"] = "More maximum Rage.",
      ["Bastion"] = "More damage while a shield is equipped.",
      ["Focused Rage"] = "Offensive abilities cost less Rage.",
    },

    abilities = {
      A("Attacks", "Victory Rush", 20, "A quick hit for 20 seconds after you kill an enemy that is worth XP. It heals you for 10% health.", "Right after kills. It saves bandages.", { icon = I .. "Ability_Warrior_Devastate", note = "New on Forever" }),
    },
  }
end

do local _, n = ...; if n then n.stage = "data:Class_Warrior" end end

-- WoW Forever additions (3.35.0): sources are Blizzard deep dives, talentsforever.com, wowtbc.gg
do
  local C = _G.AzerothMentor
  local P = C and C.classes and C.classes.WARRIOR
  if P then
    P.forever = P.forever or { verified = "Community information. Check spell tooltips and your trainer in the live game." }
    local F = P.forever
    F.changes = F.changes or {}; F.abilities = F.abilities or {}; F.talentNotes = F.talentNotes or {}
    local seen = {}; for _, a in ipairs(F.abilities) do seen[a.name] = true end
    for _, a in ipairs(P.abilities or {}) do seen[a.name] = true end
    local function A(group, name, level, desc, when, icon, note) if not seen[name] then seen[name] = true; F.abilities[#F.abilities + 1] = { group = group, name = name, level = level, desc = desc, when = when, icon = "Interface\\Icons\\" .. icon, note = note or "New on Forever" } end end
    local function TN(name, text) if not F.talentNotes[name] then F.talentNotes[name] = text end end
    A("Attacks", "Slam", 20, "New rank 1 at level 20. The cooldown is 15 seconds. It is a slow cast that hits hard.", "Between swings with a two-hander.", "Ability_Warrior_DecisiveStrike")
    A("Utility", "Intercept", 30, "A charge you can use in Berserker Stance. Ranks at 42 and 52.", "To close in on a runner.", "Ability_Rogue_Sprint")
    TN("Tactical Mastery", "Forever: Arms passive that keeps up to 10 Rage when you change stances.")
    TN("Improved Slam", "Forever: new Arms talent. Check the current effect in your talent window.")
  end
end

-- WoW Forever additions (3.35.3): sources are Blizzard deep dives, talentsforever.com, wowtbc.gg
do
  local C = _G.AzerothMentor
  local P = C and C.classes and C.classes.WARRIOR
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
  local P = C and C.classes and C.classes.WARRIOR
  if P then
    P.forever = P.forever or { verified = "Community information. Check spell tooltips and your trainer in the live game." }
    local F = P.forever
    F.changes = F.changes or {}; F.abilities = F.abilities or {}; F.talentNotes = F.talentNotes or {}
    local seen = {}; for _, a in ipairs(F.abilities) do seen[a.name] = true end
    for _, a in ipairs(P.abilities or {}) do seen[a.name] = true end
    local function A(group, name, level, desc, when, icon, note) if not seen[name] then seen[name] = true; F.abilities[#F.abilities + 1] = { group = group, name = name, level = level, desc = desc, when = when, icon = "Interface\\Icons\\" .. icon, note = note or "New on Forever" } end end
    local function TN(name, text) if not F.talentNotes[name] then F.talentNotes[name] = text end end
    TN("Reckless Swings", "Forever: new Fury talent. For 15 seconds your next 4 melee attacks give 5 extra Rage.")
    TN("Improved Whirlwind", "Forever: new Fury talent. Whirlwind comes back sooner.")
  end
end
do local n = select(2, ...); if n and n.Mark then n.Mark("Data/Class_Warrior") end end

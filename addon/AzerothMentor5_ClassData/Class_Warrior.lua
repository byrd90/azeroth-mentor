local ns = AzerothMentor5NS
-- Azeroth Mentor: Warrior module (Classic Era / WoW Forever) by byrd90. v1.44.0
-- Sources: Classic Era talent names and ranks (wowsims/classic warrior.json and the Wowhead Classic talent calculator, from memory),
-- WoW Forever changes from the Blizzard Priest and Warrior deep dive (Oct 2, 2026) as summarized by Warcraft Tavern and gamer-guides.
-- NOT checked in game: talent grid positions are approximate (talents are matched by NAME at runtime), builds follow common guides.
local Core = _G.AzerothMentor
if not Core or not Core.RegisterClass then return end
local function T(name, row, col, max, req) return { name = name, row = row, col = col, max = max, req = req } end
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
    { key = "TANK", label = "Tank (Protection)", desc = "Hold enemies with a shield. The classic dungeon tank." },
  },
  defaultGoal = "SOLO",
  guide = { name = "Warlord Brannic (trainer)", icon = I .. "Ability_Warrior_OffensiveStance" },
  castOrder = {
    steps = {
      { spells = { { "Charge", 100 } }, why = "Charge starts the fight and gives you your first Rage." },
      { spells = { { "Rend", 772 }, { "Heroic Strike", 78 } }, why = "Rend makes the enemy bleed while you hit it." },
      { spells = { { "Overpower", 7384 }, { "Mortal Strike", 12294 }, { "Bloodthirst", 23881 } }, why = "Your big attack, when it is ready." },
      { spells = { { "Heroic Strike", 78 } }, why = "Spend spare Rage on Heroic Strike." },
      { spells = { { "Execute", 5308 } }, why = "When the enemy is almost dead, Execute finishes it." },
    },
    after = { { spells = { { "Bandage", 746 } }, why = "After the fight: bandage until your health is full." } },
    situational = { { spell = "Thunder Clap", id = 6343, types = {}, why = "Three or more enemies? Thunder Clap slows all of them." } },
  },
  coach = {
    { spell = "Battle Shout", when = "noself", tip = "Cast Battle Shout first: more Attack Power." },
    { spell = "Charge", when = "ready", tip = "Charge to start the fight (needs Battle Stance)." },
    { spell = "Rend", when = "nodebuff", tip = "Rend is missing on the target." },
    { spell = "Execute", when = "targetlow", tip = "Enemy almost dead: Execute." },
    { spell = "Mortal Strike", when = "ready", tip = "Mortal Strike is ready." },
    { spell = "Bloodthirst", when = "ready", tip = "Bloodthirst is ready." },
    { spell = "Heroic Strike", when = "always", tip = "Spend spare Rage on Heroic Strike." },
  },
  manaTip = "Warriors use Rage, not mana. Hit and get hit to build Rage.",
  deathTip = "Fight one enemy at a time. Bandage between fights. Use Charge or Intercept to start, and Shield Wall or Last Stand if you are tanking.",
  runawayTip = "Intimidating Shout makes enemies run, or Hamstring them and run. Do not run from a boss: use your defensive cooldown.",
  roleText = {
    TANK = { "You are the TANK.", "Use Defensive Stance. Pull with Charge or a ranged pull, then Taunt and Sunder Armor to keep enemies on you.", "Mark order: follow the Skull. Put Thunder Clap on groups. Shield Block when a big hit comes." },
    DPS = { "You do DAMAGE.", "Let the tank hit first so enemies do not run at you. Use Berserker Stance for Fury; Battle Stance for Arms.", "Do not use Taunt in a group." },
  },
  tankNote = "Warriors are the best Classic tanks. Protection gives you a big health pool, block and strong threat.",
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
  talents = {
    { name = "Arms", talents = {
      T("Improved Heroic Strike", 0, 0, 3), T("Deflection", 0, 1, 5), T("Improved Rend", 0, 2, 3),
      T("Improved Charge", 1, 0, 2), T("Tactical Mastery", 1, 1, 5), T("Improved Thunder Clap", 1, 3, 3),
      T("Improved Overpower", 2, 0, 2), T("Anger Management", 2, 1, 1), T("Deep Wounds", 2, 2, 3),
      T("Two-Handed Weapon Specialization", 3, 1, 5), T("Impale", 3, 2, 2),
      T("Axe Specialization", 4, 0, 5), T("Sweeping Strikes", 4, 1, 1), T("Mace Specialization", 4, 2, 5), T("Sword Specialization", 4, 3, 5),
      T("Polearm Specialization", 3, 0, 5), T("Improved Hamstring", 5, 0, 3), T("Mortal Strike", 6, 1, 1),
    } },
    { name = "Fury", talents = {
      T("Booming Voice", 0, 1, 5), T("Cruelty", 0, 2, 5),
      T("Improved Demoralizing Shout", 1, 1, 5), T("Unbridled Wrath", 1, 2, 5),
      T("Improved Cleave", 2, 0, 3), T("Piercing Howl", 2, 1, 1), T("Blood Craze", 2, 2, 3), T("Improved Battle Shout", 2, 3, 5),
      T("Dual Wield Specialization", 3, 0, 5), T("Improved Execute", 3, 1, 2), T("Enrage", 3, 2, 5),
      T("Improved Slam", 4, 0, 5), T("Death Wish", 4, 1, 1), T("Improved Intercept", 4, 2, 2),
      T("Improved Berserker Rage", 5, 1, 2), T("Flurry", 5, 2, 5), T("Bloodthirst", 6, 1, 1),
    } },
    { name = "Protection", talents = {
      T("Shield Specialization", 0, 1, 5), T("Anticipation", 0, 2, 5),
      T("Improved Bloodrage", 1, 0, 2), T("Toughness", 1, 2, 5), T("Iron Will", 1, 3, 5),
      T("Last Stand", 2, 0, 1), T("Improved Shield Block", 2, 1, 3), T("Improved Revenge", 2, 2, 3),
      T("Defiance", 3, 1, 5), T("Improved Sunder Armor", 3, 2, 3),
      T("Improved Disarm", 4, 0, 3), T("Improved Taunt", 4, 1, 2), T("Improved Shield Wall", 4, 2, 2),
      T("Concussion Blow", 5, 1, 1), T("Improved Shield Bash", 5, 2, 2), T("One-Handed Weapon Specialization", 6, 0, 5), T("Shield Slam", 6, 1, 1),
    } },
  },

  abilities = {
    A("Attacks", "Heroic Strike", 1, "A stronger hit that costs Rage and replaces your next swing.", "Spend spare Rage. Do not use it if you are out of Rage for your other buttons."),
    A("Attacks", "Rend", 4, "A bleed for 21 seconds. Costs Rage.", "Open with it on enemies that live more than 10 seconds. Do not use on bleed-immune enemies."),
    A("Attacks", "Charge", 4, "Rush to an enemy, stun it for a moment and gain Rage. Battle Stance, out of combat.", "Start a fight, or catch a runner."),
    A("Attacks", "Overpower", 12, "A strong hit that cannot be dodged. Only usable just after the enemy dodges you.", "Whenever the button lights up."),
    A("Attacks", "Execute", 24, "Huge damage on an enemy under 20% health. Uses all your Rage.", "Finish enemies and bosses."),
    A("Attacks", "Slam", 20, "A slow cast that hits hard. Fury talent makes it better.", "Fury filler between swings."),
    A("Attacks", "Whirlwind", 36, "Hits all enemies nearby. Berserker Stance.", "Many enemies, or on cooldown for Fury."),
    A("Attacks", "Mortal Strike", 40, "Big hit that lowers healing on the target. Arms talent.", "On cooldown."),
    A("Attacks", "Bloodthirst", 40, "Big hit that heals you. Fury talent.", "On cooldown."),
    A("Tanking", "Sunder Armor", 10, "Lowers armor and builds threat. Stacks to five.", "First thing a tank uses on each enemy."),
    A("Tanking", "Taunt", 10, "Forces an enemy to attack you. Defensive Stance.", "When an enemy goes for someone else."),
    A("Tanking", "Shield Block", 16, "Raises block chance for a few seconds. Needs a shield.", "Before a big hit."),
    A("Tanking", "Revenge", 14, "A strong hit after you block, dodge or parry. Defensive Stance.", "Every time it lights up."),
    A("Tanking", "Thunder Clap", 6, "Slows enemies near you and builds threat.", "At the start of a pull with many enemies."),
    A("Tanking", "Disarm", 18, "Takes an enemy's weapon for a short time.", "Against hard-hitting melee enemies."),
    A("Tanking", "Shield Wall", 28, "A big damage cut for a short time. Defensive Stance.", "A big hit is coming."),
    A("Tanking", "Concussion Blow", 30, "Stuns for 5 seconds. Protection talent.", "Stop a dangerous enemy for a moment."),
    A("Utility", "Battle Shout", 1, "More Attack Power for the group for 2 minutes.", "Before every pull. Keep it on."),
    A("Utility", "Bloodrage", 10, "Gives Rage at the cost of some health.", "Right before a pull."),
    A("Utility", "Hamstring", 8, "Slows an enemy so it cannot run.", "Catch runners."),
    A("Utility", "Intimidating Shout", 22, "Frightens enemies for a short time.", "To escape."),
    A("Utility", "Demoralizing Shout", 14, "Lowers enemy damage.", "On packs when tanking."),
    A("Utility", "Berserker Rage", 30, "Breaks fear and stun effects.", "When you are feared."),
    A("Utility", "Intercept", 30, "Rush to an enemy. Berserker Stance. Stuns for a moment.", "Reach a runner or caster."),
    A("Utility", "Pummel", 38, "Stops a spell. Berserker Stance.", "Interrupt casters."),
    A("Utility", "Retaliation", 20, "Hits back at melee attackers for 15 seconds. Battle Stance.", "When surrounded by melee enemies."),
    A("Utility", "Recklessness", 50, "Guaranteed crits for a short time. Berserker Stance.", "Burst time. You take more damage."),
    A("Stances", "Battle Stance", 1, "The normal stance. Charge and Overpower work here.", "Default for Arms."),
    A("Stances", "Defensive Stance", 10, "Take less damage and make more threat.", "When tanking."),
    A("Stances", "Berserker Stance", 30, "More crit chance, more damage taken.", "Fury damage."),
  },
  buffs = {
    { name = "Battle Shout", id = 6673, self = true, party = true, accept = { "Battle Shout" }, short = "Missing: Battle Shout", desc = "More Attack Power for you and your group." },
  },
  roleTips = {
    TANK = { "Defensive Stance. Sunder Armor on the Skull first.", "Taunt only when an enemy leaves the target.", "Shield Wall and Last Stand are emergency buttons: use them early, not late." },
    DPS = { "Wait a moment for the tank to get threat.", "Use Berserker Stance for Fury and Battle Stance for Arms.", "Keep Battle Shout on the whole group." },
  },
  keybinds = {
    { key = "1", spell = "Heroic Strike / Cleave", id = 78, why = "From the Forever key guide: core ability." },
    { key = "2", spell = "Mortal Strike / Bloodthirst / Shield Slam", id = 12294, why = "From the Forever key guide: core ability." },
    { key = "3", spell = "Overpower / Execute", id = 7384, why = "From the Forever key guide: core ability." },
    { key = "4", spell = "Slam / Whirlwind", id = 1680, why = "From the Forever key guide: core ability." },
    { key = "Q", spell = "Charge / Intercept", id = 100, why = "From the Forever key guide: core ability." },
    { key = "E", spell = "Rend / Thunder Clap", id = 772, why = "From the Forever key guide: core ability." },
    { key = "F", spell = "Victory Rush", why = "From the Forever key guide: core ability." },
    { key = "SHIFT-1", spell = "Shield Wall / Defensive Stance", id = 871, why = "From the Forever key guide: defensive, a modifier key keeps it away from your fight keys." },
    { key = "SHIFT-Q", spell = "Hamstring", id = 1715, why = "From the Forever key guide: utility." },
    { key = "Z", spell = "Battle Shout", id = 6673, why = "From the Forever key guide: shout." },
    { key = "X", spell = "Demoralizing Shout", why = "From the Forever key guide: shout." },
    { key = "T", spell = "Bloodrage", id = 2687, why = "Before a pull." },
    { key = "G", spell = "Sunder Armor", id = 7386, why = "Tank threat." },
    { key = "C", spell = "Taunt", id = 355, why = "Pull an enemy back." },
    { key = "V", spell = "Pummel", id = 6552, why = "Stop a spell." },
    { key = "6", spell = "Battle Stance", id = 2457, why = "Stance 1." },
    { key = "8", spell = "Berserker Stance", id = 2458, why = "Stance 3." },
  },
  tips = {
    { title = "Rage 101", lines = { "You get Rage from hitting enemies and from being hit.", "Rage fades when you stop fighting, so every fight starts at zero.", "Bloodrage right before the pull gives you a head start." } },
    { title = "Stances", lines = { "Switching stances costs Rage (all except a little saved by Tactical Mastery).", "Stay in your stance. Tanks live in Defensive Stance.", "Charge needs Battle Stance. Intercept needs Berserker Stance. On Forever, Protection can learn Vanguard to Charge in Defensive Stance." } },
    { title = "Bandages", lines = { "Learn First Aid. Bandages heal you between fights and cost almost nothing.", "You cannot bandage in combat. Use Last Stand or a potion for emergencies." } },
    { title = "Tanking a dungeon", lines = { "Learn the marks: Skull first, then X, then the rest.", "Pull back to a good spot so enemies come to you, not to the healer.", "Tell the group what you will do before the first pull." } },
  },
  goals = {
    { id = "wr_charge", text = "Use Charge to start a fight", signal = "wr_charge", need = 3, min = 4 },
    { id = "wr_shout", text = "Cast Battle Shout before a fight", signal = "wr_shout", need = 3, min = 1 },
    { id = "wr_bandage", text = "Bandage yourself after a fight", signal = "wr_bandage", need = 2, min = 1 },
    { id = "wr_sunder", text = "Use Sunder Armor (tanks)", signal = "wr_sunder", need = 5, min = 10 },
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

    changes = {
      ["Thunder Clap"] = { desc = "Slows enemies near you. Works in Battle and Defensive Stance. 6 second cooldown.", note = "Forever change" },
      ["Charge"] = { note = "Forever: Protection's Vanguard lets you Charge in Defensive Stance" },
    },
    abilities = {
      A("Attacks", "Victory Rush", 20, "A quick hit for 20 seconds after you kill an enemy that is worth XP. It heals you for 10% health.", "Right after kills. It saves bandages.", { icon = I .. "Ability_Warrior_Devastate", note = "New on Forever" }),
    },
  }
end

-- class macros (Classic names; Retail users edit the spell names)
local MC = Core.macros
if MC and MC.CLASS then
  MC.CLASS.WARRIOR = { name = "Warrior", list = {
    { name = "AM Charge", title = "Bloodrage, then Charge", why = "Bloodrage gives Rage and is not on the global cooldown, so both fit in one press. Charge needs Battle Stance and no fight yet.",
      body = "#showtooltip Charge\n/cast Bloodrage\n/cast Charge" },
    { name = "AM Shield Wall", title = "Defensive Stance, then Shield Wall", why = "First press puts you in Defensive Stance if you are not in it; press again for Shield Wall. Do it before the hit, not after.",
      body = "#showtooltip Shield Wall\n/cast [nostance:2] Defensive Stance; Shield Wall" },
    { name = "AM Pummel", title = "Berserker Stance, then Pummel", why = "Stops an enemy spell. Pummel needs Berserker Stance, so the first press changes stance (and costs some Rage).",
      body = "#showtooltip Pummel\n/cast [nostance:3] Berserker Stance; Pummel" },
    { name = "AM Intercept", title = "Intercept to your target", why = "Intercept needs Berserker Stance. First press changes stance, second press rushes in.",
      body = "#showtooltip Intercept\n/cast [nostance:3] Berserker Stance; Intercept" },
    { name = "AM Death Wish", title = "Death Wish and trinkets", why = "Fury burst. Death Wish is a Fury talent. Use it at the start of a hard fight.",
      body = "#showtooltip Death Wish\n/use 13\n/use 14\n/cast Death Wish" },
    { name = "AM Taunt", title = "Taunt in Defensive Stance", why = "Tanks only. If you are not in Defensive Stance, the first press changes stance. Taunt only an enemy that left the group's target.",
      body = "#showtooltip Taunt\n/cast [nostance:2] Defensive Stance; Taunt" },
  } }
  table.insert(MC.ORDER, "WARRIOR")
end
do local _, n = ...; if n then n.stage = "data:Class_Warrior" end end

-- WoW Forever additions (3.35.0): sources are Blizzard deep dives, talentsforever.com, wowtbc.gg (pre-launch)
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
    local function CH(name, desc, note) if not F.changes[name] then F.changes[name] = { desc = desc, note = note or "Forever change" } end end
    local function TN(name, text) if not F.talentNotes[name] then F.talentNotes[name] = text end end
    A("Attacks", "Slam", 20, "New rank 1 at level 20. The cooldown is 15 seconds. It is a slow cast that hits hard.", "Between swings with a two-hander.", "Ability_Warrior_DecisiveStrike")
    A("Utility", "Intercept", 30, "A charge you can use in Berserker Stance. Ranks at 42 and 52.", "To close in on a runner.", "Ability_Rogue_Sprint")
    CH("Shield Wall", "60% less damage for 12 seconds, 15 minute cooldown (Classic: 75%, 10 seconds, 30 minutes). Its cooldown is separate from Retaliation and Recklessness.")
    CH("Shield Block", "2 blocks that last 7 seconds (Classic: 1 block for 5). It still costs 10 Rage and needs Defensive Stance.")
    CH("Slam", "Cooldown is 15 seconds.")
    CH("Bloodrage", "Costs 10 Rage. Heals 20% of base health, plus 10 more over 10 seconds.")
    CH("Rage", "Rage comes from damage taken and your swings. Slower weapons give more Rage per swing. Out of combat you lose 1.25 Rage a second.")
    TN("Tactical Mastery", "Forever: Arms passive that keeps up to 10 Rage when you change stances.")
    TN("Improved Slam", "Forever: new Arms talent. Check the current effect in your talent window.")
  end
end

-- WoW Forever additions (3.35.3): sources are Blizzard deep dives, talentsforever.com, wowtbc.gg (pre-launch)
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
    local function CH(name, desc, note) if not F.changes[name] then F.changes[name] = { desc = desc, note = note or "Forever change" } end end
    local function TN(name, text) if not F.talentNotes[name] then F.talentNotes[name] = text end end
    CH("Battle Shout", "Works on the whole raid.")
    CH("Slam", "A hit while you cast no longer delays it.")
  end
end

-- WoW Forever additions (3.35.5): sources are Blizzard deep dives, talentsforever.com, wowtbc.gg (pre-launch)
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
    local function CH(name, desc, note) if not F.changes[name] then F.changes[name] = { desc = desc, note = note or "Forever change" } end end
    local function TN(name, text) if not F.talentNotes[name] then F.talentNotes[name] = text end end
    CH("Defensive Stance", "Threat bonus is 80% (it was 30%).")
    CH("Revenge", "Scales with Attack Power.")
    TN("Reckless Swings", "Forever: new Fury talent. For 15 seconds your next 4 melee attacks give 5 extra Rage.")
    TN("Improved Whirlwind", "Forever: new Fury talent. Whirlwind comes back sooner.")
  end
end
do local n = select(2, ...); if n and n.Mark then n.Mark("Data/Class_Warrior") end end

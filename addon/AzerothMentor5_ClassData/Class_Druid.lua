local ns = AzerothMentor5NS
-- Azeroth Mentor: Druid module (Classic Era / WoW Forever) by byrd90. v1.49.0
-- Sources: Classic Era talent names and ranks (Wowhead Classic talent calculator, from memory), WoW Forever changes from
-- gamer-guides "WoW Forever Druid Talents" and Warcraft Tavern "Druid Class Guide" (pre-launch builds).
-- NOT checked in game: talent grid positions are approximate (talents are matched by NAME at runtime), builds follow common guides.
local Core = _G.AzerothMentor
if not Core or not Core.RegisterClass then return end
local function T(name, row, col, max, req) return { name = name, row = row, col = col, max = max, req = req } end
local function A(group, name, level, desc, when, extra) local a = { group = group, name = name, level = level, desc = desc, when = when }; if extra then for k, v in pairs(extra) do a[k] = v end end return a end
local I = "Interface\\Icons\\"
Core.RegisterClass("DRUID", {
  name = "Druid",
  hasTank = true,
  killOrderNotes = {
    Beast = "Druid: Hibernate puts a beast to sleep. Roots hold anything that runs.",
    Humanoid = "Druid: Root the caster, kill the healer first. Bash stops a hard hitter.",
    any = "Druid: Moonfire, then Wrath while it walks to you. Heal yourself with Rejuvenation.",
  },
  levelTips = {
    "Moonfire first, then Wrath. Put Rejuvenation on yourself after the fight.",
    "Put Mark of the Wild on yourself and your friends.",
    "At level 10 a quest teaches Bear Form. Bear is great for tough fights.",
    "At level 20 a quest teaches Cat Form. Cat hits fast and can sneak with Prowl.",
    "You can heal yourself in any form by changing back. Shapeshifting costs mana.",
  },
  talentGoals = {
    { key = "SOLO", label = "Leveling / Solo (Feral)", desc = "Cat and Bear forms. Strong, tough, and heals itself with a few Restoration points." },
    { key = "HEAL", label = "Healing (Restoration)", desc = "Rejuvenation, Regrowth and Swiftmend. Heals over time." },
    { key = "TANK", label = "Tank (Feral Bear)", desc = "Bear Form with lots of health and armor." },
    { key = "DPS", label = "Damage (Balance)", desc = "Moonfire, Wrath and Starfire. Moonkin Form at the end of the tree." },
  },
  defaultGoal = "SOLO",
  guide = { name = "Grove Warden Elara (trainer)", icon = I .. "Spell_Nature_Regeneration" },
  castOrder = {
    steps = {
      { spells = { { "Mark of the Wild", 1126 } }, why = "Buff yourself and your friends first." },
      { spells = { { "Moonfire", 8921 } }, why = "Start with Moonfire: damage over time while the enemy comes." },
      { spells = { { "Wrath", 5176 }, { "Starfire", 2912 } }, why = "Wrath is your main spell." },
      { spells = { { "Entangling Roots", 339 } }, why = "If an enemy runs or you need time, root it." },
      { spells = { { "Rejuvenation", 774 }, { "Healing Touch", 5185 } }, why = "After the fight, heal yourself." },
    },
    after = { { spells = { { "Rejuvenation", 774 }, { "Regrowth", 8936 } }, why = "Heal yourself after the fight." } },
    situational = { { spell = "Entangling Roots", id = 339, types = {}, why = "Holds an enemy in place. Good for getting away." } },
  },
  coach = {
    { spell = "Mark of the Wild", when = "noself", tip = "Put Mark of the Wild on yourself." },
    { spell = "Moonfire", when = "ready", tip = "Moonfire: damage over time at the start of a fight." },
    { spell = "Rejuvenation", when = "lowhealth", tip = "Health low: Rejuvenation or Healing Touch (change out of Bear or Cat first)." },
    { spell = "Barkskin", when = "lowhealth", tip = "Barkskin lowers the damage you take." },
  },
  manaTip = "Mana low? Fight in Bear or Cat Form: they use Rage and Energy, and your mana comes back. Innervate helps a lot.",
  deathTip = "Fight one enemy at a time. In Bear Form you take much less damage. Heal in caster form after each fight.",
  runawayTip = "Cat Form's Dash makes you fast. Entangling Roots holds an enemy. Bear Form gives extra health.",
  roleText = {
    TANK = { "You are the TANK.", "Bear Form. Growl to pick up enemies, Maul and Swipe for threat, Demoralizing Roar to weaken them.", "Follow the Skull. Keep enemies on you. Use Frenzied Regeneration and Barkskin when hurt." },
    HEAL = { "You are the HEALER.", "Rejuvenation on the tank first, then Regrowth and Healing Touch. Swiftmend if you have it.", "Mark of the Wild and Thorns on the group. Drink between fights. Innervate when you run low." },
    DPS = { "You do DAMAGE.", "Moonfire, Wrath and Starfire (Balance), or Cat Form attacks (Feral). Let the tank hit first.", "Do not pull. Use Hibernate on a beast if the tank asks." },
  },
  tankNote = "Bear Form is the Druid tank. It has high armor and health, and Growl pulls enemies. Dire Bear Form (level 40) has even more.",
  overview = {
    "Druids change shape. Bear Form tanks, Cat Form fights in melee, and caster form heals or casts nature and arcane spells.",
    "Three trees: Balance (caster, Moonkin Form), Feral Combat (Cat and Bear), Restoration (healing).",
    "In Bear Form you use Rage; in Cat Form you use Energy and combo points; in caster form you use mana.",
    "Druids can heal themselves in any fight. Changing back to caster form from a shape takes a moment and some mana.",
  },
  statsCare = { Strength = true, Agility = true, Intellect = true, Stamina = true, Spirit = true },
  statNotes = {
    Strength = "2 Attack Power a point in Cat and Bear Form.",
    Agility = "Crit and dodge, and Attack Power in Cat Form. About as good as Strength.",
    Intellect = "Mana and spell crit. Strong for healing, small for Balance.",
    Stamina = "More health. Always welcome, best for Bear Form.",
    Spirit = "Faster mana return and a good stat for healers.",
  },
  statPriority = {
    "Cat: Strength and Agility, and the weapon counts: its damage per second adds to your form.",
    "Bear: Stamina, Armor, Dodge, Agility, Strength, and the weapon too.",
    "Balance: Spell power, Hit, Crit, Haste. Intellect is small.",
    "Healing: Mana per 5, Spirit, Intellect, +Healing.",
    "Armor: leather. A polearm, staff or big mace with the highest damage per second is best for Cat and Bear.",
  },
  talents = {
    { name = "Balance", talents = {
      T("Starlight Wrath", 0, 1, 5), T("Nature's Grasp", 0, 2, 1),
      T("Improved Nature's Grasp", 1, 0, 4), T("Control of Nature", 1, 1, 3), T("Focused Starlight", 1, 2, 2),
      T("Improved Moonfire", 2, 0, 5), T("Brambles", 2, 1, 3), T("Nature's Reach", 2, 2, 2), T("Insect Swarm", 2, 3, 1),
      T("Vengeance", 3, 1, 5), T("Celestial Focus", 3, 2, 3),
      T("Lunar Guidance", 4, 0, 3), T("Nature's Grace", 4, 1, 1), T("Moonglow", 4, 2, 3),
      T("Moonfury", 5, 1, 5), T("Moonkin Form", 6, 1, 1),
    } },
    { name = "Feral Combat", talents = {
      T("Ferocity", 0, 1, 5), T("Feral Aggression", 0, 2, 5),
      T("Feral Instinct", 1, 0, 3), T("Savage Fury", 1, 1, 2), T("Thick Hide", 1, 2, 3),
      T("Feral Swiftness", 2, 0, 2), T("Sharpened Claws", 2, 1, 3), T("Shredding Attacks", 2, 2, 2),
      T("Predatory Strikes", 3, 0, 3), T("Blood Frenzy", 3, 1, 2), T("Primal Fury", 3, 2, 2), T("Feral Charge", 3, 3, 1),
      T("Heart of the Wild", 4, 1, 5), T("Survival of the Fittest", 4, 2, 3), T("Leader of the Pack", 5, 1, 1),
    } },
    { name = "Restoration", talents = {
      T("Improved Mark of the Wild", 0, 1, 5), T("Furor", 0, 2, 5),
      T("Improved Healing Touch", 1, 0, 5), T("Nature's Focus", 1, 1, 5), T("Natural Shapeshifter", 1, 2, 3),
      T("Intensity", 2, 0, 3), T("Subtlety", 2, 1, 5), T("Omen of Clarity", 2, 2, 1), T("Reflection", 2, 3, 3),
      T("Tranquil Spirit", 3, 0, 5), T("Improved Rejuvenation", 3, 1, 3),
      T("Nature's Swiftness", 4, 0, 1), T("Gift of Nature", 4, 1, 5), T("Improved Tranquility", 4, 2, 2),
      T("Improved Regrowth", 5, 1, 5), T("Swiftmend", 6, 1, 1),
    } },
  },

  abilities = {
    A("Spells", "Wrath", 1, "Your first attack spell. Nature damage.", "Your basic caster spell."),
    A("Spells", "Moonfire", 4, "Arcane damage now and over time.", "At the start of a fight."),
    A("Spells", "Starfire", 20, "A slow, strong arcane spell.", "When the enemy is far or tied up."),
    A("Spells", "Entangling Roots", 8, "Holds an enemy in place and hurts it a little.", "To get away or to hold a caster."),
    A("Spells", "Hurricane", 40, "Damages all enemies in an area for a while.", "On a group, if you can stand still."),
    A("Healing", "Healing Touch", 1, "A big slow heal.", "Out of a fight."),
    A("Healing", "Rejuvenation", 4, "A heal over time.", "On yourself and your friends."),
    A("Healing", "Regrowth", 12, "A heal now and over time.", "When someone is hurt fast."),
    A("Healing", "Tranquility", 30, "Heals your party over time. Long cooldown.", "A group emergency."),
    A("Healing", "Rebirth", 20, "Brings a dead player back in a fight. Needs a reagent.", "After a death in a hard fight."),
    A("Healing", "Cure Poison", 14, "Removes poison.", "When a friend is poisoned."),
    A("Healing", "Remove Curse", 24, "Removes a curse from a friend.", "When a friend is cursed."),
    A("Healing", "Abolish Poison", 26, "Cures poison now and keeps curing it.", "Long poison effects."),
    A("Forms", "Bear Form", 10, "More health and armor, and you use Rage. Quest at level 10.", "Tanking and hard fights.", { note = "Class quest at level 10" }),
    A("Forms", "Cat Form", 20, "Fast melee attacks with Energy and combo points. Quest at level 20.", "Solo damage.", { note = "Class quest at level 20" }),
    A("Forms", "Aquatic Form", 16, "Swim fast.", "In water."),
    A("Forms", "Travel Form", 30, "Run faster on the ground. Quest at level 30.", "Moving around.", { note = "Class quest at level 30" }),
    A("Forms", "Dire Bear Form", 40, "A stronger Bear Form with more health and armor.", "Tanking.", { note = "Class quest at level 40" }),
    A("Forms", "Moonkin Form", 40, "Your armor goes up and spell crits help your party. Balance talent.", "Balance damage.", { talent = true }),
    A("Bear", "Growl", 10, "Forces an enemy to attack you.", "Tanking."),
    A("Bear", "Maul", 10, "A strong hit that uses Rage.", "Main Bear attack."),
    A("Bear", "Demoralizing Roar", 10, "Lowers the attack power of nearby enemies.", "On groups."),
    A("Bear", "Swipe", 16, "Hits several enemies in front of you.", "Groups."),
    A("Bear", "Enrage", 12, "Gives Rage but lowers armor for a short time.", "When you need Rage."),
    A("Bear", "Bash", 14, "Stuns an enemy.", "A caster or a runner."),
    A("Bear", "Challenging Roar", 28, "Makes enemies near you attack you.", "When many hit your friends."),
    A("Bear", "Frenzied Regeneration", 36, "Turns Rage into health.", "When hurt."),
    A("Cat", "Claw", 20, "Cat attack that gives a combo point.", "Your main Cat attack."),
    A("Cat", "Rake", 24, "A bleed and a combo point.", "At the start of a fight."),
    A("Cat", "Rip", 20, "A strong bleed. Uses combo points.", "A long fight."),
    A("Cat", "Shred", 20, "Big damage from behind. Gives a combo point.", "Behind the enemy."),
    A("Cat", "Ferocious Bite", 24, "Big damage that uses combo points.", "Finish an enemy."),
    A("Cat", "Prowl", 20, "Sneak like a Rogue.", "Before you pull."),
    A("Cat", "Pounce", 36, "Stuns and starts a bleed from Prowl.", "Opening a fight."),
    A("Cat", "Dash", 26, "A quick burst of speed in Cat Form.", "To get away or catch up."),
    A("Defense", "Barkskin", 44, "You take less damage and are harder to interrupt.", "When you are hurt."),
    A("Defense", "Hibernate", 18, "Puts a beast or dragonkin to sleep.", "A tough beast."),
    A("Defense", "Innervate", 40, "Mana comes back much faster.", "When mana is low."),
    A("Support", "Mark of the Wild", 1, "More armor and stats for a friend.", "On everyone."),
    A("Support", "Thorns", 6, "Enemies that hit your friend take damage.", "On the tank."),
    A("Support", "Gift of the Wild", 50, "Mark of the Wild on your whole group.", "In groups."),
    A("Support", "Faerie Fire", 18, "Lowers armor and shows stealthy enemies.", "On a hard enemy."),
    A("Talents", "Nature's Swiftness", 30, "Your next nature spell is instant. Restoration talent.", "An emergency heal.", { talent = true }),
    A("Talents", "Swiftmend", 25, "Eat a Rejuvenation or Regrowth to heal at once. Restoration talent.", "A quick heal.", { talent = true }),
    A("Talents", "Feral Charge", 20, "Rush an enemy in Bear Form. Feral talent.", "To start or to stop a runner.", { talent = true }),
  },
  buffs = {
    { name = "Mark of the Wild", id = 1126, self = true, party = true, accept = { "Mark of the Wild", "Gift of the Wild" }, short = "Missing: Mark of the Wild", desc = "Keep Mark of the Wild on you and your group." },
  },
  roleTips = {
    TANK = { "Bear Form. Growl to pick up enemies. Swipe for groups.", "Frenzied Regeneration heals you; Barkskin helps with a big hit.", "Tell the group your plan. Move to a good spot first." },
    HEAL = { "Rejuvenation on the tank, Regrowth and Healing Touch for big hits.", "Mark of the Wild and Thorns on the group.", "Innervate yourself when mana runs low." },
    DPS = { "Moonfire and Wrath, or Cat Form attacks. Let the tank pull first.", "Hibernate a beast if the tank asks.", "Do not Taunt (Growl)." },
  },
  keybinds = {
    { key = "1", spell = "Wrath / Starfire / Maul / Claw", id = 5176, why = "From the Forever key guide: core ability." },
    { key = "2", spell = "Moonfire / Insect Swarm / Lacerate", id = 8921, why = "From the Forever key guide: core ability." },
    { key = "3", spell = "Healing Touch / Rejuvenation / Regrowth", id = 5185, why = "From the Forever key guide: core ability." },
    { key = "Q", spell = "Bear Form / Cat Form / Moonkin Form", id = 5487, why = "From the Forever key guide: core ability." },
    { key = "E", spell = "Entangling Roots / Nature's Grasp", id = 339, why = "From the Forever key guide: core ability." },
    { key = "F", spell = "Rebirth / Revive", why = "From the Forever key guide: core ability." },
    { key = "SHIFT-1", spell = "Barkskin", id = 22812, why = "From the Forever key guide: defensive, a modifier key keeps it away from your fight keys." },
    { key = "SHIFT-Q", spell = "Travel Form / Dash", id = 783, why = "From the Forever key guide: utility." },
    { key = "Z", spell = "Mark of the Wild", id = 1126, why = "From the Forever key guide: buff." },
    { key = "T", spell = "Thorns", id = 467, why = "Buff." },
    { key = "G", spell = "Growl", id = 6795, why = "Pull in Bear Form." },
    { key = "X", spell = "Innervate", id = 29166, why = "Mana." },
    { key = "V", spell = "Prowl", id = 5215, why = "Sneak in Cat Form." },
  },
  tips = {
    { title = "Forms", lines = { "Each form is a different bar: Rage for Bear, Energy for Cat, mana for caster.", "Press the form button again, or use another spell, to leave the form.", "Changing out of a form costs mana. Change only when you need to." } },
    { title = "Healing yourself", lines = { "Rejuvenation lasts a long time. Put it on before the fight ends.", "In Cat or Bear Form you cannot cast heals. Change back, heal, then shift again." } },
    { title = "Your class quests", lines = { "At 10, 20, 30 and 40 you get a quest for a new form. Ask your trainer in a capital.", "They are free and make your class much better." } },
    { title = "Mana tricks", lines = { "Innervate gives mana. A Druid in Cat or Bear Form does not need mana, so use forms when you are low." } },
  },
  goals = {
    { id = "dr_moon", text = "Open a fight with Moonfire", signal = "dr_moon", need = 3, min = 4 },
    { id = "dr_bear", text = "Fight in Bear Form", signal = "dr_bear", need = 1, min = 10 },
    { id = "dr_cat", text = "Fight in Cat Form", signal = "dr_cat", need = 1, min = 20 },
    { id = "dr_heal", text = "Heal yourself with Rejuvenation", signal = "dr_heal", need = 3, min = 4 },
  },
})
-- WoW Forever (pre-launch): Lacerate, Wild Growth, Berserk, Mangle, Eclipse, Natural Reaction, Shifting Power; baseline Nature's Grasp and Faerie Fire.
local P = Core.classes.DRUID
if P then
  P.forever = {
    verified = "Community information (gamer-guides and Warcraft Tavern). Check spell tooltips and your trainer in the live game.",
    talentNotes = {
      ["Eclipse"] = "Forever: Wrath makes your next Starfires faster. Balance rotation talent.",
      ["Natural Reaction"] = "Forever: more dodge, and each dodge gives Rage. Bear tank talent.",
      ["Berserk"] = "Forever: Feral capstone. Combo moves crit more; Mangle hits 3 enemies.",
      ["Mangle"] = "Forever: Feral talent. Check the current effect on your spell tooltip.",
      ["Wild Growth"] = "Forever: Restoration capstone. A heal over time on a target and its party.",
      ["Swiftmend"] = "Forever: no longer removes the Rejuvenation or Regrowth it uses.",
      ["Gift of the Earthmother"] = "Forever: faster Rejuvenation, Swiftmend and Wild Growth casts.",
      ["Nature's Splendor"] = "Forever: your heals over time last longer.",
      ["Feral Swiftness"] = "Forever: works indoors and gives dodge.",
      ["Shifting Power"] = "Forever: replaces powershifting with a short cooldown.",
      ["Insect Swarm"] = "Forever: moved to Balance.",
      ["Reflection"] = "Forever: up to 50% mana regeneration while casting.",
    },

    changes = {
      ["Nature's Grasp"] = { talent = false, note = "Forever: baseline. A good early escape." },
      ["Faerie Fire"] = { talent = false, note = "Forever: baseline for all Druids" },
      ["Swiftmend"] = { desc = "Eats a Rejuvenation or Regrowth to heal at once. Forever: it no longer removes the heal over time.", note = "Forever change" },
      ["Bear Form"] = { desc = "More health and armor, and you use Rage. Your weapon adds to your melee damage in this form. Learned through a quest.", note = "Forever change" },
    },
    abilities = {
      A("Bear", "Lacerate", 42, "A bleed that stacks up to 5 times. Costs 15 Rage.", "Bear tank rotation.", { icon = I .. "Ability_Druid_Lacerate", note = "New on Forever" }),
      A("Talents", "Wild Growth", 40, "A heal over time on a target and its party. Restoration capstone.", "Many hurt friends.", { talent = true, icon = I .. "Ability_Druid_Flourish", note = "New on Forever" }),
      A("Talents", "Berserk", 40, "Combo moves crit more for 15 seconds and Mangle hits 3 enemies. Feral capstone.", "A hard fight.", { talent = true, icon = I .. "Ability_Druid_Berserk", note = "New on Forever" }),
      A("Talents", "Mangle", 40, "A strong Feral strike. Feral talent.", "Cat and Bear attack.", { talent = true, icon = I .. "Ability_Druid_Mangle2", note = "New on Forever" }),
    },
  }
end
-- class macros
local MC = Core.macros
if MC and MC.CLASS then
  MC.CLASS.DRUID = { name = "Druid", list = {
    { name = "AM Heal Mouse", title = "Healing Touch on mouseover", why = "Heals the friend under your mouse, or your target, or you.",
      body = "#showtooltip Healing Touch\n/cast [@mouseover,help,nodead][help,nodead][@player] Healing Touch" },
    { name = "AM Rejuv Mouse", title = "Rejuvenation on mouseover", why = "Puts a heal over time on the friend under your mouse, or your target, or you.",
      body = "#showtooltip Rejuvenation\n/cast [@mouseover,help,nodead][help,nodead][@player] Rejuvenation" },
    { name = "AM Roots", title = "Entangling Roots on mouseover", why = "Roots the enemy under your mouse first, then your target.",
      body = "#showtooltip Entangling Roots\n/cast [@mouseover,harm,nodead][] Entangling Roots" },
    { name = "AM Bear Growl", title = "Bear Form, then Growl", why = "One button: change into Bear Form if you are not in it, then Growl.",
      body = "#showtooltip Growl\n/cast [nostance:1] Bear Form; Growl" },
    { name = "AM Cat Prowl", title = "Cat Form, then Prowl", why = "One button: change into Cat Form if you are not in it, then Prowl.",
      body = "#showtooltip Prowl\n/cast [nostance:3] Cat Form; Prowl" },
    { name = "AM Humanize", title = "Leave your form", why = "Changes you back to caster form so you can heal.",
      body = "#showtooltip\n/cancelform" },
  } }
  table.insert(MC.ORDER, "DRUID")
end
-- PvP notes (Classic Era and Forever)
if Core.pvp and Core.pvp.CLASS then
  Core.pvp.CLASS.DRUID = Core.pvp.CLASS.DRUID or {}
  Core.pvp.CLASS.DRUID.era = { role = "A shapeshifter who can heal, tank or hit. You root, stun and heal yourself in any fight.",
    kit = { { "Entangling Roots", "Holds an enemy in place. Then walk away or hit it." }, { "Bash", "Stuns an enemy (Bear Form)." }, { "Hibernate", "Puts a beast or dragonkin to sleep." }, { "Rejuvenation and Regrowth", "Heals over time. Keep them on yourself." }, { "Nature's Grasp", "Roots enemies who hit you in melee." }, { "Abolish Poison and Remove Curse", "Take bad effects off friends." }, { "Prowl and Pounce", "Sneak up and stun from Cat Form." }, { "Faerie Fire", "Lowers armor and shows stealthy enemies." }, { "Innervate", "Gives you or a friend a burst of mana." } },
    stats = { "Stamina is the best stat. Armor helps a lot in Bear Form.", "Then your main stat: Agility or Strength for Cat, Intellect for casting and healing.", "This game has no Resilience stat." },
    tips = { "Root an enemy and run to a safe place.", "Shifting out of a form can free you from some slows. Check your tooltip.", "Heal yourself between fights; a Druid rarely needs a healer." } }
end
do local _, n = ...; if n then n.stage = "data:Class_Druid" end end

-- WoW Forever additions (3.35.0): sources are Blizzard deep dives, talentsforever.com, wowtbc.gg (pre-launch)
do
  local C = _G.AzerothMentor
  local P = C and C.classes and C.classes.DRUID
  if P then
    P.forever = P.forever or { verified = "Community information. Check spell tooltips and your trainer in the live game." }
    local F = P.forever
    F.changes = F.changes or {}; F.abilities = F.abilities or {}; F.talentNotes = F.talentNotes or {}
    local seen = {}; for _, a in ipairs(F.abilities) do seen[a.name] = true end
    for _, a in ipairs(P.abilities or {}) do seen[a.name] = true end
    local function A(group, name, level, desc, when, icon, note) if not seen[name] then seen[name] = true; F.abilities[#F.abilities + 1] = { group = group, name = name, level = level, desc = desc, when = when, icon = "Interface\\Icons\\" .. icon, note = note or "New on Forever" } end end
    local function CH(name, desc, note) if not F.changes[name] then F.changes[name] = { desc = desc, note = note or "Forever change" } end end
    local function TN(name, text) if not F.talentNotes[name] then F.talentNotes[name] = text end end
    A("Spells", "Revive", 12, "Brings back a friend out of combat. 10 second cast. Rebirth keeps its 30 minute cooldown.", "After a wipe.", "Spell_Nature_Reincarnation")
    A("Spells", "Nature's Grasp", 10, "Now taught by your trainer in the Balance tab, not a talent.", "Slow a runner.", "Spell_Nature_NaturesWrath")
    A("Passive", "Omen of Clarity", 20, "Now a passive taught by your trainer in the Balance tab. Free casts now work for spells too.", "", "Spell_Nature_CrystalBall")
    CH("Entangling Roots", "Works indoors now.")
    CH("Cure Poison", "Level 14, from the quest Power over Poison. High Order Skyborne can take it too.", "Same as Classic")
    TN("Eclipse", "Forever: new Balance talent. Check the current effect in your talent window.")
  end
end

-- WoW Forever additions (3.35.3): sources are Blizzard deep dives, talentsforever.com, wowtbc.gg (pre-launch)
do
  local C = _G.AzerothMentor
  local P = C and C.classes and C.classes.DRUID
  if P then
    P.forever = P.forever or { verified = "Community information. Check spell tooltips and your trainer in the live game." }
    local F = P.forever
    F.changes = F.changes or {}; F.abilities = F.abilities or {}; F.talentNotes = F.talentNotes or {}
    local seen = {}; for _, a in ipairs(F.abilities) do seen[a.name] = true end
    for _, a in ipairs(P.abilities or {}) do seen[a.name] = true end
    local function A(group, name, level, desc, when, icon, note) if not seen[name] then seen[name] = true; F.abilities[#F.abilities + 1] = { group = group, name = name, level = level, desc = desc, when = when, icon = "Interface\\Icons\\" .. icon, note = note or "New on Forever" } end end
    local function CH(name, desc, note) if not F.changes[name] then F.changes[name] = { desc = desc, note = note or "Forever change" } end end
    local function TN(name, text) if not F.talentNotes[name] then F.talentNotes[name] = text end end
    A("Cat", "Shred", 20, "Rank 1 is learned at level 20 (it was 22).", "From behind in Cat Form.", "Spell_Shadow_VampiricAura")
    CH("Faerie Fire", "Makes threat in Bear Form. Only one can be on a target.")
  end
end

-- Removed or replaced by the Nov 2 2026 pre-launch notes (kami-labs.fr summary of the patch notes)
do
  local C = _G.AzerothMentor
  local P = C and C.classes and C.classes.DRUID
  if P and P.forever then P.forever.removed = P.forever.removed or {}; for _, n in ipairs({ "Berserk" }) do P.forever.removed[n] = true end end
end

-- WoW Forever additions (3.35.5): sources are Blizzard deep dives, talentsforever.com, wowtbc.gg (pre-launch)
do
  local C = _G.AzerothMentor
  local P = C and C.classes and C.classes.DRUID
  if P then
    P.forever = P.forever or { verified = "Community information. Check spell tooltips and your trainer in the live game." }
    local F = P.forever
    F.changes = F.changes or {}; F.abilities = F.abilities or {}; F.talentNotes = F.talentNotes or {}
    local seen = {}; for _, a in ipairs(F.abilities) do seen[a.name] = true end
    for _, a in ipairs(P.abilities or {}) do seen[a.name] = true end
    local function A(group, name, level, desc, when, icon, note) if not seen[name] then seen[name] = true; F.abilities[#F.abilities + 1] = { group = group, name = name, level = level, desc = desc, when = when, icon = "Interface\\Icons\\" .. icon, note = note or "New on Forever" } end end
    local function CH(name, desc, note) if not F.changes[name] then F.changes[name] = { desc = desc, note = note or "Forever change" } end end
    local function TN(name, text) if not F.talentNotes[name] then F.talentNotes[name] = text end end
    A("Cat", "Ferocious Bite", 24, "New rank 1 at level 24.", "Finish an enemy with your combo points.", "Ability_Druid_FerociousBite")
    CH("Shred", "Hits for 200% weapon damage (it was 155%).")
    CH("Bear Form", "Much more threat: 115% (it was 50%).")
    TN("Bloom", "Forever: heals the target for 100% of your Spirit when your Rejuvenation or Regrowth ends.")
  end
end
do local n = select(2, ...); if n and n.Mark then n.Mark("Data/Class_Druid") end end

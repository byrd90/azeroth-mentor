local ns = AzerothMentor5NS
-- Druid: what the class is, how it fights, its stats and its spells, on WoW Forever. Levels come from Finish.lua (the live spell book), talents and builds from
-- ForeverTalents.lua, stat values from Items/Weights.lua, the press order from NextPress/Data_Forever.lua. 5.0.835: the Classic talent trees, keys and macros are gone.
local Core = _G.AzerothMentor
if not Core or not Core.RegisterClass then return end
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
  manaTip = "Mana low? Fight in Bear or Cat Form: they use Rage and Energy, and your mana comes back. Innervate helps a lot.",
  deathTip = "Fight one enemy at a time. In Bear Form you take much less damage. Heal in caster form after each fight.",
  runawayTip = "Cat Form's Dash makes you fast. Entangling Roots holds an enemy. Bear Form gives extra health.",
  roleText = {
    TANK = { "You are the TANK.", "Bear Form. Growl to pick up enemies, Maul and Swipe for threat, Demoralizing Roar to weaken them.", "Follow the Skull. Keep enemies on you. Use Frenzied Regeneration and Barkskin when hurt." },
    HEAL = { "You are the HEALER.", "Rejuvenation on the tank first, then Regrowth and Healing Touch. Swiftmend if you have it.", "Mark of the Wild and Thorns on the group. Drink between fights. Innervate when you run low." },
    DPS = { "You do DAMAGE.", "Moonfire, Wrath and Starfire (Balance), or Cat Form attacks (Feral). Let the tank hit first.", "Do not pull. Use Hibernate on a beast if the tank asks." },
  },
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
    A("Talents", "Swiftmend", 25, "Heals at once if your Rejuvenation or Regrowth is on the friend. It stays on. Restoration talent.", "A quick heal.", { talent = true }),
    A("Talents", "Feral Charge", 20, "Rush an enemy in Bear Form. Feral talent.", "To start or to stop a runner.", { talent = true }),
  },
  buffs = {
    { name = "Mark of the Wild", id = 1126, self = true, party = true, accept = { "Mark of the Wild", "Gift of the Wild" }, short = "Missing: Mark of the Wild", desc = "Keep Mark of the Wild on you and your group." },
  },
})
-- WoW Forever: Lacerate, Wild Growth, Berserk, Mangle, Eclipse, Natural Reaction, Shifting Power; baseline Nature's Grasp and Faerie Fire.
local P = Core.classes.DRUID
if P then
  P.forever = {
    verified = "Community information (gamer-guides and Warcraft Tavern). Check spell tooltips and your trainer in the live game.",
    talentNotes = {
      ["Eclipse"] = "Forever: Wrath makes your next Starfires faster. Balance rotation talent.",
      ["Natural Reaction"] = "Forever: more dodge, and each dodge gives Rage. Bear tank talent.",
      ["Wild Growth"] = "Forever: Restoration capstone. A heal over time on a target and its party.",
      ["Swiftmend"] = "Forever: no longer removes the Rejuvenation or Regrowth it uses.",
      ["Nature's Splendor"] = "Forever: your heals over time last longer.",
      ["Feral Swiftness"] = "Forever: works indoors and gives dodge.",
      ["Shifting Power"] = "Forever: replaces powershifting with a short cooldown.",
      ["Insect Swarm"] = "Forever: moved to Balance.",
      ["Reflection"] = "Forever: up to 50% mana regeneration while casting.",
    },

    abilities = {
      A("Bear", "Lacerate", 42, "A bleed that stacks up to 5 times. Costs 15 Rage.", "Bear tank rotation.", { icon = I .. "Ability_Druid_Lacerate", note = "New on Forever" }),
      A("Talents", "Wild Growth", 40, "A heal over time on a target and its party. Restoration capstone.", "Many hurt friends.", { talent = true, icon = I .. "Ability_Druid_Flourish", note = "New on Forever" }),
    },
  }
end
do local _, n = ...; if n then n.stage = "data:Class_Druid" end end

-- WoW Forever additions (3.35.0): sources are Blizzard deep dives, talentsforever.com, wowtbc.gg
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
    local function TN(name, text) if not F.talentNotes[name] then F.talentNotes[name] = text end end
    A("Spells", "Revive", 12, "Brings back a friend out of combat. 10 second cast. Rebirth keeps its 30 minute cooldown.", "After a wipe.", "Spell_Nature_Reincarnation")
    A("Spells", "Nature's Grasp", 10, "Now taught by your trainer in the Balance tab, not a talent.", "Slow a runner.", "Spell_Nature_NaturesWrath")
    A("Passive", "Omen of Clarity", 20, "Now a passive taught by your trainer in the Balance tab. Free casts now work for spells too.", "", "Spell_Nature_CrystalBall")
    TN("Eclipse", "Forever: new Balance talent. Check the current effect in your talent window.")
  end
end

-- WoW Forever additions (3.35.3): sources are Blizzard deep dives, talentsforever.com, wowtbc.gg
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
    local function TN(name, text) if not F.talentNotes[name] then F.talentNotes[name] = text end end
    A("Cat", "Shred", 20, "Rank 1 is learned at level 20 (it was 22).", "From behind in Cat Form.", "Spell_Shadow_VampiricAura")
  end
end


-- WoW Forever additions (3.35.5): sources are Blizzard deep dives, talentsforever.com, wowtbc.gg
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
    local function TN(name, text) if not F.talentNotes[name] then F.talentNotes[name] = text end end
    A("Cat", "Ferocious Bite", 24, "New rank 1 at level 24.", "Finish an enemy with your combo points.", "Ability_Druid_FerociousBite")
    TN("Bloom", "Forever: heals the target for 100% of your Spirit when your Rejuvenation or Regrowth ends.")
  end
end
do local n = select(2, ...); if n and n.Mark then n.Mark("Data/Class_Druid") end end

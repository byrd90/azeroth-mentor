local ns = AzerothMentor5NS
-- Shaman: what the class is, how it fights, its stats and its spells, on WoW Forever. Levels come from Finish.lua (the live spell book), talents and builds from
-- ForeverTalents.lua, stat values from Items/Weights.lua, the press order from NextPress/Data_Forever.lua. 5.0.835: the Classic talent trees, keys and macros are gone.
local Core = _G.AzerothMentor
if not Core or not Core.RegisterClass then return end
local function A(group, name, level, desc, when, extra) local a = { group = group, name = name, level = level, desc = desc, when = when }; if extra then for k, v in pairs(extra) do a[k] = v end end return a end
local I = "Interface\\Icons\\"
Core.RegisterClass("SHAMAN", {
  name = "Shaman",
  killOrderNotes = {
    Humanoid = "Shaman: Earth Shock stops a caster or healer. Kill them first. Earthbind Totem slows a runner.",
    any = "Shaman: Drop a totem, Flame Shock, then Lightning Bolt. Step back so the enemy walks to you.",
  },
  levelTips = {
    "Totems are your tools. Drop one at your feet, fight near it, then pick it up or leave it.",
    "Earth Shock stops an enemy spell. Use it on casters and healers.",
    "Lightning Shield and a weapon enchant (Rockbiter, Flametongue, Windfury) before every fight.",
    "Heal yourself with Healing Wave after fights. Do not pull more until you are healthy.",
    "At 4, 10, 20 and 30 a quest teaches you a totem element: Earth, Fire, Water and Air.",
  },
  talentGoals = {
    { key = "SOLO", label = "Leveling / Solo (Enhancement)", desc = "Hit with a weapon and shock. Strong, tough, and heals yourself." },
    { key = "HEAL", label = "Healing (Restoration)", desc = "Healing Wave, Chain Heal and totems for your group." },
    { key = "DPS", label = "Damage (Elemental)", desc = "Lightning, Chain Lightning and shocks from far away." },
  },
  defaultGoal = "SOLO",
  castOrder = {
    steps = {
      { spells = { { "Lightning Shield", 324 } }, why = "Keep Lightning Shield on you before the fight." },
      { spells = { { "Flame Shock", 8050 } }, why = "Flame Shock burns the enemy over time while it walks to you." },
      { spells = { { "Stormstrike" } }, why = "Enhancement: two hits at once, every time it is ready." },
      { spells = { { "Lightning Bolt", 403 }, { "Chain Lightning", 421 } }, why = "Your main damage spell." },
      { spells = { { "Earth Shock", 8042 } }, why = "If the enemy starts a spell, interrupt it with Earth Shock." },
      { spells = { { "Healing Wave", 331 } }, why = "After the fight, heal yourself." },
    },
    after = { { spells = { { "Healing Wave", 331 }, { "Lesser Healing Wave", 8004 } }, why = "Heal yourself after the fight." } },
    situational = { { spell = "Earthbind Totem", id = 2484, types = {}, why = "Slows every enemy near it. Good when something chases you." } },
  },
  manaTip = "Mana low? Sit and drink. Mana Spring Totem gives you mana back over time. Shamans lose mana fast on shocks.",
  deathTip = "Fight one enemy at a time. Drop Earthbind or Stoneclaw Totem when you get in trouble, and Ghost Wolf to run away.",
  runawayTip = "Ghost Wolf makes you fast (level 20). Earthbind Totem slows enemies. Frost Shock slows one enemy.",
  roleText = {
    HEAL = { "You are the HEALER.", "Healing Wave on the tank, Chain Heal when several are hurt. Mana Spring and Healing Stream Totem help.", "Watch your mana. Drink between pulls. Tell the group when you are low." },
    DPS = { "You do DAMAGE.", "Lightning Bolt and Chain Lightning, Flame Shock on the target. Let the tank hit first.", "Earth Shock stops enemy casters. Drop totems for the group (Windfury, Strength of Earth)." },
  },
  overview = {
    "Shamans use totems, shocks and healing. They heal, hit with a weapon, or cast lightning.",
    "Three trees: Elemental (lightning and fire), Enhancement (melee and weapon buffs), Restoration (healing).",
    "Totems are small objects you put at your feet. They buff your group, slow enemies or give mana. Pick them up when you move on.",
    "Four elements: Earth, Fire, Water and Air. Each has its own totems and a class quest to open it.",
  },
  statsCare = { Intellect = true, Stamina = true, Strength = true, Agility = true, Spirit = true },
  statNotes = {
    Intellect = "Mana and spell crit: a top stat for healing. Enhancement: Mental Dexterity turns it into attack power. Small for Elemental.",
    Stamina = "More health. Always welcome.",
    Strength = "2 Attack Power a point. The best stat for Enhancement.",
    Agility = "Crit and dodge. Helps Enhancement.",
    Spirit = "Faster mana return. Good for healers.",
  },
  statPriority = {
    "Enhancement: a slow weapon, Strength, then Spell power and Intellect (a talent turns it into attack power).",
    "Elemental: Spell power, Hit, Crit, Haste. Intellect is small.",
    "Healing: Mana per 5, Intellect, Crit, +Healing.",
    "Armor: leather, and mail from level 40.",
  },

  abilities = {
    A("Spells", "Lightning Bolt", 1, "Your first attack spell. Nature damage.", "Your basic damage spell."),
    A("Spells", "Earth Shock", 4, "A shock that hurts and stops an enemy spell.", "To interrupt a caster."),
    A("Spells", "Flame Shock", 10, "Fire damage now and over time.", "At the start of a fight."),
    A("Spells", "Frost Shock", 20, "A shock that slows one enemy.", "A runner or an enemy that chases."),
    A("Spells", "Chain Lightning", 32, "Lightning that jumps to more enemies.", "Groups of enemies."),
    A("Spells", "Purge", 12, "Removes a good effect from an enemy.", "An enemy that shields or heals itself."),
    A("Healing", "Healing Wave", 1, "A big slow heal.", "After fights."),
    A("Healing", "Lesser Healing Wave", 20, "A smaller quick heal.", "When someone is hurt fast."),
    A("Healing", "Chain Heal", 40, "A heal that jumps to friends near each other.", "Hurt group members."),
    A("Healing", "Ancestral Spirit", 12, "Brings a dead friend back, out of a fight.", "After a death."),
    A("Healing", "Cure Poison", 16, "Removes a poison.", "A poisoned friend."),
    A("Healing", "Cure Disease", 22, "Removes a disease.", "A sick friend."),
    A("Healing", "Reincarnation", 30, "Brings you back to life if you die. Needs an Ankh.", "Always keep an Ankh.", { note = "Class quest at 30" }),
    A("Shields", "Lightning Shield", 8, "Hurts enemies that hit you.", "Before every fight."),
    A("Weapons", "Rockbiter Weapon", 1, "More damage on your weapon for a while.", "Early melee fights."),
    A("Weapons", "Flametongue Weapon", 10, "Fire damage on your weapon hits.", "Slow weapons."),
    A("Weapons", "Frostbrand Weapon", 20, "Frost damage and a slow on your hits.", "Runners."),
    A("Weapons", "Windfury Weapon", 30, "Sometimes an extra hit.", "Fast fights."),
    A("Earth totems", "Stoneclaw Totem", 8, "Draws enemies to hit it, and gives a little armor.", "A quick rescue.", { note = "Earth totem quest at 4" }),
    A("Earth totems", "Stoneskin Totem", 4, "Less damage from melee hits for your group.", "Before a melee fight."),
    A("Earth totems", "Earthbind Totem", 6, "Slows enemies near it.", "A runner or something chasing you."),
    A("Earth totems", "Strength of Earth Totem", 10, "More Strength for the group.", "Melee groups."),
    A("Earth totems", "Tremor Totem", 18, "Stops fear and charm nearby.", "Fear fights."),
    A("Fire totems", "Searing Totem", 10, "Burns enemies that come near it.", "Quick damage while you fight.", { note = "Fire totem quest at 10" }),
    A("Fire totems", "Magma Totem", 26, "Burns all enemies around it.", "Many enemies."),
    A("Water totems", "Healing Stream Totem", 20, "Heals your group over time. Lasts 5 minutes.", "Before a dungeon fight.", { note = "Water totem quest at 20" }),
    A("Water totems", "Mana Spring Totem", 26, "Gives your group mana over time.", "Casters and healers."),
    A("Water totems", "Poison Cleansing Totem", 22, "Removes poisons from your group.", "Poison fights."),
    A("Air totems", "Windfury Totem", 32, "Melee hits sometimes hit twice.", "Melee groups.", { note = "Air totem quest at 30" }),
    A("Air totems", "Grounding Totem", 30, "Takes one enemy spell for you.", "A big enemy spell."),
    A("Air totems", "Grace of Air Totem", 42, "More Agility for the group.", "Melee groups."),
    A("Travel", "Ghost Wolf", 20, "Run faster as a wolf.", "To get away or travel."),
    A("Travel", "Water Walking", 28, "Walk on water.", "Crossing a lake."),
    A("Travel", "Astral Recall", 30, "Takes you home, like a hearthstone.", "If your hearthstone is busy."),
    A("Talents", "Stormstrike", 25, "Two weapon hits in a row. Enhancement talent.", "Melee fights.", { talent = true }),
    A("Talents", "Nature's Swiftness", 30, "Your next nature spell is instant. Restoration talent.", "An emergency heal.", { talent = true }),
    A("Talents", "Mana Tide Totem", 25, "Gives your group a lot of mana. Restoration talent.", "When healers run low.", { talent = true }),
  },
  buffs = {
    { name = "Lightning Shield", id = 324, self = true, accept = { "Lightning Shield", "Water Shield" }, short = "Missing: Lightning Shield", desc = "Keep Lightning Shield on you. It hurts enemies that hit you." },
  },
})
-- WoW Forever: Lava Burst, Riptide, Rage of the Farseer, Call of the Elements/Ancestors/Spirits, Totemic Recall.
local P = Core.classes.SHAMAN
if P then
  P.forever = {
    verified = "Community information (wowclassicforever.info, metabot.gg). Check spell tooltips and your trainer in the live game.",
    talentNotes = {
      ["Rage of the Farseer"] = "Forever: Enhancement capstone. Attack speed up by 30% for 25 seconds.",
      ["Riptide"] = "Forever: Restoration capstone. A strong heal plus a heal over time. Chain Heal works 25% better on that friend.",
    },

    abilities = {
      A("Totems", "Call of the Elements", 20, "Puts down up to 4 totems with one button.", "Starting a dungeon fight.", { icon = I .. "Spell_Nature_Cyclone", note = "New on Forever" }),
      A("Totems", "Totemic Recall", 20, "Picks up your totems and gives some mana back.", "Leaving a fight.", { icon = I .. "Spell_Nature_Brilliance", note = "New on Forever" }),
      A("Totems", "Call of the Ancestors", 30, "A second set of totems on one button.", "A group fight.", { icon = I .. "Spell_Nature_Brilliance", note = "New on Forever; check the effect after launch" }),
      A("Totems", "Call of the Spirits", 40, "A third set of totems on one button.", "A group fight.", { icon = I .. "Spell_Nature_Brilliance", note = "New on Forever; check the effect after launch" }),
      A("Healing", "Riptide", 40, "Heals over 15 seconds, and your Chain Heal works better on that friend.", "A friend taking damage.", { icon = I .. "Spell_Nature_Riptide", note = "New on Forever (trained, ranks)" }),
    },
  }
end
do local _, n = ...; if n then n.stage = "data:Class_Shaman" end end

-- WoW Forever additions (3.35.0): sources are Blizzard deep dives, talentsforever.com, wowtbc.gg
do
  local C = _G.AzerothMentor
  local P = C and C.classes and C.classes.SHAMAN
  if P then
    P.forever = P.forever or { verified = "Community information. Check spell tooltips and your trainer in the live game." }
    local F = P.forever
    F.changes = F.changes or {}; F.abilities = F.abilities or {}; F.talentNotes = F.talentNotes or {}
    local seen = {}; for _, a in ipairs(F.abilities) do seen[a.name] = true end
    for _, a in ipairs(P.abilities or {}) do seen[a.name] = true end
    local function A(group, name, level, desc, when, icon, note) if not seen[name] then seen[name] = true; F.abilities[#F.abilities + 1] = { group = group, name = name, level = level, desc = desc, when = when, icon = "Interface\\Icons\\" .. icon, note = note or "New on Forever" } end end
    local function TN(name, text) if not F.talentNotes[name] then F.talentNotes[name] = text end end
    A("Spells", "Fire Nova", 12, "Now a spell, not a totem. 30 yard range, instant, 10 second cooldown. It hits everything near your Fire Totem.", "With Searing Totem out, against a group.", "Spell_Fire_SealOfFire")
    A("Totems", "Totemic Call", 22, "30 second cooldown. It moves your totems close to you.", "After you move to a new spot.", "Spell_Nature_Brilliance")
    TN("Improved Ghost Wolf", "Forever: makes Ghost Wolf faster to cast and usable indoors.")
    TN("Rage of the Farseer", "Forever: new talent. Check the current effect in your talent window.")
  end
end

-- WoW Forever additions (3.35.3): sources are Blizzard deep dives, talentsforever.com, wowtbc.gg
do
  local C = _G.AzerothMentor
  local P = C and C.classes and C.classes.SHAMAN
  if P then
    P.forever = P.forever or { verified = "Community information. Check spell tooltips and your trainer in the live game." }
    local F = P.forever
    F.changes = F.changes or {}; F.abilities = F.abilities or {}; F.talentNotes = F.talentNotes or {}
    local seen = {}; for _, a in ipairs(F.abilities) do seen[a.name] = true end
    for _, a in ipairs(P.abilities or {}) do seen[a.name] = true end
    local function A(group, name, level, desc, when, icon, note) if not seen[name] then seen[name] = true; F.abilities[#F.abilities + 1] = { group = group, name = name, level = level, desc = desc, when = when, icon = "Interface\\Icons\\" .. icon, note = note or "New on Forever" } end end
    local function TN(name, text) if not F.talentNotes[name] then F.talentNotes[name] = text end end
    A("Totems", "Totemic Recall", 20, "Picks up your totems. The trainer cost is 70 silver.", "To get your mana back after a fight.", "Spell_Nature_StoneClawTotem")
  end
end


-- WoW Forever additions (3.35.5): sources are Blizzard deep dives, talentsforever.com, wowtbc.gg
do
  local C = _G.AzerothMentor
  local P = C and C.classes and C.classes.SHAMAN
  if P then
    P.forever = P.forever or { verified = "Community information. Check spell tooltips and your trainer in the live game." }
    local F = P.forever
    F.changes = F.changes or {}; F.abilities = F.abilities or {}; F.talentNotes = F.talentNotes or {}
    local seen = {}; for _, a in ipairs(F.abilities) do seen[a.name] = true end
    for _, a in ipairs(P.abilities or {}) do seen[a.name] = true end
    local function A(group, name, level, desc, when, icon, note) if not seen[name] then seen[name] = true; F.abilities[#F.abilities + 1] = { group = group, name = name, level = level, desc = desc, when = when, icon = "Interface\\Icons\\" .. icon, note = note or "New on Forever" } end end
    local function TN(name, text) if not F.talentNotes[name] then F.talentNotes[name] = text end end
    TN("Call of Thunder", "Forever: +5% crit on Lightning Bolt and Chain Lightning.")
    TN("Lightning Overload", "Forever: 10/20/30% chance.")
  end
end
do local n = select(2, ...); if n and n.Mark then n.Mark("Data/Class_Shaman") end end

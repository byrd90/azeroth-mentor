local ns = AzerothMentor5NS
-- Azeroth Mentor: Shaman module (Classic Era / WoW Forever) by byrd90. v1.63.0
-- Sources: Classic Era talent names, ranks and spell levels (Wowhead Classic, from memory); WoW Forever changes from the
-- pre-launch class pages (wowclassicforever.info, metabot.gg, Oct 2026): Rage of the Farseer, Riptide, Lava Burst,
-- Call of the Elements / Ancestors / Spirits, Totemic Recall, ranked Mana Tide Totem.
-- NOT checked in game: talent grid positions are approximate (talents are matched by NAME at runtime), builds follow common guides.
local Core = _G.AzerothMentor
if not Core or not Core.RegisterClass then return end
local function T(name, row, col, max, req) return { name = name, row = row, col = col, max = max, req = req } end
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
  guide = { name = "Earthcaller Raya (trainer)", icon = I .. "Spell_Nature_BloodLust" },
  castOrder = {
    steps = {
      { spells = { { "Lightning Shield", 324 } }, why = "Keep Lightning Shield on you before the fight." },
      { spells = { { "Flame Shock", 8050 } }, why = "Flame Shock burns the enemy over time while it walks to you." },
      { spells = { { "Lightning Bolt", 403 }, { "Chain Lightning", 421 } }, why = "Your main damage spell." },
      { spells = { { "Earth Shock", 8042 } }, why = "If the enemy starts a spell, interrupt it with Earth Shock." },
      { spells = { { "Healing Wave", 331 } }, why = "After the fight, heal yourself." },
    },
    after = { { spells = { { "Healing Wave", 331 }, { "Lesser Healing Wave", 8004 } }, why = "Heal yourself after the fight." } },
    situational = { { spell = "Earthbind Totem", id = 2484, types = {}, why = "Slows every enemy near it. Good when something chases you." } },
  },
  coach = {
    { spell = "Lightning Shield", when = "noself", tip = "Put Lightning Shield on yourself." },
    { spell = "Flame Shock", when = "nodebuff", tip = "Flame Shock is not on the target." },
    { spell = "Earth Shock", when = "ready", tip = "Earth Shock is ready: stop a spell or finish a runner." },
    { spell = "Healing Wave", when = "lowhealth", tip = "Health low: Healing Wave (step out of the fight first)." },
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
  talents = {
    { name = "Elemental", talents = {
      T("Convection", 0, 1, 5), T("Concussion", 0, 2, 5),
      T("Earth's Grasp", 1, 0, 2), T("Elemental Warding", 1, 1, 3), T("Call of Flame", 1, 2, 3),
      T("Elemental Focus", 2, 1, 1), T("Reverberation", 2, 2, 5),
      T("Call of Thunder", 3, 1, 5), T("Improved Fire Totems", 3, 2, 2),
      T("Eye of the Storm", 4, 1, 3), T("Elemental Devastation", 4, 2, 3), T("Storm Reach", 4, 0, 2),
      T("Elemental Fury", 5, 1, 1), T("Lightning Mastery", 6, 1, 5), T("Elemental Mastery", 7, 1, 1),
    } },
    { name = "Enhancement", talents = {
      T("Ancestral Knowledge", 0, 1, 5), T("Shield Specialization", 0, 2, 5),
      T("Guardian Totems", 1, 0, 2), T("Thundering Strikes", 1, 1, 5), T("Improved Ghost Wolf", 1, 2, 2),
      T("Improved Lightning Shield", 2, 0, 3), T("Enhancing Totems", 2, 1, 2), T("Two-Handed Axes and Maces", 2, 2, 1),
      T("Anticipation", 3, 1, 5), T("Flurry", 3, 2, 5),
      T("Toughness", 4, 0, 5), T("Improved Weapon Totems", 4, 1, 2), T("Elemental Weapons", 4, 2, 3),
      T("Parry", 5, 1, 1), T("Weapon Mastery", 6, 1, 5), T("Stormstrike", 7, 1, 1),
    } },
    { name = "Restoration", talents = {
      T("Improved Healing Wave", 0, 1, 5), T("Tidal Focus", 0, 2, 5),
      T("Improved Reincarnation", 1, 0, 2), T("Ancestral Healing", 1, 1, 3), T("Totemic Focus", 1, 2, 5),
      T("Nature's Guidance", 2, 1, 3), T("Healing Focus", 2, 2, 5),
      T("Totemic Mastery", 3, 0, 1), T("Healing Grace", 3, 1, 3), T("Restorative Totems", 3, 2, 5),
      T("Tidal Mastery", 4, 1, 5), T("Healing Way", 4, 2, 3),
      T("Nature's Swiftness", 5, 1, 1), T("Purification", 6, 1, 5), T("Mana Tide Totem", 7, 1, 1),
    } },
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
    A("Water totems", "Healing Stream Totem", 20, "Heals your group over time.", "Before a dungeon fight.", { note = "Water totem quest at 20" }),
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
  roleTips = {
    HEAL = { "Healing Wave on the tank, Chain Heal for groups.", "Healing Stream and Mana Spring Totem before the pull.", "Mana Tide Totem when healers are low." },
    DPS = { "Flame Shock, then Lightning Bolt. Let the tank pull first.", "Earth Shock stops enemy casters.", "Drop Windfury or Strength of Earth Totem for melee friends." },
  },
  keybinds = {
    { key = "1", spell = "Lightning Bolt / Chain Lightning", id = 403, why = "From the Forever key guide: core ability." },
    { key = "2", spell = "Flame Shock / Earth Shock / Frost Shock", id = 8050, why = "From the Forever key guide: core ability." },
    { key = "3", spell = "Stormstrike / Lava Lash", why = "From the Forever key guide: core ability." },
    { key = "Q", spell = "Ghost Wolf", id = 2645, why = "From the Forever key guide: core ability." },
    { key = "E", spell = "Healing Wave / Chain Heal", id = 331, why = "From the Forever key guide: core ability." },
    { key = "F", spell = "Wind Shear / Earthbind Totem", id = 2484, why = "From the Forever key guide: core ability." },
    { key = "Z", spell = "Call of the Elements", why = "From the Forever key guide: totem." },
    { key = "X", spell = "Totemic Recall / Call", why = "From the Forever key guide: totem." },
    { key = "SHIFT-1", spell = "Astral Shift / Grounding Totem", id = 8177, why = "From the Forever key guide: defensive, a modifier key keeps it away from your fight keys." },
    { key = "5", spell = "Lesser Healing Wave", id = 8004, why = "Quick heal." },
    { key = "R", spell = "Lightning Shield", id = 324, why = "Shield." },
    { key = "T", spell = "Healing Stream Totem", id = 5394, why = "Water totem." },
    { key = "G", spell = "Windfury Weapon", id = 8232, why = "Weapon buff." },
  },
  tips = {
    { title = "Totems", lines = { "Totems last a few minutes. One at a time per element: a new one in the same element replaces the old.", "Drop them at your feet. Pick them up (Totemic Recall on Forever) when you leave.", "Totems have little health. Enemies often hit them. That is fine: it saves you." } },
    { title = "Shocks", lines = { "Earth Shock hurts and interrupts. Flame Shock burns. Frost Shock slows.", "Shocks share a cooldown. Pick the one the fight needs." } },
    { title = "Your class quests", lines = { "At 4, 10, 20 and 30 your trainer sends you for a totem. Go in order: Earth, Fire, Water, Air.", "At 30 buy an Ankh for Reincarnation." } },
    { title = "Weapon buffs", lines = { "Rockbiter early, then Flametongue, Frostbrand or Windfury. They last 5 minutes.", "Renew them before a hard fight. Do not rely on them for a long walk." } },
  },
  goals = {
    { id = "sh_shield", text = "Cast Lightning Shield before a fight", signal = "sh_shield", need = 3, min = 8 },
    { id = "sh_totem", text = "Drop a totem in a fight", signal = "sh_totem", need = 2, min = 4 },
    { id = "sh_shock", text = "Interrupt with Earth Shock", signal = "sh_shock", need = 2, min = 4 },
    { id = "sh_heal", text = "Heal yourself with Healing Wave", signal = "sh_heal", need = 3, min = 1 },
  },
})
-- WoW Forever (pre-launch): Lava Burst, Riptide, Rage of the Farseer, Call of the Elements/Ancestors/Spirits, Totemic Recall.
local P = Core.classes.SHAMAN
if P then
  P.forever = {
    verified = "Community information (wowclassicforever.info, metabot.gg). Check spell tooltips and your trainer in the live game.",
    talentNotes = {
      ["Rage of the Farseer"] = "Forever: Enhancement capstone. Attack speed up by 30% for 25 seconds.",
      ["Riptide"] = "Forever: Restoration capstone. A strong heal plus a heal over time. Chain Heal works 25% better on that friend.",
    },

    changes = {
      ["Mana Tide Totem"] = { note = "Forever: a trained spell with ranks." },
    },
    abilities = {
      A("Totems", "Call of the Elements", 20, "Puts down several totems with one button.", "Starting a dungeon fight.", { icon = I .. "Spell_Nature_Cyclone", note = "New on Forever" }),
      A("Totems", "Totemic Recall", 20, "Picks up your totems and gives some mana back.", "Leaving a fight.", { icon = I .. "Spell_Nature_Brilliance", note = "New on Forever" }),
      A("Totems", "Call of the Ancestors", 30, "Puts down your ancestor totems with one button.", "A group fight.", { icon = I .. "Spell_Nature_Brilliance", note = "New on Forever; check the effect after launch" }),
      A("Totems", "Call of the Spirits", 40, "Puts down your spirit totems with one button.", "A group fight.", { icon = I .. "Spell_Nature_Brilliance", note = "New on Forever; check the effect after launch" }),
      A("Healing", "Riptide", 40, "A strong heal plus a heal over time.", "A friend taking damage.", { icon = I .. "Spell_Nature_Riptide", note = "New on Forever (trained, ranks)" }),
    },
  }
end
-- class macros
local MC = Core.macros
if MC and MC.CLASS then
  MC.CLASS.SHAMAN = { name = "Shaman", list = {
    { name = "AM Heal Mouse", title = "Healing Wave on mouseover", why = "Heals the friend under your mouse, or your target, or you.",
      body = "#showtooltip Healing Wave\n/cast [@mouseover,help,nodead][help,nodead][@player] Healing Wave" },
    { name = "AM Interrupt", title = "Earth Shock on mouseover", why = "Shocks the enemy under your mouse first, then your target. Stops a spell.",
      body = "#showtooltip Earth Shock\n/cast [@mouseover,harm,nodead][] Earth Shock" },
    { name = "AM Shield Bolt", title = "Lightning Shield, then Lightning Bolt", why = "Puts the shield on if it is missing, then casts the bolt.",
      body = "#showtooltip Lightning Bolt\n/cast [nocombat] Lightning Shield\n/cast Lightning Bolt" },
    { name = "AM Wolf", title = "Ghost Wolf toggle", why = "Turn into a wolf to run; press again to change back.",
      body = "#showtooltip Ghost Wolf\n/cast Ghost Wolf" },
  } }
  table.insert(MC.ORDER, "SHAMAN")
end
-- PvP notes (Classic Era and Forever)
if Core.pvp and Core.pvp.CLASS then
  Core.pvp.CLASS.SHAMAN = Core.pvp.CLASS.SHAMAN or {}
  Core.pvp.CLASS.SHAMAN.era = { role = "A flexible fighter: shocks, totems and healing. You interrupt, slow and heal.",
    kit = { { "Earth Shock", "Stops an enemy spell." }, { "Frost Shock", "Slows one enemy." }, { "Earthbind Totem", "Slows every enemy near it." }, { "Grounding Totem", "Takes an enemy spell." }, { "Ghost Wolf", "Run away fast." } },
    stats = { "Stamina is always good.", "Then Intellect for casters and healers, or Strength and Agility for Enhancement.", "This game has no Resilience stat." },
    tips = { "Interrupt healers and casters with Earth Shock.", "Drop Earthbind when a melee enemy chases you.", "Heal between fights so you start each one full." } }
end
do local _, n = ...; if n then n.stage = "data:Class_Shaman" end end

-- WoW Forever additions (3.35.0): sources are Blizzard deep dives, talentsforever.com, wowtbc.gg (pre-launch)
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
    local function CH(name, desc, note) if not F.changes[name] then F.changes[name] = { desc = desc, note = note or "Forever change" } end end
    local function TN(name, text) if not F.talentNotes[name] then F.talentNotes[name] = text end end
    A("Spells", "Fire Nova", 12, "Now a spell, not a totem. 30 yard range, instant, 10 second cooldown. It hits everything near your Fire Totem.", "With Searing Totem out, against a group.", "Spell_Fire_SealOfFire")
    A("Totems", "Totemic Call", 22, "30 second cooldown. It moves your totems close to you.", "After you move to a new spot.", "Spell_Nature_Brilliance")
    CH("Lightning Bolt", "Ranks 4 to 10 cast in 2.5 seconds (Classic: 3 seconds).")
    CH("Chain Lightning", "2.5 second cast, 6 second cooldown. Hits up to 3 targets, each jump 30% weaker.")
    CH("Ghost Wolf", "Still a 3 second cast. Improved Ghost Wolf makes it faster and lets you use it indoors.")
    CH("Searing Totem", "Most lasting totems now last 5 minutes (2 in Classic). Healing Stream Totem and Mana Spring Totem last 1 minute.")
    TN("Totemic Projection", "Forever: new Shaman talent. Check the current effect in your talent window.")
    TN("Improved Ghost Wolf", "Forever: makes Ghost Wolf faster to cast and usable indoors.")
    TN("Rage of the Farseer", "Forever: new talent. Check the current effect in your talent window.")
  end
end

-- WoW Forever additions (3.35.3): sources are Blizzard deep dives, talentsforever.com, wowtbc.gg (pre-launch)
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
    local function CH(name, desc, note) if not F.changes[name] then F.changes[name] = { desc = desc, note = note or "Forever change" } end end
    local function TN(name, text) if not F.talentNotes[name] then F.talentNotes[name] = text end end
    A("Totems", "Totemic Recall", 20, "Picks up your totems. The trainer cost is 70 silver.", "To get your mana back after a fight.", "Spell_Nature_StoneClawTotem")
    CH("Chain Lightning", "Costs more mana than Lightning Bolt (about 225%), hits harder.")
    CH("Fire Nova", "Costs less mana and does less base damage than before the October changes.")
    CH("Grounding Totem", "It is destroyed after it redirects one spell.")
  end
end

-- Removed or replaced by the Nov 2 2026 pre-launch notes (kami-labs.fr summary of the patch notes)
do
  local C = _G.AzerothMentor
  local P = C and C.classes and C.classes.SHAMAN
  if P and P.forever then P.forever.removed = P.forever.removed or {}; for _, n in ipairs({ "Lava Burst" }) do P.forever.removed[n] = true end end
end

-- WoW Forever additions (3.35.5): sources are Blizzard deep dives, talentsforever.com, wowtbc.gg (pre-launch)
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
    local function CH(name, desc, note) if not F.changes[name] then F.changes[name] = { desc = desc, note = note or "Forever change" } end end
    local function TN(name, text) if not F.talentNotes[name] then F.talentNotes[name] = text end end
    CH("Stormstrike", "150% weapon damage and a 6 second cooldown.")
    CH("Riptide", "Only heals over time now. 12 second cooldown. Costs about 40% less mana.")
    TN("Call of Thunder", "Forever: +5% crit on Lightning Bolt and Chain Lightning. It replaced Lava Burst.")
    TN("Lightning Overload", "Forever: 10/20/30% chance.")
  end
end
do local n = select(2, ...); if n and n.Mark then n.Mark("Data/Class_Shaman") end end

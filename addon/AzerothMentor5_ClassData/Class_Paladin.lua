local ns = AzerothMentor5NS
-- Azeroth Mentor: Paladin module (Classic Era / WoW Forever) by byrd90. v1.45.0
-- Sources: Classic Era talent names and ranks (wowsims/classic paladin.json and the Wowhead Classic talent calculator, from memory),
-- WoW Forever changes from Warcraft Tavern "All changes to Paladins" and "Paladin Class Guide" (pre-launch builds).
-- NOT checked in game: talent grid positions are approximate (talents are matched by NAME at runtime), builds follow common guides.
local Core = _G.AzerothMentor
if not Core or not Core.RegisterClass then return end
local function T(name, row, col, max, req) return { name = name, row = row, col = col, max = max, req = req } end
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
  guide = { name = "Lightkeeper Aldren (trainer)", icon = I .. "Spell_Holy_HolyBolt" },
  castOrder = {
    steps = {
      { spells = { { "Seal of Righteousness", 20154 }, { "Seal of Righteousness", 21084 }, { "Seal of Command", 20375 } }, why = "Seal first: your hits add holy damage." },
      { spells = { { "Judgement", 20271 } }, why = "Judge the seal for a big hit." },
      { spells = { { "Exorcism", 879 } }, why = "Undead or demon? Exorcism hits hard." },
      { spells = { { "Holy Light", 635 }, { "Flash of Light", 19750 } }, why = "Hurt? Heal yourself after the fight." },
    },
    after = { { spells = { { "Holy Light", 635 } }, why = "After the fight: Holy Light until your health is full." } },
    situational = { { spell = "Hammer of Justice", id = 853, types = {}, why = "Stuns an enemy for 6 seconds. Use it on a caster or a runner." } },
  },
  coach = {
    { spell = "Blessing of Might", when = "noself", tip = "Put a Blessing on yourself." },
    { spell = "Seal of Righteousness", when = "noself", tip = "Cast a Seal before you fight." },
    { spell = "Judgement", when = "ready", tip = "Judgement is ready: use it on your seal." },
    { spell = "Holy Light", when = "lowhealth", tip = "Health low: heal yourself (or Lay on Hands in danger)." },
    { spell = "Exorcism", when = "ready", tip = "Exorcism is ready (undead and demons)." },
    { spell = "Consecration", when = "always", tip = "Three or more enemies near you: Consecration." },
  },
  manaTip = "Mana low? Seal and Judge, and drink after the fight. Blessing of Wisdom helps.",
  deathTip = "Fight one enemy at a time. Heal after each fight. Use Divine Protection or Lay on Hands before you drop low.",
  runawayTip = "Hammer of Justice stuns one enemy. Divine Shield makes you safe for a moment but you cannot fight.",
  roleText = {
    TANK = { "You are the TANK.", "Righteous Fury ON. Pull, Judge, and keep Holy Shield up. Use Consecration on groups.", "Follow the Skull. Taunt tools are limited, so pick the right target first." },
    HEAL = { "You are the HEALER.", "Holy Light on the tank, Flash of Light in emergencies. Judge for Light and Wisdom.", "Blessings on the group. Drink between fights. Say 'mana' when you need a pause." },
    DPS = { "You do DAMAGE.", "Seal and Judge, then melee. Let the tank hit first.", "Righteous Fury OFF, so you do not steal enemies." },
  },
  tankNote = "Protection Paladins tank with a shield and Holy Shield. They make a lot of threat from Consecration and Righteous Fury.",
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
  talents = {
    { name = "Holy", talents = {
      T("Divine Strength", 0, 1, 5), T("Divine Intellect", 0, 2, 5),
      T("Spiritual Focus", 1, 1, 5), T("Improved Seal of Righteousness", 1, 2, 5),
      T("Healing Light", 2, 0, 3), T("Consecration", 2, 1, 1), T("Improved Lay on Hands", 2, 2, 2),
      T("Unyielding Faith", 3, 0, 2), T("Illumination", 3, 2, 5), T("Improved Blessing of Wisdom", 3, 3, 2),
      T("Divine Favor", 4, 1, 1), T("Lasting Judgement", 4, 2, 3),
      T("Holy Power", 5, 2, 5), T("Holy Shock", 6, 1, 1),
    } },
    { name = "Protection", talents = {
      T("Improved Devotion Aura", 0, 0, 5), T("Redoubt", 0, 1, 5), T("Precision", 0, 2, 3),
      T("Guardian's Favor", 1, 1, 2), T("Toughness", 1, 2, 5), T("Blessing of Kings", 1, 3, 1),
      T("Improved Righteous Fury", 2, 0, 3), T("Shield Specialization", 2, 1, 3), T("Anticipation", 2, 2, 5),
      T("Improved Hammer of Justice", 3, 0, 3), T("Blessing of Sanctuary", 3, 1, 1), T("Improved Concentration Aura", 3, 3, 3),
      T("Reckoning", 4, 1, 5), T("One-Handed Weapon Specialization", 5, 2, 5), T("Holy Shield", 6, 1, 1),
    } },
    { name = "Retribution", talents = {
      T("Improved Blessing of Might", 0, 1, 5), T("Benediction", 0, 2, 5),
      T("Improved Judgement", 1, 0, 2), T("Improved Seal of the Crusader", 1, 1, 3), T("Deflection", 1, 2, 5),
      T("Conviction", 2, 0, 5), T("Seal of Command", 2, 1, 1), T("Pursuit of Justice", 2, 3, 3),
      T("Eye for an Eye", 3, 0, 2), T("Vindication", 3, 1, 3), T("Improved Retribution Aura", 3, 2, 2), T("Two-Handed Weapon Specialization", 3, 3, 3),
      T("Sanctity Aura", 4, 1, 1), T("Vengeance", 4, 2, 5), T("Repentance", 6, 1, 1),
    } },
  },

  abilities = {
    A("Seals", "Seal of Righteousness", 1, "Your melee hits add holy damage for 30 seconds.", "Your default seal when leveling."),
    A("Seals", "Seal of the Crusader", 6, "More attack speed, less damage. Judge it to slow an enemy's escape.", "To catch a runner."),
    A("Seals", "Seal of Command", 20, "Strong extra holy hits. Retribution talent.", "Retribution main seal.", { talent = true }),
    A("Seals", "Seal of Justice", 22, "Chance to stun with hits.", "Against runners."),
    A("Seals", "Seal of Light", 30, "Heals you when you hit.", "Leveling and healing support."),
    A("Seals", "Seal of Wisdom", 38, "Gives mana when you hit.", "Mana saving."),
    A("Attacks", "Judgement", 4, "Uses your seal for a big strike and a debuff on the enemy.", "Every time it is ready."),
    A("Attacks", "Hammer of Justice", 8, "Stuns for 6 seconds.", "A caster or a runner."),
    A("Attacks", "Exorcism", 20, "Holy damage to undead and demons only.", "Undead and demon enemies."),
    A("Attacks", "Holy Wrath", 50, "Hurts all undead and demons near you.", "Undead dungeons."),
    A("Attacks", "Consecration", 20, "Holy ground that damages enemies standing in it. Holy talent.", "Three or more enemies near you.", { talent = true }),
    A("Healing", "Holy Light", 1, "Your main heal. Big, slow, great value.", "Heal yourself after fights; heal the tank."),
    A("Healing", "Flash of Light", 20, "A faster, smaller heal.", "Emergencies."),
    A("Healing", "Lay on Hands", 10, "Heals a friend (or you) for everything you have. Uses all mana. Long cooldown.", "When someone is about to die."),
    A("Healing", "Redemption", 12, "Brings a dead player back (out of combat).", "After a wipe."),
    A("Healing", "Holy Shock", 30, "Instant holy damage or heal. Holy talent.", "Quick heal or damage.", { talent = true }),
    A("Healing", "Cleanse", 42, "Removes poison, disease and magic effects.", "Whenever a friend has a bad effect."),
    A("Healing", "Purify", 8, "Removes poison and disease.", "Before you learn Cleanse."),
    A("Defense", "Divine Protection", 6, "You take no damage for a few seconds. Cannot attack. Causes Forbearance.", "Before a big hit."),
    A("Defense", "Divine Shield", 34, "Immune to everything and cannot attack for a few seconds.", "A real emergency."),
    A("Defense", "Blessing of Protection", 10, "A friend takes no physical damage for 10 seconds but cannot attack.", "Save a friend being hit hard."),
    A("Defense", "Righteous Fury", 10, "Holy threat goes up. Tanks use it.", "Tanking only."),
    A("Defense", "Holy Shield", 30, "Block chance and damage back for a while. Protection talent.", "Always up when tanking.", { talent = true }),
    A("Blessings", "Blessing of Might", 4, "More Attack Power (5 minutes in Classic, 1 hour on Forever).", "Melee fighters."),
    A("Blessings", "Blessing of Wisdom", 14, "More mana regeneration.", "Casters and healers."),
    A("Blessings", "Blessing of Freedom", 18, "Frees a friend from slows and roots.", "When someone is rooted."),
    A("Blessings", "Blessing of Salvation", 26, "Lowers threat.", "On damage dealers in groups."),
    A("Blessings", "Blessing of Kings", 20, "More stats for everyone. Protection talent.", "Always, if you have it.", { talent = true }),
    A("Blessings", "Blessing of Light", 40, "More healing from Flash of Light and Holy Light.", "On the tank."),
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
    { name = "Devotion Aura", id = 465, self = true, accept = { "Devotion Aura", "Retribution Aura", "Concentration Aura", "Sanctity Aura" }, short = "Missing: an Aura", desc = "Keep an Aura on." },
  },
  roleTips = {
    TANK = { "Righteous Fury ON. Holy Shield up. Consecration on groups.", "Judge the main target for threat and for Light/Wisdom.", F and "Seal of Fury's Judgement taunts for a few seconds (read the tooltip for how long): use it to grab a loose enemy." or "You have no taunt. Pick up enemies with your first strike." },
    HEAL = { "Heal the tank first. Judge Light or Wisdom.", "Blessings and Cleanse on the group.", "Lay on Hands is a once-per-fight lifesaver." },
    DPS = { "Righteous Fury OFF. Seal, Judge, then melee.", "Wait a moment for the tank to get threat.", F and "Watch your threat so the tank keeps the enemies." or "Blessing of Salvation is not for you." },
  },
  keybinds = {
    { key = "1", spell = "Holy Strike / Crusader Strike", why = "From the Forever key guide: core ability." },
    { key = "2", spell = "Judgement", id = 20271, why = "From the Forever key guide: core ability." },
    { key = "3", spell = "Consecration", id = 26573, why = "From the Forever key guide: core ability." },
    { key = "Q", spell = "Seal of Fury / Seal of Righteousness / Seal of Command", id = 20154, why = "From the Forever key guide: core ability." },
    { key = "E", spell = "Holy Light / Flash of Light", id = 635, why = "From the Forever key guide: core ability." },
    { key = "F", spell = "Hammer of Justice / Hammer of Wrath", id = 853, why = "From the Forever key guide: core ability." },
    { key = "SHIFT-1", spell = "Divine Shield / Lay on Hands", id = 642, why = "From the Forever key guide: defensive, a modifier key keeps it away from your fight keys." },
    { key = "SHIFT-Q", spell = "Blessing of Freedom / Blessing of Salvation", why = "From the Forever key guide: utility." },
    { key = "Z", spell = "Blessing of Kings / Blessing of Might", id = 19740, why = "From the Forever key guide: blessing." },
    { key = "R", spell = "Holy Shock", id = 20473, why = "Instant." },
    { key = "T", spell = "Righteous Fury", id = 25780, why = "Tanks." },
    { key = "G", spell = "Cleanse / Purify", id = 4987, why = "Remove effects." },
    { key = "C", spell = "Blessing of Protection", id = 1022, why = "Save a friend." },
    { key = "6", spell = "Devotion Aura", id = 465, why = "Aura." },
    { key = "7", spell = "Blessing of Wisdom", id = 19742, why = "Mana." },
  },
  tips = {
    { title = "Seals and Judgement", lines = { "Cast a Seal, hit the enemy, then Judgement uses the seal for a big hit.", F and "Judgement does not use up your seal on Forever, so you keep the seal on." or "Judgement uses up your seal, so cast the seal again.", "Keep your seal on at all times when fighting." } },
    { title = "Blessings", lines = { "A Blessing lasts a few minutes. Blessings from different Paladins stack, same ones do not.", "Might for fighters, Wisdom for casters and healers, Kings for everyone if you have it." } },
    { title = "Healing yourself", lines = { "Holy Light heals you between fights. You do not need much food or bandages.", "Lay on Hands uses all your mana. It is your one real emergency button." } },
    { title = "Your mount", lines = { "At level 40 you get a class quest for the Warhorse. It is free and fast.", "Ask your trainer in a capital about the quest." } },
  },
  goals = {
    { id = "pl_seal", text = "Cast a Seal before a fight", signal = "pl_seal", need = 3, min = 1 },
    { id = "pl_judge", text = "Use Judgement", signal = "pl_judge", need = 3, min = 4 },
    { id = "pl_bless", text = "Bless yourself or a friend", signal = "pl_bless", need = 1, min = 4 },
    { id = "pl_heal", text = "Heal yourself with Holy Light", signal = "pl_heal", need = 3, min = 1 },
  },
})
-- WoW Forever (pre-launch): Holy Strike, Seal of Fury, Judgement does not consume seals, Consecration and Kings baseline at 20.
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

    changes = {
      ["Judgement"] = { desc = "Uses your seal's power for a big strike. It does not use up your seal. Debuffs last 40 seconds.", note = "Forever change" },
      ["Consecration"] = { talent = false, note = "Forever: your trainer teaches it at level 20. It is not a talent here (it hits the first 4 targets hardest)." },
      ["Blessing of Kings"] = { talent = false, note = "Forever: your trainer teaches it at level 20. It is not a talent here." },
      ["Lay on Hands"] = { desc = "Heals a friend for all your health. 20 minute cooldown.", note = "Forever change" },
    },
    abilities = {
      A("Utility", "Revoke", 26, "Brings a dead friend back. Forever's Paladin resurrection.", "After a death, out of a fight.", { icon = I .. "Spell_Holy_Resurrection", note = "New on Forever (guide notes; check in your game)" }),
      A("Healing", "Light's Vigil", 40, "Your next Holy Shock on a friend has no cooldown and heals more. One per party.", "Healers: a big heal.", { icon = I .. "Spell_Holy_SearingLight", note = "New on Forever (reported as a Holy talent and a trained spell; check in your game)" }),
      A("Attacks", "Holy Strike", 6, "A melee strike with holy damage. 12 second cooldown (10 with Improved Holy Strike).", "Use whenever ready.", { icon = I .. "Spell_Holy_HolyBolt", note = "Returns on Forever" }),
      A("Seals", "Seal of Fury", 10, "Small holy damage and a shield from your hits. Its Judgement taunts for a few seconds.", "Tanks: your only taunt.", { icon = I .. "Spell_Holy_SealOfWrath", note = "Returns on Forever" }),
    },
  }
end
-- class macros
local MC = Core.macros
if MC and MC.CLASS then
  MC.CLASS.PALADIN = { name = "Paladin", list = {
    { name = "AM Seal Judge", title = "Seal, then Judgement", why = "Puts your seal on, then uses Judgement. One button for the whole opener. It recasts the seal each time you press it, so it costs mana.",
      body = "#showtooltip Judgement\n/cast Seal of Righteousness\n/cast Judgement" },
    { name = "AM Cleanse", title = "Cleanse the mouseover friend", why = "Uses the friend under your mouse first, then your target, then you.",
      body = "#showtooltip Cleanse\n/cast [@mouseover,help,nodead][help,nodead][@player] Cleanse" },
    { name = "AM Holy Light", title = "Heal the mouseover friend", why = "Heals the friend under your mouse, or your target, or you.",
      body = "#showtooltip Holy Light\n/cast [@mouseover,help,nodead][help,nodead][@player] Holy Light" },
    { name = "AM Bubble", title = "Divine Shield with a warning", why = "Tells the group before you bubble. You cannot attack for a few seconds.",
      body = "#showtooltip Divine Shield\n/p Bubble!\n/cast Divine Shield" },
    { name = "AM Hammer", title = "Hammer of Justice on mouseover", why = "Stuns the enemy under your mouse first, then your target.",
      body = "#showtooltip Hammer of Justice\n/cast [@mouseover,harm,nodead][] Hammer of Justice" },
  } }
  table.insert(MC.ORDER, "PALADIN")
end
do local _, n = ...; if n then n.stage = "data:Class_Paladin" end end

-- WoW Forever additions (3.35.0): sources are Blizzard deep dives, talentsforever.com, wowtbc.gg (pre-launch)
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
    local function CH(name, desc, note) if not F.changes[name] then F.changes[name] = { desc = desc, note = note or "Forever change" } end end
    local function TN(name, text) if not F.talentNotes[name] then F.talentNotes[name] = text end end
    A("Blessings", "Blessing of Kings", nil, "Now taught by your trainer, not a talent. Blessings last 1 hour (Classic: 5 minutes).", "Before you go out.", "Spell_Magic_MageArmor")
    A("Attacks", "Consecration", 20, "Now taught by your trainer, not a talent.", "A group of enemies around you.", "Spell_Holy_InnerFire")
    CH("Judgement", "Does not use up your seal. 10 yard range, 10 second cooldown. Judging Seal of Fury taunts for a few seconds (read the tooltip for how long).")
    TN("Twist of Light", "Forever: Retribution talent.")
  end
end

-- WoW Forever additions (3.35.3): sources are Blizzard deep dives, talentsforever.com, wowtbc.gg (pre-launch)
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
    local function CH(name, desc, note) if not F.changes[name] then F.changes[name] = { desc = desc, note = note or "Forever change" } end end
    local function TN(name, text) if not F.talentNotes[name] then F.talentNotes[name] = text end end
    A("Blessings", "Revoke", 26, "Takes Salvation off a player. Salvation is now a spell that is not a blessing, so one Paladin can give one player Salvation and another a damage blessing. It still lowers threat by 30%.", "When a tank has Salvation by mistake.", "Spell_Holy_PrayerOfHealing")
    CH("Righteous Fury", "Forever: you learn it at level 10 (Classic: level 16). It adds 33% threat (Nov 2 notes).")
    CH("Consecration", "Weaker: each tick does less (October 15 build).")
  end
end

-- Removed or replaced by the Nov 2 2026 pre-launch notes (kami-labs.fr summary of the patch notes)
do
  local C = _G.AzerothMentor
  local P = C and C.classes and C.classes.PALADIN
  if P and P.forever then P.forever.removed = P.forever.removed or {}; for _, n in ipairs({ "Revoke", "Salvation", "Blessing of Salvation", "Mass Salvation", "Blessing of Light", "Improved Seal of Fury", "Twist of Light" }) do P.forever.removed[n] = true end end
end

-- WoW Forever additions (3.35.5): sources are Blizzard deep dives, talentsforever.com, wowtbc.gg (pre-launch)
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
    local function CH(name, desc, note) if not F.changes[name] then F.changes[name] = { desc = desc, note = note or "Forever change" } end end
    local function TN(name, text) if not F.talentNotes[name] then F.talentNotes[name] = text end end
    TN("Oath of Light", "Forever: new Holy talent.")
    TN("Shieldsworn", "Forever: new Protection talent.")
    TN("Stoicism", "Forever: new Protection talent. Shortens stun and charm.")
    TN("Unsealed Wrath", "Forever: Retribution talent that replaced Twist of Light.")
  end
end
do local n = select(2, ...); if n and n.Mark then n.Mark("Data/Class_Paladin") end end

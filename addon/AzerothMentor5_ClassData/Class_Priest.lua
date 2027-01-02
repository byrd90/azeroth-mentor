local ns = AzerothMentor5NS
-- Priest: what the class is, how it fights, its stats and its spells, on WoW Forever. Levels come from Finish.lua (the live spell book), talents and builds from
-- ForeverTalents.lua, stat values from Items/Weights.lua, the press order from NextPress/Data_Forever.lua. 5.0.835: the Classic talent trees, keys and macros are gone.
local Core = _G.AzerothMentor
if not Core or not Core.RegisterClass then return end

Core.RegisterClass("PRIEST", {
  name = "Priest",
  manaTip = "Low mana: finish the fight with your wand (Shoot), then sit and drink. Do not cast heals you do not need.",
  deathTip = "Put Power Word: Shield on before the enemy reaches you, and fight one enemy at a time. Use your wand to finish weak enemies and keep mana for shields and heals.",
  runawayTip = "Psychic Scream makes nearby enemies run away. Shield yourself first, then walk away or use a bandage.",
  -- 1.10.0 kill-order notes (only shown to Priests)
  killOrderNotes = {
    Undead = "Priest: Shackle Undead can hold one Undead enemy. In a group, ask first and pick one the tank isn't hitting.",
    any = "Priest: in a group your job is healing. Hit only when everyone is healthy - and only the Skull.",
  },
  -- 1.9.0 leveling tips (shown only to Priests). Sources: docs/LEVELING_RESEARCH.md (Wowhead/Warcraft Tavern/ForeverDB guides).
  levelTips = {
    "Shadow is the easy way to level alone. Start each fight with Shadow Word: Pain, then Mind Blast.",
    "Finish monsters with your wand (Shoot). It costs no mana, so you drink less.",
    "Cheap wand trick: buy a level 5 wand on the Auction House (about 2 silver). Put Shadow Word: Pain on, then just wand. You save your mana for healing. The talent that adds +25% wand damage makes it even better.",
    "Several monsters at once: dot them all with Shadow Word: Pain, then wand them down one by one.",
    "Put Power Word: Shield on before the monster reaches you. It saves health and food.",
    "Spirit Tap (talent): after a kill your mana comes back fast. Fight again soon after a kill.",
    "Hurt after a fight? A heal costs mana; eating is free. Eat and drink together.",
  },
  hasTank = false,
  -- 1.7.1: Priest goals. No "Tanky" goal: Priests have no real tank build (the old slot only pointed at Leveling).
  talentGoals = {
    { key = "HEAL", label = "Healing", desc = "Keep your group alive in dungeons." },
    { key = "DPS", label = "Damage (Shadow)", desc = "Shadow spells hurt enemies over time." },
    { key = "SOLO", label = "Leveling / Solo", desc = "Easiest, safest way to level alone: Spirit Tap and your wand." },
  },
  defaultGoal = "SOLO",
  -- Practice-dummy coach priority (first match wins; only spells you know are suggested).
  -- 1.8.0 Target coach: what to press on a normal enemy (only spells you know are shown; first known spell in a step wins)
  castOrder = {
    steps = {
      { spells = { { "Power Word: Shield", 17 } }, why = "Shield first: hits won't stop your spells." },
      { spells = { { "Shadow Word: Pain", 589 }, { "Smite", 585 } }, why = "Pain hurts it over time while you cast more." },
      { spells = { { "Mind Blast", 8092 }, { "Smite", 585 } }, why = "A big hit from far away." },
      { spells = { { "Shoot", 5019 } }, why = "Finish it with your wand. It's free, so your mana comes back." },
      { spells = { { "Renew", 139 }, { "Lesser Heal", 2050 } }, why = "Hurt? Heal yourself." },
    },
    situational = {
      { spell = "Shackle Undead", id = 9484, types = { Undead = true }, why = "Two Undead? Shackle one so it can't move, fight the other." },
      { spell = "Psychic Scream", id = 8122, notTypes = { Undead = true, Mechanical = true }, why = "Too many enemies close? Scream makes them run away for a bit." },
    },
    afterText = "After the fight: sit and drink to get mana back.",
  },
  roleText = {
    HEAL = { "You are the HEALER.", "Renew on the tank before pulls; Shield on spikes; Heal/Greater Heal early.", "Fade if an enemy turns to you. Say 'oom' when out of mana." },
    DPS = { "You do DAMAGE (Shadow).", "Shadow Word: Pain + Mind Flay on the tank's target. Don't pull first.", "Fade if it turns on you. Help heal with Renew if the healer is in trouble." },
  },
  overview = {
    "Priests heal better than anyone and turn into strong Shadow casters with talents.",
    "You wear cloth, so you are fragile. Shield yourself, stay at range, and let your wand do the work between spells.",
    "Three talent trees: Discipline (mana, shields, wands), Holy (healing), Shadow (damage and leveling).",
    "Core idea while leveling: cast a few spells, then finish enemies with your wand so your mana regenerates.",
  },
  statsCare = { Intellect = true, Spirit = true, Stamina = true },
  statNotes = {
    Spirit = "Priests love Spirit: it refills your mana between fights. With Spirit Tap and wanding it is your best leveling stat.",
    Intellect = "Bigger mana pool = more heals/spells before drinking. Also more spell crit.",
    Stamina = "Health. Very valuable while leveling and soloing; Power Word: Fortitude adds lots of it.",
  },
  statPriority = {
    "Leveling: a better wand, then Spell power, Spirit, Intellect and Stamina.",
    "Healing: Mana per 5, Intellect and Spirit keep you casting; then +Healing and Crit.",
    "Shadow at 60: Hit, Crit, Spell power, Haste. Intellect is small.",
    "Cloth only. Strength and Agility do nothing for you.",
  },
  abilities = {
    -- group, name, id (rank 1), level learned, desc, when
    { group = "Healing", name = "Lesser Heal", id = 2050, level = 1, desc = "A small, slow heal.", when = "Only at low levels. Replace with Heal at 16." },
    { group = "Healing", name = "Renew", id = 139, level = 8, desc = "Heals a little every 3 seconds for 15 seconds. Instant cast.", when = "On the tank before a pull, or on yourself while you wand." },
    { group = "Healing", name = "Heal", id = 2054, level = 16, desc = "Medium heal, slow cast, good mana value.", when = "Your main efficient heal. Use low ranks (downrank) for small damage." },
    { group = "Healing", name = "Flash Heal", id = 2061, level = 20, desc = "Fast 1.5 second heal that costs a lot of mana.", when = "Emergencies only - someone is about to die." },
    { group = "Healing", name = "Greater Heal", id = 2060, level = 40, desc = "Huge, slow heal. Best healing per mana.", when = "Start it early on the tank when big damage is coming. Downrank to save mana." },
    { group = "Healing", name = "Prayer of Healing", id = 596, level = 30, desc = "Heals the party of your target.", when = "When 3+ party members are hurt (e.g. area damage)." },
    { group = "Healing", name = "Power Word: Shield", id = 17, level = 6, desc = "Absorbs damage. Leaves Weakened Soul: that target can't be shielded again for 15 sec.", when = "Before you get hit when soloing; on the tank for spikes. Shielded casters aren't slowed while casting." },
    { group = "Healing", name = "Resurrection", id = 2006, level = 10, desc = "Brings a dead player back to life (out of combat).", when = "After a wipe or death. Cast on the healer/tank first." },
    { group = "Damage", name = "Smite", id = 585, level = 1, desc = "Holy damage spell.", when = "Early levels. Later, Mind Blast + wand is better for mana." },
    { group = "Damage", name = "Shadow Word: Pain", id = 589, level = 4, desc = "Shadow damage over 18 seconds. Instant cast.", when = "On almost every enemy you fight solo." },
    { group = "Damage", name = "Mind Blast", id = 8092, level = 10, desc = "Big shadow hit with an 8 second cooldown.", when = "Opener to pull an enemy, then again when ready." },
    { group = "Damage", name = "Holy Fire", id = 14914, level = 20, desc = "Holy damage + burn over time. Slow cast.", when = "A strong opener for Holy priests from range." },
    { group = "Damage", name = "Mana Burn", id = 8129, level = 24, desc = "Burns the target's mana and damages them.", when = "Against mana-using enemies, mostly in PvP." },
    { group = "Damage", name = "Shoot", id = 5019, level = 1, desc = "Auto-shoots your equipped wand (needs a wand in the ranged slot). Costs no mana.", when = "Finish every fight with it. Wanding lets your mana regenerate (five-second rule). Buy/craft the best wand you can." },
    { group = "Damage", name = "Mind Flay", id = 15407, level = 20, talent = true, desc = "Channeled shadow damage that slows the target.", when = "Shadow talent. Main filler spell between Mind Blasts." },
    { group = "Damage", name = "Holy Nova", id = 15237, level = 20, talent = true, desc = "Damages enemies near you and heals your party. Causes no threat.", when = "Holy talent. Mostly for fighting many enemies at once." },
    { group = "Utility", name = "Fade", id = 586, level = 8, desc = "Lowers your threat for 10 seconds.", when = "When an enemy turns from the tank to you in a group. Does nothing solo." },
    { group = "Utility", name = "Psychic Scream", id = 8122, level = 14, desc = "Fears nearby enemies for up to 8 seconds. 30 sec cooldown.", when = "Emergencies when several enemies hit you. Careful in dungeons - feared enemies can pull more!" },
    { group = "Utility", name = "Cure Disease", id = 528, level = 14, desc = "Removes one disease.", when = "When you or a friend has a disease debuff." },
    { group = "Utility", name = "Abolish Disease", id = 552, level = 32, desc = "Removes a disease and keeps removing diseases for 20 sec.", when = "Replaces Cure Disease once learned." },
    { group = "Utility", name = "Dispel Magic", id = 527, level = 18, desc = "Removes harmful magic from friends, or a buff from an enemy.", when = "On friends with magic debuffs (sleeps, fears, slows)." },
    { group = "Utility", name = "Shackle Undead", id = 9484, level = 20, desc = "Holds one undead enemy in place. Breaks on damage.", when = "Crowd control on undead in dungeons (Scarlet Monastery, Stratholme)." },
    { group = "Utility", name = "Mind Soothe", id = 453, level = 20, desc = "Lowers how far away a humanoid notices you.", when = "Sneak past humanoids." },
    { group = "Utility", name = "Mind Vision", id = 2096, level = 22, desc = "See through the target's eyes.", when = "Scouting. Fun, rarely needed." },
    { group = "Utility", name = "Mind Control", id = 605, level = 30, desc = "Control a humanoid enemy. You can't move while channeling.", when = "Advanced: use enemies' abilities, or walk them off ledges in PvP." },
    { group = "Utility", name = "Levitate", id = 1706, level = 34, desc = "Float and walk on water. Needs a Light Feather.", when = "Crossing water or slowing falls." },
    { group = "Buffs", name = "Power Word: Fortitude", id = 1243, level = 1, desc = "Raises Stamina (health) for an hour.", when = "On yourself and every party member, always." },
    { group = "Buffs", name = "Inner Fire", id = 588, level = 12, desc = "Raises your armor. Charges are used up when hit.", when = "Keep it on yourself at all times." },
    { group = "Buffs", name = "Shadow Protection", id = 976, level = 30, desc = "Raises Shadow resistance.", when = "Against shadow-casting enemies or bosses." },
    { group = "Buffs", name = "Divine Spirit", id = 14752, level = 30, desc = "Raises Spirit (mana regen) for an hour.", when = "Casters and healers. Your trainer teaches it." },
    { group = "Talent spells", name = "Inner Focus", id = 14751, level = 20, talent = true, desc = "Your next spell is free and has +25% crit.", when = "Before a big Greater Heal or Mind Blast." },
    { group = "Talent spells", name = "Power Infusion", id = 10060, level = 40, talent = true, desc = "Gives a friend +20% spell damage/healing and cheaper spells.", when = "On a caster during a boss." },
    { group = "Talent spells", name = "Lightwell", id = 724, level = 40, desc = "Places a well others can click for healing.", when = "Drop it before a boss. Your trainer teaches it." },
    { group = "Talent spells", name = "Silence", id = 15487, level = 30, talent = true, desc = "Silences the target for 5 seconds.", when = "Interrupt enemy casters." },
    { group = "Talent spells", name = "Vampiric Embrace", id = 15286, level = 25, talent = true, desc = "Your shadow damage heals your party.", when = "Shadow talent. On every enemy in groups." },
    { group = "Talent spells", name = "Shadowform", id = 15473, level = 40, talent = true, desc = "Stronger Shadow spells for less mana. No Holy spells.", when = "Shadow talent. Stay in it while fighting." },
    -- Race-only priest spells (Classic Era: trained by race).
    { group = "Racial priest spells", name = "Desperate Prayer", id = 13908, level = 10, races = { "Dwarf" }, desc = "Instant self-heal, no mana. 10 min cooldown.", when = "Emergency when you are about to die." },
    { group = "Racial priest spells", name = "Feedback", id = 13896, level = 20, races = { "Human" }, desc = "Burns attackers' mana when they cast magic at you.", when = "Vs casters / PvP." },
    { group = "Utility", name = "Fear Ward", id = 6346, level = 20, desc = "Makes a friend immune to the next fear.", when = "On the tank before fearing bosses." },
    { group = "Racial priest spells", name = "Elune's Grace", id = 2651, level = 20, races = { "NightElf" }, desc = "Raises dodge vs ranged attacks.", when = "Vs ranged enemies." },
    { group = "Racial priest spells", name = "Starshards", id = 10797, level = 10, races = { "NightElf" }, desc = "Arcane damage over 6 seconds (channeled).", when = "Extra damage while leveling." },
    { group = "Racial priest spells", name = "Shadowguard", id = 18137, level = 20, races = { "Troll" }, desc = "Shadow damage to enemies that hit you.", when = "Keep up while soloing." },
    { group = "Racial priest spells", name = "Hex of Weakness", id = 9035, level = 10, races = { "Troll" }, desc = "Lowers the enemy's damage and healing.", when = "On tough enemies." },
    { group = "Racial priest spells", name = "Touch of Weakness", id = 2652, level = 10, races = { "Scourge" }, desc = "Your next attacker takes shadow damage and is weakened.", when = "Keep up while soloing." },
    { group = "Damage", name = "Devouring Plague", id = 2944, level = 20, desc = "Shadow damage over time that heals you.", when = "On tough enemies (long cooldown)." },
  },
  -- self = check on you, party = check on party members. accept = buff names that count (group versions).
  buffs = {
    { name = "Power Word: Fortitude", id = 1243, self = true, party = true, accept = { "Power Word: Fortitude", "Prayer of Fortitude" }, short = "Missing: Fortitude", desc = "+Stamina for an hour. Keep it on everyone." },
    { name = "Inner Fire", id = 588, self = true, short = "Missing: Inner Fire", desc = "+Armor. Recast when it runs out." },
    { name = "Shadow Protection", id = 976, self = true, party = true, toggle = "shadowProt", accept = { "Shadow Protection", "Prayer of Shadow Protection" }, short = "Shadow Protection?", desc = "Only needed vs shadow damage. Turn on in Reminders when you need it." },
    { name = "Divine Spirit", id = 14752, self = true, party = true, accept = { "Divine Spirit", "Prayer of Spirit" }, short = "Missing: Divine Spirit", desc = "+Spirit. Only if you took the talent." },
  },
})

-- =====================================================================================================
-- WoW FOREVER Priest data (1.2.0) - BEST AVAILABLE BEFORE LAUNCH (Forever launches Nov 4, 2026).
-- Source: wowforeverhelper.com "Priest spells & talents: Forever vs Classic" (datamined from the Forever client,
--   pre-launch build 1.60.1.70532), cross-checked with gamer-guides.com Forever class changes.
-- Things we could NOT verify are marked note = "unverified". Talents are read live from the client with C_Traits
-- and matched by NAME, so wrong ranks or positions here can never break the planner: it only uses names.
-- =====================================================================================================
local P = Core.classes.PRIEST
if P then
  P.forever = {
    verified = "Game client data (build 1.60.1.70532). Check spell tooltips and your trainer in the live game.",
    -- Talent names per tree and tier as they appear in the Forever client (47 total). Max ranks are filled live.
    talents = {
      { name = "Discipline", t = { { 1, "Unbreakable Will" }, { 1, "Wand Specialization" }, { 2, "Silent Resolve" }, { 2, "Improved Power Word: Fortitude" }, { 2, "Improved Power Word: Shield" }, { 2, "Martyrdom" },
        { 3, "Inner Focus" }, { 3, "Meditation" }, { 4, "Improved Inner Fire" }, { 4, "Mental Agility" }, { 4, "Improved Mana Burn" }, { 5, "Mental Strength" }, { 5, "Divine Spirit" }, { 6, "Force of Will" }, { 7, "Power Infusion" } } },
      { name = "Holy", t = { { 1, "Twilight Focus" }, { 1, "Improved Renew" }, { 1, "Holy Specialization" }, { 2, "Spell Warding" }, { 2, "Divine Fury" }, { 3, "Holy Nova" }, { 3, "Blessed Recovery" }, { 3, "Inspiration" },
        { 4, "Holy Reach" }, { 4, "Improved Healing" }, { 4, "Searing Light" }, { 5, "Talent 413" }, { 5, "Spirit of Redemption" }, { 5, "Spiritual Guidance" }, { 6, "Spiritual Healing" }, { 7, "Lightwell" } } },
      { name = "Shadow", t = { { 1, "Spirit Tap" }, { 1, "Blackout" }, { 2, "Shadow Affinity" }, { 2, "Improved Shadow Word: Pain" }, { 2, "Shadow Focus" }, { 3, "Improved Psychic Scream" }, { 3, "Improved Mind Blast" }, { 3, "Mind Flay" },
        { 4, "Improved Fade" }, { 4, "Shadow Reach" }, { 4, "Shadow Weaving" }, { 5, "Silence" }, { 5, "Vampiric Embrace" }, { 5, "Improved Vampiric Embrace" }, { 6, "Darkness" }, { 7, "Shadowform" } } },
    },
    talentNotes = {
      ["Twilight Focus"] = "Chance to avoid cast interruption from damage.",
      ["Wand Specialization"] = "Forever: +25% wand damage (changed).",
      ["Meditation"] = "Forever: 50% of mana regen continues while casting (changed).",
      ["Spirit Tap"] = "Forever text changed; still boosts Spirit after kills.",
    },
    -- Builds = priority lists by NAME (want = ranks we aim for; capped to the live max rank).

    -- Ability changes on Forever (merged over the Classic list by name). races = false removes the race lock in the
    -- display but adds a note, because whether racial spells are still race-only is unverified.
    abilities = {
      { group = "Damage", name = "Devouring Plague", level = 20, icon = "Interface\\Icons\\Spell_Shadow_BlackPlague", desc = "Disease: shadow damage over 24 sec that heals you.", when = "On tough enemies. Every Forever Priest learns it.", note = "New for all Priests on Forever" },
      { group = "Damage", name = "Shadow Word: Death", level = 32, icon = "Interface\\Icons\\Spell_Shadow_DemonicFortitude", desc = "Shadow hit. If it doesn't kill, you take damage back.", when = "To finish a low-health enemy.", note = "New on Forever" },
      { group = "Damage", name = "Chastise", races = { "Dwarf" }, level = 20, icon = "Interface\\Icons\\Spell_Holy_Chastise", desc = "Holy damage and a short root. Humanoids only.", when = "Stop a humanoid that runs or chases you.", note = "New on Forever" },
      { group = "Healing", name = "Divine Grace", races = { "Human" }, level = 10, icon = "Interface\\Icons\\Spell_Holy_HolyGuidance", desc = "Instant heal on an ally below 50% health; removes Weakened Soul. Not on yourself.", when = "Save a friend in trouble, then shield them again.", note = "New on Forever" },
      { group = "Healing", name = "Contingency Plan", races = { "Gnome" }, level = 20, icon = "Interface\\Icons\\Spell_Holy_PowerWordShield", desc = "A ward on an ally: when they drop below 35% health they get a shield.", when = "On the tank before a big pull.", note = "New on Forever" },
      { group = "Healing", name = "Penance", level = 30, icon = "Interface\\Icons\\Spell_Holy_Penance", desc = "Volley of holy light: damages an enemy or heals an ally every second.", when = "Strong heal or damage burst.", note = "Listed at level 30; may be a Discipline talent (unverified)" },
      { group = "Healing", name = "Prayer of Mending", level = 40, icon = "Interface\\Icons\\Spell_Holy_PrayerOfMendingtga", desc = "Heals the target when they take damage, then jumps to another ally.", when = "On the tank before the fight.", note = "Listed at level 40; may be a Holy talent (unverified)" },
      { group = "Utility", name = "Confounding Flash", races = { "Gnome" }, level = 10, icon = "Interface\\Icons\\Spell_Holy_SearingLight", desc = "Confuses nearby enemies for 3 sec. Damage breaks it.", when = "Escape when two enemies are on you.", note = "New on Forever" },
      { group = "Utility", name = "Dark Sacrifice", races = { "Scourge" }, level = 20, icon = "Interface\\Icons\\Spell_Shadow_LifeDrain", desc = "Turns some of your health into mana over 15 sec.", when = "Low mana but full health, out of danger.", note = "New on Forever" },
    },
    -- Classic race-gated spells that appear in the Forever Priest list. Race lock on Forever is unverified.
    racialNote = "Appears in the Forever Priest spell list; may no longer be race-only (unverified).",
    coach = {
      { spell = "Power Word: Shield", when = "noself", check = "Weakened Soul", tip = "Shield first so hits don't slow your casts." },
      { spell = "Shadow Word: Pain", when = "nodebuff", tip = "Shadow Word: Pain is missing on the target." },
      { spell = "Devouring Plague", when = "nodebuff", tip = "Devouring Plague heals you while it hurts them." },
      { spell = "Shoot", when = "lowmana", tip = "Wand while your mana comes back." },
      { spell = "Mind Blast", when = "ready", tip = "Mind Blast is ready - big hit." },
      { spell = "Mind Flay", when = "always", tip = "Filler: channel Mind Flay." },
      { spell = "Smite", when = "always", tip = "Filler: Smite (or wand to save mana)." },
      { spell = "Shoot", when = "always", tip = "Wand it down." },
    },
    fortDesc = "+Stamina for 1 hour. Keep it on everyone.",
  }
end

-- 1.6.4: the Priest module opens nothing at login; it adds one step to the Core's Window Tour.
if Core.AddTourStep then
  Core:AddTourStep({ key = "class_priest", order = 60, class = "PRIEST", icon = "Interface\\Icons\\Spell_Holy_PowerWordShield",
    title = "Your Priest pages",
    text = "Here you plan your Priest talents and learn your spells.\nFind them under My Character: Talents and Abilities.",
    open = function() if Core.ui then Core.ui:Show("talents") end end,
    close = function() if Core.ui and Core.ui.frame then Core.ui.frame:Hide() end end })
end
do local _, n = ...; if n then n.stage = "data:Class_Priest" end end

-- WoW Forever additions (3.35.0): sources are Blizzard deep dives, talentsforever.com, wowtbc.gg
do
  local C = _G.AzerothMentor
  local P = C and C.classes and C.classes.PRIEST
  if P then
    P.forever = P.forever or { verified = "Community information. Check spell tooltips and your trainer in the live game." }
    local F = P.forever
    F.changes = F.changes or {}; F.abilities = F.abilities or {}; F.talentNotes = F.talentNotes or {}
    local seen = {}; for _, a in ipairs(F.abilities) do seen[a.name] = true end
    for _, a in ipairs(P.abilities or {}) do seen[a.name] = true end
    local function A(group, name, level, desc, when, icon, note) if not seen[name] then seen[name] = true; F.abilities[#F.abilities + 1] = { group = group, name = name, level = level, desc = desc, when = when, icon = "Interface\\Icons\\" .. icon, note = note or "New on Forever" } end end
    local function TN(name, text) if not F.talentNotes[name] then F.talentNotes[name] = text end end
    A("Healing", "Penance", 30, "A Discipline channel. It hurts an enemy or heals a friend, ticking every second for 2 seconds. 12 second cooldown. Ranks 2 to 4 come at 40, 50 and 60.", "A burst of healing or damage.", "Spell_Holy_Penance")
    A("Healing", "Prayer of Mending", 40, "Instant, 10 second cooldown. It heals when the target is hit or healed, then jumps up to 5 times. Ranks at 50 and 60.", "Put it on the tank before a pull.", "Spell_Holy_PrayerOfMendingtga")
    A("Shadow", "Shadow Word: Death", 32, "Shadow damage, 18 second cooldown. If the target survives, you take 30% of your max health. Ranks at 40, 48 and 56.", "To finish an enemy that is almost dead. Never on a healthy one.", "Spell_Shadow_DemonicFortitude")
    TN("Devouring Plague", "Forever: new talent. Check the current effect in your talent window.")
    TN("Litany of Light", "Forever: new Holy talent. Check the current effect in your talent window.")
  end
end

-- WoW Forever additions (3.35.3): sources are Blizzard deep dives, talentsforever.com, wowtbc.gg
do
  local C = _G.AzerothMentor
  local P = C and C.classes and C.classes.PRIEST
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
  local P = C and C.classes and C.classes.PRIEST
  if P then
    P.forever = P.forever or { verified = "Community information. Check spell tooltips and your trainer in the live game." }
    local F = P.forever
    F.changes = F.changes or {}; F.abilities = F.abilities or {}; F.talentNotes = F.talentNotes or {}
    local seen = {}; for _, a in ipairs(F.abilities) do seen[a.name] = true end
    for _, a in ipairs(P.abilities or {}) do seen[a.name] = true end
    local function A(group, name, level, desc, when, icon, note) if not seen[name] then seen[name] = true; F.abilities[#F.abilities + 1] = { group = group, name = name, level = level, desc = desc, when = when, icon = "Interface\\Icons\\" .. icon, note = note or "New on Forever" } end end
    local function TN(name, text) if not F.talentNotes[name] then F.talentNotes[name] = text end end
    TN("Holy Binding", "Forever: replaces Binding Heal. Flash Heal on another player also heals you for 50%, with no threat.")
  end
end
do local n = select(2, ...); if n and n.Mark then n.Mark("Data/Class_Priest") end end

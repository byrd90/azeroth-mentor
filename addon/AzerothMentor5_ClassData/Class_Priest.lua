local ns = AzerothMentor5NS
-- Azeroth Mentor: Priest module (Classic Era 1.15 / Classic Forever data) by byrd90. v1.5.0
-- Sources:
--   * Talent names, ranks, row/column positions, prerequisites and rank-1 talent spell IDs:
--     wowsims/classic  ui/core/talents/trees/priest.json  (github.com/wowsims/classic), cross-checked with
--     Wowhead Classic talent calculator  https://www.wowhead.com/classic/talent-calc/priest
--   * Ability learn levels / rank-1 spell IDs: Wowhead Classic spell pages (https://www.wowhead.com/classic/spell=<id>)
--     and the Classic priest trainer lists. IDs are only used for icons/IsSpellKnown; "known" is ALSO checked by
--     spell NAME in your spellbook at runtime, so a wrong/changed ID can never break detection.
--   * Builds/advice: common Classic Era leveling & healing guides (Wowhead Classic priest leveling/healer guides,
--     Icy Veins Classic priest guides). Point orders are validated by the test harness (tier + prereq rules).
-- Talents are matched by NAME at runtime (GetTalentInfo), so client index order differences don't matter.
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
  guide = { name = "Priestess Anetta (trainer)", icon = "Interface\\Icons\\Spell_Holy_PowerWordShield" },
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
  coach = {
    { spell = "Power Word: Shield", when = "noself", check = "Weakened Soul", tip = "Shield first so pushback doesn't slow your casts." },
    { spell = "Shadow Word: Pain", when = "nodebuff", tip = "Shadow Word: Pain is missing on the target." },
    { spell = "Shoot", when = "lowmana", tip = "Wand while you regen mana (five-second rule)." },
    { spell = "Mind Blast", when = "ready", tip = "Mind Blast is ready - big hit." },
    { spell = "Mind Flay", when = "always", tip = "Filler: channel Mind Flay." },
    { spell = "Smite", when = "always", tip = "Filler: Smite (or wand to save mana)." },
    { spell = "Shoot", when = "always", tip = "Wand it down." },
  },
  roleText = {
    HEAL = { "You are the HEALER.", "Renew on the tank before pulls; Shield on spikes; Heal/Greater Heal early.", "Fade if an enemy turns to you. Say 'oom' when out of mana." },
    DPS = { "You do DAMAGE (Shadow).", "Shadow Word: Pain + Mind Flay on the tank's target. Don't pull first.", "Fade if it turns on you. Help heal with Renew if the healer is in trouble." },
  },
  tankNote = "Priests have no tank role in Classic. 'Tanky' here means the hardest-to-kill solo build: Power Word: Shield, Spirit Tap and a wand.",
  overview = {
    "Priests are the best healers in Classic and turn into strong Shadow casters with talents.",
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
    "Leveling: Spirit, Stamina, Intellect - and a better wand (ranged slot) is the biggest upgrade of all.",
    "Healing in dungeons: +Healing, Intellect, Spirit, Stamina. 'Mana per 5 sec' (mp5) is great because it works while casting.",
    "Shadow: +Shadow/Spell Damage, Intellect, Stamina, Spirit.",
    "Cloth only. Ignore Strength and Agility gear.",
  },
  talents = {
    { name = "Discipline", talents = {
      { name = "Unbreakable Will", row = 0, col = 1, max = 5, spell = 14522 },
      { name = "Wand Specialization", row = 0, col = 2, max = 5, spell = 14524 },
      { name = "Silent Resolve", row = 1, col = 0, max = 5, spell = 14523 },
      { name = "Improved Power Word: Fortitude", row = 1, col = 1, max = 2, spell = 14749 },
      { name = "Improved Power Word: Shield", row = 1, col = 2, max = 3, spell = 14748 },
      { name = "Martyrdom", row = 1, col = 3, max = 2, spell = 14531 },
      { name = "Inner Focus", row = 2, col = 1, max = 1, spell = 14751 },
      { name = "Meditation", row = 2, col = 2, max = 3, spell = 14521 },
      { name = "Improved Inner Fire", row = 3, col = 0, max = 3, spell = 14747 },
      { name = "Mental Agility", row = 3, col = 1, max = 5, spell = 14520 },
      { name = "Improved Mana Burn", row = 3, col = 3, max = 2, spell = 14750 },
      { name = "Mental Strength", row = 4, col = 1, max = 5, spell = 18551 },
      { name = "Divine Spirit", row = 4, col = 2, max = 1, spell = 14752, req = { 2, 2 } },
      { name = "Force of Will", row = 5, col = 2, max = 5, spell = 18544 },
      { name = "Power Infusion", row = 6, col = 1, max = 1, spell = 10060, req = { 4, 1 } },
    } },
    { name = "Holy", talents = {
      { name = "Healing Focus", row = 0, col = 0, max = 2, spell = 14913 },
      { name = "Improved Renew", row = 0, col = 1, max = 3, spell = 14908 },
      { name = "Holy Specialization", row = 0, col = 2, max = 5, spell = 14889 },
      { name = "Spell Warding", row = 1, col = 1, max = 5, spell = 27900 },
      { name = "Divine Fury", row = 1, col = 2, max = 5, spell = 18530 },
      { name = "Holy Nova", row = 2, col = 0, max = 1, spell = 15237 },
      { name = "Blessed Recovery", row = 2, col = 1, max = 3, spell = 27811 },
      { name = "Inspiration", row = 2, col = 3, max = 3, spell = 14892 },
      { name = "Holy Reach", row = 3, col = 0, max = 2, spell = 27789 },
      { name = "Improved Healing", row = 3, col = 1, max = 3, spell = 14912 },
      { name = "Searing Light", row = 3, col = 2, max = 2, spell = 14909, req = { 1, 2 } },
      { name = "Improved Prayer of Healing", row = 4, col = 0, max = 2, spell = 14911 },
      { name = "Spirit of Redemption", row = 4, col = 1, max = 1, spell = 20711 },
      { name = "Spiritual Guidance", row = 4, col = 2, max = 5, spell = 14901 },
      { name = "Spiritual Healing", row = 5, col = 2, max = 5, spell = 14898 },
      { name = "Lightwell", row = 6, col = 1, max = 1, spell = 724, req = { 4, 1 } },
    } },
    { name = "Shadow", talents = {
      { name = "Spirit Tap", row = 0, col = 1, max = 5, spell = 15270 },
      { name = "Blackout", row = 0, col = 2, max = 5, spell = 15268 },
      { name = "Shadow Affinity", row = 1, col = 0, max = 3, spell = 15318 },
      { name = "Improved Shadow Word: Pain", row = 1, col = 1, max = 2, spell = 15275 },
      { name = "Shadow Focus", row = 1, col = 2, max = 5, spell = 15260 },
      { name = "Improved Psychic Scream", row = 2, col = 0, max = 2, spell = 15392 },
      { name = "Improved Mind Blast", row = 2, col = 1, max = 5, spell = 15273 },
      { name = "Mind Flay", row = 2, col = 2, max = 1, spell = 15407 },
      { name = "Improved Fade", row = 3, col = 1, max = 2, spell = 15274 },
      { name = "Shadow Reach", row = 3, col = 2, max = 3, spell = 17322 },
      { name = "Shadow Weaving", row = 3, col = 3, max = 5, spell = 15257 },
      { name = "Silence", row = 4, col = 0, max = 1, spell = 15487, req = { 2, 0 } },
      { name = "Vampiric Embrace", row = 4, col = 1, max = 1, spell = 15286 },
      { name = "Improved Vampiric Embrace", row = 4, col = 2, max = 2, spell = 27839, req = { 4, 1 } },
      { name = "Darkness", row = 5, col = 2, max = 5, spell = 15259 },
      { name = "Shadowform", row = 6, col = 1, max = 1, spell = 15473, req = { 4, 1 } },
    } },
  },
  abilities = {
    -- group, name, id (rank 1), level learned, desc, when
    { group = "Healing", name = "Lesser Heal", id = 2050, level = 1, desc = "A small, slow heal.", when = "Only at low levels. Replace with Heal at 16." },
    { group = "Healing", name = "Renew", id = 139, level = 8, desc = "Heals a little every 3 seconds for 15 seconds. Instant cast.", when = "On the tank before a pull, or on yourself while you wand." },
    { group = "Healing", name = "Heal", id = 2054, level = 16, desc = "Medium heal, slow cast, good mana value.", when = "Your main efficient heal. Use low ranks (downrank) for small damage." },
    { group = "Healing", name = "Flash Heal", id = 2061, level = 20, desc = "Fast 1.5 second heal that costs a lot of mana.", when = "Emergencies only - someone is about to die." },
    { group = "Healing", name = "Greater Heal", id = 2060, level = 40, desc = "Huge, slow heal. Best healing per mana.", when = "Start it early on the tank when big damage is coming. Downrank to save mana." },
    { group = "Healing", name = "Prayer of Healing", id = 596, level = 30, desc = "Heals everyone in your party.", when = "When 3+ party members are hurt (e.g. area damage)." },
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
    { group = "Utility", name = "Fade", id = 586, level = 8, desc = "Temporarily lowers your threat for 10 seconds.", when = "When an enemy turns from the tank to you in a group. Does nothing solo." },
    { group = "Utility", name = "Psychic Scream", id = 8122, level = 14, desc = "Fears nearby enemies for up to 8 seconds. 30 sec cooldown.", when = "Emergencies when several enemies hit you. Careful in dungeons - feared enemies can pull more!" },
    { group = "Utility", name = "Cure Disease", id = 528, level = 14, desc = "Removes one disease.", when = "When you or a friend has a disease debuff." },
    { group = "Utility", name = "Abolish Disease", id = 552, level = 32, desc = "Removes a disease and keeps removing diseases for 20 sec.", when = "Replaces Cure Disease once learned." },
    { group = "Utility", name = "Dispel Magic", id = 527, level = 18, desc = "Removes harmful magic from friends, or a buff from an enemy.", when = "On friends with magic debuffs (sleeps, fears, slows)." },
    { group = "Utility", name = "Shackle Undead", id = 9484, level = 20, desc = "Holds one undead enemy in place. Breaks on damage.", when = "Crowd control on undead in dungeons (Scarlet Monastery, Stratholme)." },
    { group = "Utility", name = "Mind Soothe", id = 453, level = 20, desc = "Lowers how far away a humanoid notices you.", when = "Sneak past humanoids." },
    { group = "Utility", name = "Mind Vision", id = 2096, level = 22, desc = "See through the target's eyes.", when = "Scouting. Fun, rarely needed." },
    { group = "Utility", name = "Mind Control", id = 605, level = 30, desc = "Control a humanoid enemy. You can't move while channeling.", when = "Advanced: use enemies' abilities, or walk them off ledges in PvP." },
    { group = "Utility", name = "Levitate", id = 1706, level = 34, desc = "Float and walk on water. Needs a Light Feather.", when = "Crossing water or slowing falls." },
    { group = "Buffs", name = "Power Word: Fortitude", id = 1243, level = 1, desc = "Raises Stamina (health) for 30 minutes.", when = "On yourself and every party member, always." },
    { group = "Buffs", name = "Inner Fire", id = 588, level = 12, desc = "Raises your armor. Charges are used up when hit.", when = "Keep it on yourself at all times." },
    { group = "Buffs", name = "Shadow Protection", id = 976, level = 30, desc = "Raises Shadow resistance.", when = "Against shadow-casting enemies or bosses." },
    { group = "Buffs", name = "Divine Spirit", id = 14752, level = 30, talent = true, desc = "Raises Spirit (mana regen).", when = "Discipline talent. Buff casters and healers." },
    { group = "Buffs", name = "Prayer of Fortitude", id = 21562, level = 48, desc = "Fortitude for the whole party. Uses a Holy Candle.", when = "Groups and raids." },
    { group = "Talent spells", name = "Inner Focus", id = 14751, level = 20, talent = true, desc = "Your next spell is free and has +25% crit.", when = "Before a big Greater Heal or Mind Blast." },
    { group = "Talent spells", name = "Power Infusion", id = 10060, level = 40, talent = true, desc = "Gives a friend +20% spell damage/healing and cheaper spells.", when = "On a caster during a boss." },
    { group = "Talent spells", name = "Lightwell", id = 724, level = 40, talent = true, desc = "Places a well others can click for healing.", when = "Holy talent. Drop it before a boss." },
    { group = "Talent spells", name = "Silence", id = 15487, level = 30, talent = true, desc = "Silences the target for 5 seconds.", when = "Interrupt enemy casters." },
    { group = "Talent spells", name = "Vampiric Embrace", id = 15286, level = 25, talent = true, desc = "Your shadow damage heals your party.", when = "Shadow talent. On every enemy in groups." },
    { group = "Talent spells", name = "Shadowform", id = 15473, level = 40, talent = true, desc = "+Shadow damage and -15% physical damage taken. No Holy spells.", when = "Shadow talent. Stay in it while fighting." },
    -- Race-only priest spells (Classic Era: trained by race).
    { group = "Racial priest spells", name = "Desperate Prayer", id = 13908, level = 10, races = { "Human", "Dwarf" }, desc = "Instant self-heal, no mana. 10 min cooldown.", when = "Emergency when you are about to die." },
    { group = "Racial priest spells", name = "Feedback", id = 13896, level = 20, races = { "Human" }, desc = "Burns attackers' mana when they cast magic at you.", when = "Vs casters / PvP." },
    { group = "Racial priest spells", name = "Fear Ward", id = 6346, level = 20, races = { "Dwarf" }, desc = "Makes a friend immune to the next fear.", when = "On the tank before fearing bosses." },
    { group = "Racial priest spells", name = "Elune's Grace", id = 2651, level = 20, races = { "NightElf" }, desc = "Raises dodge vs ranged attacks.", when = "Vs ranged enemies." },
    { group = "Racial priest spells", name = "Starshards", id = 10797, level = 10, races = { "NightElf" }, desc = "Arcane damage over 6 seconds (channeled).", when = "Extra damage while leveling." },
    { group = "Racial priest spells", name = "Shadowguard", id = 18137, level = 20, races = { "Troll" }, desc = "Shadow damage to enemies that hit you.", when = "Keep up while soloing." },
    { group = "Racial priest spells", name = "Hex of Weakness", id = 9035, level = 10, races = { "Troll" }, desc = "Lowers the enemy's damage and healing.", when = "On tough enemies." },
    { group = "Racial priest spells", name = "Touch of Weakness", id = 2652, level = 10, races = { "Scourge" }, desc = "Your next attacker takes shadow damage and is weakened.", when = "Keep up while soloing." },
    { group = "Racial priest spells", name = "Devouring Plague", id = 2944, level = 20, races = { "Scourge" }, desc = "Shadow damage over time that heals you.", when = "On tough enemies (long cooldown)." },
  },
  -- self = check on you, party = check on party members. accept = buff names that count (group versions).
  buffs = {
    { name = "Power Word: Fortitude", id = 1243, self = true, party = true, accept = { "Power Word: Fortitude", "Prayer of Fortitude" }, short = "Missing: Fortitude", desc = "+Stamina for 30 min. Keep it on everyone." },
    { name = "Inner Fire", id = 588, self = true, short = "Missing: Inner Fire", desc = "+Armor. Recast when it runs out." },
    { name = "Shadow Protection", id = 976, self = true, party = true, toggle = "shadowProt", accept = { "Shadow Protection", "Prayer of Shadow Protection" }, short = "Shadow Protection?", desc = "Only needed vs shadow damage. Turn on in Reminders when you need it." },
    { name = "Divine Spirit", id = 14752, self = true, party = true, talent = { 1, "Divine Spirit" }, accept = { "Divine Spirit", "Prayer of Spirit" }, short = "Missing: Divine Spirit", desc = "+Spirit. Only if you took the talent." },
  },
  roleTips = {
    HEAL = { "Heal the tank first. If the tank dies, everyone dies.", "Power Word: Shield before the pull, Renew on whoever takes small hits.", "Use the small heal (Lesser Heal / Heal) to save mana. Big heals only when someone is very low.", "Don't heal too early: healing makes threat. Let the tank hold the enemies first.", "Out of mana? Say 'oom' and sit down to drink between fights." },
    DPS = { "Shadow Word: Pain on the main target, then wand.", "Watch your mana: you may still need to heal.", "Mind Blast makes lots of threat. Wait for the tank." },
  },
  keybinds = {
    { key = "1", spell = "Smite / Mind Blast / Holy Fire", id = 15407, why = "From the Forever key guide: core ability." },
    { key = "2", spell = "Shadow Word: Pain / Devouring Plague", id = 589, why = "From the Forever key guide: core ability." },
    { key = "3", spell = "Mind Flay / Vampiric Touch", id = 15407, why = "From the Forever key guide: core ability." },
    { key = "Q", spell = "Flash Heal / Greater Heal / Renew", id = 2061, why = "From the Forever key guide: core ability." },
    { key = "E", spell = "Power Word: Shield", id = 17, why = "From the Forever key guide: core ability." },
    { key = "F", spell = "Shadow Word: Death", why = "From the Forever key guide: core ability." },
    { key = "SHIFT-1", spell = "Fade / Desperate Prayer / Fear Ward", id = 586, why = "From the Forever key guide: defensive, a modifier key keeps it away from your fight keys." },
    { key = "SHIFT-Q", spell = "Dispel Magic", id = 527, why = "From the Forever key guide: utility." },
    { key = "Z", spell = "Psychic Scream / Mind Control", id = 8122, why = "From the Forever key guide: crowd control." },
    { key = "C", spell = "Cure / Abolish Disease", id = 552, why = "Remove diseases." },
    { key = "6", spell = "Power Word: Fortitude", id = 1243, why = "Out-of-combat buff." },
    { key = "Y", spell = "Inner Fire", id = 588, why = "Out-of-combat buff." },
    { key = "H", spell = "Resurrection", id = 2006, why = "Out of combat only." },
  },
  tips = {
    { title = "Leveling the easy way: Spirit Tap + Wand", lines = {
      "1. Shield yourself  2. Mind Blast  3. Shadow Word: Pain  4. Wand until dead.",
      "Spirit Tap (Shadow talent) boosts your Spirit after kills, so you barely need to drink.",
      "Your wand is your most important item while leveling. Tailors and Enchanters can make good ones; check the Auction House.",
    } },
    { title = "Shields and Weakened Soul", lines = {
      "Power Word: Shield gives the target Weakened Soul for 15 seconds - you can't shield them again until it wears off.",
      "Shielding a warrior tank stops them gaining rage from hits - ask before shielding them all the time.",
    } },
    { title = "Downranking heals", lines = {
      "In your spellbook, lower ranks of a heal stay available. Lower rank = cheaper, smaller heal.",
      "Classic trick: put Heal rank 2 and Greater Heal rank 1 on your bar; use full ranks only for big damage.",
      "Note: very low ranks heal less from +Healing gear when learned far below your level.",
    } },
    { title = "Healing in a group", lines = {
      "Watch the tank's health, not your own damage. Stand where you can see the tank (line of sight).",
      "If an enemy comes for you: Fade, then Shield yourself. Don't run around - run toward the tank.",
      "Drink between pulls. Say 'mana' in chat so the tank waits.",
    } },
    { title = "Class quests to know", lines = {
      "Level 10: your trainer may send you on a priest quest for a free item - talk to them.",
      "Level 40+: Holy Candles (from reagent vendors) are needed for Prayer of Fortitude later.",
    } },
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
      ["Twilight Focus"] = "Replaces Classic's Healing Focus: chance to avoid cast interruption from damage.",
      ["Wand Specialization"] = "Forever: +25% wand damage (changed).",
      ["Meditation"] = "Forever: 50% of mana regen continues while casting (changed).",
      ["Spirit Tap"] = "Forever text changed; still boosts Spirit after kills.",
    },
    -- Builds = priority lists by NAME (want = ranks we aim for; capped to the live max rank).

    -- Ability changes on Forever (merged over the Classic list by name). races = false removes the race lock in the
    -- display but adds a note, because whether racial spells are still race-only is unverified.
    changes = {
      ["Power Word: Fortitude"] = { desc = "+Stamina for 1 hour (about 30% stronger than Classic).", note = "Forever change" },
      ["Power Word: Shield"] = { desc = "Absorbs damage; spellcasting isn't interrupted while it holds. 4 sec cooldown and Weakened Soul.", note = "Forever change" },
      ["Mind Flay"] = { talent = true, note = "Still a Shadow talent in the Forever talent data" },
      ["Holy Nova"] = { talent = true, note = "Still a Holy talent in the Forever talent data" },
    },
    abilities = {
      { group = "Damage", name = "Devouring Plague", level = 20, icon = "Interface\\Icons\\Spell_Shadow_BlackPlague", desc = "Disease: shadow damage over 24 sec that heals you.", when = "On tough enemies. Every Forever Priest learns it.", note = "New for all Priests on Forever" },
      { group = "Damage", name = "Shadow Word: Death", level = 32, icon = "Interface\\Icons\\Spell_Shadow_DemonicFortitude", desc = "Shadow hit. If it doesn't kill, you take damage back.", when = "To finish a low-health enemy.", note = "New on Forever" },
      { group = "Damage", name = "Chastise", level = 20, icon = "Interface\\Icons\\Spell_Holy_Chastise", desc = "Holy damage and a short root. Humanoids only.", when = "Stop a humanoid that runs or chases you.", note = "New on Forever" },
      { group = "Healing", name = "Divine Grace", level = 10, icon = "Interface\\Icons\\Spell_Holy_HolyGuidance", desc = "Instant heal on an ally below 50% health; removes Weakened Soul. Not on yourself.", when = "Save a friend in trouble, then shield them again.", note = "New on Forever" },
      { group = "Healing", name = "Contingency Plan", level = 20, icon = "Interface\\Icons\\Spell_Holy_PowerWordShield", desc = "A ward on an ally: when they drop below 35% health they get a shield.", when = "On the tank before a big pull.", note = "New on Forever" },
      { group = "Healing", name = "Penance", level = 30, icon = "Interface\\Icons\\Spell_Holy_Penance", desc = "Volley of holy light: damages an enemy or heals an ally every second.", when = "Strong heal or damage burst.", note = "Listed at level 30; may be a Discipline talent (unverified)" },
      { group = "Healing", name = "Prayer of Mending", level = 40, icon = "Interface\\Icons\\Spell_Holy_PrayerOfMendingtga", desc = "Heals the target when they take damage, then jumps to another ally.", when = "On the tank before the fight.", note = "Listed at level 40; may be a Holy talent (unverified)" },
      { group = "Healing", name = "Binding Heal", level = 25, icon = "Interface\\Icons\\Spell_Holy_BlindingHeal", desc = "Heals you and a friendly target at once.", when = "When you and an ally are both hurt.", note = "Name inferred from the client tooltip (unverified)" },
      { group = "Utility", name = "Confounding Flash", level = 10, icon = "Interface\\Icons\\Spell_Holy_SearingLight", desc = "Confuses nearby enemies for 3 sec. Damage breaks it.", when = "Escape when two enemies are on you.", note = "New on Forever" },
      { group = "Utility", name = "Dark Sacrifice", level = 20, icon = "Interface\\Icons\\Spell_Shadow_LifeDrain", desc = "Turns some of your health into mana over 15 sec.", when = "Low mana but full health, out of danger.", note = "New on Forever" },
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

-- WoW Forever additions (3.35.0): sources are Blizzard deep dives, talentsforever.com, wowtbc.gg (pre-launch)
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
    local function CH(name, desc, note) if not F.changes[name] then F.changes[name] = { desc = desc, note = note or "Forever change" } end end
    local function TN(name, text) if not F.talentNotes[name] then F.talentNotes[name] = text end end
    A("Healing", "Penance", 30, "A Discipline channel. It hurts an enemy or heals a friend, ticking every second for 2 seconds. 12 second cooldown. Ranks 2 to 4 come at 40, 50 and 60.", "A burst of healing or damage.", "Spell_Holy_Penance")
    A("Healing", "Binding Heal", 25, "A 1.5 second cast. It heals a friend and you at once, with low threat. Ranks 2 to 6 come from 32 to 56.", "When both of you are hurt.", "Spell_Holy_BindingHeal")
    A("Healing", "Prayer of Mending", 40, "Instant, 10 second cooldown. It heals when the target is hit or healed, then jumps up to 5 times. Ranks at 50 and 60.", "Put it on the tank before a pull.", "Spell_Holy_PrayerOfMendingtga")
    A("Shadow", "Shadow Word: Death", 32, "Shadow damage, 18 second cooldown. If the target survives, you take 30% of your max health. Ranks at 40, 48 and 56.", "To finish an enemy that is almost dead. Never on a healthy one.", "Spell_Shadow_DemonicFortitude")
    TN("Devouring Plague", "Forever: new talent. Check the current effect in your talent window.")
    TN("Litany of Light", "Forever: new Holy talent. Check the current effect in your talent window.")
  end
end

-- WoW Forever additions (3.35.3): sources are Blizzard deep dives, talentsforever.com, wowtbc.gg (pre-launch)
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
    local function CH(name, desc, note) if not F.changes[name] then F.changes[name] = { desc = desc, note = note or "Forever change" } end end
    local function TN(name, text) if not F.talentNotes[name] then F.talentNotes[name] = text end end
    A("Utility", "Fear Ward", 20, "Open to all races. Protects a friend from Fear.", "Before a fight with a Fear.", "Spell_Holy_Excorcism")
    A("Shadow", "Devouring Plague", 20, "Open to all races. Cooldown was lowered to 24 seconds in the October 15 build.", "A strong damage over time.", "Spell_Shadow_BlackPlague")
    A("Utility", "Divine Spirit", 30, "Adds Spirit to a friend.", "A buff before dungeons.", "Spell_Holy_DivineSpirit")
    CH("Vampiric Embrace", "Cannot be resisted now. Cooldown is 30 seconds.")
    CH("Shadow Word: Death", "18 second cooldown. No damage to you if it misses.")
  end
end

-- WoW Forever additions (3.35.5): sources are Blizzard deep dives, talentsforever.com, wowtbc.gg (pre-launch)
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
    local function CH(name, desc, note) if not F.changes[name] then F.changes[name] = { desc = desc, note = note or "Forever change" } end end
    local function TN(name, text) if not F.talentNotes[name] then F.talentNotes[name] = text end end
    CH("Flash Heal", "On another player it also heals you for half the amount, with no threat (the Holy Binding talent).")
    TN("Holy Binding", "Forever: replaces Binding Heal. Flash Heal on another player also heals you for 50%, with no threat.")
  end
end
do local n = select(2, ...); if n and n.Mark then n.Mark("Data/Class_Priest") end end

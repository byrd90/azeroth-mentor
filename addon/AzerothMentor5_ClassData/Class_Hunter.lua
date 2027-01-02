local ns = AzerothMentor5NS
-- Azeroth Mentor: Hunter module (WoW Forever first, Classic Era fallback) by byrd90. v1.22.0
-- Sources (every spell ID was checked against its Wowhead page title; level = Wowhead "Requires level"):
--   * Classic Era abilities: Wowhead Classic spell pages, https://www.wowhead.com/classic/spell=<id>
--     (cross-checked with warcraft.wiki.gg Hunter ability lists).
--   * Talent names, ranks, rows/columns, prerequisites and rank-1 talent spell IDs:
--     wowsims/classic ui/core/talents/trees/hunter.json (github.com/wowsims/classic), every name checked on
--     https://www.wowhead.com/classic/spell=<id>.
--   * Builds: ForeverTalents.lua (one full Forever build per goal).
--   * WoW FOREVER data: see P.forever in HunterHelpers.lua (Blizzard class deep dive, pre-launch).
local Core = _G.AzerothMentor
if not Core or not Core.RegisterClass then return end
local I = "Interface\\Icons\\"

Core.RegisterClass("HUNTER", {
  name = "Hunter",
  killOrderNotes = {
    Humanoid = "Hunter: Freezing Trap can hold one enemy. Put it down, then pull the enemy over it.",
    Beast = "Hunter: Scare Beast makes a beast run away for a while. Then nobody should hit it.",
    any = "Hunter: let your pet hold the Skull while you shoot. Too many? Feign Death.",
  },
  levelTips = {
    "Send your pet in first. Wait 2 seconds, then shoot. Then the enemy stays on your pet.",
    "Buy lots of arrows or bullets every time you are in town. No ammo, no shooting.",
    "Feed your pet when it looks unhappy. A happy pet hits harder.",
    "Too close to shoot? Step back. Hunters can't shoot an enemy that is right next to them.",
    "Aspect of the Hawk for fighting, Aspect of the Cheetah for running between quests.",
  },
  hasTank = false,
  talentGoals = {
    { key = "SOLO", label = "Leveling / Solo (Beast Mastery)", desc = "Easiest way to level: a strong pet does most of the work." },
    { key = "DPS", label = "Damage (Marksmanship)", desc = "Big shots from far away. Best with a group." },
    { key = "SURV", label = "Tricky and tough (Survival)", desc = "Traps, dodging and hard-to-hit. For players who like a challenge." },
  },
  defaultGoal = "SOLO",
  guide = { name = "Ranger Thalia (hunter trainer)", icon = I .. "Ability_Hunter_BeastCall" },
  castOrder = {
    steps = {
      { spells = { { "Hunter's Mark", 1130 } }, why = "Mark the enemy first. Your shots hit harder." },
      { spells = { { "Serpent Sting", 1978 } }, why = "Shoot a poison that hurts over time." },
      { spells = { { "Arcane Shot", 3044 } }, why = "A quick magic shot while your pet holds it." },
      { spells = { { "Auto Shot", 75 } }, why = "Keep shooting. Your pet keeps the enemy busy." },
      { spells = { { "Raptor Strike", 2973 }, { "Wing Clip", 2974 } }, why = "Enemy right next to you? Hit it, or Wing Clip it and step back." },
    },
    after = { { spells = { { "Mend Pet", 136 } }, why = "After the fight: heal your pet if it got hurt." } },
    situational = {
      { spell = "Scare Beast", id = 1513, types = { Beast = true }, why = "Two beasts? Scare one away, fight the other." },
      { spell = "Freezing Trap", id = 1499, types = { Humanoid = true, Beast = true, Undead = true }, why = "Two enemies? Freeze one in a trap first." },
    },
  },
  coach = {
    { spell = "Call Pet", when = "nopet", tip = "Call your pet first. It fights with you." },
    { spell = "Aspect of the Hawk", when = "noself", tip = "Aspect of the Hawk on: your shots hit harder." },
    { spell = "Aspect of the Monkey", when = "noself", tip = "Aspect of the Monkey on: you dodge more." },
    { spell = "Mend Pet", when = "lowhealth", tip = "Health low? Let your pet hold the enemy, step back and keep shooting." },
    { spell = "Hunter's Mark", when = "nodebuff", tip = "Mark the enemy first (Hunter's Mark)." },
    { spell = "Serpent Sting", when = "nodebuff", tip = "Put Serpent Sting on it." },
    { spell = "Arcane Shot", when = "ready", tip = "Arcane Shot is ready." },
    { spell = "Auto Shot", when = "always", tip = "Keep shooting while your pet holds it." },
  },
  manaTip = "Low mana - let Auto Shot and your pet do the work, then drink after the fight",
  deathTip = "Send your pet in first and wait until it has the enemy's attention. Then shoot. Step back if the enemy reaches you.",
  runawayTip = "Feign Death (level 30) makes enemies stop chasing you. Before that: Aspect of the Cheetah and run, your pet holds them.",
  roleText = {
    DPS = { "You do DAMAGE from far away.", "Turn your pet's Growl OFF in a group, or it steals enemies from the tank.", "Use Freezing Trap on the target the group marks for you (often the Moon)." },
  },
  tankNote = "Hunters can't tank or heal. Your pet can tank for you when you play alone.",
  overview = {
    "Hunters shoot with a bow, gun or crossbow, and have an animal friend: your pet.",
    "Your pet holds the enemy while you shoot from far away. Keep your pet happy and healthy.",
    "You need arrows or bullets (ammo). Buy lots in town and keep them in a quiver or ammo pouch.",
    "Three trees: Beast Mastery (strong pet - easiest for leveling), Marksmanship (big shots), Survival (traps and dodging).",
  },
  statsCare = { Agility = true, Stamina = true, Intellect = true },
  statNotes = {
    Agility = "Your biggest stat: more damage with your bow or gun, more crits and more dodge.",
    Stamina = "More health. Good while leveling alone.",
    Intellect = "Mana for your shots and Mend Pet, and with Careful Aim also attack power.",
  },
  statPriority = {
    "A better bow or gun first, then Agility.",
    "Intellect is worth more than in Classic: a talent turns it into attack power.",
    "At 60: Hit, Crit, Agility, Haste.",
    "Melee weapons only give stats, unless you play Survival in melee.",
    "Armor: leather, and mail from level 40.",
  },
  talents = {
    { name = "Beast Mastery", talents = {
      { name = "Improved Aspect of the Hawk", row = 0, col = 1, max = 5, spell = 19552 },
      { name = "Endurance Training", row = 0, col = 2, max = 5, spell = 19583 },
      { name = "Improved Eyes of the Beast", row = 1, col = 0, max = 2, spell = 19557 },
      { name = "Improved Aspect of the Monkey", row = 1, col = 1, max = 5, spell = 19549 },
      { name = "Thick Hide", row = 1, col = 2, max = 3, spell = 19609 },
      { name = "Improved Revive Pet", row = 1, col = 3, max = 2, spell = 24443 },
      { name = "Pathfinding", row = 2, col = 0, max = 2, spell = 19559 },
      { name = "Bestial Swiftness", row = 2, col = 1, max = 1, spell = 19596 },
      { name = "Unleashed Fury", row = 2, col = 2, max = 5, spell = 19616 },
      { name = "Improved Mend Pet", row = 3, col = 1, max = 2, spell = 19572 },
      { name = "Ferocity", row = 3, col = 2, max = 5, spell = 19598 },
      { name = "Spirit Bond", row = 4, col = 0, max = 2, spell = 19578 },
      { name = "Intimidation", row = 4, col = 1, max = 1, spell = 19577 },
      { name = "Bestial Discipline", row = 4, col = 3, max = 2, spell = 19590 },
      { name = "Frenzy", row = 5, col = 2, max = 5, spell = 19621, req = { 3, 2 } },
      { name = "Bestial Wrath", row = 6, col = 1, max = 1, spell = 19574, req = { 4, 1 } },
    } },
    { name = "Marksmanship", talents = {
      { name = "Improved Concussive Shot", row = 0, col = 1, max = 5, spell = 19407 },
      { name = "Efficiency", row = 0, col = 2, max = 5, spell = 19416 },
      { name = "Improved Hunter's Mark", row = 1, col = 1, max = 5, spell = 19421 },
      { name = "Lethal Shots", row = 1, col = 2, max = 5, spell = 19426 },
      { name = "Aimed Shot", row = 2, col = 0, max = 1, spell = 19434 },
      { name = "Improved Arcane Shot", row = 2, col = 1, max = 5, spell = 19454 },
      { name = "Hawk Eye", row = 2, col = 3, max = 3, spell = 19498 },
      { name = "Improved Serpent Sting", row = 3, col = 1, max = 5, spell = 19464 },
      { name = "Mortal Shots", row = 3, col = 2, max = 5, spell = 19485, req = { 1, 2 } },
      { name = "Scatter Shot", row = 4, col = 0, max = 1, spell = 19503 },
      { name = "Barrage", row = 4, col = 1, max = 3, spell = 19461 },
      { name = "Improved Scorpid Sting", row = 4, col = 2, max = 3, spell = 19491 },
      { name = "Ranged Weapon Specialization", row = 5, col = 2, max = 5, spell = 19507 },
      { name = "Trueshot Aura", row = 6, col = 1, max = 1, spell = 19506, req = { 4, 1 } },
    } },
    { name = "Survival", talents = {
      { name = "Monster Slaying", row = 0, col = 0, max = 3, spell = 24293 },
      { name = "Humanoid Slaying", row = 0, col = 1, max = 3, spell = 19151 },
      { name = "Deflection", row = 0, col = 2, max = 5, spell = 19295 },
      { name = "Entrapment", row = 1, col = 0, max = 5, spell = 19184 },
      { name = "Savage Strikes", row = 1, col = 1, max = 2, spell = 19159 },
      { name = "Improved Wing Clip", row = 1, col = 2, max = 5, spell = 19228 },
      { name = "Clever Traps", row = 2, col = 0, max = 2, spell = 19239 },
      { name = "Survivalist", row = 2, col = 1, max = 5, spell = 19255 },
      { name = "Deterrence", row = 2, col = 2, max = 1, spell = 19263 },
      { name = "Trap Mastery", row = 3, col = 0, max = 2, spell = 19376 },
      { name = "Surefooted", row = 3, col = 1, max = 3, spell = 19290 },
      { name = "Improved Feign Death", row = 3, col = 3, max = 2, spell = 19286 },
      { name = "Killer Instinct", row = 4, col = 1, max = 3, spell = 19370 },
      { name = "Counterattack", row = 4, col = 2, max = 1, spell = 19306, req = { 2, 2 } },
      { name = "Lightning Reflexes", row = 5, col = 2, max = 5, spell = 19168 },
      { name = "Wyvern Sting", row = 6, col = 1, max = 1, spell = 19386, req = { 4, 1 } },
    } },
  },

  abilities = {
    { group = "Shots", name = "Auto Shot", id = 75, level = 1, desc = "Shoots your bow or gun again and again by itself.", when = "Always on in a fight. Your pet holds the enemy while you shoot.", kid = "Your bow shoots by itself." },
    { group = "Shots", name = "Serpent Sting", id = 1978, level = 4, desc = "Poison that hurts the enemy over time.", when = "At the start of every fight that lasts a while.", kid = "A poison arrow." },
    { group = "Shots", name = "Arcane Shot", id = 3044, level = 6, desc = "An instant magic shot.", when = "Whenever it's ready, between Auto Shots.", kid = "A quick magic arrow." },
    { group = "Shots", name = "Concussive Shot", id = 5116, level = 8, desc = "Slows the enemy for a few seconds.", when = "An enemy runs at you or runs away.", kid = "An arrow that makes the enemy slow." },
    { group = "Shots", name = "Distracting Shot", id = 20736, level = 12, desc = "Makes the enemy angry at you for a moment.", when = "To pull an enemy off a friend. Careful: it comes to you!", kid = "Look at me, not my friend!" },
    { group = "Shots", name = "Multi-Shot", id = 2643, level = 18, desc = "Hits your target and enemies next to it.", when = "Groups of enemies. Not near a sleeping or trapped enemy.", kid = "Shoot many arrows at once." },
    { group = "Shots", name = "Scorpid Sting", id = 3043, level = 22, desc = "Makes the enemy miss more.", when = "Hard enemies that hit a lot.", kid = "A sting that makes the enemy miss." },
    { group = "Shots", name = "Rapid Fire", id = 3045, level = 26, desc = "You shoot much faster for a short time.", when = "Hard fights and bosses.", kid = "Shoot super fast for a bit." },
    { group = "Shots", name = "Viper Sting", id = 3034, level = 36, desc = "Drains the enemy's mana.", when = "Enemy casters and healers.", kid = "Steal an enemy's magic power." },
    { group = "Shots", name = "Volley", id = 1510, level = 40, desc = "Arrows rain on a spot you choose (channeled).", when = "Many enemies held by the tank.", kid = "Make it rain arrows." },
    { group = "Shots", name = "Tranquilizing Shot", id = 19801, level = 60, desc = "Calms an enemy that is in a frenzy.", when = "Some bosses go into a frenzy: calm them down.", kid = "Calm a very angry enemy." },
    { group = "Close up", name = "Raptor Strike", id = 2973, level = 1, desc = "A strong hit with your melee weapon.", when = "The enemy is right next to you.", kid = "A hard hit when the enemy is close." },
    { group = "Close up", name = "Wing Clip", id = 2974, level = 12, desc = "Hits and slows the enemy.", when = "An enemy reached you: slow it, step back, shoot.", kid = "Make it slow so you can walk away." },
    { group = "Close up", name = "Mongoose Bite", id = 1495, level = 16, desc = "A hit you can use after you dodge.", when = "When it lights up after a dodge.", kid = "Bite back after you dodge!" },
    { group = "Close up", name = "Disengage", id = 781, level = 20, desc = "Makes the enemy less angry at you.", when = "In a group, when an enemy turns to you.", kid = "Back off quietly." },
    { group = "Close up", name = "Feign Death", id = 5384, level = 30, desc = "Pretend to be dead. Enemies stop attacking you.", when = "Too many enemies, or you pulled one off the tank.", kid = "Play dead! Enemies walk away." },
    { group = "Aspects", name = "Aspect of the Monkey", id = 13163, level = 4, desc = "You dodge more often.", when = "Early levels and when enemies hit you up close.", kid = "Be quick like a monkey." },
    { group = "Aspects", name = "Aspect of the Hawk", id = 13165, level = 10, desc = "More damage with your bow or gun.", when = "Most fights from level 10.", kid = "Shoot like a hawk." },
    { group = "Aspects", name = "Aspect of the Cheetah", id = 5118, level = 20, desc = "Run much faster. You get dazed if something hits you.", when = "Running between quests. Turn it off before a fight!", kid = "Run fast like a cheetah." },
    { group = "Aspects", name = "Aspect of the Beast", id = 13161, level = 30, desc = "Beasts can't see you from far away.", when = "Sneaking past beasts.", kid = "Hide from animals." },
    { group = "Aspects", name = "Aspect of the Pack", id = 13159, level = 40, desc = "Your whole group runs fast. Everyone gets dazed if hit.", when = "Running with friends. Never in a fight.", kid = "Everyone runs fast." },
    { group = "Aspects", name = "Aspect of the Wild", id = 20043, level = 46, desc = "Nature resistance for your group.", when = "Enemies with nature damage (poison).", kid = "Protect friends from poison." },
    { group = "Pet", name = "Tame Beast", id = 1515, level = 10, desc = "Makes a wild beast your pet. It must be your level or lower.", when = "At level 10 after your pet quest, or to get a new pet.", kid = "Make an animal your friend." },
    { group = "Pet", name = "Call Pet", id = 883, level = 10, desc = "Calls your pet to you.", when = "Before every fight if your pet is not out.", kid = "Whistle for your pet." },
    { group = "Pet", name = "Dismiss Pet", id = 2641, level = 10, desc = "Sends your pet away for now.", when = "When you want to switch pets at the stable.", kid = "Send your pet home." },
    { group = "Pet", name = "Feed Pet", id = 6991, level = 10, desc = "Feeds your pet. A happy pet hits harder.", when = "When your pet is not happy (yellow or red face).", kid = "Give your pet a snack." },
    { group = "Pet", name = "Revive Pet", id = 982, level = 10, desc = "Brings your pet back to life.", when = "After your pet dies.", kid = "Wake your pet up." },
    { group = "Pet", name = "Mend Pet", id = 136, level = 12, desc = "Heals your pet over time.", when = "Your pet is hurt. Use it during the fight.", kid = "Heal your pet." },
    { group = "Pet", name = "Eyes of the Beast", id = 1002, level = 14, desc = "You see and move as your pet for a while.", when = "To look around or pull an enemy with your pet.", kid = "See through your pet's eyes." },
    { group = "Pet", name = "Beast Lore", id = 1462, level = 24, desc = "Shows what a beast eats and what it can learn.", when = "Before you tame a new pet.", kid = "Learn about an animal." },
    { group = "Control", name = "Hunter's Mark", id = 1130, level = 6, desc = "Marks an enemy. Your shots hit it harder and you can see it.", when = "First thing in every fight.", kid = "Put a mark on the enemy." },
    { group = "Control", name = "Scare Beast", id = 1513, level = 14, desc = "A beast runs away in fear for a while.", when = "Two beasts: scare one, fight the other.", kid = "Scare an animal away." },
    { group = "Control", name = "Flare", id = 1543, level = 32, desc = "Lights up an area so hidden enemies can be seen.", when = "Rogues or cats hiding near you.", kid = "Light up hiding enemies." },
    { group = "Traps", name = "Immolation Trap", id = 13795, level = 16, desc = "A fire trap that burns the enemy that steps on it.", when = "Put it down before you pull.", kid = "A fire trap." },
    { group = "Traps", name = "Freezing Trap", id = 1499, level = 20, desc = "Freezes the enemy that steps on it. Any hit wakes it.", when = "Two enemies: freeze one, fight the other. In groups: the target marked for you.", kid = "Freeze an enemy in ice!" },
    { group = "Traps", name = "Frost Trap", id = 13809, level = 28, desc = "Makes an icy area that slows enemies.", when = "To slow enemies that chase you.", kid = "Make icy ground." },
    { group = "Traps", name = "Explosive Trap", id = 13813, level = 34, desc = "Explodes and burns enemies around it.", when = "Groups of enemies.", kid = "A boom trap." },
    { group = "Tracking", name = "Track Beasts", id = 1494, level = 1, desc = "Shows beasts on your minimap.", when = "Questing for beasts, or finding a new pet.", kid = "See animals on your map." },
    { group = "Tracking", name = "Track Humanoids", id = 19883, level = 10, desc = "Shows humanoids on your minimap.", when = "Questing for people enemies.", kid = "See people on your map." },
    { group = "Tracking", name = "Track Undead", id = 19884, level = 18, desc = "Shows undead on your minimap.", when = "Questing for undead.", kid = "See ghosts and skeletons on your map." },
    { group = "Tracking", name = "Track Hidden", id = 19885, level = 24, desc = "Shows some hidden enemies on your minimap.", when = "Rogues or cats near you.", kid = "See hiding enemies on your map." },
    { group = "Utility", name = "Eagle Eye", id = 6197, level = 14, desc = "Look far away, like a spyglass.", when = "To scout an area.", kid = "See very far." },
    { group = "Talent spells", name = "Intimidation", id = 19577, level = 30, talent = true, desc = "Your pet stuns the enemy and holds it better.", when = "When the enemy runs to you.", kid = "Your pet scares the enemy still." },
    { group = "Talent spells", name = "Bestial Wrath", id = 19574, level = 40, talent = true, desc = "Your pet gets super strong for a short time.", when = "Hard enemies and bosses.", kid = "Your pet gets very angry and strong." },
    { group = "Talent spells", name = "Aimed Shot", id = 19434, level = 20, talent = true, desc = "A slow, very strong shot.", when = "Opener from far away.", kid = "A giant careful arrow." },
    { group = "Talent spells", name = "Scatter Shot", id = 19503, level = 30, talent = true, desc = "Stops one enemy for a moment.", when = "To get away, or before a trap.", kid = "Make an enemy dizzy." },
    { group = "Talent spells", name = "Trueshot Aura", id = 19506, level = 25, talent = true, desc = "More attack power for your whole group.", when = "Keep it on always.", kid = "Make your friends stronger." },
    { group = "Talent spells", name = "Deterrence", id = 19263, level = 20, talent = true, desc = "Dodge almost everything for a few seconds.", when = "You're about to die up close.", kid = "Dodge everything!" },
    { group = "Talent spells", name = "Counterattack", id = 19306, level = 25, talent = true, desc = "Hit back and root after you parry.", when = "When it lights up after a parry.", kid = "Hit back and hold the enemy." },
  },
  buffs = {
    { name = "Aspect of the Hawk", id = 13165, self = true, accept = { "Aspect of the Hawk", "Aspect of the Monkey", "Aspect of the Cheetah", "Aspect of the Pack", "Aspect of the Beast", "Aspect of the Wild" }, short = "Missing: an Aspect", desc = "Keep an Aspect on: Monkey early, Hawk from level 10." },
  },
  roleTips = {
    DPS = { "Hit the skull target after the tank's second hit.", "Turn your pet's Growl OFF in groups (right-click it on the pet bar).", "Freezing Trap the target the leader marks for you.", "Pulled an enemy off the tank? Feign Death (30)." },
  },
  keybinds = {
    { key = "1", spell = "Auto Shot / Aimed Shot", id = 75, why = "From the Forever key guide: core ability." },
    { key = "2", spell = "Arcane Shot / Multi-Shot", id = 3044, why = "From the Forever key guide: core ability." },
    { key = "3", spell = "Steady Shot / Serpent Sting", id = 1978, why = "From the Forever key guide: core ability." },
    { key = "Q", spell = "Concussive Shot", id = 5116, why = "Slow it from far away. A fighting button, so it sits on an easy key." },
    { key = "E", spell = "Rapid Fire / Bestial Wrath", id = 3045, why = "Your big damage boost. Press it at the start of a hard fight." },
    { key = "4", spell = "Hunter's Mark", id = 1130, why = "Mark first." },
    { key = "F", spell = "Freezing Trap / Explosive Trap", id = 1499, why = "Traps go on a side key you press on purpose." },
    { key = "X", spell = "Mend Pet", id = 136, why = "Heal your pet in a fight." },
    { key = "SHIFT-1", spell = "Feign Death / Disengage", id = 5384, why = "From the Forever key guide: utility." },
    { key = "SHIFT-2", spell = "Aspect of the Cheetah", id = 5118, why = "Run fast between fights." },
    { key = "SHIFT-3", spell = "Scare Beast", id = 1513, why = "Scare a beast away." },
  },
  tips = {
    { title = "Leveling the easy way: pet first", lines = {
      "1. Hunter's Mark  2. Send your pet (Ctrl+1 or the pet attack button)  3. Wait 2 seconds  4. Serpent Sting  5. Arcane Shot and Auto Shot.",
      "Your pet holds the enemy. You stay far away and shoot.",
    } },
    { title = "The dead zone", lines = {
      "Very close to an enemy (about 5 to 8 yards) you can't shoot and can't hit. That is the dead zone.",
      "Step back to shoot, or step right next to the enemy and use Raptor Strike or Wing Clip.",
    } },
    { title = "Ammo and quiver", lines = {
      "Bows and crossbows shoot arrows. Guns shoot bullets. Buy them at a general goods or gun shop.",
      "A quiver (for arrows) or ammo pouch (for bullets) holds lots of ammo and makes you shoot faster.",
    } },
    { title = "Kiting (fight while walking away)", lines = {
      "Concussive Shot slows. Wing Clip slows up close. Frost Trap makes icy ground.",
      "Walk away while they're slow, turn, and shoot again. Don't run into new enemies!",
    } },
    { title = "Traps", lines = {
      "Put a trap down, then pull the enemy over it. Freezing Trap holds one enemy, Immolation and Explosive burn.",
      "You can only have one trap at a time.",
    } },
  },
  goals = {
    { id = "hu_feed", text = "Feed your pet", signal = "hu_feed", need = 1, min = 10 },
    { id = "hu_mend", text = "Heal your pet with Mend Pet", signal = "hu_mend", need = 2, min = 12 },
    { id = "hu_trap", text = "Freeze an enemy with Freezing Trap", signal = "hu_trap", need = 1, min = 20 },
    { id = "hu_mark", text = "Put Hunter's Mark on an enemy", signal = "hu_mark", need = 3, min = 6 },
  },
})
do local _, n = ...; if n then n.stage = "data:Class_Hunter" end end

-- WoW Forever additions (3.35.0): sources are Blizzard deep dives, talentsforever.com, wowtbc.gg (pre-launch)
do
  local C = _G.AzerothMentor
  local P = C and C.classes and C.classes.HUNTER
  if P then
    P.forever = P.forever or { verified = "Community information. Check spell tooltips and your trainer in the live game." }
    local F = P.forever
    F.changes = F.changes or {}; F.abilities = F.abilities or {}; F.talentNotes = F.talentNotes or {}
    local seen = {}; for _, a in ipairs(F.abilities) do seen[a.name] = true end
    for _, a in ipairs(P.abilities or {}) do seen[a.name] = true end
    local function A(group, name, level, desc, when, icon, note) if not seen[name] then seen[name] = true; F.abilities[#F.abilities + 1] = { group = group, name = name, level = level, desc = desc, when = when, icon = "Interface\\Icons\\" .. icon, note = note or "New on Forever" } end end
    local function CH(name, desc, note) if not F.changes[name] then F.changes[name] = { desc = desc, note = note or "Forever change" } end end
    local function TN(name, text) if not F.talentNotes[name] then F.talentNotes[name] = text end end
    A("Shots", "Aimed Shot", 20, "Now taught by your trainer, not a talent. A 2 second cast. 6 second cooldown, shared with Multi-Shot.", "A strong opener on a standing enemy.", "INV_Spear_07", "Forever change")
    A("Pet", "Call Pet", nil, "Named after your pet (for example Call Owl).", "To call your pet.", "Ability_Hunter_BeastCall")
    A("Utility", "Summon Hawk", 25, "A Forever talent. Check the current effect in your talent window.", "", "Ability_Hunter_Pet_Hawk")
    CH("Aspect of the Beast", "Rank 1 makes you untrackable and adds 50 melee attack power (Classic: untrackable only).")
    TN("Lone Wolf", "Forever: Marksmanship can play without a pet.")
    TN("Sniper Shot", "Forever: new Marksmanship shot. Check the current effect in your talent window.")
    TN("Strider Kick", "Forever: new Survival ability. Check the current effect in your talent window.")
    TN("Mine!", "Forever: new talent. Check the current effect in your talent window.")
  end
end

-- WoW Forever additions (3.35.3): sources are Blizzard deep dives, talentsforever.com, wowtbc.gg (pre-launch)
do
  local C = _G.AzerothMentor
  local P = C and C.classes and C.classes.HUNTER
  if P then
    P.forever = P.forever or { verified = "Community information. Check spell tooltips and your trainer in the live game." }
    local F = P.forever
    F.changes = F.changes or {}; F.abilities = F.abilities or {}; F.talentNotes = F.talentNotes or {}
    local seen = {}; for _, a in ipairs(F.abilities) do seen[a.name] = true end
    for _, a in ipairs(P.abilities or {}) do seen[a.name] = true end
    local function A(group, name, level, desc, when, icon, note) if not seen[name] then seen[name] = true; F.abilities[#F.abilities + 1] = { group = group, name = name, level = level, desc = desc, when = when, icon = "Interface\\Icons\\" .. icon, note = note or "New on Forever" } end end
    local function CH(name, desc, note) if not F.changes[name] then F.changes[name] = { desc = desc, note = note or "Forever change" } end end
    local function TN(name, text) if not F.talentNotes[name] then F.talentNotes[name] = text end end
    CH("Multi-Shot", "Instant now.")
    CH("Trueshot Aura", "Works on the whole raid.")
    CH("Auto Shot", "You must stand still for 0.5 seconds before it fires. Same for wands.")
  end
end

-- WoW Forever additions (3.35.5): sources are Blizzard deep dives, talentsforever.com, wowtbc.gg (pre-launch)
do
  local C = _G.AzerothMentor
  local P = C and C.classes and C.classes.HUNTER
  if P then
    P.forever = P.forever or { verified = "Community information. Check spell tooltips and your trainer in the live game." }
    local F = P.forever
    F.changes = F.changes or {}; F.abilities = F.abilities or {}; F.talentNotes = F.talentNotes or {}
    local seen = {}; for _, a in ipairs(F.abilities) do seen[a.name] = true end
    for _, a in ipairs(P.abilities or {}) do seen[a.name] = true end
    local function A(group, name, level, desc, when, icon, note) if not seen[name] then seen[name] = true; F.abilities[#F.abilities + 1] = { group = group, name = name, level = level, desc = desc, when = when, icon = "Interface\\Icons\\" .. icon, note = note or "New on Forever" } end end
    local function CH(name, desc, note) if not F.changes[name] then F.changes[name] = { desc = desc, note = note or "Forever change" } end end
    local function TN(name, text) if not F.talentNotes[name] then F.talentNotes[name] = text end end
    CH("Traps", "All traps share one 30 second cooldown.")
    CH("Aimed Shot", "Much more bonus damage (about 110% more).")
    CH("Serpent Sting", "More damage, including more from your Attack Power.")
  end
end
do local n = select(2, ...); if n and n.Mark then n.Mark("Data/Class_Hunter") end end

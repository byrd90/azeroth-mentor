local ns = AzerothMentor5NS
-- Hunter: what the class is, how it fights, its stats and its spells, on WoW Forever. Levels come from Finish.lua (the live spell book), talents and builds from
-- ForeverTalents.lua, stat values from Items/Weights.lua, the press order from NextPress/Data_Forever.lua. 5.0.835: the Classic talent trees, keys and macros are gone.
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
  manaTip = "Low mana - let Auto Shot and your pet do the work, then drink after the fight",
  deathTip = "Send your pet in first and wait until it has the enemy's attention. Then shoot. Step back if the enemy reaches you.",
  runawayTip = "Feign Death (level 30) makes enemies stop chasing you. Before that: Aspect of the Cheetah and run, your pet holds them.",
  roleText = {
    DPS = { "You do DAMAGE from far away.", "Turn your pet's Growl OFF in a group, or it steals enemies from the tank.", "Use Freezing Trap on the target the group marks for you (often the Moon)." },
  },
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
    "Intellect is worth something too: a talent turns it into attack power.",
    "At 60: Hit, Crit, Agility, Haste.",
    "Melee weapons only give stats, unless you play Survival in melee.",
    "Armor: leather, and mail from level 40.",
  },

  abilities = {
    { group = "Shots", name = "Auto Shot", id = 75, level = 1, desc = "Shoots your bow or gun again and again by itself.", when = "Always on in a fight. Your pet holds the enemy while you shoot.", kid = "Your bow shoots by itself." },
    { group = "Shots", name = "Serpent Sting", id = 1978, level = 4, desc = "Poison that hurts the enemy over time.", when = "At the start of every fight that lasts a while.", kid = "A poison arrow." },
    { group = "Shots", name = "Arcane Shot", id = 3044, level = 6, desc = "An instant magic shot.", when = "Whenever it's ready, between Auto Shots.", kid = "A quick magic arrow." },
    { group = "Shots", name = "Concussive Shot", id = 5116, level = 8, desc = "Slows the enemy for a few seconds.", when = "An enemy runs at you or runs away.", kid = "An arrow that makes the enemy slow." },
    { group = "Shots", name = "Distracting Shot", id = 20736, level = 12, desc = "Makes the enemy angry at you for a moment.", when = "To pull an enemy off a friend. Careful: it comes to you!", kid = "Look at me, not my friend!" },
    { group = "Shots", name = "Multi-Shot", id = 2643, level = 18, desc = "Instant. Hits your target and enemies next to it.", when = "Groups of enemies. Not near a sleeping or trapped enemy.", kid = "Shoot many arrows at once." },
    { group = "Shots", name = "Scorpid Sting", id = 3043, level = 22, desc = "Makes the enemy miss more.", when = "Hard enemies that hit a lot.", kid = "A sting that makes the enemy miss." },
    { group = "Shots", name = "Rapid Fire", id = 3045, level = 26, desc = "You shoot and swing much faster for 15 seconds.", when = "Hard fights and bosses.", kid = "Shoot super fast for a bit." },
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
    { group = "Aspects", name = "Aspect of the Beast", id = 13161, level = 30, desc = "More melee attack power, and beasts can't track you.", when = "When you fight up close.", kid = "Hide from animals." },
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
    { group = "Traps", name = "Freezing Trap", id = 1499, level = 20, desc = "Freezes the enemy that steps on it. Any hit wakes it. You can place it in a fight.", when = "Two enemies: freeze one, fight the other. In groups: the target marked for you.", kid = "Freeze an enemy in ice!" },
    { group = "Traps", name = "Frost Trap", id = 13809, level = 28, desc = "Makes an icy area that slows enemies.", when = "To slow enemies that chase you.", kid = "Make icy ground." },
    { group = "Traps", name = "Explosive Trap", id = 13813, level = 34, desc = "Explodes and burns enemies around it.", when = "Groups of enemies.", kid = "A boom trap." },
    { group = "Tracking", name = "Track Beasts", id = 1494, level = 1, desc = "Shows beasts on your minimap.", when = "Questing for beasts, or finding a new pet.", kid = "See animals on your map." },
    { group = "Tracking", name = "Track Humanoids", id = 19883, level = 10, desc = "Shows humanoids on your minimap.", when = "Questing for people enemies.", kid = "See people on your map." },
    { group = "Tracking", name = "Track Undead", id = 19884, level = 18, desc = "Shows undead on your minimap.", when = "Questing for undead.", kid = "See ghosts and skeletons on your map." },
    { group = "Tracking", name = "Track Hidden", id = 19885, level = 24, desc = "Shows some hidden enemies on your minimap.", when = "Rogues or cats near you.", kid = "See hiding enemies on your map." },
    { group = "Utility", name = "Eagle Eye", id = 6197, level = 14, desc = "Look far away, like a spyglass.", when = "To scout an area.", kid = "See very far." },
    { group = "Talent spells", name = "Intimidation", id = 19577, level = 30, talent = true, desc = "Your pet stuns the enemy and holds it better.", when = "When the enemy runs to you.", kid = "Your pet scares the enemy still." },
    { group = "Talent spells", name = "Bestial Wrath", id = 19574, level = 40, talent = true, desc = "Your pet gets super strong for a short time.", when = "Hard enemies and bosses.", kid = "Your pet gets very angry and strong." },
    { group = "Talent spells", name = "Aimed Shot", id = 19434, level = 20, desc = "A 2 second, very strong shot. Your trainer teaches it.", when = "Opener from far away.", kid = "A giant careful arrow." },
    { group = "Talent spells", name = "Scatter Shot", id = 19503, level = 30, talent = true, desc = "Stops one enemy for a moment.", when = "To get away, or before a trap.", kid = "Make an enemy dizzy." },
    { group = "Talent spells", name = "Trueshot Aura", id = 19506, level = 25, talent = true, desc = "More attack power for your whole group.", when = "Keep it on always.", kid = "Make your friends stronger." },
    { group = "Talent spells", name = "Deterrence", id = 19263, level = 20, talent = true, desc = "Dodge almost everything for a few seconds.", when = "You're about to die up close.", kid = "Dodge everything!" },
    { group = "Talent spells", name = "Counterattack", id = 19306, level = 25, talent = true, desc = "Hit back and root after you parry.", when = "When it lights up after a parry.", kid = "Hit back and hold the enemy." },
  },
  buffs = {
    { name = "Aspect of the Hawk", id = 13165, self = true, accept = { "Aspect of the Hawk", "Aspect of the Monkey", "Aspect of the Cheetah", "Aspect of the Pack", "Aspect of the Beast", "Aspect of the Wild" }, short = "Missing: an Aspect", desc = "Keep an Aspect on: Monkey early, Hawk from level 10." },
  },
})
do local _, n = ...; if n then n.stage = "data:Class_Hunter" end end

-- WoW Forever additions (3.35.0): sources are Blizzard deep dives, talentsforever.com, wowtbc.gg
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
    local function TN(name, text) if not F.talentNotes[name] then F.talentNotes[name] = text end end
    A("Shots", "Aimed Shot", 20, "Now taught by your trainer, not a talent. A 2 second cast. 6 second cooldown, shared with Multi-Shot.", "A strong opener on a standing enemy.", "INV_Spear_07", "Forever change")
    A("Pet", "Call Pet", nil, "Named after your pet (for example Call Owl).", "To call your pet.", "Ability_Hunter_BeastCall")
    A("Utility", "Summon Hawk", 25, "A Forever talent. Check the current effect in your talent window.", "", "Ability_Hunter_Pet_Hawk")
    TN("Lone Wolf", "Forever: Marksmanship can play without a pet.")
    TN("Sniper Shot", "Forever: new Marksmanship shot. Check the current effect in your talent window.")
    TN("Strider Kick", "Forever: new Survival ability. Check the current effect in your talent window.")
  end
end

-- WoW Forever additions (3.35.3): sources are Blizzard deep dives, talentsforever.com, wowtbc.gg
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
    local function TN(name, text) if not F.talentNotes[name] then F.talentNotes[name] = text end end
  end
end

-- WoW Forever additions (3.35.5): sources are Blizzard deep dives, talentsforever.com, wowtbc.gg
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
    local function TN(name, text) if not F.talentNotes[name] then F.talentNotes[name] = text end end
  end
end
do local n = select(2, ...); if n and n.Mark then n.Mark("Data/Class_Hunter") end end

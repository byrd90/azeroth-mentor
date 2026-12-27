-- What to do next at your level: the leveling zones, class quests and dungeon levels the Home "Next steps" tile reads. Copied whole from the 4.6 data
-- (Data/Zones.lua LEVEL_PATH, Data/Content.lua DUNGEONS and CLASS_QUESTS). Classic data; Forever may change them. Loads only when Home needs it.
local ns = AzerothMentor5NS
local Core = {}
ns.NextData = Core
Core.LEVEL_PATH = {
  Alliance = {
    { 1, 10, "Your starting zone", "Elwynn Forest (Humans), Dun Morogh (Dwarves, Gnomes) or Teldrassil (Night Elves). Do every quest there." },
    { 10, 16, "Westfall", "From Goldshire, follow the road south-west out of Elwynn Forest. Sentinel Hill is the town.", nil, { [1429] = true } },
    { 10, 16, "Loch Modan", "From Kharanos, follow the road east through the big mountain tunnel. Thelsamar is the town.", nil, { [1426] = true } },
    { 10, 16, "Darkshore", "From Darnassus, go to Rut'theran Village (pink portal), then take the boat to Auberdine.", nil, { [1438] = true } },
    { 15, 22, "Redridge Mountains", "From Elwynn Forest, follow the road east. Lakeshire is the town by the lake." },
    { 18, 26, "Ashenvale", "Walk south from Darkshore on the road. Astranaar is the town on the lake island." },
    { 20, 28, "Duskwood", "From Elwynn Forest, take the road south over the bridge. Darkshire is the town in the east." },
    { 22, 30, "Wetlands", "From Loch Modan, take the road north-west through the tunnel. Or the boat from Auberdine to Menethil Harbor." },
    { 26, 33, "Hillsbrad Foothills", "From the Wetlands, cross the big bridge north (Thandol Span), go through Arathi to Southshore." },
    { 30, 38, "Arathi Highlands", "North of the Wetlands, over the big bridge. Refuge Pointe is your camp." },
    { 30, 38, "Desolace", "From Ashenvale or Stonetalon, go west. Nijel's Point is your town." },
    { 32, 42, "Stranglethorn Vale", "From Duskwood, follow the road south into the jungle. Rebel Camp is at the top, Booty Bay at the bottom." },
    { 35, 45, "Riverglades (Forever)", "New on Forever: a road off Redridge Mountains, or the ship from Tanaris. Farholde Keep is your town. Over 150 quests, with Ogres, Gnolls, Goblins and Murlocs.", true },
    { 45, 53, "Shen'dralas (Forever)", "New on Forever: ruins and centaur land between Mulgore and Desolace. It ties to Dire Maul, Razorfen Downs and Maraudon. Level range from one guide, needs an in-game check.", true },
    { 36, 45, "Dustwallow Marsh", "Take the boat from Menethil Harbor (Wetlands) to Theramore." },
    { 40, 47, "Tanaris", "A desert south of Thousand Needles. Gadgetzan is a goblin town (both sides welcome)." },
    { 40, 48, "Feralas", "Fly or sail to Feathermoon Stronghold (boat from the coast of western Feralas)." },
    { 44, 50, "The Hinterlands", "North of Hillsbrad. Aerie Peak (gryphon riders) is your town." },
    { 48, 55, "Un'Goro Crater", "From Tanaris, go west and ride down the long ramp. Marshal's Refuge is the camp." },
    { 48, 55, "Felwood", "North of Ashenvale on the road. Talonbranch Glade is your camp." },
    { 51, 58, "Western Plaguelands", "North of Hillsbrad and Alterac. Chillwind Camp is your camp." },
    { 53, 60, "Eastern Plaguelands, Winterspring, Silithus", "Light's Hope Chapel (Eastern Plaguelands), Everlook (Winterspring) and Cenarion Hold (Silithus) welcome both sides." },
    { 60, 60, "Mount Hyjal (Forever)", "New on Forever: an endgame questing zone. Darkwhisper Gorge is the way in. Hyjal Summit, a 20-player raid, is here.", true },
  },
  Horde = {
    { 1, 10, "Your starting zone", "Durotar (Orcs, Trolls), Mulgore (Tauren) or Tirisfal Glades (Undead). Do every quest there." },
    { 10, 20, "The Barrens", "From Razor Hill, walk west over the bridge out of Durotar. The Crossroads is the big town.", nil, { [1411] = true, [1412] = true } },
    { 10, 18, "Silverpine Forest", "From Brill, follow the road south out of Tirisfal Glades. The Sepulcher is the town.", nil, { [1420] = true } },
    { 16, 24, "Stonetalon Mountains", "From the Barrens, take the road west past the Crossroads into the mountains. Sun Rock Retreat is the town." },
    { 20, 28, "Ashenvale", "From the Barrens, take the road north from the Crossroads. Splintertree Post is your camp." },
    { 20, 30, "Hillsbrad Foothills", "From Silverpine Forest, keep going south-east. Tarren Mill is your town." },
    { 25, 33, "Thousand Needles", "From the south of the Barrens, ride down the Great Lift. Freewind Post is on top of the rocks." },
    { 30, 38, "Arathi Highlands", "East of Hillsbrad, through the hills. Hammerfall is your town." },
    { 30, 38, "Desolace", "From Stonetalon Mountains, go south-west. Shadowprey Village is by the sea." },
    { 32, 42, "Stranglethorn Vale", "Take the zeppelin from Orgrimmar (or Undercity) to Grom'gol Base." },
    { 35, 45, "Riverglades (Forever)", "New on Forever: take the ship from Tanaris to Powderfuse Port. Rog'mar is your town. Over 150 quests, with Ogres, Gnolls, Goblins and Murlocs.", true },
    { 45, 53, "Shen'dralas (Forever)", "New on Forever: ruins and centaur land between Mulgore and Desolace. It ties to Dire Maul, Razorfen Downs and Maraudon. Level range from one guide, needs an in-game check.", true },
    { 36, 45, "Dustwallow Marsh", "South-east of the Barrens. Brackenwall Village is your town." },
    { 40, 47, "Tanaris", "A desert south of Thousand Needles. Gadgetzan is a goblin town (both sides welcome)." },
    { 40, 48, "Feralas", "West of Thousand Needles. Camp Mojache is your town." },
    { 44, 50, "The Hinterlands", "North-east of Hillsbrad. Revantusk Village is by the sea." },
    { 48, 55, "Un'Goro Crater", "From Tanaris, go west and ride down the long ramp. Marshal's Refuge is the camp." },
    { 48, 55, "Felwood", "North of Ashenvale on the road. Bloodvenom Post is your camp." },
    { 51, 58, "Western Plaguelands", "East of Tirisfal Glades. The Bulwark is your camp." },
    { 53, 60, "Eastern Plaguelands, Winterspring, Silithus", "Light's Hope Chapel (Eastern Plaguelands), Everlook (Winterspring) and Cenarion Hold (Silithus) welcome both sides." },
    { 60, 60, "Mount Hyjal (Forever)", "New on Forever: an endgame questing zone. Darkwhisper Gorge is the way in. Hyjal Summit, a 20-player raid, is here.", true },
  },
}
Core.DUNGEONS = {
  { key = "rfc", name = "Ragefire Chasm", inst = 389, levels = "13-18", faction = "Horde",
    where = "Inside Orgrimmar, in the Cleft of Shadow. Alliance players can't easily get there.",
    bosses = { { "Taragaman the Hungerer", "He burns everyone near him. Casters, stand back." }, { "Jergosh the Invoker", "He curses and burns people. Just heal through it." }, { "Bazzalan", "Poison hurts over time. Heal the tank early." } },
    PRIEST = "Heal the tank. Fortitude on everyone before the first pull.", WARLOCK = "Damage, with Corruption and Curse of Agony on the pack. Hand out Healthstones." },
  { key = "wc", name = "Wailing Caverns", inst = 43, levels = "17-24", faction = "Both",
    where = "In The Barrens, in a cave under the oasis south-west of the Crossroads.",
    bosses = { { "Lady Anacondra", "She puts people to sleep. Kill her fast." }, { "Lord Cobrahn", "He turns into a big snake. Stay together." }, { "Mutanus the Devourer", "Last boss. He comes after the Disciple of Naralex event - stay close to the Disciple." } },
    PRIEST = "Heal. Keep mana for the long Disciple escort at the end.", WARLOCK = "Damage. It's a maze, so don't Fear enemies into new groups." },
  { key = "dm", name = "The Deadmines", inst = 36, levels = "18-23", faction = "Alliance",
    where = "In Westfall, under Moonbrook. Horde players have a long trip.",
    bosses = { { "Rhahk'Zor", "First boss. Easy. Kill him fast." }, { "Mr. Smite", "He stuns everyone and changes weapons. Heal right after the stun." }, { "Captain Greenskin", "Kill his helpers first." }, { "Edwin VanCleef", "Calls helpers when hurt. Kill them, then finish him." } },
    PRIEST = "Heal. Fortitude on everyone. Shield the tank on big pulls.", WARLOCK = "Damage. Voidwalker on Passive. Soulstone on the healer." },
  { key = "sfk", name = "Shadowfang Keep", inst = 33, levels = "22-30", faction = "Both",
    where = "In Silverpine Forest, the castle south of the Sepulcher.",
    bosses = { { "Baron Silverlaine", "Simple fight. Stay behind the tank." }, { "Commander Springvale", "He heals himself. Hit him hard when he casts." }, { "Archmage Arugal", "He teleports and throws Shadow Bolts. Heal everyone." } },
    PRIEST = "Heal. Shadow Protection helps against Arugal.", WARLOCK = "Damage. Curse of Agony on bosses, and Life Tap between pulls." },
  { key = "bfd", name = "Blackfathom Deeps", inst = 48, levels = "24-32", faction = "Both",
    where = "In Ashenvale, on the west coast (Zoram Strand). The entrance is under water: watch your breath bar.",
    bosses = { { "Ghamoo-ra", "Big turtle. Easy, just a lot of health." }, { "Twilight Lord Kelris", "He puts people to sleep. Heal the tank no matter what." }, { "Aku'mai", "Light the fires at the shrine first. Then the last boss comes." } },
    PRIEST = "Heal. Stay out of the water when you can.", WARLOCK = "Damage. Unending Breath on friends for the swim." },
  { key = "stocks", name = "The Stockade", inst = 34, levels = "22-30", faction = "Alliance",
    where = "Inside Stormwind City, by the canals. Alliance only.",
    bosses = { { "Targorr the Dread", "He hits harder when hurt. Finish him fast." }, { "Hamhock", "He heals friends. Kill him first." }, { "Bazil Thredd", "Last boss. Simple fight." } },
    PRIEST = "Heal. Prisoners come in groups, so save mana.", WARLOCK = "Damage. Don't Fear here: runners bring friends." },
  { key = "gnomer", name = "Gnomeregan", inst = 90, levels = "29-38", faction = "Alliance",
    where = "In Dun Morogh, west of Kharanos. It's a big place, so plan for a long run.",
    bosses = { { "Grubbis", "Kill the troggs that come with him." }, { "Electrocutioner 6000", "Lightning jumps between people. Spread out a little." }, { "Mekgineer Thermaplugg", "Bombs come out of the walls. Someone presses the buttons to stop them." } },
    PRIEST = "Heal. Many robots: Dispel Magic won't help, just heal.", WARLOCK = "Damage. Lots of mobs come at once, so stay near the tank." },
  { key = "rfk", name = "Razorfen Kraul", inst = 47, levels = "32-42", faction = "Horde",
    where = "In the south of The Barrens, in the thorny hills.",
    bosses = { { "Death Speaker Jargba", "He can control someone's mind. Don't hit your friend - wait." }, { "Agathelos the Raging", "Big boar. He gets angry when hurt. Heal the tank." }, { "Charlga Razorflank", "Last boss. She heals her friends. Kill them fast." } },
    PRIEST = "Heal. Psychic Scream is for emergencies only.", WARLOCK = "Damage. Curse of Agony on everything big." },
}
Core.CLASS_QUESTS = {
  WARLOCK = {
    { level = 10, name = "Voidwalker", icon = "Spell_Shadow_SummonVoidWalker", text = "Your trainer sends you to the demon teacher in your capital. The quest ends with 'The Binding': beat a Voidwalker and it's yours.", spots = { A = { 1453, "Gakin the Darkbinder" }, Scourge = { 1458, "Carendin Halgar" }, H = { 1454, "Gan'rul Bloodeye" } } },
    { level = 20, name = "Succubus", icon = "Spell_Shadow_SummonSuccubus", text = "'Devourer of Souls' starts at the same demon teacher. It sends you on a trip - bring a friend for the hard parts.", spots = { A = { 1453, "Gakin the Darkbinder" }, Scourge = { 1458, "Carendin Halgar" }, H = { 1454, "Gan'rul Bloodeye" } } },
    { level = 30, name = "Felhunter", icon = "Spell_Shadow_SummonFelHunter", text = "'Seeking Strahad': go to Strahad Farsan in Ratchet (The Barrens). Both factions use him.", spots = { All = { 1413, "Strahad Farsan" } } },
    { level = 40, name = "Felsteed (your horse)", icon = "Spell_Nature_Swiftness", text = "Strahad Farsan in Ratchet gives the Felsteed quest. It's your own class mount.", fnote = " Forever guides list level 40; check your trainer.", spots = { All = { 1413, "Strahad Farsan" } } },
    { level = 50, name = "Infernal (Inferno)", icon = "Spell_Shadow_SummonInfernal", text = "Class quest in Felwood: Kroshius' Infernal Core gives the Grimoire of Inferno (use it from level 50). Inferno needs an Infernal Stone. The Infernal obeys you for 5 minutes, then must be enslaved again." },
    { level = 60, name = "Dreadsteed and Doomguard", icon = "Ability_Mount_Dreadsteed", text = "Dreadsteed: Mor'zul Bloodbringer in Burning Steppes starts a long group quest (Scholomance and Dire Maul). Doomguard: the group quest Suppression gives the Grimoire of Doom (Ritual of Doom, level 60, needs a Demonic Figurine and 4 helpers).", spots = { All = { 1428, "Mor'zul Bloodbringer" } } },
  },
  PRIEST = {
    { level = 4, name = "Garments (robe test)", icon = "INV_Chest_Cloth_09", text = "Your starting-town Priest gives you a robe test: heal a hurt guard and give him Fortitude." },
    { level = 10, name = "Your race's first Priest spell", icon = "Spell_Holy_HolyBolt", text = "Visit any Priest trainer. They send you to your race's high priest in a capital to learn a special spell.", trainer = true },
    { level = 20, name = "Your race's second Priest spell", icon = "Spell_Holy_HolyBolt", text = "Same as level 10: a trainer sends you to your high priest.", fnote = " Forever changed some racial spells (guide notes).", trainer = true },
    { level = 52, name = "Cenarion Aid", icon = "INV_Misc_Gem_Pearl_04", text = "A Priest trainer in a capital starts it. It ends in Sunken Temple (Blood of Morphaz). Take the Blessed Prayer Beads." , trainer = true },
    { level = 60, name = "Benediction (staff)", icon = "INV_Staff_30", text = "A big raid quest: you need the Eye of Divinity first, then Eris Havenfire in Eastern Plaguelands." },
  },
}
do
  local Q = Core.CLASS_QUESTS
  Q.WARRIOR = {
    { level = 10, name = "Defensive Stance", icon = "Ability_Warrior_DefensiveStance", text = "Your Warrior trainer sends you on a quest for Defensive Stance: less damage taken and more threat. Tanks use it.", trainer = true },
    { level = 30, name = "Berserker Stance", icon = "Ability_Racial_Avatar", text = "A quest from your trainer opens Berserker Stance: more crits and Intercept and Pummel, but you take more damage.", trainer = true },
  }
  Q.ROGUE = {
    { level = 20, name = "Poisons", icon = "Ability_Poisons", text = "Your Rogue trainer starts a short quest that teaches you to make poisons. Use Instant or Crippling Poison on your weapons.", trainer = true },
  }
  Q.PALADIN = {
    { level = 12, name = "Redemption", icon = "Spell_Holy_Resurrection", text = "Teaches Redemption, to bring a friend back. Human and Dwarf: The Tome of Divinity. Undead: A Lesson in Divinity. Your trainer starts it.", trainer = true },
    { level = 20, name = "Verigan's Fist", side = "Alliance", icon = "INV_Hammer_05", text = "The Tome of Valor from your trainer, then The Test of Righteousness from Jordan Stilwell outside Ironforge. You get Sense Undead and a strong two-handed mace. Its materials come from the Deadmines, Shadowfang Keep and Blackfathom Deeps: bring a group.", trainer = true },
    { level = 20, name = "Wolfsbane", side = "Horde", icon = "INV_Sword_27", text = "The Undead Paladin quest Old Fire-Eye gives a strong weapon, the Horde answer to Verigan's Fist.", trainer = true, fnote = " From Forever guides; check with your trainer." },
    { level = 22, name = "Cloak of the Divine Storm", side = "Alliance", icon = "INV_Misc_Cape_02", text = "New on Forever: the quest A Strange Artifact gives this cloak.", fnote = " From one Forever guide; check the details in your game." },
    { level = 40, name = "Summon Warhorse (your mount)", icon = "Spell_Nature_Swiftness", text = "A class quest chain gives you your own Paladin mount at level 40. Ask your trainer in a capital.", trainer = true },
    { level = 60, name = "Charger (epic mount)", icon = "Ability_Mount_Charger", text = "A long group quest chain with Scholomance and Dire Maul for your level 60 mount.", fnote = " Check the details in your game." },
  }
  Q.DRUID = {
    { level = 10, name = "Bear Form", icon = "Ability_Racial_BearForm", text = "Your Druid trainer sends you on a quest for Bear Form: more health and armor, and you use Rage.", trainer = true },
    { level = 16, name = "Aquatic Form", icon = "Ability_Druid_AquaticForm", text = "A quest for Aquatic Form: swim fast in water.", trainer = true },
    { level = 20, name = "Cat Form", icon = "Ability_Druid_CatForm", text = "A quest for Cat Form: fast melee attacks with Energy and combo points.", trainer = true },
    { level = 30, name = "Travel Form", icon = "Ability_Druid_TravelForm", text = "A quest for Travel Form: run faster on the ground.", trainer = true },
    { level = 40, name = "Dire Bear Form", icon = "Ability_Racial_BearForm", text = "A quest for Dire Bear Form: a stronger Bear Form for tanking.", fnote = " Uses Classic guide notes; check your trainer on Forever.", trainer = true },
  }
  Q.SHAMAN = {
    { level = 4, name = "Earth Totem", icon = "Spell_Nature_StoneSkinTotem", text = "Your Shaman trainer sends you to fetch your first totem. It opens the Earth element.", trainer = true },
    { level = 10, name = "Fire Totem", icon = "Spell_Fire_SearingTotem", text = "A short quest opens the Fire element: Searing Totem and more.", trainer = true },
    { level = 20, name = "Water Totem", icon = "Spell_Frost_SummonWaterElemental", text = "A quest opens the Water element: Healing Stream and Mana Spring Totem.", trainer = true },
    { level = 30, name = "Air Totem and Reincarnation", icon = "Spell_Nature_InvisibilityTotem", text = "A quest opens the Air element. At 30 you also learn Reincarnation: buy an Ankh to use it.", trainer = true },
  }
end

-- ---- the steps (ported from the 4.6 Pages nextSteps): talent points, a class quest near your level, the zone you are in or a zone for your level, a dungeon in range ----
-- Reads only: nothing here runs until the Home page is drawn.
local function range(s) local a, b = tostring(s or ""):match("(%d+)%D+(%d+)"); return tonumber(a), tonumber(b) end
function Core.Steps(lvl, class, faction, zone, want)
  local out = {}
  want = want or {}
  local un = ns.Api.Num((ns.Api.Safe(_G.GetUnspentTalentPoints))) or 0
  if un > 0 and want.talents ~= false then out[#out + 1] = { kind = "talents", n = un, text = (un == 1 and "1 talent point" or (un .. " talent points")) .. " to spend. Open Talents." } end
  if want.quest ~= false then
    for _, q in ipairs((Core.CLASS_QUESTS or {})[class] or {}) do
      local dn = AzerothMentor5DB and AzerothMentor5DB.m and AzerothMentor5DB.m.questDone      -- quests ticked off in 4.6 (carried over by the migration)
      if q.level and (not q.side or q.side == faction) and q.level <= lvl and q.level > lvl - 8 and not (dn and dn["cq:" .. q.name]) then out[#out + 1] = { kind = "quest", text = "Quest: " .. q.name .. " (level " .. q.level .. ")." }; break end
    end
  end
  if want.zone ~= false then
    local here, others = zone or "", {}
    for _, z in ipairs((Core.LEVEL_PATH or {})[faction] or {}) do
      if lvl >= z[1] and lvl <= z[2] then
        local item = { kind = "zone", zone = z[3], text = "Questing: " .. z[3] .. ", levels " .. z[1] .. "-" .. z[2] .. "." }
        if here ~= "" and (here:find(z[3], 1, true) or z[3]:find(here, 1, true)) then item.text = "You're in " .. z[3] .. ", levels " .. z[1] .. "-" .. z[2] .. "."; table.insert(others, 1, item) else others[#others + 1] = item end
      end
    end
    if others[1] then out[#out + 1] = others[1] end
  end
  if want.dungeon ~= false then
    for _, d in ipairs(Core.DUNGEONS or {}) do
      local lo, hi = range(d.levels)
      if lo and lvl >= lo and lvl <= hi and (d.faction == "Both" or d.faction == nil or d.faction == faction) then out[#out + 1] = { kind = "dungeon", text = "Dungeon you can run: " .. d.name .. " (" .. d.levels .. ")." }; break end
    end
  end
  return out
end

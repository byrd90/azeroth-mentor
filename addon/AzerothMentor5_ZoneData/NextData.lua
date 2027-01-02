-- What to do next at your level: the leveling zones, class quests and dungeon levels the Home "Next steps" tile reads. Copied whole from the 4.6 data
-- (Data/Zones.lua LEVEL_PATH, Data/Content.lua DUNGEONS and CLASS_QUESTS). 5.0.837: zone and dungeon levels are WoW Forever's. Loads only when Home needs it.
local ns = AzerothMentor5NS
local Core = {}
ns.NextData = Core
Core.LEVEL_PATH = {
  Alliance = {
    { 1, 10, "Your starting zone", "Elwynn Forest (Humans), Dun Morogh (Dwarves, Gnomes) or Teldrassil (Night Elves). Do every quest there." },
    { 1, 12, "Zephras Isle", "The Skyborne of both sides start here, on a floating island. Do every quest, then go to your side's level 10 zones." },
    { 10, 18, "Westfall", "From Goldshire, follow the road south-west out of Elwynn Forest. Sentinel Hill is the town.", nil, { [1429] = true } },
    { 10, 18, "Loch Modan", "From Kharanos, follow the road east through the big mountain tunnel. Thelsamar is the town.", nil, { [1426] = true } },
    { 11, 19, "Darkshore", "From Darnassus, go to Rut'theran Village (pink portal), then take the boat to Auberdine.", nil, { [1438] = true } },
    { 15, 25, "Redridge Mountains", "From Elwynn Forest, follow the road east. Lakeshire is the town by the lake." },
    { 19, 30, "Ashenvale", "Walk south from Darkshore on the road. Astranaar is the town on the lake island." },
    { 19, 30, "Duskwood", "From Elwynn Forest, take the road south over the bridge. Darkshire is the town in the east." },
    { 20, 30, "Wetlands", "From Loch Modan, take the road north-west through the tunnel. Or the boat from Auberdine to Menethil Harbor." },
    { 20, 31, "Hillsbrad Foothills", "From the Wetlands, cross the big bridge north (Thandol Span), go through Arathi to Southshore." },
    { 30, 40, "Arathi Highlands", "North of the Wetlands, over the big bridge. Refuge Pointe is your camp." },
    { 30, 39, "Desolace", "From Ashenvale or Stonetalon, go west. Nijel's Point is your town." },
    { 30, 44, "Stranglethorn Vale", "From Duskwood, follow the road south into the jungle. Rebel Camp is at the top, Booty Bay at the bottom." },
    { 36, 44, "Riverglades", "New: a road off Redridge Mountains, or the ship from Tanaris. Farholde Keep is your town. Over 150 quests, with Ogres, Gnolls, Goblins and Murlocs.", true },
    { 38, 45, "Shen'dralas", "New: ruins and centaur land between Mulgore and Desolace. It ties to Dire Maul, Razorfen Downs and Maraudon.", true },
    { 36, 45, "Badlands", "East of Loch Modan, through the south gate. Dry hills with dwarves, ogres and troggs." },
    { 36, 43, "Dustwallow Marsh", "Take the boat from Menethil Harbor (Wetlands) to Theramore." },
    { 40, 50, "Tanaris", "A desert south of Thousand Needles. Gadgetzan is a goblin town (both sides welcome)." },
    { 41, 52, "Feralas", "Fly or sail to Feathermoon Stronghold (boat from the coast of western Feralas)." },
    { 41, 49, "The Hinterlands", "North of Hillsbrad. Aerie Peak (gryphon riders) is your town." },
    { 48, 55, "Un'Goro Crater", "From Tanaris, go west and ride down the long ramp. Marshal's Refuge is the camp." },
    { 47, 54, "Felwood", "North of Ashenvale on the road. Talonbranch Glade is your camp." },
    { 48, 57, "Western Plaguelands", "North of Hillsbrad and Alterac. Chillwind Camp is your camp." },
    { 54, 60, "Eastern Plaguelands, Winterspring, Silithus", "Light's Hope Chapel (Eastern Plaguelands), Everlook (Winterspring) and Cenarion Hold (Silithus) welcome both sides." },
    { 55, 60, "Mount Hyjal", "New: an endgame questing zone. Darkwhisper Gorge is the way in. Hyjal Summit, a 20-player raid, is here.", true },
  },
  Horde = {
    { 1, 10, "Your starting zone", "Durotar (Orcs, Trolls), Mulgore (Tauren) or Tirisfal Glades (Undead). Do every quest there." },
    { 1, 12, "Zephras Isle", "The Skyborne of both sides start here, on a floating island. Do every quest, then go to your side's level 10 zones." },
    { 10, 25, "The Barrens", "From Razor Hill, walk west over the bridge out of Durotar. The Crossroads is the big town.", nil, { [1411] = true, [1412] = true } },
    { 10, 20, "Silverpine Forest", "From Brill, follow the road south out of Tirisfal Glades. The Sepulcher is the town.", nil, { [1420] = true } },
    { 15, 25, "Stonetalon Mountains", "From the Barrens, take the road west past the Crossroads into the mountains. Sun Rock Retreat is the town." },
    { 19, 30, "Ashenvale", "From the Barrens, take the road north from the Crossroads. Splintertree Post is your camp." },
    { 20, 31, "Hillsbrad Foothills", "From Silverpine Forest, keep going south-east. Tarren Mill is your town." },
    { 24, 35, "Thousand Needles", "From the south of the Barrens, ride down the Great Lift. Freewind Post is on top of the rocks." },
    { 30, 40, "Arathi Highlands", "East of Hillsbrad, through the hills. Hammerfall is your town." },
    { 30, 39, "Desolace", "From Stonetalon Mountains, go south-west. Shadowprey Village is by the sea." },
    { 30, 44, "Stranglethorn Vale", "Take the zeppelin from Orgrimmar (or Undercity) to Grom'gol Base." },
    { 36, 44, "Riverglades", "New: take the ship from Tanaris to Powderfuse Port. Rog'mar is your town. Over 150 quests, with Ogres, Gnolls, Goblins and Murlocs.", true },
    { 38, 45, "Shen'dralas", "New: ruins and centaur land between Mulgore and Desolace. It ties to Dire Maul, Razorfen Downs and Maraudon.", true },
    { 36, 45, "Badlands", "Far east of the Eastern Kingdoms, above Searing Gorge. Kargath is your town." },
    { 36, 43, "Dustwallow Marsh", "South-east of the Barrens. Brackenwall Village is your town." },
    { 40, 50, "Tanaris", "A desert south of Thousand Needles. Gadgetzan is a goblin town (both sides welcome)." },
    { 41, 52, "Feralas", "West of Thousand Needles. Camp Mojache is your town." },
    { 41, 49, "The Hinterlands", "North-east of Hillsbrad. Revantusk Village is by the sea." },
    { 48, 55, "Un'Goro Crater", "From Tanaris, go west and ride down the long ramp. Marshal's Refuge is the camp." },
    { 47, 54, "Felwood", "North of Ashenvale on the road. Bloodvenom Post is your camp." },
    { 48, 57, "Western Plaguelands", "East of Tirisfal Glades. The Bulwark is your camp." },
    { 54, 60, "Eastern Plaguelands, Winterspring, Silithus", "Light's Hope Chapel (Eastern Plaguelands), Everlook (Winterspring) and Cenarion Hold (Silithus) welcome both sides." },
    { 55, 60, "Mount Hyjal", "New: an endgame questing zone. Darkwhisper Gorge is the way in. Hyjal Summit, a 20-player raid, is here.", true },
  },
}
-- every dungeon of WoW Forever with the levels it is for (5.0.837, January 2027)
Core.DUNGEONS = {
  { name = "Ragefire Chasm", levels = "13-18", faction = "Horde" },
  { name = "Hall of Thanes", levels = "13-20", faction = "Alliance" },
  { name = "Ruins of Lordaeron", levels = "15-22", faction = "Horde" },
  { name = "Wailing Caverns", levels = "15-24" },
  { name = "The Deadmines", levels = "17-26", faction = "Alliance" },
  { name = "Shadowfang Keep", levels = "20-30" },
  { name = "Blackfathom Deeps", levels = "24-32" },
  { name = "The Stockade", levels = "24-32", faction = "Alliance" },
  { name = "Excavation Site: Wetlands", levels = "26-33" },
  { name = "City of Dalaran", levels = "28-35" },
  { name = "Gnomeregan", levels = "29-38", faction = "Alliance" },
  { name = "Razorfen Kraul", levels = "29-38" },
  { name = "Scarlet Monastery: Graveyard", levels = "30-38" },
  { name = "Scarlet Monastery: Library", levels = "33-41" },
  { name = "The Drowned City", levels = "35-42" },
  { name = "Scarlet Monastery: Armory", levels = "36-44" },
  { name = "Razorfen Downs", levels = "37-46" },
  { name = "Scarlet Monastery: Cathedral", levels = "38-46" },
  { name = "Krol'dok Stronghold", levels = "40-47" },
  { name = "Uldaman", levels = "41-51" },
  { name = "Zul'Farrak", levels = "44-54" },
  { name = "Maraudon", levels = "46-55" },
  { name = "Alcaz Prison", levels = "48-55" },
  { name = "Sunken Temple", levels = "50-60" },
  { name = "Blackrock Depths", levels = "52-60" },
  { name = "Dire Maul: East", levels = "54-60" },
  { name = "Blackmaw Hold", levels = "55-60" },
  { name = "Lower Blackrock Spire", levels = "55-60" },
  { name = "Dire Maul: West and North", levels = "56-60" },
  { name = "Scholomance", levels = "58-60" },
  { name = "Stratholme", levels = "58-60" },
  { name = "Shaper's Terrace", levels = "58-60" },
  { name = "Upper Blackrock Spire", levels = "59-60" },
}
-- 5.0.838: the class quests of WoW Forever (public lists, January 2027)
Core.CLASS_QUESTS = {
  WARLOCK = {
    { level = 1, name = "Imp", icon = "Spell_Shadow_SummonImp", text = "A short quest in your starting zone gives your first demon." },
    { level = 10, name = "Voidwalker", icon = "Spell_Shadow_SummonVoidWalker", text = "Gakin the Darkbinder (Stormwind), Gan'rul Bloodeye (Orgrimmar) or Carendin Halgar (Undercity). It ends with The Binding: beat a Voidwalker and it is yours.", spots = { A = { 1453, "Gakin the Darkbinder" }, Scourge = { 1458, "Carendin Halgar" }, H = { 1454, "Gan'rul Bloodeye" } } },
    { level = 20, name = "Succubus and Incubus", icon = "Spell_Shadow_SummonSuccubus", text = "Devourer of Souls, from the same demon teacher. You learn both demons. Bring a friend for the hard parts.", spots = { A = { 1453, "Gakin the Darkbinder" }, Scourge = { 1458, "Carendin Halgar" }, H = { 1454, "Gan'rul Bloodeye" } } },
    { level = 20, name = "Orb of Soran'ruk", icon = "INV_Misc_Orb_04", text = "Doan Karhan, near Camp Taurajo in the Barrens. Fragments from Blackfathom Deeps and Shadowfang Keep give an off-hand orb or a staff." },
    { level = 30, name = "Felhunter", icon = "Spell_Shadow_SummonFelHunter", text = "Seeking Strahad: go to Strahad Farsan in Ratchet (The Barrens). Both sides use him.", spots = { All = { 1413, "Strahad Farsan" } } },
    { level = 40, name = "Felsteed (your horse)", icon = "Spell_Nature_Swiftness", text = "The Warlock trainer in your capital starts it. It is your own class mount.", trainer = true },
    { level = 50, name = "Infernal", icon = "Spell_Shadow_SummonInfernal", text = "What Niby Commands, from Niby the Almighty in Felwood, gives the Grimoire of Inferno. The Infernal obeys you for 5 minutes, then you need Subjugate Demon to keep it." },
    { level = 60, name = "Doomguard", icon = "Spell_Shadow_AntiMagicShell", text = "The Prison's Bindings, from Daio the Decrepit in the Blasted Lands, teaches Ritual of Doom. It needs a group." },
    { level = 60, name = "Dreadsteed", icon = "Ability_Mount_Dreadsteed", text = "Mor'zul Bloodbringer in Burning Steppes starts a long group chain that ends in Dire Maul.", spots = { All = { 1428, "Mor'zul Bloodbringer" } } },
  },
  PRIEST = {
    { level = 4, name = "Garments (a robe)", icon = "INV_Chest_Cloth_09", text = "Your starting-town Priest: heal a hurt guard and give him Fortitude. You get a robe." },
    { level = 10, name = "Your race's first spell", icon = "Spell_Holy_HolyBolt", text = "Human: Divine Grace. Dwarf: Desperate Prayer. Gnome: Confounding Flash. Night Elf: Starshards. Troll: Hex of Weakness. Undead: Touch of Weakness. Any Priest trainer sends you to the teacher in your capital.", trainer = true },
    { level = 20, name = "Your race's second spell", icon = "Spell_Holy_HolyBolt", text = "Human: Feedback. Dwarf: Chastise. Gnome: Contingency Plan. Night Elf: Elune's Grace. Troll: Shadowguard. Undead: Dark Sacrifice. Same teacher as level 10. Every Priest also trains Fear Ward and Devouring Plague now.", trainer = true },
    { level = 50, name = "Cenarion Aid", icon = "INV_Misc_Gem_Pearl_04", text = "A Priest trainer in a capital starts it. It ends in Sunken Temple (Blood of Morphaz).", trainer = true },
    { level = 60, name = "Benediction (staff)", icon = "INV_Staff_30", text = "A big raid quest: you need the Eye of Divinity first, then Eris Havenfire in Eastern Plaguelands." },
  },
  WARRIOR = {
    { level = 10, name = "Defensive Stance", icon = "Ability_Warrior_DefensiveStance", text = "A short chain for your race, from your trainer. You learn Defensive Stance, Taunt and Sunder Armor.", trainer = true },
    { level = 20, name = "Fire Hardened Mail", icon = "INV_Chest_Chain_07", text = "Yorus Barleybrew in Lakeshire. A shield first, then a mail chest. You need a Vial of Phlogiston from Razorfen Kraul.", side = "Alliance" },
    { level = 20, name = "Brutal Armor", icon = "INV_Chest_Chain_07", text = "Ruga Ragetotem in Camp Taurajo. A shield first, then a mail chest. You need a Vial of Phlogiston from Razorfen Kraul.", side = "Horde" },
    { level = 30, name = "Berserker Stance", icon = "Ability_Racial_Avatar", text = "The Affray, from Klannoc Macleod on Fray Island (off the Barrens coast): an arena fight. It opens Berserker Stance and Intercept.", trainer = true },
    { level = 30, name = "Whirlwind weapon", icon = "INV_Axe_09", text = "The Windwatcher, from Klannoc Macleod, then Bath'rah in the Alterac Mountains. The last fight is a level 40 elite: bring friends." },
  },
  ROGUE = {
    { level = 10, name = "Blade of Cunning", icon = "INV_Weapon_ShortBlade_05", text = "Your trainer in the first town sends you on a stealth quest. You get a dagger.", trainer = true },
    { level = 20, name = "Poisons", icon = "Ability_Poisons", text = "Mathias and the Defias, from Master Mathias Shaw in Stormwind. You need Pick Pocket and Lockpicking 75.", side = "Alliance" },
    { level = 20, name = "Poisons", icon = "Ability_Poisons", text = "The Shattered Salute, from Shenthul in the Cleft of Shadow, Orgrimmar. You need Pick Pocket and Lockpicking 75.", side = "Horde" },
  },
  PALADIN = {
    { level = 12, name = "Redemption", icon = "Spell_Holy_Resurrection", text = "Brings a friend back to life. Human and Dwarf: The Tome of Divinity. Undead: A Lesson in Divinity. Your trainer starts it.", trainer = true },
    { level = 20, name = "Verigan's Fist", icon = "INV_Hammer_05", text = "The Tome of Valor, then The Test of Righteousness from Jordan Stilwell outside Ironforge. A strong two-handed mace. The materials come from dungeons: bring a group.", side = "Alliance", trainer = true },
    { level = 20, name = "Wolfsbane", icon = "INV_Sword_27", text = "Diplomatic Incident, from Danitha Morr at Bandarion Keep, leads to Old Fire-Eye and this weapon.", side = "Horde" },
    { level = 22, name = "Cloak of the Divine Storm", icon = "INV_Misc_Cape_02", text = "New: A Strange Artifact, from the orb in the Tower of Althalaxx, Darkshore.", side = "Alliance" },
    { level = 40, name = "Warhorse (your mount)", icon = "Spell_Nature_Swiftness", text = "The Tome of Nobility: your trainer sends you to Duthorian Rall in Stormwind.", side = "Alliance", trainer = true },
    { level = 40, name = "Warhorse (your mount)", icon = "Spell_Nature_Swiftness", text = "Undead Paladins have their own Warhorse at level 40. Ask your trainer.", side = "Horde", trainer = true },
    { level = 60, name = "Charger (epic mount)", icon = "Ability_Mount_Charger", text = "Lord Grayson Shadowbreaker in Stormwind starts a long group chain.", side = "Alliance" },
    { level = 60, name = "Charger (epic mount)", icon = "Ability_Mount_Charger", text = "Undead Paladins have a Forsaken Charger at level 60. Ask your trainer.", side = "Horde", trainer = true },
  },
  DRUID = {
    { level = 10, name = "Bear Form", icon = "Ability_Racial_BearForm", text = "Your trainer sends you to Moonglade to meet the Great Bear Spirit.", trainer = true },
    { level = 14, name = "Cure Poison", icon = "Spell_Nature_NullifyPoison", text = "Heal poisoned animals. Your trainer starts it. You can skip it: Abolish Poison comes at 26.", trainer = true },
    { level = 16, name = "Aquatic Form", icon = "Ability_Druid_AquaticForm", text = "A Lesson to Learn, from your trainer. Two pendant halves, then you swim fast.", trainer = true },
    { level = 20, name = "Cat Form", icon = "Ability_Druid_CatForm", text = "New quest: The Great Cat Spirit in the south of Moonglade (44, 73). You fetch three relics from the Stormrage Barrow Dens." },
  },
  SHAMAN = {
    { level = 4, name = "Earth Totem", icon = "Spell_Nature_StoneSkinTotem", text = "Call of Earth, in your starting zone. It opens Stoneskin Totem.", trainer = true },
    { level = 10, name = "Fire Totem", icon = "Spell_Fire_SearingTotem", text = "Call of Fire: Kranal Fiss in the Barrens, or Bruegs Kindleborn in Dun Morogh for Dwarves. It opens Searing Totem.", trainer = true },
    { level = 20, name = "Water Totem", icon = "Spell_Frost_SummonWaterElemental", text = "Call of Water: Brine in the southern Barrens, or Hervdana in the Wetlands for Dwarves. It opens Healing Stream Totem.", trainer = true },
    { level = 30, name = "Air Totem", icon = "Spell_Nature_InvisibilityTotem", text = "Call of Air: Prate Cloudseer in Thousand Needles, or Veyric Thundervein in Arathi for Dwarves.", trainer = true },
    { level = 30, name = "The Tempest's Weapons", icon = "INV_Hammer_04", text = "New: follows Call of Air. A choice of weapon, and you need the last boss of Razorfen Kraul. Plan it for the late 30s, with a group." },
  },
  HUNTER = {
    { level = 10, name = "Taming the Beast", icon = "Ability_Hunter_BeastTaming", text = "Your trainer gives you a Taming Rod. Tame three beasts one after the other, then you learn Tame Beast for real.", trainer = true },
  },
  MAGE = {
    { level = 10, name = "Ley Orb or Staff", icon = "INV_Staff_13", text = "A short chain from Jennea Cannon (Stormwind), Bink (Ironforge), Anastasia Hartwell (Undercity) or Un'Thuwa (Durotar)." },
    { level = 15, name = "Mage robes", icon = "INV_Chest_Cloth_38", text = "Two chains, at 15 and 26: Jennea Cannon in Stormwind or Anastasia Hartwell in Undercity." },
    { level = 30, name = "Mage's Wand", icon = "INV_Wand_07", text = "Tabetha in Dustwallow Marsh. A choice of three wands. You need the Scarlet Monastery Library." },
    { level = 35, name = "Celestial Power", icon = "INV_Misc_Orb_02", text = "Tabetha again: an orb or a staff." },
    { level = 60, name = "Polymorph: Pig", icon = "Spell_Magic_PolymorphPig", text = "Fragmented Magic, from Archmage Xylem in Azshara." },
    { level = 60, name = "Conjure Water (Rank 7)", icon = "INV_Drink_18", text = "Arcane Refreshment, from Lorekeeper Lydros in Dire Maul." },
  },
}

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
        local item = { kind = "zone", zone = z[3], mid = (z[1] + z[2]) / 2, text = "Questing: " .. z[3] .. ", levels " .. z[1] .. "-" .. z[2] .. "." }
        if here ~= "" and (here:find(z[3], 1, true) or z[3]:find(here, 1, true)) then item.text = "You're in " .. z[3] .. ", levels " .. z[1] .. "-" .. z[2] .. "."; item.here = true end
        others[#others + 1] = item
      end
    end
    -- 5.0.837: the zone you stand in, else the one whose middle is nearest to your level (it took the first in the list, often one you are nearly done with)
    local pick, pm
    for _, it in ipairs(others) do if it.here then pick = it; break end; local m = math.abs(it.mid - lvl); if not pm or m < pm then pick, pm = it, m end end
    if pick then out[#out + 1] = pick end
  end
  if want.dungeon ~= false then
    local best, bm      -- the one whose middle is nearest to your level
    for _, d in ipairs(Core.DUNGEONS or {}) do
      local lo, hi = range(d.levels)
      if lo and lvl >= lo and lvl <= hi and (d.faction == nil or d.faction == faction) then local m = math.abs((lo + hi) / 2 - lvl); if not bm or m < bm then best, bm = d, m end end
    end
    if best then out[#out + 1] = { kind = "dungeon", text = "Dungeon you can run: " .. best.name .. " (" .. best.levels .. ")." } end
  end
  return out
end

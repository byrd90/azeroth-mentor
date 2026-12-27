-- Core/TestFixes: what each feature needs from the owner, and which fixes are waiting for a retest.
-- Row = { area, feature, key = the window key whose opening should ask "did this work?", need = what you have to do to test it }.
-- (The builds that fixed things are in TestData.lua, ns.TestFixed.) The need text shows when you hover a feature name in the test window.
local ns = AzerothMentor5NS
ns.TestFixes = {
  { "tames", "5.0 Your target: can you tame it?", key = "tames", need = "On a Hunter: target a beast, then open the Beast notebook. The Target tab should say whether you can tame it." },
  { "legacy", "5.0 Legacy points seen on your characters: class levels and crafts", key = "legacy", need = "Open Camping and Legacy and check the Legacy tab against what you know of your characters." },
  { "legacy", "5.0 Spelunker dungeon list with ticks from your achievements", key = "legacy", need = "Open the Spelunker tab: dungeons you have the achievement for should be ticked." },
  { "account", "5.0 Window with what, where and who filters", key = "account", need = "Open Account items, visit your bank and mailbox on each character once, then try the what / where / who filters." },
  { "custom", "5.0 Your own lines on the Before you go card", key = "custom", need = "Open My reminders, add an item-count or buff-missing line and check the Before you go card shows it." },
  { "profiles", "5.0 Save every setting and module switch under a name", key = "profiles", need = "Open Profiles, save one, change a setting, then Use the profile and see the setting come back." },
  { "bags", "5.0 Using an item from the list in combat", key = "bags", need = "Open /am5 bags, click Healing potions (or Drinks), then start a fight and right-click a potion in the list. It should be used with no error, and the count should drop." },
  { "bags", "5.0 A list asked for in combat opens when combat ends", key = "bags", need = "In combat, click a tile that is not open: a message says it opens when combat ends. Leave combat: the list should open by itself." },
  { "bags", "5.0 Open with /am5 bags, a key binding, or the bag key (with or instead of your bags)", key = "bags", need = "Settings > Compact bags > Open with the bag key: try With my bags and Instead of my bags, press B each time, and check the All bags button still opens your normal bags." },
  { "c5win", "Move button and grid", need = "Press Move on a window: every open Mentor window should show a move frame." },
  { "c5win", "Options popup (...)", need = "Press ... on any window and change Size, Opacity, Collapse, Lock." },
}
-- window or card key (a card is "card_" + key; give it without "card_") -> the test area it belongs to. Opening one asks about that area's features (Test windows > Ask me).
ns.TestKeys = {
  bagreview = "items", makeroom = "items", bags = "bags", sell = "items", altitems = "items", upgrades = "gear", buyplan = "vendor", vendorlookup = "vendor",
  lab = "lab", combat = "combat", combatrecap = "combat", nemesis = "combat", enemyplayer = "alerts", checks = "checks", stones = "warlock", reminders = "remind", readybar = "checks", trainer = "trainer", talents = "talents",
  tames = "tames", classguide = "classguide", keys = "keys", keyboard = "keys", professions = "professions", fishpanel = "fishing", fishguide = "fishing", fishkey = "fishing", fishlog = "fishing",
  lootcard = "loot", lootleft = "loot", lootroll = "rollwin", places = "places", arrow = "places", mail = "mail", mailpanel = "mail", mailbox = "mail", mailpick = "mail", mailmore = "mail",
  pvpzone = "pvpzone", dungeonbar = "dungeonbar", pet = "pet", petcare = "pet", party = "party", addons = "addons", addonspecs = "addons", setup = "setup", guide = "setup", gem = "gems",
  autoask = "autoask", setupoffer = "autoask", custom = "custom", profiles = "profiles", legacy = "legacy", account = "account", stats = "stats", journal = "journal", coach = "coach", coachtarget = "coach",
  improve = "improve", bestfor = "bestfor", track = "track", rolltrack = "rolltrack", dropup = "dropup", boosts = "boosts", history = "history", dothint = "dothint", castwatch = "castwatch", sleepbag = "sleepbag", healorder = "heal", deadvice = "disenchant",
}
ns.TestKeyPrefix = { lab_ = "lab", craft_ = "crafts" }
ns.Mark("Core/TestFixes")

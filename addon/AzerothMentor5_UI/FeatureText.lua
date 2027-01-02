-- Module feature lists (the plain-language "what it does" lines shown on a module's page, the Roadmap and the search). Kept out of the core so it costs nothing at login; Modules.lua loads this on first use.
local ns = AzerothMentor5NS
ns.FeatureText = {
  items = { "Bag review", "Sell coin", "Make room", "Keep / alt groups", "Coin on bag items", "Collection items", "Other characters card" },
  bags = { "One tile per kind of item: drinks, food, healing and mana potions, potions and buffs, bandages, reagents, ammo, professions, quest items, gear, keys and keepers, bags, junk, other", "Hover a tile: a card with everything of that kind and how many", "Click a tile: its real bag slots (right-click uses, drag moves, Shift-click links), safe in combat", "Open with /am5 bags, a key binding, or the bag key (with or instead of your bags)", "Three looks to pick from: Prism tiles, Icon squares, Rows" },
  gear = { "Quest reward card: compares your choices and says which to take", "Upgrade line in tooltips", "Why lines", "Stat values", "Arrow on bag items", "BoE / SB badge on bag items", "Need/Greed on rolls", "Vendor and loot arrows", "Party chat line" },
  groupwins = { "Group wins dock card: who won each group roll, with Need or Greed and the roll", "History of every group roll: day, time, item, winner, how, who else rolled, group and content", "Wins per player, copyable as text" },
  upgrades = { "Upgrades this session dock card", "History of every upgrade: day, time, item, slot, change, group, content and where it came from", "Copy the history as text", "Equip card: gear in your bags that beats what you wear, one click to put it on (never automatic, never in a fight)" },
  chat = { "Chat window with Claude Code on your PC: type, press Enter", "Transcript kept between sessions", "Reply line in your normal chat", "Helper light: connected, waiting, not connected", "Record: Claude looks at pictures of a problem", "Snip: send a piece of your screen with your message", "Reload button when a new version is ready" },
  rollwin = { "Mentor's own roll window in place of the game's (off when another addon draws one, unless you say so)", "Item, level, slot, bind type and the stats against what you wear", "Upgrade verdict and which button to press", "Stays open after you choose: what the group chose, roll numbers, who is left, the winner", "Disenchant result line", "Time bar" },
  vendor = { "Shopping card (bags, ammo, food, reagents)", "Quest buys at vendors", "Coin over quest vendors' nameplates", "Vendor lookups for items", "Alt-click buys a whole stack at a vendor" },
  loot = { "Last loot card", "Gold looted", "Where it came from", "Left-behind loot pop-up", "Left-behind window: modes, merged rows, close timer" },
  world = { "Quest item glow keeper", },
  places = { "Nearest bank, auction house, flight master, inn, mailbox, repair, class trainer and more", "Lead-me-there arrow with the game's map pin", "Party arrow (follows the nearest group member)", "Arrow follows my group (off by default)", "Party arrows shrink as the group grows", "Arrow colour, size and text", "Places you find by using them (repair, bank, auction house, flight master, mailbox)" },
  mapicons = { "Bank, Auction House, mailbox, inn, flight master, repair and more on the world map", "Class trainers with class icons, profession trainers with profession icons", "The same places on the minimap when they are close", "Point at an icon: a vendor's goods, what a trainer teaches and what you can learn, what is in your mailbox and bank", "Only your own professions and class, or all", "Click an icon for an arrow to it", "A button on the map picks what it shows", "Leaves a kind to Questie or Polestar when they already draw it" },
  wanted = { "Alt-click an item to ask your other characters for it", "A card on the character that has it: what to send, to whom, in which bags, bank or mail", "Knows who can make it, once that character opened the profession", "Item tooltips say which character's profession guide needs it", "A letter you send counts it off" },
  alerts = { "Enemy player card", "Sound choice", "Sound and card when an enemy player targets you", "Enemy history: how often you have seen each player", "Nemesis: players who killed you are marked and alerted (in Combat)" },
  mail = { "Saved list: items remembered per character, added when Send opens", "New-mail card", "Mail inbox in place of the game's, Take all", "Click a letter to open it and see its attachments; right-click collects it", "Letter contents window placement (beside, below or above the mailbox)", "Multi-letter send", "Remembered subject" },
  trainer = { "Trainer notebook (written at the trainer)", "Trainer card: learn now, cost, next", "Order numbers and save-up marks on the trainer window", "Trainer window", "Demon trainer card and Grimoire list" },
  fishing = { "Fishing session panel", "Fishing guide", "Fishing key window (set key, mouse buttons)", "Fishing log card", "Fishing button and key (equip pole, lure, cast, reel in)", "Fishing sounds, louder splash and bobber mark" },
  checks = { "Before-you-go card", "One switch per check line", "Ready? bar", "Soulstone lines", "Upgrade and mail lines", "Chip click", "Trainer line", "Reminders card", "Supplies card", "Wrong-stats line", "Bag space: junk total and the cheapest items to free a slot" },
  pet = { "Card: pet dead or not out", "Feed and mend card (Hunter)", "Warning on enemy tooltips", "Pet food lines on item tooltips", "Feed Pet macro and food order", "Summon button on the pet card" },
  dungeonbar = { "Boss portraits in order inside a dungeon", "Kills noticed by itself", "Boss loot on hover", "Mark a boss by hand" },
  druid = { "Buttons for every form you know, and an Auto button that picks one", "Your mana in Cat and Bear Form, with a mark for every shift you can pay", "Your energy and rage, and your cooldowns as icons", "Free casts (Clearcasting)", "How long your heals still run on each friend", "Innervate button for the healer, lights up when their mana is low" },
  revive = { "A button the moment a party member dies", "Works in a fight for spells that can be cast there", "Cannot revive? See who can, ask them, find the body" },
  travel = { "When the next boat or zeppelin leaves", "When you arrive", "Learns each ship from your own rides" },
  pvpzone = { "Who holds this zone", "Your PvP flag", "Sanctuary and town notes" },
  addons = { "Turn addons on and off (with what they need)", "Sets: save and apply", "Needs-a-reload list", "Measure memory", "CPU unit: percent or milliseconds", "CPU per addon", "A set for each spec or this character", "Sections by suite, fold all / open all", "Blizzard addons (shown on request)", "Search by name, title or author", "Filters: On demand, Out of date, Problems", "Addon report (copyable) with switch log", "Scope: this character or all characters", "Clear errors", "FPS and latency history", "Row size: small or big" },
  errorlog = { "Writes down Lua errors from every addon and passes them on", "Mute one error or a whole addon", "Problems ranking of slow or broken addons", "Frame rate and latency over time" },
  professions = { "Skills, points, recipes and what is ready", "Next list: what to train, craft or get now", "One window, a tile per profession", "All-professions overview", "Craft now, colours, materials", "Next trainer step", "Arrow to the trainer", "Buy tags at vendors (Buy 12 / Enough)", "Buy-here window at vendors", "Side panel beside the profession window", "Tags on the recipe list (MAKE NOW, LATER, KEEP, SELL, ON GEAR)", "Profession chat: trade chat offers and requests (coming soon)", "Bolts first, sources, KEEP, SELL, NEXT, TOTAL lines" },
  qol = { "Space accepts, continues and completes quests", "Open bags at vendors", "Hide the big zone name", "Keep sound playing in the background", "Release by itself in battlegrounds", "Hide the red error text", "Zoom the camera out farther", "Skip cinematics and movies", "Get off your mount when an action needs it", "Turn down trades from strangers", "Accept summons by itself", "Turn down guild invites from strangers", "Turn down duels from strangers", "Accept resurrections by itself", "Sell-junk button at vendors", "Sell junk by itself (off until you switch it on)", "Repair by itself", "Accept friends' invites", "Accept and turn in quests (stops at reward choices)", "Shift skips every one", "Train All button on the trainer window", "Looting: faster or always (off by default)", "Free bag slots card (off until you switch it on)" },
  talents = { "Your build as an ordered list: done, next, later", "Pick the kind of build (leveling, damage, tank)", "Learn my talents by itself (off until you switch it on)", "Marks on the game's talent window: build order numbers, gold TAKE on the next pick, dimmed talents outside the build" },
  nameplates = { "Combat dim: while you fight, creatures not in the fight are drawn faint on Mentor's plate, so you do not pull one by mistake", "NPC icons over friendly NPCs (repair, trainers, vendors, flight, bank, inn and more)", "Learns each NPC from its subtitle and the windows you open", "Escort quest NPC icon (from your quest log)", "Quest marks: ! and ? over NPCs with a quest", "Size, place and see-through", "Name marks over the plates of party, friends, Battle.net friends and guild (off until you turn it on)" },
  nextpress = { "Icon with the next spell, a short queue and the key to press", "Rotation lists for every class (WoW Forever)", "Defensive and heal pick at low health", "Healer helper", "Opener shown when nothing is targeted", "Rotation editor: reorder, switch off, add spells, edit as text, export and import", "Minimap button (left: editor, right: AoE mode, ctrl: lock, shift: check report)", "Key bindings: AoE mode, cooldowns, rotation editor" },
  lab = { "Tests your rotation spells on and off from fight to fight (the game's damage meter)", "Damage per spell, per cast and per mana", "Rules learned from your own fights", "Session card: what to do for the best data", "Simulator and proven lists", "New spells the rotation has no rule for", "Rule check: flags a rotation rule that never gets used and fixes hidden-mana rules by itself (fights only)" },
  combat = { "Compare: your damage next to each group member, spell by spell", "Killed you list: their level against yours, faction, zone", "Recap card after a fight", "Deaths list with a best-guess killer", "Fights list", "Killed-you-before alert (skull, card, sound)", "PvP list: who killed you, who you killed", "Damage, damage taken, healing and interrupts from the game's damage meter" },
  party = { "Your group: level, distance, click for an arrow to them", "Friends online with an Invite button", "Which party members run Mentor (hello over the addon channel)", "One Mentor speaks for upgrade lines in party chat", "Upgrade lines in party chat (Settings > Loot, off by default)", "Ask a member for setup, full, lab or all reports" },
  keys = { "Easiest key for each spell, by what the spell is for", "Stays put once suggested; new spells take a free key", "No-key list (mounts, tracking, professions)", "Later list (spells at higher levels)", "Writing keys and Undo (off until you allow it)", "Key picture: keyboard with layers and a tip per key", "Remove extra copies of a spell, and open Key Bindings", "Key planner log (only while Debug log is on)", "Key picture: drop a spell on a key, right-click to clear" },
  combattext = { "The game's own floating numbers, restyled: size, speed, direction, classic style", "Damage and healing on or off", "Buff lines without the ones the game only renews", "Your old game settings come back when turned off" },
  classguide = { "Warlock demon guide: every demon, unlocked or not, and when to use it", "Warlock grimoire order and buy plan", "Grimoire tags at vendors (warlock)", "Hunter pet families: diet, skills and ranks", "Weapon and dual-wield rules for your class" },
  tames = { "Beasts you target or mouse over are written down (family, level, zone, where)", "Your target: can you tame it?", "A tame line on beast tooltips", "Bundled Forever list of source-reported tames, by zone and family", "Confirmed tames noted when Tame Beast works", "Send my notes: copyable text to correct the list" },
  unittip = { "Class and reaction colours, class icon and raid mark on the name, who the unit targets and who in your group targets it", "Health numbers on the bar, a danger line with what the experience is worth, tooltip size", "A creature's drops by colour (grey to purple) with the chance, a player's spec and item level" },
  tipcursor = { "Put the game tooltip at the cursor, to the right or to the left of it", "Choose offset and whether it applies to every tooltip" },
  manaalert = { "A movable warning when your mana (or health, rage or energy by class) runs low", "Set the level it appears at and when it is done", "Lock or reset its place" },
  manadrink = { "A macro (Mentor Mana) that picks your best drink or mana potion from your bags", "Drinks out of combat, potions in combat", "Add your own items by dropping them on the macro", "Keeps itself current as your bags change" },
  heal = { "One button and one key: healthstone first, then your health potions", "Order and skip items in a window (right-click the button)", "Add your own items", "Works in combat" },
  manaitems = { "One button and one key: your drinks, mana potions, mana gems and runes, taken from your bags by themselves", "Priority window: move items up or down, turn each on or off (right-click the button)", "Add your own items" },
  food = { "One button and one key: the food you carry, taken from your bags by themselves", "Priority window: move items up or down, turn each on or off (right-click the button)", "Add your own items" },
  boosts = { "A card suggesting food, flasks, elixirs, scrolls, potions, weapon oils and lures from your bags", "Each kind has its own on/off", "At a vendor: boosts you carry none of", "Only suggests, never uses an item" },
  prices = { "Mentor scan button on the Auction House window", "Lowest buyout kept for items you have carried", "Item verdicts use the scanned price when no price addon is installed", "Scans are shared with Mentor users in your group (newer wins)" },
  auction = { "Price history on the Sell card: a small chart of the item's price in your earlier scans and how far it moved", "Deals tab: buy-to-vendor and below-usual bargains from your last scan, with the price trend; click one to search the Auction House for it", "Best for you lists at the Auction House: upgrades, supplies, flasks and enchants for your level, priced from your last scan", "Sell card: put an item in the Auction House sell slot to see its lowest scanned price and a price to list it for; Use writes the price, you post" },
  gold = { "A gold plan for each of your characters, toward a goal you set", "What to auction, what to vendor and what to craft first, from your bags, bank and mail", "What your other characters hold, what you gather that sells, and your best creatures", "Ideas: what gold guides for this game say sells, for your level and professions, at your own prices" },
  ledger = { "Gold earned and where it came from, read from the game's own statistics (total acquired, peak carried, income, spending, auctions)", "Ask another player near you for theirs (Target button or /am5 gold target)", "Saved characters list you can sort; 20 looks kept per character", "Inspect IRS entry in the right-click player menu", "Stats button on the Inspect window; options: open window on Inspect, summary card beside it, numbers in player tooltips (pick which)" },
  stats = { "Lifetime numbers from every fight: damage per ability, records, streaks", "Creatures that beat you, your nemesis, where you fight most", "This session: time, experience per hour, gold gained or spent", "Copy the numbers as text; start over any time" },
  improve = { "Score out of 100 for each fight: big buttons used, damage over time and buffs kept up", "A card after a fight with what to do better", "Window: overall, big buttons, damage over time, buffs, last fight", "Trend over your last fights" },
  coach = { "What to press, in the order NextPress presses", "Big buttons with a live ready timer", "How your resource works (mana, rage or energy)", "Who to hit first, raid markers and class notes", "Optional small card for your target (off by default)" },
  mobwhy = { "Mentor: worth killing line on enemy tooltips", "XP tier for your level, elite and rare, already tagged", "Kills, your fight record, items it dropped for you, your quest objectives", "Short by default, Shift shows everything" },
  journal = { "Every dungeon the data knows with level range and bosses", "Boss loot with a tag on items that would beat what you wear", "Opens on the dungeon you are standing in" },
  disenchant = { "Item tooltips: what an item disenchants into", "Disenchant or sell: which is worth more", "Learns from your own disenchants", "Card at a vendor with items worth more as mats", "Window: every disenchantable item, left-click disenchants, right-click uses" },
  crafts = { "A card per profession: what you can craft now from your bags", "Remembers each recipe when you open a profession window", "Counts your bags live" },
  bestfor = { "Best food, drink, potions, bandages and ammo for your level and class", "Biggest bags worth getting", "Which of your other characters could use an item", "Item tooltip line naming the alts that could use it" },
  track = { "Mark a material and see which mobs drop it on their tooltips", "Drop chances learned from your own loots", "Shipped drop list where you have no loots yet", "Window of tracked materials with their best sources" },
  rolltrack = { "Window listing every /roll of the round, highest first", "Winner marked, ties shown", "Who in the group has not rolled yet", "Class colours and rows shown", "Optional winner line in group chat (leader only, off by default)" },
  dropup = { "Best boss drop for each slot from dungeons you can reach", "Says which boss in which dungeon drops it", "Empty slots first, then the biggest gain", "Choose how many levels ahead to look" },
  toasts = { "Quest progress and warnings on a card in the tooltip style", "The game text is hidden while it is on", "Seconds and size are yours to set" },
  mailmove = { "A window beside the mailbox: what you usually send the person in the To box", "Learns from the letters you send; Attach usual puts them on the letter", "Nothing is sent until you press Send" },
  eatbar = { "A bar of its own while you eat or drink, like a cast bar: time on top with a line where Well Fed arrives, health or mana below with what this will still give you", "While you eat or drink: the time left on the food or drink", "Your health or mana now, and the percent you reach when it ends", "How much is still missing, and when you will be full" },
  reagents = { "A card when the reagent your class spends is low or gone", "Ankhs, Symbols of Kings, Sacred Candles, Flash Powder", "Only for the classes that use one" },
  manacoach = { "A card when your mana is low: your best drink with a Use button", "Warns when you are out of drinks or running low", "In a fight shows the mana potion you carry when mana is nearly gone" },
  gatherturn = { "Who takes the next herb or ore in your group", "Shows who gathered last and whose turn is next, from the loot chat", "Counts Mentor users with the profession and anyone you saw gather it" },
  smartalerts = { "A card for something worth doing right where you arrived", "Have it: tells the Flight path card you already hold a path", "Flight path of a city or zone you have not picked up yet, with an arrow to the flight master", "Learns which paths you hold from the flight map" },
  partybuffs = { "Buff: a button and a key that cast the buff a passing player lacks", "A card of buffs your group is missing", "Well-Rested from the sleeping bag, Well Fed and class group buffs", "Click a line to ask in party chat", "Only read out of combat" },
  sleepbag = { "A card while you lie in the Cozy Sleeping Bag", "Time in the bag and your Well-Rested stacks", "When the next stack is due, learned from your own time", "Tells you when you have the full buff" },
  castwatch = { "A small window showing what your party members are pressing, as they press it", "One row per person, newest spell first", "Pick one person or several", "Hover a spell to read it" },
  dothint = { "A small panel in combat listing nearby mobs that are missing your damage-over-time spells", "Warlock, priest and hunter dots", "Skips mobs about to die" },
  history = { "A quiet logbook of your character: time per level, deaths, loot, gold, fights, supplies, world PvP", "Your 4.6 history carries over (copied once; the old data is never changed)", "Every character you have played, with merge and delete", "Copy as text" },
  itemtip = { "Spell tooltips with picture, cost, cast and damage in colour", "Item tooltips with the item's picture, a quality stripe and short stat lines" },
  mood = { "A colour mood for the world and one for dungeons: warm, cool, dusk, forest, grim, sunny", "Soft dark edges", "Brighter at night and in dungeons, with your own settings put back" },
  sparkle = { "Soft rings on herbs, ore and chests as you walk up to them, the name in the skill colour: red, orange, yellow, green, grey" },
  frames = { "Drag the game's own windows anywhere, size them, and keep them open side by side", "Unlock: move, size or hide error text, zone names, loot rolls, popups and more" },
  gamemenu = { "Azeroth Mentor in the game's Esc menu (left opens Mentor, right opens the addon manager)", "An entry in the minimap addon list" },
  stones = { "A Warlock bar: Healthstone, Soulstone, Firestone, Spellstone, your demons and your soul shards", "Click makes the stone, or uses the one you carry", "Right-click always makes a new one", "Changes only out of combat" },
  macroranks = { "Moves \"Spell(Rank N)\" in your Mentor macros up to the highest rank you know", "Optionally your own macros too", "Never in combat; every change is logged" },
  setup = { "Goes through Mentor one area at a time, only the modules that apply to your character", "Each module On/Off is a draft; nothing changes until Save my choices", "The module's own options beside it", "Restart or leave and come back where you stopped" },
  tour = { "A few stops over the Mentor window that explain the menu, modules, other addons and the dock", "Never clicks or changes anything" },
  gems = { "A dock card with one feature you may have missed, a day at most", "Only for modules that are on and fit your character", "Show me opens it, Not now hides it 14 days", "Home steps: talents, quest, zone, dungeon", "Lessons", "Lessons list" },
  showcase = { "One feature at a time: what it does and why it helps", "Its On/Off switch and every option, right in the card", "Previous / Next and an icon row to jump to any feature", "Can pop up once a day (off until you switch it on)" },
  guides = { "Tips, how the game works, choosing, play it safe, stats", "Leveling: zones, road to 60, class quests, tips" },
  glossary = { "WoW words in plain language, by group, with a search box", "Hover a row for the whole text" },
  autoask = { "Lists every automatic action in plain words with its own On/Off", "Offered once on a card, open any time", "Never changes a value unless you press a switch" },
  old46 = { "A card at login while Azeroth Mentor 4.6 is still running beside 5, with how to turn it off and tidy up old files" },
  remind = { "Things you pressed Remind me later on wait here until you press Done", "A card at login while something is waiting", "Reminders (N) at the bottom of the menu" },
  smallhelp = { "Gathering skill on mining and herb node tooltips, coloured by how likely you are to skill up", "Flight timer with the length learned from your earlier flights", "Stance or form icon (a warrior with no stance gets a red reminder)", "Zone levels and fishing skill on the world map", "Plain words after item stats", "Newest spell rank on your action bars (off until you turn it on)" },
  custom = { "Your own lines on the Before you go card", "Item count: tell me when I have fewer than a number", "Buff missing: tell me when a buff is not on me", "Only in dungeons and raids, or anywhere", "Pause or remove each one" },
  collector = { "Stats page of what you collected", "Collects mobs, loot, vendors, trainers, quests, gathering, spells and flights (Dev mode only)", "Same saved file as 4.6 (AzerothMentorData)" },
  reports = { "Drag a box around the problem, type what happened, save with a screenshot", "Saved reports list: copy or delete", "Debug text on each report","Bug icon and reload button (off by default)" },
  gfx = { "Live frame-rate graph with average, lows and dips", "Test that finds the graphics setting costing the most frames (one at a time, all put back)", "Profiles Looks, Mix, Performance and FPS built from your test", "Lower the clear gains and Undo", "Addon memory and things to try" },
  launcher = { "Ring around the AM button: Mentor and game windows", "Open: Shift + hover, hover, /am5 ring or a key", "Pick the windows in the ring", "Debug ring (Shift + hover bug icon)" },
  profiles = { "Save every setting and module switch under a name", "Switch between saved profiles", "Share a profile as a text string and import one", "Up to 20 profiles; learned data is never in a profile" },
  legacy = { "Legacy points seen on your characters: class levels and crafts", "Campfire tiers, rules and the Tier 1 object for each profession", "Tier 2 and 3 camp objects with the skill to learn and use them", "Spelunker dungeon list with ticks from your achievements" },
  account = { "Remembers what each character has in bags, bank and mail", "Item tooltip line: who owns how many (Shift for the long list)", "Window with what, where and who filters", "Spare bags in other characters' bank or mail feed Best for you" },
  profit = { "Every recipe you know, best profit first: what it sells for against what its materials cost", "Uses vendor prices and your Auction House prices (Auctionator, TSM or Mentor's scan)", "Marks the crafts that also raise your skill; nothing runs until the page opens" },
  rarecard = { "Target a rare monster and a small card lists what it can drop that matters", "Marks the drops that would upgrade what you wear", "Only listens to target changes while it is on; never shows in a fight" },
  ahadvisor = { "Reads your Auction House scans and says what to buy, what to sell and what to craft for profit", "Buy to vendor, below its usual price, sell now, craft to sell", "Advice only: it never buys, posts or cancels anything; nothing runs until the page opens" },
  thanks = { "The players whose ideas are in Mentor, and the ones who donated" },
  altview = { "One row per character: level, zone, XP, rested, gold, professions, mail and when you last played it", "Each line type has its own switch; the row tooltip always has everything", "Rested % of the characters you are not playing is an estimate (marked ~)" },
  sellwhere = { "A tooltip line on any item: keep it for another character, disenchant it, the Auction House, or the vendor", "Uses the vendor price, an Auction House price (Auctionator, TSM or Mentor's scan) and your other characters' gear", "Each verdict has its own switch; it never sells or lists anything" },
  profplan = { "The whole route to 300, step by step, with the skill levels", "Cheapest route: picks each craft by today's prices", "From your skill to the next trainer step in one list: how many of each craft and what the materials cost", "A shopping list of what you still lack with the price (vendor or your own Auction House scan) and where to buy it; click for an arrow to the nearest vendor", "The total to buy against your gold; Next switches profession", "Advice only: it never buys or crafts" },
  levelup = { "A card when you gain a level: spells to train and what they cost, the next new spell, talent points, gear in your bags, dungeons that open, a profession ready for its next rank", "Each line type has its own switch; right-click snoozes it; it goes away by itself", "Nothing runs between levels" },
}
ns.Mark("UI/FeatureText")

-- ---------- New (5.0.606): what was added lately, so the menu, the feature tile and the setting itself can carry a "New" mark until you have opened it ----------
-- One line per addition: the feature, the version it arrived in, the settings it added, and a few words for the tooltip. Add a line here with every new feature or option.
do
  local N = {}
  ns.News = N
  N.LIST = {
    { "stones", 854, { "demonGlow" }, "Warlock: the demon icon on the Stones bar glows when you have no demon out. The pet card is off the dock" },
    { "mapicons", 853, { "fm_done", "fm_k_trainer", "fm_k_inn", "fm_k_repair" }, "Flight map: a filter button in its corner. Your finished quests and goals now show there and on the main map" },
    { "mapicons", 851, { "fm_on", "fm_list", "fm_pins" }, "Flight map: your turn-ins, goals and new quests on the flight master's map, and a list of where to fly" },
    { "nameplates", 850, { "ps_nfont", "ps_ncolor", "ps_pets", "ps_hfont", "ps_cfont", "ps_debwho", "ps_focus", "ps_thr", "ps_power", "ps_far" }, "Nameplates: a search over every setting, and many more of them: fonts, sizes and colors of every text, pets, totems, single creatures, mana, threat, focus" },
    { "items", 850, { "questWhere" }, "Quest items: hold Shift to see who takes the quest and where" },
    { "nameplates", 848, { "ps_look" }, "Nameplates settings: a new window with pages in plain words and a preview you can click" },
    { "bags", 848, { "bagKey" }, "AM Bags opens with your bag key, the bag buttons, vendors and mailboxes" },
    { "bags", 845, { "smKeys" }, "Smart bags: your keyring, saved gear sets and the fifth bag" },
    { "nameplates", 845, { "ps_quest", "ps_cwho", "ps_hover" }, "Plates: quest progress, who a cast is aimed at, and a light under your mouse" },
    { "nameplates", 844, { "ps_on", "ps_look" }, "Mentor's own nameplates: full plates with looks, so you need no other nameplate addon. Open Plates" },
    { "bags", 843, { "view" }, "Smart bags: every item grouped by what to do with it next" },
    { "gearfind", 841, {}, "Finder: a new look with a banner, item levels on your gear and quality colours" },
    { "journal", 841, {}, "Dungeons: raid bosses have portraits, and the winged dungeons have their quests" },
    { "places", 839, {}, "Places: everyone who helps you, also in the new zones, and Stormwind in the right spots" },
    { "guides", 838, {}, "Learn > Leveling: Forever's class quests for every class, zone levels and the road to 60" },
    { "gear", 836, { "enchTips" }, "Me > Character: an enchant suggested for each piece, for your job, stats and level. Hover for materials and who can do it, click for all" },
    { "professions", 836, {}, "Professions: ranks, prices and skinning levels are Forever now" },
    { "nextpress", 835, {}, "NextPress: every list gone over for level 60 on Forever. New: Shank, Reckless Swings, Hammer of the Righteous, Amplify Curse" },
    { "levelup", 835, {}, "Level up: new spells come from the Forever spell book of your class, and only the ones a trainer teaches" },
    { "gear", 834, {}, "Gear: stats gone over for every class on Forever. Crit, hit, haste and expertise on items count now" },
    { "classguide", 834, {}, "My class > Stats: new priorities, and what each stat is worth to you at your level" },
    { "addons", 833, {}, "Addon manager: a new look with pictures, switches, sorting by column, Undo and one Measure button" },
    { "combat", 833, {}, "Combat: click a fight to see your spells and the group; a Spells tab; Compare also does healing, taken and interrupts" },
    { "improve", 833, {}, "Improve: works again. It was watching none of your spells" },
    { "autoask", 828, {}, "Automatic: a card with a picture and a switch for each thing Mentor does by itself" },
    { "history", 828, {}, "History: cards in class colours and shorter tab names" },
    { "combat", 828, {}, "Combat: a new look with a banner, damage bars and class pictures" },
    { "party", 828, {}, "Party: a new look with a banner and class colours" },
    { "talents", 828, {}, "Talents: a new look with your progress and rank squares" },
    { "ledger", 827, {}, "Gold ledger: a new look with a class banner, big number tiles and pictures" },
    { "stones", 825, { "cds", "times" }, "Stones bar: cooldowns and time left on the icons" },
    { "eatbar", 824, { "barAlpha", "barMini", "barNote" }, "Eating and drinking bar: a cogwheel with its options" },
    { "stones", 824, { "demonRow" }, "Demons: one icon with the best demon for your content, point at it for the others" },
    { "rollwin", 822, { "bags" }, "Loot roll: says Equipped, and shows what is in your bags for that slot" },
    { "groupwins", 821, { "share" }, "Group wins stay through a reload, and come back from your group after a crash" },
    { "stones", 821, { "demonRow", "tank" }, "Demons sit under the stones or in a stack, and the tank is found better" },
    { "stones", 820, { "demons", "demonPick", "demonRow" }, "Demons: summon them from the Stones bar" },
    { "dungeonbar", 817, {}, "Dungeon bar: new look, and loot for the new Forever dungeons" },
    { "places", 816, { "a_layout" }, "Party arrows: Layout, vertical or horizontal" },
    { "worth", 815, { "fdbShort" }, "Shorter item tooltips: hold Shift for the details" },
    { "fishing", 815, { "zoneFish" }, "The fishing window shows what can be caught in your zone" },
    { "stones", 815, { "advice" }, "Firestone or Spellstone: the tooltips say which is better for you now" },
    { "worth", 815, { "fdbZones" }, "Drop zones: hold Shift on an item to see where it drops" },
    { "professions", 815, { "sidePanel" }, "Guide beside the profession window: new look, and it says when the next rank can be trained" },
    { "food", 814, { "itemTip" }, "Food, Mana and Health buttons show the item's own tooltip, with what a click does" },
    { "journal", 810, { "usable" }, "Usable: weapons your class cannot use are hidden too" },
    { "worth", 808, { "nodeSkill" }, "Skill: herb and ore nodes coloured by the skill they need, on map pins and the minimap tooltip" },
    { "dock", 807, { "split" }, "Docks: move any card to its own dock, or sort them all over Combat, Bags and World" },
    { "partybuffs", 806, { "quick", "quickKey" }, "Buff: a button and a key to buff the players you meet" },
    { "qol", 804, { "openCard", "openAuto", "openDetect" }, "Open: a card that opens every clam, crate or bag of loot you carry; Auto open does it by itself" },
    { "worth", 803, { "goal" }, "Quest: a quest object you click says what to do on its tooltip" },
    { "druid", 802, { "shiftMana" }, "Mana: shift buttons are edged in the colour of your mana" },
    { "ahadvisor", 801, {}, "Sold: what you sold this session, today and in all, on the Mentor tab of the Auction House" },
    { "prices", 801, { "share", "take" }, "Share: Auction House scans travel between Mentor users in a group" },
    { "gearstatus", 800, { "banner", "banAt", "banDetect" }, "Banner: a low durability warning on screen" },
    { "druid", 799, { "res", "cds", "cdIdle" }, "Druid: energy and rage bar, cooldown icons" },
    { "keys", 796, { "auto" }, "New spells: a spell you learn goes on its planned key by itself" },
    { "stones", 795, {}, "Stones: a Warlock bar that makes and uses your stones" },
    { "druid", 750, { "shift" }, "Shift: buttons to change form" },
    { "druid", 749, {}, "Druid: mana in forms, free casts, heal timers, Innervate for the healer" },
    { "errorlog", 744, {}, "Report: send an error or an idea to the author, only if you allow it" },
    { "revive", 741, {}, "Revive: a button when a party member dies" },
    { "revive", 748, { "green" }, "Revive: green when you are near enough" },
    { "revive", 756, { "mana" }, "Revive: blue when you lack the mana" },
    { "gold", 758, {}, "Gold: a gold plan for each character" },
    { "alerts", 759, { "close" }, "Enemy card closes by itself" },
    { "account", 759, { "mailalts", "mailwarn" }, "Mail: items for alts, and a warning before mail runs out" },
    { "gold", 762, { "cards" }, "Gold: a round coin with a soft glow, lists with bars and tags" },
    { "castwatch", 741, { "share" }, "Share: party members' casts by name" },
    { "toasts", 738, { "waitGroup" }, "Wait: finished quest bars stay until your group is done" },
    { "travel", 734, {}, "Travel: when the next boat or zeppelin leaves" },
    { "profiles", 733, {}, "Profiles: settings per character, per class or shared" },
    { "dock", 731, { "chattile" }, "Chat tile on the dock: opens the Claude chat" },
    { "party", 730, { "notes", "noteJoin" }, "Notes: write a note about someone you grouped with (Party window, right-click a name)" },
    { "items", 729, { "lock", "lockIcon" }, "Lock: Alt+left-click a bag item so it cannot be sold, mailed or disenchanted" },
    { "gear", 729, { "sets", "both" }, "Item tooltips: set bonuses you lose or gain, and rings against both you wear" },
    { "toasts", 728, { "party" }, "Quest bars: your party's counts and what the group still needs" },
    { "dock", 727, { "menu" }, "Dock icons: right-click for the nearest repair, trainer, vendor and more" },
    { "gearstatus", 727, { "finder" }, "Gear card: Repair (an arrow to the nearest repair vendor)" },
    { "party", 725, { "updates" }, "Party: Updates also asks for a reload when a new version was installed while you play" },
    { "qol", 589, { "duels", "res", "summon", "guildInv", "trades", "dismount", "cinematics", "zoom", "zoomFar", "hideErrors", "pvpRelease", "bgSound", "hideZone", "openBags" }, "New switches: dismount for actions, skip cinematics, camera zoom and more" },
    { "upgrades", 592, { "equip", "equipRows" }, "Equip card for upgrades in your bags" },
    { "nameplates", 598, { "ps_dim", "ps_dimalpha" }, "Combat dim on Mentor's plates" },
    { "auction", 601, { "quick", "quickChart", "quickDetect" }, "Sell card, Deals tab and price history at the Auction House" },
    { "eatbar", 605, { "bar", "barWell", "barW", "barScale", "barLock", "barX", "barY" }, "A bar of its own while you eat or drink", true },
    { "journal", 612, { "runs" }, "Runs tab: every dungeon run with time, group, drops and who won them", true },
    { "smartalerts", 625, { "flightArrow" }, "Flight path card: an Arrow line, and an option to start the arrow by itself" },
    { "toasts", 672, { "hideDone" }, "Quest bars: Clear done, right-click a bar" },
    { "sellwhere", 632, { "norepeat" }, "Sell where: Detect" },
    { "qol", 637, { "easyDelete", "levelShot" }, "New switches: Easy delete, Level screenshot" },
    { "worth", 638, { "pins", "pinHerb", "pinOre", "pinSize" }, "Worth: gather pins on the world map" },
    { "classguide", 694, {}, "My class: opens as a tab in this window. Out (or drag the tab off) gives it its own window" },
    { "guides", 694, {}, "Learn guides: opens as a tab in this window. Out (or drag the tab off) gives it its own window" },
    { "qol", 692, { "trainBtn" }, "One window size on every page: + in the title bar makes it large. Setting names are short; hover one for the full text" },
    { "itemtip", 691, { "spells", "facts", "numbers" }, "Spell tooltips: the spell's picture, a stripe, and cost, cast and damage in colour" },
    { "mood", 690, { "world", "inside", "edges", "brightNight", "brightIn" }, "Mood: colours for the world and dungeons, a brighter night and soft edges (change it here)" },
    { "professions", 689, { "pageStats", "pageNext" }, "Professions: four numbers on top, slimmer rows, and a Next list of what to get" },
    { "nextpress", 689, {}, "NextPress: better lists for every class; spells in reach come before spells out of reach" },
    { "itemtip", 688, {}, "Item tips: picture, quality stripe and short stats on every item tooltip" },
    { "gearfind", 687, {}, "Finder: a new Gear window with every slot and a card per swap" },
    { "qol", 718, { "questKey", "questKeyBind", "questKeyHint", "questKeyDetect" }, "Quest key: Space accepts and completes quests" },
    { "sparkle", 720, { "names", "match", "colLow" }, "Beacon: names in skill colours, red to grey" },
    { "sparkle", 687, { "on" }, "Beacon: soft rings on herbs, ore and chests (switch it off here)" },
    { "worth", 687, { "known" }, "Worth: Known (herb and ore spots on the world map before you find them)" },
    { "frames", 686, { "drag", "stay" }, "Frames: move the game's windows, keep several open" },
    { "tracking", 686, { "swap", "swapSecs" }, "Tracking: Swap (herbs and ore in turn while you travel)" },
    { "nextpress", 684, { "wand" }, "NextPress: real spells before the wand, area spells first on packs" },
    { "wanted", 712, {}, "Wanted: Alt-click an item to ask your other characters for it; tooltips say which character's guide needs an item" },
    { "mail", 712, {}, "Mail items: a search box" },
    { "mapicons", 722, { "qred" }, "Map: red icon for quests far above your level" },
    { "journal", 722, {}, "Dungeon runs: group, classes and who won what" },
    { "gearfind", 721, { "remind", "raids" }, "Finder: Path, Goals and Enchants" },
    { "mapicons", 721, { "k_qnew", "k_qdone", "k_qgoal", "qlow", "qrepeat", "qunsure" }, "Map: new quests, turn-ins and quest goals" },
    { "itemtip", 715, { "prices", "detect" }, "Item tooltips: Prices, in rows with the scan age" },
    { "itemtip", 714, { "clean", "same" }, "Item tooltips: cleaner, in groups, Shift shows everything" },
    { "mapicons", 714, { "info" }, "Map icons: point at one to see what it sells, teaches or holds for you" },
    { "mapicons", 710, {}, "Map icons: bank, Auction House, mailboxes and every trainer with its class or profession icon on the world map, and what is near on the minimap" },
    { "trainer", 710, { "demonbest", "demonskip" }, "Demon trainer: only the best rank of each Grimoire, weak ones under Can wait" },
    { "gear", 710, { "petBook" }, "Grimoires show which demon they belong to" },
    { "toasts", 709, { "mentor" }, "Mentor's own lines show on the message card" },
    { "profplan", 704, { "legacy", "legacyLine" }, "Planner: counts your Legacy points and says what to do differently" },
    { "altview", 702, { "doll", "dollNames", "body" }, "Alts overview: a paperdoll for every character" },
    { "profplan", 701, { "route", "whole" }, "Planner: the whole route to 300, and a cheapest route by today's prices" },
    { "gearfind", 698, {}, "Finder: a new window, a card per swap: what you wear, what beats it and where to get it" },
    { "journal", 698, {}, "Dungeons: levels on a ruler with you on it, and the bosses as a route" },
    { "food", 698, {}, "Food: the Shift menu is a tray, food at the left and drinks at the right" },
    { "dothint", 683, { "dies", "dieSkull", "dieBand", "dieText", "diePlates", "dieFrame", "dieIcon", "dieSide", "dieSize" }, "DoTs: a green tick on mobs your damage-over-time spells will finish off" },
    { "food", 683, { "menu", "menuKeys" }, "Food: Menu (hold Ctrl on the Food, Mana or Health button)" },
    { "journal", 682, { "art", "show", "usable" }, "Dungeons: rebuilt with pictures, boss faces, drops, quests and maps" },
    { "party", 681, { "updates" }, "Party: Updates (a card when a newer Mentor is out)" },
    { "items", 680, { "questWait" }, "Quest items: which character needs them next, and a card when they wait for you" },
    { "lab", 679, {}, "Rotation Lab: Meter (every group fight counts, and every player teaches their class)" },
    { "combat", 678, { "meter" }, "Combat recap: Compare (you next to your group, spell by spell)" },
    { "smallhelp", 677, { "explain" }, "Small helpers: Explain (buffs in plain words)" },
    { "chat", 671, { "meColor", "aiColor", "fold", "recSecs" }, "Chat: Colours, Snip, Record, Collapse" },
    { "combattext", 662, { "gQuiet" }, "Combat text: Skip repeats" },
    { "smartalerts", 641, { "rare", "rareSound", "rareMark" }, "Smart alerts: Rares" },
    { "smartalerts", 643, { "rareDrops" }, "Rares: Drops" },
    { "qol", 645, { "cdNumbers", "cdDetect" }, "New switch: Cooldowns" },
    { "qol", 648, { "lootMouse", "questFast", "selfCast" }, "New switches: Loot at mouse, Fast quest text, Self cast" },
    { "unittip", 613, { "fontall", "scaleall" }, "Size and Text size now cover every tooltip" },
  }
  local PAGE = { items = "gear", qol = "tools", party = "tools" }
  local fresh = {}      -- seen during this session: the setting keeps its mark until you log out, so you can still find it on the page you just opened
  local function db()
    local D = AzerothMentor5DB; if type(D) ~= "table" then return nil end
    if type(D.newSeen) ~= "table" then D.newSeen = {} end
    if not D.newBase then      -- someone who already had Mentor sees what arrived lately; a first install starts clean (everything is new to them anyway)
      local cur = tonumber(tostring(ns.version or ""):match("(%d+)$")) or 0
      D.newBase = D.installed and math.min(cur, 570) or cur
    end
    return D
  end
  -- 5.0.610 (his rule): a feature that is new to the player gets ONE mark, on the feature. Its settings are not each marked.
  -- A setting is marked only when it is added to a feature the player already knew, and that mark is gone the next session.
  -- e[5] = true: the whole feature is new. From 5.0.610 on it is also worked out: a feature you had never opened is new to you.
  local function whole(e)
    if e[5] then return true end
    local D = AzerothMentor5DB
    -- 5.0.650: no version floor any more. A feature you first open now showed "New" on its oldest switches but not on its newest ones;
    -- now none of its switches are marked (the feature carries the one mark), and only switches added after you first opened it get their own.
    return not (type(D) == "table" and type(D.modOpened) == "table" and D.modOpened[e[1]] and D.modOpened[e[1]] < e[2])
  end
  -- 5.0.810: only the 6 newest features carry a mark. With a release every few hours the old marks piled up (20 and more) and said nothing.
  local recent
  local function isRecent(key)
    if not recent then recent = {}; local n = 0; for _, e in ipairs(N.LIST) do if #e[3] > 0 and not recent[e[1]] and n < 6 then recent[e[1]] = true; n = n + 1 end end end
    return recent[key]
  end
  local function live(e) local D = db(); return D and isRecent(e[1]) and e[2] > (tonumber(D.newBase) or 0) and ns.Modules and ns.Modules.Get(e[1]) ~= nil end
  local function unseen(e) local D = db(); if not (D and live(e)) then return false end for _, k in ipairs(e[3]) do if not D.newSeen[e[1] .. ":" .. k] then return true end end return false end
  -- a feature that still has something you have not opened
  function N.Module(key) for _, e in ipairs(N.LIST) do if e[1] == key and unseen(e) then return true, e[4] end end return false end
  -- one setting: marked while unseen, and for the rest of the session after you first saw it
  function N.Key(module, key)
    local D = db(); if not D then return false end
    for _, e in ipairs(N.LIST) do
      if e[1] == module and live(e) then for _, k in ipairs(e[3]) do if k == key then if whole(e) then return false end return (not D.newSeen[module .. ":" .. key]) or fresh[module .. ":" .. key] == true end end end
    end
    return false
  end
  function N.Seen(module)
    local D = db(); if not D then return end
    if type(D.modOpened) ~= "table" then D.modOpened = {} end
    if not D.modOpened[module] then D.modOpened[module] = tonumber(tostring(ns.version or ""):match("(%d+)$")) or 0 end      -- the version in which you first opened this feature
    for _, e in ipairs(N.LIST) do if e[1] == module then for _, k in ipairs(e[3]) do local id = module .. ":" .. k; if not D.newSeen[id] then D.newSeen[id] = true; fresh[id] = true end end end end
  end
  -- how many features on a menu page have something new, and their lines for the tooltip
  function N.Area(page)
    local n, lines = 0, {}
    for _, e in ipairs(N.LIST) do
      if unseen(e) then
        local d = ns.Modules.Get(e[1]); local pg = d and (PAGE[d.area] or d.area)
        if pg == page then n = n + 1; 
          local nm, tx = tostring(d.label or e[1]), tostring(e[4]); local pre = nm .. ": "      -- a line that already starts with its feature's name does not get it twice
          lines[#lines + 1] = tx:sub(1, #pre):lower() == pre:lower() and tx or pre .. tx
        end
      end
    end
    return n, table.concat(lines, "\n")
  end
  function N.Report()
    local D = db(); local out = { "New marks | base " .. tostring(D and D.newBase) }
    for _, e in ipairs(N.LIST) do out[#out + 1] = ("%s (5.0.%d): %s | %s"):format(e[1], e[2], live(e) and (unseen(e) and "NEW" or "seen") or "older than your base", e[4]) end
    return table.concat(out, "\n")
  end
  function N.Reset() local D = db(); if D then D.newSeen = {}; fresh = {} end end
end
AzerothMentor5NS.disk = "5.0.854"      -- the version of these files (Core/Lazy.lua: Disk)

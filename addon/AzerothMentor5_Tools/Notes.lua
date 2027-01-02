-- Core/Notes: the 5.0 update notes (newest first). Shown by /am5 new and the What's new button. Plain lines, one change each.
local ns = AzerothMentor5NS   -- shared with the core add-on (a companion gets its own private table otherwise)
ns.Notes = {
  { v = "5.0.854", lines = { { "f", "Warlock: the demon icon on the Stones bar glows while you have no demon out, and the pet card is off the dock." } } },
  { v = "5.0.853", lines = { { "f", "Maps: quests that are ready to turn in and quest goals now show on the flight map and on the main map. Flight map: a filter button in the corner picks what it shows, also trainers, inns, banks, repair and more" } } },
  { v = "5.0.852", lines = { { "f", "Flight path card: stays away when you already have the path, also when the flight master stands just outside its zone (Chillwind Camp)" } } },
  { v = "5.0.851", lines = { { "f", "Flight map: your turn-ins, quest goals and new quests as icons on the flight master's map, and a list beside it of where to fly for them. Click a line to fly there" } } },
  { v = "5.0.850", lines = { { "f", "Nameplates: a search over every setting, and fonts, sizes and colors for every text, pets, totems, single creatures, mana, threat, focus, reach and the game's own options. Quest items: hold Shift to see who takes the quest and where. Mail: letters to your other characters use first and last name, and a click on an Alts item puts it in the letter" } } },
  { v = "5.0.849", lines = { { "f", "AM Bags: item tooltips and clicks work again, and the blue frame around every item is gone" } } },
  { v = "5.0.848", lines = { { "f", "Nameplates settings: a new window with pages in plain words and a live preview you can click. AM Bags: a new look, All bags opens everything in one window, and your bag key, the bag buttons, vendors and mailboxes open it" } } },
  { v = "5.0.847", lines = { { "f", "Spells and items show their own pictures on every page, also with line icons on (they were four small squares). Alts show their class icon" } } },
  { v = "5.0.846", lines = { { "f", "Gear: every slot shows the item you wear, with its picture, name and level, and the item in your bags that would replace it. Warlock: the Shards card is gone, the Stones bar has the count" } } },
  { v = "5.0.845", lines = { { "f", "Nameplates: quest progress beside a creature, who a cast is aimed at, Interrupted, a light under your mouse, threat against your own pet, Righteous Fury counts as tanking, names the game hides, room between plates, and less work per creature. Bags: the fifth bag slot is read everywhere, keyring and saved gear sets in Smart bags, only changed items are redrawn, quivers and soul bags no longer count as free space" } } },
  { v = "5.0.844", lines = { { "f", "Mentor's own nameplates: four looks, your debuffs with timers, threat and tapped colours, target arrows and glow, interrupt-ready casts, combo points and a low health colour. The Plates button on the Nameplates page switches over from another nameplate addon, and back" } } },
  { v = "5.0.843", lines = { { "f", "Smart bags: open your bags and every item sits in a group that says what to do with it: Turn in, Working, Next, Done (send to an alt, auction, vendor, delete), Wear, your professions, good for an alt, Auction, Vendor, Junk. Each item is the game's own bag button. At a vendor, mailbox or bank the groups get their own Sell and Mail buttons. Drop an item on a heading to keep it there." } } },
  { v = "5.0.842", lines = { { "f", "Dungeons: a quest's name no longer sits on its level line in the quest list." } } },
  { v = "5.0.841", lines = { { "f", "Dungeons: portraits for all raid bosses, and the quests of Blackrock Spire, Dire Maul, Scarlet Monastery and Stratholme sorted by wing. Quests with the same name for both sides now show for both. Finder has a new look, Fishing and Bags are tidier, and disenchant results are checked against WoW Forever data." } } },
  { v = "5.0.840", lines = { { "f", "Dungeons: a raid shows all its bosses without scrolling." } } },
  { v = "5.0.839", lines = { { "f", "All game data refreshed for WoW Forever: items, drops, vendors, quests, creatures and map spots from ForeverDB's January 2 build, and about 700 quests that are not in WoW Forever no longer show. Places knows everyone in the new zones and Stormwind's spots are in the right place. Dungeons has the three raids, more bosses, drops and quests. Gathering hints name the zones with the most nodes." } } },
  { v = "5.0.838", lines = { { "f", "Class quests for every class, Hunter and Mage included, with who starts them in WoW Forever. The road to 60 tips match the Forever spell lists, the new hunter pet abilities are explained, and a demon that is not in Forever is gone from the Warlock pages." } } },
  { v = "5.0.837", lines = { { "f", "Everything Forever: Learn and Next steps use WoW Forever's zone and dungeon levels with all the new zones and dungeons. Alchemy has a cheaper route, Tailoring's Red Woolen Bag and the Cooking, First Aid and Fishing ranks are corrected, and the stat, XP and quest item texts are cleaned up." } } },
  { v = "5.0.836", lines = { { "f", "Me > Character suggests an enchant for every piece you wear, for your job, stats and level. Hover it for the materials, the skill it needs and what you can do yourself; click it for the full list. The enchant list is WoW Forever now: values, materials and skills were Classic before. Professions: ranks, trainer prices and skinning levels are Forever." } } },
  { v = "5.0.835", lines = { { "f", "Class data gone over for the live game: spells, levels, rotations and class texts are all WoW Forever now. NextPress lists updated for every class (Shank, Reckless Swings, Hammer of the Righteous, Amplify Curse, Conflagrate timing). Level-up card lists the right new spells." } } },
  { v = "5.0.834", lines = { { "f", "Gear advice gone over for every class on Forever. Critical Strike, Hit, Haste, Expertise and Dodge on items are read now: before, they counted for nothing. Casters get full value from Crit and Hit. Healers want Intellect, Spirit and mana per 5 more. Retribution and Enhancement want spell power too. Cats and bears want weapon damage. Balance druids, Elemental shamans and Fire and Arcane mages are scored by their own stats. Values follow your level. My class, Stats: new priorities and what each stat is worth to you now." } } },
  { v = "5.0.833", lines = { { "f", "Addon manager rebuilt: banner, a picture and a switch for each addon, sort by clicking a column, whole sections on or off, Undo, and one Measure button. Combat: click a fight to see your spells and the group's damage. Combat: new Spells tab. Compare also does healing, damage taken and interrupts. Fights are named after the boss when the game tells. Fixed: Improve watched none of your spells, so no fight was ever scored. Improve works out how long your damage-over-time spells were up when the game hides them." } } },
  { v = "5.0.832", lines = { { "f", "Fixed: every letter you opened left a window of its own in the saved settings, so the letter window forgot its place and the Windows list filled up with mail. Leftovers are cleared the next time you open your mail. Fishing key window: text no longer cut off. Addon sets per spec: new look." } } },
  { v = "5.0.831", lines = { { "f", "New looks: Mail (each letter in the colour of what it is, gold shines), Bank, What's training, Mail usual, Pet feed macro. Fixed: the pet feed window is as tall as your foods." } } },
  { v = "5.0.830", lines = { { "f", "New looks: My reminders, Profiles, Bag review, Make room, Saved list, Key picture, Fishing guide, Reminders, Saved reports. Fixed: the Bag review list was empty. Fixed: the mail Saved list only reached the first nine items; it now scrolls and is grouped by character. My reminders shows how many you have." } } },
  { v = "5.0.829", lines = { { "f", "Good for: items made for another class are no longer called an upgrade just because of their armor (a cloth belt with spell power for a Rogue). Group members are judged by their own job: tank, healer or damage. Weapons: everyone who could learn the type is listed, with a note." } } },
  { v = "5.0.828", lines = { { "f", "New looks all over: every button has depth and a picked one glows, tabs have pictures, lists have soft stripes and colored headings. Combat, Party, Talents, History, Automatic, the rotation editor, Places, Rolls, tracked materials, the Gold ledger's Saved and Compare tabs and the addon list are redrawn with banners, class colors and bars." } } },
  { v = "5.0.827", lines = { { "f", "Gold ledger: a new look. A class banner, big number tiles (killed, killing blows, deaths, kills per death, quests, honor), where your gold came from with percentages, pictures on the rows and craft bars with trainer notches. Numbers the game does not give are left out of the Summary." } } },
  { v = "5.0.826", lines = { { "f", "Bars with cast buttons (Stones, Healing, Buff, Innervate, Shift, Fishing and stacked cards) let go by themselves when a fight starts while you are dragging them, instead of sticking to the mouse." } } },
  { v = "5.0.825", lines = { { "f", "Stones bar: cooldowns and time left on the icons, for the Healthstone, the Soulstone, the stone on your weapon and Fel Domination. The count goes on in a fight." } } },
  { v = "5.0.824", lines = { { "f", "Stones bar: your demons are now one icon that shows the best demon for your group and dungeon; point at it and the others open. Eating and drinking bar: a cogwheel with size, width, opacity, collapse, lock and more." } } },
  { v = "5.0.823", lines = { { "f", "Group wins: the Save button that reloaded the screen is gone. The card has History and New." } } },
  { v = "5.0.822", lines = { { "f", "The Loot roll window now says Equipped next to what you wear, and shows the items in your bags for the same slot. Green corner means better than what you wear, grey means you cannot wear it." } } },
  { v = "5.0.821", lines = { { "f", "Group wins stay through a reload, and after a crash the lost rolls come back from a group member who has Mentor. Save on the card writes them right away. Stones bar: demons sit under the stones, or in a stack, and the tank is found better. Dungeon bar: the wrong boss faces are really gone now." } } },
  { v = "5.0.820", lines = { { "f", "Stones bar: your demons are on it. Click to summon, right-click to summon with Fel Domination. Green border = out, green dot = suits your group and dungeon best." } } },
  { v = "5.0.819", lines = { { "f", "Dungeon bar and Dungeon journal: 270 of 276 bosses show their real face from the start, no need to see them first. Killing Deathless Marrow is now ticked off." } } },
  { v = "5.0.818", lines = { { "f", "Dungeon bar: wrong boss faces are gone. A boss gets its real portrait when you see it. Bigger title, clean portrait frames, and four drops per boss with the shared one included." } } },
  { v = "5.0.817", lines = { { "f", "Dungeon bar has a new look: rounded cards, the next boss lit in gold, one progress piece per boss. Boss faces are found by themselves. The Drowned City has levels, fight tips and loot, and Alcaz Prison, Blackmaw Hold, Shaper's Terrace and Krol'dok Stronghold have boss loot." } } },
  { v = "5.0.816", lines = { { "f", "Party arrows window can be vertical or horizontal (Layout, in the window's own options or in settings)." } } },
  { v = "5.0.815", lines = { { "f", "Profession guide window has a new look and says when the next rank can be trained. Item tooltips are shorter: dropped by and sold by counts, one Inventory section, hold Shift for drop zones and sellers. Firestone and Spellstone tooltips say which is better for you now. The fishing window shows what can be caught in your zone. Travel card: the Left button is now It just left." } } },
  { v = "5.0.814", lines = { { "f", "Food, Mana and Health buttons show the item's own tooltip, with Mentor's lines under it: what a click does, how much of your health or mana it fills, what comes next, and your key. Setting: Item tooltip (Button tab)." } } },
  { v = "5.0.813", lines = { { "f", "One dock by default again. Move any card to its own dock with Shift+right-click (only that card moves), or sort them all with Settings > Windows > Docks > Split. Reset brings every card back to one dock." } } },
  { v = "5.0.812", lines = { { "f", "Docks: the extra docks now take the Mentor dock's look (icon size, spacing, scale, title bar), so they are all the same height. Cog options: Docks: match on the Mentor dock, Look: match Mentor on each extra dock." } } },
  { v = "5.0.811", lines = { { "f", "Pinned: each pinned feature has its switch, cogwheel and > like everywhere else, and a pin button that takes it off the page. The Pinned number counts everything on the page. Me > Alts: the banner counts your characters. Home: full bags show once in Next. The New tooltips no longer repeat a feature's name." } } },
  { v = "5.0.810", lines = { { "f", "Features is now the one list of everything: switches, cogwheels and the filters All, Off, New and Changed (Settings > All is gone). A feature that is off has its switch again. Dungeon journal: Usable also hides weapons your class cannot use. Professions has tabs: Yours and Helpers, gathering lines stop at your skill cap and name the next rank, and a Can learn tile says when the arrow is set. Me > Class shows what waits at your trainer, Me > Alts shows your characters. Only the 6 newest features are marked New." } } },
  { v = "5.0.809", lines = { { "f", "Fixes from your reports: the quest-object tooltip no longer fails in a fight; live previews no longer raise tooltip errors (account, quest where, disenchant, stack buy); the talent marks no longer touch a protected frame; the Addon manager, Mail and Looks windows get their 'What is wrong' button back." } } },
  { v = "5.0.808", lines = { { "f", "Skill: herb and ore nodes are coloured by the skill they need (red too low, orange, yellow, green, grey). World-map gather pins get a coloured edge and their tooltip says the skill needed; the minimap tooltip colours the node's name and adds the skill. Worth settings, Map tab: Skill." } } },
  { v = "5.0.807", lines = { { "f", "Docks: cards are now split over docks that belong together (Combat, Bags, World and the Mentor dock). Each dock moves on its own and has its own cog options. Shift+right-click an icon to move that card to any dock or to a new one. Settings > Windows > Docks: Split, Add, Reset, Check." } } },
  { v = "5.0.806", lines = { { "f", "Buff: a button and a key for buffing the players you meet. Point at a friendly player or target one; if they lack a buff you can cast, the button lights up with their name. Click it, or press your Buff key with the mouse on them. Set the key in Party buffs, Buff tab." } } },
  { v = "5.0.805", lines = { { "f", "Warlock: the Stones bar replaces the old Stones card. Its borders now show what the card showed: green = you have it, yellow = carried but not put on (or few shards), red = missing." } } },
  { v = "5.0.804", lines = { { "f", "Open: a dock card for the clams, crates and bags of loot you carry. Click a line to open all of that item, or Open all. Auto open (off by default, Quality of life > Open) does it by itself. Locked boxes are left alone." } } },
  { v = "5.0.803", lines = { { "f", "Tooltips: a thing in the world that a quest in your log wants you to click (a crate, a barrel, a store) now names the quest, what the click gives and how many you have." } } },
  { v = "5.0.802", lines = { { "f", "Druid shift buttons: the edge of each button takes the colour of your mana (blue two shifts or more, orange one left, red none). The form you are in keeps its green frame." } } },
  { v = "5.0.801", lines = { { "f", "Auction House: scans are shared between Mentor users in a group (the newer one wins; settings Share and Take). New Sold tracker on the Mentor tab: sold this session, today, 7 days and all time, with the latest sales." } } },
  { v = "5.0.800", lines = { { "f", "Gear status: a low durability banner on screen (the state, the percent, the piece, where to repair). Click it for an arrow to a repair vendor; right-click puts it away until you have repaired. Hidden while EllesmereUI is loaded unless you turn its Detect off." } } },
  { v = "5.0.799", lines = { { "f", "Druid window: an energy and rage bar under the mana bar, and an icon for each Druid cooldown you know with the game's own sweep (shown in a fight, and outside one while something is cooling down)." } } },
  { v = "5.0.798", lines = { { "f", "List windows (Loot, Statistics, Coach and the others): each heading is now a band in its own colour with a bar on the left, instead of a line running through the text." } } },
  { v = "5.0.797", lines = { { "f", "Dock look: glass shine on tiles, a ring around each count, dividers beside the Mentor mark and the cog, a glow line along the bar. Fishing: the count sits after the name, no empty AH column, no stray lure icon." } } },
  { v = "5.0.796", lines = { { "f", "Keys: a spell you learn now goes on its planned key by itself (Keys settings: New spells, with Change keys on). Only the new spell is written; never in a fight." } } },
  { v = "5.0.795", lines = { { "f", "Stones: a Warlock bar (Combat, Class). Your soul shards, then Healthstone, Soulstone, Firestone and Spellstone. Click makes the stone or uses the one you carry; right-click always makes a new one. Drag the shard to move it." } } },
  { v = "5.0.794", lines = { { "f", "Fishing panel look: fuller skill bar, the last catch glows in its quality colour, coloured tiles, a gold bar on each catch for its share of the value, and New session moved up so the totals line is no longer covered." } } },
  { v = "5.0.793", lines = { { "f", "Action bars and macros: ranks were never moved up on this game version, because its spellbook list comes back empty. Ranks are now asked spell by spell. Press Fix bars now once to catch up; after that new ranks move by themselves." } } },
  { v = "5.0.792", lines = { { "f", "Action bars: a spell whose rank number the game does not give is still moved up when you learn its next rank. Macro ranks check lists every bar spell that is behind and why." } } },
  { v = "5.0.791", lines = { { "f", "Vendors: click a line in Buy here for your professions to buy exactly what is still missing. The tooltip shows how many and the cost first." } } },
  { v = "5.0.790", lines = { { "f", "Items: a potion or food that is weak for your level but right for one of your alts now says keep it for that alt, not sell it. With no alt for it, the line says it is weak for your level." } } },
  { v = "5.0.789", lines = { { "f", "Gold and other lists: pointing at an item row shows the game's own item tooltip, with Mentor's lines under it. It used to need Shift." } } },
  { v = "5.0.788", lines = { { "f", "Thanks: pointing at Thanks at the foot of the main window lists the players by name" } } },
  { v = "5.0.787", lines = { { "f", "Home: the ring around your level has smooth edges (it was built from upright squares and looked jagged on the curve)" } } },
  { v = "5.0.786", lines = { { "f", "Setup: a bar under the title shows how far through you are, the step's name is in your accent colour, the steps behind you are tinted and Next is the highlighted button" } } },
  { v = "5.0.785", lines = { { "f", "Planner: each material has a bar as long as the share you already hold, green when you have it all and red while some is missing; the crafts of this stretch are lit green and the shopping list carries a gold edge. The Talent guide opens with a banner" } } },
  { v = "5.0.784", lines = { { "f", "Fixed: in Bear Form the icon kept saying Switch target, because Demoralizing Roar was treated like a damage-over-time spell that another enemy still needed. Roars and shouts hit every enemy around you and no longer ask for a target switch. Creature tooltips say the same with fewer words: Even: full XP, Zone, XP 102 (at level 17), dropped: ..., Per loot (24) on one line, Shift: details" } } },
  { v = "5.0.783", lines = { { "f", "Six more list windows open with a banner that says how much they hold: Coach, Improve, Adventure, Disenchant, Glossary and the Beast notebook" } } },
  { v = "5.0.782", lines = { { "f", "Supplies and Auction list open with a banner: how many picks or finds the tab holds. Fixed: on the Gold plan a step's small text could sit at the left edge under the step number" } } },
  { v = "5.0.781", lines = { { "f", "Fixed: the Professions banner stayed on screen after you left the Professions page and was drawn over the Me page and its Alts tab" } } },
  { v = "5.0.780", lines = { { "f", "Statistics and Account items open with a banner: Statistics shows how many numbers it holds and its first three as chips, Account items shows how many items are listed, for whom and where" } } },
  { v = "5.0.779", lines = { { "f", "A picked button (a tab, a choice in settings) stays lit: a soft sheen and a line in your accent colour along its foot" } } },
  { v = "5.0.778", lines = { { "f", "Dock: a tile with something to tell (a count, or a card that needs you) is lit from below in its colour. List windows: the row under the mouse is washed in your accent colour" } } },
  { v = "5.0.777", lines = { { "f", "What's new: the New features, Changes and Bug fixes bars fade out to the right behind a bright edge, every line's bullet carries its group's colour, version numbers are larger and the dividers fade in your accent colour" } } },
  { v = "5.0.776", lines = { { "f", "Combat, World, Gear, Learn and Tools pages open with a banner in the page's own colour: its picture and name, how many of its features are on as a bar, and chips for on, off and what the tab you are on holds" } } },
  { v = "5.0.775", lines = { { "f", "Settings: a switch that is on has a round halo in your accent colour behind its knob, and a slider's filled part brightens toward its knob, which carries the same halo. Tooltips in Mentor's skin get a soft light in your accent colour from their top edge" } } },
  { v = "5.0.774", lines = { { "f", "Buttons everywhere light up under the mouse: a soft sheen from the top edge and a line in your accent colour along the foot. Planner, whole route: the step you are on is lit green with a bar as long as the part you have done, finished steps are a dim full bar, and trainer ranks ahead carry a gold edge" } } },
  { v = "5.0.773", lines = { { "f", "Worth: a banner on top with what everything you looted was worth, how many loots and sources, and what one loot brings on average. Settings: each group's title sits on a wash of your accent colour, and its rule and the section rules fade out to the right" } } },
  { v = "5.0.772", lines = { { "f", "Planner: a banner on top with the profession, your skill as a bar toward 300 and what the rest of the way costs. The picked tab in the main window glows: light in your accent colour rises from its underline" } } },
  { v = "5.0.771", lines = { { "f", "Dock cards: the title bar has a wash of the card's colour that fades out and a soft glow behind its picture, and each row's picture has a glow. The Mail warning card is wider, so its last words are no longer cut off" } } },
  { v = "5.0.770", lines = { { "f", "Home page: a Gold strip under the lists shows what you carry toward your goal, what you hold and what your alts hold, with a bar. Click it to open the Gold guide" } } },
  { v = "5.0.769", lines = { { "f", "Feature pages with a list (Statistics, Data and stats, Account items and the rest) open with a banner made from the list: how many entries, what the feature is for, and a chip for each of its first groups" } } },
  { v = "5.0.768", lines = { { "f", "Every page: the head has a soft glow behind its picture, a wash of the page's colour and a rule under it. Every feature row on the Combat, World, Gear, Tools, Learn and Me pages, and every tile, has a wash of colour fading out and a glow behind its picture" } } },
  { v = "5.0.767", lines = { { "f", "Me page: a banner on top with your name, level, race and class, where you are, an experience bar toward the next level, and chips for money, item level and rested. The Character card under it no longer repeats those" } } },
  { v = "5.0.766", lines = { { "f", "Keys page: a banner with how many spells have a key, have none or come later, then the keys in groups by how easy they are to reach, each spell with its picture and its key on the right in the group's colour. Headings in every list window sit on a rule that fades out. Planner: prices in one column on the right" } } },
  { v = "5.0.765", lines = { { "f", "Professions page: the line of numbers is now a banner with all your skill points as one figure and a bar, and Skills, Recipes and Ready as chips you can click. The profession tiles are a little taller, with a bigger picture, a soft glow and a wash of colour" } } },
  { v = "5.0.764", lines = { { "f", "A richer look for every feature page: cards are rounded panels with a wash of their colour and a soft glow behind the picture, headings have a rule that fades out, and pages can open with a banner. Alts overview is the first: a banner with your gold together, top level, mail and upgrades" } } },
  { v = "5.0.763", lines = { { "f", "Chat: 20 reply folders, not 60. Mentor looks for an answer a few times, then waits for you: the helper on your PC beeps when the answer is ready and the new Get button fetches it. Answers that are waiting arrive together, and a reload brings them too" } } },
  { v = "5.0.762", lines = { { "f", "Gold: the coin is round now and its glow is a soft round one that stays inside the header (the square glow spilled over the edge and the bar)" } } },
  { v = "5.0.761", lines = { { "f", "Gold: the coin now glows and twinkles (the first glow did not draw in the game); Sell, Craft, Gather, Ideas and Alts rows have a soft bar as long as their share, the value on the right edge and Auction, Vendor or Keep tags; Farm and the rules have pictures; your name is no longer repeated above the lists" } } },
  { v = "5.0.760", lines = { { "f", "Gold has a new look: a header with a glowing coin, your gold in big figures, Hold, Alts and Left chips and a real bar toward the goal; the plan is now step cards with what each step brings in one right-hand column. The Cards setting switches back to the plain list" } } },
  { v = "5.0.759", lines = { { "f", "Fixed the long freeze at quest turn-ins: the quest bars added their turn-in handler again at every update, so the work doubled with each quest handed in. Enemy card closes by itself (Close setting, 20 seconds). Mailbox: an Alts window lists bag items kept for another character and starts the letter for you. A warning at login when a character's mail is about to run out" } } },
  { v = "5.0.758", lines = { { "f", "Gold: a new gold guide for each of your characters (/am5 gold, or Gear, Shopping). It reads your bags, bank, mail, professions and recipes and writes a plan toward a goal you set: what to auction, what to vendor, what to craft first, what your other characters hold, what you gather that sells and your best creatures. The Ideas tab lists what gold guides for this game say sells, for your level and professions, at your own prices" } } },
  { v = "5.0.757", lines = { { "f", "More game data: 260 more creatures, 161 quests, what 237 creatures drop, 320 item names and 30 more vendors and trainers, mostly from levels 25 to 39. Data nothing needs right now no longer takes up memory. Fixed: trainer spells were noted down with the wrong label." } } },
  { v = "5.0.756", lines = { { "f", "Added: Revive shows when you lack the mana. The button turns blue and says what the spell costs, also in a fight, and turns back by itself when you have enough. New switch: Mana." } } },
  { v = "5.0.755", lines = { { "f", "Fixed: Map icons show again without OpenMap. They were drawn under the explored parts of a zone, so the flight master, trainers, repair and the rest could not be seen; the herb and ore marks too. Added: Nighthaven's flight for druids on the Moonglade map, for druids only." } } },
  { v = "5.0.754", lines = { { "f", "Fixed: Buy stack works. Hold Alt and click an item at a vendor to buy a full stack; the tooltip says how many and for how much. It asked the game in an old way that Forever no longer answers, and wrote down an error each time. Many other places asked the same old way and now get their answers: Sell junk, item prices, names and pictures of items, and spell lookups." } } },
  { v = "5.0.753", lines = { { "f", "Fixed: The Party buffs and target buff cards no longer cause blocked errors in a fight when they are already closed. Closing a window the game protects in a fight now waits until the fight ends." } } },
  { v = "5.0.752", lines = { { "f", "A new main window: the pages are tabs across the top. Home shows your level, five numbers of your choice (Progress, Combat, Character), your other characters, what is next and the guides. Every page has a few sub-pages with its features as rows: click to open, the cogwheel for its settings, the switch for on or off. Settings has six buttons: Look, Windows, Screen, Alerts, Detect, All. Four new themes in your class color: Aurora, Banner, Edge and Onyx. The old themes are still there" } } },
  { v = "5.0.751", lines = { { "f", "A clearer look on every feature page: rounded cards with a heading and icons, one calm card when there is nothing to show, settings groups with rounded corners, whole words on the Home tiles, My class in cards, and the mark for something new on the corner of the menu icon" } } },
  { v = "5.0.750", lines = { { "f", "Druid: shift buttons. One for every form you know, also in a fight, with the form you are in marked green. The Auto button picks the form: water form while you swim, your fighting form in a fight, Travel Form outdoors, else Cat Form. In a form it leaves it. Each part can be turned off, sized and moved." } } },
  { v = "5.0.749", lines = { { "f", "New for druids: a small Druid window. Your mana while you are a cat or bear, with a mark for every shift you can still pay. A line when Clearcasting makes the next cast free. How long your Rejuvenation, Regrowth and Wild Growth still run on each friend. An Innervate button for the healer in your group that lights up when their mana is low. Party buffs also checks Thorns on the tank. Dot next knows Moonfire, Insect Swarm and Rake. Fixed: the Innervate mana icon looked at energy or rage in a form, now it looks at mana." } } },
  { v = "5.0.748", lines = { { "f", "Revive: the button turns green when you are near enough to bring them back. After they release, it measures to where they fell and shows the yards to the body. New switch: Green." } } },
  { v = "5.0.747", lines = { { "f", "Enemy alert: quiet in Moonglade, like in the neutral towns. Druids of both sides go there to train. Turn off Quiet in towns if you want alerts there. Fixed: clicking an alert sound in its settings plays the sound again." } } },
  { v = "5.0.746", lines = { { "f", "Fixed: with a class trainer's window open, Mentor scanned the list again and again. Now it scans once. Changed: slow work at a quest step is spread over several frames, and data loads a moment later instead of in the middle of the step. Added: when the game stops a script for taking too long, the feature's name is written down." } } },
  { v = "5.0.745", lines = { { "f", "Added: Mentor watches for freezes when you accept or hand in a quest and writes down which add-on used the time. Fixed: errors from party buffs, Alts, talent marks and dock cards. Changed: far less work while a trainer window is open." } } },
  { v = "5.0.744", lines = { { "f", "Added: Report. When Mentor hits an error it can send it to the author, only if you press Allow. You can add a note, and See shows exactly what is sent. Your character name goes with it only if you agree to that separately." } } },
  { v = "5.0.743", lines = { { "f", "Changed: the example names in previews and tips are made up." } } },
  { v = "5.0.742", lines = { { "f", "Fixed: Reset and Reset all put settings back and nothing else. They no longer clear what a feature has learned, such as fights, recipes, tamed pets and goals. Fixed: Reset all also reaches features you have not opened yet this session. Changed: an error report says which game event and which feature it came from." } } },
  { v = "5.0.741", lines = { { "f", "Added: Revive. When a party member dies a button opens to bring them back. If you cannot revive, a card says who can, with an Ask button and an arrow to them. Added: Share. Party members with Mentor tell your cast tracker which spell they cast, so it is no longer hidden." } } },
  { v = "5.0.740", lines = { { "f", "Changed: Small improvements to the settings windows." } } },
  { v = "5.0.739", lines = { { "f", "Fixed: Herb, ore and chest names now take the skill colour with a nameplate addon such as Plater too. A card with a cast button no longer causes blocked errors when it closes in a fight; it closes when the fight ends. Changed: The quest window says what the key does, for example Space bar to turn in." } } },
  { v = "5.0.738", lines = { { "f", "Fixed: The Equip card no longer lists a piece you already put on. It looks again when your gear changes and after a fight. Added: Wait. In a group, a finished quest bar stays until everyone on the quest is done, also with Hide done on." } } },
  { v = "5.0.737", lines = { { "f", "Fixed: Your characters no longer show 0 gold, 0 item level and no experience on the Alts page after you leave the game. Log in once on each character to bring its numbers back. Session gold in the History is right again too." } } },
  { v = "5.0.736", lines = { { "f", "Changed: Class and Own profiles now also keep where the health, mana and food buttons and the quest bars sit, and each button's order and skipped items." } } },
  { v = "5.0.735", lines = { { "f", "Fixed: The Eat bar can be dragged again; it no longer jumps back while you move it. The quest bars and the health, mana and food buttons also hold still while you drag them." } } },
  { v = "5.0.734", lines = { { "f", "Added: Travel. At a dock, a card counts down to the next boat or zeppelin, and on board it says when you arrive. Mentor learns each ship from your own rides: stand still as it leaves and as it stops. Two departures teach it how often the ship runs." } } },
  { v = "5.0.733", lines = { { "f", "Added: Profiles per character or class. Open Profiles and pick Shared, Class or Own for this character, and what your other characters use until they choose. A new set starts as a copy of what you have now." } } },
  { v = "5.0.732", lines = { { "f", "Fixed: The Health, Mana and Food buttons could stay hidden after a login or reload until something in your bags changed. They now keep looking until the game has loaded your items, and their check says why a button is hidden." } } },
  { v = "5.0.731", lines = { { "f", "Fixed: Quest bars show your party. The quest is now found through Forever's own quest log, and members without the quest are named too. Added: A Chat tile on the dock opens and closes the Claude chat and shows a mark when an answer is waiting." } } },
  { v = "5.0.730", lines = { { "f", "Added: Notes. Mentor remembers who you grouped with. Right-click a name in the Party window to write a note or mark them Good or Avoid; it shows on their tooltip and when they join your group. Kept on this PC only. Fixed: DoTs count Curse of the Elements for magic damage-over-time spells." } } },
  { v = "5.0.729", lines = { { "f", "Added: Lock. Alt+left-click an item in your bags to lock it: it gets a padlock, Mentor never sells, mails or disenchants it, and while a vendor, the mail or the auction house is open you cannot click it by accident. Added: Sets. Item tooltips say which set bonus you lose by taking a piece off and which one a new piece switches on. Added: Both. A ring is compared with both rings you wear." } } },
  { v = "5.0.728", lines = { { "f", "Added: Party on the quest bars. Under a bar you see how far each party member with the same quest is, and what the party still needs together. Members with Mentor share their counts; for the others Mentor asks the game and shows a question mark when it does not say. Off: Messages, Party." } } },
  { v = "5.0.727", lines = { { "f", "Added: Repair on the Gear card. It names the nearest repair vendor; click it for an arrow. Added: right-click a dock icon for a small menu with the places that go with it, such as repair, trainer, vendor, mailbox or inn, and Snooze. Right-click the Mentor icon for all of them. Off: Dock, Menu." } } },
  { v = "5.0.726", lines = { { "f", "Fixed: the Mail usual window closes when the mailbox closes." } } },
  { v = "5.0.725", lines = { { "f", "Added: a card asks for a reload when a newer Mentor was installed while you play, with a Reload button. It looks about every 45 minutes, and whenever a part of Mentor loads for the first time. It never shows in a fight. Off: Party, Updates." } } },
  { v = "5.0.724", lines = { { "f", "Added: Exact (Dev mode only). NextPress reads your mana, energy or rage, your health and your target's health in steps of 5 percent, also where the game hides them. Life Tap, finishing spells and targets that are about to die are judged on real numbers instead of guesses. It runs in a fight and shortly after, and a reading that is not certain is thrown away." } } },
  { v = "5.0.723", lines = { { "f", "Fixed: the mana estimate in NextPress counts what Life Tap, Dark Pact and your regeneration give back. Fixed: Beacon rings come back by themselves after a flight, a portal or a login. Fixed: green weapons of item level 21 to 30 disenchant into Greater Magic Essence on Forever, and raid epics have their disenchant results." } } },
  { v = "5.0.722", lines = { { "f", "Fixed: map icons with Ring turned off no longer have a black border. They show the picture alone, on the world map and the minimap." }, { "f", "Fixed: the Flight path card no longer offers a path you already have when the game only knows the continent (The Darkened Bank in Duskwood)." }, { "f", "Fixed: map zone levels and the fishing skill step aside when OpenMap or EllesmereUI already writes them, so the lines no longer lie on top of each other." }, { "c", "Changed: \"You can't use this\" on item tooltips is red." }, { "a", "Added: new quests 5 or more levels above you have a red map icon (Map icons, Quests, Red)." }, { "a", "Added: dungeon Runs list the group with classes, and who won each drop with Need or Greed and the roll. Click a run to open or close it." }, { "f", "Fixed: winner names in old runs no longer start with Loot or a code." } } },
  { v = "5.0.721", lines = { { "f", "Added: quests on the map and minimap. A yellow mark where someone has a quest for you now, a green one where you can hand one in, a blue one where a goal is. Point at it for the quests, click for an arrow. Added: Finder has Path (every slot: worn, next, and the piece to aim for by 60, with the best dungeons first), Goals (right-click a piece to pin it, with the next step, the place and the chance, and a line in chat when you get there) and Enchants (slots without one, and a good one for your class and level). Fixed: Finder skipped nearly all rings, necks and trinkets, and could list quests of the other side. Changed: the item, drop, map and creature data take about a third of the memory they did." } } },
  { v = "5.0.720", lines = { { "f", "Added: Beacon writes the name of a herb or vein in the skill colour: red too low, orange always a point, yellow often, green seldom, grey none. Match (Beacon) gives the rings the same colour." } } },
  { v = "5.0.719", lines = { { "f", "Fixed: Beacon never marked anything. It asked the game a question that is always answered no for herbs, ore and chests on Forever. The rings, the red name and the skill line show now. Added: the Beacon check lists the last things it saw." } } },
  { v = "5.0.718", lines = { { "f", "Added: Quest key. Space accepts, continues and completes quests, and opens the finished quest first when you talk to someone. With a reward to choose, press its number, then Space. It never picks for you, and Space jumps as always in a fight and when no window is open. Fixed: the Fishing session and its totals are kept for each character, a new session starts after an hour without a catch, and the weapons-back button remembers each character's own weapons." }, { "f", "Added: Beacon turns the name and the rings red on herbs and ore you cannot gather yet, and says what skill it needs and what you have. The colour is yours to pick (Beacon > Look > Too low). Fixed: Beacon could miss your skill while a group in the skill window was closed." } } },
  { v = "5.0.717", lines = { { "f", "Fixed: Swap no longer writes Find Herbs and Find Minerals across the screen each time Mentor changes over. Tracking you change yourself still shows. Fixed: buff lines in a big font no longer overlap." } } },
  { v = "5.0.716", lines = { { "f", "Fixed: the Mana card no longer says 0% with full mana, and stays away while you are on a flight. Fixed: cards show their icon in the title bar again. Changed: the Reagents card names what is low and how many you have in its title, so it also tells you when the cards are folded." } } },
  { v = "5.0.715", lines = { { "f", "Added: Prices on item tooltips. Vendor, Market and Disenchant in rows with the coins at the right, the best one in green, and how old the scan is. It stays out when another addon lists the same." }, { "f", "Fixed: potions, scrolls, food and elixirs you can use are no longer marked to sell. Mentor reads what the item says: use it, keep it for a level soon, keep it for another character, or sell it when it is no use to you. Changed: the newest settings now start on. Map icons for supplies, battlemasters and spirit healers, the Planner's whole route, Beacon with icons and all things, Swap, Stay, soft screen edges, a brighter night and dungeon, the damage number on DoTs, and Usable in the dungeon journal. Each has its own switch, and Beacon and Swap are listed under Things Mentor can do by itself." } } },
  { v = "5.0.714", lines = { { "f", "Changed: item tooltips are cleaner. One line says what an item is and how it binds, thin rules part the groups, and Mentor's own lines sit together with the verdict first. Left out until you hold Shift: a level you have, full durability, a price another addon lists, the pieces of a set and its later bonuses. Something you wear says Worn, not Sell, and no longer gets its own twin beside it. Item tips > Clean switches back." }, { "f", "Added: Map icons say what a place has for you when you point at one. Vendors list their goods; profession trainers show the ranks they teach with the skill, level and cost, your own skill and the recipes you could learn now; your class trainer lists the spells you can learn with prices; the mailbox and bank list what is in them; the inn shows your hearthstone. Hold Shift for the long list. Added: two buttons in the map's icon menu, Classes and Professions, switch between All and Yours. Changed: Professions on Yours shows only the professions you have." } } },
  { v = "5.0.713", lines = { { "f", "Fixed: the Equipped tooltip no longer flickers while you hover a bag item. Its last lines were drawn in the game's font for a moment each time the game rebuilt it. Changed: your other characters' names show in their class colour in item tooltips, cards and lists." } } },
  { v = "5.0.712", lines = { { "f", "Added: Wanted. Alt-click an item to ask your other characters for it. On a character that has it or can make it, a card says what to send, to whom, and whether it is in your bags, bank or mail. Added: item tooltips say when another character's profession guide needs the item, and those items stay off the sell list. Added: Map icons tells you once when another addon draws the same places and asks which one to use. Fixed: the talent window's NEXT mark moves on as soon as you click a point, without moving the mouse away. Fixed: the Equipped tooltip no longer jumps while you hover a bag item. Fixed: the BoE badge and upgrade arrow no longer stay on a bag button when a bag search puts another item there." } } },
  { v = "5.0.711", lines = { { "f", "Added: Mail items has a search box. Type part of a name to find it in your mailbox; more words narrow it down, Escape or the x clears it. Changed: Mail items fills in the new number when you pick another item, unless you typed your own. Fixed: Take cannot take an item the search has hidden." } } },
  { v = "5.0.710", lines = { { "f", "Added: Map icons. Bank, Auction House, mailboxes, inn, flight master, repair, every class trainer with its class icon and every profession trainer with its profession icon on the map of a zone or city; the ones near you on the minimap. A round button on the map picks what it shows, a click on an icon starts the arrow, and a kind that Questie or Polestar already draws is left to them. Added: Talents follows Forever builds for all nine classes (27 builds, from ForeverDB and Eternadex) in place of the Classic ones. Added: a small demon icon on Grimoires in bags, at the vendor, in tooltips and in What's training shows which demon learns it. Changed: the demon trainer list, its total and Train all use only the best rank of each Grimoire; weak ones sit under Can wait and are not bought by Train all. Changed: the Warlock demon guide has Forever's changes and says which Grimoires are worth it. Fixed: Train all no longer buys spells you ignored. Fixed: a Grimoire is no longer called a recipe for your collection. Fixed: Grimoires written down at a lower level show as available once you reach their level." } } },
  { v = "5.0.709", lines = { { "f", "Changed: Mentor's own short lines show on the message card with the game's messages, instead of in chat. Settings Basics, Messages: Card, Chat or Off. Long messages wrap." } } },
  { v = "5.0.708", lines = { { "f", "Fixed: the body on the Me page was cut off at the head and feet. Fixed: Others on the Me page lists your characters that share your name." } } },
  { v = "5.0.707", lines = { { "f", "Fixed: Create, All and Guide beside the profession window did nothing on this client. Added: a Learn button when you do not know the recipe yet, and Enchant for enchants. Fixed: Mentor's short messages never showed in chat; they do now, with a switch in Settings Basics." } } },
  { v = "5.0.706", lines = { { "f", "Fixed: the Equipped tooltips now look like the main tooltip. Fixed: the Shift menu shows the buff a food gives. Fixed: Received stood twice on an item. Fixed: food that gives more XP is no longer called junk. Changed: dungeon maps look in more places for the game's own map, and show the dungeon's picture when there is none." } } },
  { v = "5.0.705", lines = { { "f", "Fixed: the body on the Alts paperdoll was cut off at the head and feet. Added: NextPress has a Spec button to pick the damage, tank or healer list." } } },
  { v = "5.0.704", lines = { { "f", "Added: the Planner, Professions page and guide count your Legacy points (Working Overtime, Bartering) and say what to do differently because of them. Added: Thanks page for ideas and donations. Added: Theme and dock controls in Settings Basics. Changed: the Finder window is titled Finder. Fixed: Looting no longer stands under Looks." } } },
  { v = "5.0.703", lines = { { "f", "Fixed: Frames could not move the Esc menu. Added: Frames also moves Options, Calendar, the combined bag, Friends, Legacy, Transmog, chat settings and more. Changed: a game window can be dragged by any empty spot, not only its title bar." } } },
  { v = "5.0.702", lines = { { "f", "Added: Alts overview has a paperdoll for every character, like the Me page: what it wears with names, item levels and missing enchants, its body, and its numbers beside it in the Large window. Fixed: worn items of another character stayed on loading." } } },
  { v = "5.0.701", lines = { { "f", "Added: Planner, Whole route: every step to 300 with its skill levels, how many crafts and what they cost. Added: Planner, Route: Cheapest picks, at every skill level, the craft whose materials cost the least at your last Auction House scan, and says what it saves against the guide. The Professions page and the shopping list follow it. Fixed: cloth had no price in the Planner. Thanks to Tamsin for both ideas." } } },
  { v = "5.0.700", lines = { { "f", "Fixed: long boss names on a dungeon's route take two lines instead of being cut off, and the line stops at the last boss. Fixed: a drop says what it is at once, not just Item. Fixed: names on the Can learn tiles of Professions sat over the edge. Fixed: the Upgrade log tile had no picture. Fixed: the Learn guides page shows only the levels at the right." } } },
  { v = "5.0.699", lines = { { "f", "Added: the search knows what you mean: sell finds Auto-sell junk, move finds Move windows and Frames, scale finds text and window size. Changed: search shows settings before items and people of the game, says where each setting is, and scrolls. Changed: a setting you pick in the search opens on its tab with its row lit up. Added: Settings, General has text size, window size, opacity, spacing and the minimap list right on the page. Changed: Settings, Changed is a full scrolling list with the value now, the value before and a Reset for each. Changed: windows open beside the main window, not on top of it. Changed: clearer names in Gear: Finder, Arrows, Upgrade log, Supplies, and Bags no longer needs an extra click. Fixed: the mouse wheel over the Features tiles. Fixed: words running into each other on the Learn guides page. Fixed: two windows on top of each other after an update. Fixed: 1 drops." } } },
  { v = "5.0.698", lines = { { "f", "Changed: the Gear window is new: everything you wear in one strip, and a card per swap with what you wear, what beats it and where to get it. Changed: the dungeon journal shows every dungeon's levels on a ruler with you on it, and a dungeon's bosses as a route. Changed: the Shift menu for food and drinks is a tray of tiles, food at the left and drinks at the right. Changed: item and spell tooltips have the picture at the right and a stripe in the quality colour. Changed: unit tooltips have quiet labels. Changed: mobs your damage over time will finish get a green tick and a thin line, not a skull. Changed: Sparkle is now Beacon, with soft rings. Changed: Professions shows its numbers in one line. Changed: a setting you changed has its name in your accent colour." } } },
  { v = "5.0.697", lines = { { "f", "Changed: the addon describes itself as an all-in-one companion for every player, not only for new ones. Fixed: after Large and back to Compact, the right side of Home ran under the scroll bar. Fixed: some buttons ignored the font picked in Looks. Fixed: items without a name in Gather. Fixed: the Learn guides page shows what each tip says. Fixed: a cut off recipe line on Professions." } } },
  { v = "5.0.696", lines = { { "f", "Fixed: a tab you pull out opens beside the main window and in front of it, never behind. Fixed: dragging a tab anywhere off the tab strip pulls it out, and dropping a window along the top of the main window puts it back. Fixed: long lines on feature pages wrap, they no longer end in dots. Fixed: the mouse wheel moves pages one step for each notch. Fixed: the Learn page had a second Learn card marked Soon. Fixed: the Compact button is always as wide as its name." } } },
  { v = "5.0.695", lines = { { "f", "Fixed: the Fight tab in My class named every line but the pet attack. Fixed: Craft profit and Planner lines were cut off, the material cost is in the tooltip. Fixed: To buy in the Planner shows its total. Fixed: Ready on the Professions page said 0 above a craft marked Ready. Fixed: the Compact button and the Lessons footer were cut off." } } },
  { v = "5.0.694", lines = { { "f", "Added: My class, Learn guides, Lessons and Reminders open as tabs in the main window. Added: Out on a tab, a right-click, or dragging the tab off the window gives it a window of its own. Added: the Tab button, or dropping the window on the main title bar, puts it back. A window you pulled out opens that way next time." } } },
  { v = "5.0.693", lines = { { "f", "Added: My class has Class, Fight and Stats tabs for every class. Added: Paladin class quests for level 20 and 22. Fixed: the mouse wheel scrolls the Features list and the list keeps its place. Fixed: Learn guides drew its cards in a narrow strip on the first opening. Fixed: leveling tips are no longer cut off. Changed: the size button says Large or Compact. Changed: My class and Learn guides are only as tall as their text. Changed: Frames settings say when MoveAny is on and Mentor stands aside." } } },
  { v = "5.0.692", lines = { { "f", "Fixed: the main window keeps one size and one place on every page. Added: + in the title bar makes the window large, - makes it compact again. Long pages scroll inside the window. Changed: tooltips open beside the window and stay on screen. Changed: setting names are short, the full sentence is in the tooltip. Changed: What's new shows one short line per change. Fixed: numbers from the Professions page stayed on other pages. Fixed: an error on Settings after opening Me. Fixed: cut-off text on Me, Craft profit and the Settings preview." } } },
  { v = "5.0.691", lines = { { "f", "Spell tooltips now match the item tooltips: the spell's picture beside its name, a header in your theme colour, cost, range, cast time and cooldown each in their own colour, and the numbers in the description in white (Settings, Tooltips, Item tips, Spell tab)." } } },
  { v = "5.0.690", lines = { { "f", "Mood (Settings, Automation, Mood; everything is off until you choose): a colour mood for the world and one for dungeons (warm, cool, dusk, forest, grim, sunny), soft dark edges under your windows, and a brighter picture at night or in dungeons that puts your own brightness and contrast back afterwards." } } },
  { v = "5.0.689", lines = { { "f", "Professions page: four numbers on top (Skills, Points, Recipes, Ready), slimmer rows and a Next list with what to train, craft or get now. NextPress: the lists of all classes were compared with the simulator lists and improved (area spells, missing cooldowns, better order), and a spell that is out of reach no longer sits in front of one you can use from where you stand." } } },
  { v = "5.0.688", lines = { { "f", "Item tooltips: the item picture beside its name, a header tinted in its quality colour and short stat lines with coloured marks (Settings, Tooltips, Item tips). Settings pages have a new, still compact look: switches on the right, thin lines, names and sliders on one line, and a dot in front of everything you changed. Dev tools: Window shots takes a game screenshot of every new window." } } },
  { v = "5.0.687", lines = { { "f", "New Gear window for Suggest: your character with every slot around it, a green arrow where Mentor knows something better, which dungeon to run next, and each find with how much better it is and where to get it. New: Sparkle makes herbs, ore and chests twinkle as you walk up to them (switch it on first). The world map also shows known herb and ore spots for your gathering skills." } } },
  { v = "5.0.686", lines = { { "f", "New: Frames. Drag the game windows by their title bar and they stay where you put them; Stay keeps several open together; Unlock shows boxes to move, size or hide error text, zone names, loot rolls and popups. Tracking has Swap: Find Herbs and Find Minerals take turns while you travel." } } },
  { v = "5.0.685", lines = { { "f", "The Food, Mana and Health menus stay open while your mouse is on the button or on the menu. They closed by themselves after half a second. The Dungeon journal opens bosses that have no picture without an error." } } },
  { v = "5.0.684", lines = { { "f", "NextPress gave bad advice while levelling: below level 40 it offered the wand before Shadow Bolt and other real spells, also in groups. Now a real spell always comes first, and the wand only when you play alone and mana is low. On packs of three or more, area spells come before single-target ones. Damage-over-time spells are skipped on targets that will not live long enough. Demonology knows Demonic Brand and Decimation." } } },
  { v = "5.0.683", lines = { { "f", "Two new helpers. Hold Shift on the Food, Mana or Health button and a menu opens with everything you carry, what each one gives, and number keys to use it. And a skull now marks every mob that your damage-over-time spells will finish off by themselves, on its nameplate and on the target frame." } } },
  { v = "5.0.682", lines = { { "f", "The Dungeon journal is rebuilt: a picture tile for every dungeon with its level, upgrades and open quests, then a page per dungeon with boss faces and drops, quests with rewards, and the floor map with the bosses on it. Search finds any dungeon, boss, drop or quest." } } },
  { v = "5.0.681", lines = { { "f", "Rotation Lab learns from every player in your group and keeps a book per class that all your characters share, so a new character starts with it; Lab, Statistics and Improve are filed per character (characters with the same first name shared one); a card tells when a newer Mentor is out" } } },
  { v = "5.0.680", lines = { { "f", "Quest items say why: whether you still need it, which of your characters needs it next, or that no quest in Forever uses it; a Waiting card on the character it is for" } } },
  { v = "5.0.679", lines = { { "f", "Rotation Lab reads the damage meter for every group fight now (about half were thrown away before), counts your spells exactly, and learns from others of your class in the group: Lab, Press now" } } },
  { v = "5.0.678", lines = { { "f", "Combat window: Compare tab shows your damage next to each group member, spell by spell; the buff and debuff row is now last on creature tooltips so the lines above stay still; passive buffs that keep renewing are no longer written over your character in fights" } } },
  { v = "5.0.677", lines = { { "f", "Buffs on you say in plain words what they do for you, with your own numbers; New is a tag on the icon of a tile so names are not cut off; short labels on Smart alerts, Party buffs and Messages" } } },
  { v = "5.0.676", lines = { { "f", "Tooltips: every line uses the same font now (lines under the title had stayed in the font of the game)" } } },
  { v = "5.0.675", lines = { { "f", "Loot window: the coin line shows a copper, silver or gold coin to match what you picked up, and the countdown no longer hides behind the buttons" } } },
  { v = "5.0.674", lines = { { "f", "Rotation helper: the wand is not suggested while you move, and the M mark no longer shows on the wand or on channelled spells" } } },
  { v = "5.0.673", lines = { { "f", "Ore and herb tooltips: each person in your group on a line of their own in class colour, with their skill and whether it is enough" } } },
  { v = "5.0.672", lines = { { "f", "Quest bars: put the mouse on the card for a Clear done button, or right-click a bar to clear just that one; Hide done is in its cogwheel" } } },
  { v = "5.0.671", lines = { { "f", "Ore and herb tooltips now list who in your group can gather it; Chat: a colour for you and another for Claude" } } },
  { v = "5.0.670", lines = { { "f", "Chat: a Reload button shows when a newer version is installed, and the window folds while an answer is on its way" } } },
  { v = "5.0.669", lines = { { "f", "Chat: Snip sends a part of your screen with your message, the window resizes by its corner, and the status notes are gone" } } },
  { v = "5.0.668", lines = { { "f", "Chat: messages now go to your main Claude chat and the answers come back into the game; start with ? for the quick Claude on your PC" } } },
  { v = "5.0.667", lines = { { "f", "Chat: 60 reply folders instead of 200, hidden in File Explorer after the helper setup" } } },
  { v = "5.0.666", lines = { { "f", "Chat: messages now reach the helper on your PC with any brightness, contrast or gamma setting" } } },
  { v = "5.0.665", lines = { { "f", "Commands: chat, upgrades, groupwins, setup, tour and showcase open their window again instead of a settings page" } } },
  { v = "5.0.664", lines = { { "f", "Combat text: Skip repeats now stops the game's own buff lines right away; before, they kept coming until the next reload" } } },
  { v = "5.0.663", lines = { { "f", "Chat can now record: type /am5 record and what is wrong, and Claude looks at pictures of the game" } } },
  { v = "5.0.662", lines = { { "f", "Buff text without repeats and the in-game Claude chat fixed" } } },
  { v = "5.0.661", lines = { { "f", "Stones stay where you drop them and a new Aura trace tool" } } },
  { v = "5.0.660", lines = { { "f", "Marked bag items can be hovered and clicked again" } } },
  { v = "5.0.659", lines = { { "f", "Menu rows clear each other in icon-only mode and with Reminders" } } },
  { v = "5.0.658", lines = { { "f", "Menu rows no longer overlap in short windows" } } },
  { v = "5.0.657", lines = { { "f", "Thirteen places now read every value the game returns" } } },
  { v = "5.0.656", lines = { { "f", "Dock tooltip shows the version instead of Beta" } } },
  { v = "5.0.655", lines = { { "f", "Website link with a Copy button" } } },
  { v = "5.0.654", lines = { { "f", "History counts dungeons and boss kills" } } },
  { v = "5.0.653", lines = { { "f", "Group wins reads roll lines more reliably" } } },
  { v = "5.0.652", lines = { { "f", "A window comes to the front when it opens" } } },
  { v = "5.0.651", lines = { { "f", "Quality-of-life check lists the newer switches" } } },
  { v = "5.0.650", lines = { { "f", "New marks are consistent inside a feature you open for the first time" } } },
  { v = "5.0.649", lines = { { "f", "Quality of life settings have a Play tab" } } },
  { v = "5.0.648", lines = { { "f", "Loot at mouse, Fast quest text and Self cast switches" } } },
  { v = "5.0.647", lines = { { "f", "Mage Fire Blast is offered while moving" } } },
  { v = "5.0.646", lines = { { "f", "Rotation learns area spells from two enemies when you keep casting them" } } },
  { v = "5.0.645", lines = { { "f", "Cooldowns switch for numbers on action buttons" } } },
  { v = "5.0.644", lines = { { "f", "Run log names the Forever dungeons" } } },
  { v = "5.0.643", lines = { { "f", "Rare card lists notable drops" } } },
  { v = "5.0.642", lines = { { "f", "Dungeon journal and Camping windows fit their tabs on one row" } } },
  { v = "5.0.641", lines = { { "f", "Rare creature alert card with sound" } } },
  { v = "5.0.640", lines = { { "f", "Worth window tabs fit one row with icons" } } },
  { v = "5.0.639", lines = { { "f", "Worth Nodes tab and a live preview for gather pins" } } },
  { v = "5.0.638", lines = { { "f", "Gather pins on the world map from your own gathering" } } },
  { v = "5.0.637", lines = { { "f", "Easy delete and Level screenshot switches" } } },
  { v = "5.0.636", lines = { { "f", "Frame walks read protected frames safely" } } },
  { v = "5.0.635", lines = { { "f", "Spells with no rule list shows this class only and skips utility spells" } } },
  { v = "5.0.634", lines = { { "f", "Idle OnUpdate report no longer stops on protected frames" } } },
  { v = "5.0.633", lines = { { "f", "Tooltips never repeat a line and node skill number shows once" } } },
  { v = "5.0.632", lines = { { "f", "Sell where drops a repeated vendor price and data packs feed Adventure and drop lines" } } },
  { v = "5.0.631", lines = { { "f", "Node tooltips get their party lines and item tooltips say things once" } } },
  { v = "5.0.630", lines = { { "f", "Fine print stays small and probe ignores empty rows" } } },
  { v = "5.0.629", lines = { { "f", "Group wins reads this game's roll lines and Lead me" } } },
  { v = "5.0.628", lines = { { "f", "Compare tooltips skinned and Group wins winner and seen gatherers" } } },
  { v = "5.0.627", lines = { { "f", "Quest bars Hide done option" } } },
  { v = "5.0.626", lines = { { "f", "Group wins card looks and parsing" } } },
  { v = "5.0.625", lines = { { "f", "Flight path card has an Arrow line" } } },
  { v = "5.0.624", lines = { { "f", "Slim data packs replace the full game database" } } },
  { v = "5.0.623", lines = { { "f", "Tooltip flicker cause fixed and name marks under windows" } } },
  { v = "5.0.622", lines = { { "f", "Disenchant reads the game tooltip and Mail usual shows names" } } },
  { v = "5.0.621", lines = { { "f", "Game database no longer loads by itself" } } },
  { v = "5.0.620", lines = { { "f", "Tooltip resizes once and compare tooltips match" } } },
  { v = "5.0.619", lines = { { "f", "Memory report names what uses the memory" } } },
  { v = "5.0.618", lines = { { "f", "Tooltip Probe v5 measures after restyling" } } },
  { v = "5.0.617", lines = { { "f", "Pet bar tooltip anchor error" } } },
  { v = "5.0.616", lines = { { "f", "Runs tab drop icons on coloured rows" } } },
  { v = "5.0.615", lines = { { "f", "Tooltip text size works from login" } } },
  { v = "5.0.614", lines = { { "f", "Runs tab layout checked in a render" } } },
  { v = "5.0.613", lines = { { "f", "Tooltip Size covers every tooltip and leftover text size fixed" } } },
  { v = "5.0.612", lines = { { "f", "Dungeon run history and Runs tab" } } },
  { v = "5.0.611", lines = { { "f", "Tooltip text size on every tooltip and late lines" } } },
  { v = "5.0.610", lines = { { "f", "New marks one per new feature" } } },
  { v = "5.0.609", lines = { { "f", "Eat bar note fits and Well Fed line is learned" } } },
  { v = "5.0.608", lines = { { "f", "Unit frame tooltip stays put" } } },
  { v = "5.0.607", lines = { { "f", "Dungeon journal: loot pictures on boss rows" } } },
  { v = "5.0.606", lines = { { "f", "New marks on menus, tiles and settings" } } },
  { v = "5.0.605", lines = { { "f", "Eat bar shows when health is hidden" } } },
  { v = "5.0.604", lines = { { "f", "Wand no longer flips to Shadow Bolt" } } },
  { v = "5.0.603", lines = { { "f", "Professions tiles show their whole line" } } },
  { v = "5.0.602", lines = { { "f", "Eat bar as a real bar" } } },
  { v = "5.0.601", lines = { { "f", "Price history on the Sell card" } } },
  { v = "5.0.600", lines = { { "f", "Deals tab in the Auction list" } } },
  { v = "5.0.599", lines = { { "f", "Sell card at the Auction House" } } },
  { v = "5.0.598", lines = { { "f", "Combat dim on Mentor plates" } } },
  { v = "5.0.597", lines = { { "f", "Me page wraps long lines" } } },
  { v = "5.0.596", lines = { { "f", "Saved mail checks the slot" } } },
  { v = "5.0.595", lines = { { "f", "Mail usual checks the slot" } } },
  { v = "5.0.594", lines = { { "f", "Sell coin checks the slot" } } },
  { v = "5.0.593", lines = { { "f", "Equip card safe at shops" } } },
  { v = "5.0.593", lines = { { "f", "Equip card safe at shops" } } },
  { v = "5.0.592", lines = { { "f", "Equip card for bag upgrades" } } },
  { v = "5.0.591", lines = { { "f", "Debug tools: new Tooltip probe button under Item checks that opens the Tooltip Probe report" } } },
  { v = "5.0.590", lines = { { "f", "Tooltip Probe: when text is small on screen, the report says how much bigger to make it and where to change that" } } },
  { v = "5.0.589", lines = { { "f", "Quality of life: new Open bags at vendors switch, off by default, opens your bags with a vendor window and closes them after" } } },
  { v = "5.0.588", lines = { { "f", "Quality of life: new Hide zone name switch, off by default, hides the big zone name when you enter a new area" } } },
  { v = "5.0.587", lines = { { "f", "Quality of life settings are grouped into tabs: Shops, Requests and Game (they had grown into one long list)" } } },
  { v = "5.0.586", lines = { { "f", "Quality of life: new Sound in background switch, off by default, keeps game sound playing when the window is behind another window" } } },
  { v = "5.0.585", lines = { { "f", "Quality of life: new Release in battlegrounds switch, off by default, releases your spirit by itself when you die in a battleground" } } },
  { v = "5.0.584", lines = { { "f", "Quality of life: new Hide errors switch, off by default, hides the red error text in the middle of the screen" } } },
  { v = "5.0.583", lines = { { "f", "Quality of life: new Farther zoom switch with a distance slider, off by default, lets the camera zoom out past the game's normal limit and puts the game setting back when turned off" } } },
  { v = "5.0.582", lines = { { "f", "Quality of life: new Skip cinematics switch, off by default, skips in-game cinematics and movies as they start" } } },
  { v = "5.0.581", lines = { { "f", "Quality of life: new Dismount for actions switch, off by default, gets you off your mount when an action is refused because you are mounted" } } },
  { v = "5.0.580", lines = { { "f", "Tooltip Probe: warns when one tooltip's lines are drawn at several different sizes, the leftover-size problem" } } },
  { v = "5.0.579", lines = { { "f", "Tooltips: a spell or item description no longer shows in a much bigger font after a unit tooltip (a line the health-bar spacer had used kept its large size when the game reused it); lines are now reset to the game's own font and size" } } },
  { v = "5.0.578", lines = { { "f", "Tooltip Probe: the Summary names the add-on that set the UI scale this session (a low scale on a high-resolution screen is often a pixel-perfect or skin add-on)" } } },
  { v = "5.0.577", lines = { { "f", "Tooltip Probe: who changed a scale or added a line is now named correctly (it used to name itself), the probe no longer lists itself as a tooltip add-on, the old noisy history is cleared once, and the size note names Mentor's Text size setting as the reason" } } },
  { v = "5.0.576", lines = { { "f", "Tooltip Probe fixes from your first report: the report no longer cuts off after a few lines, the Add-ons tab lists your add-ons, a low UI scale is a note instead of a warning, the history no longer repeats the same line, the long list of untouched game functions is a one-line count, and font sizes show whole numbers" } } },
  { v = "5.0.575", lines = { { "f", "Quality of life: a new switch to turn down trade requests from people who are not friends or in your guild (off until you switch it on)" } } },
  { v = "5.0.574", lines = { { "f", "Eat bar: a Well Fed line shows the food bonus and how long it has left once the food has given it" } } },
  { v = "5.0.573", lines = { { "f", "New stand-alone add-on Tooltip Probe (folder AM5TipProbe, type /tipprobe): a small button on screen opens a colour report of every tooltip with text sizes and why, scale, position, other add-ons touching tooltips, errors and a history, plus a Copy tab. Nothing runs until a tooltip shows" } } },
  { v = "5.0.572", lines = { { "f", "Quality of life: new switches to accept summons out of combat and to turn down guild invites from strangers (both off until you switch them on)" } } },
  { v = "5.0.571", lines = { { "f", "Quality of life: new switches to turn down duel requests from strangers and to accept resurrections by itself (both off until you switch them on)" } } },
  { v = "5.0.570", lines = { { "f", "Group, party, dot, cast and place checks no longer fail when the game hides a true or false answer in a fight (about 200 places now treat a hidden answer as no)" } } },
  { v = "5.0.569", lines = { { "f", "Group wins: a dock card and a saved history of who won every group loot roll, with Need or Greed, the roll and who else rolled (open with /am5 wins and /am5 wins history)" } } },
  { v = "5.0.568", lines = { { "f", "Stacked cards are not moved or sized during a fight (the Stones card with the Mana coach under it); it is done when the fight ends" } } },
  { v = "5.0.567", lines = { { "f", "Cards sitting with a secure button (Mana coach with the Stones card) wait for the end of a fight instead of being moved while the game blocks it; the long list of blocked actions is gone" } } },
  { v = "5.0.566", lines = { { "f", "Rotation Lab: another class's simulator lines are no longer shown; Demonic Sacrifice no longer adds 15 percent damage to every spell in the theory" } } },
  { v = "5.0.565", lines = { { "f", "Player tooltip: the talent tree name now matches the player's own class (a Priest was shown as Destruction)" } } },
  { v = "5.0.564", lines = { { "f", "Bug report no longer runs too long when the list of load times is asked for again and again; it is built once" } } },
  { v = "5.0.563", lines = { { "f", "Flight path card: skips paths you already hold (also the ones from other flight masters), keeps what it learned, never shows the other side's flight master, and stays quiet until you have opened a flight map once" } } },
  { v = "5.0.562", lines = { { "f", "Dungeon journal no longer runs too long (worn item level is read once per few seconds, not for every item); card row hover frames are not made at the start of combat" } } },
  { v = "5.0.561", lines = { { "f", "Loot roll worn-slot tile shows the item level (same source as the Me page); Chat gets a Stop button" } } },
  { v = "5.0.560", lines = { { "f", "Chat step 2: the game draws your message as a pixel strip, loads reply slots, and a PC helper (AM5ChatHelper) runs Claude Code. Untested until you run the helper." } } },
  { v = "5.0.559", lines = { { "f", "Tooltips: lines Mentor adds to a tooltip now get the same font pass as the lines above them, so one tooltip no longer shows two sizes" } } },
  { v = "5.0.558", lines = { { "f", "Item tooltip: the reason (Why) is no longer written twice when you hold Shift on gear" } } },
  { v = "5.0.557", lines = { { "f", "Fix: the roll window's worn-slot tiles were read by the bag icon scanner as bag slots, which could stop the upgrade and sell icons in bags" } } },
  { v = "5.0.556", lines = { { "f", "Upgrades this session dock card and an Upgrade history window: day, time, item, slot, change, group, content and where it came from" } } },
  { v = "5.0.555", lines = { { "f", "New Chat window: talk to Claude Code from in game (step 1: the window, transcript and outbox; the PC helper comes next)" } } },
  { v = "5.0.554", lines = { { "f", "Loot roll shows the slot and material (Wrist - Mail) and small tiles of what you wear in that slot, or an empty tile" } } },
  { v = "5.0.553", lines = { { "f", "Unit tooltip leaves enough room under the last line for the health numbers, also with a thin bar" } } },
  { v = "5.0.552", lines = { { "f", "Writing a key plan moves a macro or item on a bar button to a free key instead of replacing it, and keeps a macro that already casts the planned spell" } } },
  { v = "5.0.551", lines = { { "f", "Title buttons of dock cards sit in one row so the note button no longer covers the stack button; the title icon backing is a plain square without corner marks" } } },
  { v = "5.0.550", lines = { { "f", "Party buffs card says what is missing and who in the group can cast it" } } },
  { v = "5.0.549", lines = { { "f", "Timed jobs that keep the game busy over 100 ms are listed in the Addon manager report" } } },
  { v = "5.0.548", lines = { { "f", "The search for Polestar lines runs in small slices and only when Polestar is loaded, so quest turn-ins no longer hitch" } } },
  { v = "5.0.547", lines = { { "f", "Party buff check no longer errors on a secret true or false value" } } },
  { v = "5.0.546", lines = { { "f", "Mana coach and Eat bar no longer both show while you drink: once you are drinking, the Eat bar card takes over and the Mana coach card steps aside." } } },
  { v = "5.0.545", lines = { { "f", "Dungeon bar wings: the wing now also follows any boss you see (target, mouse over or nameplate), click the title to switch wing by hand, and the Dungeon bar check lists the zone texts it reads." } } },
  { v = "5.0.544", lines = { { "f", "Trinkets and relics: the roll window now says everyone who can use it should Need (their effect is the point, a stat score cannot judge it), and the item tooltip says CHECK - trinket instead of SELL." } } },
  { v = "5.0.543", lines = { { "f", "New Eat bar: while you eat or drink, a card shows the time left on the food or drink, your health or mana now, the percent you will reach when it ends, how much is still missing, and when you will be full. Rate is measured while you eat. Also in this install: dungeon bar splits by wing, loot roll shows you once." } } },
  { v = "5.0.542", lines = { { "f", "Dungeon bar: a dungeon with wings (Scarlet Monastery: Graveyard, Library, Armory, Cathedral) now shows only the wing you are in, with the wing name in the title and a kill count for that wing. It follows you when you walk into another wing." } } },
  { v = "5.0.541", lines = { { "f", "Loot roll window: your own entry is no longer listed twice (once under your name with extra words, once as You); it is one row, You." } } },
  { v = "5.0.540", lines = { { "f", "Dungeon bar: much smaller by default. The bar never takes more than about 45 percent of the screen width (more bosses wrap to a new row), 6 bosses per row, 3 drops per boss, smaller drop icons." } } },
  { v = "5.0.539", lines = { { "f", "Tooltips: when another addon adds lines after a tooltip was sized (quest lists on the map), the tooltip is sized again so the last line no longer hangs below the frame. Flight path card: a flight master's title (gryphon, hippogryph = Alliance; wind rider, bat = Horde) now also decides the side, so you only see flight paths for your faction." } } },
  { v = "5.0.538", lines = { { "f", "New Reagents card: a card when the reagent your class spends is low or gone (Warlock Soul Shards, Shaman Ankhs, Paladin Symbols of Kings, Priest Sacred Candles, Rogue Flash Powder). Only for those classes, with its own on/off and a Low at setting." } } },
  { v = "5.0.537", lines = { { "f", "Compact list windows: Worth, Planner, Gather, Suggest, Mail items and the loot Items window now use the thin button row and smaller buttons like the Loot window, so they take less room." } } },
  { v = "5.0.536", lines = { { "f", "NextPress: the main and Next icons get a green border and a small M mark when the spell is instant, so you can cast it while moving (option Instant mark in the Look tab, on by default)." } } },
  { v = "5.0.535", lines = { { "f", "Loot window: Loot from Mentor's window is now on by default. The window stays open while the loot window still holds something you have not taken (including when your bags are full), the Inventory full warning clears as soon as you make room (delete, sell or move something), and then a click on the item loots it." } } },
  { v = "5.0.534", lines = { { "f", "New Mail usual window beside the mailbox: it learns what you usually send each person (read from the letter when you press Send); type that name in the Send tab and it lists those items with how many you carry, and Attach usual puts them on the letter (12 fit, the rest wait for Mentor Mail's extra letters). Forget clears a person. Nothing is sent for you." } } },
  { v = "5.0.533", lines = { { "f", "Quest bars: groups are ordered with the turn-in NPC closest to you first (when that NPC is on the map you are on; others follow by name). New Messages switch Nearest turns it off for name order." } } },
  { v = "5.0.532", lines = { { "f", "New Mana coach card: with a mana bar, when mana drops under 40 percent out of combat, a card offers your best drink from your bags with a Use button, warns when you carry no drinks or only a few, and in a fight shows your mana potion when mana is nearly gone. Settings: Mana coach (below percent, drink, stock, potion)." } } },
  { v = "5.0.531", lines = { { "f", "Dock cards: the report note button (Debug mode) no longer sits on top of the stack button; it moves to the left of it." } } },
  { v = "5.0.530", lines = { { "f", "Party buffs: the card lists everyone missing a buff (no more cut-off at four names with a plus count), and each line's tooltip also says who has it." } } },
  { v = "5.0.529", lines = { { "f", "Dock cards: in Debug mode the card is now wide enough for the title plus the note button next to the cogwheel, so the title no longer runs under the buttons." } } },
  { v = "5.0.528", lines = { { "f", "Loot window is more compact: shorter rows, a thinner button row with smaller Loot all and Clear buttons, less empty space in the title area, and it can be narrower (list windows gain a compact option)." } } },
  { v = "5.0.527", lines = { { "f", "Messages: a quest bar disappears when you hand the quest in (or abandon it) instead of waiting for a zone change." } } },
  { v = "5.0.526", lines = { { "f", "Gather turn: new Gatherers window (Gather turn settings > Who gathers) lists everyone in your group with Herbs and Ore each set to auto, yes or no, so a non-Mentor player like an herbalist-only friend or a miner can be put in the right rotation. The rotation now only counts people currently in your group, and says Nobody else known yet instead of Your turn next when you are the only one in it." } } },
  { v = "5.0.525", lines = { { "f", "Messages: separate windows. Quest bars now have a window of their own and the other lines (errors, zones, Polestar, Objective Complete) another; each moves, resizes and fades on its own with its own cogwheel and reset. The new Split switch (on by default) puts everything back in one window when off." } } },
  { v = "5.0.524", lines = { { "f", "Fix: dock card rows showed no text in 5.0.523 (a comment swallowed the line); rows are back. Node tooltips: the party line now appears on nodes that read just Mining (65) as well as Requires Mining (65), shows your own skill, each Mentor user's skill (green if they can gather it, orange if not), and lists group members who do not run Mentor as not known." } } },
  { v = "5.0.523", lines = { { "f", "Messages card: quest bars are clickable (left-click opens the quest in the quest log; when the quest is complete, a map icon next to done leads you to the turn-in NPC), and bars are grouped under the NPC they are handed in to. Dock cards: row text uses the whole width of a wide card instead of wrapping in a narrow strip." } } },
  { v = "5.0.522", lines = { { "f", "New Gather turn: in a group, when someone loots a herb or ore (read from the loot chat), a card shows who gathered last and whose turn is next in a rotation. Mentor users count when their hello says they have Herbalism or Mining, others once you have seen them gather. Herbs and ore each have their own switch." } } },
  { v = "5.0.521", lines = { { "f", "Messages card: quest bars stay together on top with the error and other lines under them (they were mixed in order), and every line gets a small icon (red warning for errors, map for zones and discoveries, note for the rest). New Line icons switch. Plus the 5.0.520 cogwheel with size, opacity, lock and reset." } } },
  { v = "5.0.520", lines = { { "f", "Messages card: a cogwheel in its corner (while the mouse is on the card) opens quick options: size, opacity, lock and reset. The card also stays while the mouse is on it. New Opacity and Lock position settings." } } },
  { v = "5.0.519", lines = { { "f", "Messages card: moves (drag it, it stays there, right-click puts it back), tighter quest bars that say how many are left, and Polestar's pop-up lines (Polestar: ... is ready to turn in) show on the themed card instead of Polestar's own box." } } },
  { v = "5.0.518", lines = { { "f", "Messages card: moves (drag it, it stays there, right-click puts it back), tighter quest bars that say how many are left, and Polestar's pop-up lines (Polestar: ... is ready to turn in) show on the themed card instead of Polestar's own box." } } },
  { v = "5.0.517", lines = { { "f", "Creature stats (Level range, Zones, Experience, Health, Kills) can each be shown on the tooltip, in a Stats window, or both (Unit tooltip > Stats > Show in). The window is a card in the dock that opens when you point at or target a creature, stays where you put it, and right-click snoozes it." } } },
  { v = "5.0.516", lines = { { "f", "Messages card: only as wide and tall as its text (a zone name like Thelsamar no longer sits in a wide box), text centred, tighter line spacing, shorter quest bars." } } },
  { v = "5.0.515", lines = { { "f", "Items: Copper Ore and other trade goods now say SELL - Auction House (in green) when the Auction House pays clearly more than the vendor, the same rule as the Sell where line, so the two no longer disagree." } } },
  { v = "5.0.514", lines = { { "f", "Messages card: the Discovered: ... text (new area found) is found on screen after the zone change, hidden and shown on the themed card instead, and the Messages check says which text it took over." } } },
  { v = "5.0.513", lines = { { "f", "Messages card: the panel now comes back every time the card shows (it only showed for the first message, so later ones such as Objective Complete and Trade complete were plain yellow text). Quest bars now stay until you travel to a new zone. Chat bubbles (say, yell, party, NPC speech) get the Mentor panel. The loot Keep until zone change option is off by default." } } },
  { v = "5.0.512", lines = { { "f", "Loot card: a quest item you already carry (Unique, can't carry more) is listed as left behind but no longer blinks or holds the card open. New Keep until I change zone: everything you loot collects in one growing list, the card stays open until you travel to a new zone, then it clears and closes." } } },
  { v = "5.0.511", lines = { { "f", "Smart alerts: arriving in a city or zone with a flight master whose flight path you have not picked up shows a card that points you to them" } } },
  { v = "5.0.510", lines = { { "f", "Zone and subzone names show on the themed Messages card instead of the game's big yellow text" } } },
  { v = "5.0.509", lines = { { "f", "Every item with a use or equip effect (potions, food, elixirs, scrolls) says whether its stats or mana suit this class or which other character should use it, not only scrolls" } } },
  { v = "5.0.508", lines = { { "f", "Stat scrolls and elixirs say whether the stat suits this class (good for your Hunter) or which of your other characters should use it (USE - on Rook Druid), instead of a bare USE" } } },
  { v = "5.0.507", lines = { { "f", "Node tooltip lists only group members who have the profession, green if they can gather it and orange if not; pointing at a lootable dead creature with full bags shows a Bags full line" } } },
  { v = "5.0.506", lines = { { "f", "Every game tooltip is kept on screen: clamped to the screen and scaled down when a long list (such as the party quest list over the sword icon) is wider or taller than the screen" } } },
  { v = "5.0.505", lines = { { "f", "Node tooltips list who in the group can gather it and their skill level (Mentor users); other on-screen message frames (Discovered, Trade complete) are hooked onto the themed Messages card" } } },
  { v = "5.0.504", lines = { { "f", "Creature tooltips: for a quest item it drops that you have none of in your bags, a line says where you hold one (your bank, mail or another character)" } } },
  { v = "5.0.503", lines = { { "f", "Messages card: the game text for status lines such as Trade complete is hidden and shown on the themed card; the game raising the text back is put down again" } } },
  { v = "5.0.502", lines = { { "f", "Minimap mail icon click shows what the mailbox held when last opened (letters, gold, items with counts) and who wrote since. Targeting a friendly player lists what you can cast or use on them that they lack; Soulstone added and not shown as missing when anyone in the group has one" } } },
  { v = "5.0.501", lines = { { "f", "Clicking the minimap mail icon shows what the mailbox held when you last opened it (letters, gold, items with counts) and who has written since" } } },
  { v = "5.0.500", lines = { { "f", "NextPress: a cast longer than the target has left to live (judged from how fast its health is falling) is skipped and the next rule is used, e.g. no 3 second Shadow Bolt on a mob with 1 second left" } } },
  { v = "5.0.499", lines = { { "f", "Mail: new Items tab lists every item in the mailbox with its total; type a number and Take collects stacks until you have that many. The game's 12-item attach error is hidden while Mentor Mail carries the extra letters" } } },
  { v = "5.0.498", lines = { { "f", "Messages card: the game's own message text is cleared as each message arrives, so it no longer comes back after the first one" } } },
  { v = "5.0.497", lines = { { "f", "Party buffs card gets an Apply button: it casts the next buff you can (Fortitude, Mark of the Wild, Intellect, Blessing) on the member who lacks it, or uses a scroll from your bags on yourself" } } },
  { v = "5.0.496", lines = { { "f", "Messages card also reads the game's info and error events directly and keeps the game text hidden, so quest objectives and inventory full land on the styled card" } } },
  { v = "5.0.495", lines = { { "f", "Party buffs: food and the sleeping bag are shown for information only; only buffs a group member can cast are asked for in chat" } } },
  { v = "5.0.494", lines = { { "f", "Messages card: quest progress (like 19/30) shows as a bar with the count and needed, filling and turning orange, yellow, green as you get closer" } } },
  { v = "5.0.493", lines = { { "f", "New Messages card: quest progress, errors and raid warnings show on a card styled like the Mentor tooltips (seconds and size settings)" } } },
  { v = "5.0.492", lines = { { "f", "Loot card blinks with an orange frame and warm title while a quest item is left behind (setting: Blink for a quest item); the countdown text no longer overlaps the title" } } },
  { v = "5.0.491", lines = { { "f", "Loot roll window: who is you is now decided by name, so your roll and the winner's no longer swap places" } } },
  { v = "5.0.490", lines = { { "f", "New Party buffs card: lists buffs your group members are missing (sleeping bag Well-Rested, Well Fed, Fortitude, Mark of the Wild, Intellect, Blessings) and a click asks in party chat" } } },
  { v = "5.0.489", lines = { { "f", "Dungeon journal: new Pickup tab lists the dungeon quests you can pick up at your level in the order to do the dungeons, plus the ones coming up; tooltips no longer carry another addon's small label font into the next tooltip" } } },
  { v = "5.0.488", lines = { { "f", "Tooltips: a line left at a sliver size by the compact squeeze can no longer show tiny text on the next tooltip (quest card labels)" } } },
  { v = "5.0.487", lines = { { "f", "Dock: it returns to the spot you gave it if anything moves it (login, another addon, screen or scale change)" } } },
  { v = "5.0.486", lines = { { "f", "Professions card: the skill-up chance is now a coloured bar like the profession window (orange, yellow, green, grey, a marker at your skill, the chance on the right)" } } },
  { v = "5.0.485", lines = { { "f", "Trainer: the Train button lights up green when the picked skill can be learned, red with a dollar sign when you cannot pay, plain when nothing is picked" } } },
  { v = "5.0.484", lines = { { "f", "Professions card: the skill-up chance of the craft the guide wants now is shown right under the Skill bar, with its own on and off line" } } },
  { v = "5.0.483", lines = { { "f", "Unit tooltip: a huge stretched tooltip is now corrected again and again (the limit of twelve fixes is gone), also while it stays open" } } },
  { v = "5.0.482", lines = { { "f", "Mana on Forever: rules that need low mana (Life Tap below 25 percent) and mana above limits now use the spell cost ladder when mana is hidden in a fight" } } },
  { v = "5.0.481", lines = { { "f", "Rotation Lab: the idle message now says the with and without tests are not needed because your fights vary too much, and that Mentor uses damage per cast instead" } } },
  { v = "5.0.480", lines = { { "f", "Tooltips: a blank row squeezed to size 3 gets its normal size back the moment text appears in it, so tooltip text no longer turns tiny and unreadable" } } },
  { v = "5.0.479", lines = { { "f", "Rotation Lab: says why it is waiting instead of OFF; the levelling wand row no longer flashes back while a spell is being cast" } } },
  { v = "5.0.478", lines = { { "f", "Best for you: a Craftable tab with the best food, potions, elixirs and bandages your known recipes make for your level and class" } } },
  { v = "5.0.477", lines = { { "f", "Enemy card and Seen list show your kills and deaths against each player (K/D and ratio)" } } },
  { v = "5.0.476", lines = { { "f", "Places: tooltips say what each place does; profession trainers show your rank and the next step you can learn" } } },
  { v = "5.0.475", lines = { { "f", "Mail: a zero part of the money (like 0 copper) is no longer shown" } } },
  { v = "5.0.474", lines = { { "f", "Mail: money shows as coins (gold, silver, copper pictures) in the letter list, tooltips, the letter window and the totals line" } } },
  { v = "5.0.473", lines = { { "f", "Cards: the row hover frame is no longer made in combat, so the game stops logging an action blocked" } } },
  { v = "5.0.472", lines = { { "f", "Bank: an Amount button next to Move all (type how many), a Save button on each moved item (save to deposit or remove), and an x to forget one" } } },
  { v = "5.0.471", lines = { { "f", "Plate style: the cast bar is a little taller so its text fits" } } },
  { v = "5.0.470", lines = { { "f", "Nameplates: Plate style, Mentor's own customizable plate (health bar, name and level, cast bar, raid mark, elite badge) beside or replacing your plate addon's" } } },
  { v = "5.0.469", lines = { { "f", "Window note button: guarded so a mail window opening from a game event cannot raise an error" } } },
  { v = "5.0.468", lines = { { "f", "Mail: letter tooltips sit inside the mail list and no longer cover the opened letter" } } },
  { v = "5.0.467", lines = { { "f", "Window title bar: the note button no longer errors when a window opens (mail window)" } } },
  { v = "5.0.466", lines = { { "f", "Mail: click a letter opens it with its attachments, right-click collects everything in it" } } },
  { v = "5.0.465", lines = { { "f", "Removed 51 unused functions" } } },
  { v = "5.0.464", lines = { { "f", "Slider knob clears the label" } } },
  { v = "5.0.463", lines = { { "f", "Slider labels stop before the value" } } },
  { v = "5.0.462", lines = { { "f", "Tour bubble always on top" } } },
  { v = "5.0.461", lines = { { "f", "Settings: Looks and dock joined General" } } },
  { v = "5.0.460", lines = { { "f", "Professions tile text clears the Find trainer button" } } },
  { v = "5.0.459", lines = { { "f", "Adventure Sights tab" } } },
  { v = "5.0.458", lines = { { "f", "Adventure guide" } } },
  { v = "5.0.457", lines = { { "f", "Tile names shortened to one word" } } },
  { v = "5.0.456", lines = { { "f", "Auction advisor: Post at price" } } },
  { v = "5.0.455", lines = { { "f", "Alts overview: each character card shows an upgrade line when another character carries gear for it, or when the one you are on holds gear for another alt; the character page lists them" } } },
  { v = "5.0.454", lines = { { "f", "Mouse 4 / 5 go Back / Forward while the pointer is over the Mentor window" } } },
  { v = "5.0.453", lines = { { "f", "Me page: compact Character panel with professions and other characters; Alts Back and tile return to the list" } } },
  { v = "5.0.452", lines = { { "f", "Alt upgrades follow each alt's spec: tick Damage / Tank / Heal on its page, or let talents decide" } } },
  { v = "5.0.451", lines = { { "f", "Auction advisor: sales history and your results from mailbox invoices" } } },
  { v = "5.0.450", lines = { { "f", "Zone worth card: best creatures when you enter a zone" } } },
  { v = "5.0.449", lines = { { "f", "Play style (Safe, Burst, Long fights) leans gear stat values for every class" } } },
  { v = "5.0.448", lines = { { "f", "Craft profit: lists only profitable crafts, fits one page, no garbled losses" } } },
  { v = "5.0.447", lines = { { "f", "Auction advisor: what to buy, sell and craft for profit" } } },
  { v = "5.0.446", lines = { { "f", "Rare card for rare monsters: notable drops and upgrades" } } },
  { v = "5.0.445", lines = { { "f", "Rare card for rare monsters: notable drops and upgrades" } } },
  { v = "5.0.445", lines = { { "f", "Craft profit: cheapest skill-up list" } } },
  { v = "5.0.444", lines = { { "f", "Craft profit: every recipe you know by profit" } } },
  { v = "5.0.443", lines = { { "f", "Disenchant window: the mats are no longer a tab; what disenchanting gave you this session shows under the list as icon, name and quantity (nothing shows until you have disenchanted something)" } } },
  { v = "5.0.442", lines = { { "f", "Alts overview: each character is a card (class colour, level, level bar, zone, gold, rested, professions); click a card to open that character's page with overview, stats, professions with bars and what it wears; a total line on top. Mentor now also records race, guild, health, mana, stats and bag space for each character" } } },
  { v = "5.0.441", lines = { { "f", "Professions: a recipe, pattern or formula you still have to buy now shows a Learn line with who sells it, where, and a click that leads you there (the line never showed because of a bug); the Planner's Learn first row works the same" } } },
  { v = "5.0.440", lines = { { "f", "Fixed: the craft line on the Professions page tiles showed only two dots in a narrow window (my last change); it is one full line again, cut with dots only when it really is too long" } } },
  { v = "5.0.439", lines = { { "f", "Fixed a scroll bar from a page you had left coming back on top of the Combat page's switches" } } },
  { v = "5.0.438", lines = { { "f", "Area pages always leave room for the scroll bar (Combat and Tools switches); settings section titles get more room" } } },
  { v = "5.0.437", lines = { { "f", "Layout audit fixes: scroll bar no longer sits over the right column's switches (Combat, Tools pages); Settings filter Reset button clear of Off; Automation header reads Automatic actions; Always accept invites label shortened; tile names clear of their switches" } } },
  { v = "5.0.436", lines = { { "f", "Professions page: the craft line stops before the Find trainer button (full text in the tile tip); Pinned page no longer says nothing pinned twice" } } },
  { v = "5.0.435", lines = { { "f", "Alts overview: a new Across your characters block at the top with upgrades waiting on alts (click opens them), who has each profession (best first), who has mail, and items your professions still need that alts hold. Characters with the same name show their level. Test: open the Alts overview." } } },
  { v = "5.0.434", lines = { { "f", "Settings All features and the Features page are now both collapsible by group (click a group name; the choice is remembered). The Features page is the what and how view (tile tips list what each feature does), Settings All features is the compact list that opens each feature's settings. Test: fold a group on both." } } },
  { v = "5.0.433", lines = { { "f", "History window looks: every tab now uses real cards (coloured edge, icon, title, value on the right, dim detail), real progress bars, aligned rows, and a thick line under each section heading. Test: open History and click through every tab." } } },
  { v = "5.0.432", lines = { { "f", "Item tooltip preview now shows the game's real tooltip for your best bag item beside the preview (fonts, border and Mentor's lines exactly as in game) instead of a mock text box. Test: Settings, Items and bags, open the preview." } } },
  { v = "5.0.431", lines = { { "f", "Search finds NPCs and items: type 3+ letters (for example tharynn) and vendors show as NPC results, items a vendor sells show with who sells them and the price; clicking opens what the vendor sells and leads you there. Test: search tharynn, then search brilliant smallfish." } } },
  { v = "5.0.430", lines = { { "f", "Dev/Debug only: every window gets a ? button in its title bar that opens an attached note box (Log a note with the window name and version, Shot to take a screenshot, Copy all to read every note). Test: with Dev mode on, click the ? on any window." } } },
  { v = "5.0.429", lines = { { "f", "Clicking a vendor line (the recipe to buy, or a reagent a vendor sells) now opens a card with what that vendor sells, even far away, plus the arrow to the vendor. Test: click LEARN: buy the recipe from ... in the Cooking panel from anywhere." } } },
  { v = "5.0.428", lines = { { "f", "Profession side panel: HAVE and partial lines now say where the item is (bags, bank, mail, alts); new Create / All / Guide xN buttons make the guide's current recipe in the open profession window. Test: open Cooking, press Create, All, or Guide." } } },
  { v = "5.0.427", lines = { { "f", "Cooking/profession panels hide the Buy Recipe note once the recipe is learned or is in your bags. Test: with Cooking at 46, Brilliant Smallfish shows no Buy Recipe line." } } },
  { v = "5.0.426", lines = { { "f", "Vendor window: 'Buy here for your professions' now also lists the recipe, pattern or formula your next profession step needs when the vendor sells it (row 'Buy recipe', tag 'Learn' on the item). Test: stand at Tharynn Bouden with Cooking at 34, the Buy window lists Recipe: Brilliant Smallfish." } } },
  { v = "5.0.425", lines = { { "f", "Profession materials now show where the item is and how to get it: hovering a material in the side panel, on the Professions page (now with item icons) or in the Planner (new Materials list with icons) shows the item tooltip, who has it (each character's bags, bank, mail) and how to get it (vendor and price, drops, disenchant, Auction House). Test: open Cooking, hover Raw Brilliant Smallfish in the side panel, the Professions page and the Planner." } } },
  { v = "5.0.424", lines = { { "f", "Bags card: smaller, tighter tiles (icon 24, tile width 100, smaller gaps and fonts) and 5 tiles per row, so the card is about a third smaller. Your own Icon size and Tiles per row settings stay as you set them. Test: open the Bags card." } } },
  { v = "5.0.423", lines = { { "f", "Corner cogwheel on cards without a title bar (Stones card): it now sits next to the card's icons instead of the far corner, has its own screen layer so nothing covers it, no longer flickers (it hides a moment after the mouse leaves), and opens on click. Test: hover the Stones card icons and click the cog." } } },
  { v = "5.0.422", lines = { { "f", "Professions: the side panel LEARN and WHERE lines are clickable (an arrow leads you to the recipe vendor or trainer) and each material line has its icon; the Professions page shows a clickable Learn line (recipe vendor or trainer, click to be led there); the Planner starts with Learn first (who sells the recipe, where, click for the arrow); the Gear you can craft line only shows for professions that make gear (not Cooking, First Aid, Mining). Test: open Cooking and click the Learn line, open the Planner, and check Cooking has no Gear line." } } },
  { v = "5.0.421", lines = { { "f", "Professions side panel: the LEARN and WHERE lines are clickable (an arrow leads you to the recipe vendor or trainer), and each material line has its item icon. Test: open Cooking, click the LEARN line and follow the arrow; hover it for the tooltip." } } },
  { v = "5.0.420", lines = { { "f", "Food / Heal / Mana button tooltip: the box is sized again after its wrapped lines are measured, so the last line (Drag to move...) no longer hangs outside the box. Test: hover a Food button." } } },
  { v = "5.0.419", lines = { { "f", "Professions side panel: a skill bar on top, wider panel with more line spacing, and the materials lines now say what you have (NEED Raw Brilliant Smallfish x17 more, you have 27 of 44; HAVE lines when covered), counting bags, bank, mail and your other characters. Test: open Cooking or any profession window and read the panel beside it." } } },
  { v = "5.0.418", lines = { { "f", "Mail card: each sender is on its own line in its class colour; clicking a line opens the Mentor mail window (Characters tab) and the tooltip lists what is already known about the mailbox. Test: log in with mail waiting from another of your characters, hover and click a line on the Mail card." } } },
  { v = "5.0.417", lines = { { "f", "Profession materials: Buy counts, the Buy here window and make-now counts now include what you already own anywhere (this character's bank and mail, and every other character's bags, bank and mail, from Account items). The Buy here window no longer lists items you already have enough of. Test: at a vendor with an item a profession needs that an alt or your bank holds; the Buy tag should drop or say Enough and the window should hide." } } },
  { v = "5.0.416", lines = { { "f", "Bank panel: an item dropped anywhere on the panel moves all its stacks (not only on the button); a Moved this visit list shows what was moved and how many; Usually lists fill after one move (setting Usual after now starts at 1; an existing setting stays as it was). Test: open the bank, drop an item onto the panel, read Moved this visit; reopen the bank and the item shows under Usually banked." } } },
  { v = "5.0.415", lines = { { "f", "Profession window: recipe tags (MAKE NOW, ON GEAR...) shorten when the recipe name is long so they never sit on the name (Enchanting). Reagent tooltips now say how you get the item: Vendor with place and price, Drops with the mob and chance, Disenchant (which items give it), and the Auction House price; only what is known. New switch Where reagents come from in Professions > Overlays. Test: open Enchanting, hover Lesser Magic Essence or Strange Dust in a recipe, and look at the recipe list tags on Chest enchants." } } },
  { v = "5.0.414", lines = { { "f", "Disenchant window: new Mats button lists every mat Disenchant gave you this session (counted from your loot messages for 5 seconds after each finished Disenchant; nothing listens otherwise), with a casts total. Test: disenchant a few items, press Mats in the Disenchant window; Mats check in the Disenchant actions copies the tally." } } },
  { v = "5.0.413", lines = { { "f", "New Bank feature (Gear > Bank): while the bank is open a small panel lists what you usually put into the bank and what you usually take out (learned from what you actually move, like the Mail saved list), with a Move all per item that moves every stack into the bank or back into your bags, plus Bank usual and Take usual for the whole list. A drop zone moves all stacks of any item you drag onto it. Works with any bank or bag window. Test: open the bank, move a few stacks of cloth in twice, reopen the bank, see them listed; drag an item onto the drop button; run Bank check in the Debug tools if anything does not move." } } },
  { v = "5.0.412", lines = { { "f", "Disenchant: after a 'You are busy looting' (full bags left the loot window open) the next clicks did nothing and an 'Equipping this item will bind it to you' popup stayed up. The window now closes the stuck loot window on that error, drops a stuck spell cursor, and closes that equip popup after a click, so you can click the item again. Test: fill your bags, disenchant an item so the loot cannot be taken, then click another item in Disenchant." } } },
  { v = "5.0.411", lines = { { "f", "Mail: a card warns when mail waiting on another of your characters is about to expire (default 3 days, slider 1-7; on or off in Mail > Card). It shows at login and after you close a mailbox, naming each character and the days left. Test: log in with a character whose saved mailbox has letters with 3 or fewer days left (the Mail > Characters tab shows the days left)." } } },
  { v = "5.0.410", lines = { { "f", "Mail: the Characters tab now records each character's mailbox separately (they were all saved under one shared name, so the others stayed 'mailbox not read yet'): open a character's mailbox once and it shows there. Send tab: the Send button shows the postage (for example Send 30c, or the total for several letters). Test: open the mailbox on two characters, then check Mail > Characters; open Mail > Send and add an item." } } },
  { v = "5.0.409", lines = { { "f", "Mail: new Reagents filter in the inbox filter row (next to Items): shows only letters that hold trade goods and profession materials such as wool, linen, ore, herbs, leather and fish. Test: open the mailbox, click the new cloth icon after Items." } } },
  { v = "5.0.408", lines = { { "f", "Profession window: the MAKE NOW / MAKE 1ST / LATER tags no longer sit on top of the recipe name and its [count]; they sit at the right end of the row. Test: open Tailoring (or any profession window) and look at the recipe list tags." } } },
  { v = "5.0.407", lines = { { "f", "Professions Find trainer: when the next rank is a book or quest (Fishing at 125: Expert Fishing), the tooltip no longer lists nearby trainers who cannot teach it (Myizz Luckycatch); it names the book and who sells it (Old Man Heming, Booty Bay), the click leads there, and the tile line says Buy the book for Expert Fishing instead of Train. Test: hover Find trainer on Fishing." } } },
  { v = "5.0.406", lines = { { "f", "New rule for every page: a feature with nothing of its own to show (Sleeping bag, World tips, Nameplates and 58 more) has no page; its tile opens its settings in a window of their own, with its own buttons (Show a sample, Preview) in that window. A page with real content (Alts overview, Mail, Loot, Gear and so on) shows only that content and a Settings button that opens the same window; the settings list and live preview no longer sit on the page. Also: Azeroth Mentor now has its own page in the game's Options > AddOns list, with buttons that open Mentor and the addon manager. Test: click Sleeping bag, Nameplates, Alts overview > Settings; open Esc > Options > AddOns > Azeroth Mentor." } } },
  { v = "5.0.405", lines = { { "f", "Game Menu: the AM Core | Addons button no longer sits on top of Polestar (or other addons' own menu buttons): it is placed under the lowest addon button and re-checked as skins re-lay the menu. Also from 5.0.404 work: Professions Find trainer tooltip names the next rank's teacher with zone and place (a book or quest on Forever, e.g. Expert Fishing: Old Man Heming, Booty Bay) and the Fishing card no longer shows Astaia or needs level 0. Test: open the Esc menu with Polestar on; hover Find trainer on a profession tile." } } },
  { v = "5.0.404", lines = { { "f", "Professions: the Find trainer tooltip now names the next rank to learn and who teaches it with zone and place (Expert at skill 125 and so on), and on Forever says when it is a book or a quest, not a trainer (Fishing: Old Man Heming in Booty Bay). Clicking it leads to that person. The Fishing card no longer says to train from Astaia: it says buy the book and where, and no longer shows needs level 0. Test: hover Find trainer on each profession tile; open the Fishing card." } } },
  { v = "5.0.403", lines = { { "f", "The small cogwheel in the corner of a card without a title bar (the Stones card with the soulstone) now sits above its tiles, so it no longer flickers on hover and opens the options when clicked. Test: hover the top right corner of the Stones card and click the cogwheel." } } },
  { v = "5.0.402", lines = { { "f", "Disenchant: rings, necklaces, trinkets and relics are no longer offered for disenchanting (the game says Cannot be disenchanted on them, yet the Disenchant window listed a ring). Test: open the Disenchant window with a ring in your bags, the ring is gone from the list." } } },
  { v = "5.0.401", lines = { { "f", "New Features page in the menu: a tile for everything Mentor can do, grouped by page, each tile goes straight to its feature. Small features (PvP zone card, World tips, Style, Suggest and about twenty more) no longer open an empty page: the tile opens the feature itself, or a small window with Enabled, Detect, Preview and its few settings (Shift-click the tile for that window). Fixed the Detect switch of the page you left showing on top of the next page's buttons (Suggest, Alts overview). Feature pages are as tall as their content instead of a tall empty window, and narrower. Test: open Features, click PvP zones, World tips and Suggest, then open Me then Alts overview." } } },
  { v = "5.0.400", lines = { { "f", "Level card tooltips now say where: the Trainer line names your class trainer and where, with a click for an arrow; dungeon lines give zone and place; profession lines name the trainer, book or quest giver and where" } } },
  { v = "5.0.399", lines = { { "f", "ForeverDB (about 100 MB) no longer loads from item or creature tooltips. New Data setting in Worth: On request (default, loads only when Suggest, Journal, Crafts, Worth or Vendor need it), Always, or Off" } } },
  { v = "5.0.398", lines = { { "f", "Data report: finds who loads ForeverDB (about 100 MB). Mentor now watches the load and names the addon that asked for it" } } },
  { v = "5.0.397", lines = { { "f", "Dungeon journal redesign: level strip per dungeon with a tick where you are, colour accents, upgrade and soon chips, Look-ahead level bands with bars, Guide with worth-it summary on top, quest cards with Lead me there, and per-boss upgrade chips. Row dressing (edge colour, wash, strip, bar, chip) is now available to every list window" } } },
  { v = "5.0.396", lines = { { "f", "Dungeon journal fix: the upgrade counts, Look-ahead and Guide worth-it lines were always zero (the item type was lost); now they count armor that beats what you wear. Journal tabs got icons" } } },
  { v = "5.0.395", lines = { { "f", "Mana check dev tool: first step of the Forever mana plan. It watches which of your mana spells turn no mana (readable in combat), builds the cost ladder, leaves out spells blocked for other reasons, and logs each flip" } } },
  { v = "5.0.394", lines = { { "f", "Mana check dev tool: first step of the Forever mana plan. It watches which of your mana spells turn no mana (readable in combat), builds the cost ladder and logs each flip" } } },
  { v = "5.0.394", lines = { { "f", "Dungeon journal: upgrades per dungeon for your class and level, a Look-ahead tab for armor that unlocks in the next levels, and a Guide tab with the quests to pick up first and a lead me there arrow" } } },
  { v = "5.0.393", lines = { { "f", "Style: Suggest can be filtered by No dungeons, Dungeons, Buy it, This zone or Get it now, and Talents has a Solo or Dungeons style button (PvP coming soon). Off when GearQuestForever is loaded" } } },
  { v = "5.0.392", lines = { { "f", "Pro calls: a top-player move shows on the defensive icon when too many enemies are on you and your health is getting low, and when your mana is out in a fight, for every class" } } },
  { v = "5.0.391", lines = { { "f", "Rotation Lab: Life Tap and Drain Life no longer reported as rule problems, a negative spell power fit is thrown away, utility spells like Fel Domination no longer listed as missing rules" } } },
  { v = "5.0.390", lines = { { "f", "Fishing window: no second Nothing caught yet line, the window is shorter while empty" } } },
  { v = "5.0.389", lines = { { "f", "Fishing window: stat numbers no longer sit on their labels, AH V Total heads hidden while nothing is caught" } } },
  { v = "5.0.388", lines = { { "f", "Fishing window: stat numbers no longer sit on their labels, AH / V / Total heads hidden while nothing is caught" } } },
  { v = "5.0.388", lines = { { "f", "Professions: each profession keeps its own icon, one-line slots note, tidier button row" } } },
  { v = "5.0.387", lines = { { "f", "Professions page: Find trainer button no longer cut (wider, bar shortened), long craft lines no longer run under it, header says the count when there are many professions." } } },
  { v = "5.0.386", lines = { { "f", "Loot card Delete row (and the Supplies Free a slot rows) no longer show 0c for an item with a vendor price; the cheapest-item pick uses the real price." } } },
  { v = "5.0.385", lines = { { "f", "Dock card rows now show a tooltip: Alts and craft cards show the item (stats) and what it needs; other rows say what the card is for." } } },
  { v = "5.0.384", lines = { { "f", "Window options cog button and empty Mentor Mail send slots now show a tooltip." } } },
  { v = "5.0.383", lines = { { "f", "Every button now shows a tooltip (from its label) unless it has its own; Class quest home line and Show on updates button are no longer cut." } } },
  { v = "5.0.382", lines = { { "f", "Addon manager: the filter row no longer runs into Sort and This char (window grows to fit); new QA tools: performance report, tooltip coverage, looks audit, before-after picture of every change" } } },
  { v = "5.0.381", lines = { { "f", "Settings: the Changed filter shows whole; every feature row in All features has its icon" } } },
  { v = "5.0.380", lines = { { "f", "Party: the Mentor users heading and the two notes show whole; Combat: zone names are not cut" } } },
  { v = "5.0.379", lines = { { "f", "Talents: the build tabs are as wide as their names (Leveling / Solo no longer cut)" } } },
  { v = "5.0.378", lines = { { "f", "Addon manager: On demand, Blizzard hidden and Measure memory buttons are wide enough, no dots" } } },
  { v = "5.0.377", lines = { { "f", "Core hello line Level 12 Paladin - Ironforge is no longer cut with dots (the level bar shrinks to make room); Mentor Mail opened away from a mailbox hides its empty black rows" } } },
  { v = "5.0.376", lines = { { "f", "Learn page tiles: Feature showcase and Automatic actions show in full, not cut with dots" } } },
  { v = "5.0.375", lines = { { "f", "Keys: the Undo button is wide enough for its icon, and Write plan moved over" } } },
  { v = "5.0.374", lines = { { "f", "Capture report lists letter widths at each text size (8 to 18) for Ubuntu, Outfit and the game font." } } },
  { v = "5.0.373", lines = { { "f", "Capture report letter-width table fixed." } } },
  { v = "5.0.372", lines = { { "f", "Capture report no longer stops on a frame whose name cannot be read." } } },
  { v = "5.0.371", lines = { { "f", "Capture report also lists exact letter widths for each font and how much overflow the game allows before it cuts a label, so the test renderer can match the game exactly." } } },
  { v = "5.0.370", lines = { { "f", "Capture report finds every open Mentor window by name and tries the real button code on sample labels, so the test renderer can be matched to the game." } } },
  { v = "5.0.369", lines = { { "f", "New Dev report: /am5 photo capture lists every text in the open Mentor windows (font, measured width, box width, cut or not) and measures known strings, so the test renderer can be matched to the game." } } },
  { v = "5.0.368", lines = { { "f", "Places heading: room for two lines, so the long (yours: Cooking, First Aid, Fishing) line is no longer cut to ... . Test: /am5 places in a city with 3 professions." } } },
  { v = "5.0.367", lines = { { "f", "Buttons: the label box now has room to spare, so labels are not cut to ... when the game draws the font wider than it measures (Bug report, Errors and log tail in the Report guide). Test: /am5 guide." } } },
  { v = "5.0.366", lines = { { "f", "Fixes from your screenshots: Report guide on/off pills no longer have a picture on top of the text and no longer cut to ... (Errors and log tail), Bug report is not cut; Keys window height fits the lines shown (no big empty box under 10 spells). Test: /am5 guide, /am5 keys." } } },
  { v = "5.0.365", lines = { { "f", "Keys window: wider (640) so Write plan no longer sits on top of the Later tab; Key Bindings lines up with Key picture. Test: /am5 keys." } } },
  { v = "5.0.364", lines = { { "f", "Report guide and other button lists: every button now has a picture (Event probe, Hitch recorder, Window problem, Idle OnUpdate were plain). Test: /am5 guide." } } },
  { v = "5.0.363", lines = { { "f", "Places window: the height now counts the kind buttons and the heading too, so the last place is no longer cut off at the bottom (5.0.362 made it too short). Test: /am5 places in a city with 3 or more matches." } } },
  { v = "5.0.362", lines = { { "f", "Places window: its height now fits the lines shown, so it is no longer a big empty box when few places match. Test: /am5 places, pick a kind with few results." } } },
  { v = "5.0.361", lines = { { "f", "The card that sets where new windows open is taller, so its text no longer runs into the Save spot / Centre / Cancel buttons with your font." }, { "f", "Bags window: the empty-bags message wraps inside the window instead of running out of it." } } },
  { v = "5.0.360", lines = { { "f", "Render check (/am5 photo check) now measures each text line twice: right after it is made and again a moment later, so a stale width in the game shows up." } } },
  { v = "5.0.359", lines = { { "f", "Gold ledger: tab pictures no longer sit on top of each other or on the labels; the window is as tall and wide as its cards (less empty space)." }, { "f", "New Dev window: /am5 photo check opens a Render check with known text sizes, shapes, buttons and tabs, used to compare the test renderer with the game." } } },
  { v = "5.0.358", lines = { { "f", "Photo mode: the Core window scene now opens the Core window." }, { "f", "New: /am5 photo live opens the real windows in labelled batches; Next / Prev walk through them so you can screenshot each batch." } } },
  { v = "5.0.357", lines = { { "f", "Unit tooltip preview: values no longer touch their labels. Test setup can now draw Photo scenes as images." } } },
  { v = "5.0.356", lines = { { "f", "Previews draw in the real tooltip fonts and line height. Photo mode: Metrics scene (fonts and text widths) and Compare scenes (real tooltip beside the preview, both measured)." } } },
  { v = "5.0.355", lines = { { "f", "Unit tooltip preview: real class icon and buff icons instead of [icon] / [#], box height fits the lines" } } },
  { v = "5.0.354", lines = { { "f", "Photo mode: header shows your class, controls sit higher, each scene closes the last scene's windows. Preview windows no longer stretch to a long wrapped line (item tooltip preview). Unit tooltip preview: health bar sits under the last line instead of over it." } } },
  { v = "5.0.353", lines = { { "f", "Photo mode: /am5 photo draws a grid in UI units, rulers, 100x100 and 200x50 test boxes, text-size samples, theme colours and a header with version, scene, screen pixels and UI scale, so a screenshot shows real sizes. Next/Prev step through every module preview. Creature tooltip no longer loses its Mentor lines in combat (a hidden creature id broke the drop and worth lines)." } } },
  { v = "5.0.352", lines = { { "f", "Beast notebook paints again (it called the list with the wrong syntax). Gold ledger check report no longer errors. New Release check: run /am5 check in game to draw every preview and list anything broken or heavy (time and memory). Release gate now loads the whole addon in a fake game for four classes and lists every error, including ones the addon hides." } } },
  { v = "5.0.351", lines = { { "f", "Cast tracker: the wand/auto-attack mark beside your own name works again (it read a variable before it existed). Defaults window: window value labels use their own wording. Release gate now catches names used before their declaration." } } },
  { v = "5.0.350", lines = { { "f", "Hover the sample icons in the NPC icons live preview (NPC kinds, boss skull, drop icons, quest marks) to see their tooltips. Friendly vendors' unit tooltip now shows Vendor, repairs gear and the dearest items they sell (setting What a vendor sells), e.g. Tink Sprocketwhistle in Gnomeregan." } } },
  { v = "5.0.349", lines = { { "f", "Dungeon bar tooltip redesigned: aligned two-column lines, item icons with quality colours, Loot won section with winners on the right, Drops section with upgrade tags, cleaner footer; winner names are cleaned of leftover [Loot] text." } } },
  { v = "5.0.348", lines = { { "f", "Fable review fixes: Rotation Lab no longer fails when every test is skipped, a target switch no longer counts as an icon flip-flop, the 'about to end' text is honest when the game hides auras in combat, dungeon loot names and winners parse cleaner, Warlock builds take Master Summoner before Fel Domination." } } },
  { v = "5.0.347", lines = { { "f", "Rotation Lab reference order uses Bane of Agony only (Curse of Agony does not exist on Forever)." } } },
  { v = "5.0.346", lines = { { "f", "Rotation Lab: a spell whose test cannot be decided is no longer shown as the one being tested at start." } } },
  { v = "5.0.345", lines = { { "f", "Health / mana / food buttons: red, blue and green borders and names. Fixes from the bug report: loot window, unit tooltip and tooltip line merging no longer break on secret text." } } },
  { v = "5.0.344", lines = { { "f", "Dungeon bar: loot lines that start with '[Loot]:' are read correctly, so the tooltip shows the item name and the real winner (old entries are cleaned up too)." } } },
  { v = "5.0.343", lines = { { "f", "Loot roll card: a line with the vendor price and the Auction House price (Auctionator, TSM or Mentor's scan). Setting: Roll window > Vendor / Auction price." } } },
  { v = "5.0.342", lines = { { "f", "Loot roll card: each stat line is its own text, so the numbers after the red/green change are no longer cut to '...'." } } },
  { v = "5.0.341", lines = { { "f", "Dungeon bar: who won each drop is now noticed on this client's loot lines and for 5 minutes after a boss, also when you loot the corpse of a boss already marked killed." } } },
  { v = "5.0.340", lines = { { "f", "Why this press: says a damage-over-time spell is about to end only when it is really on the target; otherwise says it is not on the target yet." } } },
  { v = "5.0.339", lines = { { "f", "Talent guide: summarises Fel Domination, Improved Voidwalker, Unholy Power and Improved Health Funnel/Life Tap; no more 'by 0%'." } } },
  { v = "5.0.338", lines = { { "f", "Talent check against Forever: Warlock builds use Forever talent names (Fel Vitality, Demonic Knowledge, Improved Drains, Improved Bane of Agony), Classic-only picks removed, Soul Link build marked unverified; talent guide no longer prints 'by 0%'." } } },
  { v = "5.0.337", lines = { { "f", "Inspecting another player: the game's talent window (title Talents - <their name>) no longer gets your build's NEXT / numbers / banner; they only show on your own talents. The Stones icons now sit lower still, under the talent window. Test: inspect another warlock's talents, then open your own." } } },
  { v = "5.0.336", lines = { { "f", "Stones icons no longer draw over the game's talent window (they sit under the game's own windows now). Test: open the talent window while the Stones icons are showing." } } },
  { v = "5.0.335", lines = { { "f", "Talent guide: a talent's tooltip now explains the game words in it in plain language under the talent's own text (Stamina, Intellect, Spirit, crit, cast time, cooldown, mana cost, threat, Shadow damage, Life Tap and more). Test: /am5 talents guide, hover a line." } } },
  { v = "5.0.334", lines = { { "f", "Talents: the build order now follows the talent tree's own arrows, read from the game: a talent never comes before the talent it depends on (a missing prerequisite is added in front, such as the one above Fel Domination). Test: open Talents (/am5 talents); NEXT should be a talent you can take." } } },
  { v = "5.0.333", lines = { { "f", "Talents: NEXT now moves on when you finish a talent. On your client the old talent call answered 0 ranks for everything, so every talent looked untaken and NEXT stuck on the first one; Mentor now asks the talent window's own system when the old one says all zero, uses it to learn talents and to see which are locked. Test: open Talents (/am5 talents): finished talents show done and NEXT is the first one not done." } } },
  { v = "5.0.332", lines = { { "f", "Talents: NEXT skips a talent the game says you cannot take yet (it is marked LOCKED in grey-red, in the Talents window and in the game's talent window tooltip) and points at the first one you can. Test: with an unspent point, open Talents and hover Fel Domination." } } },
  { v = "5.0.331", lines = { { "f", "Talents window: click the NEXT talent to learn it right away (out of combat, with a point to spend). The build you follow shows a gold > on its tab, and the button reads Learn for me: ON / off. Test: with an unspent point, click the NEXT row." } } },
  { v = "5.0.330", lines = { { "f", "Talents window: the build tabs explain how that build plays; each talent row now shows the game's own description of what the talent does (per rank), then NEXT / Later / Done and your ranks. Test: hover a build tab and a talent in /am5 talents." } } },
  { v = "5.0.329", lines = { { "f", "Sleeping bag card: Next stack no longer sticks at 0:00 when the stack is later than average (it counts a fresh stretch), and a Reset timer button restarts the bag time and the next-stack count. Test: lie in the bag past the next-stack time, then press Reset timer." } } },
  { v = "5.0.328", lines = { { "f", "Talents window: the header is two lines (build name, then points to spend and where ranks come from) instead of being cut off; build buttons are as wide as their names; the talent tooltip says what NEXT / Later / Done mean and your ranks, and opens on the side with room. Test: open Talents (/am5 talents)." } } },
  { v = "5.0.327", lines = { { "f", "Cards in Minimal now keep a thin strip of their line icons under the title (Stones, Loot, Reminders ...), instead of a bare title bar. Cards whose lines have no icon stay a title bar. Test: ... options on the Stones card > Minimal." } } },
  { v = "5.0.326", lines = { { "f", "Dock: all profession cards share one Professions tile (hover it to see each profession and what you can craft; click shows every profession card, right-click snoozes them). The Rotation Lab tile is off the dock by default (Dock settings > Rotation Lab tile brings it back). Test: have a closed profession card, look at the dock." } } },
  { v = "5.0.325", lines = { { "f", "Cards no longer pop a tooltip when you point at them (it covered the cards below). Item lines still show the item, dock icons keep their tooltips. Dock settings > Card tooltips turns it back on." } } },
  { v = "5.0.324", lines = { { "f", "Nemesis card: a Clear button closes the card until the next nemesis alert (no dock tile left behind). Test: Combat > Test killed-you alert, press Clear, run it again." }, { "f", "Tooltip buff icons no longer touch the line under them (thin gap added, wider space between icons). Test: point at a buffed player." }, { "f", "Reminders card: click \"You lack: <buff>\" to ask for it in party chat (names the player who can cast it); click \"Party buff: ...\" to tell the party who still lacks it. Test: be in a group missing Fortitude with a priest in range and click the line." } } },
  { v = "5.0.323", lines = { { "f", "Rewards card: when your bags have no free slot, the card now offers to delete the cheapest item that can go (like the loot window): click once, then again within 5 seconds. Never quest items, rare or better, or upgrades. Settings > Quests > Line: delete when bags are full. Test: fill your bags, hand in a quest with a reward choice." } } },
  { v = "5.0.322", lines = { { "f", "Item tooltips: the prices in the Sell where line and the Mentor sell/disenchant line now show the game's gold, silver and copper pictures instead of g, s and c letters. Test: hover an item with a vendor or disenchant value." } } },
  { v = "5.0.321", lines = { { "f", "Nameplate check: a new \"boss lookup\" line shows what the boss skull could read from your target (in instance, guid, npc id, name, boss list size). The boss list is also rebuilt if it was ever empty. Test: target the boss in a dungeon, click Nameplate check on the Nameplates page, paste the boss skull and boss lookup lines." } } },
  { v = "5.0.320", lines = { { "f", "Boss skull: the boss check no longer errors on hidden (secret) unit facts while a boss is in combat inside a dungeon, which left the plate without its skull. Test: pull a dungeon boss, then run the NPC icons check with it targeted (the boss skull line says what it decided)." } } },
  { v = "5.0.319", lines = { { "f", "Loot roll: under Good for, a new line says who in your group can wear or use this type (Can wear Mail: names with class). Based on class and level, whatever they wear now. Test: any armor or weapon roll while grouped." } } },
  { v = "5.0.318", lines = { { "f", "Loot roll: stat lines (19 dps, 4 agility, +11) still ended in \"...\". They are now measured on a hidden text and given their width before the text is put in. Test: any loot roll; if it still shows \"...\", say so and Loot roll check will be next." } } },
  { v = "5.0.317", lines = { { "f", "Loot roll: the stat lines (0 sps -4, 3 strength +3) are no longer cut to \"...\" after the coloured change. Unit tooltip: fixed a secret-string error in the new last-row check. Test: any loot roll with an item that compares to your gear; hover a unit and check the Bug report stays empty." } } },
  { v = "5.0.316", lines = { { "f", "Unit tooltip: the health bar no longer sits over the last line (Targeted by). The room under the last row is made again whenever a line arrives after it. Test: hover a party member who is targeting something while you target the same unit; Unit tip check lists the passes." } } },
  { v = "5.0.315", lines = { { "f", "Loot roll: the Good for line now always shows under the item. It lists who in your group would gain, or says nobody in your group. Test: any loot roll while grouped; Gear check shows what Mentor has read from each member." } } },
  { v = "5.0.314", lines = { { "f", "Loot roll: the green or red change after a stat (the \"+5\") was cut to \"...\"; the column is now always wide enough. Test: Loot roll example or a real roll with an item that compares to your gear." } } },
  { v = "5.0.313", lines = { { "f", "Dungeon bar: left-click a folded killed boss to open it again (name and drops), click again to fold it. Right-click still marks killed or not killed. Test: Dungeon bar example, kill a boss with right-click, then left-click its folded card." } } },
  { v = "5.0.312", lines = { { "f", "Dungeon bar: a killed boss now shows what dropped and who won it. Uncommon and better loot lines in chat in the two minutes after a kill (a roll win or a plain loot) are filed under that boss: the item icons show on the folded card with the winner's name under them, and the boss tooltip lists each item and who won it. Kept with the run until the dungeon resets. Also fixed a tooltip error from a hidden (secret) line in the Mentor line merge. Test: kill a boss in a group and win or lose a roll; hover the folded boss." } } },
  { v = "5.0.311", lines = { { "f", "Loot roll window: stat lines are cut off no more (0 intellect -5, 7 spirit +7): each column now gets the measured width of its own text. The info line no longer says \"Bind on equip / none\"; only Bind on pickup is shown. Test: roll on an item with a group and read the stat lines." } } },
  { v = "5.0.310", lines = { { "f", "Who should roll: when a roll would help someone in your group, the Party card now starts with a green Should roll line naming the member (or you) who gains the most by stats, and the list under it is ordered by gain. The party chat line also says Best for <name> when more than one member gains. Test: roll on an item that would upgrade a group member (Mentor must have inspected them); watch the Party card, and Debug tools > Party line check." } } },
  { v = "5.0.309", lines = { { "f", "Dungeon bar: a killed boss now folds sideways to a narrow card (portrait and check mark only), so the bar gets narrower as you clear the dungeon. Hover it for the loot, right-click to mark it not killed. Turn it off with Fold killed bosses in the bar's settings (Look tab). Test: Dungeon bar example (kill bosses with right-click) or a real dungeon. Also: the boss skull on a nameplate is now drawn above another add-on's wide plate bar (it could be hidden behind it); test: target Charlga Razorflank or any dungeon boss with its plate showing, and run the NPC icons check if the skull is still missing." } } },
  { v = "5.0.308", lines = { { "f", "Bug report fixes: hidden (secret) values from the game no longer cause errors in the unit tooltip (name line, Targeting, Targeted by, party checks), the loot worth line, and the loot card list. A hidden answer now counts as no instead of being compared. Test: hover enemies and players in a dungeon, open a loot window, then check the bug report has no new unittip, mod_worth or mod_loot errors." } } },
  { v = "5.0.307", lines = { { "f", "Party upgrade line: a Mentor user on an older version (it cannot say whether its party line is on) is no longer picked as the speaker, so the line is no longer lost when the group leader runs an old version. Test: Debug tools > Party line check; the last line should now name you as speaking when the other Mentor user is on an older version." } } },
  { v = "5.0.306", lines = { { "f", "Party line check now says why: who speaks and the reason, and lists every Mentor user in the group with their version and whether their party line is on. Test: Debug tools > Party line check, last line." } } },
  { v = "5.0.305", lines = { { "f", "Party upgrade line: when several people in the group run Mentor, the one that speaks is now picked only among those who have Say upgrades in party chat turned on. Before, the leader was picked even with it off, so nobody posted. Test: with a Mentor user in your group, roll on an upgrade and run Debug tools > Party line check; the last line should name who speaks." } } },
  { v = "5.0.304", lines = { { "f", "Boss skull on nameplates: inside a dungeon, an elite that is a boss in Mentor's dungeon data (for example Aggem Thorncurse in Razorfen Kraul) now gets the skull even when the dungeon bar has not matched it. Test: target a dungeon boss with its nameplate showing, then run the NPC icons check (boss skull line) if it is still missing." } } },
  { v = "5.0.303", lines = { { "f", "Loot roll window: the stat lines (20 heal +11) are no longer cut to \"+11...\"; they take their natural width and the second column starts after the first. Fixed the NextPress Font not set error (every text now has a default font). Test: roll on an item with a group and read the stat lines; Dungeon bar example." } } },
  { v = "5.0.302", lines = { { "f", "Disenchant guard fixed for real: the game does not let an add-on cancel a cast, so Mentor now stops the click instead. While Disenchant waits for an item, a keep item (upgrade, empty slot, usable soon) is covered by an invisible click catcher, so clicking it casts nothing and opens the are-you-sure popup. Choose Disenchant anyway, then click the item again. Other items work as before. Test: unequip a weapon, keep a usable one in your bags, press Disenchant, click that weapon in the bag." } } },
  { v = "5.0.301", lines = { { "f", "Disenchant guard, again: the bag click itself is now checked before the game acts on it, so clicking a keep item in your bags while Disenchant waits cancels the spell and shows the are-you-sure popup (works with any bag window). Window options: a Title bar height setting (- and +) in the Text section; when you change the Title text size the bar now follows it by itself until you set a height. Test: unequip a weapon, cast Disenchant and click a usable weapon in the bag; open ... on the Dungeon bar, make the Title smaller and watch the bar shrink, then use Title bar - and +." } } },
  { v = "5.0.300", lines = { { "f", "Tooltips: Mentor lines of the same colour that sit next to each other are now one line, for example UPGRADE - wear it and Fills an empty slot become one green line. Test: hover an upgrade in your bags." } } },
  { v = "5.0.299", lines = { { "f", "Disenchant guard now also catches the cast when you disenchant straight from your bags: it watches the spell start and looks for the item that gets locked, so it no longer depends on the game naming the item. The spell is also recognised by name, not only by id. Test: unequip a weapon, keep a usable one in your bags, cast Disenchant and click it in the bag; the are-you-sure popup should appear." } } },
  { v = "5.0.298", lines = { { "f", "Every window's ... options now have a Text section: a font and a size for the Title, for the Text (everything in the window), and for window-specific text such as Boss text on the Dungeon bar. Click the font button to step through Default, Nunito, Outfit, Friz Quadrata, Arial Narrow, Morpheus and Skurri; - and + change the size (50% to 250%). Reset window puts it back. Test: open the ... options on the Dungeon bar, change Title and Boss text; try another window such as the Party arrows." } } },
  { v = "5.0.297", lines = { { "f", "Dungeon bar is wider and lower: each boss card is wide enough for all its drops on one row (no second row of icons), and the dungeon name in the title is smaller. Test: Dungeon bar in Razorfen Kraul or the Dungeon bar example." } } },
  { v = "5.0.296", lines = { { "f", "Dungeon bar is shorter: the boss count (0 / 8) now sits in the title next to the dungeon name, and the progress bar is a thin line right under the title bar, so the separate Bosses row is gone. Test: Dungeon bar in a dungeon or the Dungeon bar example; kill a boss and watch the title count and the thin bar." } } },
  { v = "5.0.295", lines = { { "f", "Dungeon bar looks: boss cards are wider so a name fits on two lines without being cut or running into the drops, the name area is a fixed height so every card lines up, the drop icons are bigger (20, was 16), and a boss with no face yet shows a dim skull instead of a bright one. Test: Dungeon bar in a dungeon or the Dungeon bar example." } } },
  { v = "5.0.294", lines = { { "f", "The Hold Shift hints on tooltips (Hold Shift for the reason, Hold Shift for names and time left) are now small fine print instead of a full-size line. Test: hover an item in your bags and a buffed unit without holding Shift." } } },
  { v = "5.0.293", lines = { { "f", "Disenchant guard now asks first: if you pick an item Mentor says to keep (an upgrade, an empty slot, or usable soon), the cast is stopped and a popup asks if you are sure, with Disenchant anyway or Keep it. Disenchant anyway lets that item through for 30 seconds and tries it right away. The item is also found by name in your bags when the game does not give its link. Test: keep a usable weapon in your bags, press Disenchant and click it." } } },
  { v = "5.0.292", lines = { { "f", "Disenchant now protects your gear: an item that is an upgrade, fills an empty slot (for example you have no weapon equipped) or you will be able to use soon is never listed in the Disenchant window or the vendor card, its tooltip says do not disenchant, it is tinted green KP while the Disenchant spell waits for an item, and if you pick it anyway Mentor stops the spell and shows a Kept card. Turn it off with Protect upgrades in the Disenchant settings. Test: unequip a weapon, keep a usable weapon in your bags, press Disenchant and click it." } } },
  { v = "5.0.291", lines = { { "f", "The Inspect window button is now called Player stats (Lifetime stats was still unclear). Same tooltip. Test: inspect a player and look under the window." } } },
  { v = "5.0.290", lines = { { "f", "The button under the Inspect window is now called Lifetime stats (it was Stats, which sounded like gear stats) and has a tooltip saying it opens the player's Mentor ledger: gold, kills, PvP, dungeons and crafts. Test: inspect a player and look under the window." } } },
  { v = "5.0.289", lines = { { "f", "Boss portraits: the data collector now writes down each mob's face (model) id, and the Dungeon bar reads it from the shipped data when you have not met the boss yet. The shipped data has no face ids yet, so they fill in as you play with the collector on (Debug mode) and are included in the next data release; bosses you target or mouse over show their face right away as before. Test: Dungeon bar in a dungeon, target the boss." } } },
  { v = "5.0.288", lines = { { "f", "Dungeon bar, nicer looks: every boss is a small card with a coloured edge (gold = next boss, green = killed, grey = still to do), a dark inside and a green check badge in the corner when killed. The drops sit inside the card in a tidy grid (they no longer run together into one long strip), and a progress bar under Bosses 2 / 8 fills up as you kill them and turns green when you finish. Test: enter a dungeon or use the Dungeon bar example, kill a boss (or right-click one), hover a card." } } },
  { v = "5.0.287", lines = { { "f", "Health items, Mana items and Food buttons: the name under each icon is cut to the button width so neighbouring names no longer run into each other (the tooltip shows the full name). Test: carry something for each button and look under the icons." } } },
  { v = "5.0.286", lines = { { "f", "Mana items and Food buttons now sit right beside the Health items button until you move them (before, they started at fixed spots that could be hidden under other things). New action Reset place on Health items, Mana items and Food puts a button back beside its neighbour. Test: carry food or a drink; the Food or Mana items icon appears next to the Health items icon; Reset place in the feature actions brings it back." } } },
  { v = "5.0.285", lines = { { "f", "Two new buttons like the Health items one: Mana items (drinks, mana potions, mana gems, runes) and Food. Each takes its items from your bags by itself, shows the next one with its count and cooldown, has its own key, and right-click opens a Priority window to move items up or down and turn each on or off. Both are in the feature list (Mana items, Food) and switch on or off there. Drinks and food only fire out of combat. Test: carry a drink or food, find the new icons next to the Health items button, right-click one for the priority window; Mana items check and Food check in the feature actions." } } },
  { v = "5.0.284", lines = { { "f", "NextPress, with Why detail on Card the text under the icon is gone (it is all in the Why this press card). Under icon and Short still show text there. Test: fight a mob; only the icon and spell name stay under it." } } },
  { v = "5.0.283", lines = { { "f", "Why this press card is narrow now (250 wide, text wraps) and no longer repeats the spell name twice. Test: fight a mob and look at the Why this press card." } } },
  { v = "5.0.282", lines = { { "f", "Nemesis card, a new Levels line: the player's level (live when their nameplate shows) in red when higher than yours, green when lower, with the level you were when they killed you. It has its own on/off in the card options. Test: Combat > Test nemesis, or meet a player from your killed-you list." } } },
  { v = "5.0.281", lines = { { "f", "Enemy alerts, an enemy player who targets you is now caught even when their nameplate appeared while you were in a town or just outside it, and the Enemy card always pops back up for a targeting alert even if you closed it earlier. NextPress, the full lesson now goes in its own small card (\"Why this press\": why, skipped, then) and the icon keeps one short line; setting Why detail on the Show tab: Card (default), Under icon (wraps now) or Short. Test: let an enemy player target you outside a town (Enemy card and sound); fight a mob and look for the Why this press card." } } },
  { v = "5.0.280", lines = { { "f", "Party arrows, a member who is not on your map now shows the zone they are in instead of \"not in this zone\" (their own map when the game tells, the raid roster zone in a raid, otherwise \"other zone\"). Test: group up, have someone stand in another zone, open Party arrows." } } },
  { v = "5.0.279", lines = { { "f", "NextPress, Teach mode for the line under the icon (setting Why detail, Show tab; Short keeps the old one-liner). Line 1 says why this spell is pressed in plain words with the rule behind it: why a damage-over-time is recast about one global cooldown before it ends, what a proc does, why a buff goes up before the pull, why a finisher waits for low health. Line 2 lists what sits above it in your list and why it was skipped (for example Corruption: on your target, 14s left). Line 3 gives the next presses. Test: fight a mob and read the text; the preview shows it too." } } },
  { v = "5.0.278", lines = { { "f", "Enemy alerts: new setting Quiet in towns (on by default, Alert tab). No enemy card, sound or targeting alert in cities and inns (the game's resting state) or in the neutral towns: Booty Bay, Gadgetzan, Ratchet, Everlook and the Steamwheedle ports. Off brings the alerts back there. Test: stand in Booty Bay near an enemy player; switch Quiet in towns off to compare." } } },
  { v = "5.0.277", lines = { { "f", "Mentor Mail, Send tab: you can now drop items you do not want to send. Right-click an icon in the To: <character> row to take that item off the saved list (Mail stops adding it for them). In the More letters window each waiting item is a button: click one to take it out of the waiting list (it stays in your bags). The attachment slots already clear with a click. Test: Mentor Mail > Send with saved items for one of your characters, right-click one; open More letters with 12 slots full and click a waiting item." } } },
  { v = "5.0.276", lines = { { "f", "Gear card: the dock tile and the card title show your worst piece as a percent (colour follows the state) instead of the line count. Esc menu: if another addon (EllesmereUI, Polestar) places the menu buttons itself and our Azeroth Mentor Core | Addons button lands on top of the one above it, it is now moved straight under the addon buttons where it belongs. Test: open the Esc menu; module Gear status > Show the colours for the percent." } } },
  { v = "5.0.275", lines = { { "f", "Unit tooltip, Buffs and Debuffs line: stack counts are now gold (x3) with a wider gap, so a count can no longer look like it belongs to the next icon. Hold Shift over a unit and the icon row becomes a list with each buff or debuff name, its stacks and the time left (setting Shift for details, Auras tab). Test: point at your own character or any player with buffs, then hold Shift; the Unit tooltip preview shows the row too." } } },
  { v = "5.0.274", lines = { { "f", "New dock card: Gear. Its dock icon, edge and numbers change colour with your most worn piece: green (75% and up), yellow (50%), orange (25%), red below or broken. It lists the most worn pieces with icons and percents, the average, and what Repair all costs while a repairing vendor is open. Settings (Gear status): which lines show, how many pieces, and the three colour limits. Test: module Gear status > Show the colours (steps through green, yellow, orange, red), or Gear status check (copyable list of every piece)." } } },
  { v = "5.0.273", lines = { { "f", "Dungeon boss bar: a row of small loot icons under each boss (hover one for the item, shift-click links it), a green frame on drops that would be an upgrade for you, and the boss tooltip says how many drops could be upgrades. A boss portrait now fills in with its real face as soon as you mouse over it or its nameplate shows, not only when you target it. New Look settings: Loot drops, Mark upgrades, Drops per boss, Drop icon size. Test: the dungeon bar preview (Move windows, or the module Preview), then enter a dungeon." } } },
  { v = "5.0.272", lines = { { "f", "Mail, Characters tab: the character you are on now is listed too (marked this one) with what its mailbox holds, and the mailbox is saved again when you close it, so you can see it was saved. Other characters show their mail after you have opened a mailbox on each of them once. Test: open a mailbox, close it, then Mentor Mail > Characters." } } },
  { v = "5.0.271", lines = { { "f", "Mail, Characters tab: a character's mailbox is now remembered whenever you open it, whichever tab or mail window was showing, so your other characters show their letters, gold and items there. Open a mailbox once on each character." } } },
  { v = "5.0.270", lines = { { "n", "Macro ranks now also moves your action bar buttons: learn a higher rank of a spell and every bar slot holding a lower rank of it gets the new rank (never in combat). The first look only remembers your ranks; the Fix bars now button moves every lower rank at once. Setting: Macro ranks > Macros > Move my action bar spells to the new rank." } } },
  { v = "5.0.269", lines = { { "f", "What's training tooltip: a spell you already know shows the change of rank again: a green \"Rank: Rank 3 > Rank 4\" line, the new rank's text with the changed numbers marked, and \"You have now:\" with your current rank's text when the wording differs." } } },
  { v = "5.0.268", lines = { { "f", "Next press / Rotation Lab: the first check of a spell said \"not known\" until something else had looked it up. That made Theory pick Demonology for an Affliction warlock and the lab's Rules now list show spells you know as unknown. Fixed." } } },
  { v = "5.0.267", lines = { { "n", "Sleeping bag card: times of an hour or more now read as hours and minutes (1h 16m) instead of 76:17. Setting: Sleeping bag > Card > Hours and minutes." } } },
  { v = "5.0.266", lines = { { "f", "Next press: fixed a \"Font not set\" error when the add-on loaded (the new swap mark had text before it had a font)." } } },
  { v = "5.0.265", lines = { { "n", "Next press: when the icon says Switch target, a mark shows inside the main button (an arrow and the word SWITCH). Next press > Rotation > Swap mark: arrow and text, arrow, text or off." } } },
  { v = "5.0.264", lines = { { "n", "Next press: new Text position setting (Below, Left or Right) puts the spell name, Why line and target notice beside the main icon instead of under it. Next press > Look > Text position." } } },
  { v = "5.0.263", lines = { { "f", "Loot roll card: after you choose (Waiting for ...), the item stats and the green \"Good for:\" line stay on the card instead of disappearing." } } },
  { v = "5.0.262", lines = { { "n", "Next press: when you change target in a fight, the line under the icon says for 3 seconds whether the new enemy already has your damage-over-time (\"your DoTs are on\") or what it still needs (\"needs Corruption, Immolate\"). Setting: Next press > Show > Target notice." } } },
  { v = "5.0.261", lines = { { "n", "Next press: a one-line \"Why\" under the icon says why that spell is first (missing DoT, proc up, target low, cooldown ready ...) and the order that follows, like \"Immolate: Immolate is missing  >  Corruption > Shadow Bolt\". Setting: Next press > Show > Why line." } } },
  { v = "5.0.260", lines = { { "n", "Next press, Switch target: Mentor now remembers every enemy you put a damage-over-time on (the game hides it in a fight), so the icon only says Switch target when another enemy in the fight really lacks the spell, or its timer is nearly out, and shows how many (\"2 of 4 without it\"). Settings: Next press > Rotation > Remember each enemy's damage-over-time and Switch when it has this many seconds left." } } },
  { v = "5.0.259", lines = { { "n", "Loot roll card: a green \"Good for:\" line under the item names the party members who would gain from it (with how much), from the gear Mentor has read from them. Setting: Gear > Loot roll window > Good for (party)." } } },
  { v = "5.0.258", lines = { { "n", "Party line check also lists which group members Mentor has inspected so far, since an upgrade for someone else needs their gear to have been read." } } },
  { v = "5.0.257", lines = { { "f", "Dungeon bar: kills now reset when the game says the instance was reset, when you enter a dungeon you had finished, or with the new Reset kills button on the Dungeon boss bar page (before, they stayed for 2 hours whatever you did)." } } },
  { v = "5.0.256", lines = { { "f", "Unit tip: the health bar no longer sits over the last line (buffs) when other lines wrap. The tooltip is laid out once more a moment after it opens and keeps a little more room for the bar." } } },
  { v = "5.0.255", lines = { { "f", "Card rows with an item (Loot card and others): hovering shows the real item tooltip with its icon and stats, not just the name." } } },
  { v = "5.0.254", lines = { { "f", "Rewards card: hovering a reward shows the item itself again (icon, stats and Mentor's lines) with what a click does underneath; the click tooltip had been covering it." } } },
  { v = "5.0.253", lines = { { "f", "Bug tracker: its own handler lines made every error look like Azeroth Mentor's. Errors from other add-ons (like the pet bar tooltip anchor error) are now labelled as theirs and no longer counted as Mentor bugs or raise the AM bug button." } } },
  { v = "5.0.252", lines = { { "n", "Party line check now also says why a roll did or did not produce a line about an upgrade for someone else in your group." } } },
  { v = "5.0.251", lines = { { "n", "Sleeping bag card: when the buff is already full as you log in or after you left the bag, the card (and its tooltip) shows only the buff and the time it has left, not an \"In the bag\" timer." } } },
  { v = "5.0.250", lines = { { "n", "Nameplate check now explains the boss skull for your target: enemy or not, classification, level, boss units, dungeon bar match and the decision." }, { "f", "Dungeon bar: closed it with the x and could not get it back until you left the dungeon. Open bar (Dungeon bar page) brings it back." } } },
  { v = "5.0.249", lines = { { "f", "Boss skull: dungeon and raid bosses (not skull-level, so the first version missed them) now get it too: the game's boss units and the bosses on the dungeon bar's list." } } },
  { v = "5.0.248", lines = { { "n", "Dev tools > Item checks now has Party line check, so the party chat upgrade report is one click away (Debug mode)." } } },
  { v = "5.0.247", lines = { { "f", "Party upgrade line: when the game had not loaded the item or your worn gear yet, Mentor took it for \"not an upgrade\" and never tried again. It now waits and retries for about 12 seconds." } } },
  { v = "5.0.246", lines = { { "n", "Nameplates: a skull beside the plate of a boss (world boss or skull-level enemy). Settings > Nameplates > NPC icons: on/off, left/right/above, size." } } },
  { v = "5.0.245", lines = { { "n", "Loot roll card: each cell of the result table is now its own text, so the crown, roll number, name and choice are no longer cut to \"...\"." } } },
  { v = "5.0.244", lines = {
    { "n", "Sleeping bag: no chime at login or after a reload when the Well-Rested buff is already full; it only plays when a stack brings you up to the full buff while you are watching. Test: log in with the buff at 3 of 3; no sound." },
  } },
  { v = "5.0.243", lines = {
    { "n", "Sleeping bag: the full-buff chime (the game's level-up sound) plays at most once every 10 minutes; it could repeat whenever the buff was read again. Turn it off any time: Settings, Sleeping bag, Sound. The loot roll window makes no sound." },
  } },
  { v = "5.0.242", lines = {
    { "n", "Loot roll card, third try: the table columns no longer have a fixed width at all (the game cut a fixed-width column to '...' whatever width was given). Each column keeps its own natural width: crown, roll number and name from the left, the choice pinned to the right edge. 'Waiting for' also matches names by their first word both ways. Test: roll on an item in a group; every name and choice should read in full." },
  } },
  { v = "5.0.241", lines = {
    { "n", "NextPress: an area spell (Rain of Fire, Hellfire, Blizzard ...) is shown only when it does more damage per second than your filler spell on the enemies that are really there (tooltip damage with your stats, times the number of enemies on your nameplates, at least 2). Otherwise the icon shows what is best. Test: fight 2, 3 and 5 mobs; Rain of Fire should appear only once the pack is big enough to beat Shadow Bolt. The rule's reason in the Rotation Lab report says how many enemies it counted." },
  } },
  { v = "5.0.240", lines = {
    { "n", "NextPress: in a pack the icon no longer sits on Rain of Fire all the time. Rain of Fire and Hellfire now come after your damage-over-time spells (Corruption, Bane of Agony, Immolate) in the Warlock lists, and are not suggested again while you are already channelling them. Test: pull a pack of 3 or more; the icon should put Corruption/Agony/Immolate up first, then Rain of Fire, then go on to the next spell while it channels." },
  } },
  { v = "5.0.239", lines = {
    { "n", "Loot roll card: the name column now takes all the room that is left instead of being measured (names and choices were still cut to '...'), and 'Waiting for' no longer lists someone who already chose when the chat line spells their name longer than the unit name (Doug Fulgore against Doug). Test: roll on an item in a group; the table should read in full and Waiting for should only list people who have not chosen." },
  } },
  { v = "5.0.238", lines = {
    { "n", "NextPress: area spells now show up in groups. When 3 or more enemies that are in the fight stand on your nameplates, Rain of Fire (and Blizzard and the other area spells) are suggested without turning AoE mode on by hand, and Warlocks get Hellfire when 4 or more are on you (it costs health, so it needs 40% mana and a big pack). Settings, NextPress, Rotation: Area spells by themselves, Enemies for area spells. Needs enemy nameplates on. Test: pull a pack with a group; the NextPress status line shows AoE." },
  } },
  { v = "5.0.237", lines = {
    { "n", "Loot roll card: the table of what the group chose (roll number, name, Greed/Need) showed '...' instead of the text because its columns were measured before the game had drawn them. The columns now get more room and are laid out again a moment later with the real widths. Test: roll on an item in a group; after someone chooses, the names and choices should read in full." },
  } },
  { v = "5.0.236", lines = {
    { "n", "Demon pick: in a dungeon group that already has a tank, the Voidwalker is no longer pushed as 'holds enemies for you' (the tank does that, so it loses 1.5 points), and the card no longer asks you to switch demons for a lead under 1 point: the demon you have out stays the pick. Test: Warlock in a dungeon group with a tank, Imp out; the Demon card should not say Switch. Report: Demon pick check." },
  } },
  { v = "5.0.235", lines = {
    { "n", "Rotation Lab: once the noise check is finished and no test is due, the lab now rests instead of counting more noise fights, and wakes by itself when a new test is due (new level, new spell). The tooltip check now names damage-over-time spells that your fights cut short (for example Bane of Agony measuring far under its tooltip) instead of skipping them. The damage-per-mana list leaves out area spells like Rain of Fire (they count every mob hit) and says so. The Siphon Life leave-out text says it weighs damage only, not the healing. Test: Rotation Lab report > Theory (tooltip against your fights) and Damage per mana." },
  } },
  { v = "5.0.234", lines = {
    { "n", "Rotation Lab: the wand rule (Shoot when mana is low) no longer flips back and forth while your mana is hidden in a fight: once the filler spell is greyed out for lack of mana it stays that way for 8 seconds, and a readable mana value turns it on below the limit and off again 10 points above. The recording problems list no longer counts Health Funnel or the wand stopping as 'You differ' or 'Failed casts'. Test: Rotation Lab report > Recording tab after a few fights (fewer PING-PONG Shadow Bolt and Shoot lines)." },
  } },
  { v = "5.0.233", lines = {
    { "n", "Sleeping bag card: it now shows what the buff gives you (the buff's own description, e.g. experience gains increased by 3%) and an icon in front of every line, the buff's own icon on the first. Turn the description off with Show what the buff gives." },
  } },
  { v = "5.0.232", lines = {
    { "n", "Sleeping bag timer (new): while the Cozy Sleeping Bag buff is on you, a small card shows how long you have been in the bag, your Well-Rested stacks of the most (3), and when the next stack is due. The wait for a stack is learned from your own bag time. A sound plays at full buffs. Settings: Sleeping bag. Test: Sleeping bag check lists your buffs, so the right buff names can be confirmed." },
  } },
  { v = "5.0.231", lines = {
    { "n", "New Settings button on every feature page: opens that feature's settings in a window of their own (movable, scrolls when long), so you can change things beside the game. The Shopping card button (Vendor plans) now always shows a card: a sample when you are not at a vendor, and 'nothing worth buying' at a vendor with no suggestions." },
  } },
  { v = "5.0.230", lines = {
    { "n", "Worth window (and every window with a row of tabs): the tabs no longer run past the right edge (Zones was cut off). When there are too many for the width they all get a little narrower." },
  } },
  { v = "5.0.229", lines = {
    { "n", "Buy-here window at vendors: each line now says which profession needs the item (for Cooking, for First Aid ...), and the icon falls back to the vendor listing's own icon instead of a red question mark. The window is a little wider." },
  } },
  { v = "5.0.228", lines = {
    { "n", "Enemy card: when the player stops targeting you, the 'is targeting YOU' line changes to 'no longer targeting you' (and the card closes if they leave or die while targeting you). If they target you again it changes back." },
  } },
  { v = "5.0.227", lines = {
    { "n", "Bug report: the tooltip 'anchor family connection' error now records which window the tooltip belonged to and what that window is anchored to, so the cause can be found. The 'blocked from UNKNOWN()' error has not come back since 5.0.222." },
  } },
  { v = "5.0.226", lines = {
    { "n", "Cast tracker: a fourth person in the group (Craz) was missing from the window although the game sent his casts. The list now re-reads the group when it sees a cast from someone it does not have, and a few seconds after the group changes. The ? check also lists each party slot (who is there, and whether they are in the list)." },
  } },
  { v = "5.0.225", lines = {
    { "n", "Cast tracker: while you shoot your wand or Auto Shot, your wand (or bow, gun) icon shows in front of your name, like the sword does for melee swings." },
  } },
  { v = "5.0.224", lines = {
    { "n", "Cast tracker: a swords icon now shows in front of the name of everyone in combat, and a sword in front of yours while you auto-attack (melee, wand and Auto Shot swings of OTHER people are not visible to add-ons). Turn it off with Fighting marker." },
  } },
  { v = "5.0.223", lines = {
    { "n", "Cast tracker: one cast no longer shows as two or three icons. The game reports the same person through several names (party, nameplate, target) and each report was counted; only the party names are read now." },
  } },
  { v = "5.0.222", lines = {
    { "n", "Fixed the repeating 'AzerothMentor5 was blocked from UNKNOWN()' error: the cast tracker tried to listen to the combat log, which the game does not allow add-ons to do. It no longer does (it never received anything anyway)." },
  } },
  { v = "5.0.221", lines = {
    { "n", "Blocked-action errors ('AzerothMentor5 was blocked from UNKNOWN()'): the Bug report now records where it came from (the call stack and whether you were in combat). The drop icons over mobs are no longer attached to the nameplate itself, only placed next to it, which is the likeliest cause." },
  } },
  { v = "5.0.220", lines = {
    { "n", "Gold ledger Compare: the cards no longer run out of the bottom of the window over the Copy and Target buttons. The tab is cut at the window edge and scrolls with the mouse wheel (a thin bar on the right shows where you are). Names in the headers are the short name, so they are not cut off." },
  } },
  { v = "5.0.219", lines = {
    { "n", "Cast tracker: the game hides which spell other players cast (it sends the cast but not the spell). Their casts now show as icons anyway when the game will draw the icon, or a question-mark icon when it will not, so you can at least see when and how often a party member is casting. Your own casts show in full. The ? button still opens the check." },
  } },
  { v = "5.0.218", lines = {
    { "n", "Cast tracker: other people's casts were missing (only yours showed). It now also reads the combat log for everyone in your group and finds a person by who they are, not by the unit name the game used. A '?' button in the window opens the cast tracker check, which says what the game sent." },
  } },
  { v = "5.0.217", lines = {
    { "n", "Cast tracker: a small window that shows what your party members are pressing, as they press it. One row per person (your own too), their latest spells as icons, newest first with a gold frame; a spell still being cast shows dimmed and turns solid when it lands, repeats show x3, interrupted ones show red. Click the name chips on top to watch one person, several, or everyone. Hover an icon to read the spell. Settings: Cast tracker." },
  } },
  { v = "5.0.216", lines = {
    { "n", "Drop icons on creature nameplates: a small picture over the plate when the creature can drop a pet, a mount, a recipe, or a legendary, epic or rare item. It is the item's own icon in a frame coloured by kind (teal pet, gold mount, orange legendary, purple epic). Choose which kinds, how many, size and place in Settings > Nameplates > Drop icons." },
  } },
  { v = "5.0.215", lines = {
    { "n", "Gold ledger Compare redesigned: a player card for each side (click for the next saved character, < for the previous), a score bar of who is ahead, Swap sides, Me vs latest and Differences only buttons, and cards in two columns with the better number tinted green. Gold rows now show green too. The Copy button copies the comparison." },
  } },
  { v = "5.0.214", lines = {
    { "n", "Gold ledger: new Compare tab. Put two saved characters side by side (you against a player, or any two players): click Left / Right to change who, green marks the better number (lower is better for deaths and the like), hover a row for how far ahead. Right-click a character in the Saved tab to compare them with you." },
  } },
  { v = "5.0.213", lines = {
    { "n", "NextPress: the levelling Wand row is no longer suggested again while your wand is already firing. Cast Wand once, the icon goes to Shadow Bolt (or your filler) and stays there, instead of flipping back to Wand a moment before the bolt could be cast." },
  } },
  { v = "5.0.212", lines = {
    { "n", "Creature tooltip: a pet or mount a creature has dropped is now always listed (marked pet / mount), whatever its colour. Pets are usually white, which the tooltip hid. Switch: Unit tips > Drops > Pets and mounts." },
  } },
  { v = "5.0.211", lines = {
    { "n", "Gold ledger: tabs condensed from nine to seven. Wealth, Combat and Adventure are now one Details tab; Details, PvP, Skills and Dungeons use the same rounded-card look in three columns (only numbers the game gave are shown). Hover a row for what it means." },
  } },
  { v = "5.0.210", lines = {
    { "n", "Gold ledger overview: text sizes no longer jump (the big gold number and the small captions swapped), and the Options tab is no longer cut off at the window edge." },
  } },
  { v = "5.0.209", lines = {
    { "n", "Gold ledger overview redrawn in Mentor's own style: a class-coloured name strip, rounded cards (Gold with where it came from as a coloured bar, Life, Combat, Adventure, PvP, Crafts with bars) instead of the copied Forever IRS layout." },
  } },
  { v = "5.0.208", lines = {
    { "n", "Gold ledger Summary tab is now an overview like Forever IRS: name and level at the top, four big tiles (creatures killed, quests, deaths, most gold) and three columns (Combat, Professions with bars, Adventure, Wealth, PvP, Consumed and collected), green changes since your last look. The small card beside Inspect and the tooltip still use the numbers you pick in Options." },
  } },
  { v = "5.0.207", lines = {
    { "n", "Gold ledger: new Summary tab (your chosen numbers) and Options tab: open the window when you inspect a player, a small Summary card beside the Inspect window (click it for the full ledger), and your chosen numbers in a player's tooltip. Tick which numbers show in the Options tab. The \"Asking...\" text clears once the numbers arrive." },
  } },
  { v = "5.0.206", lines = {
    { "n", "Right-click a player (unit frame, nameplate, party): new \"Inspect IRS\" entry opens the Gold ledger with that player's numbers (they must be near you)." },
  } },
  { v = "5.0.205", lines = {
    { "n", "Loot roll card: the result table columns (roll number, name, choice) are now measured at full width first, so names and choices no longer show as \"...\"." },
  } },
  { v = "5.0.204", lines = {
    { "n", "Gold ledger now uses the real statistic list from Forever IRS (by wowplayer95 and contributors, MIT licence; credit in LedgerData.LICENSE.txt): tabs Wealth, Combat, Adventure, PvP, Skills, Dungeons (final bosses) and Saved, green changes since your last look, a Stats button on the Inspect window (and /am5 gold auto on to open it by itself), safer request steps for another player (5 s pause, 15 s limit, no combat)." },
  } },
  { v = "5.0.203", lines = {
    { "n", "NextPress no longer asks for your damage-over-time again when you deselect and reselect a mob (or switch to another mob and back): a target you had in the last 45 seconds gets its old timers back when it is the only one with that name and level, and a DoT on one mob is remembered while you cast on another. Test: put Corruption and Bane of Agony on a mob, press Esc, click it again; the icon should not ask for them. Rotation Lab > Rules now shows the timers." },
  } },
  { v = "5.0.202", lines = {
    { "n", "Fixes from your bug list: hidden (secret) text from the game is now caught even when the game's own check misses it (the History and Dock errors), the cursor tooltip no longer errors on owners with no readable parent (195 repeats) and no longer tries to anchor the tooltip to its own part. Test: play a while with Tooltip at cursor on, then open the bug list; the Dock, History and TipCursor lines should stay gone." },
  } },
  { v = "5.0.201", lines = {
    { "n", "New: Gold ledger (idea from the Forever IRS addon by wowplayer95, MIT; Mentor's own code). Shows how much gold a character earned and where it came from, read from the game's own achievement statistics: carried now, total acquired, peak carried, then income, spending and auction numbers. Characters tab: every character you opened it on (and players you asked for), sortable. History tab: the last 20 saved looks. Target button (or /am5 gold target) asks the player you are targeting for theirs; they must be near you and it takes a few seconds. Open it from Settings > Gold ledger or /am5 gold. Panel beside the Inspect window: coming soon. Test: /am5 gold, then Ledger check in the module's actions." },
  } },
  { v = "5.0.200", lines = {
    { "n", "Rotation Lab window looks: every tab has its own icon with the label beside it (Mana and wand is now Mana, no more cut-off), the bottom buttons fit the window (Copy page, Clear), and the problems on the Recording tab show their code (FLICKER, PING-PONG, YOU DIFFER) in colour. Test: open Rotation Lab, look at the tab grid and the Recording tab." },
  } },
  { v = "5.0.199", lines = {
    { "n", "Rotation Lab rule check: TOOLTIP MISMATCH no longer fires for area spells (Rain of Fire hits however many enemies stood in it) and no longer fires when a damage-over-time measures low (the mob died before the last tick, as with Bane of Agony). Real mismatches, such as a spell doing more or less than its tooltip, still show. Test: Rotation Lab > Rule check after a few fights; the Rain of Fire and Bane of Agony lines should be gone." },
  } },
  { v = "5.0.198", lines = {
    { "n", "Me paperdoll: slots with more than one note (No enchant, Equip bonus, gems) now show up to three lines beside the icon instead of cutting the first with ... . Test: open Me and look at the cloak and the neck, ring and trinket slots." },
  } },
  { v = "5.0.197", lines = {
    { "n", "Loot roll card looks: the result table's columns (roll number, name, choice with WON) are as wide as their text, so names and choices are no longer cut off with ... . Test: Roll window > Show an example, or roll on an item in a group and read the table." },
  } },
  { v = "5.0.196", lines = {
    { "n", "Camping and Legacy window looks: every tab has an icon; on Pick each answer has its own icon, the answers you picked are tinted with an accent edge and say Picked (no more ( ) and [x]), and Next, Back, Retake and the points row look like buttons; suggested perks carry their tree icon; rows you can click tint on hover. Test: Camping and Legacy > Pick, answer a question, then look at the tabs and the build page." },
  } },
  { v = "5.0.195", lines = {
    { "n", "Professions page is much shorter: smaller profession tiles, and when both primary slots are used the seven dimmed Can learn tiles become one line (Can learn: Alchemy, Blacksmithing, ...). With a free slot the Can learn tiles are smaller. Test: open Professions and compare the height; the buttons (Planner, Best for you, Craftable now, Disenchant advice, Fishing) now sit much higher." },
  } },
  { v = "5.0.194", lines = {
    { "n", "Me > Equipment: a worn item's own Equip bonus now shows beside its slot like the enchant text, in gold (for example +4 Shadow on a Cape of Shadow Wrath, +11 Healing, +1% Crit, +4 MP5), and in red with wrong stat when your class gets no use from it. Test: open Me and look at the cape slot; hover it for the full tooltip." },
  } },
  { v = "5.0.193", lines = {
    { "n", "New logo: the dock tile and the add-on list icon are now a compass (the dock tile still takes your accent colour). Test: look at the first tile on the dock and at Azeroth Mentor in the AddOns list at character select." },
    { "f", "Esc menu: the AM Core | Addons button now has the same flat fill and outline as the other buttons when a skin addon (EllesmereUI) is on, so it no longer looks borderless and stuck to the button above. Test: press Esc and compare it with Options. Run Esc menu check if it still looks wrong." },
  } },
  { v = "5.0.192", lines = {
    { "n", "Me > Equipment: hover Health, Mana, Strength, Agility, Stamina, Intellect, Spirit, Armor or Item level for a detailed tooltip: what you have (base and from gear), what the stat does for your class, what your points are worth (health, mana, armor reduction), what it is worth to your class, and which worn items give it. Test: open Me and hover each number." },
    { "n", "Rotation Lab > Reference tab: compares NextPress's learned, fight-proven and theory spell orders with a hand-written reference for every class and spec, and flags spells far apart, a missing upkeep spell, or a resource gate on one side only (REFERENCE DIFFERS in the rule check). It only reports. Test: Lab action Reference report." },
    { "n", "Rotation Lab > Calibrate tab: stand at a training dummy, press Calibrate, and Mentor names one ability at a time to press (it never casts for you), then compares measured damage with the Theory expected value. Measured numbers appear a few seconds after the fight ends. Test: Lab action Calibrate, then Calibration report." },
  } },
  { v = "5.0.191", lines = {
    { "f", "The main Azeroth Mentor window no longer opens at full screen height. A height you pull with the corner grip now lasts for the session only; the window loads at its normal size every time (double-click the grip also resets it). Test: pull the main window tall, reload, open it again." },
    { "f", "Legacy Perks tab says \"1 rank\" for a single-rank perk." },
  } },
  { v = "5.0.190", lines = {
    { "n", "Legacy perk picker (Camping and Legacy window > Pick): four quick questions (what you will do, what sounds fun, what annoys you, main or alt) and Mentor suggests which Legacy perks to spend your points on, with each perk's effect and why it fits. Perks tab lists all 21 perks. Test: Camping and Legacy action Pick Legacy perks, answer the quiz, hover a perk, click Points to change the budget." },
    { "n", "Camping guide (same window): Start explains camping and the steps to begin with live checks (Cooking skill, Flint and Tinder, wood); Bag walks the Cozy Sleeping Bag quest chain for your faction (click a quest to copy its waypoint); Fire is the campfire tutorial with tiers; Objects shows camp objects and blueprint sources for your own professions. Test: Camping and Legacy actions Camping guide and Campfire tutorial. Run Camping and Legacy check to copy the report." },
  } },
  { v = "5.0.189", lines = {
    { "n", "Rotation Lab > Theory tab: Mentor reads your spell and talent tooltips (damage, healing, cast time, cost, cooldown, combo points, taken talents) and your character stats (spell power, attack power, crit, hit, haste, regeneration), works out expected damage per cast, ranks a spell order on simulated fights, shows what +10 spell power or +1% crit would be worth, and compares its numbers with what fights really measured (TOOLTIP MISMATCH in the rule check). Text it cannot read yet is listed as coming soon. Test: Rotation Lab > Theory > Build, then Lab action Theory report (copy and send)." },
    { "n", "Training dummies are noticed by name: fights on them teach spell damage but never count as tests, trials or rollback baselines. Test: hit a dummy, then Lab status should say paused for a training dummy." },
    { "f", "NextPress uses the theory list last, after your list and fight-proven lists, and as the filler when nothing was measured. Apply puts it ahead of the hand-written guide; Reset undoes it." },
  } },
  { v = "5.0.188", lines = {
    { "n", "Talent guide: opens beside the game's talent window and shows one short line for every talent you took (for example \"Shadow Mastery increases Shadow damage by 10%\" or \"Bane reduces cast time of Immolate by 0.5 sec\"), what your build is good for and the play style it makes. Wording Mentor cannot summarise yet is shown grey in the game's own words. Test: open your talent window, then run Talent guide check (Talents page) to copy the report; Talent guide opens it by hand." },
  } },
  { v = "5.0.187", lines = {
    { "f", "NextPress: the icon no longer flips between a spell and Shoot while you wand; hidden rage, energy, mana and combo points are now estimated from what you can afford, so Heroic Strike, Bloodrage and Enrage show in combat; a DoT is not suggested again while its cast is in flight; the wand is treated as the filler only when learned." },
    { "f", "Rotation Lab: the simulator search now actually runs (out of combat) and its results can pass; lab rules are re-checked after every measured fight so stale ones (Immolate, Siphon Life) switch off; rules you accepted yourself are kept, only lab-made ones are withdrawn; wand damage, DoT ticks, channels and background damage are measured correctly; Druid form detection fixed; rule check audits the live list and only your class." },
    { "n", "Warlock gets Rain of Fire in AoE mode and out-of-combat Life Tap; Balance Druid gets Thorns. New self-check finding PING-PONG. Game data update: 23 mobs, 23 quests, 4 vendors, 2 trainers, 25 loot tables, 37 items and 3 NPC roles added to the shipped seed. Test: run NextPress check in a fight (new estimates line), then Rotation Lab > Status and Lab report." }
  } },
  { v = "5.0.186", lines = {
    { "n", "Me > Equipment: next to each worn slot you now see its enchant and gems (for example Stamina +2 in green, gems in blue, No enchant in red). A stat your class gets no use from (say Defense or Strength on a caster) is shown in red with wrong stat. Test: open Me and look at the slots beside the paperdoll." }
  } },
  { v = "5.0.185", lines = {
    { "n", "Auction list: two buttons at the bottom. Rescan reads your scan again and rebuilds Upgrades, Flasks and the rest (use it after you change gear or level). Scan AH runs the Mentor price scan when the Auction House window is open. Test: open Auction list, change a piece of gear, press Rescan." }
  } },
  { v = "5.0.184", lines = {
    { "f", "Auction list window: it is now as tall as its rows and as wide as its text (no big empty space), and the price sits right beside the name. Drag the corner to make it taller if you want more rows. Test: open Auction list and switch tabs; the window resizes to fit." }
  } },
  { v = "5.0.183", lines = {
    { "n", "Auction list Supplies and Flasks: each row now shows what the item does (for example Restores 2000 health over 20 sec, or the stats a flask gives), numbers in gold, taken from the item's own Use line. Test: open Auction list > Flasks or Supplies." }
  } },
  { v = "5.0.182", lines = {
    { "n", "Auction list Upgrades: the biggest stat changes now show on each row in green (more) and red (less), e.g. +5 INT +4 ARMOR -2 SPI, next to the price. The window is wider to fit. Test: open Auction list > Upgrades." }
  } },
  { v = "5.0.181", lines = {
    { "n", "Auction list tooltips: hover a row to see the game's item tooltip plus the auction price, the verdict (upgrade, how much better), which item it replaces, and every stat that changes against what you wear (green more, red less). Test: open Auction list > Upgrades and hover a row." }
  } },
  { v = "5.0.180", lines = {
    { "f", "Auction list showed \"no price\" on every row. Prices from your Mentor scan now show (lowest price each, in gold/silver/copper). Test: open Auction list > Upgrades; each row should show a price." }
  } },
  { v = "5.0.179", lines = {
    { "f", "Auction list no longer freezes the game. The Upgrades and Flasks tabs used to read every item in your scan in one go; they now work through it a few items at a time (you see a progress line) and keep the result until your next scan or level-up. Test: open Auction list, click Upgrades, and watch the game stay smooth while it counts through the scan; click it again and it shows instantly." }
  } },
  { v = "5.0.178", lines = {
    { "n", "Auction list: an Auctionator-style shopping window for your level, with prices from your last Mentor scan. Tabs: Upgrades (gear on the Auction House that beats what you wear), Supplies (best food, drink, potions, bandages), Flasks (flasks, elixirs, potions you can use), Enchants (worn items with no enchant; which enchant to buy is coming soon). Click a row to search for it at the Auction House. A small Auction list button sits next to Mentor scan at the bottom of the Auction House window. Test: open the Auction House, press Mentor scan, then press Auction list (or open Auction list from the Shopping tile)." },
    { "f", "Items window actions (Suggest, Quests, Crafted) and Professions > Best for you could fail before the Items part had loaded. They now load it first." }
  } },
  { v = "5.0.177", lines = {
    { "f", "Mentor scan button at the Auction House was under the Search button and could not be clicked. It now sits in the bottom bar of the Auction House window, at the right. Test: open the Auction House and click Mentor scan at the bottom right." }
  } },
  { v = "5.0.176", lines = {
    { "f", "City guard icon: no black square behind the shield any more. The shield is drawn so its black background disappears and only the shield shows, still blue for the Alliance and red for the Horde. Test: stand near an Ironforge Guard (or any city guard) and look at the icon over its head." },
  } },
  { v = "5.0.175", lines = {
    { "n", "Professions > Best for you: gear your professions can make that beats what you wear, in one list. First what you can make now or already know (with what is still missing), then what a trainer can teach you (cost and where), then recipes you still have to find, with where to get each: the vendor and zone, the creature that drops it, or the quest that rewards it. Hover a row for the full line. It is the Crafted tab of Suggest, so Open Crafted (Suggest actions) opens the same list. Test: open Professions, press Best for you. Open each profession window once so Mentor can read what you can make." },
    { "f", "Drops that would upgrade you: the item name and the boss line no longer sit on top of each other, long boss names are cut with a tooltip instead of wrapping, and the window is a little wider." },
  } },
  { v = "5.0.174", lines = {
    { "f", "Me > Equipment: your numbers always show now (health, mana, Strength, Agility, Stamina, Intellect, Spirit, armor, item level). Beside the paperdoll when the window is wide, in two columns under it when it is narrow. Each worn item shows its item level in the corner again (read from the game's detailed item level, with the plain one as a fallback). Test: open Me and look at Equipment." },
  } },
  { v = "5.0.173", lines = {
    { "f", "Bag review: the last row of group buttons (Junk, Not sure) no longer sits under the list, and the list starts below however many button rows there are. The window is wider, so the item name and the reason have more room before they are cut off. Test: open Bag review (Items actions)." },
  } },
  { v = "5.0.172", lines = {
    { "f", "What's training: the second click to buy or train works every time. The first click is remembered by the spell's name and rank, not by the row on screen, and the list used to rebuild itself (money, bags or spells changing) between your two clicks so the second one counted as a new first click. The wait for the second click is 6 seconds now. Test: at the trainer, click a spell under Available now, then click it again." },
  } },
  { v = "5.0.171", lines = {
    { "f", "Me in the side list is no longer a black square while the Me page is open: the class icon keeps its own colours." },
    { "n", "Equipment on Me: a red corner mark on a worn item with no enchant (only on the slots that take one: back, chest, wrist, hands, legs, feet, weapons, shield) and a blue corner mark on an item with an empty gem socket. The tooltip says which. The legend sits at the top right of the panel. Your numbers (health, mana, stats, armor, item level) now show beside the paperdoll in the normal window width too. Test: open Me, look at the Equipment panel, hover a marked item." },
  } },
  { v = "5.0.170", lines = {
    { "f", "Class icon looks cleaner: it uses the game's own round class artwork when there is one, otherwise the class sheet with the soft edge trimmed and a round mask, so no square corners. Used on the Hello card and on Me. Test: open Mentor and look at Home and the Me entry." },
  } },
  { v = "5.0.169", lines = {
    { "n", "Me page: a paperdoll under the Character card. Your character stands between two columns of gear slots (head, neck, shoulder, back, chest, shirt, tabard, wrist on the left; hands, waist, legs, feet, two rings, two trinkets on the right; main hand, off hand and ranged below), each with a quality border and its item level. Hover for the item tooltip, Shift-click puts the link in chat. In a wide window your health, mana, stats, armor and item level sit beside it. Test: open Me and scroll to Equipment." },
    { "f", "Your class icon replaces the letter on the Hello card (Home) and the person icon on Me (side list and the bottom character button), in both icon styles." },
  } },
  { v = "5.0.168", lines = {
    { "f", "Me page: Other characters now fills in. The part that remembers your characters lives in the Items folder, which only loaded when something else needed it, so a character you logged in and out of quickly was never saved. It now loads at login when this character is not saved yet (or was saved over 12 hours ago), so every character is written down once per login. Test: log each alt in once, then open Me and read Other characters (it says how many are saved), or run Other characters from the Items actions." },
    { "f", "Improve: the Overall tab now says when no fight has been scored and how many spells and buffs Mentor is watching, instead of an empty page. Test: open Improve, then run Improve check." },
  } },
  { v = "5.0.167", lines = {
    { "n", "Warlock demon pick: the Demon card now weighs your group and the dungeon. A group with no tank points to the Voidwalker, no Priest makes the Imp's Blood Pact worth it (and another Warlock's Imp cancels that), crowd control already in the group lowers the Succubus, and the dungeon adds its own notes: casters and healers (Scholomance, Scarlet Monastery, Stratholme, Zul'Farrak, Sunken Temple ...) favour the Felhunter, undead can't be seduced, fire-proof enemies make the Imp's Firebolt weak (Blackrock Depths). Each demon gets its reason in plain words." },
    { "n", "Reminder to switch: inside a dungeon, when someone joins or leaves and another demon now suits the group better than the one out, the Demon card comes back once with the reason and a Summon button (in combat it waits until the fight ends). Two new switches on the Pet care page: Use the dungeon, Remind on group change. Test: run Demon pick check (Pet care actions) in a dungeon, then invite or kick someone." },
  } },
  { v = "5.0.166", lines = {
    { "n", "Look window: new Reset button (back to Obsidian with your class colour, every Look choice cleared). A sample tooltip next to the preview follows the Panel, Edge and Opacity choices as you click. Test: open Look (/am5 look), change Panel, Edge and the opacity + / -, watch the sample, then press Reset." },
    { "f", "Look window: every choice is one flat word now. Panel, Item and Mob are lit when that kind of tooltip uses your theme; Fade, Stripes and Tidy are lit when on; Size is a row of 70 to 150; Font is a row where each name is drawn in its own letters (More opens the LibSharedMedia list when another addon brings it). No more drop-down for Size or Font." },
    { "f", "Unit tips > Look: Background, Font and Outline colour are flat choices in columns instead of drop-downs." },
  } },
  { v = "5.0.165", lines = {
    { "n", "Suggest has four tabs now: Now (what beats what you wear at your level), Ahead (gear that needs 1 to 5 more levels, with the level it needs), Quests (quest rewards that beat what you wear, from quests given in the zone you stand in; the All zones button looks everywhere) and Patterns (gear that a pattern, plan or recipe sold by a vendor makes, for the professions you have, skipping recipes you already know). Test: open Suggest and click each tab, then run Suggest check." },
    { "n", "Worth > Here now lists creatures best first by what a minute of killing them is worth (a guess from the creature's level and elite rank); the Order setting (Here tab) switches back to worth per kill. Test: open Worth > Here and hover a creature." },
    { "n", "Worth has a Route tab: the best creatures of the zone in the order that walks the shortest way from where you stand, with their spots. Click a stop to set a map waypoint (TomTom when you have it). Test: open Worth > Route and click a stop." },
    { "n", "New Gather window (Craftable now > Open Gather): what the recipes you know still need, and where to get each item: a vendor, who drops it (zones close to your level first), chests, and where you gathered it yourself. Click a row for a waypoint. Test: open each profession window once, then Open Gather and run Gather check." },
  } },
  { v = "5.0.164", lines = {
    { "f", "Stones: the dock tile no longer carries a red number circle; the tile's own red (stone missing) or yellow (shards low) glow says it. Test: Stones check from the Checks actions, then look at the dock tile." },
    { "f", "Unit tips: a guild or title with the class word in it (for example <Mage Guild>) is no longer coloured or replaced as if it were the class line. Test: hover a player whose guild name has a class word." },
    { "f", "Trainer: the 'Click twice' tooltip line is shorter and one line, the same size as the others." },
  } },
  { v = "5.0.163", lines = {
    { "n", "Worth has a new Here tab (first tab): the creatures of the zone you are standing in, best first, with what one kill is worth (coin, drops and skinning), the chests and finds on that map, and the herbs and ore you have gathered there. It uses the loot Mentor has collected where there is enough of it and ForeverDB for the rest. Hover a row for the level, the coin and the best drops with their chances. It lists creatures close to your level; the All levels option shows every level. Run Worth > Here check to see what it read." },
    { "n", "ForeverDB now feeds item tooltips: Dropped by (who, level, zone, chance) and Sold by (vendor and where), each with its own on/off in Worth (Items tab). They stay quiet when another addon's tooltip already says it." },
    { "n", "ForeverDB also stands in for the vendor lookup: an item the vendor list has no entry for now shows who sells it and where from ForeverDB." },
    { "n", "New Suggest window (Gear > Suggest): gear that would improve what you wear while you level. It looks through ForeverDB's items that a vendor sells, a quest gives or a creature drops, at your level or up to 12 below, keeps the ones that beat what you wear (the same comparison as the loot arrows) and lists the best two per slot with where to get each, plus the Auction House price when Auctionator or TSM knows it. Advice only." },
  } },
  { v = "5.0.162", lines = {
    { "n", "Gear you can craft now also lists recipes you could LEARN: open a profession trainer once and Mentor reads which item each recipe makes, compares it with what you wear, and shows the ones that beat it as a yellow learn row (the tooltip says which trainer, where, the cost and the skill needed). Recipes sold as patterns by vendors are not covered yet." },
  } },
  { v = "5.0.161", lines = {
    { "f", "Professions page: the Gear you can craft hint no longer overlaps the next line, and the page can no longer run past the bottom of the window (the window now grows to hold it even after you pulled its height; it never shrinks back on its own)." },
    { "n", "Gear you can craft: every item is a row with its icon and quality colour. Hover one for the item tooltip, your materials (have / need) and, for each one you lack, where to get it (vendor with price and nearest vendor, craft it, auction house or where it drops)." },
  } },
  { v = "5.0.160", lines = {
    { "n", "Professions page: a new Gear you can craft list (on the All professions page, and on each profession's own page for just that profession). It lists items your recipes make that would beat what you wear, in their quality colour, with the slot, how much better, and whether you can make one now or what you are missing. Switch it off with the Gear you can craft line option. Needs Craftable now on." },
    { "c", "Open each profession window once after updating so Mentor reads what every recipe makes; until then the list says so. Run Craftable now > Report (the Craftable check) to see the list as text." },
  } },
  { v = "5.0.159", lines = {
    { "n", "What's training: a spell you already know at a lower rank now shows the new rank's numbers in green beside yours in the tooltip, like reduced by 4 (6) for 2 min. Setting: Trainer > Window > Compare. It only compares when both texts read the same apart from the numbers." },
    { "f", "What's training: the tooltip text is the trainer's own text for that rank (it used the rank you already know before, so a stronger rank showed your old numbers)." },
  } },
  { v = "5.0.158", lines = {
    { "f", "What's training: the game's own trainer window no longer flashes for a second before Mentor's opens (it is hidden from its first frame), and the '#1, #2...' numbers that floated on the screen over the hidden window are gone. Test: talk to a class trainer; only What's training should show, with no black number boxes on the left." },
  } },
  { v = "5.0.157", lines = {
    { "f", "What's training: the spell tooltip now says what the spell does. It uses the game's spell text (looked up by name when the list has no id) and, if that is empty, the trainer's own tooltip for the row. Test: hover Eye of Kilrogg or any spell in the list at a trainer." },
    { "f", "What's training: the game's own trainer window is hidden again whenever it re-opens or updates (the Replace setting is on by default now). Test: talk to a class trainer and check only What's training is on screen." },
  } },
  { v = "5.0.156", lines = {
    { "n", "Next press: Switch target. When your damage-over-time spells are all on your target (or it is nearly dead) and another enemy in the fight does not have them, the icon says Switch target and the spell. It reads the enemy nameplates, so they need to be on; a nameplate whose auras the game hides counts as not having it. Setting: NextPress > Rotation > Switch target. Test: fight two or three mobs with enemy nameplates on and watch the icon after your DoTs are up." },
    { "c", "Next press, Destruction Warlock: Corruption and Bane of Agony (Curse of Agony before you have it) are in the Destruction list now, after Immolate, so they stay up. Before, only Immolate was kept up, which is why a Destruction Warlock did far less damage-over-time than an Affliction list would." },
  } },
  { v = "5.0.155", lines = {
    { "f", "Quest reward card: if the reward items were not known yet when the quest window opened, Mentor gave up for good (the retry sat after the give-up line). It now tries again for several seconds. Gear upgrades has a Quest card check that says why the card did or did not show. Test: open a quest with 2 or more reward choices; if no card shows, run Quest card check while the window is still open." },
  } },
  { v = "5.0.154", lines = {
    { "f", "Tooltip at the cursor: fixed an error on every world hover that 5.0.153 introduced (a helper was defined too late). Test: hover creatures and the pet bar with Tooltip at the cursor on and check the bug list." },
  } },
  { v = "5.0.153", lines = {
    { "f", "Party upgrade line: the item data for a roll can arrive a moment after it starts, and Mentor gave up at once. It now tries again for a few seconds. Gear upgrades has a Party line check that shows why it did or did not post (setting off, not in a group, not an upgrade, another Mentor user speaking, send failed). Test: run Party line check after a roll." },
    { "f", "Tooltip at the cursor: fixed the \"anchor family connection\" error (the tooltip was told to follow its own health bar). Test: hover pets, the XP bar and units with Tooltip at the cursor on and check the bug list." },
    { "f", "Player tooltip in combat: Item Level and Specialization now say In combat (the game does not allow looking at a player then) instead of No item data, and an empty answer is asked for again after 15 seconds, not kept for five minutes." },
  } },
  { v = "5.0.152", lines = {
    { "f", "Party upgrade line: it now picks the right chat channel (a group made by the finder is not Party, and a raid is Raid), uses whichever send function the game has, and tries again on the next roll if a send failed (before, one failed try meant it never said that item again). Test: turn on Say upgrades in party chat, then be in a group and roll on an item that is an upgrade for you." },
  } },
  { v = "5.0.151", lines = {
    { "f", "Dock: fixed the error when a card closes (a card line or title the game hides, like a target name in combat, was searched as text). Hidden text now shows as ? in the dock tooltip. Test: target something in combat so the Target card shows, then close it with the x and check the bug list." },
  } },
  { v = "5.0.150", lines = {
    { "n", "Warlock: the pet card now says which demon to use in a dungeon (a new line), and a Demon card shows when you enter a dungeon or raid: the best demon for how you are grouped (Felguard if you have it; Voidwalker when you are alone or have no tank; otherwise Imp for the group's Stamina), and what each of your other demons is good for (Succubus Seduction, Felhunter Spell Lock / Devour Magic). A button summons it. Settings: Pet care > Cards. Test: Pet care > Dungeon demon shows the card now." },
  } },
  { v = "5.0.149", lines = {
    { "f", "History: fixed the error on system, kill, loot and money chat lines (the game hides some chat text and it was read anyway). Hidden lines are now skipped. Test: play a few minutes in a group or town and check the bug list stays empty." },
  } },
  { v = "5.0.148", lines = {
    { "n", "ForeverDB is wired in (the shared Forever database, installed beside Mentor). A creature Mentor has no data for now shows its drops with chances, its level range and the average coin per kill (a Coin line under Worth) from ForeverDB. It loads only when a creature tooltip needs it, and nothing changes when it is not installed. Unit tips > Drops: ForeverDB and Coin switch it. Test: mouse over a creature you have never killed; Dev tools can show the ForeverDB status." },
    { "c", "Loot roll window: the result is a table now: crown, roll number (right-aligned), name and choice each in a column, so every row lines up. The card was too short for its lines (the last line hung out below the panel); it now fits every line. Drop chances under 1% show one decimal. Test: Roll window > Show an example, then roll on an item in a group." },
  } },
  { v = "5.0.147", lines = {
    { "f", "History: fixed an error at the start of a fight when the game hides the enemy's name (a protected value was compared). The name is now skipped when it is hidden, so the kill is still counted but may not be credited to that enemy. Test: History > Fights after a few kills, and check the bug list stays empty." },
  } },
  { v = "5.0.146", lines = {
    { "f", "Tooltips on the pet bar and the XP bar now get Mentor's tooltip theme like the rest (any tooltip without its own kind did not before), and with Tooltip at the cursor on they now show at the mouse (before only creature and object tooltips moved). Test: hover a pet bar button and the XP bar with Tooltip at the cursor set to At the mouse." },
  } },
  { v = "5.0.145", lines = {
    { "n", "Dungeon boss bar: each portrait is the boss's own picture where the game has one (Encounter Journal icon, else its face once you have targeted it, else the skull). Each boss shows its level on the portrait, coloured against your level (new option Boss levels, tab Look). The title no longer runs under the cog: the name is cut to fit and the window widens for long names, and the count is now a 'Bosses 0 / 4' line above the portraits. Test: Dungeon boss bar > Show an example, or enter a dungeon." },
  } },
  { v = "5.0.144", lines = {
    { "n", "Unit tips, tab Auras: Buffs and Debuffs each have a filter (All, Mine, Timed, Stacked): Mine shows only the ones you cast, Timed hides permanent auras, Stacked shows only stacked ones. New Split: buffs on the left and debuffs on the right, in the tooltip (one row each side) or outside it (above/below: buffs from the left edge, debuffs from the right edge; column modes: buffs at the right of the tooltip, debuffs at its left). Test: point at a player with several buffs and debuffs and switch the filters and Split." },
  } },
  { v = "5.0.143", lines = {
    { "f", "Roll window: your own roll number now shows beside \"You\" (the loot history entry for you was skipped before). The game's own roll frame is now kept hidden on every new roll and every tick, including frames the game shows again by itself. Test: Roll window > Show an example, then roll on a real group drop." },
  } },
  { v = "5.0.142", lines = {
    { "f", "QA pass: the creature tooltip's Seen line no longer repeats the level and type the game already shows; it says only the level range the creature has been seen at and its family. The vendor gear check now looks again once when the vendor's item data was still loading, so no upgrade is skipped on the first visit." },
  } },
  { v = "5.0.141", lines = {
    { "n", "Gear worth buying: the Shopping card at a vendor now lists weapons and armour that vendor sells which beat what you wear (the same comparison as the item tooltip), best first, with the price, the reason (+stats) and a save-up note when you cannot afford it yet. An empty slot is always listed. Settings, tab Shopping: Gear upgrades, At least (%), Most lines. It only suggests, it never buys. Test: open any armour or weapon vendor." },
  } },
  { v = "5.0.140", lines = {
    { "n", "Mob stats: creature tooltips can now show Seen (level range, type, family), Found in (zones), Experience, Health seen and Kills seen, from the shipped game data and what you collect. Each line has its own on/off in the Unit tips settings, tab Stats. Health is measured every time you point at a creature." },
    { "n", "Look > Tooltips has Mob theme / Mob game: creature, spell and object tooltips (mobs, nodes, chests, fishing pools) now use your theme panel and edge too, like items do. Mob game keeps the game's own look." },
    { "f", "Esc no longer closes dock cards such as the Enemy alert. A card stays until you close or snooze it (a window's options still let you turn Esc on)." },
  } },
  { v = "5.0.139", lines = {
    { "n", "Worth (new): what a creature, a herb or ore node, a chest or a find is worth to you, from your own loot. Each loot writes down where it came from, the coin that came with it and what the items are worth (Auction House price when Auctionator or TSM knows it, otherwise vendor). The Worth window has Creatures, Gathering (herbs, ore, skinning, fishing), Finds (chests and other objects) and Zones tabs, best first, with coin and items per loot on hover. Pointing at a creature, node or chest adds a Worth line to its tooltip. It counts only loots from now on. Test: Dev tools > Modules > Worth > Open Worth after some kills, a node and a chest; the Worth check tells what it has written down." },
  } },
  { v = "5.0.138", lines = {
    { "f", "Fishing window: the JUST CAUGHT label sat on top of the fish icon after the tighter layout. It is now at the right of the box. Test: catch a fish and look at the window." },
  } },
  { v = "5.0.137", lines = {
    { "n", "Excavation Site: Wetlands: hover a boss on the boss bar for its level and a short how-to-fight note (Saltspine, Shadetooth, Highland Horror, Relic Guardian), written from player guides. Switch: Dungeon bar, Show tab, Boss tips. Test: Dev tools > Dungeon bar, or hover a boss inside the dungeon." },
    { "n", "Dungeon card: entering a dungeon Mentor has notes for opens a card with its levels, entrance and what to watch for (right-click snoozes; it leaves by itself after five minutes). Excavation Site: Wetlands has notes now; other dungeons show no card until notes are added. Switch: Dungeon bar, Show tab, Dungeon card. Test: Dungeon boss bar module > Dungeon card button (shows the Excavation Site card anywhere)." },
  } },
  { v = "5.0.136", lines = {
    { "n", "Fishing pools: the tooltip of a pool (Sagefish School, wreckage, oil spill) now says what a catch from it is worth, the fish it gives with their share and price, and how many of your catches that is based on. It learns from your own catches: the pool you pointed at in the last minute and a half gets credit. Until it has learned, it guesses from fish whose name matches the pool. Switch: Fishing, Log tab, Pool tooltip. Test: point at a pool, cast, catch, point at it again." },
  } },
  { v = "5.0.135", lines = {
    { "f", "Fishing window: less empty space (tighter rows, tiles and totals). Esc no longer closes it. Test: catch a fish and look at the window, then press Esc." },
    { "n", "Fishing bar: a book icon beside the put-my-gear-back button opens the fishing window again after you close it with the x. Test: close the window with the x, then click the icon." },
    { "f", "Fishing key: reeling in (and the bobber mark) only worked with the 'Use the Interact key' setting on, because that setting also switched on the game's Interact reach. With your own key (BUTTON4 for example) the game's Interact switch and its longer reach are now turned on for you whenever a pole is held, and put back when it comes off. Test: Fishing page, cast and press your key." },
  } },
  { v = "5.0.134", lines = {
    { "n", "Level up card: before you have visited a trainer, the Trainer line now names the spells your class gets at your level or lower that you do not know yet (hover for the full list with their levels), instead of only saying to visit the trainer. Once you open your class trainer, the exact list with prices replaces it. Test: Dev tools > Level up > Show the card (or level up)." },
  } },
  { v = "5.0.133", lines = {
    { "f", "Disenchant window: big gaps between the item and its verdict. The window was a fixed 720 wide with a fixed item column. The item column and the window are now as wide as their text (Auto-fit in the ... options still switches the window part off). Test: open the Disenchant window with a few items in your bags, and again with the Ignored list." },
  } },
  { v = "5.0.132", lines = {
    { "n", "Look > Tooltips: Item theme / Item game. With every other addon off, bag tooltips are still the game's see-through panel with a gold edge, so Mentor now draws item tooltips (bags, bank, vendors) in its solid themed panel, with your Tooltip opacity and edge choice. Item game keeps the game's own look. Test: hover items in your bags, then press Item game in the Look window and hover again." },
  } },
  { v = "5.0.131", lines = {
    { "f", "Unit tips: the inspect request (item level and spec of a player you hover) called a function that was not defined yet, so it failed with 'attempt to call a nil value' every time and never asked for the inspect. Fixed. Test: hover another player and run Unit tip check: the item level should fill in after a moment." },
    { "f", "Unit tips: a raid mark on a unit could error ('compare a secret number') when the game hides the value. It is skipped then. Checks: the party buff check could error the same way on a hidden in-range or alive flag (it repeated 29 times); a hidden flag now counts as unknown. Test: Addon manager > report after a fight or a group session should show no Helpers errors." },
  } },
  { v = "5.0.130", lines = {
    { "f", "Disenchant window: clicking a Lesser Firestone in your bags opened it. Any item that waits for you to pick another item (a Firestone, sharpening stone, poison, enchant scroll) was taken for the Disenchant spell. The window now opens only for the Disenchant spell itself, and not at all for a character that cannot disenchant. Test: click a Firestone or a sharpening stone in your bags, then press Disenchant and check the window still opens." },
  } },
  { v = "5.0.129", lines = {
    { "f", "Item verdict: a Lesser Firestone (and any soulbound item a vendor pays nothing for but that has a Use effect, like Healthstones and Soulstones) said SELL - junk. It now says to keep it and names the Use effect. Test: hover a Firestone, Healthstone or Soulstone in your bags." },
    { "f", "Account tooltip: a soulbound item (Hearthstone) no longer lists which other characters carry one, since it cannot be moved anyway. Hold Shift to still see the full list. Test: hover your Hearthstone." },
  } },
  { v = "5.0.128", lines = {
    { "n", "Loot: item tooltips now say how you got the item, like Warchive's Won on Need: Received - Won on Need, Won on Greed, Looted, Received (reward, trade, mail, purchase) or Crafted. Read from your own loot lines in chat, so it only knows items you got while Mentor was running. Hidden when another addon's line already says it (Skip when another addon says it, Dev tools > Test windows lists it under Loot). Test: win or loot an item, then hover it in your bags." },
  } },
  { v = "5.0.127", lines = {
    { "f", "Unit tips: over unit frames the tooltip still flashed very wide for a moment. The fixes for the width now all run on the first pass instead of one more each time the tooltip refreshed. Test: hover a unit frame a few times; if it still flashes, run Unit tip check and send the width line." },
  } },
  { v = "5.0.126", lines = {
    { "f", "Shipped defaults: pulled your latest saved Defaults (the Unit tips module changed). Combat text, Fishing, Loot and the Dock window have no saved default, so their old shipped entries stay. Test: Dev tools > Defaults, pick the Unit tips module; it should match your saved look." },
  } },
  { v = "5.0.125", lines = {
    { "f", "Unit tips: the tooltip over unit frames still stretched far wider than its text (1081 wide, widest line 208). Clearing the line widths was not enough, so it now also keeps only the first anchor point when another addon gave it two, and as a last resort sets the width to the width of the text. Unit tip check's width line now lists the anchor points. Test: hover a unit frame; if it is still wide, run Unit tip check and send the width line." },
  } },
  { v = "5.0.124", lines = {
    { "f", "Unit tips: a player tooltip stretched far wider than its text (a width left over from an earlier, wider tooltip). When the tooltip is more than 90 wider than its widest line, the leftover line widths and minimum width are cleared and it is laid out again. Unit tip check now shows a width line (tooltip width, widest line). Test: hover a player after a quest or item tooltip; if it is still wide, run Unit tip check and send the width line." },
  } },
  { v = "5.0.123", lines = {
    { "f", "Unit tips: a gap in creature tooltips (a blank row between the type line and another addon's section). The squeeze now also catches rows that hold only colour codes and spaces, not just a plain space. If a gap is still there, hover it and run Unit tip check: the last passes list shows each row's text and size." },
  } },
  { v = "5.0.122", lines = {
    { "f", "Unit tips: some lines (Item Level, Buffs, Targeting, Specialization ...) stayed at the small game size while the name and level followed the Text size slider and Font. The text size and font are now applied again after those lines are added, on every redraw. Test: hover a player, set Unit tips > Look > Text size to 15; every line should match." },
  } },
  { v = "5.0.121", lines = {
    { "n", "Unit tips > Look: Background, Font and Outline colour are now dropdowns (long lists), not a column of buttons. Click the button, pick from the list. Any setting can use this with dropdown = true. Test: Tools > Unit tips > Look, click Background, Font, Outline colour. Not checked in game yet." },
  } },
  { v = "5.0.120", lines = {
    { "n", "Unit tips: a Worth line on creatures: what one kill is worth on average, from the drops Mentor has seen (chance of each item times its price). Uses the Auction House price from Auctionator, TSM or Mentor's scan when one knows it, otherwise the vendor price. A Skinning line below it adds the leather and hides. Settings: Unit tips > Drops (Worth, Skinning, Auction); all shown in the preview. Test: hover a creature you have looted a few times (three or more loots). Not checked in game yet." },
  } },
  { v = "5.0.119", lines = {
    { "n", "Shipped defaults refreshed again from your saved Defaults, now including the current Unit tips look (bar height, custom outline, aura size). Test: Dev tools > Defaults > Unit tips, the marker should be green (saved, same as now)." },
  } },
  { v = "5.0.118", lines = {
    { "n", "Shipped defaults refreshed from your saved Defaults (windows, features, look). New installs get them; areas flagged Resets on update are put back once. Test: Dev tools > Defaults, pick an area, check it reads Default: saved." },
  } },
  { v = "5.0.117", lines = {
    { "f", "Unit tips: small text or a changed size on other tooltips (bags, items, talents) after a player tooltip. The unit tooltip's size, fonts and look were only undone when the tooltip hid; they are now undone every time the tooltip is cleared for something new. Test: point at a player, then straight at a bag item or a talent; those keep the game's own size." },
  } },
  { v = "5.0.116", lines = {
    { "f", "Unit tips: a player tooltip that stayed after the mouse left (until you pointed at the player again). The check for a stuck tooltip no longer depends on the game reporting the unit; any unit tooltip over the world with nothing under the mouse is hidden after half a second. Test: point at a player, move off to empty ground and wait; it must go away on its own." },
  } },
  { v = "5.0.115", lines = {
    { "f", "Unit tips: now and then the Item Level, Buffs and Debuffs rows were drawn small. A row keeps the size it was squeezed to on an earlier redraw; every redraw now starts from the game's own sizes. Test: hover players for a while (and across party frames); all rows stay the same size." },
  } },
  { v = "5.0.114", lines = {
    { "f", "Unit tips: a tooltip that stayed on screen and followed the mouse after you left the player. Late redraws no longer touch a tooltip that is fading out, and a unit tooltip with nothing under the mouse is hidden after half a second. Test: sweep the mouse over players and off again; the tooltip must always go away." },
  } },
  { v = "5.0.113", lines = {
    { "f", "Unit tips: over a party frame the tooltip no longer slides along after a second or two (it is placed once per hover). A new player no longer makes the tooltip grow when the spec arrives: the class line reads Class - looking... padded to about the width of the answer. Test: hover a party frame and a new player; the size and spot stay the same." },
  } },
  { v = "5.0.112", lines = {
    { "f", "Unit tips: the tooltip grew about a second after it showed (a blank row appeared above Buffs). The bar room was being added while the lines were still being built; it is now added only after the last line. Test: hover a player and hold still; the size must stay the same from the first moment." },
  } },
  { v = "5.0.111", lines = {
    { "n", "Unit tips: Outline colour now has Custom colour (pick any colour in the Outline custom row). Test: Unit tips, Look, Outline colour, Custom colour, then the swatch." },
    { "f", "Unit tips: Text alignment (centre / right) now works on the real tooltip (short lines are padded) and the live preview shows the alignment and the outline colour. Test: pick Centre, hover a player." },
    { "f", "Settings: a page whose last cards were cut off (no scrolling) now measures what is really drawn, so it scrolls to the end. Test: Unit tips, Look tab: scroll down." },
    { "n", "Unit tips: Unit tip check now ends with a log of the last tooltip passes (line, text, size). Test: hover a player, wait 3 seconds, run Unit tip check and send it if the tooltip still changes size a second after it shows." },
  } },
  { v = "5.0.110", lines = {
    { "f", "Unit tips: the tooltip grew and flickered every redraw. The room for the health bar was added before the other lines, so it ended up in the middle and a second one was added at the end each time. It is now added after the last line, once. Test: hover a player and hold still; the size must not change." },
  } },
  { v = "5.0.109", lines = {
    { "f", "Unit tips: the reused row showed as tiny text (it kept the shrunk size). It now gets its normal size back before the text goes in, and is only shrunk when it stays empty. Test: hover a player; Item Level sits directly under Alliance - PvP at normal size and nothing moves." },
  } },
  { v = "5.0.108", lines = {
    { "f", "Unit tips: the tooltip grew and flickered every half second. The emptied PvP row is now reused for the first added line (Item Level), so there is no spare blank row left to resize when the game redraws the tooltip. Test: hover a player and keep the mouse still; the tooltip should stay exactly the same size." },
  } },
  { v = "5.0.107", lines = {
    { "f", "Unit tips: the gap under the name block is gone (the emptied PvP row took a full line), and the tooltip no longer grows a moment after it appears (the room for the health bar is made before it is drawn). Test: hover players; no blank line between Alliance - PvP and Item Level, no resize or flicker after it shows." },
  } },
  { v = "5.0.106", lines = {
    { "n", "Unit tips: Specialization is back, read the way Forever stores talents (the trait tree, one group per classic tree): \"Feral Combat (0/21/0)\" for you and for inspected players, with the same spec-on-the-class-line look. Test: hover yourself and a player close up; the class line should read Class - Tree (points). Run Unit tip check if it does not (it lists the trait read)." },
  } },
  { v = "5.0.105", lines = {
    { "f", "Unit tips: flicker - the tooltip was redrawn again and again while waiting. The \"looking...\" redraw now happens at most twice per player, and the spec retries are skipped. This client has one specialization per class and no talent trees, so the Specialization row is left out instead of showing No spec found; Item Level stays. Test: hover players one after another; the tooltip should settle after one redraw." },
  } },
  { v = "5.0.104", lines = {
    { "n", "Unit tips: Item Level works now. Specialization says No spec found because this client reports no talent trees (talent tabs 0) and only the class name from the spec functions. Unit tip check now lists which talent and specialization functions exist here and what they return, so the right one can be used. Test: Tooltips > Unit tip check, hover yourself or a player, send the whole output." },
  } },
  { v = "5.0.103", lines = {
    { "f", "Unit tips: the real cause of item level and spec staying on No answer - reading another player's gear stopped with an error whenever one of their items was not loaded yet (tonumber of nothing). It is fixed; items that are still loading are counted and read again by the next try. Test: hover a player close up for a few seconds; Item Level and Specialization should fill in." },
  } },
  { v = "5.0.102", lines = {
    { "f", "Unit tips: the game does send the inspect answer (your check showed 3 events) but the addon never matched it to the player, so gear and talents were never read. It now falls back to the unit it asked about, and Unit tip check says which unit it used. The rows say No answer in one short word, so the tooltip stops changing width." },
  } },
  { v = "5.0.101", lines = {
    { "f", "Unit tips: Specialization and Item Level flickered (one row, then both) while waiting - both rows now show looking... together, and after three unanswered inspects the addon rests for a minute on that player instead of asking again and again." },
  } },
  { v = "5.0.100", lines = {
    { "n", "Unit tip check now also says how many inspect answer events the game sent, how many gear links it could read and how many talent tabs there are - this shows why spec and item level stay on looking. Test: hover a player close up, wait a few seconds, run Unit tip check (Tooltips page) and send it." },
  } },
  { v = "5.0.99", lines = {
    { "f", "Unit tips: Alliance / Horde and PvP were still on two lines - the game's PvP line says \"PvP\" but the code looked for \"Player vs. Player\". Fixed; Lines tab > Faction and PvP on one line." },
  } },
  { v = "5.0.98", lines = {
    { "f", "Unit tips: the tooltip stuck on screen (health 0 / 0) after you moved off a player - the \"looking...\" refresh compared nothing with nothing and re-showed it. It only refreshes while the same player is still under the mouse." },
    { "f", "Unit tips: spec and item level stuck on \"looking...\" - the answer event can be missed, so the game's inspect data is now also read a few times after asking (every half second for three seconds). Test: hover a player in range; both lines should fill in. If not, run Unit tip check while hovering and send it." },
  } },
  { v = "5.0.97", lines = {
    { "f", "Unit tips: when the game answered but gave no spec or no item level, the rows used to vanish. They now say \"No spec found\" / \"No item data\"." },
    { "n", "Unit tip check now lists the last tooltip's lines (to see why Alliance and PvP did not join), what the inspect answered, and whether another addon was thought to show item level. Test: hover Tam close up, then Unit tips > Unit tip check and send me the text." },
  } },
  { v = "5.0.97", lines = {
    { "f", "Unit tips: spec and item level vanished once the player was in range - the game answered with just the class name (\"Druid\") and the talent answer came a moment later. A class name is no longer taken as a spec; the talents are read again for a few seconds, and the talent-ready event is used too. Test: hover a player in range; Specialization should settle to a talent tree. If it still shows nothing, run Unit tip check while hovering and send it." },
  } },
  { v = "5.0.96", lines = {
    { "f", "PvP zone card: closing it with the x now puts it in the dock like the other cards (click its tile to bring it back). It no longer pops back open by itself on a new zone." },
  } },
  { v = "5.0.95", lines = {
    { "f", "PvP zone card: Show the card did nothing once the card had been closed with the x or snoozed (it has no dock tile). The button now brings it back, and the card reopens by itself when you enter a new zone." },
    { "n", "Picking a sound in the settings now plays it (Enemy alert Sound and Targeted sound, Killed you Sound). Test: World > Enemy alert > Looks, click Raid warning / Ready check / Alarm." },
  } },
  { v = "5.0.94", lines = {
    { "n", "Unit tips: Alliance / Horde and PvP now share one line (\"Alliance - PvP\"); Lines tab > Faction and PvP on one line. PvP means that player is flagged for PvP - not the server type or the zone." },
  } },
  { v = "5.0.93", lines = {
    { "f", "Unit tips: the tooltip stuck on screen after you moved off a player or mob - a late layout timer re-showed it after the game had hidden it. It now only touches a tooltip that is still showing." },
    { "f", "Unit tips: spec and item level - an inspect answer that another addon asked for now counts too, empty answers are no longer kept (they blocked a retry for five minutes), and the line says \"No data from the game\" / \"No answer\" instead of \"looking...\" forever. If it still fails, Unit tip check shows the reason." },
  } },
  { v = "5.0.92", lines = {
    { "n", "Shipped defaults updated with your Unit tips settings (new installs start with them)." },
  } },
  { v = "5.0.91", lines = {
    { "f", "Unit tips: Soft shadow is off by default - it drew a square box behind the rounded corners. Turn it on if you want it." },
  } },
  { v = "5.0.90", lines = {
    { "n", "Unit tips: the spec is read from the talent trees first, like TipTac - \"Druid - Feral Combat (0/21/0)\" with the tree's icon on the class line (the game's spec API only says \"Druid\" on this client). The class icon is no longer shown twice, item level has a second way to be read, and the soft shadow only draws when the rounded shape did (it left a square box around the rounded corners otherwise)." },
  } },
  { v = "5.0.89", lines = {
    { "f", "Unit tips: Background \"Game's own\" left the tooltip see-through whatever the opacity said. It now uses the game's dark colour and honours Background opacity like the others. Unit tip check also lists what is drawn around the tooltip (child frames, textures, Mentor skin, EllesmereUI) to track down the doubled outline." },
  } },
  { v = "5.0.88", lines = {
    { "f", "Unit tips: solid background is back (5.0.85 hid the part that carried it). Mentor's own rounded tooltip skin is now the one that is coloured for background and outline, so there is one outline, not two; the soft shadow sits behind it." },
  } },
  { v = "5.0.87", lines = {
    { "n", "Unit tips: Outline colour and Background now have a Theme choice (default) that follows the dock and cards' own Prism colours, plus Accent, Unit colour, White, Gold, Red, Green, Blue, Purple and No outline. The Soft shadow switch was reading the wrong value (showed off while on); fixed." },
  } },
  { v = "5.0.86", lines = {
    { "n", "Unit tips: the spec now sits on the class line under the name (icon + \"Feral Druid\") instead of its own row, and the class is never shown twice. \"looking...\" and the reason it can't be read still show as a row until the spec is known." },
  } },
  { v = "5.0.85", lines = {
    { "n", "Unit tips: the tooltip panel now uses the same rounded shape as Mentor's cards and the party frames, with a coloured outline and a soft shadow (Look tab: Rounded outline, Outline colour, Soft shadow)." },
  } },
  { v = "5.0.84", lines = {
    { "n", "Unit tips: the tooltip now sits on its own solid panel (fully opaque at 100%, nothing shows through) with a rounded outline. New on the Look tab: Rounded outline, and Outline colour (unit colour, light grey, none)." },
  } },
  { v = "5.0.83", lines = {
    { "f", "Unit tips: the background opacity now really applies. The tooltip skin paints its own panel (the game's is hidden) and that one stayed at 95% see-through whatever you chose; Unit tips now colours it too, so 100% is solid." },
  } },
  { v = "5.0.82", lines = {
    { "f", "Back on a feature's page now returns to where you opened it from: open a tooltip feature from Settings > Tooltips and Back goes to that Tooltips page, not the World tiles." },
  } },
  { v = "5.0.81", lines = {
    { "f", "Bug report fix: the \"am5bg\" nil errors in Window.lua kept coming (hundreds per session) - a tooltip skin that failed once while being built was left half-made and never repaired. It is now built all-or-nothing and rebuilt if a part is missing, and hiding it no longer assumes the parts exist." },
  } },
  { v = "5.0.80", lines = {
    { "f", "Unit tips: tooltips over party, raid and target frames now appear at the mouse like the ones over the world, instead of the corner (new \"Over unit frames\" option on the Where tab). If EllesmereUI's Anchor to Cursor is on, turn it off so the two don't fight." },
    { "f", "Unit tips: the default background is now solid (dark grey, 100% opacity) so nameplates and the world no longer show through. Pick \"Game's own\" to go back." },
  } },
  { v = "5.0.79", lines = {
    { "f", "Tooltips of settings and buttons ran off the window as one long line: Unit tips' late clean-up (squeezing empty lines, the bar spacer, alignment) could still run on whatever tooltip was showing when the mouse moved on quickly. It now only touches a tooltip that shows a unit, and only re-lays it out when something changed." },
  } },
  { v = "5.0.78", lines = {
    { "n", "Unit tips: Text alignment on the Look tab - single lines of the unit tooltip (name, level, class, Specialization and the rest) left, centre or right; lines with a value on the right keep their place." },
  } },
  { v = "5.0.77", lines = {
    { "f", "Bug report fix: \"attempt to index field am5bg\" in Window.lua (Dock cards and tooltips) - Unit tips used the same name for its own flag on the game tooltip and broke the card skin; renamed. The other listed errors (secret health numbers, bag tooltip, fish bar) were fixed in earlier versions." },
  } },
  { v = "5.0.76", lines = {
    { "f", "Unit tips: the background opacity now starts at 100%." },
  } },
  { v = "5.0.75", lines = {
    { "f", "Unit tips: much less empty space - empty lines other addons leave (around quest objectives) are squeezed thin, and the health bar gets ONE spacer line its own height instead of several blank lines (new Look tab option Squeeze empty lines)." },
    { "f", "Unit tips: the Look tab had two copies of the background and font settings; there is now one set: background (game's own, black, dark grey, dark blue, unit colour, custom colour), opacity, font (game's, Friz Quadrata, Arial Narrow, Morpheus, Skurri, Nunito Sans, SemiBold, Bold, Outfit) and text size." },
  } },
  { v = "5.0.74", lines = {
    { "n", "Unit tips: new Look tab - Own background (on/off), Background colour, Background opacity, Font (game's own, Nunito Sans, SemiBold, Bold, Outfit) and Text size. The live preview follows the background." },
  } },
  { v = "5.0.74", lines = {
    { "n", "Unit tips: Look tab - background colour (game's own, black, dark grey, dark blue, dark unit colour) and opacity, font (Friz Quadrata, Arial Narrow, Morpheus, Skurri) and text size. Auras tab - where buffs and debuffs show: in the tooltip, in a row above or below it, or in a column at its right or left (debuffs red framed, updating while the tooltip stays open)." },
  } },
  { v = "5.0.73", lines = {
    { "f", "Unit tips: the health bar no longer covers the last lines (quest objectives and other addons' lines come after Mentor's): empty room for the bar is checked again just after they are added, and added at the very end when missing." },
  } },
  { v = "5.0.72", lines = {
    { "n", "Tooltips: one Tooltips tile (instead of Cursor tooltip and Unit tips as two) that opens the one Tooltips page in Settings, where every tooltip feature (Unit tips, Cursor tooltip, Creature tooltips, World tips, item tooltips and the rest) sits together." },
  } },
  { v = "5.0.71", lines = {
    { "n", "Unit tips: Buffs and Debuffs on the unit tooltip as rows of icons with the stack count (ten to a row). New Auras tab: Buffs, Debuffs, Most icons, Icon size, each with its own on/off. They update when you point at the unit again." },
  } },
  { v = "5.0.70", lines = {
    { "f", "Unit tips: the class line (Paladin on its own line) now gets the class colour; Specialization and Item Level say why they are missing (Out of range, In combat, Cannot inspect, Inspect window open) and a plain wait shows looking... and tries again; the range test no longer blocks when the game gives no answer." },
  } },
  { v = "5.0.69", lines = {
    { "f", "Unit tips on players now follow the TipTac look: the class word in the level line in the class colour, Specialization and Item Level shown grey as Out of range when the player cannot be inspected, Targeting: [Name], Targeted by, and the full health numbers with the percentage on the bar." },
    { "f", "Unit tips: the room for the health bar is now added after every other addon's lines, so a Mentor line (like the good-XP hint) no longer ends up under the bar." },
  } },
  { v = "5.0.68", lines = {
    { "f", "Unit tips: Specialization stayed on \"looking...\" - the inspect answer is now read even when the mouse has moved on, it asks again after 2.5 seconds and shows the tooltip again either way; the Unit tip check says what the answer held." },
    { "f", "Unit tips: live preview label spacing." },
  } },
  { v = "5.0.67", lines = {
    { "f", "Unit tips: the health bar no longer covers the last line of the tooltip (it makes its own room with empty lines under the text, which also works with EllesmereUI's tooltip reskin)." },
  } },
  { v = "5.0.66", lines = {
    { "f", "Unit tips: the health bar is now Mentor's own bar under the tooltip (the game's bar did not show on this client), in class / reaction colour with the numbers on it, and it follows the health while the tooltip is open." },
    { "f", "Unit tips: Specialization now also asks the game's specialization lookup when the talent tree gives nothing, and the Unit tip check shows what each lookup returned." },
    { "f", "Unit tips: the live preview now looks like the real tooltip (gold labels, white values, the bar at the bottom at the chosen height)." },
  } },
  { v = "5.0.65", lines = {
    { "f", "Unit tips on players: the name now also carries its class colour as a colour code (the game reset the plain colour on some tooltips), the class icon uses the game's class icon pictures, and Item Level is not added a second time when the game already shows its own. If Specialization does not show, Tools > Unit tips > Unit tip check says why (too far, in combat, the game hides the player, ...)." },
  } },
  { v = "5.0.64", lines = {
    { "n", "Unit tips now read like TipTac: one line each, gold label and the value in its own colour (Specialization with the tree icon in the class colour, Item Level green when it matches or beats yours, Target, Targeted By). The health bar is taller (Bar height), in the class or reaction colour, with the numbers on it. Optional Zone and Subzone lines on yourself." },
  } },
  { v = "5.0.63", lines = {
    { "f", "The Page button on a feature's card (Settings > Tooltips and others) opened Home with Coming soon for every feature filed under Quality of life, Items or Party (Unit tips, Cursor tooltip, and more). It opens the feature's own page now." },
  } },
  { v = "5.0.62", lines = {
    { "f", "Unit tips: the health numbers on the tooltip bar raised an error on this client, which hides health values from addons in some places (called secret numbers). They are skipped there now and never error." },
    { "f", "Compact bags: hovering a slot with no valid bag number raised a tooltip error. It checks the slot first now." },
  } },
  { v = "5.0.61", lines = {
    { "n", "Unit tips: Spec and Item level are live now. Mentor inspects the player under your mouse (one at a time, slowly, never in combat, kept five minutes) and adds Spec (points per tree) and the average item level; yourself needs no inspect." },
    { "n", "Unit tips: What it drops. A creature's tooltip lists the items it has dropped (your own loots plus the shipped data) with the chance. Tick which colours to show: Grey, White, Green, Blue, Purple and better; choose how many lines." },
    { "f", "Unit tips: the tooltip size slider put the game's size back when set to 100 again (it stayed at the old size before)." },
  } },
  { v = "5.0.60", lines = {
    { "n", "Close with Esc: every window and card has an on/off for it in its ... options (Esc closes: On / Off) and in the Windows menu. It is part of the window's default and reset. Party arrows starts with it off." },
    { "f", "Window positions: a window that closes in the middle of a drag (Esc, a mode switch, the quest ending) now still saves where you let go. The Bug window (the red one) now remembers its spot too, also after a relaunch. Every other window already saved its spot when you let go of the title bar." },
  } },
  { v = "5.0.59", lines = {
    { "f", "Pressing Esc closed the Party arrows window. It stays open now (close it with its x)." },
  } },
  { v = "5.0.58", lines = {
    { "f", "Shipped window positions were not applied on a new install (or on a flagged reset) for any window that had not been opened yet in that session, which was most of them. The defaults now cover windows that are not created yet, so every shipped position and option lands." },
  } },
  { v = "5.0.57", lines = {
    { "n", "Unit tips (new, a TipTac-style unit tooltip in Mentor's own way): name in class or reaction colour, class icon and raid mark, who the unit targets, who in your group targets it, a danger line (grey, easy, even, hard) with what the experience is worth, numbers on the health bar and a tooltip size. Every line has its own on/off and a preview. Switches itself off when TipTac is running. Spec and item level is a coming soon placeholder. MobInfo-style creature statistics come next." },
  } },
  { v = "5.0.56", lines = {
    { "f", "Tooltip text could turn tiny. Mentor's tooltip skin put the Look text-size scale on every tooltip line, and the game rebuilds those lines on each show, so the size could shrink. Tooltip lines now only get the Look font, never the size scale, and the old size is cleared when the tooltip hides." },
  } },
  { v = "5.0.55", lines = {
    { "f", "Account items showed \"item 2589\" instead of names. It asked for the name with a function this client does not have; it now uses the game's item name lookup, falls back to the names Mentor collected, and fills in the rest as the game loads them." },
    { "n", "Shipped defaults pulled from your saved settings: the window positions you set with Set positions (about 40 windows and cards), plus the Look font and text size." },
  } },
  { v = "5.0.54", lines = {
    { "f", "Defaults window: the hint line (x on the left = include in default) sat on top of the Save default buttons on every page. It has its own line now, and the values start a little lower." },
  } },
  { v = "5.0.53", lines = {
    { "f", "Party arrows window: it now remembers that it was open. After a reload or login it opens again once you are in a group (outside instances), also when the Arrow follows my group switch is off. Close it with the x and it stays closed through a reload until you leave the group. Test: open Party arrows in a group, reload: it is back." },
  } },
  { v = "5.0.52", lines = {
    { "f", "Settings > General: the Themes and accent colour button said Look; it says Open like the other lines." },
  } },
  { v = "5.0.51", lines = {
    { "f", "Defaults > Look now also holds the Font and Text size (look.font, look.tsize), so a shipped default carries the font too. Before, only theme, accent, page colours and icon changes were in it." },
    { "f", "Window drag: windows are now moved by Mentor following the cursor itself, instead of the game's StartMoving, which kept some windows (the Defaults window) from moving left or right. It stays on screen and drops where you let go. Test: drag the Defaults window in every direction, and a few other windows." },
  } },
  { v = "5.0.50", lines = {
    { "n", "Talents card: a dock card appears while you have an unspent talent point. If a build is chosen in Talents it names the next talent to take (with its rank and note in the tooltip); with no build it only says how many points you can spend. Open button, right-click snoozes, each line has its own on/off, and Settings > Talents > Card switches it off. Test: level to a talent point (or Dev tools > Test windows) and look for the Talents card." },
  } },
  { v = "5.0.49", lines = {
    { "c", "Upgrade arrow on bag items, loot rolls and the preview: a new drawn arrow (white fill, dark outline, takes your Upgrade colour) in place of the game's old yellow-green one. Size and colour settings still apply." },
    { "f", "Window drag: if the game never reports that you let go of a window (the window was refreshed or the button was released over another frame), the window stayed stuck in dragging and ignored every refresh. A small watcher now ends the drag as soon as the mouse button is up. Test: drag the Rewards card and other windows around; they should always drop where you let go." },
  } },
  { v = "5.0.48", lines = {
    { "n", "Rewards card: click a reward line (or the Best line) to take that reward and hand the quest in. It uses the same quest call as the default quest window and DialogueUI." },
    { "f", "Rewards card now closes when the quest window closes, also with DialogueUI (it listens for the quest being finished, not only the default window hiding). Test: open a quest with a reward choice, press Esc: the card goes." },
  } },
  { v = "5.0.47", lines = {
    { "f", "Move windows: the x in its title bar now does the same as Done (puts back the windows you had open and ends the move mode)." },
  } },
  { v = "5.0.46", lines = {
    { "c", "Dev mode: the default buttons moved off the Move windows panel onto each window. While Move is on, every window has a violet strip under it with Set default (saves its position and flags it to reset on update) and Resets on / off." },
  } },
  { v = "5.0.45", lines = {
    { "n", "Dev mode only: Move windows has Set positions (saves where every window sits as its default and flags it to reset on the next update) and a Reset on update switch for all windows. Then Defaults > Copy all." },
  } },
  { v = "5.0.44", lines = {
    { "f", "Defaults window: the hint under the legend was too long, ran off the right edge and sat on top of the Save default buttons. It is one short line again." },
  } },
  { v = "5.0.43", lines = {
    { "f", "Look window drop-downs (Font, Text size) had a solid orange background; they now use the window colour with a thin line edge." },
  } },
  { v = "5.0.42", lines = {
    { "f", "Look window: clicking the Font or Text size drop-down raised an error (\"attempt to call a nil value\", Look.lua:114) and nothing opened. The helper it used was declared after the window code; it is now declared first. This was the real reason the font drop-down did not work." },
  } },
  { v = "5.0.41", lines = {
    { "n", "Shipped defaults updated from your saved settings: Prism theme with the class accent, positions for the Loot roll, Loot window and Party arrows windows (bare look), the Places and Nameplates settings, and Keep tracking on. Players who update get Nameplates, Look and Party arrows put back once." },
    { "n", "Collected game data merged into the seed: 9 more mobs, 8 quests, 2 vendors, 2 trainers, 7 loot lists and 8 items, plus 3 more NPC roles." },
  } },
  { v = "5.0.40", lines = {
    { "f", "Look window: when the Effects buttons wrapped to a second line (Prism's wider font) the second line sat on top of the Font drop-down and caught its clicks, so the font list would not open. The rows above now move up and the window grows to fit." },
  } },
  { v = "5.0.39", lines = {
    { "f", "Title-bar search: Enter opened whatever came first in the list, which for \"text\" was Places (it only mentions text). Results are now ranked: pages and names that match come first, then settings, and features that merely mention the word come last. \"text\" / \"font\" / \"size\" put Font and text size at the top." },
  } },
  { v = "5.0.38", lines = {
    { "n", "Keys: the key picture now opens together with the Keys window (setting: Open the key picture with this window; either window closes on its own)." },
    { "f", "Holding the taller-window grip made the window keep growing while held. The height now follows the mouse and nothing else, and a height you pulled stays as you left it." },
    { "f", "Settings pages with cards in columns (Keys): the Reset this tab / Reset all / Window options buttons sat on top of the cards. They now start below the tallest card." },
  } },
  { v = "5.0.37", lines = {
    { "n", "Look window: Font and Text size are now drop-downs (the font list shows every font in its own letters, and fonts from LibSharedMedia appear too). Picking one changes every open Mentor window at once." },
    { "n", "Parchment theme is softer: a muted tan instead of bright paper, still with dark text." },
    { "n", "Look window: Font and Text size are now drop-down lists (every font shown in its own letters; LibSharedMedia fonts are listed when another addon brings them) instead of a row of buttons." },
    { "f", "Searching text, font or size now puts Font and text size first, so the Look window is always in the list." },
  } },
  { v = "5.0.36", lines = {
    { "n", "Searching \"text\", \"font\" or \"size\" in the title bar now finds Font and text size (Look window)." },
    { "n", "Look window: a Text size row (- / + / Reset, 70% to 150%) and more fonts (Skurri, Nunito, Outfit besides the game fonts)." },
    { "f", "The chosen font now also holds in the Prism theme, which used to put its own font back." },
  } },
  { v = "5.0.35", lines = {
    { "f", "A loot roll opened three things at once (the Loot window, Mentor's roll card and another addon's roll frame). Now only Mentor's roll card shows: the Loot window no longer opens for rolls (the setting is off by default) and the other addon's roll frame is hidden (setting: Also replace another addon's roll window, now on)." },
    { "f", "Roll card: the description, How to roll and Party lines overlapped when a line wrapped. Each line now gets the room its text needs." },
    { "n", "Defaults window: the hint says what the round x and the value control are." },
  } },
  { v = "5.0.34", lines = {
    { "n", "Heals list (NextPress): a new Heals tab in its settings. Hide the Heals (drag) title, player names, the info line, the health percent, the key on the icon or the icon border; class-coloured names or your own colour; icon size, name size, info size, players shown, scale and opacity; border, emergency, info and name colours. The list widens with the text size. Each shows in the sample." },
  } },
  { v = "5.0.33", lines = {
    { "f", "Choices with many options (Arrow colour has ten) showed only the first six, as tiny round chips with cut-off names. Every option now shows, with its full name, wrapping onto more lines." },
    { "n", "Defaults window: the area list no longer leaves a big empty gap when few areas match, the dots have a plain legend, and the round ticks say what they do." },
  } },
  { v = "5.0.32", lines = {
    { "f", "The corner cogwheel on a window without a title bar (the arrow, bare cards) was always showing and spoiled the look. It now only appears while the mouse is over the window; a right-click on the window and the Windows menu still open the options." },
  } },
  { v = "5.0.31", lines = {
    { "f", "Card icons looked scuffed (the icon's own dark rim and square corners showed inside the round chip): they are now cropped clean on every card." },
    { "n", "Reminders icon: the bell looked like a ring, so Reminders (card, tile, list) now use a pocket watch." },
  } },
  { v = "5.0.30", lines = {
    { "f", "The Reminders card (buff missing, ready to turn in...) and its dock tile still had the note icon: now a bell like the Reminders button." },
  } },
  { v = "5.0.29", lines = {
    { "f", "Turning a window's or card's title bar off took the cogwheel with it, and the menu had no way back. A small cogwheel now stays in the corner of every window and card without a title bar (a right-click on the window opens the same options)." },
    { "n", "Windows: a new Windows entry (Tools, and a Window options button on every feature page) has size, opacity, title bar, background, border, minimal, lock and reset for every window and card, so nothing can be lost." },
    { "n", "Resets: right-click any setting to put it back to its default; every page has Reset this tab and Reset all (click twice); every window has Reset this window; Tools has Reset all for the whole add-on." },
  } },
  { v = "5.0.28", lines = {
    { "n", "The Reminders button is now a bell instead of a note, so it reads as a reminder." },
    { "n", "Professions: when a rank has no trainer listed for your faction (Expert, Artisan), the guide now shows the nearest lower-rank trainers and says so; Cooking, First Aid and Fishing Expert and Artisan point to the book or quest NPC instead of a trainer." },
    { "n", "Item tooltips: on gear your class cannot use (and that is not soulbound), a line says which classes can use it and which of your characters is one. Hunters see USE - food for your pet when it eats the item. Both can be turned off in Items settings." },
  } },
  { v = "5.0.27", lines = {
    { "n", "Tracking: Mentor keeps your minimap tracking (Find Herbs, Find Minerals, Find Treasure, Track Humanoids...) on. After you die and come back, or after a login or reload, it turns back on whatever was on before. If you turn tracking off yourself it stays off. Never in combat. Switch: Tracking > Keep tracking on." },
  } },
  { v = "5.0.26", lines = {
    { "f", "No KEEP / SELL line on item tooltips when another bag add-on (Polestar) is installed: Items and bags stood aside completely. Its one verdict line on the tooltip now still shows (unless the tooltip already says keep or sell); the bag review and overlays keep standing aside." },
  } },
  { v = "5.0.25", lines = {
    { "f", "Item tooltips said \"it is not soulbound yet, check the Auction House\" on gear that was already Soulbound, and Sell where disagreed with the verdict. Mentor now judges a tooltip from the item's real bag slot (the only place the game says Soulbound), so the verdict, the reason and Sell where agree: a Soulbound item is SELL - vendor, an unbound one can say SELL - Auction House." },
    { "f", "Auction price: with Auctionator, Mentor now asks for the exact item (a \"of Power\" variant), not the plain base item." },
  } },
  { v = "5.0.24", lines = {
    { "f", "Bug window error \"bad argument #1 ... C_TooltipInfo.GetBagItem\" (x144): reading a recipe's tooltip without a bag slot asked the game for bag item nothing. It now only asks when it has a real bag and slot." },
  } },
  { v = "5.0.23", lines = {
    { "c", "Item tooltips: ONE clear verdict as the first Mentor line on every item, same words and colours everywhere. Green: KEEP, KEEP - for later, KEEP - for an alt, KEEP - for your collection, UPGRADE - wear it. Blue: USE. Gold/orange: SELL - Auction House, SELL - vendor, SELL - junk. Grey: CHECK." },
    { "c", "The details (upgrade %, sell where, who could use it, new recipe) sit under the verdict without a Mentor: prefix and in dimmer colours. Hold Shift for the reason." },
  } },
  { v = "5.0.22", lines = {
    { "f", "Item tooltips say what to do again, like 4.6: a short line (KEEP, SELL, USE, Not sure) now shows on gear too, and Hold Shift gives the reason and how sure Mentor is. Your own keep/sell choice shows as such." },
  } },
  { v = "5.0.21", lines = {
    { "f", "Fishing panel kept opening again: closing it with the x now sticks (a catch, a bag change or a gear change no longer reopens it). It comes back when you take the pole out again or use Show the log." },
    { "f", "\"AM5FishBar blocked\" error: moving the fishing bar or the Fishing panel around the start of a fight no longer trips the game's protection; the move finishes when combat ends." },
  } },
  { v = "5.0.20", lines = {
    { "c", "Dock: the Stones tile glows red with a red outline when a stone is missing (yellow when only the shards are low), so you see it without opening the card." },
  } },
  { v = "5.0.19", lines = {
    { "c", "Cards: the x now has a tooltip: it puts the card in the dock (click its icon to open it again), and the card can be turned off for good in its cogwheel (Show this card)." },
  } },
  { v = "5.0.18", lines = {
    { "c", "Lesson tips: the buttons are now Later (close it, it may come back another day) and Never (you know this, it will not show again); the tip explains both." },
  } },
  { v = "5.0.17", lines = {
    { "f", "Stones card: hovering the card showed \"table: 0000...\" lines instead of the stones; it now lists them (missing first, with icons and colours)." },
    { "c", "Stones: the weapon stone tile uses the Create Firestone icon." },
  } },
  { v = "5.0.16", lines = {
    { "c", "Dock tooltips keep their colours and show each line's icon (Reminders, Ready, Stones and the other cards)." },
    { "c", "Dock: the Stones tile tooltip now lists what is missing (red, or yellow when low on shards) first, then what you have (green), one line each." },
  } },
  { v = "5.0.15", lines = {
    { "c", "Title bars are slimmer on every window and card (28 px instead of 34, with smaller buttons in them), so the content gets the room." },
  } },
  { v = "5.0.14", lines = {
    { "c", "Things Mentor can do by itself: each helper now reads ON or OFF (green ON, grey OFF) instead of [x] / [ ], the descriptions wrap in full instead of being cut with dots, and the legend at the bottom stays inside the window." },
  } },
  { v = "5.0.13", lines = {
    { "f", "Card text and buttons (for example Review them on the Automatic card) were still blurry: a card now sits on whole screen pixels wherever it is, including when stacked under another card." },
  } },
  { v = "5.0.12", lines = {
    { "c", "Defaults window, Windows tab: each window now shows what it has right now (its size, opacity and position) while no default is set, so the tabs differ from each other." },
  } },
  { v = "5.0.11", lines = {
    { "c", "Defaults window, Windows tab: a card's tab now also lists that card's own lines (each with a Show line on/off), so the tabs are no longer all the same. Only cards that have been opened this session are listed." },
  } },
  { v = "5.0.10", lines = {
    { "c", "Dock: Bug report is Dev mode only. The Welcome card, the short tip cards (Quests, lessons) and the PvP zone card never get a dock tile; closing them is final." },
    { "f", "Welcome card and other cards blurred at some screen sizes: a card now scales to a whole number of screen pixels per unit (within 12 percent of the size you chose), so text and icons stay crisp." },
  } },
  { v = "5.0.9", lines = {
    { "c", "Dev mode no longer asks for a code. The command is not shown anywhere in the addon (not in the welcome line, tooltips or notes)." },
  } },
  { v = "5.0.8", lines = {
    { "c", "Stones card: the tile borders are green (have it) or red (missing). The card window no longer gets a red border. A yellow tile only shows when you are down to a few soul shards." },
  } },
  { v = "5.0.7", lines = {
    { "c", "Setup, Start step: a small window now (the module steps keep the full size). The intro is shorter, the three starting points are wider buttons with a one-line caption under each, and the tour button sits right below them. Start over is hidden on the first step." },
    { "f", "Setup module steps: the Using <other addon> note ran over the options pane. Rows are a little narrower, the note is short, ON / OFF is left aligned, and the options pane starts further right." },
  } },
  { v = "5.0.6", lines = {
    { "f", "Overlap popup: its second text line sat on top of the Show example button. The window is taller now." },
  } },
  { v = "5.0.5", lines = {
    { "f", "Setup step 1: a stray line (Nothing in this area applies...) sat on top of the intro text. Gone." },
    { "f", "The Welcome card and other cards were drawn on half pixels, so their text and icons looked blurry. Cards and the Setup window now snap to whole screen pixels." },
    { "c", "Setup module rows say ON (green) or OFF (grey) in front of the name instead of [x] / [ ], so it is plain which are on." },
  } },
  { v = "5.0.4", lines = {
    { "c", "Stones is its own card again, now a row of icon tiles like the dock: shards (with the count), Healthstone, Soulstone on you and on your group, and the weapon stone. Green border = you have it, yellow = soon, red = missing. Hover a tile for the details. Reminders is its own card again." },
  } },
  { v = "5.0.3", lines = {
    { "c", "First run: only the Welcome card shows. The other cards wait until you press Not now, close it, or close the setup, then they come in two at a time instead of all at once." },
    { "c", "Stones and Reminders are one card now. A Warlock sees the stones first, then the reminders; the card edge goes red when a stone is missing. Warlock stones in the Checks settings switches the stone lines on or off." },
    { "c", "The Item tooltip preview now picks a bag item with useful advice (an upgrade first), instead of an item that is not an upgrade." },
  } },
  { v = "5.0.2", lines = {
    { "c", "Overlap: on a first run the Welcome card goes first and the Overlap window follows on your next login, so a new install no longer opens with a pile of windows. The window text is shorter (the details are in the button tooltips)." },
  } },
  { v = "5.0.1", lines = {
    { "n", "Overlap: when another addon already does what a Mentor feature does (Fishing and Master Craft, FishingBuddy and others), a small window says so, opens Mentor's own example so you can see how it works and looks, and lets you pick Use Mentor, Use the other addon, or Later. Change it any time on the feature page (Detect), or type /am5 overlap to be asked again. Test: with Master Craft on, log in and watch for the Overlap window." },
    { "n", "Seed data: a fresh install already knows what Mentor collected so far (vendors, repair vendors, trainers, quests, mobs, loot, items). NPC icons show on more vendors and trainers from the first visit." },
    { "c", "The addon's name in the game's addon list is now Azeroth Mentor 5 (no Beta)." },
  } },
  { v = "5.0.0", lines = {
    { "n", "Azeroth Mentor 5.0 is out of beta. Same features as the last beta, with the tester and author tools tucked away: Debug and Dev tools, checks and reports show only in Debug or Dev mode." },
    { "c", "Rotation Lab is not ready for the public yet: it is hidden and only runs in Dev mode. NextPress is unchanged." },
    { "c", "The Probe (/ampc) is no longer in this zip. It is a separate tester download." },
  } },
  { v = "5.0.0-beta591", lines = {
    { "c", "Release prep: checks, reports and probes (Pet check, Trainer check, Combat text check, and so on) no longer show on feature pages; they only show in Dev / Debug mode, in the tester colour." },
    { "c", "Release prep: Data and stats, Bug reports and Graphics monitor are tester tools: hidden from the Tools page and search unless Debug or Dev mode is on." },
  } },
  { v = "5.0.0-beta590", lines = {
    { "f", "Mail Auto-add: after each item is attached, Mentor checks the whole stack arrived and says so in chat if the game split it (to find why stacks were seen as single items)." },
  } },
  { v = "5.0.0-beta589", lines = {
    { "n", "Item tooltips: things you open (trunks, crates, clams, lockboxes) now list what they held. Mentor learns it each time you open one (right-click, loot window opens) and counts what came out; the Watertight Trunk starts with what has been seen in it (Bolt of Woolen Cloth, Medium Leather, coins)." },
  } },
  { v = "5.0.0-beta588", lines = {
    { "f", "Fishing panel: hiding it during combat was blocked by the game (it holds secure buttons) and logged 'blocked from AM5Win_fishpanel:Hide()'. A hide asked for in combat now waits until combat ends." },
  } },
  { v = "5.0.0-beta587", lines = {
    { "c", "Mail Send tab: the window is about 90 px shorter (no big empty gap above the bottom buttons)." },
  } },
  { v = "5.0.0-beta586", lines = {
    { "c", "Mail Send tab: a second mail waiting for another character shows as its own block under the attachments ('To: Name' and a slot row of the items); click it to start that mail." },
    { "c", "Mail Send tab: less blank space (shorter message box, the window grows only for the extra mail blocks), and Game's send screen is now an icon in the title bar." },
  } },
  { v = "5.0.0-beta585", lines = {
    { "c", "Mail Send tab: new mail is now a line per character (name, then one icon per saved item waiting); click the name or an icon to start that mail." },
    { "c", "Mail: Auto-add is now a small icon in the title bar (green when on, grey when off) instead of a button, in both the Mail window and the Saved list." },
  } },
  { v = "5.0.0-beta584", lines = {
    { "c", "Mail Send tab: the New mail button is now a line of icon buttons, one per character with saved items waiting (class icon, name, count); click one to set the To box and add their items." },
    { "c", "Mail Send tab: the bottom buttons are on separate rows so they no longer overlap, and the top tabs are real tab buttons." },
  } },
  { v = "5.0.0-beta583", lines = {
    { "f", "Mail: opening the Send tab errored (nil count) in the New mail button." },
  } },
  { v = "5.0.0-beta582", lines = {
    { "n", "Mail: after you send to one character, a new mail starts for the next character with saved items waiting (To box set, their items added). With Auto-add off, a 'New mail: Name (count)' button on the Send tab does it." },
  } },
  { v = "5.0.0-beta581", lines = {
    { "n", "Mail: an Auto-add On/Off button on the Send tab and in the Saved list window, and an Add saved button on the Send tab to add the saved items with one click." },
  } },
  { v = "5.0.0-beta580", lines = {
    { "n", "Ready? bar: choose Grid, One row or One column, and make the chips smaller or bigger (Checks and reminders > Bar)." },
    { "c", "Combat window: as wide as its text, and the Seen list now shows the player's level." },
    { "c", "Combat text preview now matches the restyle: it only shows what you have turned on (damage, healing, over time, pet, misses, auras, low warning) with your size, speed and direction." },
    { "c", "Checks and reminders: no live preview; the Check now button is now Preview, and the Stones check button is gone (use Show Stones card)." },
    { "c", "Enemy alerts: the sample card button was removed (it did nothing)." },
    { "f", "Home: Next steps '+N more' now expands the list (and Show less collapses it)." },
    { "f", "Pet feed macro window: buttons and text no longer overlap or misalign." },
  } },
  { v = "5.0.0-beta580", lines = {
    { "n", "Stones card: a red border while any stone line is not met." },
    { "n", "Enemy card: as wide as its longest line (no gap), and History is now an icon in the title bar. Any card can ask for this (fit width, title-bar icon)." },
    { "c", "Rewards card: closes when you pick a reward or hand the quest in, and no longer leaves a tile in the dock." },
  } },
  { v = "5.0.0-beta578", lines = {
    { "f", "Warlock Stones card (and the Reminders card) never appeared by themselves: the check that decides whether to load them at login read a setting that is only defined inside the file it was deciding to load, so it read nothing and skipped the load. Now only an explicit Off skips it." },
  } },
  { v = "5.0.0-beta577", lines = {
    { "f", "Warlock Stones card: tries once more 20 seconds after login (bags and spells may not be loaded at the first try), and Stones check says when it last ran and why it stopped." },
  } },
  { v = "5.0.0-beta576", lines = {
    { "n", "Stones check also says what the dock thinks of the card (switched off, snoozed, closed with the x, shown)." },
  } },
  { v = "5.0.0-beta575", lines = {
    { "n", "Checks and reminders: two new buttons, Show Stones card (forces the Warlock card up) and Stones check (copy window: class, switches, each stone line and why it is or is not shown)." },
  } },
  { v = "5.0.0-beta574", lines = {
    { "f", "Last loot card: fixed the error on every pickup (the item note's colour was dropped by a one-value shortcut, so the line tried to join a missing colour)." },
    { "f", "Alts window: fixed the error from the profession sort (it could compare in an inconsistent order and read a missing row)." },
    { "c", "What's new: the notes from beta558 to beta573 were filed under the wrong headings (new features sat under Bug fixes). They are now under New features, Changes and Bug fixes." },
  } },
  { v = "5.0.0-beta573", lines = {
    { "n", "Test windows: new Warlock area (Stones card, wand rule, demon guide, demon trainer). The Stones card now asks for your mark when it opens." },
    { "f", "Combat text: nothing showed because the game's master floating-text switch (enableFloatingCombatText) was OFF. Restyle now turns it on and puts it back when off." },
    { "n", "Combat text: new switches Over time (DoTs), Pet melee, Pet spells, Misses, Auras and Low warning. The game has no spell-icon setting, so icons are not possible in its own text." },
  } },
  { v = "5.0.0-beta572", lines = {
    { "n", "Combat text check now also lists every floating-text setting this client has, to find out whether the game can show spell icons in its own numbers." },
  } },
  { v = "5.0.0-beta571", lines = {
    { "f", "Combat text: Damage and Healing now try the other names the game uses for those switches (your check showed this client has none under the old names). The combat text check lists which name was found, or 'not in this client'." },
  } },
  { v = "5.0.0-beta570", lines = {
    { "c", "Combat text: removed Mentor's own floating lines and every setting that went with them (they could not be exact on this client). Only the game-text restyle stays, now one tab: Restyle, Damage, Healing, Classic, Size, Speed, Direction, with a live preview." },
    { "n", "Test windows: added entries for the Warlock Stones card, You lack line, reminder switches and the In your bags list." },
  } },
  { v = "5.0.0-beta569", lines = {
    { "n", "Combat text: new 'Game text' tab. Turn on 'Use the game's own text' and the game draws the numbers (your own damage is always right) while Mentor restyles them: size, fall speed, direction, classic style, damage and healing on/off. Turning it off puts your old game settings back. Settings this client doesn't have are skipped. Not tested in game yet." },
  } },
  { v = "5.0.0-beta568", lines = {
    { "n", "New Warlock dock card, Stones: Soul Shards, Healthstone, Soulstone on you and in your group, and your Firestone or Spellstone, each with an icon and a green, yellow or red state. It updates when your bags or buffs change. Switch: Warlock card (Checks settings, Lines tab); each line follows the same switches as Before you go." },
  } },
  { v = "5.0.0-beta567", lines = {
    { "n", "Reminders: a new line, You lack, when someone in your group has a group buff for their class that you are missing (Fortitude from a priest, Mark of the Wild from a druid, Arcane Intellect from a mage, Battle Shout from a warrior, and so on). Only people alive, online and in range count, and it never shows in combat. Switch: Reminders: buffs I lack." },
  } },
  { v = "5.0.0-beta566", lines = {
    { "c", "Warlock rotation below level 40: the wand (Shoot) is now offered whenever your damage-over-time spells are up and nothing better is due, not only under 75% mana. Your Lab data showed wand fights doing better, and mana is hidden in combat, so the old limit almost never passed. Shadow Bolt comes back at level 40." },
  } },
  { v = "5.0.0-beta565", lines = {
    { "n", "Demon trainer list: a Grimoire you just bought now leaves Available now and moves to a new In your bags section (tooltip says to use it with that demon out). The bag check used a count call some clients do not have; it now uses the one that works. The list also refreshes again about two seconds after a purchase." },
  } },
  { v = "5.0.0-beta565", lines = {
    { "f", "Demon trainer list: a Grimoire you have bought (it is in your bags until you use it on the demon) now leaves Available now and moves to Learned, so it is not offered again and Train all cannot buy it twice." },
  } },
  { v = "5.0.0-beta564", lines = {
    { "f", "Demon trainer buying: the slot lookup could not find a Grimoire whose name the game had not loaded yet (the list read it from the item link, the buy did not). It now reads names the same way, and falls back to the slot the list saw it in. Fixes \"This Grimoire is not in the demon trainer's goods\"." },
  } },
  { v = "5.0.0-beta563", lines = {
    { "f", "Trainer window, demon list: buying no longer depends on the game's own trainer window being counted as open; it checks that the demon trainer still has goods to buy and says plainly when the trainer closed or the Grimoire is not in the goods. The demon check (Demon notebook line) now says when the demon trainer last closed, and whether What's training was open at that moment. A mod cannot open the trainer again for you: talking to an NPC is something only you can do." },
  } },
  { v = "5.0.0-beta562", lines = {
    { "n", "Trainer window: the tooltip now starts with what the spell actually does in plain words (for demon spells from the written pet text, for others from the game's own spell text when it has one). Nothing is guessed: a spell with no text shows no description line." },
  } },
  { v = "5.0.0-beta561", lines = {
    { "f", "Rotation Lab: the order tests (for example Corruption before Bane of Agony) were never judged by the can-this-be-decided check, so the lab kept hiding those spells from you for tests that could not finish. They are now skipped like the single-spell tests, and the Session page no longer asks for fights for a test the lab itself skips. Press now (damage per cast) is what answers them." },
  } },
  { v = "5.0.0-beta560", lines = {
    { "n", "My class, Demons: the Incubus is now listed (when you know Summon Incubus), with the same level-20 class quest note as the Succubus." },
  } },
  { v = "5.0.0-beta559", lines = {
    { "f", "Level up card: the title and the lines now use the level the game reports at that moment, so it says the level you reached (it could show the previous one). A new level always shows the card again, even if you closed the last one, and an old card can no longer hide a new one early." },
  } },
  { v = "5.0.0-beta558", lines = {
    { "n", "Reminders: buff lines now show the spell icon and use the class data properly. Situational buffs (Shadow Protection, Blood Pact, Detect Invisibility, Unending Breath) have their own switches, off by default. Demon Skin stops nagging at level 20, talent-only buffs (Divine Spirit) only show if you took the talent, and party buff lines list only people who are alive, online and in range." },
  } },
  { v = "5.0.0-beta557", lines = {
    { "n", "Quests: when a quest offers a choice of rewards, a Rewards card lists them side by side: can you use it, how much better than what you wear, what it sells for, and a Best line saying which to take (the biggest upgrade, or the highest sale price when none is). It never picks for you. Gear settings, Quests tab (own switch for icon, verdict and price)." },
  } },
  { v = "5.0.0-beta556", lines = {
    { "n", "Combat, Killed you: each line now shows their level against yours (green when they were lower, red when 3 or more higher), their faction, the zone and when. Each part has its own switch in Combat settings, Killed you tab. Your level is stored from the next time someone kills you; older entries compare with your current level." },
  } },
  { v = "5.0.0-beta555", lines = {
    { "f", "Combat text: removed the hook on the Combat Log tab (it left the Combat chat tab empty). Outgoing numbers use the strict guess again: one per cast, melee only while your auto attack is on." },
  } },
  { v = "5.0.0-beta554", lines = {
    { "f", "Combat text: the Combat Log tab is now hooked at the chat window type, since your damage lines did not arrive through the window's own hook (only the XP line did)." },
  } },
  { v = "5.0.0-beta553", lines = {
    { "c", "Combat check: counts combat log lines the game hides from add-ons, to see why your damage lines are not being read." },
  } },
  { v = "5.0.0-beta552", lines = {
    { "f", "Combat text: your damage numbers are now read from your own lines in the Combat Log tab (\"Shoot hit Ados 55 Fire.\", \"Corruption damaged Ados 22 Shadow.\"), the only place this client says who did the damage. Exact amount, spell, crit and school; pet and party lines are skipped, and DoT ticks are back. If no lines arrive the strict guess from before is used. The Combat tab of the chat window must show My actions." },
  } },
  { v = "5.0.0-beta551", lines = {
    { "f", "Combat text: melee numbers show only while your own auto attack is switched on, so a caster using a wand no longer gets numbers for a party member's melee hits." },
  } },
  { v = "5.0.0-beta550", lines = {
    { "f", "Combat text: this client tells add-ons nothing about who did the damage, so your numbers are matched more strictly: one number for each of your casts, and melee numbers only at your own swing speed. Party and pet hits are mostly dropped; damage-over-time ticks no longer show." },
  } },
  { v = "5.0.0-beta549", lines = {
    { "f", "Combat text: removed the combat-log listener added in beta547; this client blocks add-ons from it (that was the \"blocked from UNKNOWN()\" entry in the Bug report)." },
  } },
  { v = "5.0.0-beta548", lines = {
    { "c", "Combat check: also counts all combat log events and your combat messages that the game hides from add-ons, to find out how your own damage can be told from your party's." },
  } },
  { v = "5.0.0-beta547", lines = {
    { "f", "Combat text: this client sends no chat messages for your damage (the check showed 0 seen), so your numbers now come from the combat log itself, only events caused by you (never party or pet): exact amount, spell, school, crits, melee and DoT ticks." },
  } },
  { v = "5.0.0-beta546", lines = {
    { "c", "Combat check now also shows the damage-number counters (how many of your own combat messages were seen and read, and the last one)." },
  } },
  { v = "5.0.0-beta545", lines = {
    { "f", "Combat text: damage-over-time ticks (\"Your Bane of Agony damaged X 22 Shadow.\") are read too, and once your own combat messages arrive the guess from your target's hits is never used again, so party and pet hits cannot show. Combat check now says how many of your messages were seen and read." },
  } },
  { v = "5.0.0-beta544", lines = {
    { "f", "Combat text: the game words your spell damage as \"Your Shoot hit Dark Iron Dwarf 46 Fire.\"; Mentor now reads that wording too, so the numbers are exactly yours (no party or pet hits) and crits show." },
  } },
  { v = "5.0.0-beta543", lines = {
    { "f", "Combat text: your damage numbers came back. In a group the numbers were switched off when your own combat messages did not arrive; now the old way (your last cast matched to the hit on your target) is used whenever your own messages have not shown a number in the last 20 seconds." },
  } },
  { v = "5.0.0-beta542", lines = {
    { "n", "Mail: a saved list. After you mail an item to one of your characters, Mail remembers the item and the character. When the Send tab opens, those items from your bags (extra bags too) go into the send slots for that character; more than 12 wait for more letters. Nothing is sent for you. Open it with the Saved list button on the Send tab or /am5 mailsaved; the Add item tab lets you pick an item from your bags and then a character. Settings: Mail, Saved tab (own on/off per line)." },
    { "f", "Combat: Killed you counts that were doubled by the old build show 1 again." },
  } },
  { v = "5.0.0-beta541", lines = {
    { "f", "Combat text: the damage you do now comes from your own combat messages (exact number, spell name, crit, school; DoT ticks and melee too). Before, every hit on your target counted, so in a group your party's and pet's hits showed up as your Shoot with numbers that did not match your log. The old guess is used only when you are solo and your messages never arrive. Damage taken and healing are unchanged." },
  } },
  { v = "5.0.0-beta540", lines = {
    { "f", "A death was counted twice (Has killed you 2 times after one kill): the game can send the death event twice, so a second one within 5 seconds is now ignored. Counts already saved stay as they are (clear them in the Combat window list if you want)." },
    { "c", "Enemy card says First time seen instead of First time you see them." },
  } },
  { v = "5.0.0-beta539", lines = {
    { "c", "Loot roll window: the roll number now sits first on each line (a dash when the game did not give it), and the winner has a crown, a gold name and WON." },
  } },
  { v = "5.0.0-beta538", lines = {
    { "f", "Delete suggestions never offer the Hearthstone, Soul Shards, ammo, reagents or keys." },
  } },
  { v = "5.0.0-beta537", lines = {
    { "n", "Enemy history: Mentor writes down each enemy player you meet and how many times; the Enemy card gets a line (First time you see them / Seen 3 times before). The Combat window has a new Seen tab with the whole list. Switch: Settings > Combat > Enemy alerts > Track who I have seen." },
    { "n", "The Nemesis, Enemy and Recap cards have a History button that opens the Combat window on the matching tab (Killed you, Seen, Fights)." },
  } },
  { v = "5.0.0-beta536", lines = {
    { "n", "Enemy alerts: a sound (and the Enemy card, saying it is targeting you) when an enemy player targets you. Settings > Combat > Enemy alerts > Alert: Alert when a player targets me, Targeted sound, Card when targeted. It only checks while an enemy player is on a nameplate." },
  } },
  { v = "5.0.0-beta535", lines = {
    { "f", "Delete suggestions (Loot window when bags are full, and the Supplies cheapest list) never offer fishing poles or profession tools, and when you have a profession they also skip trade goods and recipes." },
  } },
  { v = "5.0.0-beta534", lines = {
    { "c", "Enemy card: the name is in its class colour with the class icon, level and class beside it, and the second line shows the side (Horde / Alliance, with its banner) instead of two sentences of text." },
  } },
  { v = "5.0.0-beta533", lines = {
    { "c", "Loot window: each Left behind item now shows its vendor price and its Auction House price (when one is known) next to why it was left, so you can tell what is worth making room for." },
  } },
  { v = "5.0.0-beta532", lines = {
    { "f", "Party arrows window: size did nothing unless the group was bigger than 3 (Smallest size only limited the shrinking). There is now a Window size (%) slider (50 to 200) that scales the arrows, names and spacing for any group size; the shrink for big groups works on top of it, and Smallest size is its floor." },
  } },
  { v = "5.0.0-beta531", lines = {
    { "f", "Fishing panel: no longer tries to show or resize itself during combat (the game blocked it and the bug report listed it twice); it updates when combat ends." },
  } },
  { v = "5.0.0-beta530", lines = {
    { "f", "Fishing panel: the All combined total and the all-sessions line no longer print over each other (the all-sessions line is now under it, beside New session); the window is wider so item names are not cut off." },
  } },
  { v = "5.0.0-beta529", lines = {
    { "f", "Fishing: the Interact key could not reel in the bobber because it floats farther than the game's normal Interact distance. While a fishing pole is equipped Mentor now raises that reach (SoftTargetInteractRange to 40) and puts your own value back when the pole comes off. The Fishing check now also shows the Interact setting, the reach and the auto-loot setting." },
  } },
  { v = "5.0.0-beta528", lines = {
    { "n", "My class (Warlock): a Demons tab lists every demon (Imp, Voidwalker, Succubus, Felhunter, Felguard) with its icon, whether you have it, the level or quest that unlocks it, what it does and the situation to use it in, plus a pick for right now (solo or in a group). Hunter pets are not covered yet." },
  } },
  { v = "5.0.0-beta527", lines = {
    { "f", "Profession window: MAKE NOW (and the other tags) showed twice, once by the recipe list and again beside the big recipe title on the right; they now show once, by the list." },
    { "c", "Profession card: a recipe you do not know yet gets a LEARN line (the trainer for your skill with zone, or where its pattern/formula is sold), and each reagent you lack is one line with its price and the nearest vendor with zone (or how it is usually found). Both follow the Source line setting." },
  } },
  { v = "5.0.0-beta526", lines = {
    { "c", "Ignored items now get their own amber tint (IG) in the bag while Disenchant waits, instead of the red used for items that can not be disenchanted. The Disenchant window shrinks to fit when you open its Ignored list." },
  } },
  { v = "5.0.0-beta525", lines = {
    { "c", "Disenchant window: each row starts with a verdict (Keep, Disenchant, Sell AH or Vendor), then Upgrade / Usable / Can't use, the best stat, the mats value and the AH price. The tooltip gives the reason. Window is wider." },
  } },
  { v = "5.0.0-beta524", lines = {
    { "c", "Disenchant window: hovering a row shows the real item tooltip (stats and Mentor lines) with the Auction House price and best stat added underneath; each row says Upgrade / Usable / Later / Can't use / Not for you, the best stat word, and the AH price (or the vendor price when no AH price is known). Window is wider." },
  } },
  { v = "5.0.0-beta523", lines = {
    { "c", "Disenchant window: each row now shows an Upgrade percent when the item beats what you wear (New for an empty slot), one word for its best stat for your class, and the Auction House price when it is worth more than the vendor price. The window is wider to fit; the tooltip repeats it." },
  } },
  { v = "5.0.0-beta522", lines = {
    { "c", "Rotation Lab looks: the long text under the pictures (Details) is now closed behind a Show details button on every tab (Copy this page still copies all of it); the name column is wider so test names are not cut off (Noise check instead of Noise check (nothi...); the Session steps no longer run into their tags, which now sit under the step; Coverage, Audit and How sure cards have icons (green tick, red cross, spell icons)." },
  } },
  { v = "5.0.0-beta521", lines = {
    { "c", "Planner: fixed the error that stopped the window from opening (the bug report showed it)." },
  } },
  { v = "5.0.0-beta520", lines = {
    { "c", "Planner: there is now a Planner button under the profession tiles on the Professions page (next to Craftable now, Disenchant advice and Fishing); it opens the planner window." },
  } },
  { v = "5.0.0-beta519", lines = {
    { "n", "New: Planner (Professions > Planner). From your skill to the next trainer step in one list: how many of each craft and what its materials cost, a shopping list of what you still lack with the price (vendor price, or your own Auction House scan; unknown prices are shown as unknown, never guessed) and a total against your gold. Click a material for an arrow to the nearest vendor that sells it. Next switches profession. Crafts, Shopping and Total each have their own switch. Advice only: it never buys or crafts." },
  } },
  { v = "5.0.0-beta518", lines = {
    { "c", "Disenchant window: left and right clicks on the items did nothing (only Alt-click worked). The rows now accept clicks the way the game's own action buttons do (on press or on release, whichever your game is set to)." },
  } },
  { v = "5.0.0-beta517", lines = {
    { "c", "Found why Disenchant never opened from the action bar: Mentor did not see your Enchanting (Disenchant advice said Not for your character). Professions are now also read from the game's profession list, and knowing the Disenchant spell counts as an enchanter. This also fixes every other feature that looks for your professions. After the restart, Disenchant check should say enchanter: true; send it again if not." },
  } },
  { v = "5.0.0-beta516", lines = {
    { "c", "Disenchant window: opening it from the action bar button (or the spellbook or a macro) is now caught straight from the press, and no longer depends on the character being recognised as an enchanter at login. If it still does not open, run Disenchant advice > Disenchant check and send me the text." },
  } },
  { v = "5.0.0-beta515", lines = {
    { "c", "Disenchant window: right-click an item now gets the Disenchant spell ready, and a left-click on an item disenchants it (a left-click alone also works). New ignore list: Alt-click an item to hide it from the window, the tooltip advice and the vendor card; the Ignored button at the bottom shows the list and a click on an entry puts it back." },
  } },
  { v = "5.0.0-beta514", lines = {
    { "c", "Disenchant window: pressing Disenchant on the action bar now opens it. The press is now found by the spell id, by the spell name, and as any spell that is waiting for an item." },
  } },
  { v = "5.0.0-beta513", lines = {
    { "n", "New: Disenchant window. Press the Disenchant spell (or use Disenchant advice > Disenchant window) and a window opens with every item in your bags that can be disenchanted, the ones worth more as mats first with what the mats and the sale are worth. Left-click an item to disenchant it, right-click to use it (equip or open). It stays open until you close it and follows your bags. The rows are secure buttons, so the list changes only out of combat. Setting: Disenchant advice > Window." },
  } },
  { v = "5.0.0-beta512", lines = {
    { "n", "Loot window: when your bags are full it offers the cheapest item in your bags (name and what a vendor pays). Click it once, then again within 5 seconds, to delete it and make room. Quest items, rare or better items and gear upgrades are never offered." },
  } },
  { v = "5.0.0-beta511", lines = {
    { "c", "Loot window: when your bags are full (or the game refused an item) the window shows a red Inventory full line above the items and the title says bags full. Clicking an item the game refused stays in the list instead of looking looted." },
  } },
  { v = "5.0.0-beta510", lines = {
    { "n", "Supplies card: when bag space is low it now shows how many grey junk items you carry and what a vendor pays for them, and the four cheapest things to get rid of (name, count, value). Quest items, rare or better items and gear upgrades are left out. Hover a line for the details." },
  } },
  { v = "5.0.0-beta509", lines = {
    { "c", "Talents: Learn my talents by itself did nothing when you switched it on in Settings during the session (only after a restart); it now starts right away, and says so in chat when there is a point to spend but no next talent in your build. If it still does not learn, run Talents check from the Talents page and send me the text." },
  } },
  { v = "5.0.0-beta508", lines = {
    { "c", "Level card: the level is in the title. Gear shows each upgrade in your bags by name with the percent better and the stats that make the difference (hover for the full sentence). Hover the Trainer line to see the name, rank and price of every spell you can train." },
  } },
  { v = "5.0.0-beta507", lines = {
    { "c", "Loot window: the Left behind section only shows when something was left behind, in a warning colour. While the mouse is on the window or its cogwheel menu is open it stays, the bar stops and the countdown starts over when you move away." },
  } },
  { v = "5.0.0-beta507", lines = {
    { "c", "Loot window: it stays open (the countdown shows paused) while the mouse is over it or its cogwheel options are open, and closes a moment after you let go." },
  } },
  { v = "5.0.0-beta506", lines = {
    { "c", "Loot window: the width now fits the longest row on it (item name plus its price or verdict) and follows as rows change; Auto-fit in the window options turns it off." },
  } },
  { v = "5.0.0-beta505", lines = {
    { "c", "Loot window: narrower (310 wide) and shorter, with less empty space above and below the rows and above the Clear button." },
  } },
  { v = "5.0.0-beta504", lines = {
    { "c", "Loot window: it now grows and shrinks to fit exactly what is on it (no empty gap above the Clear button), with tighter row spacing. The countdown bar in the title bar now runs smoothly every frame instead of jumping once a second; the timer only exists while the window waits to close." },
  } },
  { v = "5.0.0-beta503", lines = {
    { "n", "New: Level up card (My character > Level up). When you gain a level a card says what is new for you now: spells to train and their cost against your gold, the next new spell, talent points (with the next pick in your build), upgrades waiting in your bags, dungeons that open at this level and professions ready for their next rank. Each line type has its own switch; it goes away by itself after a quarter of an hour. Nothing runs between levels: the module loads at the first level-up. Needs the trainer notebook (visit your class trainer once) for the spell lines." },
  } },
  { v = "5.0.0-beta502", lines = {
    { "n", "New: Sell where (Gear > Sell where). A tooltip line on any item that says where it is worth more: keep it for another character, disenchant it (Enchanters), the Auction House (when it pays clearly more than the vendor after its cut) or the vendor. It uses the vendor price, an Auction House price from Auctionator, TSM or Mentor's own scan, and your other characters' gear. With no Auction House price it says so instead of guessing. Each verdict has its own switch. Advice only: it never sells or lists anything." },
  } },
  { v = "5.0.0-beta501", lines = {
    { "n", "New: Alts overview (My character > Alts overview). One row per character you have played with Mentor: level, zone, XP, rested, gold, professions, mail and when you last played it, in class colours. Each line type has its own switch; hover a row for everything. Rested % for characters you are not playing is an estimate (marked ~). A character shows up after you have logged in on it once with this build." },
    { "c", "Under the hood: the plain-language feature lists moved out of the always-loaded core into the UI folder (core is about 16 KB smaller at login). Nothing changes on screen." },
  } },
  { v = "5.0.0-beta500", lines = {
    { "n", "New stand-alone addon, Azeroth Mentor Bugs (folder !AzerothMentorBugs, /ambug). It loads before everything else and needs nothing from Azeroth Mentor, so if Azeroth Mentor breaks, even while it is starting, you can still open it and copy the report. It writes down every Lua error (with the addon it came from, how often, a short stack), says when an Azeroth Mentor folder did not load and why, and shows a red AM bug button at the top of the screen when Mentor itself errors. Mentor only / Show all, Select all to copy, Clear, Test. Keeps the last run's errors for reading. It does nothing between errors. New folder: restart the game fully once." },
  } },
  { v = "5.0.0-beta499", lines = {
    { "f", "Feature pages: the cards are laid out for the width the scroll area really has (and leave the scroll bar its own strip), so the right-hand column is no longer cut off at the edge (NextPress Rotation and Mana, Cursor tooltip Where)." },
    { "c", "The second card of a feature's settings is called Looks (and More when it is split), not Group: sizes and looks." },
  } },
  { v = "5.0.0-beta498", lines = {
    { "f", "Settings cards: a switch name too long for half a row now takes the whole row, and wraps to two lines when even that is too short, instead of ending in ... (the full name is still in the tooltip)." },
    { "f", "Choices with icons or longer names (the colour rows on Nameplates) are measured properly and lay out two or three per line, so no button reads G... or Ye...." },
    { "c", "Detect row on a feature card reads Detect (one word); the addons it looks for are in the tooltip. A long list of looks is split into two cards so the columns fill evenly." },
  } },
  { v = "5.0.0-beta497", lines = {
    { "f", "Moving the core window jerked and jumped back: a refresh that arrived while you held the title bar re-applied the window's scale and height. Nothing re-lays the window out while it is being dragged now." },
  } },
  { v = "5.0.0-beta496", lines = {
    { "f", "Feature pages: the Detect switch no longer runs over the Open test marks button (every header button is measured at full width before the row is laid out)." },
    { "c", "Live preview: pages whose picture does not change with any of their settings (Vendor plans, Alerts, Trainer, Fishing, Gear and about 30 more) no longer show a preview card. The Preview button still opens the window. Pages whose settings change the picture keep it." },
  } },
  { v = "5.0.0-beta495", lines = {
    { "n", "Me page: a Character card under the tiles with your name and level, race and class, faction, guild, zone (and resting), hearthstone, experience (and rested), money, worn item level, professions with skill, and how many other characters Mentor has saved. It is read from the game when the page opens; nothing runs otherwise. Test: Me." },
  } },
  { v = "5.0.0-beta494", lines = {
    { "f", "Scrolling over a section locked and bounced to the top: the mouse wheel over a slider changed the slider, and every change put the page back at the top. A plain wheel now scrolls the page (Shift + wheel steps a slider), and a change keeps your place on the page. Test: Settings > Nameplates, wheel over the sliders, flip a switch halfway down." },
    { "f", "Choices that did not fit side by side (Game's / At the cursor / Right of ..., icons, places) are two per line, or one per line, so no name is cut off. Test: Settings > Tooltips and Nameplates." },
    { "f", "Settings > Cards: Size and Opacity read on one line between their - and + buttons (they wrapped over the buttons)." },
  } },
  { v = "5.0.0-beta493", lines = {
    { "n", "Main window: the height pull bar is back, in the bottom right corner. Drag up or down for a taller or shorter window, double-click for the normal height. It is remembered. Test: drag the corner, switch pages, close and reopen." },
    { "f", "Cut-off text: a switch label or feature title that is too long for its room now gets a smaller font (down to 9) before it is cut off. The full text is in the tooltip. Test: Settings > Professions, Automation." },
    { "c", "Automation no longer shows a live preview: it only repeated its own switches. Professions shows the craft side panel (it changes with Windows and Overlays), Cards shows a sample card at the first card's size and opacity." },
  } },
  { v = "5.0.0-beta492", lines = {
    { "f", "Home > Next steps: the zone line (You're in Wetlands, levels 22-30) opens Learn guides, Leveling, Where to quest, which has the zone's advice, instead of just the World page. Test: Home, click the zone step." },
  } },
  { v = "5.0.0-beta491", lines = {
    { "f", "Live preview in Settings showed stray text (A, B..., a green ..., a 6): preview lines are reused and kept the narrow width an earlier preview had given them. Every line now resets its width. Test: Settings > Looks and dock, Cards, Tooltips." },
    { "c", "Settings > Cards: the cards now fill two columns (they all went into the left one). A section with a single feature (Nameplates, Combat text) takes the whole width and shows every group at once, side by side, instead of hiding Scroll, Look and Where behind tab buttons. Test: Settings > Combat text, Nameplates." },
  } },
  { v = "5.0.0-beta490", lines = {
    { "f", "Card buttons: Open Profession was still cut off. The button was sized from a label that had already shrunk to fit the old 80 px width; it is now measured at full size first, so the button is as wide as its label. Test: the Tailoring card." },
  } },
  { v = "5.0.0-beta489", lines = {
    { "n", "Item tooltips now name your other characters that gain from an item: upgrade line for alts (all slots, weapons too, compared with what each alt wears, by their own class weights) and a can-use line on food, drink, potions and bandages. Each alt needs one login on this version so its worn gear is saved. Test: hover a bag or bank item on a character that has alts; Settings > Items and bags > Alts has both switches." },
    { "n", "Profession use line: a material your professions use now says which recipe it is for, whether it still gives skill-ups, and how many you carry (Cooking, and the other professions you have). Switch: Settings > Professions > Overlays. Test: hover Raw Longjaw Mud Snapper as a cook." },
    { "c", "Pet food lines show only to hunters, or to a character with a hunter alt (then one short line naming the hunter). The Not a hunter line is gone." },
    { "c", "Windows: the ... button is the same cog as the dock now. Card buttons are taller with a bigger label and no little icon, and wide enough that Open Profession is no longer cut off." },
    { "f", "Rotation lab: the on and off fights are kept level (when counted fights differ by 2 or more the next goes to the short side), a test that cannot be decided shows as skipped instead of collecting 0+0 of 8+8, the collecting line no longer says 13 of 8, FAILED CASTS ignores presses the game refused (not ready, still casting) and only counts casts that started and then failed, and a caster's wand damage is labelled your wand." },
  } },
  { v = "5.0.0-beta488", lines = {
    { "c", "Dev tools: the tools are combined tiles now: Reports (guide, dev, bug, copy), Tests (windows, modules, items), Windows (move, layout), Defaults (defaults, looks, icons) and Logs (speed, state, lab), next to the Debug mode and Dev buttons switches. A tile opens a page with a tile for each tool and a Back button. Searching still finds every single tool. Test: Dev tools, click Reports, then Back." },
  } },
  { v = "5.0.0-beta487", lines = {
    { "c", "Tip card now reads like the feature tiles: the feature's short name and a one-word label (Improve, Review), buttons Open and Later, and the sentence about it is in the tooltip. Test: Dev tools > show a tip, then hover the card." },
  } },
  { v = "5.0.0-beta486", lines = {
    { "f", "Boosts card: each line is one word now (Armor kit, Weapon, Lure, Eat, Drink, Camp ...) next to the item icon; what to do and why is in the tooltip (hover the icon or Use). It still showed 'Armor kit: use Medium Armor Kit'. Test: hover the Armor kit line on the Boosts card." },
  } },
  { v = "5.0.0-beta485", lines = {
    { "c", "One word everywhere (rule): card titles are one word now: Ready, Boosts, Mail, Loot, Recap, Pet, Care, Shopping, Vendors, Alts and so on, with the long explanation in the tooltip. Boosts rows are one short line; why it helps is in the Use button tooltip. The release now fails on a card title of more than one word. Test: open the dock cards and read the titles." },
    { "n", "A rule file for Grok (GROK_RULES.md, in the core folder) with the short rule list. It is for the beta only: delete it before a public release (the release refuses PUBLIC=1 while it exists)." },
  } },
  { v = "5.0.0-beta484", lines = {
    { "n", "Combined tiles: related features share one tile with several one-word labels, and the tile opens a page with a tile for each part (and a Back button). Now: Shopping & Prices and Bags & Items, Drops (Gear), Fight review (Combat: recap, stats, improve, coach), Reminders (Tools). The switch on a combined tile turns all its parts on or off. Test: open Gear, click Shopping & Prices, then Back." },
    { "c", "Rule: every feature tile has a short name and one-word labels, with the description in the tooltip. It is written into the rule book and the release checks that every feature has its tile name and label." },
  } },
  { v = "5.0.0-beta483", lines = {
    { "n", "Feature tiles are one look now: a short name and a one-word label under it (Tooltips, Looks, Alerts, Log, Card ...), in the area colour, so nothing is cut off and you know what it is at a glance. The full description is in the tooltip. Test: open Tools, Combat and Gear and read the tiles." },
    { "f", "Home: the tile names and their lines no longer draw over each other (the feature-tile text box leaked onto the Home tiles). Next steps: the Dungeon you can run line opens the Dungeon journal on that dungeon (it opened Learn). Test: Home, click the dungeon step." },
    { "c", "Settings > Cards: each card has its title on its own line, Snooze and On under it, then Size and Opacity in small text, so titles are not cut off. Test: Settings > Cards." },
    { "c", "Dev tools: the tools are in groups, each with its own colour and icon and starting on a new row: switches, reports, tests, windows, defaults, logs and state. Camping and Legacy has an icon. Test: open Dev tools." },
  } },
  { v = "5.0.0-beta482", lines = {
    { "c", "Settings (from your screenshot and the mock-up): no tile behind each feature any more, each is a heading with a thick rule in its colour and its settings flat under it, with more room between columns (closer to the 1B mock-up). The Search settings box is gone because the search at the top of the window already finds any page, setting or item; the All / Changed / Off filters and Reset stay. The Live preview is centred in its card. Test: open Settings > Professions and Tooltips." },
  } },
  { v = "5.0.0-beta481", lines = {
    { "f", "Feature tiles (Combat, World, Gear ...): the description now gets the whole tile width under the name and can use two lines, with the small switch beside the name instead of beside the text, so far less is cut off. Tiles are a little taller. Test: open Combat and Gear and read the tile descriptions." },
    { "f", "Settings (from your screenshot: packed too tight, parts cut off at the right, too wide for a window that can be taller): the Live preview now sits on top and the settings use the whole width in two columns below it (the side-by-side layout is only used when the window is wide and short). The panels fit inside the scroll area with room for the scroll bar, so their toggles and Page buttons are no longer cut off. Row, slider, choice and panel spacing is back to a comfortable size (still tighter than before beta480). The Features list under the preview is gone with the side layout. Test: open Settings > Automation and Tooltips and check nothing is cut off and the rows have room." },
  } },
  { v = "5.0.0-beta480", lines = {
    { "c", "Toggles are much smaller everywhere (setting rows, feature panels, feature tiles, the Enabled switches on feature pages), so the names beside them show more text. Settings is tighter: shorter rows, sliders, choices, panel headings and gaps, so more settings fit without scrolling. Test: open Settings > Tooltips and Combat, and check the toggles are small and the names are not cut off." },
    { "n", "Settings: under the Live preview there is now a Features list for the section (name and a tiny on/off switch for each). Click a name to jump to that feature's settings (it opens if folded); Open all / Fold all sit under the list. Test: Settings > Tooltips, click Pet care in the list and the page scrolls to it." },
  } },
  { v = "5.0.0-beta479", lines = {
    { "c", "Checks: the Ready? bar is on by default now and the Before you go card stays in the dock even when everything is fine (it says so), so neither waits for Check now. Switch them off in Checks settings (Show the Ready? bar, Card). Test: reload into the game and look for the bar and the dock icon." },
  } },
  { v = "5.0.0-beta478", lines = {
    { "c", "Feature tiles (Combat, World, Gear and the other area pages): the On / Off word is a small toggle switch now (accent colour on, grey off). Click it to switch the feature without opening it; click the tile to open the feature. The feature name and text get the room the word used to take. Other addon and Soon keep their words. Test: open Gear and click a toggle." },
  } },
  { v = "5.0.0-beta477", lines = {
    { "f", "Warlock checks: the Healthstone and Firestone or Spellstone lines did not show because those spells are named by rank (Create Healthstone (Lesser) and so on) and Mentor looked for the plain name. Every rank name is checked now. Test: a Warlock with no Healthstone gets a No Healthstone line on the Before you go card." },
    { "n", "Before you go card: each line has an icon, softer coloured text (red, yellow or green by how urgent) and a tooltip saying what the line checks and how to fix it. Test: hover a line on the card." },
  } },
  { v = "5.0.0-beta476", lines = {
    { "f", "Warlock checks (Healthstone, Firestone or Spellstone, Soul shards) and the pet and Call Pet lines never showed once you knew a higher spell rank, because they looked for the rank 1 spell. They look for the spell by name now, so any rank counts. Test: play a Warlock without a Healthstone and look at the Before you go card (it shows problems only; turn on Show all lines to see the good ones too)." },
  } },
  { v = "5.0.0-beta475", lines = {
    { "c", "Dock: the Fight recap icon has no count number. Dock tooltips: the grey Click / Right-click line at the bottom is fine print now (small type) with a thin gap above it. Test: hover any dock icon." },
    { "n", "Boosts card: every item row has a Use button at its right end (clicking the icon works too; out of combat only). Test: open the Boosts card with an armor kit or potion and click Use." },
  } },
  { v = "5.0.0-beta474", lines = {
    { "f", "Rotation Lab, casters: the Audit no longer counts the normal pause of a caster as lost damage. For Mage, Warlock and Priest the first 1.2 seconds between casts (waiting for damage-over-time ticks, mana and the cast bar) is not counted, and the idle figure on each fight uses the same allowance. Test: Lab report > Audit after a few caster fights; the Standing still number should be much smaller." },
    { "f", "Rotation Lab self-check: the wand (Shoot) is no longer compared with the icon or counted as a failed cast, and a caster needs 8 failures of a spell before it is flagged (pressing early while a cast finishes is normal for casters)." },
    { "c", "Rotation Lab session bars show 8+ of 8 instead of 11 of 8 once a side is full." },
  } },
  { v = "5.0.0-beta473", lines = {
    { "n", "Loot window: a bar under the title bar shrinks as the window runs down to closing (green, then orange near the end). Test: loot something and watch the bar." },
    { "c", "Professions: each profession tile has a Find trainer button (replaces the right-click). It leads to the nearest trainer of that profession; hover it to see the others in the zone." },
    { "n", "Boosts card: click an item's icon to use it (out of combat). Test: open the Boosts card with a potion or oil and click its icon." },
    { "c", "Places window: the chosen chip is highlighted, the icon no longer sits on the label, the header wraps inside the window and each line has a themed row. Module page header buttons are as wide as their words." },
  } },
  { v = "5.0.0-beta472", lines = {
    { "n", "Warlock checks: a Healthstone line (do you carry one) and a Firestone or Spellstone line (is one on your weapon, or is there one in your bags). Each has its own switch in the Ready bar settings. Test: play a Warlock and open the Ready bar." },
    { "f", "Places: profession trainers were missing from the list. They show now under the Professions chip, with the profession named on each line. First Aid, Cooking and Fishing trainers are always listed. Test: Places > Professions in a capital city." },
    { "n", "Home Places card: click a line to be led there (the arrow). Professions page: right-click a profession tile to be led to its nearest trainer." },
    { "n", "Demon trainer list: folded demon dividers are remembered (option: Remember which demon dividers are folded) and the demon you have out comes first, marked (out), and opens when you bring it out. Test: open What's training at the demon trainer with a demon out." },
    { "c", "Module page header: a long Detect name is shortened so it never runs over the Auto / Off buttons." },
  } },
  { v = "5.0.0-beta471", lines = {
    { "f", "Pet card: when you summon your pet or demon the No pet out card and its dock icon go away at once (the icon used to stay). Test: summon your pet and look at the dock." },
    { "n", "Item tooltips: a quest item says Mentor: starts a quest, quest started, or quest ready to turn in, with the quest name. Test: hover Merrick's Bow or any quest item in your bags." },
    { "f", "Boosts: plain food and drink (restore health or mana while seated) are no longer listed; they are not boosts. Armor kits, oils, tonics and other consumables that give a timed boost are listed under Other boosts. Test: carry an oil or a kit and open the Boosts card." },
    { "c", "Dock icons: no count number on the PvP, Rotation Lab, Supplies and Last loot icons. The Supplies icon turns red when something is at none." },
    { "n", "Last loot card: each item shows one word after the name (Upgrade, Junk, 6 slot, Quest...) and the name keeps its quality colour." },
    { "n", "Loot window: a countdown in the title bar (closes in 8s; paused while the mouse is on the window). Test: loot something and watch the title bar." },
  } },
  { v = "5.0.0-beta470", lines = {
    { "c", "Demon tab: the Pet filter button is gone (it sat over the search box). Each section now has one divider per demon (Imp, Voidwalker, Succubus, Felhunter, Felguard); click a divider to fold or open it. Test: Demon tab, click Imp." },
  } },
  { v = "5.0.0-beta469", lines = {
    { "c", "What's training no longer writes to chat (Click again to buy..., Open the demon trainer first): the message shows on the summary line at the bottom of the window for a few seconds." },
  } },
  { v = "5.0.0-beta468", lines = {
    { "f", "Demon trainer list showed every Grimoire as Free with a ? icon: the game had not loaded the prices and icons when Mentor read them. They are read from the merchant info and the item link, kept from your last visit, and read again up to five times while the game loads them. A price still unknown shows ... instead of Free." },
    { "n", "What's training, Demon tab: a Pet filter button (All, Imp, Voidwalker, Succubus, Felhunter, Felguard). Test: Demon tab > Pet." },
  } },
  { v = "5.0.0-beta467", lines = {
    { "f", "Demon trainer read nothing (Demon notebook 0 with the merchant open): the Grimoire name is read from the item link when the merchant list gives none yet, and Trainer check at the demon trainer now reads the list itself, fills the notebook and opens the Demon tab, and prints the first slots as the game gives them. Test: at the demon trainer run Dev tools > Trainer check." },
    { "n", "Dev tools page: a search box next to Columns / Height. It filters the group tiles and also finds single debug tools inside the groups (type pump, trainer, memory...). Only on the Dev / Debug page. Test: Dev tools > type trainer." },
    { "n", "New Dev group Module checks (Trainer check, Supplies report, Bag check). Trainer check is there now: run it with the class trainer or the demon trainer open and send me the text." },
  } },
  { v = "5.0.0-beta466", lines = {
    { "n", "What's training: a Train all button (bottom right). It trains every spell under Available now that you can pay for, one after another; press twice, the first press shows the cost. Works at the class trainer and the demon trainer. Test: at the trainer press Train all twice." },
    { "n", "Trainer > Window > Replace the trainer window: while What's training is open at a trainer or demon trainer, the game's own window is hidden (it stays open underneath, so training and buying work); it comes back when you close What's training. Off by default." },
    { "f", "Demon trainer: What's training and the card now retry the Grimoire read up to four times (the merchant list is sometimes empty for the first moment). Trainer check also prints a Demon notebook line. If it still does not open at the demon trainer, run Trainer check at the demon trainer and send it." },
  } },
  { v = "5.0.0-beta465", lines = {
    { "f", "Windows under another window no longer show through it: the order numbers on the class trainer window (#1, #2 $) were drawn above every window; they now sit in the trainer window's own layer, so a Mentor window in front covers them. Test: open the class trainer and drag the Trainer card over it." },
    { "f", "Dragging a stacked card (Trainer, Supplies and the like) no longer snaps back while you hold it or sticks to the mouse: the stack was re-anchoring itself mid-drag. Test: drag a card by its title while a vendor or trainer window is open." },
    { "f", "The Trainer card and What's training said 14 learnable; the notebook kept ghost entries from older builds (the same spell under another key) and counted spells the trainer marks unavailable. Each visit now rewrites the notebook from the trainer's own list, and a spell the trainer marks unavailable (missing earlier rank) is not counted as ready. Test: open the class trainer: the count matches the rows the trainer shows." },
    { "n", "Trainer: What's training opens when you talk to your class trainer (Trainer > Window > Open it, now on by default), and the Trainer card stays in the dock then. The card also lists the spells you can learn with their price." },
    { "n", "What's training: click a spell in Available now twice to train it (first click says what it costs). Works at the class trainer and at the demon trainer." },
    { "n", "Demon trainer (Warlock): at the demon trainer (a merchant selling Grimoires) Mentor writes down the Grimoires and opens What's training on its Demon tab, plus a Demon trainer card: learn now with prices, known, not available yet. The Unavail button hides what you cannot learn yet; known spells sit under Learned. Test: visit the demon trainer; Class / Demon button switches the list." },
  } },
  { v = "5.0.0-beta464", lines = {
    { "n", "Dev tools > Dev buttons: hides the Dev and Debug buttons that sit on each page and window (Set default, Open test marks, the Set default buttons in the ... popup, the did-it-work questions) while Dev mode stays on and the Dev tools menu stays. Click again to show them. Test: Dev tools > Dev buttons, then open Settings > any module." },
  } },
  { v = "5.0.0-beta463", lines = {
    { "f", "Icon defaults: a line glyph you pick now shows on Home and the menu in either icon style (it only showed in the line style, so picking one while on game icons changed nothing). The line picker lists only the 24 glyphs that exist, so the grid no longer runs out of the window. Test: Icon defaults > Tile: Keybinds > Line icons > pick one; the Home tile changes at once." },
  } },
  { v = "5.0.0-beta462", lines = {
    { "n", "Dev tools page size: Columns (1 to 4) and Height - / + buttons at the top of the Dev tools page set how many tiles per row and how tall they are, so the page can be made as small as you like. Saved. Test: Dev tools > Columns, Height." },
  } },
  { v = "5.0.0-beta461", lines = {
    { "f", "Supplies stays docked: it was forced open again at every vendor, inn and rest. Close it once (x) and it stays in the dock until you click its icon. Test: close Supplies, talk to a vendor, it should stay in the dock." },
    { "n", "Tidy text: long text anywhere in Mentor pages and settings is laid out as a page (heading in the accent colour, numbered steps, Label: value with the label dimmed, bullets, long lines split at the sentence). Look > Tidy On/Off turns it off. Test: Look > Tidy: Off, open a page with a long note, then On again." },
    { "n", "Tidy tooltips: every Mentor tooltip (dock, tiles, buttons, cards) has the title in the accent colour, the hints (Click:, Right-click:) as their own dim lines with the key word in the accent colour, and long lines split at the sentence. Item, unit and spell tooltips are never touched. Test: hover a dock icon." },
    { "c", "The report window (Copy report, Export, To do) opens as a readable page. Copy text switches to the plain box, selected for Ctrl+C; Read goes back." },
  } },
  { v = "5.0.0-beta460", lines = {
    { "f", "Rotation Lab: Start fresh switched the lab off for good (it stopped the test and set the lab to off, so Lab is off showed in the report and nothing was recorded). It now keeps the lab running and starts it again from zero. If your lab is off now: press Start the lab once. Test: Lab > Options > Start fresh twice, then the top line should still say Lab running." },
    { "f", "Rotation Lab, Spells tab: the spellbook list was printed twice. Once now." },
    { "c", "Rotation Lab and recording messages no longer send you to 4.6 commands (/mn nptest, /mn newspells) or Settings > Debug; they point to the Rotation Lab window (Start the lab, Record fights, Options)." },
  } },
  { v = "5.0.0-beta459", lines = {
    { "n", "Rotation Lab, Options tab: Start fresh. Press it twice: everything the lab learned for this character (fights, tallies, facts, finished tests, rules, timeline, rule audit) moves into one backup and the lab starts over with the current logic. Your options stay. Undo (top right of the Options tab) puts the backup back. Test: Lab > Options > Start fresh twice, then Status should show 0 fights; Undo brings them back." },
    { "n", "Taller windows: the Rotation Lab and every list window (Statistics, Coach, Dungeon journal, Look defaults and the like) have a grip in the bottom-right corner. Drag it up or down to see more rows or text at once; double-click it for the normal height. Saved per window. Test: drag the corner of the Lab window." },
    { "c", "Rotation Lab pages read like pages, not a wall of text: headings in the accent colour with space above, numbered steps with the number highlighted and the [tag] at the end in blue-green, Label: value lines with the label dimmed, bullets. Copy this page still copies the plain text." },
  } },
  { v = "5.0.0-beta458", lines = {
    { "n", "Dev mode, Look defaults (Dev tools tab): give any page, the Hello card or any single tile its own colour (class colour, pink, teal and so on). A tile's own colour wins over its page. The Hello card now defaults to your class colour on a new install. Test: Dev tools > Look defaults > Hello card > Class colour, then look at Home." },
    { "n", "Dev mode, Icon defaults (Dev tools tab): change any icon on any page, as a line glyph and / or a game icon (pick from the list or type a name, path or file id). Right-click a row to put the default back. Defaults > Look carries both changes into the shipped defaults." },
    { "c", "Settings > Automation previews are live now: Do by itself shows every automatic action with its real On/Off, and Quality of life shows what each switch does for you now (junk count and value in your bags, repair, invites, quests)." },
    { "f", "Bag review: the reason text wrapped over the rows below it. Now one line, hover for the full reason." },
    { "f", "Guide window: it replaced the window's options button with its own list, which could error when windows were re-applied. Fixed." },
  } },
  { v = "5.0.0-beta457", lines = {
    { "c", "Prism fix: no more black marks and ragged \"ears\" on rounded corners (menu, buttons, rows, title bar). A see-through corner was drawn solid; every corner now takes its shape's own see-through level." },
    { "c", "Prism fix: the Next steps rows sit above their card, so their rounded corners are not hidden." },
    { "c", "Look window: Font, Effects and Tooltips each have their own row with a label, buttons are as wide as their words, and nothing overlaps or runs off the right edge." },
    { "c", "Title bar: the Move button is as wide as its label (no more \"Mo...\"), and the search box takes the space between the title and the buttons." },
    { "c", "Compact bags: the opened Professions list is split into sections like its hover card (Cloth, Cooking, Enchanting, ... Other), each with a small heading. It is laid out only out of combat; a change during combat waits until combat ends." },
    { "c", "Compact bags: the hint at the bottom of the hover card always fits (a shorter wording when space is tight)." },
  } },
  { v = "5.0.0-beta456", lines = {
    { "c", "Fix: beta455 could leave Mentor broken in game: the dock showed only an empty dark box and the main window did not build, in every theme. The new rounded corners were made in a way the game does not accept as an anchor for other parts. They are now ordinary textures, so everything builds again." },
    { "c", "Fonts are fail-safe: if a bundled font file will not load (for example right after installing, before the game was restarted), the text uses the game font instead, and a font problem never stops a window from being drawn." },
    { "c", "Installing or updating over beta454 or older adds new files (Core\\Fonts.lua and the font files): quit and restart the game once. /reload does not pick up new files." },
  } },
  { v = "5.0.0-beta455", lines = {
    { "c", "New theme: Prism (Settings > Look > Theme > Prism). It is the design mock-up made real: its colours, one colour per area, quiet rounded cards with thin outlines, rounded buttons and chips, and count badges on the dock's top-right corners. Obsidian stays the default." },
    { "c", "Prism uses two fonts that now ship inside the add-on: Nunito Sans for text and Outfit for titles (both free, licence files in Media\\Fonts). If a font will not load, the game font is used instead. Other add-ons that use LibSharedMedia can pick them too." },
    { "c", "Prism changes the whole add-on: the main window and every page, Settings, the Look window, tooltips and popups, the dock and its cards, Tools and Compact bags. Switch back any time: every other theme looks exactly as before." },
    { "c", "Accent colour has a new choice, Theme: the theme's own colour (Prism: pink). Picking Prism uses it unless you chose a colour yourself." },
  } },
  { v = "5.0.0-beta454", lines = {
    { "c", "New: Compact bags (/am5 bags, or its key binding). One tile per kind of item (drinks, food, potions, reagents, professions, quest items...) with a count. Hover a tile to see what you have, click it to open those items as real bag slots (right-click uses, also in combat)." },
    { "c", "Compact bags use the Prism look: tiles like the Home Bags tile, icon squares like the dock, or rows like In your bags (Settings > Compact bags > Look). Test: /am5 bags, hover Drinks, click it, right-click a water." },
  } },
  { v = "5.0.0-beta452", lines = {
    { "c", "New shipped defaults from your capture: Loot (replace the game window, items, 6 s close timer), Nameplates, Combat text, Fishing, the dock and the Obsidian look with class colour." },
  } },
  { v = "5.0.0-beta451", lines = {
    { "c", "Loot window: a bag now says its size in plain words, like 10 slot, as the one-word note (blue), beside its vendor value. Test: loot a bag and look at its row in the Loot window." },
  } },
  { v = "5.0.0-beta450", lines = {
    { "c", "Loot window, Just looted: each item row now has the same one-word note, vendor value and hover tip as the In this loot rows (same switches). Coin rows show no note or value, so the amount is not repeated. Test: loot an item and a coin, then open the Just looted list." },
    { "c", "Creature tooltip: the killed N part is gone, since won 2/2 already covers the total." },
  } },
  { v = "5.0.0-beta449", lines = {
    { "n", "Loot window: the vendor value of each item (the whole stack), like 2g 1c, beside the one-word note. It has its own switch: Vendor value on each item. Nothing shows for items that cannot be sold. Test: Gear > Loot, loot something with a vendor price." },
    { "c", "Creature tooltip: your fight record now reads won 2/2 (green when you won them all, orange if you lost some) instead of 2 fights, won 2. The full version says Your fights: won 2/2. Test: hover a mob you have fought." },
  } },
  { v = "5.0.0-beta448", lines = {
    { "n", "Loot window: (1) a one-word note on each item: Upgrade, Same, Worse, Later, Can't use, Close call, Quest or Junk, from the gear comparison. (2) Hover an item: a short tip with its stats on one line (+20 Stamina, +10 Intellect), then a new line with what you gain or lose if it replaced what you wear (green plus, red minus). Hold Shift for the game's full item tooltip. (3) While Mentor's roll window is rolling, the Loot window opens with a Rolling now section: the item, your choice, what the group chose, the countdown and the winner, and it stays open while a roll is on. The latest /roll round is listed there too. The Roll tracker (Only my group) decides whose /roll counts: turn it off to include /say-range rolls from anyone nearby. Test: Gear > Loot, loot an item you can wear, hover it; join a group, roll on an item, and /roll in party chat." },
  } },
  { v = "5.0.0-beta447", lines = {
    { "f", "Rotation Lab, from your own report: (1) a test already running on a spell that fights cannot decide (Bane of Agony: 13 + 13 fights and it still wanted 34 more) kept hiding the spell. With Skip tests that cannot be decided on, the lab now stops hiding it at the next fight, moves on and answers it from damage per cast. (2) The Audit listed Bane of Agony and Corruption as never cast in long fights, but those were the fights where the lab hid the spell on purpose. Fights with a spell held back are now left out of that line. Test: Rotation Lab > Audit and Session after a few fights." },
  } },
  { v = "5.0.0-beta446", lines = {
    { "n", "Data collector page: it now shows your collection stats on the page itself. Totals for mobs, loot sources and drop rows, items, vendors and their stock, trainers, quests (and how many you finished), gathering spots, fishing zones, flight points, spells and profession points. Then the zones with the most mob sightings, the biggest drop tables and the biggest vendor stocks, and how to send the data (/am5 share). Collecting still needs Debug mode. Test: Tools > Data and stats." },
  } },
  { v = "5.0.0-beta445", lines = {
    { "f", "Professions: the guide drawn on the page stayed on screen when you went to another page (Gear, Me) and sat over the tiles there. It is now hidden on every other page. Test: Professions, click a profession, then go to Gear and Me." },
  } },
  { v = "5.0.0-beta444", lines = {
    { "n", "Dev tools: new Rotation Lab group (it replaces the Lab probe placeholder). Lab report: every Lab tab as text in one report. Lab audit and press now: just those two. Lab data export: the raw data (spell tally, damage per cast by build, rules, finished tests, newest 40 fights, newest 12 timelines). All open in the copy window. Test: Dev tools > Rotation Lab, then each of the three buttons." },
  } },
  { v = "5.0.0-beta443", lines = {
    { "c", "Professions: a click on a profession tile (or All professions) no longer opens a separate Professions window. The guide for that profession (what to craft now, skill colours, materials, where to get them, keep, next, total, or the trainer step) is drawn right on the page under the tiles. Click the tile again to fold it away. The window grows to fit. The Can learn list and the buttons sit below it. The same line switches in the options still apply. Fishing still opens its own page. Test: Professions page, click Tailoring, then Cooking, then All professions." },
  } },
  { v = "5.0.0-beta442", lines = {
    { "f", "Defaults window (dev): the one-choice-per-line change for long choice names also hit this window, which counts on the old row height, so the choices ran over the rows below. It now applies only to the settings cards. Test: Dev tools > Defaults > Features > Loot, and Gear > Loot cards." },
  } },
  { v = "5.0.0-beta441", lines = {
    { "f", "Loot window: Clear did nothing when the window stayed open after looting, because it only cleared left-behind items and there were none. It now clears the Just looted list too and closes the window. The window still closes by itself after the Close after seconds you set (turn Close by itself off to keep it open). Test: Gear > Loot, loot a corpse, press Clear." },
  } },
  { v = "5.0.0-beta440", lines = {
    { "f", "Small list windows (Loot, Statistics, Coach and the others built the same way): when a list got shorter, the rows left over from the longer list stayed on screen, showed repeated lines (Nothing left behind three times) and sat on top of the foot buttons, so Clear and Loot all could not be clicked. Left-over rows are now hidden. Test: Gear > Loot, loot something, then press Clear and Loot all." },
    { "f", "Loot window: it could still close by itself when your bags had room (nothing left behind). With the Items card and Stay open after looting on, it now closes only by its own timer or when you close it. The Loot report shows Stay open and kept. Test: Gear > Loot, Items card on, loot a corpse with room in your bags, click the rows, and watch that the window stays." },
  } },
  { v = "5.0.0-beta439", lines = {
    { "n", "Loot: new option Replace the game's loot window (Items card tab, off by default). With the Items card on, the game's own loot window is made invisible and click-through, so only Mentor's window shows. Mentor's rows loot for you. It takes effect at the next loot. Test: Gear > Loot, Items card on, Replace on, loot a corpse and loot from the rows." },
  } },
  { v = "5.0.0-beta438", lines = {
    { "f", "Settings cards: a choice whose names do not fit side by side (Left-behind window shows, Pops up) now lists one choice per line at full width, so no name is cut off. Loot: the Items card switch is named Loot from Mentor's window so it fits. Test: Gear > Loot, Pop-up: sizes and looks." },
  } },
  { v = "5.0.0-beta437", lines = {
    { "n", "Loot window: it now stays open after you finish looting (new option Stay open after looting, on by default). It keeps showing what you took, then closes by itself after a time you set. Close by itself is now on by default, and Close after goes from 1 to 120 seconds. Turn Close by itself off and the window stays until you close it. Needs the Items card on. Test: Gear > Loot, Items card on, loot a corpse, and watch the window after the game's loot window closes." },
  } },
  { v = "5.0.0-beta436", lines = {
    { "f", "Rotation Lab: the grey line under a heading (Press this, in this order: Built from your own damage per cast...) was cut off with dots when it was longer than the window. It now wraps onto a second line and the content below moves down to fit. Test: Rotation Lab > Press now, and the other tabs with a long heading line." },
  } },
  { v = "5.0.0-beta435", lines = {
    { "f", "Feature pages: a Live preview wider than its card is now scaled down to fit instead of being cut off at the edge (Gear upgrades tooltip line). The window is only wide and tall when the page needs it: it grows with the number of settings (up to 640 high), and a feature with fewer than five settings and no preview keeps the small window. A short list at the top of a page (one line: No upgrades in your bags) no longer leaves a big empty gap above the settings. Test: Gear > Gear upgrades, Me > My reminders, Gear > Loot." },
  } },
  { v = "5.0.0-beta434", lines = {
    { "c", "Feature pages are bigger and closer to the Prism mock-up. A feature's page now opens wide (900) and tall (640, never taller than your screen), so its settings cards sit side by side in up to three columns, each card going under the shortest column, and most pages need no scrolling. Features that have a live preview (nameplate icons, tooltips ...) show it as a Live preview card at the right. Test: Gear > Loot (cards in columns), World > Nameplates (preview card at the right), then open another page and check the window goes back to its normal size." },
  } },
  { v = "5.0.0-beta433", lines = {
    { "f", "Rotation Lab alignment: the tabs are now a grid of equal buttons (before, a flowing row left a ragged right edge and Options alone on the last line). In the Charts and Damage per mana rows the spell name now stops before the bars instead of running under them, and 'testing now' moved to the line under the name so the name is no longer cut off. Test: Rotation Lab > Charts, with a test running." },
  } },
  { v = "5.0.0-beta432", lines = {
    { "f", "Feature pages: a tab with only one to three settings no longer gets a page of its own. Those settings show on the main page, each tab as its own card, in the same order. Only tabs with four or more settings stay behind the tab strip, and when just one tab is that big there is no strip at all (Loot is now one page: Card, Left behind and Items card on top, the Pop-up settings under them). Test: Gear > Loot." },
    { "f", "Feature pages: after you toggled a setting the page drew itself again in the old flat style instead of cards. It now stays in cards." },
  } },
  { v = "5.0.0-beta431", lines = {
    { "n", "Rotation Lab: fewer, smarter tests. Your damage varies about 40 percent from one fight to the next, so a with and without test of 8 fights per side can only see a difference of about half your damage, and no small spell ever gets an answer. The lab now skips tests that cannot be decided (new option Skip tests that cannot be decided, on by default) and answers from the damage per cast it already measured: each damage spell is compared with your filler for the same slot, with error bars. The casts are pooled over your builds within one level, because every gear or talent change used to start a new build and leave too few casts to compare. No fight is given up for it. Test: Rotation Lab > Press now." },
    { "n", "Rotation Lab: new Press now tab. It lists your filler spell, which spells to keep (and when to recast them), which to leave out, and which are not clear yet, all from your own numbers, plus the biggest loss from the Audit tab. A spell that clearly makes less than the filler in its slot becomes a normal proposal (Rules learned); it is applied by itself only when it is very clear (at least 25 percent worse and three error bars), and a retest removes it again." },
  } },
  { v = "5.0.0-beta430", lines = {
    { "f", "Feature pages: the Detect switch no longer sits on top of the action buttons (Last loot, Left behind ...). The whole header (Back, Enabled, Pin, Set default, Detect, then the action buttons) now flows through one layout, so each row starts under the one above. Test: Gear > Loot (Detect Polestar), Tools pages with action buttons." },
    { "c", "Feature settings now use the Prism card look. Switches sit in one card as a grid of check boxes (an accent square with a tick), and sliders and choices sit in a second card named Look and size. Each card has a small accent chip, a title and a rule under it, and a hairline outline. Tabs stay as the row above the cards. Test: Gear > Loot and any feature page with settings; check the boxes still toggle and the sliders still drag." },
  } },
  { v = "5.0.0-beta429", lines = {
    { "n", "Rotation Lab: every fight now gets a timeline (new capture). The Lab records each cast, each cast that was cancelled, and the real times your own debuffs landed, were recast and faded on the target. It only listens while a fight is on, so it costs nothing in between. The newest 60 fights are kept with their damage per spell. Test: fight some mobs with a DoT class, then press Reload or log out once so the file saves." },
    { "n", "Rotation Lab: new Audit tab. It plays each recorded fight against what was possible and says where damage was lost, biggest first: standing still between casts, a debuff that ran out before you put it back, a debuff recast with time left, a cooldown that sat ready, casts that did not finish. Each loss is an estimate (seconds lost times that fight's damage per second) and the page says so. It also lists spells never cast in long fights. Test: Rotation Lab > Audit after a few fights." },
    { "n", "Rotation Lab: the Audit tab shows how sure each number is: damage per cast with its plus or minus and how many more casts would make it good to plus or minus 5 percent." },
  } },
  { v = "5.0.0-beta428", lines = {
    { "n", "Loot: new Items card. In Loot settings (tab Items card) switch on 'Items card: loot from Mentor's window'. While a loot window is open Mentor lists what is in it with icons and quest tags; click a row to loot that item, or press Loot all. 'Same window as the left-behind list' (on by default) puts it above the left-behind rows in one window; off gives its own small Items window. Mentor takes only what you click, and it does not touch the game's loot window or another addon's. Test: Loot > Items card on, kill something, click a row." },
    { "f", "The Rotation Lab dock icon tooltip now says what is being tested: the spell (or Noise check or an order test), whether this fight uses it or hides it, how many fights with and without so far, and whether recording is on." },
  } },
  { v = "5.0.0-beta427", lines = {
    { "c", "Rotation Lab looks: Coverage and How it works are now drawn like the other tabs: stat tiles on top, then one card per check or step with a coloured status block, the explanation wrapped inside the card, your live numbers in a brighter line and progress bars for the 8 fights each way. Options is a clean list: one row per option with its name, a one-line summary and an on/off switch; hover for the full text. Copy this page still copies everything as plain text. Test: Rotation Lab > Coverage, How it works, Options." },
  } },
  { v = "5.0.0-beta426", lines = {
    { "f", "Rotation Lab Coverage, from your real numbers: 'fair fights' now counts only your solo fights (group fights have their own test, so they were wrongly pulling the score down), and 'mana is readable' is shown as information (info line) when the game hides your mana, so it no longer counts against the score or appears in what to do. Test: Rotation Lab > Coverage." },
  } },
  { v = "5.0.0-beta425", lines = {
    { "f", "Rotation Lab: a stray 'Details' heading showed through behind the option buttons (Options tab) and over the chart text (Charts tab). It is now hidden on those tabs. Test: Rotation Lab > Options, then Charts." },
  } },
  { v = "5.0.0-beta424", lines = {
    { "n", "Rotation Lab has two new tabs. How it works explains the lab in 7 short steps anyone can follow, and each step shows your live numbers (is it running, which spell is hidden this fight, damage per second with and without it, how many of the 8 fights each way, the answer so far, how many rules it taught itself). Coverage checks whether the lab is getting the best and the most data it can: damage numbers arriving, total fights, fair fights, fight length, mob level mix, readable mana, fights on your current talents, spell tests that reached an answer, fights thrown away, recorded fights, wand tests. Each line says [ok] or [  ], why it matters, and the list at the bottom says what to do next. Test: Rotation Lab > How it works, Coverage." },
  } },
  { v = "5.0.0-beta423", lines = {
    { "f", "Drops that would upgrade you showed 'item 273031' and no icons until the game knew the items. The page now asks the game for the names, shows the icon straight away and redraws once the names arrive. Test: Gear > Drops that would upgrade you." },
  } },
  { v = "5.0.0-beta422", lines = {
    { "f", "Some tiles on the Tools page (and other module pages) looked dimmed even though they were on. They were tiles reused from the Professions page, where a full skill is shown dimmed on purpose, and the dimming was never cleared. Tiles are now reset when drawn. Test: open Professions, then Tools: every On tile looks the same." },
  } },
  { v = "5.0.0-beta421", lines = {
    { "c", "Audit of the page lists: Gear upgrades, Dropups, Trainer, Guides, Account items, Best for you, Coach, Improve, Camping and Legacy, Statistics, Party, Keys, Combat recap, Mail, Glossary, Places, Reminders, My reminders, Profiles, Track materials, Addon manager and Things Mentor does by itself now build their page list from the same rows as their window: item and spell icons, ranks and values in the second column, colours, item tooltips on hover, no 7-line cut. Test: open any of those pages." },
  } },
  { v = "5.0.0-beta420", lines = {
    { "c", "Talents page now shows the same list as the Talents window: the build name, each talent with its icon, rank (5/5) and NEXT marked, scrolled to what you learn next. Before it was 8 plain rows reading done/next/later. The list also gets more of the page and the settings take what they need. Pages can now give rows with icons, colours and tags, not only text. Test: Me > Talents." },
  } },
  { v = "5.0.0-beta419", lines = {
    { "c", "A feature's main content on its Mentor page is now a real list that fills the page (heading rows, label and value in columns, striped rows, hover for details, mouse wheel scrolls, up to 40 rows), not a cramped block of small text. It replaces the text block on Camping and Legacy, Learn guides, Gear upgrades, Talents, Party, Stats, Trainer, Places and the other pages that already showed content. Pages with settings keep the settings under the list. Test: Learn > Camping and Legacy, Gear > Gear upgrades." },
  } },
  { v = "5.0.0-beta418", lines = {
    { "f", "Camping and Legacy and Learn guides now show their content on the Mentor page itself (Legacy points and classes, the first guides), not an empty box beside the window they open. Test: Learn > Camping and Legacy, Learn > Learn guides." },
  } },
  { v = "5.0.0-beta417", lines = {
    { "f", "Audit of all 69 pages: the tile-opens-its-window rule now also covers pages whose list is empty and tools whose window is not called Open (Bag review, Last loot, Fishing log, Trainer window, Addon problems, Lessons list, Rotation editor). Pages that list their content inline still do not open a window. Test: Gear > Items and bags, Me > Trainer, Combat > NextPress." },
  } },
  { v = "5.0.0-beta416", lines = {
    { "f", "Tools and guides whose page was empty (Learn guides, Camping and Legacy and the like) now open their own window when you click the tile, as the Addon manager does. The Mentor window still moves to the tool's page. Shift-click the tile to only see the page. Test: Learn > Learn guides, Learn > Camping and Legacy." },
  } },
  { v = "5.0.0-beta415", lines = {
    { "f", "Clicking Addon manager in Tools opened the add-on list but left the Mentor window on the Tools page. It now also moves to the Addon manager page (on or off, detect other addons, sets and the spec switch) while the list opens beside it. Test: Tools > Addon manager." },
  } },
  { v = "5.0.0-beta414", lines = {
    { "c", "Clicking Addon manager in Tools now opens the add-on list itself (the list with check marks, Loaded and On demand, memory and CPU), not a settings page with an Open button. Shift-click the tile for its settings page (sets and the spec switch). Test: Tools > Addon manager." },
  } },
  { v = "5.0.0-beta413", lines = {
    { "c", "Two more pages show their content on the page: Trainer (the spells you can learn now, with levels and whether you can afford them, from your last trainer visit) and Things Mentor does by itself (each automatic action and whether it is on). Test: open Me > Trainer and Tools > Things Mentor does by itself." },
  } },
  { v = "5.0.0-beta412", lines = {
    { "c", "The Addon manager page shows the state of your add-ons on the page itself: how many are on, how many need a reload and which enabled ones are out of date. You no longer have to open the Addon manager for that. Test: open Tools > Addon manager." },
  } },
  { v = "5.0.0-beta411", lines = {
    { "c", "The Places page shows the nearest bank, auction house, flight master, inn, repair, mailbox, trainer and the rest for your zone, with distances, right on the page. You no longer have to open Places to see them." },
    { "f", "Feature pages: the Detect switch now has a row of its own, so it can no longer land on top of Open test marks or any other button (seen on Places). Test: open World > Places with Debug on." },
  } },
  { v = "5.0.0-beta410", lines = {
    { "c", "Four more pages show their own content above the settings: Combat recap (your recent fights), Glossary (the first terms), Reminders (what is waiting for you) and Loot (gold looted this session). Pages that are guides or tours (Setup, Tour, Did you know, Learn guides, the Lab, NextPress and similar) have no list to show and stay as before. Test: open each of those pages." },
  } },
  { v = "5.0.0-beta409", lines = {
    { "f", "Settings: a text box row (for example Always accept invites from, under Automation) no longer runs its label over the row below. The label now sits on one line above a full-width box. Test: Settings > Automation." },
    { "c", "More feature pages show their own content above the settings: Statistics (your record), Profiles (saved profiles), My reminders (your list) and Mail (recent mail). Pages with nothing to show yet look as before. Test: open each of those pages." },
  } },
  { v = "5.0.0-beta408", lines = {
    { "c", "Feature pages now show their own content above the settings, not only behind an Open button: Best for you (the best of each supply), Coach (your press order), Improve (the overall review), Account items, Talents (your pick order), Track materials, Party (who is where), Keys (your key plan) and Drops that would upgrade you. Each shows up to 7 lines and says how many more are in the window; a page with nothing to show yet looks as before. Test: open each of those pages from its area." },
  } },
  { v = "5.0.0-beta407", lines = {
    { "c", "The Gear upgrades page now shows the upgrades in your bags on the page itself, above the settings (up to 6, best first, with the reason and what each replaces). Before, you had to press Upgrades in bags to see anything. The button still opens the full window. Test: open Gear > Gear upgrades with an upgrade in your bags." },
  } },
  { v = "5.0.0-beta406", lines = {
    { "f", "The sending and receiving report popup is smaller (300 wide instead of 380, shorter text, smaller Close button) on both sides. Test: ask a group member for a report and watch the popup." },
  } },
  { v = "5.0.0-beta405", lines = {
    { "f", "Feature pages: the Detect switch no longer lands on top of the action buttons (Open Best for you, Open the showcase, Preview). The second row now starts below whatever the first row really used. Test: open Gear > Best for you and Learn > Feature showcase." },
    { "c", "Dev mode is now for the whole account: turn it on once and every character has it, and it stays on through updates and version changes (a check proves it on every release). A character that had it on before this version brings the account with it." },
  } },
  { v = "5.0.0-beta404", lines = {
    { "f", "Checked against WoW Forever sources (ForeverDB, RankedBoost, Nov 2026). Rotation Lab and NextPress defaults: Elemental Shaman no longer uses Lava Burst (it is not on Forever), Assassination Rogue presses Shank between Mutilates instead of trying to cast Venom (Venom is a passive talent), Restoration Shaman keeps Water Shield up, Demoralizing Shout is timed at 45 seconds, and Arcane Blast now stacks to 3 and is timed at 18 seconds. Rows where the sources disagree (Heroic Strike, Arcane Shot, Aimed Shot, Hemorrhage and others) were left as they were. Test: run the Rotation Lab report on a Rogue, Shaman or Mage." },
  } },
  { v = "5.0.0-beta403", lines = {
    { "f", "Checked against WoW Forever sources (ForeverDB and Eternadex, Nov 2026). Hunter pets: Bats now list Sonic Blast (5 ranks, pet levels 12 to 60), Vulgara the Insatiable is a Fox, Bloodscalp Tiger and Crawler are listed as tameable, and Low Plains Buzzard, Befouled Webwood and the Ridgeshade spiders (levels 5 to 6, Durotar) are added. Left as they were because the sources disagree: Bat Dive ranks and Shadow Resistance rank 4. Test: open the Class guide, Hunter, Bat." },
    { "f", "Class abilities now show the Forever learn level and names. Fixed levels: Druid Bash 14, Shred 20, Ferocious Bite 24, Dash 26, Revive 12, Swiftmend 25, Feral Charge 20; Hunter Trueshot Aura, Counterattack and Summon Hawk 25; Mage Ice Block 25, Cold Snap 30; Paladin Holy Shock 30, Divine Shield 34, Righteous Fury 10, Holy Shield 30, Divine Intervention 30; Priest Vampiric Embrace 25; Rogue Safe Fall 40, Cold Blood 25, Preparation 30, Mutilate 40, Venom 30; Shaman Stormstrike 25, Mana Tide Totem 25, Fire Nova 12, Totemic Call 22; Warlock Curse of the Elements 20, Fel Domination 25, Demonic Sacrifice 20, Soul Link 30, Conflagrate 25, Incinerate 40; Warrior Slam 20, Disarm 18, Intimidating Shout 22, Berserker Rage 30. Test: open the Class guide abilities list." },
    { "f", "Warlock names follow Forever: Bane of Agony, Bane of Doom, Subjugate Demon, Create Healthstone, Create Soulstone, Create Firestone and Detect Invisibility (the old names never matched your spellbook). Removed because Forever dropped them: Druid Tiger's Fury, Hunter Wyvern Sting, Mage Detect Magic, Shaman Elemental Mastery and Fire Nova Totem, Warlock Curse of Shadow and Dark Pact. Not changed: talent tree rows, Binding Heal, Wound Poison, Pick Lock, Curse of Idiocy (sources disagree)." },
  } },
  { v = "5.0.0-beta402", lines = {
    { "f", "Checked against WoW Forever sources (ForeverDB and Eternadex, Nov 2026). Party upgrades: warriors and paladins can wear plate and hunters and shamans can wear mail from level 40 (before, a level 40+ member of those classes was wrongly skipped); rogues can use 1H axes; shaman 2H axes and maces and shaman dual wield are no longer assumed. The Class guide weapon page now says the same, and says the rogue dual-wield level is disputed (10 or 20). Forever talent trees: Hunter's Improved Serpent Sting is gone (it is not in Forever), and the Shaman and Priest trees are named Elemental and Shadow. Source line updated. Test: Class guide > Weapons for a Rogue and a Shaman; a level 40+ hunter in your group should now show for mail upgrades." },
  } },
  { v = "5.0.0-beta401", lines = {
    { "c", "Party upgrades are back (ported from 4.6, 5.0 had none). Mentor now looks at what your group wears, one member at a time, never in a fight, only when they are close and only while you are in a group. An item tooltip then says \"Mentor: upgrade for your party: Tam (Druid): +5 item levels\" (or an empty slot, or a % better-stats score for their class), and a roll that would improve someone opens a small card. With Say upgrades in party chat on, it also says so once in party chat. Settings > Gear > Loot: Party upgrades, Party upgrade pop-up on rolls. Check: Gear check now has a Party gear line (members seen, inspects asked and read). Test: group with someone close by, hover a piece of gear and start a roll." },
  } },
  { v = "5.0.0-beta400", lines = {
    { "c", "The Loot window now grows with its rows: three left-behind items make a small window instead of a tall empty one, and it grows row by row up to 9 before it scrolls. Test: leave 1, 3 and 9 items behind (bags full) and watch the window height." },
  } },
  { v = "5.0.0-beta399", lines = {
    { "c", "NextPress now saves mana when it runs low (for every mana class). Below 35% mana (45% in a group) the expensive damage spells (cost 6% of your full mana or more) drop out of the picks; your filler spell, heals, buffs, procs and the mana-restoring spells (Life Tap, Evocation, wand, Innervate) stay, so a long fight does not end on an empty bar. Mana is hidden in a fight, so it is estimated from the last reading and what you cast since. Switch and numbers: Settings > NextPress > Mana (Save mana when it runs low, Start saving below, A spell is expensive from). Test: pull a few mobs in a group and watch the icon skip your big spells once mana is low; the Rotation Lab's Mana tab shows if fights now end above 15%." },
  } },
  { v = "5.0.0-beta398", lines = {
    { "f", "Fixed: the tooltip of a dock icon that lists items (Last loot) showed raw link codes like |Hitem:10940:::: instead of the item names. It now shows [Item Name]. Test: hover the Last loot icon in the dock after looting." },
  } },
  { v = "5.0.0-beta397", lines = {
    { "c", "The Party arrows window now shrinks as the group grows: full size up to 3 other members, then 8% smaller for each more (arrow, name and spacing), never below the smallest size. Switch and size: Settings > Places > Party arrow > Shrink with a bigger group, Smallest size. Test: Party arrows window with 4, 6 and 10 members." },
  } },
  { v = "5.0.0-beta396", lines = {
    { "f", "Fixed: asking for a big report (Lab or All) gave up after a fixed 2 minutes even while the pieces were still arriving (it stopped at 173 of 524). It now only gives up when nothing arrives: no answer for 2 minutes (5 for All), or no new piece for 60 seconds. The Lab report is also sent faster. Test: Ask for a report > Lab; the bar should reach the end and the copy window opens." },
  } },
  { v = "5.0.0-beta395", lines = {
    { "c", "Asking a group member for their report now shows the progress window on both sides. You see: asked, waiting for them to press Send, then Receiving 12 of 40 pieces, then Received all (the copy window opens). If they say not now or never answer, the window says so. They see: Gathering your report, Sending piece 12 of 40, Sent all, and when you ask again for lost pieces, Sending them again. Test: Ask for a report (Settings > Party or /am5 pull), press Send on the other side." },
    { "f", "Fixed: the Lab report you can ask a group member for came back empty, because it looked for the damage summary in the wrong place. It now reads it from the recorder and says plainly when nothing is recorded yet. Also the Ask for a report window shows just the name, so it no longer runs into the buttons. Test: Ask for a report > Lab." },
  } },
  { v = "5.0.0-beta394", lines = {
    { "c", "Ported from 4.6: the BoE / BoU / SB badge in the corner of bag items (green BoE = not bound yet, red SB = soulbound gear). It was missing in 5.0. Switch: Settings > Gear upgrades > Bags > BoE / SB badge on bag items. Test: open your bags; unbound gear shows BoE, bound gear SB." },
    { "f", "The coin on sellable bag items and the upgrade arrow were hit by the same cut-off helper as the tooltip line (the bag item list came back without links), so they never showed; they should now. Test: open your bags next to a vendor's junk." },
  } },
  { v = "5.0.0-beta393", lines = {
    { "f", "Fixed: the gear upgrade line (and the arrows and Need/Greed advice behind it) never showed. Found with Gear check: the shared helper that calls the game cut every answer to its first four values, so the item's class came back empty and every item was skipped. Test: hover a quest reward or a bag item that is better than what you wear; the tooltip should say Mentor: Upgrade." },
    { "f", "The same fix repairs other things that need a later value from the game: the sell price used to find grey junk (Sell junk button and Sell grey junk by itself), stack size when buying, item icons and bind type in the Journal, Track and the account inventory, trade skill ranks, and the instance id on the dungeon bar. Test: open a vendor with grey items; the Sell junk button should count them." },
  } },
  { v = "5.0.0-beta392", lines = {
    { "f", "Gear check was hidden inside Logs and state. It now has its own button on the Dev tools page: Item checks > Gear check (Debug mode must be on). Test: open Dev tools and look for Item checks." },
  } },
  { v = "5.0.0-beta391", lines = {
    { "c", "Gear check now also lists any error about gear or item tooltips (the usual reason a line is missing) and shows the line it would put on the item, or the error it hit. Test: hover an item, run Dev tools > Debug tools > Gear check." },
  } },
  { v = "5.0.0-beta390", lines = {
    { "c", "New: Gear check (Dev tools > Debug tools). Hover an item that has no upgrade line, then run it: it says whether Gear upgrades is on or left to Pawn, which class values it uses, what it read from the item and what the compare said. Test: hover a quest reward, then run Gear check and send me the text." },
  } },
  { v = "5.0.0-beta389", lines = {
    { "c", "New: a progress popup for reports. Copy EVERYTHING and the Health report show each step with a bar while they gather, and Share my data shows a Sending data report popup (packing, then Ready). When it is done the copy window opens and the popup says what to do next. Test: Dev tools > Debug tools > Copy EVERYTHING." },
    { "f", "Copy EVERYTHING no longer fails as a whole when one part breaks: each step runs on its own, a failed step is listed in the popup and at the top of the report with its error, and every other part still comes. Test: run it and look for a Report problems section." },
  } },
  { v = "5.0.0-beta388", lines = {
    { "c", "Tidier reports: the load list is split into what loads at login and what loaded later (opened or used), each showing the ten biggest with totals; sizes that dipped below zero are no longer printed. Test: Dev tools > Dev report, and the basic report." },
    { "f", "The report's Uptime was the computer's uptime, not time in the game; it now says Since login (minutes) and the Dev report adds CPU per minute. The basic report also lists whether you are in a group and every feature that is on." },
  } },
  { v = "5.0.0-beta387", lines = {
    { "f", "Fixed: Accept party invites from friends did nothing for Battle.net friends or for friends the game lists a new way. It is now the 4.6 logic: character friends, Battle.net friends and an always-accept list. Test: switch it on (Settings > Automation) and be invited by a friend while you are not in a group." },
    { "c", "New: an Always accept button (and one for the BattleTag) on the game's invite window for anyone else, plus a names line in Settings > Automation > Always accept invites from. Shift still skips it." },
  } },
  { v = "5.0.0-beta386", lines = {
    { "c", "The Mentor zip now carries the Probe (AzerothMentorProbe, version 9), so one zip updates both. Probe 9 fixes the bottom buttons that sat on top of each other (Full test, Slow addons). Test: type /ampc and check the bottom rows." },
  } },
  { v = "5.0.0-beta385", lines = {
    { "c", "A menu button that opens a window now also closes it: click Fishing key, Show the log, Trainer window, Preview, Open test marks, a Settings Open button or a Dev tools tile once to open, again to close. Shift-click is still pin. Test: open Professions > Fishing, click Fishing key twice." },
    { "f", "The Enabled and Detect switches at the top of a feature page had the switch drawn over the words; the buttons are now wide enough for both." },
  } },
  { v = "5.0.0-beta384", lines = {
    { "f", "Fixed: Trainer, Fishing and other feature pages showed 'This page hit an error' (the new Enabled switch clashed with an older field). Test: open Me > Trainer and Professions > Fishing." },
    { "f", "The live preview card in Settings only shows where there is something to preview (Looks and dock, Cards, or a feature with its own preview), not on General, All features and the rest. Test: open Settings > All features." },
  } },
  { v = "5.0.0-beta383", lines = {
    { "c", "Feature tiles that had no matching line icon all showed the same grid; they now show the feature's own game icon. Test: open Combat, Gear and Tools." },
    { "c", "More Settings tabs get icons (Looks and dock, Nameplates, Combat text, Professions, Automation, All features)." },
    { "f", "Pinned showed the same hint twice; now once." },
  } },
  { v = "5.0.0-beta382", lines = {
    { "f", "Fixed: the main window opened blank and the game froze. A button with no text (the new button icons looked at its text) raised an error over and over until the game stopped it. Test: open the Mentor window and a few pages; the side menu and Home tiles should show." },
  } },
  { v = "5.0.0-beta381", lines = {
    { "n", "Dock: a Grid preset (rows of four tiles) next to Row, Column, Compact and Roomy, in the dock's ... options. Test: cycle Preset to Grid and back." },
  } },
  { v = "5.0.0-beta380", lines = {
    { "n", "New: Feature showcase (/am5 showcase, or Learn > Feature showcase). One main feature at a time: an icon row to jump around, what it does, why it helps, its On/Off switch and every option it has, with Previous / Next and Open its page. A switch makes it pop up once a day (off by default). Test: open it, flip through, turn a feature off and on, change an option." },
  } },
  { v = "5.0.0-beta379", lines = {
    { "n", "Icons on the buttons that still showed only text: about 80 more label words (All, Setup, Run, Stop, Sort, Track, Learn, Preview, Key, Where, Who, Used and so on) now get a game icon, so every wide button that says what it does has one. Test: open the Addon manager, Test windows, Heal, Party pull and Reports and look for a button with no icon." },
  } },
  { v = "5.0.0-beta378", lines = {
    { "n", "Buttons show a pressed state, and the title bar buttons (x, ..., Move) are flat with a thicker accent underline under every window title. Test: press and hold a button; open any window." },
    { "n", "Template scroll bars (Roadmap, Notes, Bag review, copy windows) are flat: no arrow buttons, a thin accent thumb. Test: open What's new or a copy window and scroll." },
    { "n", "Look window > Text and effects: a font choice (Game, Narrow, Clean, Serif) with a live sample, Fades On/Off for windows, and Row stripes On/Off for long lists. Test: change each and look at Settings and a newly opened window." },
    { "n", "Sliders have an outlined track and text fields light up with the accent edge while you type. Test: open a Settings page with a slider and a text field." },
    { "n", "Dock: Preset (Row, Column, Compact, Roomy) and Badge (Count or Dot) in the dock's ... options. The options popup now lists up to ten extra rows, so Spacing, Tooltips and Badges, which were cut off, show again. Test: open the dock's ... popup and cycle Preset." },
    { "n", "One set of status colours (good, warn, bad) that follows the theme, and the Parchment theme's dim text is darker so it reads on buttons. Test: switch to Parchment and open a few pages." },
  } },
  { v = "5.0.0-beta377", lines = {
    { "n", "Empty pages (nothing pinned, nothing for your character) show one flat card that says what will appear. Test: open Pinned with nothing pinned." },
    { "n", "Feature pages show a Hidden: N button at the top right. Hover it to see which features are left out for your character and why. Test: open Combat or Professions and hover it." },
    { "n", "Settings profiles now carry your look too (theme, accent, scale, tooltip style), so a shared profile string sets up the whole look. Test: save a profile, change the theme, apply the profile." },
  } },
  { v = "5.0.0-beta376", lines = {
    { "n", "Buttons and tabs that showed only text now get a small game icon before the label when the label says what they do (Copy, Delete, Send, Open, Reset, Look, General, Cards and so on). Narrow buttons stay text only. Test: open the Addon manager, Mail inbox, Reports and the Settings tabs and look for the icons." },
  } },
  { v = "5.0.0-beta375", lines = {
    { "n", "Dock icons for cards use the Home tile look (faint accent tint, hairline outline) and show a count badge when the card has more than one line. Test: snooze a card with several lines, check its dock icon." },
    { "n", "Thicker section headers and dividers on Settings pages. Test: open Settings, look at the section bars." },
    { "n", "Compact spacing: one switch (Settings > Looks and dock) tightens rows, headers and gaps on every Settings page. Test: switch it on and off." },
    { "n", "Pin anything: a Dock card (... options > Pin), a Dev tool or a Home tile (Shift-click) gets a tile on the Pinned page. Shift-click it there to unpin. Test: pin one of each." },
    { "n", "Class colour is already the default accent; choose it again in the Look window any time." },
  } },
  { v = "5.0.0-beta374", lines = {
    { "n", "Mentor tooltips (Dock cards, window buttons) now use your theme: a flat panel with a thin edge. Choose Theme or Game look, an accent, line or no edge, and the opacity in the Look window under Tooltips. Test: hover a Dock card, then change the Tooltips row in /am5 look and hover again." },
  } },
  { v = "5.0.0-beta373", lines = {
    { "n", "What's new now shows players what changed without the testing steps: the \"Test: ...\" parts and the fake-game note are hidden unless Debug mode is on. Test: turn Debug mode off (/am5 debug off), open What's new, check no \"Test:\" text shows; turn it on again and it comes back." },
    { "n", "The Health report lists spells you know that no rotation rule uses (found by the Rotation Lab as you play and level), so a missing rule shows up in what is sent. Test: /am5 health, find the section." },
    { "c", "Probe 8: a Full test also times each Mentor feature's event handlers and ends the Slow addons list with a per-feature table. Test: /ampc full, then read the end of the list." },
    { "c", "Behind the scenes: new release checks (popup windows must stay on screen, Dev-only buttons use the dev colour, every Debug tool has a test line, the Dock cards keep the snooze tooltip, and a new core file or big core growth now needs a decision)." },
  } },
  { v = "5.0.0-beta372", lines = {
    { "c", "Looks: every button now has a thin outline (a lighter edge around the fill; the selected choice's edge takes the accent colour), so buttons read as flat cards like the rest of the mock-up. Test: open any window and look at Close, Back, the choice bars and the Settings buttons; hover one." },
  } },
  { v = "5.0.0-beta370", lines = {
    { "n", "Health report: a short report next to Share my data. It holds the errors caught, slow frames, idle cost, memory, the busiest addons and the load times. Nothing to start or wait for: it reads what is already known, and Share my data now carries it too, so one paste sends both. Test: /am5 health (or Debug > Health report); and /am5 share, then check the decoded file has a health entry in AMShare." },
  } },
  { v = "5.0.0-beta369", lines = {
    { "n", "Share my data: packs what the collector gathered (mobs, loot, vendors, trainers, quests ...) and your settings into one block of text to copy and send, instead of the saved file. Same format as 4.6, so the same decoder reads it. Test: /am5 debug, play a while, /am5 share (or Debug > Share my data), copy the box." },
    { "c", "The data collector now runs in Debug mode (/am5 debug), not only Dev mode, so testers can gather data for you. Defaults and resets stay Dev only." },
  } },
  { v = "5.0.0-beta368", lines = {
    { "c", "Looks: the On/Off of each section on the Settings page is a small switch now, like Enabled on a feature page. Test: Settings > any section, click the switch." },
    { "f", "The Name marks colours for friends and Battle.net friends now start as the game's own friends-list colours (like party and guild already did). Test: Nameplates > Name marks, check the two colour swatches." },
    { "c", "Every add-on folder of 5.0 now shows the Mentor icon in the game's AddOns list, not only the main one. Test: AddOns list at the character screen." },
  } },
  { v = "5.0.0-beta367", lines = {
    { "c", "Looks: the settings on a feature page sit on one flat card with a faint tint and thin outline. Test: Modules > any feature. Only passes the fake-game test so far." },
  } },
  { v = "5.0.0-beta366", lines = {
    { "c", "Looks: multiple-choice settings (e.g. Where on the plate) now read as one segmented bar, the choices side by side with a thin seam instead of separate buttons. Test: Settings > any section with choices. Only passes the fake-game test so far." },
  } },
  { v = "5.0.0-beta365", lines = {
    { "c", "Looks: the feature sections on the Settings page use the flat card like Home (faint area tint, thin outline, no coloured bar down the left). Test: Settings > any section such as Combat or World. Only passes the fake-game test so far." },
  } },
  { v = "5.0.0-beta364", lines = {
    { "c", "Looks: on a feature page, Enabled and Detect are now small switches (accent and knob on the right when on) instead of [x] / [ ] buttons. Test: Modules > any feature (e.g. Nameplates), click Enabled and Detect, hover Detect for the tooltip. Only passes the fake-game test so far." },
  } },
  { v = "5.0.0-beta363", lines = {
    { "c", "Looks: the tiles on Pinned, Combat, World, Gear, Me, Learn, Tools, Professions and Dev tools now use the same flat card as Home (faint area tint, thin outline, no coloured bar down the left edge), as in the mockup. Test: open each of those pages and compare with Home.", },
  } },
  { v = "5.0.0-beta362", lines = {
    { "n", "Word meanings: hover a card in the Learn guides and a tooltip lists the glossary words in it (DPS, aggro, threat...) with their meaning. Test: Learn guides > Tips, hover a card that mentions a role or an effect.", },
  } },
  { v = "5.0.0-beta361", lines = {
    { "n", "New: Learn guides, ported from the 4.6 Learn and Leveling pages in one reading window: Tips (marked for your level), How the game works, Choosing things, Play it safe, Stats explained, and Leveling (where to quest, road to 60, class quests, leveling tips). Test: Learn > Learn guides > Open the guides, click each tab, then Leveling and its four buttons. Not ported: the Simple/Normal reading switch, ticking quests off inside the guide, the Priest guide (Class guide covers it).", },
  } },
  { v = "5.0.0-beta360", lines = {
    { "n", "New: Glossary (Learn), ported whole from the 4.6 Dictionary: 150+ WoW words in plain language, grouped, with a search box; hover a row for the full text. Not ported yet: the word tooltips inside other Mentor text. Test: Learn > Glossary > Open the Glossary, search \"aggro\", click a group.", },
  } },
  { v = "5.0.0-beta359", lines = {
    { "f", "Found why orange text sat between tiles on the Gear, Me and Dev tools pages: the Professions \"Can learn\" line was never hidden when you left that page. It is now. Test: open Professions, then Gear, Me and Dev tools: no orange line.", },
    { "f", "Five features had no page anywhere (Auction House scan, Best for you, Track materials, Drops that would upgrade, Account items), and Roll tracker, Tooltip at the cursor and Small helpers too. They now show under \"More item tools\" on Gear and \"More small tools\" on Tools, as in the mockup. Test: open Gear and Tools.", },
    { "n", "Menu: a count on Pinned and a dot on Gear while the bags are nearly full (the mockup also has a number on Learn; nothing in 5.0 feeds it yet). Home: the Dungeons tile names a dungeon you can run at your level. Test: Home.", },
    { "n", "Settings: on/off rows are now small switches like the mockup. Professions: the overview tile says how many of the 2 primary slots are used. Test: Settings, Professions.", },
  } },
  { v = "5.0.0-beta357", lines = {
    { "f", "A character's own 4.6 press-bar data now moves over the first time that character logs in with 4.6 on. Before this a second character was never checked (the move only ran while the account was marked unfinished), so I had told you wrongly it was automatic.", },
    { "n", "The 4.6 card now updates the moment the window changes (it was stale). Turn 4.6 off is greyed and says \"not yet\" until your data is moved and every character has logged in; pressing it early only tells you which step is missing. The window now shows the numbered checklist with check marks and a Do this now line.", },
    { "n", "The 4.6 card and the Move over from 4.6 window now say how many characters 4.6 knows, how many are moved, and which still have to log in once. When every character is moved and the data is copied, a Turn 4.6 off button appears (it checks the game's answer and says if it could not). Test: with 4.6 on, open the card or Settings, General, Move over from 4.6.", },
  } },
  { v = "5.0.0-beta356", lines = {
    { "f", "The '4.6 is still on' card no longer tells you to delete the 4.6 folder straight away: it says to press Move over from 4.6 first, wait for SAFE TO DELETE 4.6: yes, and never to delete the WTF folder. It has a Move over from 4.6 button. Test: with 4.6 and 5.0 both on, read the card and press its button.", },
  } },
  { v = "5.0.0-beta355", lines = {
    { "c", "Collected data (mobs, vendors, trainers, loot, quests...) now has 5.0's own store, AzerothMentor5Data. 5.0 no longer writes 4.6's AzerothMentorData, so the two addons can never overwrite each other's newer data; 4.6's data is merged into the 5.0 store (only entries 5.0 does not have), at login and when you press Move over from 4.6. The old variable is still declared for now so nothing is dropped. The collector (Dev mode) writes to AzerothMentor5Data, which is in AzerothMentor5.lua. Test: Debug, collector report should say AzerothMentor5Data; Move over from 4.6 lists how many entries were added.", },
  } },
  { v = "5.0.0-beta354", lines = {
    { "n", "Optional 4.6 data stub (folder Optional_4.6_data_stub in the download): for someone who already deleted 4.6. It has no code, only a toc that makes the game load the old 4.6 saved files again so Move over from 4.6 can copy them (including other characters' press-bar choices). It replaces the 4.6 folder and is deleted afterwards. Not tried in the game yet. Test: swap it in for 4.6, log in, Settings, General, Move over from 4.6, Move everything now.", },
  } },
  { v = "5.0.0-beta353", lines = {
    { "n", "Move over from 4.6 (Settings, General): copies what 4.6 learned (NPC roles, places) into 5.0, keeps a full copy of every other 4.6 setting, and tells you plainly whether it is safe to delete 4.6. 4.6's file is only read. Test: Settings, General, Move over from 4.6, Open, Move everything now; the top line says SAFE TO DELETE 4.6.", },
    { "c", "NPC icons now also know the roles and vendor list that shipped inside 4.6 (about 5 KB, loaded with the World files), so shops, repairers and trainers show without having to be learned again.", },
  } },
  { v = "5.0.0-beta351", lines = {
    { "f", "Dev mode is saved for the character that turns it on (it stays on across their logins) and is never on for another character, even on the same account. Nothing ships with it on. The old account-wide flag (how Lyzah got it) is cleared. Test: on Lyzah, Dev tools should not be listed; on the character that typed the Dev mode command it stays on after a relog.", },
    { "c", "Your 4.6 knowledge is used again: NPC icons read what 4.6 learned (its NPC roles) and the vendors the collector saw, and Places lists repair vendors the collector saw and the spots 4.6 wrote down. 4.6's file is only read, never changed. Test: on a character that played 4.6, repair vendors you opened there show an anvil and appear under Places, Repair.", },
  } },
  { v = "5.0.0-beta350", lines = {
    { "f", "Feature tiles: the On / Off / Other addon pill sits at the right middle of the tile and the name and text stop before it (it used to overlap them on Gear and Me). Test: open Gear and Me.", },
    { "c", "Pinned: the mock-up's hint banner at the top (right-click any card and choose Pin), with your pinned tiles under it. Test: open Pinned.", },
  } },
  { v = "5.0.0-beta349", lines = {
    { "f", "Settings: the two-column rows no longer run under the Live preview card (the second column was cut off at the right), and the section list on the left is text only in the Line icons style (game icons only in the Game icons style). Test: open Settings, General, and check every row is fully visible.", },
  } },
  { v = "5.0.0-beta348", lines = {
    { "c", "Tab pages (Combat, World, Gear, Me, Learn, Tools...) follow Grok's mock-up: feature tiles fill the width in two columns with a green On pill (dim for Off) and the live preview card at the right is gone from these pages; click a tile to open the feature page, which has its settings and preview. Test: open Combat and World, check two columns and the pills, click a tile.", },
  } },
  { v = "5.0.0-beta347", lines = {
    { "n", "Line icons (as in the mock-up): the menu, Home tiles, cards and headers can use thin line-art icons in your area colours. Look window, Icons: Line icons (default) or Game icons, your choice is saved and every open window changes at once. Test: open Look, click Game icons then Line icons and watch the menu and Home.", },
  } },
  { v = "5.0.0-beta346", lines = {
    { "c", "Home: the rows inside Next steps are a little lighter than their card (as in the mock-up) so they show up again now that the cards are calmer. Test: look at Next steps on Home.", },
  } },
  { v = "5.0.0-beta345", lines = {
    { "c", "Less idle work: the one shared timer driver used to run its loop on every drawn frame (about 175 times a second at idle) even when its fastest job only needs 10. It now wakes no more often than its fastest job needs. The Dev report has a new line, Timers running, naming every timer that is on. Test: /ampc run before and after (idle CPU was 2.6 to 2.8 ms per second on beta344) and read Timers running in the Dev report.", },
  } },
  { v = "5.0.0-beta344", lines = {
    { "c", "Home, closer to the prism mock-up: the cards have truly round corners (a small see-through corner picture, Core\\corner_out.tga) instead of clipped ones, the fills are much fainter (the mock-up's cards are almost neutral, with only a hint of the area colour), the greeting card is calmer, and the menu icons are plain instead of sitting in coloured boxes. Test: open Home next to the prism mock-up.", },
  } },
  { v = "5.0.0-beta343", lines = {
    { "n", "Reminders: the \"An update reset some settings\" card has a third button, Remind me later. It hides the card and puts it in Reminders; a card at login and a Reminders (N) row at the bottom of the menu bring you back to it until you press Keep my old settings or Got it. Anything else can be added to Reminders the same way. Test: press Remind me later on the reset card, reload, look for the card and the menu row.", },
    { "c", "The reset card now shows the patch each setting was reset in, for example (beta334).", },
  } },
  { v = "5.0.0-beta342", lines = {
    { "f", "\"An update reset some settings\" came back at every reload because it stays until you press Keep my old settings or Got it, and it added up every update since the last press (so it listed a reset and its undo side by side). It now lists one line per setting (oldest value to newest), leaves out settings that ended where they started, has no x so one of the two buttons has to be pressed, and Keep my old settings puts back the OLDEST values. Test: press Got it once; it must not come back after a reload.", },
    { "c", "Home: the Professions tile shows your best skill (for example Mining 42), and the selected menu row is tinted in your class colour like the mock-up.", },
    { "n", "Comparison test tool (a separate small addon, AzerothMentorProbe, not part of either Mentor): type /ampc. It measures memory, CPU and frame rate of 4.6 and of 5.0 the same way, whichever one is on, and saves each run so the two can be graphed. Test: /ampc run with only 5.0 on, then only 4.6 on.", },
  } },
  { v = "5.0.0-beta341", lines = {
    { "f", "The main window no longer grows a little every time you click a tab (Look over and over made it huge). Anything stretched to the bottom of a page was counted as hanging below the window, so each click added 10 px. Test: click Settings > Look ten times; the height must not change.", },
    { "n", "Search in the title bar, like the prism mock-up: type a page, a feature or a setting and pick from the list (Enter opens the first). Test: type \"fish\" in the box at the top of the window.", },
    { "n", "Debug / Developer button at the bottom of the menu under a thin line (it replaces the Dev tools entry in the list). It reads Developer while Dev mode is on and Debug while only Debug mode is on. Test: /am5 debug, look under the menu.", },
    { "c", "Rounded corners: the window itself, its title bar and every card now have soft see-through corners (a small new picture, Core\\corner.tga). The window colour is a touch bluer, like the mock-up, and the title bar is no longer brown.", },
    { "f", "Azeroth Mentor 4.6 still on: the login notice now also notices 4.6 by its /mn command and no longer needs the game's AddOns helper to exist, and it prints one line in chat as well as showing the card. Test: log in with 4.6 enabled; you should see the chat line and the card.", },
  } },
  { v = "5.0.0-beta340", lines = {
    { "c", "Home cards are quieter, like the prism mock-up: a faint tint of the area colour with a thin outline instead of the strong coloured fill and the bar down the left side, and a softer icon chip. Only Home changes; the other pages keep their look. Test: open Home next to the prism mock-up.", },
  } },
  { v = "5.0.0-beta339", lines = {
    { "n", "Dev > Defaults: a search box next to the tabs. It looks at every tab and matches an area's name or the name of any value in it (type \"size\" and every area with a size setting appears). Clear it to go back to the tabs. Test: type \"opacity\" in Dev tools > Defaults.", },
    { "f", "Dev > Defaults: the bottom buttons (Copy all defaults, Apply all, Clear all) no longer sit on the window's edge; they have a proper margin and even spacing.", },
  } },
  { v = "5.0.0-beta338", lines = {
    { "n", "Name marks now have colour options: a colour for party and raid, friends, Battle.net friends and guild (Settings > Nameplates > Name marks). They start as the game's own colours: its party and guild chat colours and its friends-list colours. Test: Settings > Nameplates > Name marks, pick a colour and watch the Live preview.", },
    { "c", "Party arrows no longer fade by default: \"Faded arrow opacity\" now starts at 100 (no fade). Lower it, and set the distance, if you want arrows to dim when someone is close. Test: stand next to a group member; the arrow stays solid.", },
  } },
  { v = "5.0.0-beta337", lines = {
    { "c", "Home now matches the prism design: the greeting is one rounded card (chip, \"Hello, name\", level, class and place, and \"To level N\" with the percentage and a wider bar on the right); the Today pills are gone; Next steps are two-line rows with the area icon (what, then where); the shortcut tiles use the vertical prism layout with a big number top right, live information in the area colour (talent points to spend, your current zone) and a thin bag-fill bar on Bags; Did you know? is a green card with dots and < > to flick through the tips. Test: open Home and compare with the prism mock-up; click the < > on the green card.", },
    { "n", "Not live yet on the Home tiles (they need their feature's data, which Home does not load): What to press key count, Gear upgrades, Dungeons, Professions best skill, Keybinds and vendor counts. They keep their short descriptions.", },
  } },
  { v = "5.0.0-beta336", lines = {
    { "n", "Shipped defaults updated from your saved settings: the dock's look and its screen spot (saved as a share of the screen, so it lands in the same place on any screen size) are built in, next to Fishing and the look. An existing install gets the dock put back once; a new install starts with it. Test (other character or install): the dock appears at the same relative spot with Small icons.", },
  } },
  { v = "5.0.0-beta335", lines = {
    { "c", "Dev > Defaults: the green tick now means \"you changed this\": a value that differs from the normal value the code ships turns green, a value still at its normal value stays plain. (It used to compare against the saved default.) Test: Dev tools > Defaults > Windows > Dock; Spacing 4 and Icon size Small are green, untouched values are plain.", },
  } },
  { v = "5.0.0-beta334", lines = {
    { "c", "Dev > Defaults: the tick beside each value now shows how the saved default compares with now: green = same as the default, amber = Apply would change it, plain = no default for it. The two value columns fit inside the window, the page counter no longer sits on the buttons, and the read-only lines have the same spacing as the rest.", },
    { "c", "Dev > Defaults: Apply now tells you what happened: a green line lists every value it changed (\"Size: 1 -> 1.2\"), says \"already matches\" when nothing changed, or says there is no saved default yet and to press Save default (that was your case: the Dock had no saved default, so Apply had nothing to apply). Test: Dev tools > Defaults > Dock, change Spacing, press Apply.", },
    { "f", "Dev > Defaults: the dock's stack switch was labelled \"Stacked cards off\" with a tick meaning on; it now reads \"Stack cards\".", },
  } },
  { v = "5.0.0-beta333", lines = {
    { "c", "Dev > Defaults: the Resets button now says what it means. \"Resets: PENDING (last shipped b311)\" = you flagged a new reset and it goes out with the next build you ship; \"shipped bNNN\" = that reset is already in a build; \"off\" = none. Test: Dev tools > Defaults > Dock, click Resets off then on; it reads PENDING.", },
  } },
  { v = "5.0.0-beta332", lines = {
    { "f", "Defaults: a shipped default only touches what it actually covers. Before, an update also wiped dock values the default did not mention (icon size, spacing, direction), which is why your dock changed. The dock's look (size, spacing, direction, title bar, auto-fit) is shipped; its position is not yet, because it was saved in screen pixels and would land in a different place on another screen. Defaults now save the dock's spot as a share of the screen. Re-save the dock default on your PC (Dev tools > Defaults > Dock > Save default) and the spot can ship too.", },
    { "f", "Party arrows: an arrow within 15 yards faded to 35% even with opacity at 1. That fade now has two settings in Places: \"Fade an arrow within (yards)\" (0 = never) and \"Faded arrow opacity (%)\" (100 = no fade). Test: stand within 15 yards of a group member with the fade opacity at 100; the arrow stays solid.", },
  } },
  { v = "5.0.0-beta331", lines = {
    { "n", "First shipped defaults: the dock's position and size, the Fishing button settings and the look (Obsidian, class colour) are now built in. A new install starts with them; an existing install gets the dock put back to that spot once. Test (second character or install): the dock sits at the bottom and Defaults > Windows > Dock shows \"Resets: shipped b311\".", },
  } },
  { v = "5.0.0-beta330", lines = {
    { "c", "Sliders have a much higher ceiling. Window Size now goes from 30% to 400% (was 60% to 160%) in the ... options and in Defaults; every size, scale, width, height, font, spacing, length and thickness slider in the settings can go to three times its old maximum. Test: open the Party arrows window options and press + past 160%; drag a size slider in a feature's settings past its old end.", },
  } },
  { v = "5.0.0-beta329", lines = {
    { "c", "Dev > Defaults: the values under an area are now real controls with plain names: switches, sliders (Size, Opacity, Spacing), flat choices (Dock opens to the, Icon size) and colour swatches, each with a tick for \"include in the default\". Changing one here changes it live. Position values show as read-only lines. The values flow in two columns and page when long, and the area grid is shorter so the window stays on screen. Test: Dev tools > Defaults > Windows > Dock, move the Size slider, tick or untick a value, Save default.", },
  } },
  { v = "5.0.0-beta328", lines = {
    { "c", "Dev > Defaults: Pick now lists everything that can be changed. Features show every one of their settings with plain names (Combat text now appears with all its sizes and options; before, a feature that had not been opened yet showed nothing). Windows show Size, Opacity, Minimal, Icons only, Lock, Collapsed, Auto-fit, Title bar, Border, Background and Position; the Dock adds Opens, Icon size, Spacing, Tooltips, Badges, Cards off and Stack. Opening Defaults loads all the features once so their settings exist. Shipped defaults now load the feature they belong to before applying. Test: Dev tools > Defaults > Features > Combat text.", },
  } },
  { v = "5.0.0-beta327", lines = {
    { "c", "Dev: the Defaults window is reworked. It is now one compact window: tabs for Windows, Features and Other, a grid of areas (green dot = saved and same as now, yellow = differs, R = resets flagged), and under it the picked area's values with ticks plus Save default, Apply, Resets, Clear and Tick all / none. No more long list running off the screen. Test: Dev tools > Defaults, open the Windows tab, click Dock, untick values, Save default.", },
  } },
  { v = "5.0.0-beta326", lines = {
    { "c", "Professions > Can learn: First Aid, Fishing and Cooking are no longer labelled Secondary. They show \"Any time\", since you can learn them next to any two primary professions.", },
  } },
  { v = "5.0.0-beta325", lines = {
    { "n", "Dev: Defaults now has a Pick button on every row (dock, each window, each feature's settings, look, spot, snap). It lists every value of that area with a tick; only ticked values go into the default and get shipped or reset. The dock list now includes its stacked-cards switches, and there is a new row for the stacked cards' position. Test: Dev tools > Defaults > Pick on Dock, untick Stack cards, press Save default; the button then reads \"Pick 10\".", },
  } },
  { v = "5.0.0-beta324", lines = {
    { "c", "Dev: the Resets button now says where the flag stands: \"Resets: shipped b324\" once a build with your copied defaults is out (green), \"Resets: ON, not shipped\" before that, and \"changed since b324\" if you saved the default again afterwards. It updates itself from the installed build. Test: Dev tools > Defaults.", },
  } },
  { v = "5.0.0-beta323", lines = {
    { "f", "Addon manager: an addon you turned off could show as on again after the list refreshed. Your switch is now remembered until the game reports it itself, and the on/off reader also checks against loaded addons, so it no longer falls back to a guess. Test: turn an addon off, change a filter, press Read CPU, and confirm it stays off (\"Off after reload\").", },
    { "c", "Addon manager: a section header now shows the memory and CPU of everything in it, so a folded section still shows its cost.", },
  } },
  { v = "5.0.0-beta322", lines = {
    { "c", "Stacked cards are now one tidy unit. They are all the same width, and the first card of the stack has a fold button (\"[-] 6\": the number of cards in the stack). Click it and only the first card stays open while the others fold to just their titles; click again to open them all. Dragging any title still moves the whole stack. Test: open three or more cards, click [-] on the first card, then [+].", },
  } },
  { v = "5.0.0-beta321", lines = {
    { "n", "Combat, World, Gear, Me, Learn and Tools now look like the Professions page and the Settings prism. Each feature is a tile with its icon, name, what it does (its first function and how many more) and its status (On, Off, Other addon, Soon). Click a tile to light it: a live preview card of that feature opens at the right, with Open page, On / Off and Preview window under it. Click the lit tile again, or Open page, for the feature's own page. On a narrow window the tiles stay as before without the card. Test: Combat page, click different tiles and watch the card change.", },
  } },
  { v = "5.0.0-beta320", lines = {
    { "f", "Only the Supplies card had the stack button. Every dock card now stacks (Boosts, Alliance land, the craft cards, Rotation lab session, Last loot, Reminders and the rest), each with the three-bar button, Stacked in its ... options, and the dock's Stack cards switch. Test: open two or more cards: each title bar has the three-bar button and they hang under each other.", },
  } },
  { v = "5.0.0-beta319", lines = {
    { "n", "The Professions page now shows what you can still learn, under the professions you have: First Aid, Fishing and Cooking (secondary, no slot needed) and the primaries, each with its nearest Apprentice trainer on your side (the one in your zone when there is one). Click a tile to pin that trainer on your map. It counts your two primary slots and dims the primaries when both are used. Test: Professions page, scroll under your profession tiles: Can learn.", },
  } },
  { v = "5.0.0-beta318", lines = {
    { "c", "Stacking is now a button on the card itself, not only a line in the ... options: a small three-bar button in the card's title bar (as in 4.6). Three bars = the card is in the stack, click to pull it out; one bar = it is on its own, click to put it back. The ... options still has Stacked: On / Off and the dock's ... has Stack cards for all of them. Test: open two stackable cards (Supplies, Reminders): the three-bar button is on each title bar.", },
  } },
  { v = "5.0.0-beta317", lines = {
    { "c", "The Old 4.6 notice is no longer a tile on the Me page or a line in the setup. It is built in: while Azeroth Mentor 4.6 is still running beside 5, the card shows at every login (right-click snoozes it), and it simply stops once 4.6 is switched off. Setup presets can no longer switch it off. Test: with 4.6 ticked, log in: the card shows; Me page: no Old 4.6 notice tile.", },
  } },
  { v = "5.0.0-beta316", lines = {
    { "c", "The Move button is only on the main Mentor window now (it was on every window's title bar). Every other window is still moved by dragging its title; the group buttons, Arrange and Done are all inside Move. /am5 move also opens it. Test: open any window other than the main one: no Move button in its title bar; main window: Move opens the grid.", },
  } },
  { v = "5.0.0-beta315", lines = {
    { "n", "Stacked cards are back (from 4.6). Reminders, Supplies, Improve, Target, Last loot and Fight recap hang one under another in one column and move together: drag any of their titles and the whole stack goes. Each card's ... options has Stacked: On / Off to pull that card out (it keeps its own spot, a little off the stack) and put it back. The dock's ... options has Stack cards: On / Off for all of them. When a card closes or is snoozed the ones below move up. Not done yet: making every card in a stack the same width, as 4.6 did. Test: let two of those cards show at once (a supplies card and a reminders card), drag one title, then try Stacked in the ... options.", },
  } },
  { v = "5.0.0-beta314", lines = {
    { "n", "Move windows is much smaller. It no longer opens every window and card at once. It starts with nothing extra open (windows already on screen can be dragged by their title) and shows one button per group: Core, Combat, Gear and items, Professions, Helpers, Cards (and Dev tools in Debug mode), each showing how many are open, e.g. Combat 2/6. Click a group to open all of it, click again to close it, hover to see the names. Done puts back exactly what you had open. Test: Move on any title bar, click Cards, then Done.", },
    { "f", "After Move windows the dock cards stayed open and, after a reload, every card came back open instead of staying in the dock. Moving reopened each card and wiped the memory of the ones you had closed with the x or snoozed. Done now puts each card's closed / snoozed state back exactly as it was. Test: close a card with the x, use Move > Cards > Done, reload: it is still in the dock.", },
  } },
  { v = "5.0.0-beta313", lines = {
    { "f", "The dungeon boss bar showed \"Example: The Deadmines\" again and again after Move windows. Move opened the example as an on / off switch and never ended it, so closing Move early or opening it twice left it up. It is the built-in sample (the two ticked bosses are made up, not your run). Move windows now ends the example when you press Done, and does not show the bar when no example is running. Test: Move windows, Done: no dungeon bar left on screen.", },
  } },
  { v = "5.0.0-beta312", lines = {
    { "f", "The tooltips on Default and Resets in the ... options opened behind the options window, so its buttons showed through the text. They now open beside the window, in front. Test: ... on the dock (Dev mode), hover Default and Resets.", },
    { "f", "Show the log (Fishing), Show the card and Trainer window (Trainer) did nothing when the feature was off, handled by another addon or not for your character, because the card or window checked that itself and quietly stayed shut. A button you click now shows it. Test: Professions > Fishing > Show the log (the Fishing session panel opens, even with no pole), Me > Trainer > Show the card and Trainer window.", },
  } },
  { v = "5.0.0-beta311", lines = {
    { "c", "Default / Resets buttons in the ... options: clicking Default again saves it again and the button says Saved! for a second. Right-click clears the saved default. Both buttons have tooltips saying what they do and that a default only reaches other installs once you Copy all defaults and it ships. The once-only reset (players get it on the first run of a build, not on every update) is now checked in the build tests.", },
  } },
  { v = "5.0.0-beta310", lines = {
    { "f", "The buttons on a feature page (Show the log, Fishing key, Fishing guide, Test sounds, Trainer window and the rest) did nothing when the page said \"Not for your character\" or another addon was handling it, because the button only ran while the feature counted as on. Only Preview worked. A button you click now always runs, and loads what it needs first. Only features that are still Coming soon stay inactive. Test: Professions > Fishing > Test sounds / Fishing key / Fishing guide (Fishing is shown as not for your character on a non-fisher), and Me > Trainer > Trainer window.", },
  } },
  { v = "5.0.0-beta309", lines = {
    { "c", "The Debug / Dev colours changed from teal to magenta (the Dev tools tab, its page and Open test marks) and violet (Set default and Resets), because teal was too close to the World tab. No normal area uses magenta or violet. Not checked in game yet." },
  } },
  { v = "5.0.0-beta308", lines = {
    { "n", "Two levels instead of one. Debug mode (/am5 debug) is for testers such as Tam: it shows the Dev tools tab, the reports, test marks and the Debug tools, so they can send you reports. Dev mode is yours alone: Set default, Resets, the Defaults window, the data collector and unfinished features. A tester cannot turn Dev mode on without the code, so nothing he sets can become a default. Turning either off hides them again. Dev mode counts as Debug mode too. Not checked in game yet." },
    { "c", "Dev features have their own colours so they never pass for normal ones: teal for Debug mode (the Dev tools tab and page, Open test marks) and purple for Dev mode (Set default and Resets in the ... options, Set default on feature pages)." },
  } },
  { v = "5.0.0-beta307", lines = {
    { "c", "The ... options of the big menus (the main window, Rotation Lab, Test windows, Defaults, What's new, Settings-style windows, reports, guides, Debug windows and similar) no longer offer Minimal, Icons / titles only, Title bar or Content only. Those stay on cards, the dock, the trainer notebook and other small windows. Size, Opacity, Lock, Collapse, Reset (and Background / Border, except on the Rotation Lab) remain. A Minimal or Icons setting already saved on a big menu is cleared. Not checked in game yet." },
  } },
  { v = "5.0.0-beta306", lines = {
    { "n", "A new Azeroth Mentor mark: an open book under a four-point star. The dock's first tile uses it in your accent colour (it was a gem), and the addon list, the Esc menu button and the addon compartment use a full-colour gold version. Not checked in game yet; a changed icon file can need a full game restart, not just a reload, before the addon list shows it." },
  } },
  { v = "5.0.0-beta305", lines = {
    { "n", "The dock now has a title strip: \"Azeroth Mentor\" in your accent colour above the tiles (just \"AM\" when the dock is too narrow, for example when it opens up or down). Turn it off with Title bar in the dock's ... options. Not checked in game yet." },
  } },
  { v = "5.0.0-beta304", lines = {
    { "f", "Fix (from your screenshot, not checked in game yet): after beta303 the Rotation Lab still opened with its title bar and x gone, because it kept the Title bar: Off you had saved and only cleared it on the next change. It is cleared as the window is built now, so the title, Move, ... and x are back." },
  } },
  { v = "5.0.0-beta303", lines = {
    { "f", "Fix (from your screenshots, not checked in game yet): 1) the ... options popup could not be moved once open, and every click moved it back under its window; you can now drag it by its empty parts and it stays where you put it until you open it again. 2) The Rotation Lab has no Background, Border, Title bar or Content only switches any more: it draws its own full-size panels, so Background only changed a colour until something else changed, and Title bar Off covered its tabs. Any of them already saved on the Lab are cleared." },
  } },
  { v = "5.0.0-beta302", lines = {
    { "f", "Fix (from your screenshot of the Dock options, not checked in game yet): Background and Border in the Dock's ... options did nothing, because the dock draws itself and put its border back on every redraw. They now work on the dock. Title bar does not apply to the dock (it has none). I did not find the same fault in the other windows, which share one code path, but test Background / Border / Title bar / Content only on a normal window too." },
  } },
  { v = "5.0.0-beta301", lines = {
    { "c", "The test-mark prompts are part of Dev mode now. With Dev mode off you no longer get the \"Did it work?\" box after opening a window, and the Open test marks buttons on feature pages are hidden; with it on they all come back. Not checked in game yet." },
  } },
  { v = "5.0.0-beta300", lines = {
    { "c", "The Set default button in a window's ... options (Dev mode) now shows its state: \"Set default\" while no default is saved, \"Default: saved\" (lit) while the window still matches its saved default, and \"Default: changed\" when the window has moved or changed since, so you know to press it again. Not checked in game yet." },
  } },
  { v = "5.0.0-beta299", lines = {
    { "f", "Fix (from your screenshot of The Deadmines 2/8, not checked in game yet): that bar was the example the dungeon bar shows outside a dungeon (two bosses ticked off as sample data), not your run, and it stayed open for good. It is now titled \"Example: ...\" and closes by itself after 30 seconds. Your real kills only show inside the dungeon." },
  } },
  { v = "5.0.0-beta298", lines = {
    { "c", "Dev mode is now one switch: it is off by default. While it is off the Dev tools tab is gone from the menu and the Set default / Resets buttons in a window's ... options are gone; while it is on they show. Not checked in game yet." },
    { "f", "Fix (from your screenshot of the Dock options, not checked in game yet): Set default in a window's ... options did nothing when the tools folder was not loaded yet, and the Dock was not in the Defaults list at all. It now loads what it needs, includes the Dock, and says in chat what it saved." },
  } },
  { v = "5.0.0-beta297", lines = {
    { "n", "New: a card at login while Azeroth Mentor 4.6 is still running beside 5 (the AzerothMentor folder is not the small stub). It says how to turn 4.6 off and how to tidy old files. Test it on your own PC, where 4.6 is still on: Dev tools > Test requests, \"Old 4.6 notice\"; the Old 4.6 notice page > Show the card. It never shows for a 4.6 player who installed the new zip, because the stub loads no 4.6 code. Off switch: Settings > Old 4.6 notice." },
  } },
  { v = "5.0.0-beta296", lines = {
    { "c", "Upgrade-test build: the same as beta295, packaged as the Curse addon (folder AzerothMentor plus the small stub that keeps your 4.6 data name). Install it over 4.6, then open Debug tools > Migration report." },
  } },
  { v = "5.0.0-beta295", lines = {
    { "f", "Fix (from your Move windows test, not checked in game yet): the grid only listed cards that had already been on screen; a card that was closed, snoozed or never shown this session (Supplies, Boosts, First Aid and so on) was missing. Move windows now opens every card that exists so you can place it. The Trainer notebook was already there under its window title, What's training." },
  } },
  { v = "5.0.0-beta294", lines = {
    { "f", "Fix (from your screenshot, not checked in game yet): the Settings preview card only showed on sections whose features have a preview (Automation, Combat text, and so on), so General, Looks and dock, Cards and All features had none. They now show a sample card in your current theme and accent colour; on Cards it follows the first card's size and opacity." },
  } },
  { v = "5.0.0-beta293", lines = {
    { "f", "Fix (from your test marks, not checked in game yet): the Dev report's buttons (Dev mode: ON and others) ran past the right edge of the window; they now wrap inside it. In the Move windows grid, the Party arrows, Trainer notebook and Graphics monitor windows, and every card that exists, are now included. What's new: your earlier entries are sorted into New, Changed and Fixed (my recent ones were all filed as Changed). Not done yet: the Fishing key window 'change' mark has no note, so tell me what to change." },
  } },
  { v = "5.0.0-beta292", lines = {
    { "f", "Fix (from your error report, not checked in game yet): 1) the new Background / Border / Title bar buttons in a window's ... popup failed with 'Cannot anchor to itself' (I kept the wrong frame on screen); the popup is now kept on screen next to the window. 2) The talent window search compared the size of a protected game frame, which is a hidden value; it now skips those safely." },
  } },
  { v = "5.0.0-beta291", lines = {
    { "f", "Fix (from your report on the group roll window, not checked in game yet): a roll you had not chosen on was removed the moment the game ended it, so you never saw the winner. It now stays up (for the 'keep open' seconds) and shows who won, or that everyone passed. The long 'How to roll' line wraps instead of running over the next line, and the game's own roll frame, which stayed visible under Mentor's window, is hidden while Mentor draws it. Not found yet: why the window looked extra large; if it still does, send a screenshot with the roll just started." },
  } },
  { v = "5.0.0-beta290", lines = {
    { "n", "New options on the ... button of EVERY window and card (not checked in game yet): Background on/off, Border on/off, Title bar on/off, and Content only (all three off, so the Party arrows can be just the arrows). With the title bar hidden you drag the window by its body and right-click it to open ... again; Reset this window brings everything back. Check: open ... on Party arrows and press Content only." },
  } },
  { v = "5.0.0-beta289", lines = {
    { "f", "Fix (from your Settings screenshot, not checked in game yet): the Settings page failed with 'Cannot anchor to itself' (my beta285 rebuild put the content area on itself instead of on the page), so Settings showed an error. Fixed. Also the Home pills (Bags 33/52, gold) were left showing on other pages; they now hide everywhere except Home. Because the beta285 rebuild never ran, the new layout has still not been seen in game; check it now." },
  } },
  { v = "5.0.0-beta288", lines = {
    { "f", "Fix (you could not move the Party arrows window, not checked in game yet): the window refreshed ten times a second and each refresh put it back at its saved spot, so a drag snapped back at once. A window no longer re-places itself while you are dragging it (every window, not only this one), and the Party arrows only resize when the number of rows or the width really changes. Check: drag the Party arrows by its title bar, or use Move." },
  } },
  { v = "5.0.0-beta287", lines = {
    { "f", "Fix (from your error report, not checked in game yet): Window.lua line 66 failed twice. A button that was not placed on the screen yet returns no position, and the label snap I added in beta278 asked for a number from nothing. It now treats that as 'no position yet' and falls back to the plain snap." },
  } },
  { v = "5.0.0-beta286", lines = {
    { "f", "Fix (from your error report, not checked in game yet): two errors repeating in your log. 1) The window's height fit asked a frame with no position for its size and failed (Shell.lua:1001); fixed. 2) The talent marks looked at game frames that addons are not allowed to touch (TalentMarks.lua:73, 180 times) and searched the whole screen for the talent window every second, which also fed your slow frames and fast-growing memory; it now skips those frames and scans at most once every 5 seconds. Check: Debug tools > Errors should stop growing." },
  } },
  { v = "5.0.0-beta285", lines = {
    { "c", "Settings rebuilt to the 3B Prism layout (not checked in game yet; this is a big change, so check it first): the Settings page makes the window wider; the sections are a list down the left with icons; the features sit in cards in the middle; and where a feature has a live preview it is its own card on the right, tall enough to show everything. Cards, tiles and the preview card have slightly rounded corners. Tabs inside a card sit on one strip. Detect on every card is a two-part choice, Auto or Off. The Place choices on the nameplate icons show an arrow. Not done: Detect has no third 'Always' part (it would only be the same as turning the feature off), and the tabs inside a card have no icons because the tab names are free text. If a page now looks wrong, send a screenshot of that section." },
  } },
  { v = "5.0.0-beta284", lines = {
    { "c", "Looks (not checked in game yet), shared by every settings panel: section names in the accent colour, thicker sliders with an accent-edged knob, and text boxes with a thin outline so they read as fields. Name any page or window that still looks old and I will rework that one specifically." },
  } },
  { v = "5.0.0-beta283", lines = {
    { "c", "Looks (not checked in game yet): every tick box in every settings panel shows a bright label when it is on and a dimmed one when it is off, and a soft highlight under the mouse, so a long list is readable at a glance. This is shared code, so it applies to all settings everywhere." },
  } },
  { v = "5.0.0-beta282", lines = {
    { "n", "Pages (not checked in game yet): the Pinned page is real now. Open any feature and press Pin (next to Enabled); it gets a tile on Pinned that opens it, and Unpin removes it. The Dev tools page is tiles with an icon each instead of a wall of buttons; hover a tile for what it does. Tell me which other pages or tabs still look old and I will rework those next." },
  } },
  { v = "5.0.0-beta281", lines = {
    { "c", "Looks (not checked in game yet): Settings feature panels have a tinted strip behind their title and a full-width rule under it in the area colour; the section headings (General, Looks and dock...) sit on the same kind of soft band. If you want a different part of Settings reworked, send a screenshot of it." },
  } },
  { v = "5.0.0-beta280", lines = {
    { "f", "Fix attempt (you said the core window will not open after beta279; the cause is not found yet): a page that fails to draw now shows its own error text inside the window instead of stopping the window from opening, and a button label that fails can no longer stop a window being built. If the window opens and a page shows 'This page hit an error', send me that text. If it still will not open, type /am5 debug and send me what the Errors window says." },
  } },
  { v = "5.0.0-beta279", lines = {
    { "c", "Looks (from your Home, Me and Tools screenshots, not checked in game yet): every tile and every settings panel has a coloured edge down its left side in its area colour. Home: the shortcut tiles use the bigger icon-left layout like the area pages, and a Today band of pills sits under the greeting (bags, unspent talent points, gold, resting). Settings: each section button has an icon. Tools page: the line under the title was a copy of Combat's, now it describes Tools. Long tile names (Error collector and problems) stay on one line and no longer run into the On line." },
  } },
  { v = "5.0.0-beta278", lines = {
    { "f", "Fix (from your Professions screenshot, not checked in game yet): on each profession tile the rank (90/150) sat on top of the line below the name. It now sits on the name's line, and the description has the full width under it." },
    { "f", "Fix (from your screenshot of the Open Professions button, not checked in game yet): button text was still soft. The label now lines up with the pixels of the screen itself, not just the button, so a button sitting on a half pixel no longer blurs its text. It re-aligns whenever the button is shown or resized." },
  } },
  { v = "5.0.0-beta277", lines = {
    { "c", "Boosts card (from your screenshot, not checked in game yet): every line now shows the item's icon. New lines for plain food and bandages (health below 90%, out of a fight), drink (mana below 90%, mana classes only), healing potions (below 60%) and mana potions (below 50%). Each has its own on/off under Boosts > Kinds. Check: take a little damage with food in your bags and look at the card; run Debug tools > Test requests > Boosts report." },
  } },
  { v = "5.0.0-beta276", lines = {
    { "f", "Fix (from your screenshot of the First Aid card, not checked in game yet): button text looked blurry. Labels were centred on half pixels sideways and the snap ignored the window's scale. Every button label now sits on whole screen pixels at its window's scale. If it is still soft on a card, set that card's size to 100% in its options and tell me." },
  } },
  { v = "5.0.0-beta275", lines = {
    { "f", "Fix (from your screenshot of the disenchant tint, not checked in game yet): everything showed the red X, even gloves the tooltip calls Disenchantable. Cause: the shared item lookup only kept the first 4 of the 13 answers the game gives (name, link, quality, item level), so the item type and where it is worn were always missing and no item counted as disenchantable. It keeps all 13 now. This lookup is used by the Disenchant advice, the item and gear tooltips and the bag marks, so lines that depended on the item type or slot may now appear where they were missing. Check: click Disenchant and look at your bags: gear and weapons of green quality or better should be blue with DE." },
  } },
  { v = "5.0.0-beta274", lines = {
    { "c", "Features that are not for your character are not listed any more (a Warlock no longer sees the Beast notebook, from your screenshot), on the area pages and in Settings. They come back on a character they fit." },
    { "f", "Fix for the bag marks (from your test of beta272, not checked in game yet): your Inventory window is built of several frames, one per section (Pinned, Trade Goods, Miscellaneous, Junk ...), and Mentor only learned the section you hovered, so most items got no arrow, coin, AH coin or disenchant tint. Now the first hover (or the start of a Disenchant click) also scans every frame for the other sections, and a bag add-on window is rescanned whenever it is the only bag on screen. Everything that cannot be disenchanted gets the red X while Disenchant waits. These bag marks (arrow, coin for junk / vendor / Auction House, disenchant tint) were all in 4.6 and are all ported; until now they were only drawn on the game's own bag frames. Check: Debug tools > Bag check (how many bag frames Mentor knows: your Inventory should show about one per section)." },
    { "c", "Professions page (3D, not checked in game yet): a tile for every profession your character has, with its icon, rank, a bar towards the maximum and what to do now (Craft X x12, or Train X at skill N). Click one to open that profession's tab in the Professions window; Fishing opens its own page. An All professions tile opens the overview. Under the tiles: buttons for Craftable now, Disenchant advice and Fishing." },
  } },
  { v = "5.0.0-beta273", lines = {
    { "c", "Rotation Lab: every tab has pictures now, not only Charts (not checked in game yet): Session (stat tiles and the steps as a numbered list with icons and tags), Status and Rules learned (tiles for how the tests came out, bars for each test), Spells (damage per cast bars with spell icons, counts of spells with damage, quiet and never cast), Mana and wand (tiles, a low-mana against others bar, damage per mana), Data and Recording (tiles and a column chart of your fights), Rules now and Gear (tiles). The text each tab always had is still there under the pictures as Details, and Copy this page still copies it. Nothing new is measured and no rule changes." },
  } },
  { v = "5.0.0-beta272", lines = {
    { "c", "Bag icons (from your screenshot of the Inventory window, not checked in game yet): the upgrade arrow and the sell coin were only drawn on the game's own bag frames, so a bag add-on's window (the sorted Inventory in your screenshot, EllesmereUI, Bagnon, ElvUI ...) got nothing. Ported from the 4.6 bag pass: Mentor looks once at every frame for visible bag slot buttons (in small slices, no hitch), remembers the frames that hold them, and learns a new one the moment you hover a bag item; opening the bags repaints a moment later because add-ons fill their slots late. Marks now sit on a small frame above each button so the add-on's art cannot cover them." },
    { "c", "Disenchant tint on bag items (ported from 4.6.154, not checked in game yet): click Disenchant (or Prospecting, Milling) and while the game waits for an item every bag item is tinted, blue with DE (PR, MI) = it can be done to it, red with X = it can not. Switch: Settings > Gear upgrades > Bags > Tint bag items while Disenchant waits. Its watch registers only after the bags were first painted, never at login. Check: Debug tools > Bag check (shows how many other bag windows Mentor found)." },
  } },
  { v = "5.0.0-beta271", lines = {
    { "f", "Fix: the Rotation Lab did not open in beta269 (the Charts tab called a helper that does not exist outside the lab files). The icons are read directly now, and a chart problem can no longer keep the window from opening: it prints one line instead." },
  } },
  { v = "5.0.0-beta270", lines = {
    { "c", "Things Mentor can do by itself: each row now shows when another addon already does the same job (not checked in game yet). A green check and its name means the addon does it now (read from its own settings for EllesmereUIQoL and Polestar, so a job it has switched off is not counted); a blue i means an addon that can do it is installed but not doing it. Covers sell junk, repair, accept friends' invites and accept and turn in quests. Ported from the 4.6 Detect list. Check: Settings > General > Things Mentor does by itself." },
  } },
  { v = "5.0.0-beta269", lines = {
    { "n", "Rotation Lab: a new Charts tab, now the first tab (not checked in game yet). Bars for each test (damage per second with the spell against without it, with the spell's icon, the verdict and the fight count; a progress bar while a test is still collecting), damage per mana as bars with icons, best first, and a column chart of your last 30 fights with the average line. It draws the lab's own numbers; nothing new is measured and no rule changes. Check: open the Lab, tab Charts. If a chart is empty it says what is missing." },
  } },
  { v = "5.0.0-beta268", lines = {
    { "c", "Rotation Lab window, better looking (not checked in game yet; the lab itself is unchanged): the tabs fit the window width (the right-hand column no longer runs off the edge), a status line under them shows whether the lab is running and whether recording is on, headings and the numbered lists are coloured (the accent colour and a dim number), and the heavy game scroll bar is replaced by the same thin bar as Settings. Copy this page still copies plain text." },
  } },
  { v = "5.0.0-beta267", lines = {
    { "c", "Better looking feature tiles on the area pages (not checked in game yet): a bigger icon on the left with the name and status beside it, shorter tiles so more fit, the status in its own colour (dim when the feature is off), and the tile outline lights up under the mouse (also on the Home tiles)." },
  } },
  { v = "5.0.0-beta266", lines = {
    { "c", "Area page tiles (from your screenshots of beta265): the feature name sat on top of its icon. The tiles are taller now so the icon is on its own line above the name and status." },
  } },
  { v = "5.0.0-beta265", lines = {
    { "c", "Every page of the main window now has the same head: the area's colour chip and icon beside the title and its line. That covers a feature's own page (Combat > Enemy alerts and so on), Professions, Settings, Dev tools and Pinned (not checked in game yet)." },
  } },
  { v = "5.0.0-beta264", lines = {
    { "c", "Looks of the area pages (Combat, World, Gear, Me, Learn, Tools and so on; not checked in game yet): each page now has its colour chip and icon beside the title, and its features are tiles like Home (the feature's own icon, its name, its status, and Off when you switched it off) in columns, instead of a plain list of rows. Click a tile to open that feature's page. Professions tiles that are not moved in yet say Coming soon instead of Blank." },
  } },
  { v = "5.0.0-beta263", lines = {
    { "n", "Upgrade test build: the same as beta262, packaged with the AzerothMentor stub folder so it can be installed over 4.6. After the first login, open Debug tools > Migration report." },
  } },
  { v = "5.0.0-beta262", lines = {
    { "n", "New check: Debug tools > Settings check. Open Settings once, then press it: it lists every Settings section with its features (on/off, status, how many settings, detect) and every card (on/off, snoozed, size, opacity), in the copy window. Send me that text if a section looks wrong or empty." },
  } },
  { v = "5.0.0-beta261", lines = {
    { "c", "Settings > Looks and dock now has a Cards row (jumps to the Cards tab) and a Show the dock button, in case the dock was hidden (not checked in game yet)." },
  } },
  { v = "5.0.0-beta260", lines = {
    { "c", "Settings > General now also opens Setup (restart it any time) and the list of things Mentor does by itself (not checked in game yet)." },
  } },
  { v = "5.0.0-beta259", lines = {
    { "c", "Settings has a new Cards tab (not checked in game yet): every card in one list, each with On/Off, Snooze/Wake, and Size and Opacity buttons that change the card at once. Cards appear in the list once they have shown at least once this session." },
  } },
  { v = "5.0.0-beta258", lines = {
    { "c", "Settings sections, fuller (not checked in game yet): Tooltips now holds every feature that adds lines to a tooltip (creature tooltips, tooltip at the cursor, items and bags, gear upgrades, vendor plans, disenchant advice, best for you, account items, track materials, beast notebook, pet care), and Automation holds the things Mentor does by itself (what it does by itself, quality of life, small helpers, mana drink macro, macro ranks, Esc menu button, launcher ring). Each feature panel has a - / + button to fold it; a long section starts with its first two features open and the rest folded, and your choice is remembered." },
  } },
  { v = "5.0.0-beta257", lines = {
    { "c", "Menu character strip (the picked 3A design; not checked in game yet): the bottom of the left menu shows your class icon, name and level (just the class icon in the icon-only menu). Click it to open Me; hover for the full line." },
  } },
  { v = "5.0.0-beta256", lines = {
    { "c", "Home, round 3 (the picked 3A design; not checked in game yet): the area tiles are replaced by shortcut tiles, each with its own icon and a number where there is one: What to press, Talents (points to spend), Bags (used of total), Gear, Where to quest, Dungeons, Professions, Keybinds and Gear worth buying. Each opens that feature's page. The areas themselves stay in the menu on the left. A Did you know? tile (two tiles wide, a new tip each day) closes the grid. A shortcut whose feature is not installed is left out." },
  } },
  { v = "5.0.0-beta255", lines = {
    { "f", "Settings live preview not moving (from your screenshot: the Combat text preview was a still box): the moving preview only knew how to draw inside its own preview window, so in the Settings panel it stopped at once. Previews can now draw in the Settings panel, so the Combat text lines rise, arc or fall there with your direction, seconds, fade, icon and colour settings. The other previews are still pictures that redraw on every change." },
  } },
  { v = "5.0.0-beta254", lines = {
    { "f", "Settings live preview not showing (from your screenshot: the space was reserved but empty): a later line hid the preview panel right after it was shown. Fixed." },
  } },
  { v = "5.0.0-beta253", lines = {
    { "c", "Settings live preview (from your screenshot: you had to scroll to see the preview): the Live preview is now pinned above the settings, so it stays in view while the settings scroll under it and you can change a setting and watch it at once. It is cut at 150 px if a preview is taller." },
  } },
  { v = "5.0.0-beta252", lines = {
    { "c", "Settings page, round 4 (Prism 3B; not checked in game yet): (1) a Live preview panel at the end of each section that has a feature with a preview (Tooltips, Nameplates, Combat text, Professions, Automation): it is the same preview the Preview button opens, drawn with the real code inside the panel, and it redraws after every change you make; (2) a green line under the section strip when another addon that does the same job is loaded and Detect is on, for example Platynator found: Nameplates stands aside. Both appear only when they apply." },
  } },
  { v = "5.0.0-beta251", lines = {
    { "f", "ERROR FIX (from your report: 49452 errors, Events.lua line 23, frame rate down): when a handler removed handlers of the same event while that event was running, the list being walked shifted and the next slot came up empty, an error every time. The hook retry added in beta243 does exactly that. Removal now builds a new list, so a running event never sees it change, and an empty slot is skipped. If Errors caught is not 0 after this, send the Errors report." },
  } },
  { v = "5.0.0-beta250", lines = {
    { "n", "Scroll bar (from your request; not checked in game yet): the Settings sections and the feature pages now have a thin scroll bar on the right edge with a thumb you can drag (the mouse wheel still works). It hides when everything fits." },
  } },
  { v = "5.0.0-beta249", lines = {
    { "f", "Settings window still growing (from your report; not checked in game yet): the scroll area reaches the bottom edge of the window, and the window height-fit adds a 10 px margin whenever something touches that edge, so each click added 10 px. Scroll areas are now left out of the height measurement completely, so the window stays at its normal height and the page scrolls." },
  } },
  { v = "5.0.0-beta248", lines = {
    { "c", "Settings page, round 3 (Prism 3B; not checked in game yet): a Reset button next to the filters puts every setting of the features in the section you are looking at back to its default (click twice: it says Sure? first). Each feature panel that has a Detect option now shows it at the top of the panel, as a switch with a tooltip naming the addons it looks for. A new Looks and dock section opens Themes and accent colour and the Dock options (size, spacing, tooltips)." },
  } },
  { v = "5.0.0-beta247", lines = {
    { "f", "Settings window growing (from your screenshots; not checked in game yet): every click on a section made the window a bit taller, because the window measured the scroll area's hidden content below the visible frame. It now ignores what is inside a scroll area, so the window stays its normal height and the section scrolls with the mouse wheel. The same fix covers the feature pages." },
  } },
  { v = "5.0.0-beta246", lines = {
    { "c", "Settings page, round 2 (Prism 3B; not checked in game yet): under the search row there is now a strip of sections (General, Tooltips, Nameplates, Combat text, Professions, Automation, All features). Each section shows its features as panels: a coloured chip, the feature name, a 3 px rule, a Page button (the full page), an On/Off switch, and the feature's own settings drawn right in the panel (with its tabs), so you can change them without opening the page. The section scrolls with the mouse wheel. General keeps Themes and What's new; All features is the grouped list from last round. Still not in: the Reset button, the Detect box, and a Cards & Dock and a Looks & theme panel." },
  } },
  { v = "5.0.0-beta245", lines = {
    { "c", "Settings page, round 1 of the Prism design (3B; not checked in game yet): the search box and the All / Changed / Off filters are now one compact row, so the list starts higher. The features are grouped into sections (General, then Combat, World, Gear, Professions, Me, Learn, Tools and so on), each with its coloured icon chip, a title in that colour and a rule, instead of one alphabetical list. Sliders on every settings page show their value in the accent colour, with a thicker track and a bigger knob. Not in yet: the left list of settings sections with the three-column panels, the Reset button, and the Detect box." },
  } },
  { v = "5.0.0-beta244", lines = {
    { "f", "FREEZE FIX (you reported the game freezing after beta243): the retry that hooks a game window which does not exist yet at login registered itself again on every add-on load, so the number of handlers doubled each time and the game stalled. It now registers once. Talent marks (from your screenshot: gone again when the Talents window was opened normally; not checked in game yet): Mentor now hooks the game's Talents window itself (PlayerSpellsFrame and the older talent frames) as well as the toggle functions, so the marks start whenever the window shows, however it was opened. Frames that do not exist yet are hooked when their game add-on loads. If it still does not paint on open, run Talents check and send the second line." },
  } },
  { v = "5.0.0-beta243", lines = {
    { "f", "Talent marks (from your Talents check and screenshot: the marks only appeared after running the check, and stayed on screen after you closed the game's Talents window; not checked in game yet). The game's talent toggle can be defined later than login (its game add-on loads when first needed), so Mentor missed it and never started: toggles that do not exist yet are now hooked when their game add-on loads. The marks also looked at whether the window was shown instead of visible, so a window hidden through its parent kept them up; they now check visibility, and while marks are up Mentor looks once a second and removes them when no talent window is visible." },
  } },
  { v = "5.0.0-beta242", lines = {
    { "n", "Talent marks (from your Talents check: the game's window was open but nothing had painted): Talents check now starts the marks and paints them right then, and says why if it stopped (marks off, in combat, no build, no class data). Open the game's Talents window, run Talents check, and send me the second line." },
  } },
  { v = "5.0.0-beta241", lines = {
    { "c", "Me icon (from your screenshot; not checked in game yet): the Me entry in the menu and on Home now shows your class icon (the Warlock icon for a Warlock) instead of the shield." },
  } },
  { v = "5.0.0-beta240", lines = {
    { "f", "Talent marks (from your screenshot, where the marks did not show on the game's Talents window; not checked in game yet): the marks only looked for the talent window under a fixed list of names. If none of them is open, they now find the open window by its \"Unspent Talents\" text and mark that one. Run Talents check (Talents module > actions) after opening the game's Talents window: it now says which window it found and how many talents it marked." },
  } },
  { v = "5.0.0-beta239", lines = {
    { "c", "Home look, round 2 (from your two design screenshots; not checked in game yet): the chips in the left menu and on the tiles now show an icon for each area instead of a letter, the area tiles have a short line under the name again (the full description is still the tooltip), and Next steps shows at most 4 rows, the last one saying how many more there are, so it no longer takes over the page. Still not in: the design's wide 5-column layout, the Today and Did you know? bands, the small shortcut tiles (What to press, Talents, Keybinds) and the character strip at the bottom of the menu." },
  } },
  { v = "5.0.0-beta238", lines = {
    { "c", "Home look (the picked 3A design; not checked in game yet): the greeting now has an accent chip, your name, the level line and an XP bar with the percent (no bar at the top level). Next steps is a card with its count at the top right and one row per step, each with a dot in the colour of the area it leads to (mail, Lab, bags, talents, class quest, zone, dungeon); the card is as tall as its rows. The area tiles are tinted in their own colour with a thin outline, the icon chip at the top left, the name at the bottom left, and a number at the top right where there is one (Gear shows your bags, like 50/58). The tile descriptions are no longer printed on the tile; hover a tile to read them. The Professions page tiles keep their text." },
  } },
  { v = "5.0.0-beta237", lines = {
    { "c", "Professions card (from your screenshot; not checked in game yet): the side card beside the profession window now has the profession's name as its title (Fishing, Alchemy and so on) with the profession's icon next to it, instead of \"Professions: next\". The first line under it shows just your skill, for example Skill 133/150." },
  } },
  { v = "5.0.0-beta236", lines = {
    { "f", "Window and card colours (from your screenshot; not checked in game yet): every window and card drew its 1 px outline texture OVER its body instead of under it, so cards were tinted all over with your accent (purple for a Warlock) and plain windows were the lighter outline grey. The outline now sits under the body, so windows and cards use the real, darker theme background with just the thin outline (accent on cards) and the tinted title bar. This changes every window made by Mentor." },
  } },
  { v = "5.0.0-beta235", lines = {
    { "n", "Trainer notebook (from your Trainer check, not checked in game yet): your notebook only held the 4 spells available now, so Learned, Coming soon and Not yet available stayed empty. The scan now opens every collapsed heading in the trainer list before it reads it, and the Trainer check shows how many spells the list holds per status (available, unavailable, used) and the three trainer filters. Open your class trainer, press Trainer check, and send me the new line starting By status." },
  } },
  { v = "5.0.0-beta234", lines = {
    { "c", "Look (from your screenshot; not checked in game yet): the Trainer window and the Lessons list are now as tall as their rows (6 to 18 rows) instead of a fixed height with empty space, and their section bands are softer. Note for the design: your design canvas has no mockup of a list window, so these two follow the shared window look (title bar, gear popup, theme and accent) and nothing more specific." },
  } },
  { v = "5.0.0-beta233", lines = {
    { "c", "Look: the Trainer window and the Lessons list now follow your theme and accent (search box, text, dim text, section bands, the number of rows repaint when you change them; not checked in game yet). Before, they used fixed dark colours. The green, gold, blue and orange state colours stay the same in every theme on purpose." },
    { "c", "Dock spacing: your 4.6 spacing of 4 now carries over (migration step 8); 5.0's default is 5. Found while checking the dock look: 4.6 never drew names under the dock icons (its own code has them switched off, names are in the tooltip), so there is nothing to port for that. The compact-cards and icon-tint switches are replaced by the picked 3C Prism cards, which tint the icon with your accent already." },
  } },
  { v = "5.0.0-beta232", lines = {
    { "n", "Fix found by auditing the data your Migration report said was too big to keep (not checked in game yet): six one-time imports of 4.6 data (your own reminders, levels ahead for the dungeon drops, the Hunter beast notebook, the loot roll look, small helpers and account items) read only a size-capped copy, so on a big 4.6 file they found nothing and marked themselves done. They now read the 4.6 file itself, and the migration (step 7) lets each run once more where it found nothing. They only fill what is still empty." },
    { "n", "Also carried over now: places you found (Places > the ones marked found by you) and the vendors you had opened. Not carried on purpose: the 4.6 pinned pages (5.0 has no page pinning yet), the 4.6 tips you had snoozed, and the grimoire list (5.0 reads your spellbook again). Check: Debug tools > Migration report after the next login." },
  } },
  { v = "5.0.0-beta231", lines = {
    { "n", "Wrong-stats line now says what to do (the 4.6 advice, not checked in game yet): it names the best item in your bags for that slot (with about how much better) or says nothing in your bags fits yet. The gear compare loads only when a worn piece really has wrong stats." },
    { "n", "Checked while looking: the lesson trigger multipack is never fired in 4.6 either, and the kill-order lesson waits for the 4.6 Learn > Kill order page, which 5.0 has no page for, so both stay quiet on purpose." },
  } },
  { v = "5.0.0-beta230", lines = {
    { "n", "Launcher ring, two 4.6 behaviours back (not checked in game yet): the ring now also opens when you press Shift while the mouse is already on the AM button of the dock (it starts listening for Shift from your first hover on that button, not at login), and the Shift debug ring now lists the Rotation Lab options (when the lab is on) next to the debug switches, each a switch you can flip. Not ported: picking which switches the debug ring shows, and Shift-opening the debug ring when Shift is pressed after you are already over the bug icon or reload button." },
  } },
  { v = "5.0.0-beta229", lines = {
    { "n", "New: Lessons list (ported from the 4.6 Learn page; not checked in game yet). Did you know? > Lessons list opens a window with every lesson by chapter and what you have done with it (New, Shown 2x, Done, Known). Click a lesson to show it now, right-click to mark it known or bring it back, search by word." },
    { "n", "New: two dock options in the cog (ported from the 4.6 dock settings; not checked in game yet): Spacing (the gap between dock icons: 2, 5 or 8) and Tooltips (Full or Short, which leaves out the card's lines). Your 4.6 spacing and tooltip choices carry over on the next login. Not ported: icon names under the dock icons (coming soon), the compact-cards and icon-tint switches, and a separate card text size (each window's own Size option does that now)." },
  } },
  { v = "5.0.0-beta228", lines = {
    { "n", "More lesson triggers (ported from the 4.6 lessons; not checked in game yet): lessons now also wait for a green item, a loot window, a reputation change, a loot roll, resting in an inn, a whisper (and a warning for whispers that look like gold sellers), and low mana after a fight. Lessons you already did are marked done when you open the auction house, bank, mailbox, flight map or a profession window, talk to a trainer, whisper someone, move, come back from a ghost, sell junk, repair, join a guild, add a friend or buy a bag. Each of these events is only listened to until its lesson is done, and none starts until 12 seconds after login. Differences: low mana is checked when a fight ends, not during it; the lesson that waits for the kill-order tip is not ported yet. Check: Debug tools > Did you know? report (it shows queued and done lessons)." },
  } },
  { v = "5.0.0-beta227", lines = {
    { "n", "New: Supplies card (ported from the 4.6 supply check; not checked in game yet). One docked card for low food, water (mana classes), ammo (Hunter), bandages (once you can make them), class reagents (Holy Candle, Flash Powder, Ankh...), bag space and worn-gear repair. It looks when you open a vendor, when you rest in an inn or city, and a moment after your bags change. Each line type has its own on/off in the card's options; the whole card is Settings > Checks and reminders > Supplies. Right-click snoozes. Run Debug tools > Supplies report to see what it counted." },
    { "n", "New: Wrong-stats line on the Reminders card (ported from the 4.6 Reminders; not checked in game yet). For each worn piece whose stats your class does not use (a Mage in Strength gear, a Warrior in Intellect gear) it names the slot, the item, the stats and what your class wants. Hybrid classes are left alone, as in 4.6. Not ported: the 4.6 advice that names the better item in your bags (coming soon); the line says what to look for instead." },
  } },
  { v = "5.0.0-beta226", lines = {
    { "n", "New: the Trainer window (ported from the 4.6 Mentor Trainer window; not checked in game yet). A compact list of what your class trainer teaches, from your own trainer notebook: Available now in learning order with the cost, Coming soon, Not yet available, and Learned and Ignored (folded). Search box, right-click a spell to ignore it, shift-click to link it. Open it from the new tab on the spellbook, or with Trainer > Trainer window. Settings > Trainer > Window: the window, open it with my class trainer (off by default), the spellbook tab, and how many levels ahead counts as Coming soon. Your 4.6 trainer window settings carry over on the next login (the ignored spells do not: 4.6 and 5.0 name spells differently). Open your class trainer once so the notebook has something to list. Check: Trainer > Trainer check." },
  } },
  { v = "5.0.0-beta225", lines = {
    { "n", "The fight recap card, when you die, now gives the death tip written for your class (ported from the 4.6 recap; not checked in game yet), for example the Hunter, Mage and Druid ones, instead of only the general line. The class data loads only at that moment. Also from the audit: still not ported are the Mentor Trainer window (the spellbook-style list), the supply check at vendors and inns, and the wrong-stats gear line." },
  } },
  { v = "5.0.0-beta224", lines = {
    { "n", "Fix found by the 4.6-off audit (not checked in game yet): NPC icons and name marks decided '4.6 is installed' from the folder name alone. After the update, that folder is only a small stub that keeps your old saved data, so 5.0 would have stood down forever and shown no NPC icons or name marks. They now look for 4.6's own code instead. Also: the dock no longer sweeps every frame in the game looking for 4.6's dock when 4.6 is not running." },
  } },
  { v = "5.0.0-beta223", lines = {
    { "n", "Search and filters on the Settings page (new; not checked in game yet): type in the box to find any setting by its name, tip or tab. Each result says feature > tab: setting, and Open takes you to that feature's page on the right tab. The filters: All, Changed (only settings you changed from the default; combine with the box) and Off (features that are switched off). Also: Debug tools > Reset lessons makes every lesson show again." },
  } },
  { v = "5.0.0-beta222", lines = {
    { "n", "Fix: Debug tools > Did you know check now also prints the lessons line (frequency, queued, shown before, known). It was missing. Not checked in game yet." },
  } },
  { v = "5.0.0-beta221", lines = {
    { "n", "More lessons can fire now (ported from the 4.6 lessons; not checked in game yet): low durability, dying, opening a vendor, a trade window, a rare elite on your target and a new talent point. They share the lesson settings (Settings > Did you know? > Lessons, Off stops them all). The login limit on game events went from 42 to 48 for this: each is only a switch that wakes the lesson check, nothing runs between them." },
  } },
  { v = "5.0.0-beta220", lines = {
    { "n", "Lessons are back (ported from the 4.6 lessons; not checked in game yet): short dock cards that teach the basics when they matter, such as a full bag, low durability, your first dungeon, a rare elite or a talent point. 'I know this' stops one for good. Settings > Did you know? > Lessons sets how often (Often, Sometimes, Rarely, Off). Your 4.6 frequency and which lessons you already know carry over. Only the lessons for login, level-up, group and dungeon, full bags, low durability, dying, vendor, trade, rare elite and talent point fire so far, and the Learn page that lists every lesson is coming soon. Run Did you know check to see the lesson counts." },
  } },
  { v = "5.0.0-beta219", lines = {
    { "n", "The 4.6 copy ran again at login (once), this time with the item and gear switches that were refused before (item tooltips, sell coin, gear tooltips, upgrade arrows). Still fills only what is empty. Class quests you ticked off in 4.6 are carried over: the Home 'class quest' step no longer shows them. Lesson ticks stay saved until 5.0 has lessons. Check Debug tools > Migration report for the 'ticks' line. Not checked in game yet." },
  } },
  { v = "5.0.0-beta218", lines = {
    { "n", "Fix: the 4.6 settings copy only ran once, in an early beta, so the settings mapped since (beta214 to 217) never reached an install that had already migrated. Now a second pass runs once at login and fills in only what is still empty; a choice you made in 5.0 is kept. Also fixed: item and gear switches were refused as 'not a valid value' because their module had not loaded yet. Check Debug tools > Migration report for the line 'later run'. Not checked in game yet." },
  } },
  { v = "5.0.0-beta217", lines = {
    { "n", "Your 4.6 dock look carries over (not checked in game yet): icon size, dock size, count badges on or off and the direction it opens. These sit on the 5.0 dock's own options (cogwheel). Not carried, because 5.0 has no matching setting: compact cards, class-colour icon tint, dock labels and tooltip detail, card text size and width, card and dock background opacity, icon gap. They stay saved." },
  } },
  { v = "5.0.0-beta216", lines = {
    { "n", "Reminders card is back (ported from the 4.6 Reminders; not checked in game yet): one docked card for a class buff you forgot, a party buff someone lacks, empty gear slots (off by default, level 15+) and a level-up note. Settings > Checks and reminders > Reminders has a switch for the card and each line. Your 4.6 alert switches carry over. The wrong-stats gear line is not ported yet. Run Debug tools > Performance test to see the cost." },
  } },
  { v = "5.0.0-beta215", lines = {
    { "n", "Your 4.6 Before-you-go lines (repair, bags, food, talents, trainer and the rest) and the Ready? bar options (problems only, always on) now carry over to 5.0 (not checked in game yet). Check the lines in Settings > Before you go." },
  } },
  { v = "5.0.0-beta214", lines = {
    { "n", "About 85 more of your 4.6 settings now carry over to the 5.0 switch that does the same job (not checked in game yet): dungeon boss bar, enemy and killer alerts, mail window, fishing, health button, dot panel, mana helper, talents, rotation checks, roll window and roll tracker, loot pop-up, shopping card, keys, macros and more. Switches that were stored as Off in 4.6 are turned round. The check bar, alerts list, dock and card look, lessons and class quest ticks have no 5.0 setting yet, so they stay saved and are not lost. Debug tools > Migration report lists what was copied." },
  } },
  { v = "5.0.0-beta213", lines = {
    { "n", "More of your 4.6 data now carries over (step 4 of the plan: the transfer audit; not checked in game yet). NextPress: the press bar settings (when it shows, scale, opacity, lock, queue, key, icon size, cooldowns, heal, health, minimap button), your own rotations, defensives, heal lists and profiles are copied from the 4.6 NextPress saved data, and each character's AoE mode and spec choices the first time that character logs in. Quality of life: sell, repair, loot, quests, invites, Train All button and bag counter carry over (repair from the guild bank and the chat summary do not exist in 5.0). Check it: Debug tools > Migration report. Still only parked, not read by any 5.0 module yet: alerts, check list bar, keys, dock look, combat helpers, trainer, talent goals, class quest ticks. The old NextPress 1.4 saved data (NextPressAMDB) is untouched and not used." },
  } },
  { v = "5.0.0-beta212", lines = {
    { "n", "Test requests are back (ported from the 4.6 Requests; not checked in game yet): Debug tools > Test requests. A second list next to the test marks: what the developer needs you to do, with plain steps, buttons that start the task, a running timer and Done or Skip. Requests so far: measure how heavy Mentor is (troubleshoot mode and the profiler), send the saved data, probe while AFK, and go through the test marks. Not ported: the 4.6 on-screen icon beside the bug icon, and the Auction House scan request (the 5.0 price scan has no start button yet)." },
  } },
  { v = "5.0.0-beta211", lines = {
    { "n", "Covering the game's own quest ! is back (ported from the 4.6 NpcIcons; not checked in game yet). Settings > Nameplates > Quest marks: Cover the game's own ! with Mentor's, and Cover height to line it up. The game draws its mark as a 3D effect addons cannot hide, so Mentor puts its own mark at that spot; it is not exact for every NPC height. Check it at a quest NPC." },
  } },
  { v = "5.0.0-beta210", lines = {
    { "n", "Ask a group member for a report now has all four 4.6 kinds (ported from the 4.6 PartySync; not checked in game yet): Setup, Full, Lab (their rotation lab summary and saved lab data) and All (the whole Copy EVERYTHING report plus collector data, lab data and settings; it can take several minutes to arrive). The other player is always asked first and sees what the report holds. Run it from Debug tools > Ask a group member for a report. Not ported: the 4.6 NextPress saved data and slow-frame tables in All (5.0 keeps them elsewhere)." },
  } },
  { v = "5.0.0-beta209", lines = {
    { "n", "The Launcher debug ring is back (ported from the 4.6 Launcher; not checked in game yet). Turn on Settings > Bug reports > Bug icon and reload button, then hold Shift and hover the bug icon or the reload button: a ring of debug switches opens (Debug log, Event probe, Hitch recorder, Troubleshoot mode). Click one to flip it; green border = on, and the ring stays open. It follows the Launcher's Open-the-ring setting (off = no ring). Not ported: the Rotation Lab options in the ring, and the choice of which switches show; the ring opens when the mouse enters the icon with Shift held (4.6 also reopened it when Shift was pressed while already hovering)." },
  } },
  { v = "5.0.0-beta208", lines = {
    { "n", "Home > Next steps now tells you what to do at your level, as in 4.6 (read from the real 4.6 Today code; not checked in game yet): talent points to spend, a class quest due around your level, the zone you are in or one that suits your level, and a dungeon you can run. Each line is a button and has its own on/off: Did you know? > Home steps. The zone, quest and dungeon data is the 4.6 Classic data (Forever may differ) and loads only when Home is drawn. Not ported: marking a class quest as done, the Today page's longer cards and Pinned list." },
  } },
  { v = "5.0.0-beta207", lines = {
    { "n", "The bug icon and reload button are back (ported from the 4.6 BugReport icon; not checked in game yet). Settings > Bug reports > Bug icon and reload button turns them on (off by default): a small movable note icon, left-click to report with a screenshot, right-click to open the Debug tools, and a reload button beside it. Not ported: the 4.6 Shift-hover ring of debug switches and its warning badge (needs the Launcher ring)." },
  } },
  { v = "5.0.0-beta206", lines = {
    { "n", "The profession guide is back to the 4.6 level (read from the real 4.6 ProfGuide; not checked in game yet). The Professions window, the side panel and the recipe tags now make the bolt first when a craft needs one (the cloth is listed under it, and the recipe tag says MAKE 1ST xN), say where each material comes from (vendor price and nearest vendor, mobs, the Auction House or disenchanting), show KEEP or SELL or ON GEAR, NEXT (the step after this) and TOTAL for the rest of the rank, and the vendor tags count the next step too. Each line has its own on/off in the window options. Check it: open a profession window with Tailoring or Leatherworking and read the side panel. Still not ported: Home card page, bug icon with reload button, Launcher debug ring, hiding the game's own quest marks, extra report kinds, Requests."},
  } },
  { v = "5.0.0-beta205", lines = {
    { "n", "The rest of the 4.6 ports, in one patch (read from the real 4.6 code; none of it is checked in game yet). Looting: Settings > Quality of life > Looting: Faster (when the game's own auto loot opens a window, Mentor takes everything in it at once) or Always; Shift skips it and it stands back when EllesmereUI quick loot or Polestar fast loot already does it. Quest marks: a ! or ? over friendly NPCs with a quest, with highlight, colours, shapes and movement (Settings > Nameplates > Quest marks); it needs a quest addon that writes the ! or ? line into the NPC tooltip, and it reads those one NPC at a time. Places: arrow colour, size, text and outline (Settings > Places > Arrow look), and Arrow follows my group (everyone, nearest or leader) with a Party arrows window. Ready? bar: new Gear upgrades and Mail lines, the trainer line shows what you can afford and the nearest trainer, and clicking a chip opens its window. Professions: a side panel beside the game's profession window (train, where, make, missing). Party: Dev tools > Ask a group member for a report (they are asked first and can say no). Hunter pet families show \"You have spotted one of these.\". Checked and already fully ported, so nothing to add: Pet, Party sync, Death recap, Talents marks and auto-learn, Keys (key picture and drop-on-key). Not ported: the quest-mark option that hides or covers the game's own ! (the game draws it as a 3D effect), the 4.6 KEEP, SELL, NEXT and TOTAL lines in the profession side panel (the recipe tags and the Professions window show them), the lab and everything-reports in Ask for a report (setup and full only), the talent layout capture, and the key pop-out copy (the key window already floats). Core is at 130996 of 131000 bytes: the next module needs a budget raise."},
  } },
  { v = "5.0.0-beta204", lines = {
    { "n", "Bug reports with a screenshot are back (ported from the 4.6 BugReport): Dev tools > Report with screenshot. Drag a box around the problem, say what happened and what you expected, pick Bug / Idea / Improvement / Question, and Mentor hides its windows, takes a normal game screenshot and saves the report with the debug text. Dev tools > Saved reports lists them (newest 30) with Copy and Delete. Nothing is sent anywhere; reports reach your saved data file on /reload or logout. Settings: Bug reports. Not ported: the always-on bug icon and its reload button (the dock and the Launcher ring cover them)."},
  } },
  { v = "5.0.0-beta203", lines = {
    { "n", "Rotation rule check is back (ported from the 4.6 RuleAudit): in a fight (and only then) Mentor counts how often each rotation rule could be pressed and why not, and watches what you cast. It flags a rule that is never offered and a spell you cast that the rotation never offered, with a quiet card. When the game hides your mana in a fight and you keep casting that spell yourself, it relaxes that one mana check for this character (never health, heal or safety spells, at most 3, listed and undoable). Dev tools > Rotation Lab > Rule check list / Rule check report. Settings: Rotation Lab > Rule check. Needs NextPress rules to look at, so cast with NextPress on for a few fights. Not ported: the 4.6 Home card page."},
  } },
  { v = "5.0.0-beta202", lines = {
    { "n", "Data collector is back as a developer tool (ported from the 4.6 Collector): with Dev mode on it writes down mobs, loot, vendors, trainers, quests, gathering, spells by level and flight paths into the same AzerothMentorData file the 4.6 collector used, so your seed generator still works. With Dev mode off it listens to nothing. Run Dev tools > Data collector > Collector report to see the counts. Not ported: the read-back helpers 4.6 pages used. If 4.6 is also on, both collectors write to the same file."},
  } },
  { v = "5.0.0-beta201", lines = {
    { "n", "Graphics monitor is back (ported from the 4.6 Gfx): Dev tools > Performance > Graphics monitor. A live frame-rate graph, and Find my worst setting: it lowers each graphics setting for a few seconds, one at a time, compares the frame rate before and after, and puts every setting back (it never runs in combat, stops if a fight starts, and puts things back after a reload). Then Lower the clear gains and Undo, and the profiles Looks, Mix, Performance and FPS built from your test, with the fps each is expected to give. Run it where your fps is bad and stand still. Not ported: faster auto loot (4.6 QoL)."},
  } },
  { v = "5.0.0-beta200", lines = {
    { "n", "Quality of life: the Train All button is back on the trainer window (learns everything you can afford, bottom row first; hover for what it will do) and the free bag slots card (off until you switch it on in Settings > Quality of life). Open a trainer and look beside the Train button. Still not ported from the 4.6 Quality of life: faster auto loot and the graphics tests."},
  } },
  { v = "5.0.0-beta199", lines = {
    { "n", "Launcher ring is back (ported from the 4.6 Launcher): hold Shift and hover the AM button of the dock (or just hover, or type /am5 ring, or use the key under Key Bindings > AddOns > Azeroth Mentor 5) and a ring of buttons opens around it: Mentor windows (Professions, Items, Fishing, Talents, Places, Party) and the game's own windows (Character, Spellbook, Quest log, Map, Friends, Achievements, Collections, Group finder, Guild, Bags). Game windows are not opened in combat. Pick the entries and how it opens in Settings > Launcher ring. Not ported: the 4.6 debug ring and action-bar buttons. The 4.6 launcher stays (4.6 needs it), but its ring opens from the 4.6 buttons." },
  } },
  { v = "5.0.0-beta198", lines = {
    { "n", "Professions overlays are back (ported from the 4.6 code): at a vendor, a small tag on each item your professions still need (Buy 12 green, Enough grey) and a Buy here window beside the vendor with where else it is sold; in your profession window, a tag beside the recipe to make now (MAKE NOW x44), the next one (LATER), crafts a later step uses (KEEP) and what to do with the copies (SELL, or ON GEAR for an enchant). Each has an on/off in Settings > Professions > Overlays. Not ported: the 4.6 side panel (the Professions window shows that) and the make-the-bolt-first tag. Open a vendor while you have a profession below 300, and open a profession window."},
  } },
  { v = "5.0.0-beta197", lines = {
    { "n", "NPC icons: the city guard icon is back (4.6 had it, 5.0 had dropped it): a shield over guards that give directions (Stormwind City Guard, Ironforge Guard, Darnassus Sentinel, Orgrimmar Grunt, Thunder Bluff Brave, Undercity Guardian, Silvermoon Guardian, Exodar Peacekeeper), blue for the Alliance and red for the Horde. Also the transmogrifier icon. Both have an on/off in Settings > Nameplates > NPC icons. Stand next to a city guard (friendly NPC plates must be on)."},
  } },
  { v = "5.0.0-beta196", lines = {
    { "n", "New: Addon problems window (Addon manager step, ported from the 4.6 Problems / Errors / Performance tabs) and an Error collector module. The collector writes down Lua errors from EVERY addon (message, short stack, addon, file, how often) and passes them on to BugSack / BugGrabber or the game's popup, unless you muted them (mute one error or a whole addon). The window has Problems (addons ranked by errors, slow frames and worst frame), Errors (click to copy, right-click to mute), Speed (frame rate, 1% low and latency; sampled every 5 s only while the window is open). Differences from 4.6: the 'since login' view is now 'since this window was first opened' (nothing is measured in the background), and Mentor's own caught errors are listed at the bottom of the Errors tab. Open it from Modules > Error collector > Open Addon problems. Run Error check."},
    { "n", "Core size budget raised from 126000 to 128500 bytes on purpose: step 2 adds modules and the old limit was full."},
    { "n", "Coming soon (saved for later): Profession chat, reading trade chat for enchant offers and requests with the gold, clickable names, and average prices per enchant. It is in Dev tools > Coming soon."},
  } },
  { v = "5.0.0-beta195", lines = {
    { "n", "Best for you, Bags tab: each bag now says which vendor sells it (nearest first, from the vendor lookup), the zone and the price, as 4.6 did. Run Best for you check, then open the Bags tab."},
  } },
  { v = "5.0.0-beta194", lines = {
    { "n", "Dungeon journal now has what 4.6 had: a Quests tab (your faction first, click to switch; Done / You have it / level tags; objective, where it starts, turn-in, reward choices, XP and reputation), a Map tab (where each boss stands on the floor map, as a percent), boss pictures (the game draws the boss head; ids come from the data and from bosses you meet inside a dungeon, learned only while you are in one), boss levels, and a Fetch from the game button that reads the game's own Adventure Guide where the client has one. The data file now carries the dungeon quests and boss positions (it had left them out). Run Journal check."},
    { "n", "Professions window said 'no profession yet' while a profession card still showed: the skill list was asked once while it was still empty and the empty answer was kept. It is asked again now, and the profession list is used when the skill list does not show the profession. Run Professions check and tell me if the window now lists Enchanting."},
  } },
  { v = "5.0.0-beta193", lines = {
    { "n", "Statistics now has what 4.6 had and 5.0 lacked: critical hit rate, casts per spell (and damage per cast), favourite spell, spells per minute, kills, average damage and experience per kill, most kills / most experience in one fight. They are counted only while a fight is on (the casts, hits and experience messages are listened to from the first hit to the end of the fight, then dropped). Critical hits count the hits that land right after one of your casts; pure auto-attacks are not counted. Run Statistics check after a few fights."},
  } },
  { v = "5.0.0-beta192", lines = {
    { "n", "Test windows layout fixed: window is wider, area names and counts no longer overlap, long feature names stay on one line (hover for the full text and what to do), bottom buttons sit in one row."},
  } },
  { v = "5.0.0-beta191", lines = {
    { "n", "Loot pop-up ported whole from 4.6 LootWin (Loot card > Left behind, or the Left behind action): quest items first with a gold tag, the same item from several corpses is one row with counts added (corpse names and zone in the tooltip), reason (bags full / can't carry more / not picked up), shared coins never count as left behind, click a row to remove it. Settings: what it shows, when it pops up, only the latest kills, close timer. The extra events run only while a loot window is open or something is left. The 4.6 LootWin file is retired while Loot is on."},
    { "n", "Test windows: marking Change (or Broken) in the Did it work? box now asks for a comment right there; in the list, Change puts the cursor in the note box."},
    { "n", "Fishing window: new Key button in the title bar opens the fishing key window (Set key, Middle mouse, Mouse 4, Default key = the game's Interact key)."},
  } },
  { v = "5.0.0-beta190", lines = {
    { "n", "Test windows: Complete (the feature needs no more looks: never asked about again) and Needs looks (keep watching it: asked again) are on every row, next to the note box, and in the click-through cycle. A fixed feature still shows Fixed / Still there." },
    { "n", "Did it work? box rewritten: it now fires when you open ANY Mentor window or card (fishing, loot, mail, pet, trainer, vendor, bags and the rest, about 70 of them), not just the few that were listed. It names the area you used and lists its features still to look at (retests first, then Needs looks, then untested), each with Works / Broken / Change. Open the Test windows once after installing so it works out which windows to watch." },
  } },
  { v = "5.0.0-beta189", lines = {
    { "n", "Test windows, what is needed from you: hover any feature name to see what you have to do to test it. A fixed feature (orange name) shows Fixed / Still buttons on its row. New: when you open a window that is still to be tested, or one a newer build fixed, a small box asks 'Did this work as expected?' after 12 seconds with Works, Broken, Change it, Not now and Stop asking (the Ask me button in the test window turns it on or off). Covers Beast notebook, Camping and Legacy, Account items, My reminders and Profiles so far." },
    { "n", "Hunter beast notebook (ported from 4.6 HunterPets): beasts you target or mouse over are written down (family, level, zone, where). Window with Target (can you tame it?), Possible, Spotted (click to be led back) and Not tameable, with zone and family filters and Send my notes. A tame line on beast tooltips. Confirmed tames are noted when Tame Beast works. Bundled Forever list of source-reported tames, never proof. Open it from the My class module or Beast check. 4.6 HunterPets stands down while it is on. Test it: Dev tools > Beast check, then target a beast." },
    { "n", "Test windows: area buttons are now 4 wide so the counts no longer cover the names. New To do button: lists what to retest (marked Broken or Change it, and a newer build says fixed), what is waiting on a fix, and what you have not checked yet. A fixed feature shows Retest (beta) on its row and R2 on its area button; click it for Works, or keep clicking for Broken." },
    { "n", "Move windows: the list now includes Camping and Legacy, My reminders, Profiles, Account items, Statistics, Dungeon journal, Coach, Improve, Best for you, Track materials, Roll tracker, Drops that would upgrade, Things Mentor does by itself, Setup and Beast notebook (when their module is on). You marked this Broken: please retest Move button and grid." },
  } },
  { v = "5.0.0-beta188", lines = {
    { "n", "Test windows: every area button shows how many features are checked (for example 3/8). Colour tells the state: grey = nothing checked, blue = partly checked, green = all checked and none wrong, red = at least one Broken or Change it. Hover a button for the exact counts. Test it: open Test windows, mark a few features and watch the buttons change." },
  } },
  { v = "5.0.0-beta187", lines = {
    { "n", "Buying stacks at vendors: hold Alt and click an item to buy a whole stack at once, with no quantity box (Ctrl or off in Settings > Vendor plans > Stacks). The item tooltip at a vendor says what the click buys and the cost. Shift-click still opens the game's quantity box. Bundled goods (5 arrows at a time) are bought bundle by bundle up to a stack. It only buys when you click. Run Vendor plans > Stack buying check with a vendor open to see what each item would buy. Not yet seen in game: whether Forever hands the click through the way Classic does." },
  } },
  { v = "5.0.0-beta186", lines = {
    { "n", "4.6 files skipped while their 5.0 module is on: Gems, AutoAsk, Crafts and Improve (every call into them from 4.6 is guarded). That removes the second Did-you-know card, the second automatic-actions offer, the second craft window and the second post-fight card. Not retired, because 5.0 does not do everything yet: Stats, Journal, Best for you, Disenchant. Run Debug > Duplicates check to see what is still twice." },
  } },
  { v = "5.0.0-beta185", lines = {
    { "n", "Auction House: a Mentor tab next to the game's own tabs (Classic-style window). It holds the scan button, how many items are priced, when the last scan was, and the list of scans kept as history. It shows even when Auctionator or TSM is installed (it says so). Setting: Prices > Mentor tab. If the window has no room for a tab, the old scan button is used. The tab is not yet seen in game." },
    { "n", "Duplicates check (Debug > Logs and state): lists every 5.0 module that has a 4.6 twin and says whether 4.6 stands down (file skipped, or a 4.6 job guard hands over) or whether both are loaded. What doubles is read from the 4.6 code, not compared in game." },
  } },
  { v = "5.0.0-beta184", lines = {
    { "n", "Small helpers (ported from the 4.6 Extras): gathering skill on mining and herb tooltips, a flight timer that learns each route, a stance or form icon (a warrior with no stance gets a red reminder), zone levels and fishing skill on the world map, plain words after item stats, and the newest spell rank on your bars (off until you turn it on). Each has its own switch; Forever Essentials is left alone where it does the same. Nothing runs idle: the flight timer ticks only while you fly. Not verified in game." },
    { "n", "My reminders (ported from the 4.6 Custom): your own item-count and buff-missing lines on the Before you go card, in dungeons only or anywhere, each with a pause and a remove. Your 4.6 reminders are copied once. Hiding a built-in line is that card's own switch per line (Settings > Checks and reminders). Buffs are only read out of combat." },
    { "n", "Profiles (rebuilt from the 4.x Profiles): save every setting and module switch under a name, switch between names, share as a text string (starts with AMP5:; a 4.6 AMP1: string cannot be imported because its settings do not exist in 5.0). Window places and learned data are never in a profile. Up to 20." },
    { "n", "Camping and Legacy (ported from the 4.6 Legacy): Legacy points seen on your characters, campfire tiers and rules, Tier 2-3 camp objects with skills, and the Spelunker list with ticks from your achievements. Class level and craft skill are now remembered per character by the alts list." },
    { "n", "Account items (ported from the 4.6 Inventory): remembers each character's bags, bank and mail, adds a one-line tooltip (Shift for the long list), and has a window with what / where / who filters. Your 4.6 list is copied once. Spare bags in another character's bank or mail now show in Best for you. Bank and mail are read when you open and close them; not verified on Forever." },
    { "n", "4.6 files that 5.0 now replaces whole: Extras, Custom, Legacy, Inventory and UpgradeSrc are skipped while their 5.0 module is on. Party sync stays as it is (5.0 Party already does the one-speaker rule; the 4.6 developer report pull is not ported). Profiles has no retire hook in 4.6." },
  } },
  { v = "5.0.0-beta183", lines = {
    { "n", "Setup guide (rebuilt for 5.0, /am5 setup): goes through Mentor one area at a time and lists only the modules that apply to your character, each with an On/Off tick and its own options beside it. The On/Off ticks are a draft: nothing changes until you press Save my choices on the last step, which lists every change. You can leave and come back where you stopped, or start over. Options you change in the options pane apply at once. Offered once on a card at your first login. It differs from 4.6, which chose among 4.6's own settings." },
    { "n", "Tour (/am5 tour): a few stops over the Mentor window that explain the menu, modules, other addons and the dock. It never clicks anything." },
    { "n", "Did you know? (ported from 4.6): a dock card with one useful feature you may have missed, at most one new one a day, only for modules that are on and apply to your character. Not now hides it for 14 days. It is a card because 5.0 has no Home page of cards." },
    { "n", "Things Mentor does by itself (ported from 4.6): every automatic action (talents, party chat, macro ranks, selling, repairs, invites, quests) in plain words with its own switch, offered once on a card. Not in the list: fixing rotation rules that cannot work, and swapping spell ranks on your bars, which 5.0 does not have." },
  } },
  { v = "5.0.0-beta182", lines = {
    { "n", "Best for you (ported from 4.6): the best food, drink, potions, bandages and ammo you can use at your level and class, the biggest bags worth getting, and armor you carry that your other characters could wear, with a tooltip line naming the alts that could use an item. Alt bag sizes are recorded from now on, so log in on each alt once. Not ported: spare bags in other characters' bank or mail, and the vendor name and price for a bag." },
  } },
  { v = "5.0.0-beta181", lines = {
    { "n", "Auction House scan now records EVERY item on the Auction House (it only kept items you had carried before) and keeps the last 8 scans as history per item, so a price can be compared with earlier ones. Items not seen for 8 scans are dropped. Not tested against Forever's Auction House yet." },
    { "n", "Statistics (ported from 4.6): lifetime numbers from every fight (damage per ability, records, streaks, creatures that beat you, your nemesis) and this session's time, experience per hour and gold. Not available in 5.0: critical hit rate, casts per spell and experience per fight, because the game's damage meter gives totals, not those." },
    { "n", "Improve (ported from 4.6): a score out of 100 for each fight (big buttons used, damage over time and buffs kept up), a card after the fight with what to do better, and a window with overall, big buttons, over time, buffs and last fight. It judges every buff of your class that you know; the 4.6 Reminders filter is not ported." },
    { "n", "Coach (ported from 4.6): what to press in the order NextPress presses, big buttons with a live ready timer, how your resource works, who to hit first and class notes, and an optional target card (off). The click-through to spell reference cards is not ported." },
    { "n", "Creature tooltips (ported from 4.6): a Mentor: worth killing line on enemy tooltips from XP tier, elite or rare, tagged, your kills and fights against it, items it dropped for you and your quest objectives. Short by default, Shift shows everything. Not ported: seen levels, XP and usual drops from the shipped seed, and party members' quest lines." },
    { "n", "Dungeon journal (ported from 4.6): every dungeon with its level range, bosses and boss loot, items that beat what you wear are tagged, and it opens on the dungeon you stand in. Not ported: boss tactics notes, dungeon quests, the boss map and 3D portraits (5.0's data has bosses and loot only)." },
    { "n", "Disenchant advice and Craftable now (ported from 4.6): what an item disenchants into and whether to disenchant or sell, and a card per profession with what you can craft from your bags now. Both are new modules in the Professions area." },
  } },
  { v = "5.0.0-beta180", lines = {
    { "n", "Auction House scan (ported from 4.6): when no price addon (Auctionator, TSM) is installed, a Mentor scan button appears on the Auction House window. One scan keeps the lowest buyout for the items you have carried, and the item advice (sell, vendor or keep) uses it. The button can be Auto, On or Off in the module's settings. Not ported: the cheapest-gear list 4.6 kept for its gear shopping list, since 5.0 has no such list yet." },
  } },
  { v = "5.0.0-beta179", lines = {
    { "n", "Track materials (ported from 4.6): pick an item up from your bags and click Track the item on my cursor in the Tracked materials window, and the mobs that drop it get a line on their tooltip with the drop chance. The chance is learned from your own loots; where you have none yet, the list Mentor ships is used. Not wired yet: the Track button inside the profession guide (4.6 had one there), so that button is gone while the 4.6 file steps aside." },
  } },
  { v = "5.0.0-beta178", lines = {
    { "n", "Roll tracker (ported from 4.6): when someone in your group types /roll, a small window lists every roll of the round, highest first, with the winner in gold and who has not rolled yet. Class colours, rows shown and the quiet-spell hide timer are settings; saying the winner in group chat is off until you turn it on, and only the group leader posts. It stays off while another roll tracker addon is loaded. Try it with the module's Show an example action, or /roll in a group." },
  } },
  { v = "5.0.0-beta177", lines = {
    { "f", "Next press: the out-of-mana dim now asks the action bar button itself (the same answer that dims button 1), then the game's usable flag, then the spell's mana cost. The Next press report has a new nopower= column per rule. If it still does not dim, run that report and read the line for the spell." },
    { "f", "Health item button showed a red question mark when the game had not cached the potion yet. It now asks for the picture three ways." },
  } },
  { v = "5.0.0-beta176", lines = {
    { "n", "Drops that would upgrade you (ported from 4.6): the best boss drop for each gear slot from the dungeons you can reach, with which boss in which dungeon drops it. Empty slots first, then the biggest gain. Open it from the module's Open the list action. A boss list is not a drop promise." },
  } },
  { v = "5.0.0-beta175", lines = {
    { "n", "The pet card (No pet out / pet is dead) is better. It shows the picture of the spell that fixes it, says which pet or demon you had last, tells a Warlock when the demon needs a Soul Shard, and has a button that casts the spell (Call Pet, Revive Pet, or the Summon you last used). The button works out of combat. Switch it off with Pet care > Summon button on the card." },
    { "f", "Next press: the icon now dims blue when you cannot afford the spell, the way action bar button 1 does. It checks the spell's mana cost against your mana, so it no longer depends on the game's usable flag." },
  } },
  { v = "5.0.0-beta174", lines = {
    { "f", "The four red question-mark icons for mana were the 4.6 mana helper (its spell pictures did not load). The 4.6 mana helper file now steps aside whenever the 5.0 Mana and health alert module is on, and the 5.0 icons ask the game for each spell's picture several ways before falling back to a question mark." },
  } },
  { v = "5.0.0-beta173", lines = {
    { "f", "Dot next: the panel you saw was the 4.6 one (it was on in 4.6, while the 5.0 copy was off by default, so my last fix was in a panel that was not showing). Dot next is now on by default in 5.0, the 4.6 file steps aside whenever the 5.0 Dot next module is on, and the 5.0 panel is a normal Mentor window (Move, options, collapse) with the better debuff reading from beta172." },
  } },
  { v = "5.0.0-beta172", lines = {
    { "f", "Dot next said a mob needed Corruption and Agony when they were already on it. The debuff check now reads the mob's debuffs three different ways (by name, by name with the rank removed, and by scanning every debuff) and counts a debuff as yours when its caster is you or your pet. The Dot next check (module actions) now also lists the real debuff names on your target and who cast them, so if it is still wrong the report shows why." },
  } },
  { v = "5.0.0-beta171", lines = {
    { "n", "Warlock soulstone reminders in the Before you go card (and the Ready? bar): \"Soulstone on you\" says whether a soulstone buff is on you (and whether you carry one to use or need to create one), and \"Soulstone in the group\" says who in your party or raid has one, or that nobody does so you can put one on the healer. Both lines are on by default for Warlocks and have their own switch in Settings > Checks and reminders. Group buffs can only be read out of combat." },
  } },
  { v = "5.0.0-beta170", lines = {
    { "n", "Boosts from your bags (ported from 4.6): a card that suggests food, flasks, elixirs, scrolls, buff potions, weapon oils and poisons, lures and armor kits you carry when the boost is not on you, and at a vendor a kind you carry none of. It only suggests. Each kind has its own on/off. New load-on-demand folder: Extras." },
    { "f", "Mana and health alert: it was off by default in 5.0 but on by default in 4.6, so a low-mana warning never appeared. It is on by default again (Settings > Mana and health alert to turn it off)." },
  } },
  { v = "5.0.0-beta169", lines = {
    { "n", "Health items (ported from 4.6): one button and one key that use a healthstone first, then your health potions, in the order you choose, also in combat. Right-click the button for the order window (move items up or down, skip one, add your own items). Set the key in Key Bindings > AddOns, or with Set key in the module's actions." },
    { "f", "Esc menu: the AM Core | Addons button no longer shows the game's red button art the first time the menu opens when a skin addon (EllesmereUI) has restyled the other buttons." },
  } },
  { v = "5.0.0-beta168", lines = {
    { "f", "Mail: the item lines in the hover tooltip of a letter now use the item's quality colour too (they were white)." },
  } },
  { v = "5.0.0-beta167", lines = {
    { "c", "Mail letter contents: each item's name and icon border now use its quality colour (green, blue, purple...)." },
  } },
  { v = "5.0.0-beta166", lines = {
    { "f", "Mail: right-clicking a letter after changing \"Where the letter contents window opens\" froze the game. The contents window is no longer anchored to the mailbox window (the two windows depended on each other); its spot is worked out once from the mailbox window's position, and a call to a function that was not defined yet is fixed." },
  } },
  { v = "5.0.0-beta165", lines = {
    { "n", "Mail: new setting \"Where the letter contents window opens\" (Mail settings, Card tab). Beside the mailbox window on the right or left, growing down or up from its top or bottom edge, below it, above it, or Free. It opens on the other side when there is no room on screen, and changes show at once on an open window." },
  } },
  { v = "5.0.0-beta164", lines = {
    { "n", "Mentor mail window: left-click a letter collects it; right-click opens a list of its items and gold so you take each on its own (hover an item for its tooltip) or take all / return to sender; Shift-click selects letters, Ctrl-click only reads. The list on the left scrolls, hovering a letter shows everything in it. Turn the new clicks off in Mail settings (Click a letter to collect it) to get the old select-and-read behaviour back." },
  } },
  { v = "5.0.0-beta163", lines = {
    { "c", "Keys: Write plan now also removes extra copies of a spell (for example the same spell on X and on Alt+2): it keeps the copy on the planned key and clears the others, in the same Undo step. The status line says how many it removed." },
  } },
  { v = "5.0.0-beta162", lines = {
    { "f", "Log Out from the Esc menu was blocked (\"AzerothMentor5_Helpers has been blocked from an action only available to the Blizzard UI\"). The Esc menu button no longer re-runs the game's own menu code, which was tainting the Log Out button." },
    { "c", "Two more load-on-demand folders: Windows (Addon manager and Mentor Mail inbox) and Class data (class tables, talent trees, class guide data). Warlocks no longer load all nine classes' data at login, and the Addon manager and Mail inbox code stays out of memory until opened. Run Dev report > Login report to see the difference." },
  } },
  { v = "5.0.0-beta161", lines = {
    { "f", "Move windows: now lists the Key picture, Before you go bar, Mail panel, Fishing key, Debug tools and Copy window too, so every Mentor window can be moved." },
    { "f", "Dev report window: the Dev mode button no longer sticks out past the window edge." },
    { "c", "What's new: New features, Changes and Bug fixes are now separate coloured blocks, and the list is by type by default (By version is still one click away)." },
  } },
  { v = "5.0.0-beta160", lines = {
    { "f", "Keys window: the Write plan button no longer covers the third tab; the Key picture window is taller so its note stays inside." },
  } },
  { v = "5.0.0-beta159", lines = {
    { "n", "Key picture: pick a spell up from your spellbook and click a key to put it there; right-click a key to clear it. Needs Let Mentor change my keys; never in a fight; walking keys and other game commands are left alone; each is one Undo step." },
  } },
  { v = "5.0.0-beta158", lines = {
    { "n", "Keys: Key planner log (Keys module page). Records writes, undos and extra-copy removals only while the Debug log is on, never in a fight, with your character and realm names removed." },
  } },
  { v = "5.0.0-beta157", lines = {
    { "n", "Keys: Remove extras (finds a spell on more than one key, keeps the planned key, press twice to confirm, Undo puts it back) and Key Bindings (opens the game window). Run Extra copies report from the Keys module page to see them first." },
  } },
  { v = "5.0.0-beta156", lines = {
    { "n", "Addon manager: CPU unit button (percent of a frame or milliseconds); red and yellow marks for heavy addons, same limits as 4.6." },
  } },
  { v = "5.0.0-beta155", lines = {
    { "n", "Keys: the key picture. A keyboard drawn from your plan with Shift, Ctrl and Alt layers: each key shows the spell Mentor suggests and what is on that key now (green: it is there, blue: suggested, orange: something else is on it). Hover a key for the why. Open it from the Keys window (Key picture) or the Keys page. Read only: dragging spells onto keys and the pop-out copy are not ported yet." },
    { "n", "Addon manager: Rows button (small or big rows; the window height follows)." },
    { "c", "Home: the Next steps card is one tile high when nothing or one thing needs you, so the area tiles start higher up." },
  } },
  { v = "5.0.0-beta154", lines = {
    { "n", "Addon manager: Scope button (this character or all characters), Clear errors, and FPS history (FPS and latency every 5 seconds while the window is open; also at the top of the Report)." },
    { "n", "Migration from 4.6 now also copies the NPC icon and name mark settings (db.npcIcons and db.marks), including name mark colours, nicknames and group choices." },
    { "c", "The places data (about 140 KB of source) moved out of the World folder into its own load-on-demand folder, AzerothMentor5_PlacesData. It loads the first time a position is asked for, so the World folder is smaller at login." },
    { "c", "Rotation Lab > Options: two columns with short names (the full name and what it does are in the tooltip)." },
  } },
  { v = "5.0.0-beta153", lines = {
    { "f", "Module pages: the settings now sit in a scroll area that fills the rest of the window. A long page (Nameplates) used to be cut off at the screen edge with no way to reach the last settings; now the window grows as far as the screen allows and the rest scrolls with the mouse wheel." },
  } },
  { v = "5.0.0-beta152", lines = {
    { "n", "Nameplates: a Turn off 4.6 name marks button. 4.6 draws its own name marks next to 5.0's (the second Wren was 4.6's frame, so 5.0's settings seemed to do nothing). The button turns 4.6's name marks off and hides its frames." },
  } },
  { v = "5.0.0-beta151", lines = {
    { "f", "Name marks: a leftover mark frame (not owned by any plate) stayed on screen and showed a second name. Every redraw now hides marks no plate owns, and the plate texts report counts the copies of the file and the marks made." },
  } },
  { v = "5.0.0-beta150", lines = {
    { "f", "Name marks: the plate texts report says whether a second frame showing the same name is visible and whether it is a mark-like frame, to find the second name." },
  } },
  { v = "5.0.0-beta149", lines = {
    { "f", "Name marks: undid beta148 (Mentor 5.0 stands aside for 4.6): it left only Plater's name. The plate texts report now describes any other frame that shows the same name (size, anchor, texts) to find what the second name is." },
  } },
  { v = "5.0.0-beta148", lines = {
    { "f", "Name marks: the second name beside a party member was Azeroth Mentor 4.6's own name mark drawing next to 5.0's. While 4.6's name marks are on, 5.0 now draws none (its check says so). Turn 4.6's off to use 5.0's." },
  } },
  { v = "5.0.0-beta147", lines = {
    { "f", "Name marks: the plate texts report now tags which on-screen names are Mentor's own marks, to tell a second Mentor mark from another addon's text." },
  } },
  { v = "5.0.0-beta146", lines = {
    { "f", "Name marks: also hides Plater's special name text (ActorNameSpecial), which is the green name that stayed beside Mentor's mark." },
    { "f", "Name marks: plate texts report no longer raises taint errors (it stopped measuring restricted texts) and shows the real alpha." },
  } },
  { v = "5.0.0-beta145", lines = {
    { "f", "Module pages: the Open test marks button moved to the top row. On a long page (Nameplates) it sat at the bottom and ran over the last settings." },
    { "f", "Name marks: also looks at Plater's own second frame (unitFramePlater) when hiding the plate's name." },
  } },
  { v = "5.0.0-beta144", lines = {
    { "f", "Name marks: \"Hide the plate's own name\" now works with every Place (Above, Below, Middle), not only On the name. Before, a party member showed two names, the plate's own and Mentor's mark." },
  } },
  { v = "5.0.0-beta143", lines = {
    { "f", "Rotation Lab > Options: the list was longer than the window and ran over the Stop the lab and Stop recording buttons. The options now sit inside the scroll area, so nothing overlaps." },
  } },
  { v = "5.0.0-beta142", lines = {
    { "f", "Move windows: History, Test windows, Defaults and Report guide were missing from the list. They are in it now, so Move shows every window Mentor has." },
  } },
  { v = "5.0.0-beta141", lines = {
    { "f", "NPC icons: fixed an error that fired on every friendly NPC plate when another plate addon (Plater) hands out protected frames. Mentor now asks safely, and remembers each plate's health bar and level badge instead of searching it again every time an NPC appears (that search made the World part's memory climb to 45 MB)." },
  } },
  { v = "5.0.0-beta140", lines = {
    { "c", "Addon manager Report: now lists the text of the Lua errors (newest 16), not just the count per addon." },
  } },
  { v = "5.0.0-beta139", lines = {
    { "n", "NPC icons: the NPC you are escorting gets an icon. Mentor reads the \"Escort ...\" objective in your quest log (for example Escort Lynessa Duskblossom) and marks the NPC with that name. Turn it off in Settings > Nameplates > NPC icons > Escort quest NPCs." },
  } },
  { v = "5.0.0-beta138", lines = {
    { "f", "Fixed a freeze in fights: History compared your health while the game hides it from addons, raising an error on every health change (27,000 times in one session). It now skips hidden numbers." },
  } },
  { v = "5.0.0-beta137", lines = {
    { "f", "Cards you close with the x (Last loot, Rotation lab session, Fight recap and the rest) now stay closed after combat and new content. Click the card's dock icon to open it again." },
  } },
  { v = "5.0.0-beta136", lines = {
    { "n", "Addon manager: addons are grouped into sections by suite (click a title to fold it, Fold all / Open all), with a Blizzard addons switch, search by name, title or author, and new filters (On demand, Out of date, Problems)." },
    { "n", "Addon manager: Report opens a copyable report with every loaded addon's frame time and memory, what is off or out of date, Lua errors by addon and how the last switches went. Rows show version, author and why an addon could not start." },
    { "c", "Addon manager: shift-click a set to replace it with what is on now. Not ported yet: FPS and ping history, per-file error list, share, scope for all characters." },
  } },
  { v = "5.0.0-beta135", lines = {
    { "c", "Home: Next steps also tells you when a Rotation Lab test is running (click opens the Lab). Move windows: the help line now explains Arrange all and Done." },
  } },
  { v = "5.0.0-beta134", lines = {
    { "c", "Home: the lines in Next steps are buttons now (unread mail opens Mail, full bags open Gear)." },
  } },
  { v = "5.0.0-beta133", lines = {
    { "n", "Move windows: an Arrange all button lays every shown window out in rows from the top left (and saves those places); list names are shorter so they are no longer cut off." },
    { "f", "What's new: older notes that describe a fix are now filed under Bug fixes." },
  } },
  { v = "5.0.0-beta132", lines = {
    { "f", "Home: Next steps now shows real things (unread mail, bags nearly full) or \"All clear\", instead of the porting placeholder; tile descriptions get three lines so they are no longer cut off with dots." },
  } },
  { v = "5.0.0-beta131", lines = {
    { "f", "Esc menu: the first time you press Esc, our button came out in the game's red style and the menu was the wrong size (it was right on the second open). The first open now does one extra pass, so it looks the same as the second." },
  } },
  { v = "5.0.0-beta130", lines = {
    { "c", "History: a scroll bar on the right, and class icons on the Characters tab." },
  } },
  { v = "5.0.0-beta129", lines = {
    { "f", "Cards you closed stay closed (in the dock) after a reload or login, until something new is on them or you click their dock icon." },
  } },
  { v = "5.0.0-beta128", lines = {
    { "f", "What's new: lines filed as bug fixes were hidden (they used a type the list does not show); they now appear under Bug fixes, so the page really has New features, Changes and Bug fixes." },
  } },
  { v = "5.0.0-beta127", lines = {
    { "n", "History is ported from 4.6: time per level, deaths, loot and gold, fights, supplies, world PvP, all your characters. Your 4.6 history carries over (copied once, the old data is never changed). Open it from Tools or Move/Modules; run History check to see what was imported. The 4.6 Recap and Improve links inside it are not ported yet." },
  } },
  { v = "5.0.0-beta126", lines = {
    { "c", "Move windows now shows every Mentor window at once; Done puts back exactly the windows you had open (a window you switched on or off in the list keeps that choice)." },
  } },
  { v = "5.0.0-beta125", lines = {
    { "f", "Dock: clicking the Mail or Rotation Lab icon now always opens its card (a card closed with the x stayed shut)." },
    { "f", "Rotation lab session card and the other lab cards now appear in 5.0 (they had no card system to show in)." },
    { "c", "Dock: the Rotation Lab and the lab session card are now one tile (REC badge when a test runs). Click shows the session card, or opens the Lab if there is none." },
    { "c", "Move windows now lists every Mentor window (opened or not), each with an on / off button, like 4.6." },
    { "c", "The main window grows to hold whatever page is showing, so Settings and module lists never fall below the frame." },
    { "c", "Dock: closing a card now puts its icon in the dock at once (before, it only appeared after you changed the Opens option)." },
    { "c", "Dock tags (REC, PvP, counts): the dark tag is gone, only the outlined text stays, so nothing covers the icon." },
    { "c", "When Azeroth Mentor 4.6 is installed too, its dock and cards are hidden and kept hidden (setting: Hide the 4.6 dock and cards, on by default). 4.6 itself is not changed. Cards that only 4.6 has will not show while this is on." },
  } },
  { v = "5.0.0-beta124", lines = {
    { "f", "My class: the text no longer runs below the bottom of the window; the scroll area now ends where the window ends." },
  } },
  { v = "5.0.0-beta123", lines = {
    { "c", "Dock icon tags (REC, PvP, counts): white outlined text on a dark tag, on whole pixels, instead of dark text on the accent colour. It is sharp and readable on any icon." },
  } },
  { v = "5.0.0-beta122", lines = {
    { "c", "Every button now fits its label by rule: a long label shrinks its font (down to 8 pt) and is only cut with an ellipsis after that. This is in the one button builder, so it covers every window, tab and popup, including the Talents build tabs." },
    { "c", "Module pages: the On / Open columns now line up on every row (rows were shared with the Settings page and kept its button width)." },
    { "c", "Settings page: names run up to the Open button instead of being cut short (Themes and accent colour, Checks and reminders)." },
    { "f", "Talents: the header line no longer wraps over the first row." },
    { "c", "Nothing here has been checked in game yet." },
  } },
  { v = "5.0.0-beta121", lines = {
    { "f", "Dock icons: the tag on an icon (REC, PvP, a count) is now a small tag inside the bottom edge of the icon, as wide as its text, so it no longer spills over the icon's corner." },
    { "f", "Combat text preview: the moving lines now glide at about 30 updates a second (they are moved and faded, not redrawn), so it is no longer choppy." },
  } },
  { v = "5.0.0-beta120", lines = {
    { "f", "My class: found a real bug in the grimoire page. A line about the book's required level raised a Lua error whenever you were below that level, which left the page without its text. It is fixed, and a paint error is now caught and saved quietly instead of reaching the game's error screen." },
    { "f", "Not proven: the freeze. I could not reproduce it outside the game (the harness shows no long loop), so I think the error screen was the cause. If it still freezes, run Dev tools > Errors and tell me what it lists." },
  } },
  { v = "5.0.0-beta119", lines = {
    { "f", "Combat text preview: it is now its own animation in the preview window (lines rise, arc or fall with your direction, seconds, fade, icon, name and colours) and follows every setting live. It no longer touches the real scroll on the game screen." },
    { "f", "My class: Open class guide no longer freezes the game or opens blank. The freeze was a text given no width; tab and pick buttons had no labels." },
    { "f", "Esc menu: the Mentor 5 button now hides the 4.6 button (which left a blank row and broke the alignment) and replaces the 4.6 entry in the minimap addon list." },
    { "f", "Buttons: SetText now works like SetLabel on every Mentor button, so a label can no longer come out blank." },
    { "c", "Nothing here has been checked in game yet." },
  } },
  { v = "5.0.0-beta118", lines = {
    { "f", "The window options popup (the ... button, also on the dock) can no longer open off screen: it opens below, above or beside the window and is pulled back inside the edges." },
    { "f", "Cards: a line that wraps now gets a taller row, so lines no longer overlap (Rotation lab session, Contested land)." },
    { "c", "Options popup: long line names get a full-width row instead of overlapping a neighbour." },
    { "f", "Button text is placed on whole pixels, which should fix the blurry text (Open lab). Rotation Lab options show their full names in one column; Settings tiles no longer clip their names." },
    { "c", "Nothing here has been checked in game yet." },
  } },
  { v = "5.0.0-beta117", lines = {
    { "n", "Tooltip at the cursor: put the game tooltip at the cursor, right or left of it, with offset. Off until you pick a place." },
    { "n", "Mana and health alert: a movable warning when your power runs low, by class. Off by default." },
    { "n", "Mana drink macro: \"Mentor Mana\" picks your best drink out of combat and mana potion in combat; you can add your own items. A key can be set in Key Bindings." },
    { "n", "Dot next (warlock, priest, hunter): a small panel in combat listing mobs missing your damage-over-time spells. Off by default." },
    { "n", "Esc menu: one Azeroth Mentor button (left Mentor, right addon manager) and an entry in the minimap addon list." },
    { "n", "Macro ranks: Mentor macros named AM ... move up to the highest spell rank you know. Never in combat, every change logged." },
    { "c", "Nothing here has been checked in game yet. Talent auto-learn was already in 5.0 (Talents)." },
  } },
  { v = "5.0.0-beta116", lines = {
    { "n", "Combat text: floating damage, healing and damage taken with the ability icon and name; damage you take and healing on the left, your damage on the right. Off by default." },
    { "n", "Combat text: scroll direction, distance, seconds, fade, arc and fountain; text and icon size, crit size, outline, colours; place the two areas with sliders; a sample button; live preview." },
    { "n", "Combat text: optional automatic switch-off of the game's own damage numbers (put back when you turn it off)." },
    { "n", "My class: warlock grimoire order of importance, buy order and every grimoire with its vendors; hunter pet families (diet, skills, ranks); weapon and dual-wield rules for your class." },
    { "n", "My class (warlock): tags on each grimoire at a vendor (BUY #1, Already known, Skip, Level N), and Mentor remembers every demon spell it has seen you know." },
    { "c", "Not ported yet: pet damage in combat text (needs the combat log), the combat text font picker and drag mover, and the spotted-pet line in pet families. Nothing here has been checked in game." },
  } },
  { v = "5.0.0-beta115", lines = {
    { "n", "Keys: Write plan, Undo and Put back. Off until you turn on \"Let Mentor change my keys\". Never in a fight; a key another command uses is kept, not taken; a bar key changes the bar button." },
    { "f", "A setting can now be limited to a class: the Hunter pet feed-and-mend card setting no longer shows for other classes." },
    { "c", "Not ported yet: the key picture (keyboard drawing) and moving keys by hand. Not checked in game." },
  } },
  { v = "5.0.0-beta114", lines = {
    { "n", "Party: one speaker. Only one Mentor in the group speaks a line (a roll tip, an upgrade note), so the chat is not repeated; setting on the Party page." },
    { "n", "Combat: a damage meter line after each fight (Combat check shows it)." },
    { "n", "Addons: profiles per specialization, CPU use, sorting, and an option to apply a profile when you switch spec." },
    { "n", "Talents: marks and dimming in the talent window (Talents check)." },
    { "n", "Name marks over the plates of party, friends, Battle.net friends and guild (off until you turn it on; Name marks check)." },
    { "n", "Coin over the nameplate of a vendor that sells something a quest still needs (off by default)." },
    { "c", "Modules can now hook a game function at login and load only when it is used." },
    { "c", "Not ported yet: profession overlays beside the trade window, and writing keys with Undo and the key picture. None of this beta has been checked in game." },
  } },
  { v = "5.0.0-beta113", lines = {
    { "n", "Rotation Lab: new Recording tab (Record fights / Stop recording, the self-check that lists problems found in your fights, and the fights list) and a Rules now tab that shows every rule and why it is or is not firing. Clear recordings button. The recorder is the 4.6 one, unchanged. /am5 lab rec opens the tab. Not tested in game yet." },
  } },
  { v = "5.0.0-beta112", lines = {
    { "n", "NextPress minimap button is back (ported from the 4.6 one): left-click opens the rotation editor, right-click toggles AoE mode, Ctrl-click locks or unlocks the icon, Shift-click opens the NextPress check report, drag moves it round the minimap. Turn it off with the Minimap button setting. Not tested in game yet." },
    { "n", "Key bindings: Key Bindings > AddOns > Azeroth Mentor 5 now has NextPress AoE mode, major cooldowns and the rotation editor. The NextPress files load on the first press." },
  } },
  { v = "5.0.0-beta111", lines = {
    { "n", "NextPress rotation editor is back (ported from the 4.6 NextPress options): open it from the NextPress module (Rotation editor) or /am5 np edit. Three lists: Rotation (per spec), Defensives and Heals. Each row moves up or down, switches on or off, or is removed; add a spell by name; Edit as text; Export and Import; Back to built-in list. Not tested in game yet." },
    { "n", "A spell you have not learned yet shows in red in the list. Nothing in the editor runs unless the window is open." },
  } },
  { v = "5.0.0-beta110", lines = {
    { "n", "Dock: cards can now carry a colour tint (icon and chip), a badge beside the title and a live tooltip (the PvP zone card uses all three: its colour follows who holds the zone, a PvP badge shows when you are flagged, Shift in the tooltip lists every colour)." },
    { "n", "Dock: a real Rotation Lab tile replaces the placeholder when the Lab module is on. Click opens the Lab, right-click starts or stops the test, and a red REC badge shows while a test or recording runs." },
  } },
  { v = "5.0.0-beta109", lines = {
    { "n", "PvP zone card is back: one dock card that says who holds the zone you are in (Alliance, Horde, contested, sanctuary, free-for-all) and whether you are PvP flagged. Hidden inside dungeons, raids and battlegrounds. The zone table is a new small folder (Zone data) that loads only when the card needs it." },
    { "n", "Run the PvP zone check action to see what the game says and what the table says for your zone; a disagreement is saved so the table can be fixed. Not tested in game yet." },
  } },
  { v = "5.0.0-beta108", lines = {
    { "n", "Dungeon boss bar is back: inside a dungeon or raid a window with the bosses in order, a check on each one killed, a gold ring on the one you are on, loot on hover, right-click to mark one by hand. The boss lists are a new small folder (Dungeon data) that loads only when you enter a dungeon." },
    { "n", "Try it outside a dungeon: Combat > Dungeon boss bar > Show an example. In a dungeon, run the Dungeon bar check action. Not tested in game yet. Pet care: the check no longer prints Hunter-only lines for a Warlock." },
  } },
  { v = "5.0.0-beta107", lines = {
    { "n", "4.6 NextPress and the 4.6 lab now stand down by themselves while 5.0 NextPress and the Rotation Lab are on (they were drawing a second icon beside 5.0's). Switch the 5.0 module off and 4.6's copy returns. Nothing else of 4.6 changes." },
  } },
  { v = "5.0.0-beta106", lines = {
    { "n", "Pet care (Hunter and Warlock): a card when your pet is dead or not out, a Hunter card to feed (with the food in your bags that its family eats) or mend it, a line on enemy tooltips before you pull, pet-food lines on item tooltips, and the Feed Pet macro window where you allow foods and put them in order." },
    { "n", "Run the Pet check action (module Pet care) to see the pet state, diet and macro text. Not tested in game yet. If 4.6 Mentor or the standalone NextPress is still in your AddOns folder, switch it off: both draw their own icons next to 5.0." },
  } },
  { v = "5.0.0-beta105", lines = {
    { "n", "Rotation Lab is back: the real 4.6 lab (damage-meter reading, on/off tests of your rotation spells, noise check, rules learned, mana and wand tests, simulator, proven lists, session steps) runs from its own folder that loads only when needed. It starts by itself a few seconds after login, like 4.6. Open it from the Combat area: tabs Session, Status, Rules learned, Spells, Mana and wand, Gear, Data, Options. Every report has Copy this page." },
    { "n", "Needs the game's damage meter switched on (the lab offers to). Not ported yet: the recorder window, import of your 4.6 lab data (your 4.6 lab results are not copied over; the lab starts fresh and the shipped findings stay)." },
  } },
  { v = "5.0.0-beta104", lines = {
    { "n", "NextPress fix: the icon update failed every tick (a function was lost when unused 4.6 code was cut out). Restored; the icon should now draw." },
  } },
  { v = "5.0.0-beta103", lines = {
    { "n", "NextPress is back: the real 4.6 engine (rotation lists for every class, key text from your action bars, defensive and heal pick, healer helper, opener with no target) now runs from its own folder that loads only when the module is on. Settings: Show, Look and Rotation tabs, with a sample icon when you change a look setting. WoW Forever only." },
    { "n", "Run /am5 np why to copy a report of what it reads and why it picked a spell. /am5 np spec lists the profiles; /am5 np aoe and /am5 np cds toggle. Coming soon: rotation editor, import/export, minimap button, and the Rotation Lab." },
  } },
  { v = "5.0.0-beta102", lines = {
    { "n", "Bag review: the verdict is back to the 4.6 depth. Every row keeps ALL its reasons with how sure Mentor is and where each came from (hover a row). Added from 4.6: quest items checked against your quest log, ammo vs your ranged weapon, profession tools, Warlock Soul Shards, Waylaid Crates, bag upgrades and bank-slot bags, crafting goods checked against your professions, other characters who could use it, Auction House price from Auctionator or TSM, and the Use-effect warning before vendoring. Right-click a row now cycles always keep, always sell, back to Mentor's call." },
    { "n", "Not ported yet: wrong-stats group, quest database (needs Forever data), disenchant badge, party gear. Say which you want next." },
  } },
  { v = "5.0.0-beta101", lines = {
    { "n", "Cards: every card window has Show this card On/Off in its options (the ... button); the dock cog has Cards off with a click to bring them all back (ported from 4.6)." },
  } },
  { v = "5.0.0-beta100", lines = {
    { "n", "New dock (3C Prism look): the AM button is now the dock's first icon, a Prism gem in your accent colour (click opens Mentor, right-click hides the dock, /am5 dock brings it back). Then Bug report, a tile for every card that is hidden or snoozed (hover shows its lines, click shows it, right-click snoozes it, badge numbers), and a cog with the same options popup as every window plus Opens (right/left/down/up), Icons (small/medium/large) and Badges. Not yet ported: the per-card On/Off catalog and the recording button." },
  } },
  { v = "5.0.0-beta99", lines = {
    { "n", "Mail: every tab is now the same window size, and the Send tab uses the same theme as the inbox (dim labels, inset boxes in the window's colours instead of the game's gold labels and borders)." },
  } },
  { v = "5.0.0-beta98", lines = {
    { "n", "Mail: History tab (what you took and sent, last 300) and Characters tab (what is waiting on each of your other characters, days left, click to send them mail), ported from 4.6. Open each character's mailbox once so Mentor can note what is in it. The 4.6 search box on those two tabs is not ported yet." },
  } },
  { v = "5.0.0-beta97", lines = {
    { "n", "Mail, Send tab (ported from 4.6): name suggestions and type-ahead under To (your characters, recent names, friends, guild), My characters buttons in class colours, the greyed AZ Mail subject, a character count, and a postage line. Not yet ported: History and Characters tabs (next)." },
  } },
  { v = "5.0.0-beta96", lines = {
    { "n", "Fishing panel: the all-sessions line now shows the catch count as well as the value, and the value uses the Auction House price (same as the session) instead of vendor price only, which was 0 for fish." },
  } },
  { v = "5.0.0-beta95", lines = {
    { "n", "Places: new Trainer button. It shows the nearest trainers for the professions that are at the top of their rank (next rank due, e.g. Fishing 75/75), or for all your professions when none is capped. Click a line to be led there." },
  } },
  { v = "5.0.0-beta94", lines = {
    { "n", "Fishing session now survives a /reload (4.6 did this; the first 5.0 port kept it in memory only, so your count restarted). New session clears it." },
  } },
  { v = "5.0.0-beta93", lines = {
    { "n", "The AM5 button is now a small book icon (still movable, click to open)." },
  } },
  { v = "5.0.0-beta92", lines = {
    { "n", "Fishing extras (ported from 4.6): sounds for a catch, a fish that got away and time to cast again; a louder splash while a line is out (your volumes come back 30 seconds after the last cast); and a bobbing icon above your own bobber that replaces the game's cogwheel. Each has its own switch under Fishing, Alerts; Test sounds is a Fishing page action." },
  } },
  { v = "5.0.0-beta91", lines = {
    { "f", "The Fishing bar is back, ported from 4.6: with a pole in your bags it is just an icon you click to equip it; with the pole on it shows the next step (Equip pole / Put on lure / Cast / Reel in: press KEY), your skill and the lure, in the colour of the step, with the put-my-weapons-back button beside it. Drag it to move it. In beta85 I had hidden it behind the session panel, which left no way to equip the pole." },
    { "f", "Also from 4.6: the game's soft-target Interact option is switched on while a pole is equipped (that is what lets the key reel in the bobber) and put back after, and an Auto-loot while a pole is equipped option (off by default)." },
  } },
  { v = "5.0.0-beta90", lines = {
    { "n", "Fishing guide (copied from 4.6): what to do at your skill, the lures and poles you have, the Nat Pagle quest with the fish you hold, trainers for your side and the good-to-know list. Fishing page, Fishing guide." },
    { "n", "Fishing key window (copied from 4.6): Set key... (press a key or a mouse button; Esc cancels, Delete clears), Middle mouse, Mouse 4 and Clear key, with the keys that fish now. Fishing page, Fishing key." },
  } },
  { v = "5.0.0-beta89", lines = {
    { "f", "Beta88 said it had a Set fishing key action but the code for it was not in the package (the action did nothing). It is in now: press the key you want; it lets go of the keyboard first and never holds it more than ten seconds. If setting the key still freezes the game, tell me exactly what you pressed." },
  } },
  { v = "5.0.0-beta88", lines = {
    { "f", "Fishing: the old small Fish window (the broken one with the big icon and no text) no longer shows while the Fishing session panel is on; the panel has the Cast, Lure and weapons-back buttons, and the key still works." },
  } },
  { v = "5.0.0-beta88", lines = {
    { "n", "Fishing key you can set: a Fishing key box on the Button tab, and a Set fishing key action on the Fishing page (press the key you want; Esc cancels, Backspace goes back to the Interact key). Blank keeps the Interact key." },
    { "f", "The small Fishing window: the Fishing button action now opens the panel when the panel is on, and the small window's picture, label and weapons-back button no longer overlap." },
  } },
  { v = "5.0.0-beta87", lines = {
    { "f", "Mailbox: the first take-by-contents button now reads Consumables instead of a cut-off Cons..." },
  } },
  { v = "5.0.0-beta86", lines = {
    { "c", "Mailbox is back to the 4.6 layout: Mail / Send tabs, one icon per filter with the Inbox count, a wide search box and a sort button, class-coloured senders, items in their quality colour, a days column and a slots column, a scroll bar, the read pane, a Waiting / Taken / Sent line, a Collect button that becomes Collect selection, and the Cons / Reagents / Gear / Other buttons that take only those items. All sold / bought / expired show how many there are." },
  } },
  { v = "5.0.0-beta85", lines = {
    { "f", "Friendly NPC plates: Mentor now fades the health bar and level badge on every friendly NPC plate (not only the ones that get an icon). Probe plates showed the game's own plate parts, which were never hidden for NPCs with no icon." },
    { "n", "Fishing session panel (the 4.6 layout is back): skill rank and bar, Just caught with AH and vendor prices, what bites here, lure picker, Catches / Value / Per hour tiles, the catch list with AH, V and Total columns, All combined and all sessions, and Cast, Lure and Put-my-weapons-back buttons in the header. AH prices come from Auctionator or TSM when loaded. It replaces the small log card and the small Fish window while it is on (Fishing, Log tab)." },
  } },
  { v = "5.0.0-beta84", lines = {
    { "f", "Friendly NPC plates still showed a health bar and level badge: with Names only on, Mentor now also fades any health bar or level part it finds on a plate it puts an icon on (and restores it when the plate is reused). Probe plates now lists what it found on the first plate." },
  } },
  { v = "5.0.0-beta83", lines = {
    { "f", "Friendly NPC plates no longer show a health bar or level badge: a new Names only option (on by default, Nameplates, NPC icons) uses the game's names-only setting while the NPC plates switch is on, and puts it back when you turn either off." },
    { "c", "Look pass 3: the mailbox list takes your accent for selected letters, its filters are flat tabs, the Collect button is the main button, and the Fishing window icons get a thin edge in your accent." },
  } },
  { v = "5.0.0-beta82", lines = {
    { "c", "Look pass 2, the picked 3C Prism cards: a card now takes your accent colour (an accent line, a tinted title bar and the icon in a small tint chip), its lines sit on their own strips, and the first button is the main action in solid accent with dark text. The ... options popup got an accent bar under its title and shows chosen options (Minimal, Lock, Collapse, Auto-fit) as chosen. Still to do from 3C: the three-way Size choice and the thick opacity slider in that popup, and rounded corners (the game has no round corners without art)." },
  } },
  { v = "5.0.0-beta81", lines = {
    { "c", "Look pass 1, the picked Obsidian Slate (Settings 1B) style on every settings page: near-black panels with thin 1px lines, a 1px border and a neutral title bar, section headers in small capitals with a 2px rule, small square check boxes (filled with your accent when on) in place of the full-width green bars, thin sliders with an accent fill (drag, click or scroll), flat tabs with an accent underline, and chosen buttons that read in the accent colour. Applies to Keys, Nameplates, Party, Combat, Fishing and every other page that draws module settings. The mailbox and the fishing windows are next." },
  } },
  { v = "5.0.0-beta80", lines = {
    { "n", "Party: your group with level, distance and a click for an arrow to that member (works outside dungeons); friends who are online with a click to invite; and which party members also run Mentor 5 (a tiny hello over the addon channel, nothing in chat, once a minute and only in a group; switch in Party settings). Mentor never invites anyone by itself. Open with /am5 party. Run Party check to see hellos sent and received. The one-speaker rule for upgrade messages and auto party chat are still coming soon." },
  } },
  { v = "5.0.0-beta79", lines = {
    { "f", "Keys: the Plan tab was empty because the spellbook was read the old way, which Forever does not answer. It now reads the newer spellbook too, never keeps an empty read, and Keys check says how many spellbook entries it read." },
  } },
  { v = "5.0.0-beta78", lines = {
    { "n", "Keys (first part): the easiest key for each spell you know, by what the spell is for (main buttons on 1 2 3, interrupt on V, defensive on Z, movement on X, buffs far away, mounts and tracking none). Ideas stay put once shown; a spell you learn takes a free key. Tabs: Plan, No key, Later. Open with /am5 keys or from Tools. It only suggests: writing keys, Undo and the key picture come next. Run Keys check to see what it planned." },
  } },
  { v = "5.0.0-beta77", lines = {
    { "f", "Nameplates: two icons on every NPC. The 4.6 Azeroth Mentor addon was drawing the same icons on the same plates. 5.0 now pauses its icons while the 4.6 addon is loaded with its NPC icons on (the Nameplate check says so)." },
    { "n", "Settings page: it only had Look and What's new, so nothing like Nameplates could be found there. It now lists every feature that has a page, in two columns, each with an Open button that goes straight to that feature's settings (the same page you reach from the side menu). Earlier notes said 'Settings > Nameplates' and so on: that means this list." },
  } },
  { v = "5.0.0-beta76", lines = {
    { "n", "Nameplates: found why no NPC icon ever showed. The icons hang on nameplates, and the game draws no nameplate over friendly NPCs unless its own option 'friendly NPC nameplates' is on. 4.6 had a switch for it; 5.0 did not. It is back: Settings > Nameplates > NPC icons > 'Also turn on friendly NPC nameplates'. It switches the game's option on, remembers what it was before, and puts it back when you switch it off. Turn it on, then walk up to a vendor." },
  } },
  { v = "5.0.0-beta75", lines = {
    { "n", "Mail freeze fixed (found from your bug report): the mailbox read the letter count with a call that returns two numbers and fed both to tonumber, which throws an error whenever you have more than 36 letters waiting. It threw about 25,000 times as the window opened, which is the ~10 second freeze. The same mistake is fixed in 14 other places (Quality of life, Talents, loot, vendor lookups, mail send). Repeated errors now collapse into one line with a count, so one noisy error can no longer hide the others in the Dev report." },
  } },
  { v = "5.0.0-beta74", lines = {
    { "n", "Nameplates: NPC icons still did not show. Errors while drawing them are now reported instead of swallowed, and the module page has a Probe plates action that lists every plate near you: its name, whether it is a player, what the line under its name says, what Mentor decided it is, and whether an icon frame is shown. Stand next to a vendor or innkeeper, press Probe plates, and send me the text." },
  } },
  { v = "5.0.0-beta73", lines = {
    { "n", "Mail send screen: the Message box was a thin strip with a big empty gap under it, and clicking the gap did nothing. It is now a full-height box with the same border as the other boxes, and clicking anywhere in it starts typing. Not checked in game." },
  } },
  { v = "5.0.0-beta72", lines = {
    { "n", "Mail: opening the mailbox could freeze the game for about 10 seconds. Cause (found by reading the code, not yet measured in game): every read of the mailbox ran the gear upgrade check on every attached item, and it was read many times while the window opened. Each item is now worked out once and kept for 3 minutes, a read spends at most about 12 ms on new items, and the rest fill in a moment later (the upgrade marks may appear a second after the list). If it still freezes, run the Mail check in the module page and press Profile on in the Dev report, then open the mailbox and send me the report." },
  } },
  { v = "5.0.0-beta71", lines = {
    { "n", "Fixed: NPC icons did nothing next to Plater, because Mentor treated Plater as a replacement for them. Plater, Platynator and ElvUI do not draw NPC icons, so Mentor no longer steps aside for them. Icons are drawn above the plate with its own small frame." },
    { "n", "Combat (/am5 combat): a recap card when a fight ends (how long, who you fought, how low your health went, one tip), and a different card when you die. Forever does not let addons read the combat log, so the killer is a best guess: the enemy player who was fighting you, or the last enemy you were fighting, and the card says so. The window lists your fights, your deaths and the players who have killed you. Players who killed you before are marked when their nameplate, target or mouseover shows them: a skull and KILLED YOU over the plate, a card, and an optional sound, each with its own switch (this is the Nemesis alert). Honorable kills you make are counted against the same list. Game damage-meter totals are coming soon. Not checked in game: use Test recap card and Test killed-you alert in the module page, then run the Combat check." },
  } },
  { v = "5.0.0-beta70", lines = {
    { "n", "Nameplates: NPC icons are in. A small picture over friendly NPCs: an anvil for repair vendors (green, yellow or red by how worn your gear is), the class icon for class trainers, a profession mark, a coin bag for vendors, and flight masters, auctioneers, bankers, innkeepers, stable masters and PvP quartermasters. Each kind has its own switch; size, place and see-through are adjustable. Mentor learns what an NPC is from the line under its name and from the vendor, trainer, flight, auction and bank windows you open. It draws only its own small frame; it never touches the nameplate, so it sits next to Plater and others. Name marks and the quest-vendor coin are coming soon. Not checked in game: run the Nameplate check in the module page." },
  } },
  { v = "5.0.0-beta69", lines = {
    { "n", "Talents (/am5 talents): your build as an ordered list. Done picks are green, the NEXT pick is gold, the rest are grey. Pick the kind of build (leveling, damage, tank) at the top. The ranks are read from the game when it lets Mentor, and estimated from your level when not. 'Learn for me' (off until you switch it on) spends each new point on the NEXT talent, one at a time, out of combat, and stops for the session if the game refuses. New companion folder AzerothMentor5_Class holds the talent trees and builds of every class (loads only when Talents opens, or at login only if Learn for me is on). Marks on the game's own talent window are coming soon. Not checked in game: run the Talents check in the module page." },
  } },
  { v = "5.0.0-beta68", lines = {
    { "n", "Quality of life (Settings > Quality of life): a sell-junk button at vendors, and four things Mentor can do by itself, each with its own switch and all OFF until you turn them on: sell grey junk, repair with your own gold, accept party invites from friends, accept and turn in quests (it stops when you must choose a reward). Mentor says what it did, and holding Shift skips it. Only the switches that are on listen to anything. Not checked in game yet: run the Quality-of-life check in the module page." },
  } },
  { v = "5.0.0-beta67", lines = {
    { "n", "Addon manager (/am5 addons): one window. Click an addon to turn it on or off for this character (what it needs comes with it; turning off one that others need asks for a second click). Save the addons that are on as a set, click a set to apply it, right-click to delete it. A Changed filter and a count show what needs a reload; Reload is a button, never automatic. Measure memory reads each addon's memory when you press it. CPU, problems and spec profiles are coming soon." },
  } },
  { v = "5.0.0-beta66", lines = {
    { "n", "Mail: Mentor's own send screen is in the mail window now (the Send mail button, or the game's Send tab). To, subject, message, gold / silver / copper, the 12 attachment slots (right-click items in your bags to add; click a slot to take it off), people you wrote to lately as buttons that also fill the remembered subject, and a Send button that sends extra letters when you kept more than 12 items. 'Game's send screen' shows the game's own one if you prefer it." },
  } },
  { v = "5.0.0-beta65", lines = {
    { "n", "Professions: at a training step, click a trainer to be led there with the arrow and the game's map pin (the same arrow as Places). The zone map numbers are from memory and not checked in game; if a trainer shows 'Not in this zone' in the right zone, tell me which one." },
  } },
  { v = "5.0.0-beta64", lines = {
    { "n", "Professions: one window (/am5 professions) with a tile for every profession you have and an All tile. A profession tile shows only that profession: what to craft now and how many, the skill colours, the materials with have / need, and at a training step the trainers on your side. Each line type has its own on/off in the window's ... options. The leveling data is its own on-demand folder (AzerothMentor5_Professions). Arrow to the trainer and the crafting-window and vendor overlays are coming soon." },
  } },
  { v = "5.0.0-beta63", lines = {
    { "n", "Vendor: vendor lookups are built. An item a quest in your log still needs gets a tooltip line saying who sells it (nearest first), and Vendor > Where to buy shows a card with every such item and its nearest vendor. Vendors you open are remembered and win over the seed list. The seed list is its own folder (AzerothMentor5_VendorData) and loads only when a lookup is asked for. The coin over quest vendors' nameplates stays coming soon until the Nameplates port." },
  } },
  { v = "5.0.0-beta62", lines = {
    { "n", "Loot: the left-behind pop-up is built. Close a loot window with items still in it and a card shows what you left and why (bags full, or not picked up), quest items first. Settings > Loot > Left behind turns it off; Loot > Left behind shows it again. Nemesis moves to the Combat port (it needs the PvP death log)." },
  } },
  { v = "5.0.0-beta61", lines = {
    { "n", "Mail: Mentor now has its own inbox in place of the game's (Settings > Mail > Inbox turns it off). One row per letter with the item picture and count, sender, subject, days left and gold; filters, search, sort, a read pane, Take (one letter, selected letters or all shown), Return and Delete finished. The game's mailbox is hidden, not removed, and comes back on its Send tab. Mentor's own send screen is next." },
  } },
  { v = "5.0.0-beta60", lines = {
    { "n", "Mail panel: every line has the item's picture, and hovering it shows the item tooltip. Settings > Mail > Panel can switch off the picture, verdict, sender, and turn on days left." },
    { "n", "Places: every list line and kind button has its picture. Settings > Places can switch off the arrow's name and distance, and the list's icons, distance and zone line." },
    { "n", "Fishing window: the key line and the weapons-back button can each be switched off in Settings > Fishing > Button." },
  } },
  { v = "5.0.0-beta59", lines = {
    { "f", "Mail panel: the window was still about 30 pixels too short, so the last lines and the '+ more letters' line hung out of the bottom. The height now counts the title, buttons and every line." },
  } },
  { v = "5.0.0-beta58", lines = {
    { "f", "Mail panel: with more than 20 letters the lines ran out of the bottom of the window. It now shows 20 and counts the rest on one line; Take all still covers every letter." },
  } },
  { v = "5.0.0-beta57", lines = {
    { "f", "Mail panel: letters the game has not loaded yet (the later pages of a long inbox) showed as 'Letter ?:'. They now say so, in grey. Open the next page of the inbox and they fill in." },
  } },
  { v = "5.0.0-beta56", lines = {
    { "n", "Mail: multi-letter send. On the game's Send tab, when the 12 attachment slots are full, right-click more bag items: they wait in a small More letters window. Send all letters mails the game's slots as letter 1 and the waiting items as more letters (up to 5) to the same person with the same text, subjects like Ore (2/3), each after the last is delivered. Nothing is sent until you press the button. Switch off in Mail settings > Send." },
    { "n", "Mail has no coming soon items left." },
  } },
  { v = "5.0.0-beta55", lines = {
    { "n", "Mail: remembered subject. When you mail someone you have mailed before and the subject is empty, the last subject you used for them is filled in (on leaving the name box). Switch off in Mail settings > Send." },
    { "n", "Still coming soon in Mail: the multi-letter send (more than 12 attachments over several letters)." },
  } },
  { v = "5.0.0-beta54", lines = {
    { "f", "Professions page: the Fishing tile now opens the Fishing module page (log, fishing button, settings) instead of the test windows. Before, there was no way to reach the fishing settings." },
  } },
  { v = "5.0.0-beta54", lines = {
    { "n", "/am5 <module> opens that module's page directly with its settings: /am5 fishing, /am5 places, /am5 mail, /am5 trainer, /am5 items. Fishing settings are also under Professions > Fishing." },
  } },
  { v = "5.0.0-beta53", lines = {
    { "n", "Fishing button and key (off until you switch it on in Fishing settings). A small Fishing window with a clickable button that equips your pole, puts on the best lure and casts. While a pole is equipped the game's Interact key (or a spare unused key) does the same, and reels in while the line is out. It only works out of combat and never changes your saved key bindings. A second button puts your weapons back." },
    { "n", "Fishing page > Fishing check copies what the button sees (plan, keys, pole). Still coming soon in Fishing: the extras." },
  } },
  { v = "5.0.0-beta52", lines = {
    { "n", "Places: spots you find yourself. Open a repair vendor, bank, auction house, flight master or a mailbox and, if it is not on the list yet, Mentor writes the spot down and it shows in Places from then on. Switch off in Places settings." },
    { "n", "Places has no coming soon items left." },
  } },
  { v = "5.0.0-beta51", lines = {
    { "n", "Places: Party arrow button (also on the Places module page). It points at the nearest member of your group and switches to whoever is nearest, picking again once a second. Close the Arrow window to stop. It needs a known position, so it is silent inside instances." },
    { "n", "Still coming soon in Places: map spots you find yourself." },
  } },
  { v = "5.0.0-beta50", lines = {
    { "f", "Places arrow: it now uses Mentor's own arrow picture (the first one showed as a grey blob), and the window is called Arrow so its title is not covered by the buttons." },
  } },
  { v = "5.0.0-beta49", lines = {
    { "n", "Places module: /am5 places or the Places page. Pick Bank, Auction House, Flight master, Inn, Repair, Mailbox, Class trainer, Class quest, Stable master, Spirit healer or Battlemaster and see the nearest ones with distances. Click one and Lead me there shows an arrow with the distance and also sets the game's map pin (switch off in Places settings)." },
    { "n", "Lead me there is a normal 5.0 window, so it moves, scales and has the same options popup. It only updates while it is on screen." },
    { "n", "Still coming soon in Places: the party arrow and map spots you find yourself. Use Dev tools > Test windows to mark what works." },
  } },
  { v = "5.0.0-beta48", lines = {
    { "n", "Works with the frozen 4.6.304: 5.0 now tells 4.6 which of its files 5.0 has replaced (quest glow, buy plan, alt items, enemy alert, mail), and 4.6 skips them at load. Future 5.0 modules switch 4.6 off the same way, with no new 4.6 build." },
  } },
  { v = "5.0.0-beta47", lines = {
    { "f", "A card closed with its x now stays closed while the same thing is on it. Before, the trainer card came back a second later on the next trainer rescan. It returns when its content changes, when the thing that raised it is over (trainer closed, mail collected), or when you press the module's Show button." },
  } },
  { v = "5.0.0-beta46", lines = {
    { "f", "The Detect button on every module page could only switch detection off, never back on. It toggles both ways now." },
    { "f", "Trainer notebook: the spell status is taken from the second slot whatever the third slot holds (the game sends a number there), so spells are no longer skipped." },
  } },
  { v = "5.0.0-beta45", lines = {
    { "f", "Trainer notebook: this game version hands back the spell status in the slot 5.0 expected the rank in, so every trainer spell was skipped and the notebook stayed empty. The status is read from either slot now, and spells with no rank given are told apart by the level the row asks for." },
  } },
  { v = "5.0.0-beta44", lines = {
    { "c", "Trainer check also lists the version and what the game reports for the trainer services, to find why the notebook stays empty." },
  } },
  { v = "5.0.0-beta43", lines = {
    { "f", "Trainer order numbers: if the trainer was already open when 5.0 loaded (after a reload), the notebook stayed empty and no numbers showed. 5.0 now reads an open trainer itself the first time it needs the notebook." },
  } },
  { v = "5.0.0-beta42", lines = {
    { "n", "Trainer page: a Trainer check button. At the trainer it lists what 5.0 sees (the trainer window, notebook size, rows found and matched) in a window you can copy." },
  } },
  { v = "5.0.0-beta41", lines = {
    { "n", "Trainer order numbers: at your class trainer, each spell row gets a number for the order to learn them (green learn now, yellow soon, grey later, orange with a $ save up first). Hover a number for the reason and the price. Clicks pass straight through to the trainer. Switch and size are in Trainer settings, tab Window." },
    { "c", "The order uses your trainer notebook: a stronger rank of a spell you already use comes first, ties go to the lower level. The 4.6 spell-group scoring is not ported yet." },
  } },
  { v = "5.0.0-beta40", lines = {
    { "n", "Mail panel: opens beside the mailbox with one line per letter and a verdict (upgrade for you, gold, sold, bought, returned, items, letter, cash on delivery). Take all collects what you want and stops when only a set number of bag slots are free. Cash-on-delivery letters are never taken, nothing is ever sent. Switches for gold, auction letters and items, plus the slots to keep free, are in Mail settings, tab Panel." },
    { "c", "4.6 stops showing its own mail panel only if you choose to turn it off in its Azeroth Mentor 5 list." },
  } },
  { v = "5.0.0-beta39", lines = {
    { "n", "Ready? bar: a small movable bar with one coloured chip per check line (red needs attention, yellow soon, green fine). Click a chip for detail, right-click to snooze it for an hour. Off by default: turn it on in Checks and reminders, tab Bar, or press Show Ready? bar." },
  } },
  { v = "5.0.0-beta38", lines = {
    { "f", "Dev report: the button row was wider than the window and ran off its edge. It now wraps onto a second row and the text box moves down to fit." },
  } },
  { v = "5.0.0-beta37", lines = {
    { "f", "Button rows now lay themselves out at the width of their text (new Window.Flow): the module page header and actions, settings tabs, Coming soon tabs and dock card buttons. No more overlapping labels, and no gap where a button is hidden (Detect, Set default)." },
  } },
  { v = "5.0.0-beta36", lines = {
    { "f", "Load cost report: the first file of each on-demand folder was charged for all the time since the last core file (other addons loading), which made Notes look like 2.9 s and 196 MB and Enemy alerts 0.9 s. Each folder is now measured from the moment it starts, and Load time is the sum of the files' own time." },
  } },
  { v = "5.0.0-beta35", lines = {
    { "n", "Checks and reminders: one Before you go card when you walk into a dungeon or a ready check: gear repair, bag space, food, potion, talent points, spells to learn, ammo, pet, soul shards and more. It lists only what needs attention (or everything, in Settings). One switch per line; lines that do not fit your class never show. Action: Check now." },
    { "n", "Still coming soon: the Ready? bar from 4.6." },
  } },
  { v = "5.0.0-beta34", lines = {
    { "f", "Module pages: the Detect button no longer spills over its neighbours. It shows the first addon name and a count; the full list is in its tooltip." },
  } },
  { v = "5.0.0-beta33", lines = {
    { "n", "New modules from 4.6: Enemy alerts (a card when a player you can attack is on a nameplate, optional sound), Mail (a card while you have unread mail), Trainer (a notebook written at your class trainer and a card: what you can learn now, the cost against your gold, what is next) and Fishing (a log card with what you caught and what it is worth). They live in a new on-demand folder, AzerothMentor5_Helpers." },
    { "n", "Still coming soon, shown in the Coming soon window: the mail panel with a verdict per letter, order numbers and marks on the trainer window, the fishing button and key, Nemesis, and coin over quest vendors' nameplates." },
    { "n", "4.6 bridge: the new-mail card is now a separate job (mailcard). The mail panel, trainer marks and fishing button claim nothing until they are ported, so 4.6 keeps doing them." },
    { "c", "Checks that run before every release: rules audit (names, Forever only, no print, window and card requirements), performance audit (frames, events, timers at login), 4.6 bridge coverage, and migration fixtures with ten odd shapes of old saved variables." },
    { "f", "Dock cards did nothing: a second function named Show replaced the card function, so no card from beta30 on (bag, sell, loot, shopping, other characters) could appear. Fixed, and a test now fails if it happens again." },
    { "f", "Migration: a wrong kind of value from 4.6 (text where a checkbox was) is no longer copied into a 5.0 setting, numbers are kept in range, a second run no longer undoes what you changed, and one overall size cap keeps the saved data small." },
    { "f", "Removed leftover code for other game versions from the gear scoring (5.0 is Forever only). Added missing tooltips on five settings and a preview for the quest glow." },
  } },
  { v = "5.0.0-beta32", lines = {
    { "n", "Azeroth Mentor 4.6 (4.6.298) now sees which jobs 5.0 does and ASKS whether to turn off its own copy, so nothing is done twice: bag arrows, bag coins, tooltip lines, roll advice, shopping and loot cards, quest glow, and more as modules are ported (mailbox, trainer, fishing). 5.0 publishes the list; 4.6 never turns anything off until you answer." },
    { "c", "A job counts as done by 5.0 only when its module is on and its setting is on, so a coming-soon module claims nothing." },
  } },
  { v = "5.0.0-beta31", lines = {
    { "n", "Coin and upgrade arrow on bag items: a coin on junk (bright), vendor items (dim) and Auction House items (green), and a coloured arrow on gear that beats what you wear. Settings: Items > Bags and Gear > Bags (arrow size). The preview shows a sample slot." },
    { "n", "Roll advice: \"Mentor: Need / Greed\" on loot roll frames, and the upgrade arrow on vendor and loot window items. Optional party-chat line for an upgrade (off until you turn it on)." },
    { "n", "Items: New for collection (recipes, looks, pets, mounts you don't have) and Collector groups in the bag review, with a tooltip line. A card for tradable gear on your other characters that beats what this one wears (right-click to snooze)." },
    { "n", "New modules: Vendor plans (shopping card with bags, ammo, food, reagents, plus quest buys marked at the vendor), Loot (last loot card with gold total) and World tips (keeps the quest item glow on). Open them from their areas." },
    { "n", "Dev tools > Coming soon (/am5 soon): one window with Coming soon, Finished and Your marks tabs, coloured, with Copy text. Finished includes what you marked Works." },
    { "n", "Set default now covers module settings (Dev mode: button on a module page, and rows in Dev tools > Defaults)." },
    { "n", "Settings pages now use a shared View layer, so text box and colour settings work too." },
    { "c", "4.6 settings migration is complete: every key is copied, kept for its module (Migration report lists where each goes) or dropped on purpose (window and page state). Nothing is left unaccounted for." },
    { "c", "The release check now also runs a static check: files missing from a TOC, typo'd global names, and lazy-load mistakes." },
    { "f", "The UI folder's Preview and settings files were missing from its file list and would never have loaded; fixed. Gear stat values now use the class key, so they work on every class." },
  } },
  { v = "5.0.0-beta30", lines = {
    { "n", "Core: settings registry with tabs, search and per-module pages; module list with status (on, off, handled by another addon, coming soon) and a Detect other addon option; Collapse and Auto-fit width on windows; per-line on/off in a window's options; tooltip hook that skips lines another addon already shows; live preview window; Dock cards with right-click snooze and a tray icon; timers and the bag, spell, profession and pet cache." },
    { "n", "Your 4.6 settings are copied once (items, gear, theme, snooze time). Debug > Migration report lists what was copied and what is still waiting for its module." },
    { "n", "First module: Items and bags (bag review, sell coin card at vendors, make room, group line in tooltips, optional auto-sell of gray items) and Gear (upgrade line in tooltips, reason on Shift, upgrades window). Open them from the Gear area. Coin icon and upgrade arrows on bag items are coming soon." },
    { "c", "Items and gear live in a third load-on-demand folder, AzerothMentor5_Items. The 4.6 stat reader and compare logic are kept; the bag grouping is a compact rewrite." },
  } },
  { v = "5.0.0-beta29", lines = {
    { "n", "Report guide card (Dev tools > Report guide, /am5 guide): pick a report on the left; it shows why you need it, what is added to it, and numbered steps (reload, run, play, run). Steps tick by themselves and after a Reload step the card comes back at the next step." },
    { "n", "Every report now starts with a header: version, game, character and zone, memory, frame rate, errors and log tail, windows shown, and what is running (debug log, probe, hitch recorder). Four on/off buttons on the card choose what is added. The Bug report has it too." },
  } },
  { v = "5.0.0-beta28", lines = {
    { "n", "Load on first use: the main window, Look, What's new, Dev report, Debug tools, Defaults, Move windows and the test windows now live in two load-on-demand folders (AzerothMentor5_UI and AzerothMentor5_Tools). They are not loaded until you open one, so login carries only the core. Drop all three folders in AddOns." },
    { "c", "Login work is gated: the defaults code only loads when there is a default to apply or a reset card to show; the debug code only loads if troubleshoot or the debug log was left on." },
  } },
  { v = "5.0.0-beta27", lines = {
    { "n", "What's new has colour and dividers: version in gold, New features green, Changes blue, Bug fixes orange, a line between versions." },
    { "n", "View options like 4.6: Since my version / Last 10 / Everything, By version / One list, switch New features, Changes and Bug fixes on or off, Copy text, and Show on updates (opens once after an update)." },
  } },
  { v = "5.0.0-beta26", lines = {
    { "c", "Test items now stay in the test windows for good: the Remove finished button is gone. Mark Broken or Change it with a note (or Do not need to ask for removal) and Claude reads it from your saved data." },
    { "f", "The test window no longer writes empty entries for every item into your saved data just by showing them." },
  } },
  { v = "5.0.0-beta25", lines = {
    { "f", "What's new is split into New features, Changes and Bug fixes for every version (from your test note)." },
    { "n", "Test marks are read straight from your saved game data when you reload, so you do not need to copy and send them." },
  } },
  { v = "5.0.0-beta24", lines = {
    { "f", "Dev tools tab is tidy: the main buttons (Dev mode, Dev report, Bug report, Test windows, Move windows, Defaults, Copy EVERYTHING) and four group buttons. Each group opens one popup window with its tools: Windows and layout, Performance, Logs and state, Module tools (soon)." },
    { "f", "Test windows: the window now grows to fit the list (the Dev tools list ran over the buttons), and the 5.0 Debug tools have their own test area." },
  } },
  { v = "5.0.0-beta23", lines = {
    { "n", "Debug tools from 4.6 are back: Debug log (and Show log), Event probe (every game event, 30 minutes max) with Show probe, Hitch recorder (frames of 100 ms or more, 5 minutes) with Show hitches, Login report (time per file, login, entering the world), Profiler (memory and CPU of the heaviest addons, event handler time), Graphics, Troubleshoot (one switch for log, event timing and hitch recorder, kept after a reload), and Copy EVERYTHING (one report with all of it)." },
    { "n", "Coming soon placeholders for tools that need a module: Nameplate inspector, Mailbox report, Key planner log, Bar checks, Rotation Lab probe." },
    { "n", "Errors are written to the debug log too. Every new debug tool is on the test list (5.0 Dev tools)." },
  } },
  { v = "5.0.0-beta22", lines = {
    { "n", "Test windows now include the 5.0 core itself: 5.0 Windows (main window, Home tiles, Look, Move, solid overlap, options popup, Minimal, remembered position) and 5.0 Dev tools (Defaults window, flags, default spot, reset-on-update card, bug report, Lab test, debug tools, dev report, What's new)." },
    { "n", "Remove finished (in each test area): items you marked Works are taken off the list so only what is left to test shows. Export skips removed ones." },
    { "c", "Rule: every new feature or tool gets its test items in the same release." },
  } },
  { v = "5.0.0-beta21", lines = {
    { "n", "Defaults window: colours show the state. Green = default set and same as now, yellow = set but you changed it since, grey = none. Set turns green/yellow, Resets: ON turns orange." },
    { "f", "Reset on update now happens ONCE per flag: a flagged area remembers the version it was flagged in, so copying the defaults again in a later release does not reset players again. Setting a new default on a flagged area flags it again (players get the new default once)." },
  } },
  { v = "5.0.0-beta21", lines = {
  } },
  { v = "5.0.0-beta20", lines = {
    { "n", "Defaults (Dev tools tab > Defaults): for every window, the look, the new-window spot and the snap size: Set (save how it is now as the default), Apply, Resets on/off, clear. Copy all defaults writes the text for ShippedDefaults.lua." },
    { "n", "Reset on update (from 4.6): a flagged area is put back to the shipped default once for players who update; a window lists what changed with Keep my old settings. New installs get the shipped defaults. Nothing is forced until you flag an area and ship the copied text." },
    { "n", "With Dev mode on, every window's ... options has Set default and Resets on/off for that window." },
  } },
  { v = "5.0.0-beta19", lines = {
    { "n", "First real data: Home shows your level, class and zone, and the Gear tile shows bag slots used (for example Bags 30/32). Read on demand, counted once per change." },
    { "n", "Debug tools: State (bag scan count proves events only mark a change, they do not scan)." },
    { "f", "Fixed: Reset this window and Reset positions now really reset (a reset window used to stop remembering where you moved it)." },
  } },
  { v = "5.0.0-beta18", lines = {
    { "n", "Move windows: every Mentor window is forced above all other addons' windows while you move them, then goes back to normal when you press Done." },
    { "f", "Fixed the Move windows panel: the window list no longer overlaps the Snap / Done buttons." },
  } },
  { v = "5.0.0-beta17", lines = {
    { "c", "Move windows is now a Move button in every window's title bar (next to ...), not a Settings line." },
    { "n", "New Dev tools tab in the main menu: Dev mode switch, Dev report, Bug report, Test windows, Move windows, and (Dev mode on) Default spot and every debug tool." },
    { "c", "Settings is only the look now (themes, accent) and What's new." },
  } },
  { v = "5.0.0-beta16", lines = {
    { "f", "The window options popup (...) now closes: click ... again, the x on the popup, Esc, or close its window." },
  } },
  { v = "5.0.0-beta15", lines = {
    { "n", "Move windows (/am5 layout, or Settings): a grid over the screen, drag any window and it snaps, pick the snap size, turn windows on or off." },
    { "n", "Default spot card (/am5 spot, Settings in Dev mode, Move windows): drag the card where you want new windows to open and press Save spot. Windows you have not moved yourself open there." },
    { "n", "Debug tools window (dev only then /am5 debug): bug report, windows list, frame under the mouse, memory with garbage collection, idle OnUpdate scan, game info, errors, event log, saved data, reset positions, dev report, test marks. Each prints into the copy window." },
  } },
  { v = "5.0.0-beta14", lines = {
    { "n", "Windows may overlap again, but the window in front is solid: nothing of the window below shows through or takes clicks, and clicking a window brings it to the front." },
    { "f", "Windows no longer jump away from each other." },
  } },
  { v = "5.0.0-beta13", lines = {
    { "c", "Dragging a window onto another now slides it to the nearest free edge beside that window when you let go, and saves that spot." },
  } },
  { v = "5.0.0-beta12", lines = {
    { "f", "Windows can no longer overlap: any window that opens on top of another moves to a free spot beside it (even if it had a saved position; dragging it saves the new place)." },
    { "c", "The main window title now shows the exact beta version." },
    { "n", "Reload button in the bug report / copy window and the Dev tools window." },
  } },
  { v = "5.0.0-beta11", lines = {
    { "f", "Bug report is tidier: the Errors list appears once (it was repeated)." },
  } },
  { v = "5.0.0-beta10", lines = {
    { "f", "Windows no longer open on top of each other: a window you have not moved yet opens in the first free spot. Once you drag a window it remembers its place." },
  } },
  { v = "5.0.0-beta9", lines = {
    { "n", "A small dock under the AM5 button: Bug report copies one text (version, errors, dev report, your test marks); /am5 bug does the same." },
    { "n", "Lab test button (Rotation Lab placeholder, Dev mode only: the Dev mode command). Opens a coming-soon window with the Lab test marks." },
    { "n", "Drag the dock to move it; right-click it to hide, /am5 dock brings it back." },
  } },
  { v = "5.0.0-beta8", lines = {
    { "f", "Professions cards: text no longer spills out of the bottom of each card." },
  } },
  { v = "5.0.0-beta7", lines = {
    { "f", "Dev report: the first file (Boot) no longer shows the whole game's memory as its own cost." },
  } },
  { v = "5.0.0-beta6", lines = {
    { "f", "Fixed tile text overlapping (descriptions now wrap inside each tile) and the Home subtitle running out of the window." },
  } },
  { v = "5.0.0-beta5", lines = {
    { "n", "New main window from the design you picked: left menu with one colour per area, a Home page (hero tile plus area tiles), Settings, and Professions cards. /am5 opens it." },
    { "n", "Icons / titles only (Minimal): in a window's ... options. The menu becomes an icon rail and tiles show icon and title only." },
    { "f", "The test marks moved to /am5 test (also Settings, Test windows). Pages other than Home, Settings and Professions are blank for now." },
  } },
  { v = "5.0.0-beta4", lines = {
    { "n", "Themes: eight to pick from (Obsidian is the default, also Midnight, Ember, Forest, Royal, Slate, Parchment (light) and Mono). /am5 look or the Look button." },
    { "n", "Accent colour: your class colour by default, or pick one of nine. Every open window changes at once, with a preview in the Look window." },
    { "c", "All windows now take their colours from the theme, so new windows and features follow it automatically." },
  } },
  { v = "5.0.0-beta3", lines = {
    { "n", "New rule: a feature that is not ready for the public is switched off for everyone and can only run in Dev mode." },
    { "n", "The Dev window lists every feature: public-ready or DEV ONLY, and on or off. /am5 feature <name> on|off switches one." },
  } },
  { v = "5.0.0-beta2", lines = {
    { "n", "Dev tools from the start: the Dev window (load time and memory per file, event counts, errors, a baseline to compare against)." },
    { "n", "Every error the beta catches is logged with its time and where it happened (/am5 errors)." },
    { "n", "Profiling is off at login (zero cost) and switched on from the Dev window when you want event timings." },
    { "n", "What's new window (/am5 new)." },
  } },
  { v = "5.0.0-beta1", lines = {
    { "n", "First beta: the new core (boot, game adapter, safe API, one event dispatcher) and the blank test windows." },
    { "n", "/am5 opens it; mark each 4.6 feature Works, Broken, Do not need or Change it; Export copies the results." },
    { "n", "Every window has the same options (size, opacity, Minimal, Lock, reset) and remembers where you put it." },
  } },
}
local TITLE = { n = "New features", c = "Changes", f = "Bug fixes" }
function ns.NotesText()
  local out = {}
  for _, n in ipairs(ns.Notes) do
    out[#out + 1] = "Azeroth Mentor " .. n.v
    for _, k in ipairs({ "n", "c", "f" }) do
      local first = true
      for _, l in ipairs(n.lines) do
        if l[1] == k then
          if first then out[#out + 1] = " " .. TITLE[k]; first = false end
          out[#out + 1] = "   - " .. l[2]
        end
      end
    end
    out[#out + 1] = ""
  end
  return table.concat(out, "\n")
end
ns.Mark("Core/Notes")
AzerothMentor5NS.disk = "5.0.854"      -- the version of these files (Core/Lazy.lua: Disk)

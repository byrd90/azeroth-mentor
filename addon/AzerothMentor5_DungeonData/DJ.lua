-- Dungeon boss lists, loot, dungeon quests and boss map positions for WoW Forever, copied whole from the 4.6 Data/DungeonJournal.lua (the 4.6 data and this one are the same).

-- Dungeon boss lists, boss loot, dungeon quests and boss map positions for WoW Forever.
-- GPL-3.0 data from the Forever Levels guide data as packaged by the AM Forever DungeonDB bundle (Questie, VMaNGOS, Stein-N). See THIRD_PARTY.txt.
-- The five newest dungeons (Drowned City, Krol'dok, Alcaz, Blackmaw, Shaper's Terrace) list their client encounter names only: no loot, quests or maps are sourced yet.
-- Partial and not verified in game: loot is the guide's list for each boss row, not a drop promise. Unknown stays unknown.
-- DJ[slug] = { name, lo, hi, zone, boss = { {name, npc, {itemID, name, ...}, floor, x, y} }, quests = { {questID, name, reqLevel, side A/H/U, objective} }, missing }
local ns = AzerothMentor5NS
ns.Data = ns.Data or {}
local DJ = {}
ns.Data.DJ = DJ
DJ["alcaz-prison"]={name="Alcaz Prison",lo=48,hi=53,zone="Dustwallow Marsh",place="Alcaz Island",missing=nil,boss={},quests={}}
do local B, Q = DJ["alcaz-prison"].boss, DJ["alcaz-prison"].quests
B[#B+1]={"Overseer Wrex",255391,{276732,"Alcaz Willcrusher",276733,"Grips of Control",276734,"Wrex's Pinky Ring"}}
B[#B+1]={"Tidemistress Ca'zass",255997,{276735,"Tidesong Wand",276736,"Seascale Bracers",276737,"Cloak of the Tidemistress"}}
B[#B+1]={"Katerina the Cleaner",257016,{276738,"Katerina's Shanker",276739,"Cutthroat Chestguard",276740,"Sentimental Locket"}}
B[#B+1]={"The Questioner",256236,{276741,"Defias Enforcer's Shoulderpads",276742,"Girdle of Extracted Answers",276743,"Fingerbreaker Stamp"}}
B[#B+1]={"Blazeroar",255702,{276744,"Zarla's Snack Pouch",276745,"Beastbond Robe",276746,"Defias Enforcer's Legguards"}}
end
DJ["blackfathom-deeps"]={name="Blackfathom Deeps",lo=24,hi=32,zone="Ashenvale",place="",missing=nil,boss={},quests={}}
do local B, Q = DJ["blackfathom-deeps"].boss, DJ["blackfathom-deeps"].quests
B[#B+1]={"Ghamoo-ra",4887,{6908,"Ghamoo-ra's Bind",273839,"Spiked Shell Band",6907,"Tortoise Armor"},"The Pool of Ask'Ar",33.3,60.7}
B[#B+1]={"Lady Sarevess",4831,{11121,"Darkwater Talwar",888,"Naga Battle Gloves",3078,"Naga Heartpiercer"},"The Pool of Ask'Ar",10.1,36}
B[#B+1]={"Gelihast",6243,{6906,"Algae Fists",273840,"Cursed Murloc Eye",6905,"Reef Axe"},"The Pool of Ask'Ar",52.3,55.1}
B[#B+1]={"Lorgus Jett",12902,{273843,"Fallenroot Longbow",273842,"Treacherous Treads",273841,"Twilight Maul"},"Moonshrine Sanctum",38.8,20}
B[#B+1]={"Baron Aquanis",12876,{16782,"Strange Water Globe"},"Moonshrine Sanctum",41.5,75.4}
B[#B+1]={"Old Serra'kis",4830,{6902,"Bands of Serra'kis",6904,"Bite of Serra'kis",6901,"Glowing Thresher Cape"},"The Forgotten Pool",60.6,31.2}
B[#B+1]={"Twilight Lord Kelris",4832,{6903,"Gaze Dreamer Pants",1155,"Rod of the Sleepwalker",273846,"Twilight Lord Girdle",5881,"Head of Kelris"},"Moonshrine Sanctum",51.9,81.6}
B[#B+1]={"Aku'mai",4829,{6910,"Leech Pants",6911,"Moss Cinch",6909,"Strike of the Hydra"},"Moonshrine Sanctum",85.5,86.4}
Q[#Q+1]={6563,"The Essence of Aku'Mai",17,"H","Bring 20 Sapphires of Aku'Mai to Je'neu Sancrea in Ashenvale."}
Q[#Q+1]={6565,"Allegiance to the Old Gods",17,"H","Kill Lorgus Jett in Blackfathom Deeps and then return to Je'neu Sancrea in Ashenvale."}
Q[#Q+1]={6561,"Blackfathom Villainy",18,"H","Bring the head of Twilight Lord Kelris to Bashana Runetotem in Thunder Bluff."}
Q[#Q+1]={6921,"Amongst the Ruins",21,"H","Bring the Fathom Core to Je'neu Sancrea at Zoram'gar Outpost, Ashenvale."}
Q[#Q+1]={6922,"Baron Aquanis",21,"H","Bring the Strange Water Globe to Je'neu Sancrea at Zoram'gar Outpost, Ashenvale."}
Q[#Q+1]={971,"Knowledge in the Deeps",10,"A","Bring the Lorgalis Manuscript to Gerrig Bonegrip in the Forlorn Cavern in Ironforge."}
Q[#Q+1]={1198,"In Search of Thaelrid",18,"U","Seek out Argent Guard Thaelrid in Blackfathom Deeps."}
Q[#Q+1]={1275,"Researching the Corruption",18,"A","Gershala Nightwhisper in Auberdine wants 8 Corrupt Brain stems."}
Q[#Q+1]={1200,"Blackfathom Villainy",18,"A","Bring the head of Twilight Lord Kelris to Dawnwatcher Selgorm in Darnassus."}
Q[#Q+1]={1199,"Twilight Falls",20,"A","Bring 10 Twilight Pendants to Argent Guard Manados in Darnassus."}
end
DJ["blackmaw-hold"]={name="Blackmaw Hold",lo=55,hi=60,zone="Azshara",place="Northern mountains",missing=nil,boss={},quests={}}
do local B, Q = DJ["blackmaw-hold"].boss, DJ["blackmaw-hold"].quests
B[#B+1]={"Withermaw",247195,{280062,"Cloak of the Fleshborer",280063,"Bloodfur Bulwark",280064,"Withering Grips"}}
B[#B+1]={"Impaan the Imprisoner",247206,{280056,"Flameslash Crescent",280057,"Robes of Dark Summons",280058,"Impish Chain Hood"}}
B[#B+1]={"Elder Shaman Bloodmane",247209,{280068,"Bloody Claws of Attack",280069,"Shamanic Wristguards",280070,"Veilpiercer Girdle"}}
B[#B+1]={"Bonesnout the Unbroken",247198,{280059,"Tuskblade Halberd",280060,"Lucky Shovelnose Tuft",280061,"Spike Crested Bracers"}}
B[#B+1]={"Varrox Bleakhoof",247234,{280074,"Scalding Flamehoof",280075,"Bleak Eye Shoulderplates",280076,"Horns of Varrox"}}
B[#B+1]={"Blackmaw Behemoth",247207,{280065,"Behemoth Bones",280066,"Trousers of the Ebon Giant",280067,"Blackmaw Chain Belt"}}
B[#B+1]={"Unbound Spirit",247231,{280071,"Flamebreak Talisman",280072,"Cowl of Dark Ambition",280073,"Burnished Pridescales"}}
end
DJ["blackrock-depths"]={name="Blackrock Depths",lo=52,hi=60,zone="Burning Steppes",place="Blackrock Mountain",missing=nil,boss={},quests={}}
do local B, Q = DJ["blackrock-depths"].boss, DJ["blackrock-depths"].quests
B[#B+1]={"High Interrogator Gerstahn",9018,{11626,"Blackveil Cape",11625,"Enthralled Sphere",22240,"Greaves of Withering Despair",11624,"Kentic Amice"},"Detention Block",47.4,92.2}
B[#B+1]={"Lord Roccor",9025,{11632,"Earthslag Shoulders",22397,"Idol of Ferocity",22234,"Mantle of Lost Hope",11630,"Rockshard Pellets",11631,"Stoneshell Guard",11813,"Formula: Smoking Heart of the Mountain"},"Detention Block",49.4,56.7}
B[#B+1]={"Houndmaster Grebmar",9319,{11627,"Fleetfoot Greaves",11628,"Houndmaster's Bow",11629,"Houndmaster's Rifle",11623,"Spritecaster Cape"},"Detention Block",49.5,61.7}
B[#B+1]={"Ring of Law",nil,{11726,"Savage Gladiator Chain",11662,"Ban'thok Sash",22257,"Bloodclot Band",11678,"Carapace of Anub'shiah",11824,"Cyclopean Band",11722,"Dregmetal Spaulders",22270,"Entrenching Boots",22266,"Flarethorn",11686,"Girdle of Beastial Fury",11677,"Graverot Cape",11702,"Grizzle's Skinner",11635,"Hookfang Shanker",22305,"Ironweave Mantle",22317,"Lefty's Brass Knuckle",22271,"Leggings of Frenzied Magic",22318,"Malgen's Long Bow",11665,"Ogreseer Fists",11610,"Plans: Dark Iron Pulverizer",11679,"Rubicund Armguards",11731,"Savage Gladiator Greaves",11730,"Savage Gladiator Grips",11729,"Savage Gladiator Helm",11728,"Savage Gladiator Leggings",11675,"Shadefiend Boots",22330,"Shroud of Arcane Mastery",11634,"Silkweb Gloves",11633,"Spiderfang Carapace",11685,"Splinthide Shoulders",11703,"Stonewall Girdle",22047,"Top Piece of Lord Valthalak's Amulet"},"Detention Block",49.8,64.6}
B[#B+1]={"Pyromancer Loregrain",9024,{11747,"Flamestrider Robes",11750,"Kindling Stave",11748,"Pyric Caduceus",11749,"Searingscale Leggings",11207,"Formula: Enchant Weapon - Fiery Weapon"},"Shadowforge City",54.9,94.9}
B[#B+1]={"Lord Incendius",9017,{11764,"Cinderhide Armsplints",11767,"Emberplate Armguards",11766,"Flameweave Cuffs",11765,"Pyremail Wristguards",11768,"Incendic Bracers",19268,"Ace of Elementals",21987,"Incendicite of Incendius",11126,"Tablet of Kurniya"},"Detention Block",56.4,31.1}
B[#B+1]={"Warder Stilgiss",9041,{11784,"Arbiter's Blade",11782,"Boreal Mantle",11783,"Chillsteel Girdle",22241,"Dark Warder's Pauldrons"},"Shadowforge City",60.2,66}
B[#B+1]={"Fineous Darkvire",9056,{11839,"Chief Architect's Monocle",22223,"Foreman's Head Protector",11842,"Lead Surveyor's Mantle",11841,"Senior Designer's Pantaloons",10999,"Ironfel"},"Detention Block",63.5,21.1}
B[#B+1]={"Bael'Gar",9016,{11803,"Force of Magma",11802,"Lavacrest Leggings",11805,"Rubidium Hammer",11807,"Sash of the Burning Heart",11230,"Encased Fiery Essence"},"Detention Block",25.1,53.5}
B[#B+1]={"General Angerforge",9033,{11816,"Angerforge's Battle Axe",11810,"Force of Will",11817,"Lord General's Sword",11820,"Royal Decorated Armor",11821,"Warstrife Leggings",11464,"Marshal Windsor's Lost Information"},"Shadowforge City",36.3,82.4}
B[#B+1]={"Golem Lord Argelmach",8983,{11823,"Luminary Kilt",11669,"Naglering",11822,"Omnicast Boots",11819,"Second Wind",11268,"Head of Argelmach",11465,"Marshal Windsor's Lost Information"},"Shadowforge City",36.5,65.2}
B[#B+1]={"Hurley Blackbreath",9537,{18043,"Coal Miner Boots",22275,"Firemoss Boots",18044,"Hurley's Tankard",11735,"Ragefury Eyepatch",11312,"Lost Thunderbrew Recipe"},"Shadowforge City",50.6,70.5}
B[#B+1]={"Phalanx",9502,{11744,"Bloodfist",11745,"Fists of Phalanx",22212,"Golem Fitted Pauldrons",11743,"Rockfist"},"Shadowforge City",53.2,64.9}
B[#B+1]={"Ribbly Screwspigot",9543,{11612,"Plans: Dark Iron Plate",2663,"Ribbly's Bandolier",2662,"Ribbly's Quiver",11742,"Wayfarer's Knapsack",11313,"Ribbly's Head"},"Shadowforge City",49.1,61.9}
B[#B+1]={"Plugger Spazzring",9499,{12791,"Barman Shanker",12793,"Mixologist's Tunic",18653,"Schematic: Goblin Jumper Cables XL"},"Shadowforge City",49.8,60.9}
B[#B+1]={"Watchman Doomgrip",9476,{22205,"Black Steel Bindings",22255,"Magma Forged Band",22256,"Mana Shaping Handwraps",22254,"Wand of Eternal Light"},"Shadowforge City",61.7,69.3}
B[#B+1]={"Ambassador Flamelash",9156,{11808,"Circle of Flame",11832,"Burst of Knowledge",11812,"Cape of the Fire Salamander",11809,"Flame Wrath",11814,"Molten Fists"},"Shadowforge City",53.8,48.6}
B[#B+1]={"The Seven",nil,{11922,"Blood-etched Blade",11926,"Deathdealer Breastplate",11925,"Ghostshroud",11929,"Haunting Specter Leggings",11921,"Impervious Giant",11927,"Legplates of the Eternal Guardian",11923,"The Hammer of Grace",11920,"Wraith Scythe"},"Shadowforge City",53.8,24.8}
B[#B+1]={"Magmus",9938,{11746,"Golem Skull Helm",22208,"Lavastone Hammer",22400,"Libram of Truth",11935,"Magmus Stone",22395,"Totem of Rage"},"Shadowforge City",79.6,11.9}
B[#B+1]={"Princess Moira Bronzebeard",8929,{12557,"Ebonsteel Spaulders",12554,"Hands of the Exalted Herald",12556,"High Priestess Boots",12553,"Swiftwalker Boots"},"Shadowforge City",93.1,11.5}
B[#B+1]={"Emperor Dagran Thaurissan",9019,{11684,"Ironfoe",11931,"Dreadforge Retaliator",11934,"Emperor's Seal",11932,"Guiding Stave of Wisdom",11815,"Hand of Justice",11933,"Imperial Jewel",16724,"Lightforge Gauntlets",11924,"Robes of the Royal Crown",22207,"Sash of the Grand Hunt",11928,"Thaurissan's Royal Scepter",11930,"The Emperor's New Cape",22204,"Wristguards of Renown"},"Shadowforge City",91,11.9}
B[#B+1]={"Verek",9042,{11755,"Verek's Collar",22242,"Verek's Leash"},"Shadowforge City",60.6,67.5}
B[#B+1]={"Panzor the Invincible",8923,{11785,"Rock Golem Bulwark",11787,"Shalehusk Boots",22245,"Soot Encrusted Footwear",11786,"Stone of the Earth"},"Shadowforge City",50.4,32.5}
Q[#Q+1]={3802,"Dark Iron Legacy",48,"U","Slay Fineous Darkvire and recover the great hammer, Ironfel. Take Ironfel to the Shrine of Thaurissan and place it on the statue of Franclorn Forgewright."}
Q[#Q+1]={3906,"Disharmony of Flame",48,"H","Travel to the quarry in Blackrock Mountain and slay Overmaster Pyron. Return to Thunderheart when you have completed this assignment. "}
Q[#Q+1]={3981,"Commander Gor'shak",48,"H","Find Commander Gor'shak in Blackrock Depths.  You recall that the crudely drawn picture of the orc included bars drawn over the portrait. Perhaps you should search for a prison of some sort."}
Q[#Q+1]={4081,"KILL ON SIGHT: Dark Iron Dwarves",48,"H","Venture to Blackrock Depths and destroy the vile aggressors!  Warlord Goretooth wants you to kill 15 Anvilrage Guardsmen, 10 Anvilrage Wardens and 5 Anvilrage Footmen. Return to him once your task is complete.  "}
Q[#Q+1]={4136,"Ribbly Screwspigot",48,"U","Bring Ribbly's Head to Yuka Screwspigot in the Burning Steppes."}
Q[#Q+1]={7201,"The Last Element",48,"H","Travel to Blackrock Depths and recover 10 Essence of the Elements. Your first inclination is to search the golems and golem makers. You remember Vivian Lagrave also muttering something about elementals. "}
Q[#Q+1]={3982,"What Is Going On?",48,"H","Defend Gor'shak."}
Q[#Q+1]={3907,"Disharmony of Fire",48,"H","Enter Blackrock Depths and track down Lord Incendius. Slay him and return any source of information you may find to Thunderheart. "}
Q[#Q+1]={4003,"The Royal Rescue",48,"H","Slay Emperor Dagran Thaurissan and free Princess Moira Bronzebeard from his evil spell.  "}
Q[#Q+1]={4082,"KILL ON SIGHT: High Ranking Dark Iron Officials",50,"H","Venture to Blackrock Depths and destroy the vile aggressors!  Warlord Goretooth wants you to kill 10 Anvilrage Medics, 10 Anvilrage Soldiers and 10 Anvilrage Officers. Return to him once your task is complete."}
Q[#Q+1]={4201,"The Love Potion",50,"U","Bring 4 Gromsblood, 10 Giant Silver Veins and Nagmara's Filled Vial to Mistress Nagmara in Blackrock Depths."}
Q[#Q+1]={4134,"Lost Thunderbrew Recipe",50,"H","Bring the Lost Thunderbrew Recipe to Vivian Lagrave in Kargath."}
Q[#Q+1]={4123,"The Heart of the Mountain",50,"U","Bring the Heart of the Mountain to Maxwort Uberglint in the Burning Steppes."}
Q[#Q+1]={4024,"A Taste of Flame",52,"U","Travel to Blackrock Depths and slay Bael'Gar.  You only know that the giant resides inside Blackrock Depths. Remember to use the Altered Black Dragonflight Molt on Bael'Gar's remains to capture the Fiery Essence.  Return the Encased Fiery E"}
Q[#Q+1]={4132,"Operation: Death to Angerforge",52,"H","Travel to Blackrock Depths and slay General Angerforge! Return to Warlord Goretooth when the task is complete."}
Q[#Q+1]={4063,"The Rise of the Machines",52,"H","Find and slay Golem Lord Argelmach. Return his head to Lotwil. You will also need to collect 10 Intact Elemental Cores from the Ragereaver Golems and Warbringer Constructs protecting Argelmach. You know this because you are psychic."}
Q[#Q+1]={7848,"Attunement to the Core",55,"U","Venture to the Molten Core entry portal in Blackrock Depths and recover a Core Fragment. Return to Lothos Riftwaker in Blackrock Mountain when you have recovered the Core Fragment."}
Q[#Q+1]={4262,"Overmaster Pyron",48,"A","Slay Overmaster Pyron and return to Jalinda Sprig.  You recall Jalinda talking about Pyron guarding the quarry. Perhaps you should search there?"}
Q[#Q+1]={4241,"Marshal Windsor",48,"A","Travel to Blackrock Mountain in the northwest and enter Blackrock Depths. Find out what became of Marshal Windsor.  You recall Ragged John talking about Windsor being dragged off to a prison."}
Q[#Q+1]={4242,"Abandoned Hope",48,"A","Give Marshal Maxwell the bad news."}
Q[#Q+1]={4263,"Incendius!",48,"A","Find Lord Incendius in Blackrock Depths and destroy him!"}
Q[#Q+1]={4126,"Hurley Blackbreath",50,"A","Bring the Lost Thunderbrew Recipe to Ragnar Thunderbrew in Kharanos."}
Q[#Q+1]={4286,"The Good Stuff",50,"A","Travel to Blackrock Depths and recover 20 Dark Iron Fanny Packs. Return to Oralius when you have completed this task. You assume that the Dark Iron dwarves inside Blackrock Depths carry these 'fanny pack' contraptions. "}
Q[#Q+1]={4264,"A Crumpled Up Note",50,"A","You may have just stumbled on to something that Marshal Windsor would be interested in seeing. There may be hope, after all."}
Q[#Q+1]={4282,"A Shred of Hope",50,"A","Return Marshal Windsor's Lost Information.  Marshal Windsor believes that the information is being held by Golem Lord Argelmach and General Angerforge."}
Q[#Q+1]={4322,"Jail Break!",50,"A","Help Marshal Windsor get his gear back and free his friends. Return to Marshal Maxwell if you succeed."}
Q[#Q+1]={4341,"Kharan Mighthammer",50,"A","Travel to Blackrock Depths and find Kharan Mighthammer.  The King mentioned that Kharan was being held prisoner there - perhaps you should try looking for a prison."}
Q[#Q+1]={4342,"Kharan's Tale",50,"A","Listen as Kharan Mighthammer tells his story."}
Q[#Q+1]={4362,"The Fate of the Kingdom",50,"A","Return to Blackrock Depths and rescue Princess Moira Bronzebeard from the evil clutches of Emperor Dagran Thaurissan. "}
end
DJ["city-of-dalaran"]={name="City of Dalaran",lo=28,hi=35,zone="Alterac Mountains",place="",missing=nil,boss={},quests={}}
do local B, Q = DJ["city-of-dalaran"].boss, DJ["city-of-dalaran"].quests
B[#B+1]={"Arcane Anomaly",245999,{273034,"Ephemeral Grips",273035,"Mana-Warped Chain Shirt",273031,"Runemender's Seal"}}
B[#B+1]={"Fel Ancient",246003,{273039,"Blightleaf Rope",273037,"Felbough Arm",273038,"Garb of Fallen Felbark"}}
B[#B+1]={"Mana Devourer",246008,{273042,"Manascale Treads",273041,"Slitherwrap Girdle",273040,"Spine of the Devourer"}}
B[#B+1]={"Arcanic Enigma",246016,{273045,"Drape of Shifting Energy",273044,"Violet Sorcerer's Robes",273043,"Wand of Mana Concentration"}}
B[#B+1]={"Unstable Sentinel",246017,{273046,"Guardian's Dualblade",273048,"Refractory Scaleguards",273047,"Unstable Crystalline Shoulderpads"}}
B[#B+1]={"Shade of the Archmage",246020,{273049,"Archmagister's Faceted Pendant",273052,"Ponderous Orb",273051,"Violet Sorcerer's Mantle"}}
B[#B+1]={"Lyn the Ignored",247032,{273055,"Bonepile Gaze",273054,"Cartilage Shapers",273053,"Tendonscraper Dagger"}}
B[#B+1]={"Atrexis the Grave Knight",247126,{273032,"Bonebinder's Signet",273033,"Gravespike Repeater",273036,"Graveweave Bindings"}}
B[#B+1]={"Mana Wraith",246931,{}}
Q[#Q+1]={96984,"Heart of Disruption",24,"H","Collect the Arcane Mote in the City of Dalaran for Magus Wordeen Voidglare in Tarren Mill."}
Q[#Q+1]={96987,"Opportunistic Education",24,"H","Collect the Founding of Dalaran from the City of Dalaran for Rexxie Copperclutch near the sewer entrance."}
Q[#Q+1]={96988,"Source of Power",24,"H","Collect 6 Cracked Sentry Cores in the City of Dalaran for Doctor Martin Felben in Undercity."}
Q[#Q+1]={96986,"The Grave Knight",24,"H","Defeat Atrexis the Grave Knight in the City of Dalaran for Melisara in Tarren Mill."}
Q[#Q+1]={92456,"A Green Sample",24,"A","Collect a Fel Infused Blossom from the City of Dalaran for Shylamiir in Stormwind City."}
Q[#Q+1]={92458,"Heart of Disruption",24,"A","Collect the Arcane Mote for the Image of Archmage Modera near the City of Dalaran."}
Q[#Q+1]={92489,"Power Overwhelming",24,"A","Slay the Mana Elemental in the City of Dalaran for High Sorcerer Andromath in Stormwind City."}
Q[#Q+1]={92457,"Starving Arcane",24,"A","Defeat 8 Seeking Remnants, 8 Saturated Remnants, and 8 Mana Echoes inside the City of Dalaran for Archmage Modera outside of Dalaran."}
end
DJ["dire-maul-east"]={name="Dire Maul (East)",lo=54,hi=60,zone="Feralas",place="",missing=nil,boss={},quests={}}
do local B, Q = DJ["dire-maul-east"].boss, DJ["dire-maul-east"].quests
B[#B+1]={"Pusillin",14354,{18267,"Recipe: Runn Tum Tuber Surprise",18261,"Book of Incantations",18249,"Crescent Key"},"The Shrine of Eldretharr",31.8,56}
B[#B+1]={"Lethtendris",14327,{18325,"Felhide Cap",18311,"Quel'dorai Channeling Rod",18302,"Band of Vigor",18301,"Lethtendris's Wand",18426,"Lethtendris's Web"},"Warpwood Quarter",43.9,48.2}
B[#B+1]={"Pimgib",14349,{18354,"Pimgib's Collar"},"Warpwood Quarter",42.6,48.5}
B[#B+1]={"Hydrospawn",13280,{18317,"Tempest Talisman",18322,"Waterspout Boots",18324,"Waveslicer",18305,"Breakwater Legguards",18307,"Riptide Shoes",19268,"Ace of Elementals",18299,"Hydrospawn Essence"},"The Shrine of Eldretharr",53.7,71.5}
B[#B+1]={"Zevrim Thornhoof",11490,{18319,"Fervent Helm",18313,"Helm of Awareness",18323,"Satyr's Bow",18308,"Clever Hat",18306,"Gloves of Shadowy Mist"},"The Shrine of Eldretharr",57.5,74.4}
B[#B+1]={"Alzzin the Wildshaper",11492,{18321,"Energetic Rod",18312,"Energized Chestplate",18310,"Fiendish Machete",18309,"Gloves of Restoration",18318,"Merciful Greaves",18326,"Razor Gauntlets",18314,"Ring of Demonic Guile",18315,"Ring of Demonic Potency",18328,"Shadewood Cloak",18327,"Whipvine Cord",18501,"Felvine Shard"},"The Shrine of Eldretharr",56.7,28.9}
B[#B+1]={"Isalien",16097,{22472,"Boots of Ferocity",22315,"Hammer of Revitalization",22314,"Huntsman's Harpoon",22304,"Ironweave Gloves",22401,"Libram of Hope",22345,"Totem of Rebirth"},"The Shrine of Eldretharr",58,28.7}
Q[#Q+1]={7489,"Lethtendris's Web",54,"H","Bring Lethtendris's Web to Talo Thornhoof at Camp Mojache in Feralas."}
Q[#Q+1]={7441,"Pusillin and the Elder Azj'Tordin",54,"U","Travel to Dire Maul and locate the Imp, Pusillin. Convince Pusillin to give you Azj'Tordin's Book of Incantations through any means necessary.  Return to Azj'Tordin at the Lariss Pavilion in Feralas should you recover the Book of Incantatio"}
Q[#Q+1]={5526,"Shards of the Felvine",56,"U","Find the Felvine in Dire Maul and acquire a shard from it. Chances are you'll only be able to procure one with the demise of Alzzin the Wildshaper. Use the Reliquary of Purity to securely seal the shard inside, and return it to Rabine Satur"}
Q[#Q+1]={7488,"Lethtendris's Web",54,"A","Bring Lethtendris' Web to Latronicus Moonspear at the Feathermoon Stronghold in Feralas."}
end
DJ["dire-maul-north"]={name="Dire Maul (North)",lo=56,hi=60,zone="Feralas",place="",missing=nil,boss={},quests={}}
do local B, Q = DJ["dire-maul-north"].boss, DJ["dire-maul-north"].quests
B[#B+1]={"Guard Mol'dar",14326,{18493,"Bulky Iron Spaulders",18494,"Denwatcher's Shoulders",18498,"Hedgecutter",18496,"Heliotrope Cloak",18497,"Sublime Wristguards",18459,"Gallant's Wristguards",18464,"Gordok Nose Ring",18451,"Hyena Hide Belt",18462,"Jagged Bone Fist",18458,"Modest Armguards",18463,"Ogre Pocket Knife",18450,"Robe of Combustion",18460,"Unsophisticated Hand Cannon",18250,"Gordok Shackle Key"},"Dire Maul (North)",69.5,76}
B[#B+1]={"Stomper Kreeg",14322,{18425,"Kreeg's Mug",4595,"Junglevine Wine"},"Dire Maul (North)",61.2,69.3}
B[#B+1]={"Guard Fengus",14321,{18459,"Gallant's Wristguards",18464,"Gordok Nose Ring",18451,"Hyena Hide Belt",18462,"Jagged Bone Fist",18458,"Modest Armguards",18463,"Ogre Pocket Knife",18450,"Robe of Combustion",18460,"Unsophisticated Hand Cannon",18250,"Gordok Shackle Key"},"Dire Maul (North)",49.5,78.1}
B[#B+1]={"Guard Slip'kik",14323,{18493,"Bulky Iron Spaulders",18494,"Denwatcher's Shoulders",18498,"Hedgecutter",18496,"Heliotrope Cloak",18497,"Sublime Wristguards",18459,"Gallant's Wristguards",18464,"Gordok Nose Ring",18451,"Hyena Hide Belt",18462,"Jagged Bone Fist",18458,"Modest Armguards",18463,"Ogre Pocket Knife",18450,"Robe of Combustion",18460,"Unsophisticated Hand Cannon",18250,"Gordok Shackle Key"},"Dire Maul (North)",26.6,57.2}
B[#B+1]={"Captain Kromcrush",14325,{18507,"Boots of the Full Moon",18503,"Kromcrush's Chestplate",18502,"Monstrous Glaive",18505,"Mugger's Belt"},"Dire Maul (North)",31.8,50.6}
B[#B+1]={"Cho'Rush the Observer",14324,{18484,"Cho'Rush's Blade",18490,"Insightful Hood",18483,"Mana Channeling Wand",18485,"Observer's Shield"},"Dire Maul (North)",31.2,25.4}
B[#B+1]={"King Gordok",11501,{18538,"Treant's Bane",18522,"Band of the Ogre King",18520,"Barbarous Blade",18499,"Barrier Shield",18525,"Bracers of Prosperity",18523,"Brightly Glowing Stone",18537,"Counterattack Lodestone",18526,"Crown of the Ogre King",18528,"Cyclone Spaulders",18529,"Elemental Plate Girdle",18533,"Gordok Bracers of Power",18521,"Grimy Metal Boots",18527,"Harmonious Gauntlets",18524,"Leggings of Destruction",18532,"Mindsurge Robe",18530,"Ogre Forged Hauberk",18495,"Redoubt Cloak",18534,"Rod of the Ogre Magi",18500,"Tarnished Elven Ring",18531,"Unyielding Maul",18479,"Carrion Scorpid Helm",18478,"Hyena Hide Jerkin",18476,"Mud Stained Boots",18475,"Oddly Magical Belt",18482,"Ogre Toothpick Shooter",18480,"Scarab Plate Helm",18655,"Schematic: Major Recombobulator",18477,"Shaggy Leggings",18481,"Skullcracking Mace",19258,"Ace of Warlords",18780,"Top Half of Advanced Armorsmithing: Volume I"},"Dire Maul (North)",32,22.9}
Q[#Q+1]={7481,"Elven Legends",54,"H","Search Dire Maul for Telmius Dreamseeker. Report back to Sage Korolusk at Camp Mojache with whatever information that you may find."}
Q[#Q+1]={5518,"The Gordok Ogre Suit",56,"U","Bring 4 Bolts of Runecloth, 8 Rugged Leather, 2 Rune Threads, and Ogre Tannin to Knot Thimblejack. He is currently chained inside the Gordok wing of Dire Maul."}
Q[#Q+1]={7703,"Unfinished Gordok Business",56,"U","Find the Gauntlet of Gordok Might and return it to Captain Kromcrush in Dire Maul.  According to Kromcrush, the \"old timey story\" says that Tortheldrin - a \"creepy\" elf who called himself a prince - stole it from one of the Gordok kings."}
Q[#Q+1]={5525,"Free Knot!",57,"U",""}
Q[#Q+1]={5528,"The Gordok Taste Test",57,"U",""}
Q[#Q+1]={7482,"Elven Legends",54,"A","Search Dire Maul for Telmius Dreamseeker. Report back to Scholar Runethorn at Feathermoon with whatever information that you may find."}
end
DJ["dire-maul-west"]={name="Dire Maul (West)",lo=56,hi=60,zone="Feralas",place="",missing=nil,boss={},quests={}}
do local B, Q = DJ["dire-maul-west"].boss, DJ["dire-maul-west"].quests
B[#B+1]={"Tendris Warpwood",11489,{18390,"Tanglemoss Leggings",18393,"Warpwood Binding",18352,"Petrified Bark Shield",18353,"Stoneflower Staff"},"Capital Gardens",33.6,53.7}
B[#B+1]={"Illyanna Ravenoak",11488,{18383,"Force Imbued Gauntlets",18386,"Padre's Trousers",18349,"Gauntlets of Accuracy",18347,"Well Balanced Axe"},"Capital Gardens",20.4,77.7}
B[#B+1]={"Magister Kalendris",11487,{18397,"Elder Magus Pendant",18374,"Flamescarred Shoulders",18371,"Mindtap Talisman",18350,"Amplifying Cloak",18351,"Magically Sealed Bracers",22309,"Pattern: Big Bag of Enchantment"},"Court of the Highborne",33.9,45.1}
B[#B+1]={"Immol'thar",11496,{18384,"Bile-etched Spaulders",18372,"Blade of the New Moon",18389,"Cloak of the Cosmos",18394,"Demon Howl Wristguards",18381,"Evil Eye Pendant",18391,"Eyestalk Cord",18379,"Odious Greaves",18377,"Quickdraw Gloves",18385,"Robe of Everlasting Night",18370,"Vigilance Charm"},"Prison of Immol'Thar",35,57.6}
B[#B+1]={"Lord Hel'nurath",14506,{18757,"Diabolic Mantle",18756,"Dreadguard's Protector",18754,"Fel Hardened Bracers",18755,"Xorothian Firestick"},"Prison of Immol'Thar",35,57.7}
B[#B+1]={"Prince Tortheldrin",11486,{18375,"Bracers of the Eclipse",18373,"Chestplate of Tranquility",18392,"Distracting Dagger",18380,"Eldritch Reinforced Legplates",18395,"Emerald Flame Ring",18382,"Fluctuating Cloak",18396,"Mind Carver",18378,"Silvermoon Leggings",18388,"Stoneshatter",18376,"Timeworn Mace",18336,"Gauntlet of Gordok Might"},"Prison of Immol'Thar",62.3,23.2}
B[#B+1]={"Tsu'zee",11467,{18387,"Brightspark Gloves",18345,"Murmuring Ring",18346,"Threadbare Trousers"},"Court of the Highborne",32.2,14.3}
Q[#Q+1]={7461,"The Madness Within",56,"U","You must destroy the guardians surrounding the 5 Pylons that power the Prison of Immol'thar. Once the Pylons have powered down, the force field surrounding Immol'thar will have dissipated.  Enter the Prison of Immol'thar and eradicate the f"}
end
DJ["excavation-site-wetlands"]={name="Excavation Site: Wetlands",lo=26,hi=33,zone="Wetlands",place="",missing=nil,boss={},quests={}}
do local B, Q = DJ["excavation-site-wetlands"].boss, DJ["excavation-site-wetlands"].quests
B[#B+1]={"Saltspine",260322,{273024,"Glinteye Slippers",273023,"Saltscale Girdle",273022,"Supple Bellyskin Leggings"}}
B[#B+1]={"Shadetooth",260325,{273026,"Garb of Florid Feathers",273027,"Raptor's Gaze",273025,"Raptorclaw Greaves"}}
B[#B+1]={"Highland Horror",260808,{270180,"Horrible Rootcore"}}
B[#B+1]={"Relic Guardian",260326,{273029,"Golemsight Long Gun",273028,"Reliquary Mantle",273030,"Ring of Power Regulation",270866,"Titan Relic",270865,"Titan Relic"}}
Q[#Q+1]={95697,"Changing Tastes",24,"H","Enter the Excavation Sites in the Wetlands and bring back Thicket Raptor Meat."}
Q[#Q+1]={95663,"Dragonmaw Rumors",24,"H","Travel to the Wetlands and meet the Deathstalker Agent in the hills above the Dragonmaw camp."}
Q[#Q+1]={95664,"Elder Knowledge",24,"H","Take the Titan Relic to the Elder Rise in Thunder Bluff and look for someone who can tell you more about it."}
Q[#Q+1]={95682,"Open the Maw",24,"H","Slay the Dragonmaw forces within the Excavation Site and return to the Deathstalker Agent outside with anything you recover."}
Q[#Q+1]={98815,"Highland Hides",24,"A","Return 4 Thicket Raptor Hides to James Halloran, the tanner, in Menethil Harbor."}
Q[#Q+1]={95646,"Horrors in the Highland",24,"A","Kill a Highland Horror within Excavation Sites and bring its root core to Rethiel the Greenwarden in the Wetlands."}
Q[#Q+1]={95647,"Lost in the Thicket Things",24,"A","Find Ardin Grassman in the Excavation Sites."}
Q[#Q+1]={95809,"Heartwoven",24,"A","Return to Caitlin Grassman in Menethil Harbor."}
Q[#Q+1]={95810,"Lost Relic Carry",24,"A","Bring the Titan Relic to Prospector Whelgar in the Wetlands excavation site."}
Q[#Q+1]={95772,"Songblade Search",24,"A","Look for Dorin Songblade's brother, Daewyn, in Whelgar's Excavation Site."}
Q[#Q+1]={95795,"Fallen in the Fen",24,"A","Return to Dorin Songblade."}
end
DJ["gnomeregan"]={name="Gnomeregan",lo=29,hi=38,zone="Dun Morogh",place="",missing=nil,boss={},quests={}}
do local B, Q = DJ["gnomeregan"].boss, DJ["gnomeregan"].quests
B[#B+1]={"Grubbis",7361,{9445,"Grubbis Paws",274043,"Irradiated Shield",274042,"Skullduggery Belt"},"The Hall of Gears",77.9,67}
B[#B+1]={"Viscous Fallout",7079,{9454,"Acidic Walkers",9452,"Hydrocane",9453,"Toxic Revenger"},"The Dormitory",83.6,52.7}
B[#B+1]={"Electrocutioner 6000",6235,{9447,"Electrocutioner Lagnut",9446,"Electrocutioner Leg",9448,"Spidertank Oilrag"},"The Dormitory",24.3,68.4}
B[#B+1]={"Crowd Pummeler 9-60",6229,{9450,"Gnomebot Operating Boots",9449,"Manual Crowd Pummeler",274068,"Thermaplugg Medal of Honor"},"Launch Bay",43.2,88.3}
B[#B+1]={"Mekgineer Thermaplugg",7800,{9461,"Charged Gear",9492,"Electromagnetic Gigaflux Reactivator",4415,"Schematic: Craftsman's Monocle",9458,"Thermaplugg's Central Core",9459,"Thermaplugg's Left Arm",4413,"Schematic: Discombobulator Ray",6716,"Schematic: EZ-Thro Dynamite",4411,"Schematic: Flame Deflector",6672,"Schematic: Flash Bomb",4416,"Schematic: Goblin Land Mine",7192,"Schematic: Goblin Rocket Boots",4417,"Schematic: Large Seaforium Charge",4408,"Schematic: Mechanical Squirrel",4412,"Schematic: Moonsight Rifle",11828,"Schematic: Pet Bombling",4414,"Schematic: Portable Bronze Mortar",4410,"Schematic: Shadow Goggles",4409,"Schematic: Small Seaforium Charge",9299,"Thermaplugg's Safe Combination"},"Tinkers' Court",31.1,30.3}
B[#B+1]={"Dark Iron Ambassador",6228,{9455,"Emissary Cuffs",9456,"Glass Shooter",9457,"Royal Diplomatic Scepter"},"Tinkers' Court",29.5,54}
B[#B+1]={"Techbot",6231,{9277,"Techbot's Memory Core"}}
Q[#Q+1]={2842,"Chief Engineer Scooty",20,"H","Speak with Scooty in Booty Bay."}
Q[#Q+1]={2843,"Gnomer-gooooone!",20,"H","Wait for Scooty to calibrate the Goblin Transponder."}
Q[#Q+1]={2904,"A Fine Mess",24,"U","Escort Kernobee to the Clockwerk Run exit and then report to Scooty in Booty Bay."}
Q[#Q+1]={2951,"The Sparklematic 5200!",25,"U","Insert a Grime-Encrusted Item into the Sparklematic 5200, and be sure to have three silver coins to start the machine."}
Q[#Q+1]={2841,"Rig Wars",25,"H","Retrieve the Rig Blueprints and Thermaplugg's Safe Combination from Gnomeregan and bring them to Nogg in Orgrimmar. "}
Q[#Q+1]={2945,"Grime-Encrusted Ring",28,"U","Figure out a way to remove the grime from the Grime-Encrusted Ring."}
Q[#Q+1]={2922,"Save Techbot's Brain!",20,"A","Bring Techbot's Memory Core to Tinkmaster Overspark in Ironforge."}
Q[#Q+1]={2926,"Gnogaine",20,"A","Use the Empty Leaden Collection Phial on Irradiated Invaders or Irradiated Pillagers to collect radioactive fallout. Once it is full, take it back to Ozzie Togglevolt in Kharanos."}
Q[#Q+1]={2928,"Gyrodrillmatic Excavationators",20,"A","Bring twenty-four Robo-mechanical Guts to Shoni in Stormwind."}
Q[#Q+1]={2962,"The Only Cure is More Green Glow",20,"A","Travel to Gnomeregan and bring back High Potency Radioactive Fallout. Be warned, the fallout is unstable and will collapse rather quickly.  Ozzie will also require your Heavy Leaden Collection Phial when the task is complete. "}
Q[#Q+1]={2924,"Essential Artificials",24,"A","Bring 12 Essential Artificials to Klockmort Spannerspan in Ironforge."}
Q[#Q+1]={2930,"Data Rescue",25,"A","Bring a Prismatic Punch Card to Master Mechanic Castpipe in Ironforge."}
Q[#Q+1]={2929,"The Grand Betrayal",25,"A","Venture to Gnomeregan and kill Mekgineer Thermaplugg. Return to High Tinker Mekkatorque when the task is complete."}
end
DJ["hall-of-thanes"]={name="The Hall of Thanes",lo=13,hi=20,zone="Ironforge",place="",missing=nil,boss={},quests={}}
do local B, Q = DJ["hall-of-thanes"].boss, DJ["hall-of-thanes"].quests
B[#B+1]={"Durgen Dirgehammer",261319,{270260,"Direhammer Leggings",270256,"Durgen's Crescent Axe",270261,"Robes of the Disgraced Thane",274286,"Durgen Dirgehammer's Head"}}
B[#B+1]={"Faldrim Anvilmar",261306,{271096,"Aetherwisp Bracers",270227,"Ephemeral Choker",271097,"Spiritwraith Drape"}}
B[#B+1]={"Magmatus",261316,{271095,"Fang of Magmatus",270231,"Flamefist Grips",270230,"Kindlegem Girdle"}}
B[#B+1]={"Plunder",261311,{271098,"Golemguard Chest",270228,"Golemheart Stave",270229,"Treads of the Protector Golem"}}
Q[#Q+1]={96393,"Old Ironforge Incursion",9,"A","Enter the Hall of Thanes beneath Old Ironforge and claim the Head of Durgen Dirgehammer."}
Q[#Q+1]={98423,"The Treaty of Understanding",9,"A","Deliver the Treaty of Understanding to Magni Bronzebeard in Ironforge."}
Q[#Q+1]={96395,"An Ancient Grudge",15,"A","Put the spirit of Faldrim Anvilmar to rest and then return to the Ghostly Attendant in the Hall of Thanes."}
Q[#Q+1]={96403,"Important Heirlooms",10,"A","Collect 8 Dwarven Heirlooms from the Hall of Thanes."}
Q[#Q+1]={96394,"The Restless Dead",10,"A","Kill 15 Enraged Apparitions, 10 Tormented Souls and put the spirit of Anvilmar to rest."}
end
DJ["kroldok-stronghold"]={name="Krol'dok Stronghold",lo=40,hi=45,zone="Riverglades",place="",missing=true,boss={},quests={}}
do local B, Q = DJ["kroldok-stronghold"].boss, DJ["kroldok-stronghold"].quests
B[#B+1]={"Slavecrusher Grox",258966,{274995,"Slavecrusher Scepter",274996,"Resistance Breaker Spaulder",274997,"Chain of Binding"}}
B[#B+1]={"Twilight Commander Zarmok",258972,{274999,"Shadecaster's Leggings",275000,"Zarmok's Plated Signet",274998,"Shadowlight Athame"}}
B[#B+1]={"Handler Ashka",nil,{}}
B[#B+1]={"Nar'gurk",258964,{275005,"Krol'dok Warplate Chest",275006,"Krol'dok Warplate Helmet",275004,"Chain of the Corruptor"}}
B[#B+1]={"Overseer Mugg",nil,{}}
end
DJ["lower-blackrock-spire"]={name="Lower Blackrock Spire",lo=55,hi=60,zone="Burning Steppes",place="Blackrock Mountain",missing=nil,boss={},quests={}}
do local B, Q = DJ["lower-blackrock-spire"].boss, DJ["lower-blackrock-spire"].quests
B[#B+1]={"Highlord Omokk",9196,{16670,"Boots of Elements",13167,"Fist of Omokk",13168,"Plate of the Shaman King",13170,"Skyshroud Leggings",13166,"Slamshot Shoulders",13169,"Tressermane Leggings",12336,"Gemstone of Spirestone",12534,"Omokk's Head"},"Hordemar City",35.1,55.3}
B[#B+1]={"Shadow Hunter Vosh'gajin",9236,{12651,"Blackcrow",13257,"Demonic Runed Spaulders",12654,"Doomshot",12626,"Funeral Cuffs",12653,"Riphook",16712,"Shadowcraft Gloves",13255,"Trueaim Gauntlets",12740,"Fifth Mosh'aru Tablet",13352,"Vosh'gajin's Snakestone"},"Skitterweb Tunnels",55.3,69.3}
B[#B+1]={"War Master Voone",9237,{16676,"Beaststalker's Gloves",13179,"Brazecore Armguards",13173,"Flightblade Throwing Axe",22231,"Kayser's Boots of Precision",12582,"Keris of Zul'Serak",13177,"Talisman of Evasion",13175,"Voone's Twitchbow",12335,"Gemstone of Smolderthorn",12741,"Sixth Mosh'aru Tablet"},"Tazz'Alor",52.5,54.5}
B[#B+1]={"Mor Grayhoof",16080,{22325,"Belt of the Trickster",22398,"Idol of Rejuvenation",22306,"Ironweave Belt",22322,"The Jaw Breaker",22319,"Tome of Divine Right"},"Tazz'Alor",52.2,55.5}
B[#B+1]={"Mother Smolderweb",10596,{13244,"Gilded Gauntlets",13213,"Smolderweb's Eye",13183,"Venomspitter",16715,"Wildheart Boots"},"Skitterweb Tunnels",62.1,74.1}
B[#B+1]={"Urok Doomhowl",10584,{22232,"Marksman's Girdle",13259,"Ribsteel Footguards",13178,"Rosewine Circle",13258,"Slaghide Gauntlets",18784,"Top Half of Advanced Armorsmithing: Volume III",12712,"Warosh's Mojo"},"Hall of Blackhand",45.5,55.7}
B[#B+1]={"Quartermaster Zigris",9736,{13252,"Cloudrunner Girdle",13253,"Hands of Power",12835,"Plans: Annihilator",13247,"Quartermaster Zigris' Footlocker"},"Halycon's Lair",54,84.4}
B[#B+1]={"Halycon",10220,{13212,"Halycon's Spiked Collar",22313,"Ironweave Bracers",13210,"Pads of the Dread Wolf",13211,"Slashclaw Bracers"},"Halycon's Lair",38,84}
B[#B+1]={"Gizrul the Slavener",10268,{13208,"Bleak Howler Armguards",13205,"Rhombeard Protector",16718,"Wildheart Spaulders",13206,"Wolfshear Leggings"},"Halycon's Lair",39.5,79.3}
B[#B+1]={"Overlord Wyrmthalak",9568,{13143,"Mark of the Dragon Lord",16679,"Beaststalker's Mantle",13148,"Chillpike",22321,"Heart of Wyrmthalak",13164,"Heart of the Scale",13162,"Reiver Claws",13163,"Relentless Scythe",13161,"Trindlehaven Staff",12337,"Gemstone of Bloodaxe",12780,"General Drakkisath's Command"},"Chamber of Battle",57.5,60}
B[#B+1]={"Burning Felguard",10263,{13181,"Demonskin Gloves",13182,"Phase Blade",9214,"Grimoire of Inferno"}}
B[#B+1]={"Spirestone Battle Lord",9218,{13284,"Swiftdart Battleboots",13285,"The Blackrock Slicer"},"Hordemar City",35.8,60.4}
B[#B+1]={"Spirestone Butcher",9219,{12608,"Butcher's Apron",13286,"Rivenspike"},"Hordemar City",44.8,57.8}
B[#B+1]={"Spirestone Lord Magus",9217,{13261,"Globe of D'sak",13283,"Magus Ring",13282,"Ogreseer Tower Boots"},"Hordemar City",37.4,61.4}
B[#B+1]={"Bannok Grimaxe",9596,{12637,"Backusarian Gauntlets",12634,"Chiselbrand Girdle",12621,"Demonfork",12838,"Plans: Arcanite Reaper"},"Tazz'Alor",46.9,64.1}
B[#B+1]={"Crystal Fang",10376,{13184,"Fallbrush Handgrips",13218,"Fang of the Crystal Spider",13185,"Sunderseer Mantle"},"Skitterweb Tunnels",54.1,74.9}
B[#B+1]={"Ghok Bashguud",9718,{13203,"Armswake Cloak",13204,"Bashguuder",13198,"Hurd Smasher"},"Halycon's Lair",34.8,60}
Q[#Q+1]={4788,"The Final Tablets",40,"U","Bring the Fifth and Sixth Mosh'aru Tablets to Prospector Ironboot in Tanaris."}
Q[#Q+1]={4862,"En-Ay-Es-Tee-Why",55,"U","Travel to Blackrock Spire and collect 15 Spire Spider Eggs for Kibler.  By the sound of it, these eggs could be found near spiders. "}
Q[#Q+1]={4729,"Kibler's Exotic Pets",55,"U","Travel to Blackrock Spire and find Bloodaxe Worg Pups. Use the cage to carry the ferocious little beasts. Bring back a Caged Worg Pup to Kibler."}
Q[#Q+1]={4981,"Operative Bijou",55,"H","Travel to Blackrock Spire and find out what happened to Bijou."}
Q[#Q+1]={4724,"The Pack Mistress",55,"H","Slay Halycon, pack mistress of the Bloodaxe worg."}
Q[#Q+1]={4866,"Mother's Milk",55,"U","In the heart of Blackrock Spire you will find Mother Smolderweb. Engage her and get her to poison you. Chances are good that you will have to kill her as well. Return to Ragged John when you are poisoned so that he can 'milk' you."}
Q[#Q+1]={4867,"Urok Doomhowl",55,"U","Read Warosh's Scroll. Bring Warosh's Mojo to Warosh."}
Q[#Q+1]={4903,"Warlord's Command",55,"H","Slay Highlord Omokk, War Master Voone, and Overlord Wyrmthalak. Recover Important Blackrock Documents. Return to Warlord Goretooth in Kargath when the mission has been accomplished."}
Q[#Q+1]={4742,"Seal of Ascension",57,"U","Find the three gemstones of command: The Gemstone of Smolderthorn, Gemstone of Spirestone, and Gemstone of Bloodaxe. Return them, along with the Unadorned Seal of Ascension, to Vaelan.  The Generals, as told to you by Vaelan, are: War Maste"}
Q[#Q+1]={4743,"Seal of Ascension",57,"U","Travel to the Wyrmbog in Dustwallow Marsh. Find the ancient drake, Emberstrife and beat him without mercy until his will is broken.  It is at that moment which you must place the Unforged Seal of Ascension before the great beast. You must t"}
Q[#Q+1]={5001,"Bijou's Belongings",55,"A","Find Bijou's Belongings and return them to her. Good luck! "}
Q[#Q+1]={4701,"Put Her Down",55,"A","Travel to Blackrock Spire and destroy the source of the worg menace. As you left Helendis, he shouted a name: Halycon. It is what the orcs refer to in regards to the worg."}
Q[#Q+1]={5089,"General Drakkisath's Command",55,"A","Take General Drakkisath's Command to Marshal Maxwell in Burning Steppes."}
Q[#Q+1]={5081,"Maxwell's Mission",55,"A","Travel to Blackrock Spire and destroy War Master Voone, Highlord Omokk, and Overlord Wyrmthalak. Return to Marshal Maxwell when the job is done."}
end
DJ["maraudon"]={name="Maraudon",lo=46,hi=55,zone="Desolace",place="",missing=nil,boss={},quests={}}
do local B, Q = DJ["maraudon"].boss, DJ["maraudon"].quests
B[#B+1]={"Noxxion",13282,{17744,"Heart of Noxxion",17745,"Noxious Shooter",17746,"Noxxion's Shackles",17702,"Celebrian Rod"},"Caverns of Maraudon",36.2,9.8}
B[#B+1]={"Razorlash",12258,{17749,"Phytoskin Spaulders",17748,"Vinerot Sandals",17751,"Brusslehide Leggings",17750,"Chloromesh Girdle",4808,"Well Stone"},"Caverns of Maraudon",16.7,34.4}
B[#B+1]={"Lord Vyletongue",12236,{17754,"Infernal Trickster Leggings",17752,"Satyr's Lash",17755,"Satyrmane Sash",17703,"Celebrian Diamond"},"Caverns of Maraudon",37.8,70.5}
B[#B+1]={"Celebras the Cursed",12225,{17738,"Claw of Celebras",17739,"Grovekeeper's Drape",17740,"Soothsayer's Headdress"},"Zaetar's Grave",24.6,14.3}
B[#B+1]={"Landslide",12203,{17737,"Cloud Stone",17943,"Fist of Stone",17734,"Helm of the Mountain",17736,"Rockgrip Gauntlets"},"Zaetar's Grave",40.8,48.8}
B[#B+1]={"Tinkerer Gizlock",13601,{17718,"Gizlock's Hypertech Buckler",17719,"Inventor's Focal Sword",17717,"Megashot Rifle"},"Zaetar's Grave",48.4,68.6}
B[#B+1]={"Rotgrip",13596,{17728,"Albino Crocscale Boots",17730,"Gatorbite Axe",17732,"Rotgrip Mantle"},"Zaetar's Grave",33.3,77.1}
B[#B+1]={"Princess Theradras",12201,{17780,"Blade of Eternal Darkness",17713,"Blackstone Ring",17714,"Bracers of the Stone Princess",17710,"Charstone Dirk",17711,"Elemental Rockridge Leggings",17715,"Eye of Theradras",17707,"Gemshard Heart",17766,"Princess Theradras' Scepter"},"Zaetar's Grave",25.8,78.9}
B[#B+1]={"Meshlok the Harvester",12237,{17767,"Bloomsprout Headpiece",17742,"Fungus Shroud Armor",17741,"Nature's Embrace"},"Caverns of Maraudon",24.6,87.4}
Q[#Q+1]={7068,"Shadowshard Fragments",39,"H","Collect 10 Shadowshard Fragments from Maraudon and return them to Uthel'nay in Orgrimmar."}
Q[#Q+1]={7067,"The Pariah's Instructions",39,"U","Read the Pariah's Instructions. Afterwards, obtain the Amulet of Union from Maraudon and return it to the Centaur Pariah in southern Desolace."}
Q[#Q+1]={7028,"Twisted Evils",41,"U","Collect 15 Theradric Crystal Carvings for Willow in Desolace."}
Q[#Q+1]={7029,"Vyletongue Corruption",41,"H","Fill the Coated Cerulean Vial at the orange crystal pool in Maraudon.  Use the Filled Cerulean Vial on the Vylestem Vines to force the corrupted Noxxious Scion to emerge.  Heal 8 plants by killing these Noxxious Scion, then return to Vark B"}
Q[#Q+1]={7044,"Legends of Maraudon",41,"U","Recover the two parts of the Scepter of Celebras: the Celebrian Rod and the Celebrian Diamond.  Find a way to speak with Celebras."}
Q[#Q+1]={7046,"The Scepter of Celebras",41,"U","Assist Celebras the Redeemed while he creates the Scepter of Celebras.  Speak with him when the ritual is complete."}
Q[#Q+1]={7064,"Corruption of Earth and Seed",45,"H","Slay Princess Theradras and return to Selendra near Shadowprey Village in Desolace."}
Q[#Q+1]={7066,"Seed of Life",45,"U","Seek out Remulos in Moonglade and give him the Seed of Life."}
Q[#Q+1]={7070,"Shadowshard Fragments",39,"A","Collect 10 Shadowshard Fragments from Maraudon and return them to Archmage Tervosh in Theramore on the coast of Dustwallow Marsh."}
Q[#Q+1]={7041,"Vyletongue Corruption",41,"A","Fill the Coated Cerulean Vial at the orange crystal pool in Maraudon.  Use the Filled Cerulean Vial on the Vylestem Vines to force the corrupted Noxxious Scion to emerge.  Heal 8 plants by killing these Noxxious Scion, then return to Talend"}
Q[#Q+1]={7065,"Corruption of Earth and Seed",45,"A","Slay Princess Theradras and return to Keeper Marandis at Nijel's Point in Desolace."}
end
DJ["ragefire-chasm"]={name="Ragefire Chasm",lo=13,hi=18,zone="Orgrimmar",place="",missing=nil,boss={},quests={}}
do local B, Q = DJ["ragefire-chasm"].boss, DJ["ragefire-chasm"].quests
B[#B+1]={"Oggleflint",11517,{272999,"Barbaric Crossbow",272998,"Bone Knuckles",272996,"Trogg Scepter"},"Ragefire Chasm",56.1,38}
B[#B+1]={"Taragaman the Hungerer",11520,{14148,"Crystalline Cuffs",14145,"Cursed Felblade",14149,"Subterranean Cape",14540,"Taragaman the Hungerer's Heart"},"Ragefire Chasm",41,57.7}
B[#B+1]={"Jergosh the Invoker",11518,{14147,"Cavedweller Bracers",14151,"Chanting Blade",14150,"Robe of Evocation"},"Ragefire Chasm",33,84.5}
B[#B+1]={"Bazzalan",11519,{273007,"Chasm Walkers",273005,"Satyrskin Cloak",273003,"Searing Dagger"},"Ragefire Chasm",41.5,86.2}
Q[#Q+1]={5723,"Testing an Enemy's Strength",9,"H","Search Orgrimmar for Ragefire Chasm, then kill 8 Ragefire Troggs and 8 Ragefire Shaman before returning to Rahauro in Thunder Bluff."}
Q[#Q+1]={5728,"Hidden Enemies",9,"H","Kill Bazzalan and Jergosh the Invoker before returning to Thrall in Orgrimmar."}
Q[#Q+1]={5722,"Searching for the Lost Satchel",9,"H","Search Ragefire Chasm for Maur Grimtotem's corpse and search it for any items of interest."}
Q[#Q+1]={5761,"Slaying the Beast",9,"H","Enter Ragefire Chasm and slay Taragaman the Hungerer, then bring his heart back to Neeru Fireblade in Orgrimmar."}
Q[#Q+1]={5725,"The Power to Destroy...",9,"H","Bring the books Spells of Shadow and Incantations from the Nether to Varimathras in Undercity."}
end
DJ["razorfen-downs"]={name="Razorfen Downs",lo=37,hi=46,zone="The Barrens",place="",missing=nil,boss={},quests={}}
do local B, Q = DJ["razorfen-downs"].boss, DJ["razorfen-downs"].quests
B[#B+1]={"Tuten'kash",7355,{10777,"Arachnid Gloves",10775,"Carapace of Tuten'kash",10776,"Silky Spider Cape"},"Razorfen Downs",59.7,27.5}
B[#B+1]={"Plaguemaw the Rotting",7356,{10766,"Plaguerot Sprig",10760,"Swine Fists"}}
B[#B+1]={"Mordresh Fire Eye",7357,{10771,"Deathmage Sash",10769,"Glowing Eye of Mordresh",10770,"Mordresh's Lifeless Skull"},"Razorfen Downs",86.1,46.7}
B[#B+1]={"Glutton",8567,{10774,"Fleshhide Shoulders",10772,"Glutton's Cleaver"},"Razorfen Downs",38.5,45.2}
B[#B+1]={"Amnennar the Coldbringer",7358,{10761,"Coldrage Dagger",10764,"Deathchill Armor",10763,"Icemetal Barbute",10762,"Robes of the Lich",10765,"Bonefingers",10420,"Skull of the Coldbringer"},"Razorfen Downs",45.5,58.2}
B[#B+1]={"Ragglesnout",7354,{10768,"Boar Champion's Belt",10767,"Savage Boar's Guard",10758,"X'caliboar"},"Razorfen Downs",52.9,67.2}
Q[#Q+1]={6626,"A Host of Evil",28,"U","Kill 8 Razorfen Battleguard, 8 Razorfen Thornweavers, and 8 Death's Head Cultists and return to Myriam Moonsinger near the entrance to Razorfen Downs."}
Q[#Q+1]={6521,"An Unholy Alliance",28,"H","Bring Ambassador Malcin's Head to Varimathras in the Undercity."}
Q[#Q+1]={3523,"Scourge of the Downs",32,"U","If you agree to aid Belnistrasz, speak with him again and hand the Oathstone he gave you back to him."}
Q[#Q+1]={3525,"Extinguishing the Idol",32,"U","Escort Belnistrasz to the Quilboar's idol in Razorfen Downs.  Protect Belnistrasz while he performs the ritual to shut down the idol."}
Q[#Q+1]={3341,"Bring the End",37,"H","Andrew Brownell wants you to kill Amnennar the Coldbringer and return his skull."}
Q[#Q+1]={3636,"Bring the Light",39,"A","Archbishop Bendictus wants you to slay Amnennar the Coldbringer in Razorfen Downs."}
end
DJ["razorfen-kraul"]={name="Razorfen Kraul",lo=29,hi=38,zone="The Barrens",place="",missing=nil,boss={},quests={}}
do local B, Q = DJ["razorfen-kraul"].boss, DJ["razorfen-kraul"].quests
B[#B+1]={"Roogug",6168,{274155,"Geomancer Headdress",274152,"Roogug's Severed Head",6841,"Vial of Phlogiston"},"Razorfen Kraul",64.8,42.1}
B[#B+1]={"Aggem Thorncurse",4424,{274158,"Death Prophet Spine",274159,"Thorncursed Grips",6681,"Thornspike"},"Razorfen Kraul",80.8,54.5}
B[#B+1]={"Death Speaker Jargba",4428,{6685,"Death Speaker Mantle",6682,"Death Speaker Robes",2816,"Death Speaker Scepter"},"Razorfen Kraul",87.9,41.4}
B[#B+1]={"Overlord Ramtusk",4420,{6687,"Corpsemaker",274161,"Quillord Mail Leggings",6686,"Tusken Helm"},"Razorfen Kraul",57.5,30.6}
B[#B+1]={"Agathelos the Raging",4422,{6690,"Ferine Leggings",274160,"Quilrager Throwing Axe",6691,"Swinetusk Shank"},"Razorfen Kraul",11.2,72.4}
B[#B+1]={"Charlga Razorflank",4421,{6693,"Agamaggan's Clutch",6694,"Heart of Agamaggan",6692,"Pronged Reaver",5793,"Razorflank's Heart",17008,"Small Scroll",274463,"Tattered Note",5792,"Razorflank's Medallion"},"Razorfen Kraul",22,31.2}
B[#B+1]={"Earthcaller Halmgar",4842,{6688,"Whisperwind Headdress",6689,"Wind Spirit Staff"},"Razorfen Kraul",49.4,47.1}
B[#B+1]={"Blind Hunter",4425,{6697,"Batwing Mantle",6696,"Nightstalker Bow",6695,"Stygian Bone Amulet",5801,"Kraul Guano"},"Razorfen Kraul",11,30.3}
Q[#Q+1]={1221,"Blueleaf Tubers",20,"U","Grab a Crate with Holes. Grab a Snufflenose Command Stick. Grab and read the Snufflenose Owner's Manual.  In Razorfen Kraul, use the Crate with Holes to summon a Snufflenose Gopher, and use the Command Stick on the gopher to make it search "}
Q[#Q+1]={1144,"Willix the Importer",23,"U","Escort Willix the Importer out of Razorfen Kraul."}
Q[#Q+1]={6522,"An Unholy Alliance",28,"H","Take the Small Scroll to Varimathras in the Undercity."}
Q[#Q+1]={1102,"A Vengeful Fate",29,"H","Bring Razorflank's Heart to Auld Stonespire in Thunder Bluff."}
Q[#Q+1]={1109,"Going, Going, Guano!",30,"H","Bring 1 pile of Kraul Guano to Master Apothecary Faranell in the Undercity."}
Q[#Q+1]={1142,"Mortality Wanes",25,"A","Find and return Treshala's Pendant to Treshala Fallowbrook in Darnassus."}
Q[#Q+1]={1101,"The Crone of the Kraul",29,"A","Bring Razorflank's Medallion to Falfindel Waywarder in Thalanaar."}
end
DJ["ruins-of-lordaeron"]={name="Ruins of Lordaeron",lo=15,hi=22,zone="Undercity",place="",missing=nil,boss={},quests={}}
do local B, Q = DJ["ruins-of-lordaeron"].boss, DJ["ruins-of-lordaeron"].quests
B[#B+1]={"Bjork",256097,{271209,"Bonerust Leggings",271217,"Corpse Chopper",271210,"Tuskwrap Belt"}}
B[#B+1]={"Lordaeron Captain",255699,{6641,"Haunting Blade",6642,"Phantom Armor"}}
B[#B+1]={"Rath'mael",250657,{271215,"Coldspire Staff",271213,"Mirror of Rath'mael",271214,"Rotmender's Treads"}}
B[#B+1]={"The Abandoned",250631,{271208,"Grip of Fear",271207,"Rotmender's Leggings",271216,"Scepter of the Abandoned"}}
B[#B+1]={"The Baron",250660,{271205,"Abomination Bones",271206,"Leftover Abomination Skin",271204,"Meathook Slicer",280438,"Abominable Head",268518,"Head of the Baron"}}
B[#B+1]={"Viktor the Vile",256035,{271212,"Bloodied Chestwraps",271218,"Vileblood Scimitar",271211,"Vilewalkers"}}
B[#B+1]={"Witherfang",250483,{271201,"Atrophic Girdle",271203,"Segmented Spider Leg",271202,"Witherbite Bracers",275443,"Highly Toxic Strain"}}
Q[#Q+1]={92401,"A Frightened Request",15,"H","Investigate the disappearance of Edward Heartweaver in the Ruins of Lordaeron."}
Q[#Q+1]={92421,"Light's Justice",15,"H","Collect 25 Intact Limbs within The Ruins of Lordaeron for Morbin Lightbane in the Undercity."}
Q[#Q+1]={92422,"The Wrath of Rath'mael",15,"H","Kill Rath'mael in the Ruins of Lordaeron for Deathguard Kristof in Brill."}
Q[#Q+1]={97288,"Unending Torment",16,"H","Deliver the Abominable Head to Master Apothecary Faranell within the Undercity."}
Q[#Q+1]={95204,"Crest of Lordaeron",16,"H","Bring the Crest of Lordaeron to Oran Snakewrithe in Undercity."}
Q[#Q+1]={95216,"The New Plague",16,"H","Collect the Highly Toxic Strain from Witherfang in Ruins of Lordaeron for Theodore Griffs in Undercity."}
Q[#Q+1]={92415,"Remember That I Love You",15,"A","Bring the Blood-Stained Letter to Orphan Matron Nightingale in Stormwind City."}
Q[#Q+1]={95250,"Abominable Creatures",16,"A","Collect the Head of the Baron in the Ruins of Lordaeron and bring it back to Captain Truman."}
Q[#Q+1]={95195,"Bloodied Insignia",16,"A","Collect 10 Bloodied Insignias and take them to General Marcus Jonathan in Stormwind City."}
Q[#Q+1]={95189,"Crest of Lordaeron",16,"A","Return the Crest of Lordaeron to Lady Dena Kennedy in Stormwind City."}
end
DJ["scarlet-monastery-armory"]={name="Scarlet Monastery (Armory)",lo=36,hi=44,zone="Tirisfal Glades",place="",missing=nil,boss={},quests={}}
do local B, Q = DJ["scarlet-monastery-armory"].boss, DJ["scarlet-monastery-armory"].quests
B[#B+1]={"Herod",3975,{7718,"Herod's Shoulder",7719,"Raging Berserker's Helm",7717,"Ravager",10330,"Scarlet Leggings"},"Scarlet Monastery (Armory)",78.6,10.8}
end
DJ["scarlet-monastery-cathedral"]={name="Scarlet Monastery (Cathedral)",lo=38,hi=46,zone="Tirisfal Glades",place="",missing=nil,boss={},quests={}}
do local B, Q = DJ["scarlet-monastery-cathedral"].boss, DJ["scarlet-monastery-cathedral"].quests
B[#B+1]={"High Inquisitor Fairbanks",4542,{19507,"Inquisitor's Shawl",19508,"Branded Leather Bracers",19509,"Dusty Mail Boots"},"Scarlet Monastery (Cathedral)",55.4,26.1}
B[#B+1]={"Scarlet Commander Mograine",3976,{7726,"Aegis of the Scarlet Commander",7724,"Gauntlets of Divinity",7723,"Mograine's Might",10330,"Scarlet Leggings"},"Scarlet Monastery (Cathedral)",49.1,27.2}
B[#B+1]={"High Inquisitor Whitemane",3977,{7721,"Hand of Righteousness",7722,"Triune Amulet",7720,"Whitemane's Chapeau"},"Scarlet Monastery (Cathedral)",49,16.9}
end
DJ["scarlet-monastery-graveyard"]={name="Scarlet Monastery (Graveyard)",lo=30,hi=38,zone="Tirisfal Glades",place="",missing=nil,boss={},quests={}}
do local B, Q = DJ["scarlet-monastery-graveyard"].boss, DJ["scarlet-monastery-graveyard"].quests
B[#B+1]={"Interrogator Vishas",3983,{7683,"Bloody Brass Knuckles",274290,"Painwalker Buckler",7682,"Torturing Poker"},"Scarlet Monastery (Graveyard)",71.5,58.9}
B[#B+1]={"Bloodmage Thalnos",4543,{7684,"Bloodmage Mantle",7685,"Orb of the Forgotten Seer"},"Scarlet Monastery (Graveyard)",24.4,50.8}
B[#B+1]={"Fallen Champion",6488,{7690,"Ebon Vise",7691,"Embalmed Shroud",7689,"Morbid Dawn"}}
B[#B+1]={"Azshir the Sleepless",6490,{7709,"Blighted Leggings",7731,"Ghostshard Talisman",7708,"Necrotic Wand"}}
B[#B+1]={"Ironspine",6489,{7686,"Ironspine's Eye",7687,"Ironspine's Fist",7688,"Ironspine's Ribcage"}}
Q[#Q+1]={1051,"Vorrel's Revenge",25,"H","Return Vorrel Sengutz's wedding ring to Monika Sengutz in Tarren Mill."}
Q[#Q+1]={1113,"Hearts of Zeal",30,"H","Master Apothecary Faranell in the Undercity wants 20 Hearts of Zeal."}
end
DJ["scarlet-monastery-library"]={name="Scarlet Monastery (Library)",lo=33,hi=41,zone="Tirisfal Glades",place="",missing=nil,boss={},quests={}}
do local B, Q = DJ["scarlet-monastery-library"].boss, DJ["scarlet-monastery-library"].quests
B[#B+1]={"Houndmaster Loksey",3974,{7756,"Dog Training Gloves",3456,"Dog Whistle",7710,"Loksey's Training Stick"},"Scarlet Monastery (Library)",30.8,87.8}
B[#B+1]={"Arcanist Doan",6487,{7714,"Hypnotic Blade",7713,"Illusionary Rod",7712,"Mantle of Doan",7711,"Robe of Doan"},"Scarlet Monastery (Library)",83.2,74.5}
Q[#Q+1]={1160,"Test of Lore",25,"H","Find The Beginnings of the Undead Threat, and return it to Parqual Fintallas in Undercity."}
Q[#Q+1]={1049,"Compendium of the Fallen",28,"H","Retrieve the Compendium of the Fallen from the Monastery in Tirisfal Glades and return to Sage Truthseeker in Thunder Bluff."}
Q[#Q+1]={1048,"Into The Scarlet Monastery",33,"H","Kill High Inquisitor Whitemane, Scarlet Commander Mograine, Herod, the Scarlet Champion and Houndmaster Loksey and then report back to Varimathras in the Undercity."}
Q[#Q+1]={1050,"Mythology of the Titans",28,"A","Retrieve Mythology of the Titans from the Monastery and bring it to Librarian Mae Paledust in Ironforge."}
Q[#Q+1]={1053,"In the Name of the Light",34,"A","Kill High Inquisitor Whitemane, Scarlet Commander Mograine, Herod, the Scarlet Champion and Houndmaster Loksey and then report back to Raleigh the Devout in Southshore."}
end
DJ["scholomance"]={name="Scholomance",lo=58,hi=60,zone="Western Plaguelands",place="",missing=nil,boss={},quests={}}
do local B, Q = DJ["scholomance"].boss, DJ["scholomance"].quests
B[#B+1]={"Blood Steward of Kirtonos",14861,{13523,"Blood of Innocents"},"The Reliquary",78.9,71.6}
B[#B+1]={"Kirtonos the Herald",10506,{16734,"Boots of Valor",13956,"Clutch of Andros",14024,"Frightalon",13957,"Gargoyle Slashers",13983,"Gravestone War Axe",13960,"Heart of the Fiend",13969,"Loomguard Armbraces",13955,"Stoneform Shoulders",13967,"Windreaver Greaves"},"Chamber of Summoning",49.5,4.3}
B[#B+1]={"Jandice Barov",10503,{14541,"Barovian Family Sword",14543,"Darkshade Gloves",16701,"Dreadmist Mantle",14545,"Ghostloom Leggings",18689,"Phantasmal Cloak",14548,"Royal Cap Spaulders",22394,"Staff of Metanoia",18690,"Wraithplate Leggings",13523,"Blood of Innocents",13725,"Krastinov's Bag of Horrors"},"The Upper Study",54.3,14.4}
B[#B+1]={"Rattlegore",11622,{18686,"Bone Golem Shoulders",14539,"Bone Ring Helm",14537,"Corpselight Greaves",14538,"Deadwalker Mantle",14531,"Frightskull Shaft",14528,"Rattlecage Buckler",16711,"Shadowcraft Boots",18782,"Top Half of Advanced Armorsmithing: Volume II"},"The Upper Study",30.4,62.4}
B[#B+1]={"Death Knight Darkreaver",14516,{18759,"Malicious Axe",18760,"Necromantic Band",18761,"Oblivion's Touch",18758,"Specter's Blade",18749,"Charger's Lost Soul",18880,"Darkreaver's Head"}}
B[#B+1]={"Marduk Blackpool",10433,{18692,"Death Knight Sabatons",14576,"Ebon Hilt of Marduk"},"Chamber of Summoning",44.4,63.9}
B[#B+1]={"Vectus",10432,{18691,"Dark Advisor's Pendant",14577,"Skullsmoke Pants"},"Chamber of Summoning",48.2,66.2}
B[#B+1]={"Kormok",16118,{22326,"Amalgam's Band",22331,"Band of the Steadfast Hero",22332,"Blade of Necromancy",22333,"Hammer of Divine Might",22303,"Ironweave Pants"},"Headmaster's Study",40.5,82.3}
B[#B+1]={"Ras Frostwhisper",10508,{13314,"Alanna's Embrace",14487,"Bonechill Hammer",14525,"Boneclenched Gauntlets",14503,"Death's Clutch",14340,"Freezing Lich Robes",14502,"Frostbite Girdle",13952,"Iceblade Hacker",18696,"Intricately Runed Shield",14522,"Maelstrom Leggings",16689,"Magister's Mantle",18694,"Shadowy Mail Greaves",18693,"Shivery Handwraps",18695,"Spellbound Tome",13521,"Recipe: Flask of Supreme Power",13626,"Human Head of Ras Frostwhisper"},"Headmaster's Study",40.6,88.4}
B[#B+1]={"Instructor Malicia",10505,{18680,"Ancient Bone Bow",14614,"Bloodmail Belt",14616,"Bloodmail Boots",14615,"Bloodmail Gauntlets",14611,"Bloodmail Hauberk",14612,"Bloodmail Legguards",18681,"Burial Shawl",14637,"Cadaverous Armor",14636,"Cadaverous Belt",14640,"Cadaverous Gloves",14638,"Cadaverous Leggings",14641,"Cadaverous Walkers",14624,"Deathbone Chestplate",14622,"Deathbone Gauntlets",14620,"Deathbone Girdle",14623,"Deathbone Legguards",14621,"Deathbone Sabatons",18684,"Dimly Opalescent Ring",18682,"Ghoul Skin Leggings",18683,"Hammer of the Vesper",23201,"Libram of Divinity",14631,"Necropile Boots",14629,"Necropile Cuffs",14632,"Necropile Leggings",14633,"Necropile Mantle",14626,"Necropile Robe",16710,"Shadowcraft Bracers",23200,"Totem of Sustaining"},"The Upper Study",72.8,80.9}
B[#B+1]={"Doctor Theolen Krastinov",11261,{18680,"Ancient Bone Bow",14614,"Bloodmail Belt",14616,"Bloodmail Boots",14615,"Bloodmail Gauntlets",14611,"Bloodmail Hauberk",14612,"Bloodmail Legguards",18681,"Burial Shawl",14637,"Cadaverous Armor",14636,"Cadaverous Belt",14640,"Cadaverous Gloves",14638,"Cadaverous Leggings",14641,"Cadaverous Walkers",14624,"Deathbone Chestplate",14622,"Deathbone Gauntlets",14620,"Deathbone Girdle",14623,"Deathbone Legguards",14621,"Deathbone Sabatons",18684,"Dimly Opalescent Ring",18682,"Ghoul Skin Leggings",18683,"Hammer of the Vesper",23201,"Libram of Divinity",16684,"Magister's Gloves",14631,"Necropile Boots",14629,"Necropile Cuffs",14632,"Necropile Leggings",14633,"Necropile Mantle",14626,"Necropile Robe",23200,"Totem of Sustaining",13523,"Blood of Innocents"},"The Upper Study",95.6,45.9}
B[#B+1]={"Lorekeeper Polkelt",10901,{18680,"Ancient Bone Bow",14614,"Bloodmail Belt",14616,"Bloodmail Boots",14615,"Bloodmail Gauntlets",14611,"Bloodmail Hauberk",14612,"Bloodmail Legguards",18681,"Burial Shawl",14637,"Cadaverous Armor",14636,"Cadaverous Belt",14640,"Cadaverous Gloves",14638,"Cadaverous Leggings",14641,"Cadaverous Walkers",14624,"Deathbone Chestplate",14622,"Deathbone Gauntlets",14620,"Deathbone Girdle",14623,"Deathbone Legguards",14621,"Deathbone Sabatons",18684,"Dimly Opalescent Ring",16705,"Dreadmist Wraps",18682,"Ghoul Skin Leggings",18683,"Hammer of the Vesper",23201,"Libram of Divinity",14631,"Necropile Boots",14629,"Necropile Cuffs",14632,"Necropile Leggings",14633,"Necropile Mantle",14626,"Necropile Robe",23200,"Totem of Sustaining"},"The Upper Study",72,12}
B[#B+1]={"The Ravenian",10507,{18680,"Ancient Bone Bow",14614,"Bloodmail Belt",14616,"Bloodmail Boots",14615,"Bloodmail Gauntlets",14611,"Bloodmail Hauberk",14612,"Bloodmail Legguards",18681,"Burial Shawl",14637,"Cadaverous Armor",14636,"Cadaverous Belt",14640,"Cadaverous Gloves",14638,"Cadaverous Leggings",14641,"Cadaverous Walkers",14624,"Deathbone Chestplate",14622,"Deathbone Gauntlets",14620,"Deathbone Girdle",14623,"Deathbone Legguards",14621,"Deathbone Sabatons",18684,"Dimly Opalescent Ring",18682,"Ghoul Skin Leggings",18683,"Hammer of the Vesper",23201,"Libram of Divinity",14631,"Necropile Boots",14629,"Necropile Cuffs",14632,"Necropile Leggings",14633,"Necropile Mantle",14626,"Necropile Robe",23200,"Totem of Sustaining",16716,"Wildheart Belt"},"Headmaster's Study",67.5,52.1}
B[#B+1]={"Lord Alexei Barov",10504,{18680,"Ancient Bone Bow",14614,"Bloodmail Belt",14616,"Bloodmail Boots",14615,"Bloodmail Gauntlets",14611,"Bloodmail Hauberk",14612,"Bloodmail Legguards",18681,"Burial Shawl",14637,"Cadaverous Armor",14636,"Cadaverous Belt",14640,"Cadaverous Gloves",14638,"Cadaverous Leggings",14641,"Cadaverous Walkers",14624,"Deathbone Chestplate",14622,"Deathbone Gauntlets",14620,"Deathbone Girdle",14623,"Deathbone Legguards",14621,"Deathbone Sabatons",18684,"Dimly Opalescent Ring",18682,"Ghoul Skin Leggings",18683,"Hammer of the Vesper",23201,"Libram of Divinity",16722,"Lightforge Bracers",14631,"Necropile Boots",14629,"Necropile Cuffs",14632,"Necropile Leggings",14633,"Necropile Mantle",14626,"Necropile Robe",23200,"Totem of Sustaining"},"Headmaster's Study",84.4,30.8}
B[#B+1]={"Lady Illucia Barov",10502,{18680,"Ancient Bone Bow",14614,"Bloodmail Belt",14616,"Bloodmail Boots",14615,"Bloodmail Gauntlets",14611,"Bloodmail Hauberk",14612,"Bloodmail Legguards",18681,"Burial Shawl",14637,"Cadaverous Armor",14636,"Cadaverous Belt",14640,"Cadaverous Gloves",14638,"Cadaverous Leggings",14641,"Cadaverous Walkers",14624,"Deathbone Chestplate",14622,"Deathbone Gauntlets",14620,"Deathbone Girdle",14623,"Deathbone Legguards",14621,"Deathbone Sabatons",18684,"Dimly Opalescent Ring",18682,"Ghoul Skin Leggings",18683,"Hammer of the Vesper",23201,"Libram of Divinity",14631,"Necropile Boots",14629,"Necropile Cuffs",14632,"Necropile Leggings",14633,"Necropile Mantle",14626,"Necropile Robe",23200,"Totem of Sustaining"},"Headmaster's Study",67,6.1}
B[#B+1]={"Darkmaster Gandling",1853,{13937,"Headmaster's Charge",14514,"Pattern: Robe of the Void",16677,"Beaststalker's Cap",13938,"Bonecreeper Stylus",13398,"Boots of the Shrieker",16667,"Coif of Elements",13950,"Detention Strap",16693,"Devout Crown",22433,"Don Mauricio's Band of Domination",16698,"Dreadmist Mask",16731,"Helm of Valor",16727,"Lightforge Helm",16686,"Magister's Crown",16707,"Shadowcraft Cap",13953,"Silent Fang",13944,"Tombstone Breastplate",13951,"Vigorsteel Vambraces",16720,"Wildheart Cowl",13964,"Witchblade",13501,"Recipe: Major Mana Potion",19276,"Ace of Portals"}}
Q[#Q+1]={5341,"Barov Family Fortune",52,"H","Venture to the Scholomance and recover the Barov family fortune. Four deeds make up this fortune: The Deed to Caer Darrow; The Deed to Brill; The Deed to Tarren Mill; and The Deed to Southshore. Return to Alexi Barov when you have completed"}
Q[#Q+1]={5529,"Plagued Hatchlings",55,"U","Kill 20 Plagued Hatchlings, then return to Betina Bigglezink at the Light's Hope Chapel."}
Q[#Q+1]={5382,"Doctor Theolen Krastinov, the Butcher",55,"U","Find Doctor Theolen Krastinov inside the Scholomance. Destroy him, then burn the Remains of Eva Sarkhoff and the Remains of Lucien Sarkhoff. Return to Eva Sarkhoff when the task is complete. "}
Q[#Q+1]={5515,"Krastinov's Bag of Horrors",55,"U","Locate Jandice Barov in the Scholomance and destroy her. From her corpse recover Krastinov's Bag of Horrors. Return the bag to Eva Sarkhoff."}
Q[#Q+1]={5384,"Kirtonos the Herald",55,"U","Return to the Scholomance with the Blood of Innocents. Find the porch and place the Blood of Innocents in the brazier. Kirtonos will come to feast upon your soul.  Fight valiantly, do not give an inch! Destroy Kirtonos and return to Eva Sar"}
Q[#Q+1]={4771,"Dawn's Gambit",57,"U","Place Dawn's Gambit in the Viewing Room of the Scholomance. Defeat Vectus, then return to Betina Bigglezink."}
Q[#Q+1]={5466,"The Lich, Ras Frostwhisper",57,"U","Find Ras Frostwhisper in the Scholomance. When you have found him, use the Soulbound Keepsake on his undead visage. Should you succeed in reverting him to a mortal, strike him down and recover the Human Head of Ras Frostwhisper. Take the he"}
Q[#Q+1]={5343,"Barov Family Fortune",52,"A","Venture to the Scholomance and recover the Barov family fortune. Four deeds make up this fortune: The Deed to Caer Darrow; The Deed to Brill; The Deed to Tarren Mill; and The Deed to Southshore. Return to Weldon Barov when you have complete"}
end
DJ["shadowfang-keep"]={name="Shadowfang Keep",lo=20,hi=30,zone="Silverpine Forest",place="",missing=nil,boss={},quests={}}
do local B, Q = DJ["shadowfang-keep"].boss, DJ["shadowfang-keep"].quests
B[#B+1]={"Rethilgore",3914,{273456,"Cell Keeper's Claws",5254,"Rugged Spaulders",273457,"Sorcerer Collar"},"The Courtyard",66.1,71.1}
B[#B+1]={"Razorclaw the Butcher",3886,{6226,"Bloody Apron",1292,"Butcher's Cleaver",6633,"Butcher's Slicer"},"Dining Hall",48,29}
B[#B+1]={"Baron Silverlaine",3887,{6323,"Baron's Scepter",273637,"Blade of Silverlaine",6321,"Silverlaine's Family Seal"},"Dining Hall",30.4,77.4}
B[#B+1]={"Commander Springvale",4278,{3191,"Arced War Axe",6320,"Commander's Crest",6341,"Eerie Stable Lantern",273643,"Worgenbane Talisman"},"The Courtyard",28,59.7}
B[#B+1]={"Odo the Blindwatcher",4279,{273645,"Blindwatcher's Sight",6319,"Girdle of the Blindwatcher",6318,"Odo's Ley Staff"},"The Courtyard",59.6,64.6}
B[#B+1]={"Fenrus the Devourer",4274,{3230,"Black Wolf Bracers",6340,"Fenrus' Hide",273646,"Half-Eaten Boots"},"Lower Observatory",57.4,43.3}
B[#B+1]={"Wolf Master Nandos",3927,{3748,"Feline Mantle",6314,"Wolfmaster Cape",273647,"Worgpelt Leggings"},"Lord Godfrey's Chamber",59,53.3}
B[#B+1]={"Archmage Arugal",4275,{6392,"Belt of Arugal",6220,"Meteor Shard",6324,"Robes of Arugal",5442,"Head of Arugal"},"Lord Godfrey's Chamber",63.9,20}
B[#B+1]={"Deathsworn Captain",3872,{6641,"Haunting Blade",6642,"Phantom Armor"},"The Courtyard",65.7,45.6}
Q[#Q+1]={1013,"The Book of Ur",16,"H","Bring the Book of Ur to Keeper Bel'dugur at the Apothecarium in the Undercity."}
Q[#Q+1]={1098,"Deathstalkers in Shadowfang",18,"H","Find the Deathstalker Adamant and Deathstalker Vincent."}
Q[#Q+1]={1014,"Arugal Must Die",18,"H","Kill Arugal and bring his head to Dalar Dawnweaver at the Sepulcher."}
end
DJ["shapers-terrace"]={name="Shaper's Terrace",lo=58,hi=60,zone="Un'Goro Crater",place="",missing=nil,boss={},quests={}}
do local B, Q = DJ["shapers-terrace"].boss, DJ["shapers-terrace"].quests
B[#B+1]={"Titanosaur",253201,{280009,"Titanosaur Scale Pendant",280010,"Gargantuan Wristguards",280011,"Deeproar Cord"}}
B[#B+1]={"Ravasaur Hunters",253214,{280012,"Talon of Tor'Rel",280013,"Frostfang Mail Vest",280014,"Raptorscale Bulwark",287038,"Naturopathy Footpads",287039,"Tattered Explorer's Cuffs",287041,"Time-Forgotten Bindings",287043,"Predaceous Band",287045,"Ancient Mattock"}}
B[#B+1]={"Thunderhoof",261812,{280018,"Hammer of Thundering Hooves",280019,"Dinofrill Casque",280020,"Deep Jungle Rifle"}}
B[#B+1]={"Venomridge",261813,{280015,"Venomvessel Ring",280016,"Spiderchitin Wrap",280017,"Octoclaw Chain Boots"}}
B[#B+1]={"Direhorn Matriarch",262127,{280021,"Tooth of the Matriarch",280022,"Scaleguard Scimitar",280045,"Regal Direhorn Drape"}}
B[#B+1]={"Cinder",261974,{280028,"Heartflame Gauntlets",280029,"Cinderedge Crescent"}}
B[#B+1]={"King Op",261993,{280026,"Albinofur Grips",280027,"Crownroar Chestplate"}}
B[#B+1]={"Snowtalon",262297,{280026,"Albinofur Grips",280027,"Crownroar Chestplate"}}
B[#B+1]={"Bolt",262081,{280031,"Sparklance Wand",280032,"Bolt's Charged Eyeball"}}
B[#B+1]={"Vitrix",272561,{280026,"Albinofur Grips",280027,"Crownroar Chestplate",280028,"Heartflame Gauntlets",280029,"Cinderedge Crescent",280031,"Sparklance Wand",280032,"Bolt's Charged Eyeball"}}
B[#B+1]={"Nanaya",261809,{280023,"Nanaya's Control Spire",280024,"Legplates of Reinforced Crystal",280025,"Leggings of Curation"}}
end
DJ["stratholme-main-gate"]={name="Stratholme (Main Gate)",lo=58,hi=60,zone="Eastern Plaguelands",place="",missing=nil,boss={},quests={}}
do local B, Q = DJ["stratholme-main-gate"].boss, DJ["stratholme-main-gate"].quests
B[#B+1]={"Ezra Grimm",11058,{13172,"Grimm's Premium Tobacco"},"Stratholme (Main Gate)",54.2,71.5}
B[#B+1]={"Hearthsinger Forresten",10558,{16682,"Magister's Boots",13379,"Piccolo of the Flaming Fire",13384,"Rainbow Girdle",13378,"Songbird Blouse",13383,"Woollies of the Prancing Minstrel"},"Stratholme (Main Gate)",59.8,26.7}
B[#B+1]={"The Unforgiven",10516,{13404,"Mask of the Unforgiven",13408,"Soul Breaker",13409,"Tearfall Bracers",13405,"Wailing Nightbane Pauldrons",16717,"Wildheart Gloves"},"Stratholme (Main Gate)",73.5,20.4}
B[#B+1]={"Timmy the Cruel",10808,{13403,"Grimgore Noose",16724,"Lightforge Gauntlets",13401,"The Cruel Hand of Timmy",13402,"Timmy's Galoshes",13400,"Vambraces of the Sadist"},"Stratholme (Main Gate)",49.5,18}
B[#B+1]={"Malor the Zealous",11032,{12845,"Medallion of Faith"},"Stratholme (Main Gate)",29.9,40.8}
B[#B+1]={"Crimson Hammersmith",11120,{12827,"Plans: Serenity",18781,"Bottom Half of Advanced Armorsmithing: Volume II",13351,"Crimson Hammersmith's Apron"},"Stratholme (Main Gate)",12.5,47.6}
B[#B+1]={"Cannon Master Willey",10997,{18721,"Barrage Girdle",13382,"Cannonball Runner",22407,"Helm of the New Moon",22405,"Mantle of the Scarlet Crusade",13381,"Master Cannoneer Boots",13377,"Miniature Cannon Balls",22403,"Nacreous Shell Necklace",12839,"Plans: Heartseeker",22406,"Redemption",16708,"Shadowcraft Spaulders",22404,"Willey's Back Scratcher",13380,"Willey's Portable Howitzer"},"Stratholme (Main Gate)",4.3,51}
B[#B+1]={"Archivist Galford",10811,{13386,"Archivist Cape",18716,"Ash Covered Boots",16692,"Devout Gloves",13387,"Foresight Girdle",22897,"Tome of Conjure Food VII",13385,"Tome of Knowledge",12811,"Righteous Orb",14679,"Of Love and Family"},"Stratholme (Main Gate)",27.2,75}
B[#B+1]={"Balnazzar",10813,{13353,"Book of the Dead",14512,"Pattern: Truefaith Vestments",13359,"Crown of Tyranny",13348,"Demonshear",13369,"Fire Striders",13360,"Gift of the Elven Magi",18718,"Grand Crusader's Helm",18717,"Hammer of the Grand Crusader",16725,"Lightforge Boots",18720,"Shroud of the Nathrezim",12103,"Star of Mystaria",13358,"Wyrmtongue Shoulders",13520,"Recipe: Flask of Distilled Wisdom",13250,"Head of Balnazzar"},"Stratholme (Main Gate)",20.5,81.8}
B[#B+1]={"Skul",10393,{13394,"Skul's Cold Embrace",13395,"Skul's Fingerbone Claws",13396,"Skul's Ghastly Touch"},"Stratholme (Main Gate)",81.5,43.8}
B[#B+1]={"Postmaster Malown",11143,{13393,"Malown's Slam",13390,"The Postmaster's Band",13392,"The Postmaster's Seal",13391,"The Postmaster's Treads",13389,"The Postmaster's Trousers",13388,"The Postmaster's Tunic"},"Stratholme (Main Gate)",55.8,68.4}
Q[#Q+1]={5848,"Of Love and Family",52,"U","Travel to Stratholme, in the northern part of the Plaguelands. It is in the Scarlet Bastion that you will find the painting 'Of Love and Family,' hidden behind another painting depicting the twin moons of our world.  Return the painting to "}
Q[#Q+1]={5251,"The Archivist",55,"U","Travel to Stratholme and find Archivist Galford of the Scarlet Crusade. Destroy him and burn down the Scarlet Archive."}
Q[#Q+1]={5214,"The Great Ezra Grimm",55,"U","Find Ezra Grimm's smoke shop in Stratholme and recover a box of Grimm's Premium Tobacco. Return to Smokey LaRue when the job is done."}
Q[#Q+1]={5122,"The Medallion of Faith",55,"U",""}
Q[#Q+1]={5282,"The Restless Souls",55,"U","Use Egan's Blaster on the ghostly and spectral citizens of Stratholme. When the restless souls break free from their ghostly shells, use the blaster again - freedom will be theirs!  Free 15 Restless Souls and return to Egan."}
Q[#Q+1]={5262,"The Truth Comes Crashing Down",55,"U","Take the Head of Balnazzar to Duke Nicholas Zverenhoff in the Eastern Plaguelands."}
end
DJ["stratholme-service-gate"]={name="Stratholme (Service Gate)",lo=58,hi=60,zone="Eastern Plaguelands",place="",missing=nil,boss={},quests={}}
do local B, Q = DJ["stratholme-service-gate"].boss, DJ["stratholme-service-gate"].quests
B[#B+1]={"Magistrate Barthilas",10435,{18727,"Crimson Felt Hat",18722,"Death Grips",23198,"Idol of Brutality",18726,"Magistrate's Cuffs",18725,"Peacemaker",13376,"Royal Tribunal Cloak",12382,"Key to the City"},"Stratholme (Service Gate)",65.3,75.5}
B[#B+1]={"Baroness Anastari",10436,{18728,"Anastari Heirloom",13534,"Banshee Finger",16704,"Dreadmist Sandals",18729,"Screeching Bow",18730,"Shadowy Laced Handwraps",13539,"Banshee's Touch",13537,"Chillhide Bracers",13535,"Coldtouch Phantom Wraps",13514,"Wail of the Banshee",13538,"Windshrieker Pauldrons"},"Stratholme (Service Gate)",74.6,46.9}
B[#B+1]={"Black Guard Swordsmith",11121,{18783,"Bottom Half of Advanced Armorsmithing: Volume III",13350,"Insignia of the Black Guard"},"Stratholme (Service Gate)",72.7,52.4}
B[#B+1]={"Nerub'enkan",10437,{16675,"Beaststalker's Boots",18738,"Carapace Spine Crossbow",18739,"Chitinous Plate Legguards",13529,"Husk of Nerub'enkan",18740,"Thuzadin Sash",13533,"Acid-etched Pauldrons",13531,"Crypt Stalker Leggings",13532,"Darkspinner Claws",13508,"Eye of Arachnida",13530,"Fangdrip Runners",13176,"Scourge Data"},"Stratholme (Service Gate)",57.2,46.1}
B[#B+1]={"Maleki the Pallid",10438,{18737,"Bone Slicing Hatchet",16691,"Devout Sandals",18735,"Maleki's Footwraps",18734,"Pale Moon Cloak",12833,"Plans: Hammer of the Titans",13524,"Skull of Burning Shadows",13509,"Clutch of Foresight",13525,"Darkbind Fingers",13526,"Flamescarred Girdle",13527,"Lavawalker Greaves",13528,"Twilight Void Bracers"},"Stratholme (Service Gate)",67.5,22.7}
B[#B+1]={"Ramstein the Gorger",10439,{18723,"Animated Chain Necklace",13373,"Band of Flesh",13375,"Crest of Retribution",16737,"Gauntlets of Valor",13515,"Ramstein's Lightning Bolts",13372,"Slavedriver's Cane",13374,"Soulstealer Mantle",15880,"Head of Ramstein the Gorger"},"Stratholme (Service Gate)",45.6,19.9}
B[#B+1]={"Baron Rivendare",10440,{13505,"Runeblade of Baron Rivendare",16678,"Beaststalker's Pants",13368,"Bonescraper",13340,"Cape of the Black Baron",13335,"Deathcharger's Reins",16694,"Devout Skirt",13344,"Dracorian Gauntlets",16699,"Dreadmist Leggings",22410,"Gauntlets of Deftness",22411,"Helm of the Executioner",16668,"Kilt of Elements",16732,"Legplates of Valor",16728,"Lightforge Legplates",16687,"Magister's Leggings",22408,"Ritssyn's Wand of Bad Mojo",13346,"Robes of the Exalted",13349,"Scepter of the Unholy",13345,"Seal of Rivendare",16709,"Shadowcraft Pants",13361,"Skullforge Reaver",22412,"Thuzadin Mantle",22409,"Tunic of the Crescent Moon",16719,"Wildheart Kilt",13251,"Head of Baron Rivendare"},"Stratholme (Service Gate)",38.7,20.1}
B[#B+1]={"Stonespine",10809,{13399,"Gargoyle Shredder Talons",13397,"Stoneskin Gargoyle Cape",13954,"Verdant Footpads"},"Stratholme (Service Gate)",64.9,48.9}
Q[#Q+1]={5263,"Above and Beyond",55,"U","Venture to Stratholme and destroy Baron Rivendare. Take his head and return to Duke Nicholas Zverenhoff. "}
Q[#Q+1]={5125,"Aurius' Reckoning",55,"U",""}
Q[#Q+1]={5243,"Houses of the Holy",55,"U","Travel to Stratholme, in the north. Search the supply crates that litter the city and recover 5 Stratholme Holy Water. Return to Leonid Barthalomew the Revered when you have collected enough of the blessed fluid."}
Q[#Q+1]={5212,"The Flesh Does Not Lie",55,"U","Recover 10 Plagued Flesh Samples from Stratholme and return them to Betina Bigglezink. You suspect that any creature in Stratholme would have said flesh sample."}
Q[#Q+1]={5213,"The Active Agent",55,"U","Travel to Stratholme and search the ziggurats. Find and return new Scourge Data to Betina Bigglezink. "}
Q[#Q+1]={6163,"Ramstein",56,"H","Travel to Stratholme and slay Ramstein the Gorger. Take his head as a souvenir for Nathanos."}
Q[#Q+1]={5463,"Menethil's Gift",57,"U","Travel to Stratholme and find Menethil's Gift. Place the Keepsake of Remembrance upon the unholy ground."}
Q[#Q+1]={8945,"Dead Man's Plea",58,"U","Go into Stratholme and rescue Ysida Harmon from Baron Rivendare."}
end
DJ["sunken-temple"]={name="Sunken Temple",lo=50,hi=60,zone="Swamp of Sorrows",place="",missing=nil,boss={},quests={}}
do local B, Q = DJ["sunken-temple"].boss, DJ["sunken-temple"].quests
B[#B+1]={"Atal'ai Defenders",nil,{10784,"Atal'ai Breastplate",10787,"Atal'ai Gloves",10783,"Atal'ai Spaulders",10786,"Atal'ai Boots",10788,"Atal'ai Girdle",10785,"Atal'ai Leggings"},"Sunken Temple",49.7,45.7}
B[#B+1]={"Atal'alarion",8580,{10798,"Atal'alarion's Tusk Ring",10800,"Darkwater Bracers",10799,"Headspike",22444,"Putrid Vine"},"Sunken Temple",50.1,47.7}
B[#B+1]={"Jammal'an the Prophet",5710,{10808,"Gloves of the Atal'ai Prophet",10807,"Kilt of the Atal'ai Prophet",10806,"Vestments of the Atal'ai Prophet",6212,"Head of Jammal'an"},"Sunken Temple",76,37}
B[#B+1]={"Ogom the Wretched",5711,{10803,"Blade of the Wretched",10805,"Eater of the Dead",10804,"Fist of the Damned"},"Sunken Temple",76.7,36.1}
B[#B+1]={"Avatar of Hakkar",8443,{12462,"Embrace of the Wind Serpent",10846,"Bloodshot Greaves",10843,"Featherskin Cape",10838,"Might of Hakkar",10844,"Spire of Hakkar",10845,"Warrior's Embrace",10842,"Windscale Sarong"},"Sunken Temple",24.3,45.9}
B[#B+1]={"Wardens of the Dream",nil,{12464,"Bloodfire Talons",12466,"Dawnspire Cord",10795,"Drakeclaw Band",12463,"Drakefang Butcher",10796,"Drakestone",10797,"Firebreather",12465,"Nightfall Drape",12243,"Smoldering Claw",20085,"Arcane Shard",20022,"Azure Key",20025,"Blood of Morphaz",20019,"Tooth of Morphaz"},"Sunken Temple",49.9,87}
B[#B+1]={"Shade of Eranikus",5709,{10847,"Dragon's Call",10835,"Crest of Supremacy",10828,"Dire Nail",10829,"Dragon's Eye",10833,"Horns of Eranikus",10836,"Rod of Corrosion",10837,"Tooth of Eranikus",10454,"Essence of Eranikus"},"Sunken Temple",67.1,87.7}
B[#B+1]={"Spawn of Hakkar",5708,{10801,"Slitherscale Boots",10802,"Wingveil Cloak"},"Sunken Temple",64,45.9}
Q[#Q+1]={1445,"The Temple of Atal'Hakkar",38,"H","Collect 20 Fetishes of Hakkar and bring them to Fel'Zerul in Stonard."}
Q[#Q+1]={1446,"Jammal'an the Prophet",38,"U","The Atal'ai Exile in The Hinterlands wants the Head of Jammal'an."}
Q[#Q+1]={3528,"The God Hakkar",40,"U","Bring the Filled Egg of Hakkar to Yeh'kinya in Tanaris."}
Q[#Q+1]={3446,"Into the Depths",46,"U","Find the Altar of Hakkar in the Sunken Temple in Swamp of Sorrows."}
Q[#Q+1]={3447,"Secret of the Circle",46,"U","Travel into the Sunken Temple and discover the secret hidden in the circle of statues."}
Q[#Q+1]={4146,"Zapper Fuel",47,"H","Deliver the Unloaded Zapper and 5 samples of Atal'ai Haze to Larion in Marshal's Refuge."}
Q[#Q+1]={3373,"The Essence of Eranikus",48,"U","Place the Essence of Eranikus in the Essence Font located in this lair in the Sunken Temple."}
Q[#Q+1]={1475,"Into The Temple of Atal'Hakkar",41,"A","Gather 10 Atal'ai Tablets for Brohann Caskbelly in Stormwind."}
Q[#Q+1]={4143,"Haze of Evil",47,"A","Collect 5 samples of Atal'ai Haze, then return to Muigin in Un'Goro Crater."}
end
DJ["the-deadmines"]={name="The Deadmines",lo=17,hi=26,zone="Westfall",place="",missing=nil,boss={},quests={}}
do local B, Q = DJ["the-deadmines"].boss, DJ["the-deadmines"].quests
B[#B+1]={"Rhahk'Zor",644,{273289,"Ogre Loincloth",5187,"Rhahk'Zor's Hammer",872,"Rockslicer"},"The Deadmines",36.5,61.2}
B[#B+1]={"Sneed",643,{273293,"Bandsaw Wristbands",1937,"Buzz Saw",2169,"Buzzer Blade",285292,"Dull Sawblade",5195,"Gold-flecked Gloves",5194,"Taskmaster Axe",210178,"Schematic: Shredder Autosalvage Unit",7365,"Gnoam Sprecklesprocket"},"The Deadmines",50.2,86.8}
B[#B+1]={"Gilnid",1763,{273297,"Goblin Hammer",1156,"Lavishly Jeweled Ring",5199,"Smelting Pants"},"Ironclad Cove",12.5,75.9}
B[#B+1]={"Mr. Smite",646,{284715,"First Mate Band",7230,"Smite's Mighty Hammer",5196,"Smite's Reaver",5192,"Thief's Blade"},"Ironclad Cove",55.2,25.4}
B[#B+1]={"Captain Greenskin",647,{10403,"Blackened Defias Belt",5201,"Emberstone Staff",5200,"Impaling Harpoon"},"Ironclad Cove",60.8,37.5}
B[#B+1]={"Cookie",645,{5198,"Cookie's Stirring Rod",5197,"Cookie's Tenderizer",273298,"Lookie's Spyglass"},"Ironclad Cove",67.6,40.2}
B[#B+1]={"Edwin VanCleef",639,{10399,"Blackened Defias Armor",5193,"Cape of the Brotherhood",5202,"Corsair's Overshirt",5191,"Cruel Barb",2874,"An Unsent Letter",3637,"Head of VanCleef"},"Ironclad Cove",60.8,44.9}
B[#B+1]={"Miner Johnson",3586,{5443,"Gold-plated Buckler",5444,"Miner's Cape"},"The Deadmines",52.7,50.5}
Q[#Q+1]={92753,"Destruction in Deadmines",9,"A","Find the forge hidden in the Deadmines, and plant the Extra-Destructive Explosives nearby. Then, meet up with Alba Fairmoon at the Deadmines exit."}
Q[#Q+1]={214,"Red Silk Bandanas",14,"A","Scout Riell at the Sentinel Hill Tower wants you to bring her 10 Red Silk Bandanas."}
Q[#Q+1]={168,"Collecting Memories",14,"A","Retrieve 4 Miners' Union Cards and return them to Wilder Thistlenettle in Stormwind."}
Q[#Q+1]={166,"The Defias Brotherhood",14,"A","Kill Edwin VanCleef and bring his head to Gryan Stoutmantle."}
Q[#Q+1]={167,"Oh Brother. . .",15,"A","Bring Foreman Thistlenettle's Explorers' League Badge to Wilder Thistlenettle in Stormwind."}
Q[#Q+1]={2040,"Underground Assault",15,"A","Retrieve the Gnoam Sprecklesprocket from the Deadmines and return it to Shoni the Shilent in Stormwind."}
Q[#Q+1]={373,"The Unsent Letter",16,"A","Deliver the Letter to the City Architect to Baros Alexston in Stormwind."}
end
DJ["the-drowned-city"]={name="The Drowned City",lo=35,hi=40,zone="Stranglethorn Vale",place="",missing=nil,boss={},quests={}}
do local B, Q = DJ["the-drowned-city"].boss, DJ["the-drowned-city"].quests
B[#B+1]={"Zul'Alai",258905,{274598,"Bloodslash Axe",274599,"Oathbound Bracers",274600,"Berserker Shackles",271718,"Linken's Boots of Iron"}}
B[#B+1]={"Var'Taka",258924,{274601,"Harpoon of Command",274602,"Brinebelly Leggings",274613,"Priestess Cloak",271718,"Linken's Boots of Iron"}}
B[#B+1]={"Primeval Elemental",263886,{274611,"Robe of the Drowned",274612,"Waterlogged Burial Shroud",274615,"Heart of the Primeval",271718,"Linken's Boots of Iron"}}
B[#B+1]={"Captain Dreadrise",260042,{274603,"Dreadfrost Saber",274604,"Frosty Blunderbuss",274605,"Briny Sash",271718,"Linken's Boots of Iron"}}
B[#B+1]={"Deathless Marrow",260202,{274606,"Bloodspine Staff",274607,"Viscera Spaulders",274614,"Knucklebone Ring",271718,"Linken's Boots of Iron"}}
B[#B+1]={"Min'loth the Serpent",260274,{274608,"Maw of Min'loth",274609,"Serpentbane Crown",274610,"Ritual-Binder's Gloves",271718,"Linken's Boots of Iron"}}
end
DJ["the-stockade"]={name="The Stockade",lo=24,hi=32,zone="Stormwind City",place="",missing=nil,boss={},quests={}}
do local B, Q = DJ["the-stockade"].boss, DJ["the-stockade"].quests
B[#B+1]={"Targorr the Dread",1696,{273805,"Blackrock Harness",273806,"Dark Horde Band",273804,"Executioner Mantle",3630,"Head of Targorr"},"The Stockade",49.9,24.2}
B[#B+1]={"Kam Deepfury",1666,{273808,"Bridgebreaker Bindings",273807,"Demolition Girdle",2280,"Kam's Walking Stick",3640,"Head of Deepfury"},"The Stockade",69.2,30.9}
B[#B+1]={"Hamhock",1717,{273809,"Hamhock's Cleaver",273810,"Ogre Grips",273811,"Repurposed Rack"},"The Stockade",78.2,45.7}
B[#B+1]={"Bazil Thredd",1716,{273829,"Concealed Hand Crossbow",273827,"Debt Collector",273824,"Defias Jailbreakers",273825,"Red Wool Cloak",2926,"Head of Bazil Thredd"},"The Stockade",85.7,51}
B[#B+1]={"Dextren Ward",1663,{273819,"Boneslicer",273817,"Graverobber's Shovel",273820,"Nightskulker Ring",3628,"Hand of Dextren Ward"},"The Stockade",14.6,21.4}
B[#B+1]={"Bruegal Ironknuckle",1720,{2942,"Iron Knuckles",3228,"Jimmied Handcuffs",2941,"Prison Shank"},"The Stockade",38.1,24}
Q[#Q+1]={391,"The Stockade Riots",16,"A","Kill Bazil Thredd and bring his head back to Warden Thelwater at the Stockade."}
Q[#Q+1]={386,"What Comes Around...",22,"A","Bring the head of Targorr the Dread to Guard Berton in Lakeshire."}
Q[#Q+1]={377,"Crime and Punishment",22,"A","Councilman Millstipe of Darkshire wants you to bring him the hand of Dextren Ward."}
Q[#Q+1]={387,"Quell The Uprising",22,"A","Warden Thelwater of Stormwind wants you to kill 10 Defias Prisoners, 8 Defias Convicts, and 8 Defias Insurgents in The Stockade."}
Q[#Q+1]={388,"The Color of Blood",22,"A","Nikova Raskol of Stormwind wants you to collect 10 Red Wool Bandanas."}
Q[#Q+1]={378,"The Fury Runs Deep",22,"A","Motley Garmason wants Kam Deepfury's head brought to him at Dun Modr."}
end
DJ["uldaman"]={name="Uldaman",lo=41,hi=51,zone="Badlands",place="",missing=nil,boss={},quests={}}
do local B, Q = DJ["uldaman"].boss, DJ["uldaman"].quests
B[#B+1]={"Revelosh",6910,{9388,"Revelosh's Armguards",9387,"Revelosh's Boots",9390,"Revelosh's Gloves",9389,"Revelosh's Spaulders",7741,"The Shaft of Tsol"},"Hall of the Keepers",53.4,72.5}
B[#B+1]={"The Lost Dwarves",nil,{9400,"Baelog's Shortbow",9403,"Battered Viking Shield",9394,"Horned Viking Helmet",9401,"Nordic Longshank",9404,"Olaf's All Purpose Shield",9399,"Precision Arrow",9398,"Worn Running Boots",4265,"Heavy Armor Kit",8173,"Thick Armor Kit"},"Hall of the Keepers",58.5,92}
B[#B+1]={"Ironaya",7228,{9409,"Ironaya's Bracers",9408,"Ironshod Bludgeon",9407,"Stoneweaver Leggings"},"Hall of the Keepers",37.3,74}
B[#B+1]={"Obsidian Sentinel",7023,{8053,"Obsidian Power Source"},"Hall of the Keepers",28.9,59.7}
B[#B+1]={"Ancient Stone Keeper",7206,{9410,"Cragfists",9411,"Rockshard Pauldrons"},"Hall of the Keepers",47.5,44.1}
B[#B+1]={"Galgann Firehammer",7291,{11311,"Emberscale Cape",11310,"Flameseer Mantle",9412,"Galgann's Fireblaster",9419,"Galgann's Firehammer"},"Hall of the Keepers",26.8,32.8}
B[#B+1]={"Grimlok",4854,{9416,"Grimlok's Charge",9415,"Grimlok's Tribal Vestments",9414,"Oilskin Leggings",7670,"Shattered Necklace Sapphire"},"Hall of the Keepers",22,25.6}
B[#B+1]={"Archaedas",2748,{11118,"Archaedic Stone",9418,"Stoneslayer",9413,"The Rockpounder",7672,"Shattered Necklace Power Source"},"Khaz'Goroth's Seat",55.3,50.4}
B[#B+1]={"Digmaster Shovelphlange",7057,{9375,"Expert Goldminer's Helmet",9378,"Shovelphlange's Mining Axe",9382,"Tromping Miner's Boots"}}
Q[#Q+1]={2418,"Power Stones",30,"U","Bring 8 Dentrium Power Stones and 8 An'Alleum Power Stones to Rigglefuzz in the Badlands."}
Q[#Q+1]={709,"Solution to Doom",30,"U","Bring the Tablet of Ryun'eh to Theldurin the Lost."}
Q[#Q+1]={2342,"Reclaimed Treasures",33,"H","Get Patrick Garrett's family treasure from their family chest in the South Common Hall of Uldaman, and bring it to him in the Undercity."}
Q[#Q+1]={2202,"Uldaman Reagent Run",36,"H","Bring 12 Magenta Fungus Caps to Jarkal Mossmeld in Kargath."}
Q[#Q+1]={2283,"Necklace Recovery",37,"H","Look for a valuable necklace within the Uldaman dig site and bring it back to Dran Droffers in Orgrimmar. The necklace may be damaged."}
Q[#Q+1]={2284,"Necklace Recovery, Take 2",37,"H","Find a clue as to the gems' whereabouts in the depths of Uldaman."}
Q[#Q+1]={2339,"Find the Gems and Power Source",37,"H","Recover all three gems and a power source for the necklace from Uldaman, and then bring them to Jarkal Mossmeld in Kargath. Jarkal believes a power source might be found on the strongest construct present in Uldaman.  From the journal, you "}
Q[#Q+1]={2278,"The Platinum Discs",40,"U","Speak with stone watcher and learn what ancient lore it keeps. Once you have learned what lore it has to offer, activate the Discs of Norgannon."}
Q[#Q+1]={1360,"Reclaimed Treasures",33,"A","Get Krom Stoutarm's treasured possession from his chest in the North Common Hall of Uldaman, and bring it to him in Ironforge."}
Q[#Q+1]={2398,"The Lost Dwarves",35,"A","Find Baelog in Uldaman."}
Q[#Q+1]={2240,"The Hidden Chamber",35,"A","Read Baelog's Journal, explore the hidden chamber, then report to Prospector Stormpike."}
Q[#Q+1]={1139,"The Lost Tablets of Will",35,"A","Find the Tablet of Will, and return them to Advisor Belgrum in Ironforge."}
Q[#Q+1]={2198,"The Shattered Necklace",37,"A","Search for the original creator of the shattered necklace to learn of its potential value."}
Q[#Q+1]={2200,"Back to Uldaman",37,"A","Search for clues as to the current disposition of Talvash's necklace within Uldaman. The slain paladin he mentioned was the person who had it last."}
Q[#Q+1]={2201,"Find the Gems",37,"A","Find the ruby, sapphire, and topaz that are scattered throughout Uldaman. Once acquired, contact Talvash del Kissel remotely by using the Phial of Scrying he previously gave you.  From the journal, you know... * The ruby has been stashed in"}
Q[#Q+1]={2204,"Restoring the Necklace",37,"A","Obtain a power source from the most powerful construct you can find in Uldaman, and deliver it to Talvash del Kissel in Ironforge."}
Q[#Q+1]={17,"Uldaman Reagent Run",38,"A","Bring 12 Magenta Fungus Caps to Ghak Healtouch in Thelsamar."}
end
DJ["upper-blackrock-spire"]={name="Upper Blackrock Spire",lo=59,hi=60,zone="Burning Steppes",place="Blackrock Mountain",missing=nil,boss={},quests={}}
do local B, Q = DJ["upper-blackrock-spire"].boss, DJ["upper-blackrock-spire"].quests
B[#B+1]={"Pyroguard Emberseer",9816,{12929,"Emberfury Talisman",12926,"Flaming Band",16672,"Gauntlets of Elements",23320,"Tablet of Flame Shock VI",12927,"Truestrike Shoulders",12905,"Wildfire Cape",21988,"Ember of Emberseer",17322,"Eye of the Emberseer"},"Hall of Binding",30.3,27}
B[#B+1]={"Solakar Flamewreath",10264,{12606,"Crystallized Girdle",16695,"Devout Mantle",12589,"Dustfeather Sash",12603,"Nightbrace Tunic",12609,"Polychromatic Visionwrap",18657,"Schematic: Hyper-Radiant Flame Reflector"},"Hall of Binding",38.1,32.4}
B[#B+1]={"Goraluk Anvilcrack",10899,{12728,"Pattern: Invulnerable Mail",18047,"Flame Walkers",13502,"Handcrafted Mastersmith Girdle",13498,"Handcrafted Mastersmith Leggings",18048,"Mastersmith's Hammer",12834,"Plans: Arcanite Champion",12837,"Plans: Masterwork Stormhammer",18779,"Bottom Half of Advanced Armorsmithing: Volume I",12848,"Blood Stained Pike",12847,"Soul Stained Pike"},"Spire Throne",29.3,27.6}
B[#B+1]={"Gyth",10339,{12953,"Dragoneye Coif",22225,"Dragonskin Cowl",12952,"Gyth's Skull",16669,"Pauldrons of Elements",12960,"Tribal War Feathers",13522,"Recipe: Flask of Chromatic Resistance",12871,"Chromatic Carapace"},"Spire Throne",48.6,25.9}
B[#B+1]={"Warchief Rend Blackhand",10429,{12590,"Felstriker",18103,"Band of Rumination",12936,"Battleborn Armbraces",12583,"Blackhand Doomsaw",12588,"Bonespike Shoulder",12940,"Dal'Rend's Sacred Charge",12939,"Dal'Rend's Tribal Guardian",18102,"Dragonrider Boots",12587,"Eye of Rend",22247,"Faith Healer's Boots",18104,"Feralsurge Girdle",16733,"Spaulders of Valor",12935,"Warmaster Legguards",12630,"Head of Rend Blackhand",227911,"Head of Rend Blackhand"},"Spire Throne",48.6,25.9}
B[#B+1]={"The Beast",10430,{12966,"Blackmist Armguards",12963,"Blademaster Leggings",12967,"Bloodmoon Cloak",24101,"Book of Ferocious Bite V",12968,"Frostweaver Cape",22311,"Ironweave Boots",16729,"Lightforge Spaulders",12709,"Pip's Skinner",12969,"Seeping Willow",12965,"Spiritshroud Leggings",12964,"Tristam Legguards",12731,"Pristine Hide of the Beast",19227,"Ace of Beasts"},"Spire Throne",63.7,36.7}
B[#B+1]={"Lord Valthalak",16042,{22336,"Draconian Aegis of the Legion",22343,"Handguards of Savagery",22302,"Ironweave Cowl",22342,"Leggings of Torment",22335,"Lord Valthalak's Staff of Command",22340,"Pendant of Celerity",22339,"Rune Band of Wizardry",22337,"Shroud of Domination"},"Spire Throne",61.8,47.1}
B[#B+1]={"General Drakkisath",10363,{12592,"Blackblade of Shahram",16674,"Beaststalker's Tunic",16730,"Breastplate of Valor",13142,"Brigam Girdle",16690,"Devout Robe",12602,"Draconian Deflector",22268,"Draconic Infused Emblem",16700,"Dreadmist Robe",16726,"Lightforge Breastplate",16688,"Magister's Robes",13098,"Painweaver Band",15730,"Pattern: Red Dragonscale Breastplate",22269,"Shadow Prowler's Cloak",16721,"Shadowcraft Tunic",22267,"Spellweaver's Turban",22253,"Tome of the Lost",13141,"Tooth of Gnarr",16666,"Vest of Elements",16706,"Wildheart Vest",13519,"Recipe: Flask of the Titans",16663,"Blood of the Black Dragon Champion"},"Spire Throne",33.4,45.3}
B[#B+1]={"Jed Runewatcher",10509,{12930,"Briarwood Reed",12605,"Serpentine Skuller",12604,"Starfire Tiara"},"Spire Throne",30.3,27}
Q[#Q+1]={7761,"Blackhand's Command",55,"U","That is one stupid orc. It would appear as if you need to find this brand and gain the Mark of Drakkisath in order to access the Orb of Command.  The letter indicates that General Drakkisath guards the brand. Perhaps you should investigate."}
Q[#Q+1]={4974,"For The Horde!",55,"H","Travel to Blackrock Spire and slay Warchief Rend Blackhand. Take his head and return to Orgrimmar."}
Q[#Q+1]={6569,"Oculus Illusions",55,"H","Travel to Blackrock Spire and collect 20 Black Dragonspawn Eyes. Return to Myranda the Hag when the task is complete."}
Q[#Q+1]={6602,"Blood of the Black Dragon Champion",55,"H","Travel to Blackrock Spire and slay General Drakkisath. Gather his blood and return it to Rexxar."}
Q[#Q+1]={5047,"Pip Quickwit, At Your Service!",55,"U","Talk to Malyfous Darkhammer in Everlook."}
Q[#Q+1]={6821,"Eye of the Emberseer",56,"U","Bring the Eye of the Emberseer to Duke Hydraxis in Azshara."}
Q[#Q+1]={4735,"Egg Collection",57,"U","Bring 8 Collected Dragon Eggs and the Collectronic Module to Tinkee Steamboil at Flame Crest in the Burning Steppes."}
Q[#Q+1]={4768,"The Darkstone Tablet",57,"H","Bring the Darkstone Tablet to Shadow Mage Vivian Lagrave in Kargath."}
Q[#Q+1]={5160,"The Matron Protectorate",57,"U","Travel to Winterspring and find Haleh. Give her Awbee's scale."}
Q[#Q+1]={6502,"Drakefire Amulet",50,"A","You must retrieve the Blood of the Black Dragon Champion from General Drakkisath. Drakkisath can be found in his throne room behind the Halls of Ascension in Blackrock Spire."}
Q[#Q+1]={5102,"General Drakkisath's Demise",55,"A","Travel to Blackrock Spire and destroy General Drakkisath. Return to Marshal Maxwell when the job is done. "}
Q[#Q+1]={4764,"Doomrigger's Clasp",57,"A","Bring Doomrigger's Clasp to Mayara Brightwing in the Burning Steppes."}
end
DJ["wailing-caverns"]={name="Wailing Caverns",lo=15,hi=24,zone="The Barrens",place="",missing=nil,boss={},quests={}}
do local B, Q = DJ["wailing-caverns"].boss, DJ["wailing-caverns"].quests
B[#B+1]={"Lady Anacondra",3671,{10412,"Belt of the Fang",5404,"Serpent's Shoulders",273088,"Snake Eye Kaleidoscope",6446,"Snakeskin Bag",9739,"Gem of Anacondra"},"Wailing Caverns",30.6,43}
B[#B+1]={"Lord Cobrahn",3669,{6460,"Cobrahn's Grasp",10410,"Leggings of the Fang",6465,"Robe of the Moccasin",9738,"Gem of Cobrahn"},"Wailing Caverns",16.7,56.8}
B[#B+1]={"Kresh",3653,{273084,"Cloak of Hermitic Bliss",13245,"Kresh's Back",6447,"Worn Turtle Shell Shield"},"Wailing Caverns",25.8,44.6}
B[#B+1]={"Lord Pythas",3670,{6473,"Armor of the Fang",273089,"Slither Cord",6472,"Stinging Viper",9740,"Gem of Pythas"},"Wailing Caverns",85.6,28.4}
B[#B+1]={"Skum",3674,{6449,"Glowing Lizardscale Cloak",273137,"Skum's Bucket",6448,"Tail Spike"},"Wailing Caverns",93.1,79.7}
B[#B+1]={"Lord Serpentis",3673,{10411,"Footpads of the Fang",6459,"Savage Trodders",5970,"Serpent Gloves",6469,"Venomstrike",9741,"Gem of Serpentis"},"Wailing Caverns",61.6,53.9}
B[#B+1]={"Verdan the Everliving",5775,{6631,"Living Root",6630,"Seedcloud Buckler",6629,"Sporid Cape"},"Wailing Caverns",55.5,46.5}
B[#B+1]={"Mutanus the Devourer",3654,{6463,"Deep Fathom Ring",6627,"Mutant Scale Breastplate",6461,"Slime-encrusted Pads",10441,"Glowing Shard"},"Wailing Caverns",34.6,13.7}
B[#B+1]={"Deviate Faerie Dragon",5912,{6632,"Feyscale Cloak",5243,"Firebelcher"},"Wailing Caverns",65.1,33.7}
Q[#Q+1]={914,"Leaders of the Fang",11,"H","Bring the Gems of Cobrahn, Anacondra, Pythas and Serpentis to Nara Wildmane in Thunder Bluff."}
Q[#Q+1]={1486,"Deviate Hides",13,"U","Nalpak in the Wailing Caverns wants 20 Deviate Hides."}
Q[#Q+1]={1491,"Smart Drinks",13,"U","Bring 6 portions of Wailing Essence to Mebok Mizzyrix in Ratchet."}
Q[#Q+1]={962,"Serpentbloom",14,"H","Apothecary Zamah in Thunder Bluff wants you to collect 10 Serpentbloom."}
Q[#Q+1]={959,"Trouble at the Docks",14,"U","Crane Operator Bigglefuzz in Ratchet wants you to retrieve the bottle of 99-Year-Old Port from Mad Magglish who is hiding in the Wailing Caverns."}
Q[#Q+1]={1487,"Deviate Eradication",15,"U","Ebru in the Wailing Caverns wants you to kill 7 Deviate Ravagers, 7 Deviate Vipers, 7 Deviate Shamblers and 7 Deviate Dreadfangs."}
Q[#Q+1]={6981,"The Glowing Shard",15,"U","Travel to Ratchet to find someone that can tell you more about the glowing shard.  Then, deliver the shard as you are directed."}
end
DJ["zulfarrak"]={name="Zul'Farrak",lo=44,hi=54,zone="Tanaris",place="",missing=nil,boss={},quests={}}
do local B, Q = DJ["zulfarrak"].boss, DJ["zulfarrak"].quests
B[#B+1]={"Antu'sul",8127,{9641,"Lifeblood Amulet",9379,"Sang'thraze the Deflector",9639,"The Hand of Antu'sul",9640,"Vice Grips"},"Zul'Farrak",64.6,27.7}
B[#B+1]={"Theka the Martyr",7272,{10660,"First Mosh'aru Tablet"},"Zul'Farrak",53.1,26.2}
B[#B+1]={"Witch Doctor Zum'rah",7271,{18083,"Jumanza Grips",18082,"Zum'rah's Vexing Cane"},"Zul'Farrak",44.3,17.6}
B[#B+1]={"Nekrum Gutchewer",7796,{9471,"Nekrum's Medallion"},"Zul'Farrak",29.6,17.4}
B[#B+1]={"Shadowpriest Sezz'ziz",7275,{9470,"Bad Mojo Mask",9475,"Diabolic Skiver",9474,"Jinxed Hoodoo Kilt",9473,"Jinxed Hoodoo Skin"},"Zul'Farrak",29.6,17.4}
B[#B+1]={"Hydromancer Velratha",7795,{10661,"Second Mosh'aru Tablet",9234,"Tiara of the Deep"},"Zul'Farrak",32.9,38.1}
B[#B+1]={"Gahz'rilla",7273,{9469,"Gahz'rilla Scale Armor",9467,"Gahz'rilla Fang",8707,"Gahz'rilla's Electrified Scale"},"Zul'Farrak",28.1,38.3}
B[#B+1]={"Chief Ukorz Sandscalp",7267,{9476,"Big Bad Pauldrons",9479,"Embrace of the Lycan",11086,"Jang'thraze the Protector",9478,"Ripsaw",9477,"The Chief's Enforcer"},"Zul'Farrak",42.2,33}
B[#B+1]={"Sandarr Dunereaver",10080,{9512,"Blackmetal Cape",9511,"Bloodletter Scalpel",6440,"Brainlash",9480,"Eyegouger",9483,"Flaming Incinerator",5616,"Gutwrencher",862,"Runed Ring",9484,"Spellshock Leggings",9481,"The Minotaur",2040,"Troll Protector",9482,"Witch Doctor's Cane",9523,"Troll Temper"},"Zul'Farrak",46.3,57.8}
B[#B+1]={"Zerillis",10082,{12470,"Sandstalker Ankleguards"},"Zul'Farrak",53.8,37.3}
B[#B+1]={"Dustwraith",10081,{12471,"Desertwalker Cane"},"Zul'Farrak",31.7,46}
Q[#Q+1]={2865,"Scarab Shells",40,"U","Bring 5 Uncracked Scarab Shells to Tran'rek in Gadgetzan."}
Q[#Q+1]={2936,"The Spider God",40,"H","Read from the Tablet of Theka to learn the name of the Witherbark spider god, then return to Master Gadrin."}
Q[#Q+1]={3042,"Troll Temper",40,"U","Bring 20 Vials of Troll Temper to Trenton Lighthammer in Gadgetzan."}
Q[#Q+1]={2846,"Tiara of the Deep",40,"U","Bring the Tiara of the Deep to Tabetha in Dustwallow Marsh."}
Q[#Q+1]={2768,"Divino-matic Rod",40,"U","Bring the Divino-matic Rod to Chief Engineer Bilgewhizzle in Gadgetzan."}
Q[#Q+1]={3527,"The Prophecy of Mosh'aru",40,"U","Bring the First and Second Mosh'aru Tablets to Yeh'kinya in Tanaris."}
Q[#Q+1]={2770,"Gahz'rilla",40,"U","Bring Gahz'rilla's Electrified Scale to Wizzle Brassbolts in the Shimmering Flats."}
Q[#Q+1]={2991,"Nekrum's Medallion",40,"A","Bring Nekrum's Medallion to Thadius Grimshade in the Blasted Lands."}
end
ns.Mark("Data/DJ")
AzerothMentor5NS.disk = "5.0.835"      -- the version of these files (Core/Lazy.lua: Disk)

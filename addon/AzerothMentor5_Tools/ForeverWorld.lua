-- Camping Tier 2 and 3 objects for WoW Forever (generated from the AM Forever WorldData handoff, request 5).
-- Facts only: client-derived reference build 70862 (not matched to 70840), official hotfix text where noted. Nothing here is checked in game.
-- Row = { name, tier, profession, function, benefit, replaces (Tier 1 piece it builds on), learnSkill, useSkill, hotfixUse }
local ns = AzerothMentor5NS
ns.Data = ns.Data or {}
local W = {}
ns.Data.FOREVERWORLD = W
W.camp = {
  {"Fermenter",2,"Alchemy","Tool for certain reagents","10–29 mana every 5 seconds, level-scaled","Mana Well",140,140,nil},
  {"Anvil",2,"Blacksmithing","Anvil crafting tool","6–34 Strength, level-scaled","Sharpening Wheel",140,140,nil},
  {"Cookie's Feast",2,"Cooking","Stamina-boosting food; exact amount not established","","",140,140,nil},
  {"Journeyman Campfire Kit",2,"Cooking","Cooking fire with up to 5 additional camp features","","",90,140,nil},
  {"Arcane Salvager",2,"Enchanting","More efficient disenchanting","28–308 armor; up to 13 all stats and 22 all resistances, level-scaled","Enchanted Lute",140,140,nil},
  {"Repair Bot",2,"Engineering","Buy reagents and repair gear","","Reagent Bot service",140,140,nil},
  {"Toxin Study",2,"First Aid","Provides healing potions and anti-venom","3–56 Stamina, level-scaled","First Aid Kit",140,140,nil},
  {"Fishing Rack",2,"Fishing","Allows uncommon fish catches for one hour and provides Fishing Skill lures","8% increased stats","Fish Bowl",140,140,nil},
  {"Greenhouse",2,"Herbalism","Grows herbs over time from planted seeds","2–25 Intellect, level-scaled","Incense Candle",140,140,nil},
  {"Tanning Rack",2,"Leatherworking","Tool for certain Leatherworking reagents","Raises rested XP to 5% of one level; no effect above this cap","Camp Tent",140,140,125},
  {"Rock Garden",2,"Mining","Spawns a common mining node over time","12–90 melee Attack Power, level-scaled","Lodestone",140,140,nil},
  {"Field Guide",2,"Skinning","Read to gain Track Beasts","2% increased critical strike chance with spells and attacks","Camp Chair",140,140,nil},
  {"Spinning Wheel",2,"Tailoring","Tool for certain Tailoring reagents","14–32 Spirit, level-scaled; own faction benefit","Faction Banner",140,140,nil},
  {"Alchemy Laboratory",3,"Alchemy","Tool for recipes requiring an Alchemy Laboratory","10–29 mana every 5 seconds, level-scaled","Mana Well",300,300,nil},
  {"Master Forge",3,"Blacksmithing","Tool for recipes requiring a Master Forge","6–34 Strength, level-scaled","Sharpening Wheel",300,300,nil},
  {"Expert Campfire Kit",3,"Cooking","Cooking fire with up to 10 additional camp features","","",200,220,nil},
  {"Iron Oven",3,"Cooking","Tool required by advanced Cooking recipes","","",300,300,nil},
  {"Arcane Forge",3,"Enchanting","Tool for recipes requiring an Arcane Forge","28–308 armor; up to 13 all stats and 22 all resistances, level-scaled","Enchanted Lute",300,300,nil},
  {"Anarchist's Workbench",3,"Engineering","Tool for recipes requiring an Anarchist's Workbench","","",300,300,nil},
  {"Plague Doctor's Laboratory",3,"First Aid","Provides healing potions and poultices","3–56 Stamina, level-scaled","First Aid Kit",300,300,nil},
  {"Fishing Hut",3,"Fishing","Allows rare fish catches for one hour and provides Fishing Skill lures","8% increased stats","Fish Bowl",300,300,nil},
  {"Seed Hybridizer",3,"Herbalism","Multiplies seeds or combines them into rarer tiers","2–25 Intellect, level-scaled","Incense Candle",300,300,nil},
  {"Sewing Machine",3,"Leatherworking","Tool for recipes requiring a Sewing Machine","Raises rested XP to 5% of one level; no effect above this cap","Camp Tent",300,300,nil},
  {"Molten Foundry",3,"Mining","Tool for recipes requiring a Molten Foundry","12–90 melee Attack Power, level-scaled","Lodestone",300,300,nil},
  {"Trapper's Workbench",3,"Skinning","Contains one trap; trap identity not established","2% increased critical strike chance with spells and attacks","Camp Chair",300,300,nil},
  {"Loom",3,"Tailoring","Tool required by advanced Tailoring recipes","14–32 Spirit, level-scaled; own faction benefit","Faction Banner",300,300,nil},
}
-- Spelunker (Legacy dungeon challenges): achievement IDs by tier and variant, then exact criterion descriptions in client order.
W.spelunker = {
  { tier="Novice", ids={62031,64016}, list={
    {"Ragefire Chasm or Hall of Thanes",{"ragefire-chasm","hall-of-thanes"}},
    {"Ruins of Lordaeron",{"ruins-of-lordaeron"}},
    {"Wailing Caverns",{"wailing-caverns"}},
    {"The Deadmines",{"the-deadmines"}},
    {"Shadowfang Keep",{"shadowfang-keep"}},
    {"Excavation Site: Wetlands",{"excavation-site-wetlands"}},
  } },
  { tier="Experienced", ids={62032,64017}, list={
    {"City of Dalaran",{"city-of-dalaran"}},
    {"Blackfathom Deeps",{"blackfathom-deeps"}},
    {"Gnomeregan",{"gnomeregan"}},
    {"The Drowned City",{"the-drowned-city"}},
    {"Scarlet Monastery: Graveyard",{"scarlet-monastery-graveyard"}},
    {"Scarlet Monastery: Library",{"scarlet-monastery-library"}},
    {"Scarlet Monastery: Armory",{"scarlet-monastery-armory"}},
    {"Scarlet Monastery: Cathedral",{"scarlet-monastery-cathedral"}},
    {"Razorfen Kraul",{"razorfen-kraul"}},
    {"Krol'dok Stronghold",{"kroldok-stronghold"}},
  } },
  { tier="Master", ids={62033,64018}, list={
    {"Razorfen Downs",{"razorfen-downs"}},
    {"Uldaman",{"uldaman"}},
    {"Zul'Farrak",{"zulfarrak"}},
    {"Maraudon",{"maraudon"}},
    {"Alcaz Prison",{"alcaz-prison"}},
    {"The Temple of Atal'Hakkar",{"sunken-temple"}},
    {"Blackrock Depths",{"blackrock-depths"}},
    {"Blackmaw Hold",{"blackmaw-hold"}},
    {"Lower Blackrock Spire",{"lower-blackrock-spire"}},
    {"Upper Blackrock Spire",{"upper-blackrock-spire"}},
    {"Scholomance",{"scholomance"}},
    {"Stratholme: Live",{"stratholme-main-gate"}},
    {"Stratholme: Dead",{"stratholme-service-gate"}},
    {"Dire Maul: East",{"dire-maul-east"}},
    {"Dire Maul: North",{"dire-maul-north"}},
    {"Dire Maul: West",{"dire-maul-west"}},
    {"The Shaper's Terrace",{"shapers-terrace"}},
  } },
}

-- Criterion IDs from the audit of build 70862 (CriteriaID, not tree-node ID). Used to match progress without relying on English text.
W.spelunkerCrit = {
  [62031] = {[19213]="Ragefire Chasm or Hall of Thanes", [116049]="Ruins of Lordaeron", [18524]="Wailing Caverns", [3262]="The Deadmines", [3263]="Shadowfang Keep", [116054]="Excavation Site: Wetlands"},
  [62032] = {[116050]="City of Dalaran", [18526]="Blackfathom Deeps", [18529]="Gnomeregan", [116053]="The Drowned City", [116058]="Scarlet Monastery: Graveyard", [116059]="Scarlet Monastery: Library", [116060]="Scarlet Monastery: Armory", [3264]="Scarlet Monastery: Cathedral", [18528]="Razorfen Kraul", [116052]="Krol'dok Stronghold"},
  [62033] = {[18530]="Razorfen Downs", [18531]="Uldaman", [3265]="Zul'Farrak", [18532]="Maraudon", [116057]="Alcaz Prison", [18533]="The Temple of Atal'Hakkar", [3266]="Blackrock Depths", [116055]="Blackmaw Hold", [18534]="Lower Blackrock Spire", [3268]="Upper Blackrock Spire", [19263]="Scholomance", [550]="Stratholme: Live", [18471]="Stratholme: Dead", [545]="Dire Maul: East", [18535]="Dire Maul: North", [546]="Dire Maul: West", [116056]="The Shaper's Terrace"},
  [64016] = {[117733]="Ragefire Chasm or Hall of Thanes", [117729]="Ruins of Lordaeron", [117732]="Wailing Caverns", [117731]="The Deadmines", [117734]="Shadowfang Keep", [117730]="Excavation Site: Wetlands"},
  [64017] = {[117735]="City of Dalaran", [117737]="Blackfathom Deeps", [117738]="Gnomeregan", [117736]="The Drowned City", [117740]="Scarlet Monastery: Graveyard", [117741]="Scarlet Monastery: Library", [117742]="Scarlet Monastery: Armory", [117743]="Scarlet Monastery: Cathedral", [117739]="Razorfen Kraul", [117744]="Krol'dok Stronghold"},
  [64018] = {[117745]="Razorfen Downs", [117746]="Uldaman", [117747]="Zul'Farrak", [117748]="Maraudon", [117749]="Alcaz Prison", [117750]="The Temple of Atal'Hakkar", [117751]="Blackrock Depths", [117761]="Blackmaw Hold", [117752]="Lower Blackrock Spire", [117753]="Upper Blackrock Spire", [117754]="Scholomance", [117755]="Stratholme: Live", [117756]="Stratholme: Dead", [117757]="Dire Maul: East", [117758]="Dire Maul: North", [117759]="Dire Maul: West", [117760]="The Shaper's Terrace"},
}

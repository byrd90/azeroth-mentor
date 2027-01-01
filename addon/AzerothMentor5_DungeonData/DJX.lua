-- Dungeon journal data: boss levels, loot and quests per dungeon. Only entries we have seen in game are listed;
-- the Journal page shows "coming soon" for the rest. Add more by copying the Hall of Thanes shape.
-- loot item: { name, slot text, id = itemID (optional), q = quality 2 green / 3 blue / 4 epic }
-- quest: { title, level, side = "Both"/"Alliance"/"Horde", objective, start, turnin, choose = { names }, xp }
local ns = AzerothMentor5NS
ns.Data = ns.Data or {}
local D = ns.Data
D.JOURNAL = D.JOURNAL or {}
D.JOURNAL["Hall of Thanes"] = {
  bosses = {
    ["Faldrim Anvilmar"] = { level = 16 }, ["Magmatus"] = { level = 16 }, ["Plunder"] = { level = 16 }, ["Durgen Dirgehammer"] = { level = 16 },
  },
  -- quest sources: in-game journal screenshots, gamer-guides.com and wowtbc.gg (levels are "available from")
  quests = {
    { "An Ancient Grudge", 10, "Both", objective = "Put the spirit of Faldrim Anvilmar to rest (kill Faldrim Anvilmar, the first boss).", start = "Ghostly Attendant, inside Hall of Thanes, after the first room", turnin = "Ghostly Attendant, inside the dungeon", choose = { { "Catacomb Cloak", "Back, Cloth" }, { "Deepgrave Trousers", "Legs, Leather" } }, xp = 2300 },
    { "Important Heirlooms", 10, "Both", objective = "Loot 8 Dwarven Heirlooms from urns and chests inside the dungeon.", start = "Thom Filch, by the bridge outside the dungeon entrance", turnin = "Thom Filch", choose = { { "Dwarven Tome", "Off Hand" }, { "Tomb Robber's Gloves", "Hands, Cloth" } }, money = "7s", rep = "+100 Gadgetzan" },
    { "The Restless Dead", 10, "Alliance", objective = "Kill 15 Enraged Apparitions and 10 Tormented Souls.", start = "Afadra Dunwall, Ironforge (up the stairs past the corridor under the High Seat)", turnin = "Afadra Dunwall", choose = { { "Dusty Belt", "Waist, Leather" }, { "Cryptwalker Bracers", "Wrist, Mail" } }, money = "7s", rep = "+100 Ironforge" },
    { "Old Ironforge Incursion", 9, "Alliance", objective = "Loot Durgen Dirgehammer's Head and give it to Magni.", start = "Earthseer Farsen, on the hill above Gol'Bolar Quarry in Dun Morogh (last step of a four-quest chain; bring him the Dark Iron Map first)", turnin = "King Magni Bronzebeard", choose = { { "Calibrated Blunderbuss", "Ranged, Gun" }, { "Ironforge Greathammer", "Two-Hand, Mace" }, { "Deepblaze", "Ranged, Wand" } }, money = "8s", rep = "+100 Ironforge, +100 Gnomeregan Exiles" },
    { "The Treaty of Understanding", 9, "Alliance", objective = "Take the Treaty of Understanding to Magni.", start = "A stone tablet behind the vault door on the right side of the final room (accept and turn in)", turnin = "King Magni Bronzebeard", money = "16s", rep = "+100 Ironforge, +100 Gnomeregan Exiles" },
  },
}

-- Ruins of Lordaeron, Excavation Site: Wetlands, City of Dalaran quests (gamer-guides.com and warcrafttavern.com, Nov 2026).
-- Rewards and levels the sources did not list are left out rather than guessed.
D.JOURNAL["Ruins of Lordaeron"] = {
  bosses = {},
  quests = {
    { "The Wrath of Rath'mael", 15, "Horde", objective = "Kill Rath'mael, the last boss.", start = "Deathguard Kristof, camp southeast of Brill (65.2, 60.1)", turnin = "Deathguard Kristof", choose = { { "Forsaken Greataxe", "Two-Hand, Axe" }, { "Gnarled Necromancer's Staff", "Two-Hand, Staff" } }, rep = "+150 Undercity" },
    { "Light's Justice", 15, "Horde", objective = "Collect 25 Intact Limbs.", start = "Morbin Lightbane, Royal Quarter, Undercity (58.3, 89.7)", turnin = "Morbin Lightbane", choose = { { "The Stitcher", "Main Hand, Mace" }, { "Spare Part Bindings", "Wrist, Leather" } }, money = "45s", rep = "+150 Undercity" },
    { "The New Plague", 15, "Horde", objective = "Loot the Highly Toxic Strain from Witherfang.", start = "Theodore Griffs, Apothecarium, Undercity (46.5, 71.6)", turnin = "Theodore Griffs", choose = { { "Plaguefang", "One-Hand, Sword" }, { "Blight Gloves", "Hands, Cloth" } } },
    { "A Frightened Request", 15, "Horde", objective = "Find out what happened to Edward Heartweaver.", start = "Tabitha Heartweaver, the Sepulcher, Silverpine Forest (44.5, 43.0)", turnin = "Tabitha Heartweaver", choose = { { "Edward's Knife", "One-Hand, Dagger" }, { "Tabitha's Cuffs", "Wrist, Cloth" } }, rep = "+150 Undercity" },
    { "Unending Torment", 15, "Horde", objective = "Kill the abomination boss (The Baron), take the Abominable Head it drops back to Undercity. A five part chain.", start = "The Abominable Head, dropped by The Baron", turnin = "Master Apothecary Faranell, Undercity (48.4, 69.4)", choose = { { "Monstrous Cleaver", "Two-Hand, Sword" }, { "Grave Shroud", "Back, Cloth" }, { "Slain Baron's Signet", "Finger" } } },
    { "Crest of Lordaeron", 15, "Horde", objective = "Hand in the Crest of Lordaeron found in the dungeon.", start = "Crest of Lordaeron item inside the dungeon", turnin = "Oran Snakewrithe, Undercity (73.6, 32.6)", xp = 2600 },
    { "Abominable Creatures", 15, "Alliance", objective = "Bring the Head of the Baron to Captain Truman.", start = "Captain Truman, inside the dungeon", turnin = "Captain Truman", choose = { { "Monstrous Cleaver", "Two-Hand, Sword" }, { "Grave Shroud", "Back, Cloth" }, { "Slain Baron's Signet", "Finger" } } },
    { "Bloodied Insignia", 15, "Alliance", objective = "Collect 10 Bloodied Insignia.", start = "Captain Truman, inside the dungeon", turnin = "General Marcus Jonathan, Trade District, Stormwind (64.6, 75.8)", choose = { { "Duty Bound Leggings", "Legs, Leather" }, { "Remembrance Armor", "Chest, Mail" } }, money = "45s" },
    { "Remember That I Love You", 15, "Alliance", objective = "Part 1: hand in the Blood-Stained Letter. Part 2: talk to Avette Fellwood in Duskwood (73, 44.4).", start = "Blood-Stained Letter beside Edward Heartweaver's body, near Rath'mael", turnin = "Orphan Matron Nightingale, Cathedral Square, Stormwind (47.0, 38.0)", choose = { { "Tarnished Locket", "Neck" } } },
    { "Crest of Lordaeron", 15, "Alliance", objective = "Hand in the Crest of Lordaeron found in the dungeon.", start = "Crest of Lordaeron item inside the dungeon", turnin = "Lady Dena Kennedy, Royal Gallery, Stormwind Keep (63.8, 6.4)" },
  },
}
D.JOURNAL["Excavation Site: Wetlands"] = {
  bosses = {},
  quests = {
    { "Songblade Search", 24, "Alliance", objective = "Find Daewyn's body in the dungeon and interact with it (starts Fallen in the Fen).", start = "Dorin Songblade, Lakeshire, Redridge (25.6, 46.6)", turnin = "Dorin Songblade" },
    { "Lost in the Thicket Things", 24, "Alliance", objective = "Find Ardin in the dungeon, near the Site of the Guardian.", start = "Caitlin Grassman, Menethil Harbor (11.9, 58.8)", turnin = "Ardin, inside the dungeon" },
    { "Highland Hides", 24, "Alliance", objective = "Collect 4 Thicket Raptor Hides from raptors in Stalker's Thicket. Needs Young Crocolisk Skins first. Players reported it as bugged before launch.", start = "James Halloran, Menethil Harbor (8.6, 55.7)", turnin = "James Halloran" },
    { "Horrors in the Highland", 24, "Alliance", objective = "Kill the Highland Horror (third boss) and bring back a Horrible Rootcore. First do Tramping Paws, Fire Taboo and Blisters on the Land.", start = "Rethiel the Greenwarden, Wetlands (56.3, 40.3)", turnin = "Rethiel the Greenwarden" },
    { "Lost Relic Carry", 24, "Alliance", objective = "Take the Titan Relic from the Relic Guardian to Prospector Whelgar. Follow-up: Prehistoric Prism to High Explorer Magellas, Ironforge (69.4, 19.1).", start = "Titan Relic, dropped by the Relic Guardian (last boss)", turnin = "Prospector Whelgar, Wetlands (38.8, 52.3)" },
    { "Changing Tastes", 24, "Horde", objective = "Collect 4 Thicket Raptor Meat from Thicket Hunters, Lurkers or Stalkers.", start = "Borstan the Meat Vendor, The Drag, Orgrimmar (57.3, 53.3)", turnin = "Borstan the Meat Vendor" },
    { "Open the Maw", 24, "Horde", objective = "Slay 2 Dragonmaw Saboteurs and 4 Dragonmaw Warders and loot a Dragonmaw Dispatch. Needs Dragonmaw Rumors from Zaruk first.", start = "Deathstalker Agent, Wetlands (51.4, 59.2)", turnin = "Deathstalker Agent" },
    { "Elder Knowledge", 24, "Horde", objective = "Take the Titan Relic from the Relic Guardian to Bashana Runetotem. Follow-up: Earthen Echo to Muln Earthfury, Mulgore (33.4, 22.5).", start = "Titan Relic, dropped by the Relic Guardian (last boss)", turnin = "Bashana Runetotem, Thunder Bluff (70.8, 33.7)" },
  },
}
D.JOURNAL["City of Dalaran"] = {
  bosses = {},
  quests = {
    { "Prison Break In", 30, "Horde", objective = "Collect 4 Bloodstone pieces (Wedge, Marble, Shard, Oval) from mobs in Lordamere Internment Camp.", start = "Magus Wordeen Voidglare, Tarren Mill (61.5, 20.9)", turnin = "Magus Wordeen Voidglare" },
    { "Key to the City", 30, "Horde", objective = "Get a Grimy Key from a Warden's Footlocker in Kegan Darkmar's house (Warden Belamoore guards it). This gives the Dalaran Sewers Key.", start = "Magus Wordeen Voidglare, Tarren Mill (61.5, 20.9)", turnin = "Magus Wordeen Voidglare" },
    { "Dalaran Patrols", 30, "Horde", objective = "Slay 6 Dalaran Summoners and 8 Elemental Slaves.", start = "Magus Wordeen Voidglare, Old Dalaran Ruins (26.0, 61.8)", turnin = "Magus Wordeen Voidglare" },
    { "Blood in the Streets", 30, "Horde", objective = "Interact with the Image of Archmage Modera outside the Dalaran sewer entrance (68.5, 45.1).", start = "Magus Wordeen Voidglare", turnin = "Image of Archmage Modera" },
    { "Source of Power", 30, "Horde", objective = "Collect 6 Cracked Sentry Cores from Fragmented Sentry golems in the dungeon.", start = "Doctor Martin Felben, Apothecarium, Undercity (46.4, 74.3)", turnin = "Doctor Martin Felben" },
    { "The Grave Knight", 30, "Horde", objective = "Defeat Atrexis the Grave Knight, the first boss in the sewers.", start = "Melisara, Tarren Mill (62.6, 20.6)", turnin = "Melisara" },
    { "Opportunistic Education", 30, "Horde", objective = "Bring back \"The Founding of Dalaran\" tome from the Atrium of Fortune.", start = "Rexxie Copperclutch, inside the dungeon right after the entrance", turnin = "Rexxie Copperclutch" },
    { "Heart of Disruption", 30, "Horde", objective = "Collect an Arcane Mote from the Shade of the Archmage. Follow-up: Shrewd Negotiations, deliver it to Archmage Modera outside Dalaran.", start = "Image of Archmage Modera (68.5, 45.1), after Blood in the Streets", turnin = "Magus Wordeen Voidglare, Tarren Mill (61.5, 20.9)" },
    { "Power Overwhelming", 30, "Alliance", objective = "Defeat the Arcanic Enigma in northeastern Dalaran.", start = "High Sorcerer Andromath, Stormwind (48.9, 87.7)", turnin = "High Sorcerer Andromath" },
    { "A Green Sample", 30, "Alliance", objective = "Collect a Fel Infused Blossom from the fel plant in Runeweaver Square.", start = "Shylamiir, The Park, Stormwind (31.4, 63.0)", turnin = "Shylamiir" },
    { "Starving Arcane", 30, "Alliance", objective = "Slay 8 Seeking Remnants, 8 Saturated Remnants and 8 Mana Echoes. Needs An Alarming Request (Emissary Jaques, Southshore, 48.3, 60.1) first.", start = "Image of Archmage Modera (68.5, 45.1)", turnin = "Image of Archmage Modera" },
    { "Heart of Disruption", 30, "Alliance", objective = "Collect an Arcane Mote from the Shade of the Archmage. Follow-up: Friend of the Kirin Tor, deliver it to Archmage Celindra, Violet Citadel (14.2, 60.1).", start = "Image of Archmage Modera (68.5, 45.1)", turnin = "Image of Archmage Modera" },
  },
}
-- how-to-fight notes and the dungeon facts the entry card shows: written from player guides (mobalytics, wowhandbook, outputlag), not from Blizzard; check in game
D.JOURNAL["Excavation Site: Wetlands"] = {
  info = {
    { "level", "Levels 24 to 29, 5 players. Bosses are level 28 to 31." },
    { "where", "Entrance in the Wetlands at 47.9, 56.5, above Whelgar's Excavation. Nearest flight path: Menethil Harbor." },
    { "watch", "Lost Marsh: crocolisks pull together. Pull packs back onto dry ledges." },
    { "watch", "Stalker's Thicket: raptors hide stealthed in the tall grass. Stay close to the tank." },
    { "watch", "Lost Dig Site: kill or interrupt the Thaumaturgists first, and step out of the Saboteurs' bombs." },
    { "watch", "Spiders and Lurkers stack poison and disease. Cleanse as you go." },
  },
  bosses = {
    ["Saltspine"] = { level = 28, tip = "Dust Storm cuts hit chance for anyone close, so healers and casters stand back. Tendon Rip slows the tank. Clear the crocolisks around it first." },
    ["Shadetooth"] = { level = 29, tip = "Her fear can send people into the tall grass: fight on open ground away from Stalker's Thicket. Kill or control the two Thicket Hunters first and dispel the disease. Rend bleeds the tank. She enrages near 30%: save a stun or a cooldown." },
    ["Highland Horror"] = { level = 28, tip = "Optional boss off the main path, for the Horrors in the Highland quest (Alliance). Entangling Roots hits the group and Wild Regeneration heals it: interrupt that. Pull it alone and leave the Oil Slimes behind." },
    ["Relic Guardian"] = { level = 31, tip = "It sleeps until someone clicks the Archival Panel, so rest to full first. Thunderclap slows everyone within 10 yards: ranged stay back. Face it away from the group (Arcing Smash). War Stomp and Knock Away land on the tank: keep a taunt ready." },
  },
}
-- The Drowned City: levels from conquestcapped.com, fights from wowhandbook.com (both read Jan 2027), in Mentor's own words; not checked in game. face = the picture until the real one is known
D.JOURNAL["The Drowned City"] = {
  info = {
    { "level", "Levels 35 to 40, 5 players. Bosses are level 37 to 40." },
    { "where", "Underwater cave west of the Vile Reef, Stranglethorn Vale (21.5, 27.7). Bring water breathing." },
    { "watch", "Two Glowing Pearls open the way to the last bosses: click the one by Var'Taka and the one by Captain Dreadrise after you kill them." },
    { "watch", "The shark in the middle pool is not a boss. Stay out of the water when you can." },
  },
  bosses = {
    ["Zul'Alai"] = { level = 37, face = "INV_Misc_Head_Troll_01", tip = "His slam stuns everyone close: ranged and healers stay back, melee step out of it. Near 30% he hits faster and heals himself. Save damage and tank cooldowns for that." },
    ["Var'Taka"] = { level = 38, face = "INV_Spear_05", tip = "Two priestesses heal him. Control one, kill the other, then the second, then him. Face him away (cleave). If his harpoon pulls you in, move out. Then click the Glowing Pearl behind him." },
    ["Primeval Elemental"] = { level = 38, face = "Spell_Frost_SummonWaterElemental", tip = "Optional, reached through an underwater passage. Kill the Undying Offerings to bring it out. It slows the group: watch your breath and go up for air." },
    ["Captain Dreadrise"] = { level = 38, face = "INV_Misc_Head_Undead_01", tip = "Interrupt Waterbolt Volley, it hits everyone. When someone is caught in a bubble, break it fast. Then click the second Glowing Pearl." },
    ["Deathless Marrow"] = { level = 39, face = "INV_Misc_Bone_ElfSkull_01", tip = "Waves of undead keep coming. Every one you kill makes him take more damage, so clear them first, then burst him." },
    ["Min'loth the Serpent"] = { level = 40, face = "Spell_Nature_GuardianWard", tip = "Two fights in one: beaten once, he turns into a serpent with full health. Save mana and cooldowns. Face him away. In the second part he fears people and poisons everyone: cleanse at once." },
  },
}
ns.Mark("Data/DJX")

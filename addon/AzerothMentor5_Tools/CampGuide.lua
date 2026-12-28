-- Tools/CampGuide: camping start guide, the Cozy Sleeping Bag quest chain, the campfire tutorial and the camp objects, as tabs of the Camping and Legacy window.
-- Facts are from public Forever guides (checked Dec 2026) and not checked in game. Where guides disagree (how long a campfire burns) both numbers are shown.
local ns = AzerothMentor5NS
local L = ns.Legacy
local A = ns.Api
local C = {}
L.CampGuide = C

local function H(t, b) return { head = true, a = t, b = b } end
local function wrapRows(text, out, width)
  width = width or 84; local line = ""
  for word in tostring(text):gmatch("%S+") do
    if #line + #word + 1 > width and line ~= "" then out[#out + 1] = { a = line }; line = word else line = (line == "" and word or (line .. " " .. word)) end
  end
  if line ~= "" then out[#out + 1] = { a = line } end
end
local function profs() local ok, p = pcall(ns.State.Professions); return ok and type(p) == "table" and p or {} end
local function skill(name) local v = profs()[name]; return v and tonumber(v.rank) or nil end
local function count(name) local n = ns.Api.Old.GetItemCount and A.Safe(ns.Api.Old.GetItemCount, name); return tonumber(n) or 0 end
local GOOD, TODO = "|cff73c073", "|cffd9b04a"

-- the Cozy Sleeping Bag quest chain: { name, quest id, zone, where, waypoint }
local CHAIN = {
  hordeFirst = { { "...and that note you found", 79007, "The Barrens", "Burned scouting tower south of Camp Taurajo", "/way #1413 46.12 74.32" }, { "Stepping Stones", 79192, "Westfall", "Cart wreckage at Alexstone Farmstead", "/way #1436 37.14 50.13" } },
  allyFirst = { { "...and that note you found", 79008, "Westfall", "Alexstone Farmstead", "/way #1436 37.14 50.13" }, { "Stepping Stones", 79192, "The Barrens", "Burned tower near Camp Taurajo (the riskiest step for Alliance)", "/way #1413 46.12 74.32" } },
  common = { { "Scramble", 79980, "Stonetalon Mountains", "Camp past Sun Rock Retreat", "/way #1442 54.63 52.44" }, { "Wet Job", 79974, "Stonetalon Mountains", "Interact with the Mound of Dirt on the hillside", "/way #1442 39.61 49.88" },
    { "Eagle's Fist", 79975, "Loch Modan", "Ledge below the middle of the dam", "/way #1432 49.45 12.91" }, { "This Must be the Place", 79976, "Hillsbrad Foothills", "Bag and scroll on top of the wall", "/way #1424 87.36 49.62" } },
}
local TIERS = {
  { "Basic Campfire", "Cooking trainer", 1, "Simple Wood", 3 },
  { "Journeyman Campfire", "Blueprint at Cooking 90: The Deadmines, Wailing Caverns", 140, "Star Wood", 5 },
  { "Expert Campfire", "Blueprint at Cooking 200: Slavecrusher Grox, Krol'dok Stronghold", 220, "Thick Logs", 10 },
}
-- Tier 1 objects: profession, object, buff, materials
local T1 = {
  { "Alchemy", "Mana Well", "Up to 29 mana per 5 sec (like Blessing of Wisdom)", "Peacebloom, Empty Vial" },
  { "Blacksmithing", "Sharpening Wheel", "Up to 34 Strength (like Strength of Earth Totem)", "Rough Stone, Copper Bar" },
  { "Enchanting", "Enchanted Lute", "Armor, all stats and resistances (like Mark of the Wild)", "Simple Wood, Strange Dust" },
  { "First Aid", "First Aid Kit", "Up to 56 Stamina (like Power Word: Fortitude)", "3 Linen Bandage, Refreshing Spring Water" },
  { "Fishing", "Fish Bowl", "8% all stats (like Blessing of Kings)", "Raw Brilliant Smallfish, Empty Vial" },
  { "Herbalism", "Incense Candle", "Up to 25 Intellect (like Arcane Intellect)", "Peacebloom, Silverleaf" },
  { "Leatherworking", "Camp Tent", "Rested experience, up to 5% of a level", "5 Light Leather" },
  { "Mining", "Lodestone", "Up to 90 melee Attack Power (like Blessing of Might)", "Rough Stone, Copper Bar" },
  { "Skinning", "Camp Chair", "2% critical strike (like Moonkin Aura)", "3 Light Leather, 2 Simple Wood" },
  { "Tailoring", "Faction Banner", "Up to 32 Spirit (like Divine Spirit)", "Bolt of Linen Cloth, Coarse Thread" },
  { "Engineering", "Reagent Bot", "No buff: a vendor that buys reagents and sells items", "Handful of Copper Bolts, Copper Tube" },
  { "Cooking", "Basic Campfire", "No buff: gives the object slots for everyone", "Simple Wood" },
}
-- Tier 2 and Tier 3: profession = { tier 2 object and who drops its blueprint, tier 3 }
local T23 = {
  Alchemy = { "Fermenter (Rath'mael, Ruins of Lordaeron)", "Alchemy Laboratory (Ras Frostwhisper, Scholomance)" },
  Blacksmithing = { "Anvil (Gilnid, The Deadmines)", "Master Forge (Golem Lord Argelmach, Blackrock Depths)" },
  Cooking = { "Cookie's Feast (Cookie, The Deadmines)", "Iron Oven (Quartermaster Zigris, Blackrock Spire)" },
  Enchanting = { "Arcane Salvager (Rath'mael, Shade of the Archmage or Charlga Razorflank)", "Arcane Forge (Nanaya, The Shaper's Terrace)" },
  Engineering = { "Repair Bot (Sneed, The Deadmines)", "Anarchist's Workbench (Ezra Grimm, Stratholme)" },
  ["First Aid"] = { "Toxin Study (Commander Springvale, Shadowfang Keep)", "Plague Doctor's Laboratory (Doctor Theolen Krastinov, Scholomance)" },
  Fishing = { "Fishing Rack (fished up, or Gelihast, Blackfathom Deeps)", "Fishing Hut (Jammal'an the Prophet, Sunken Temple)" },
  Herbalism = { "Greenhouse (Shadetooth, Excavation Site: Wetlands)", "Seed Hybridizer (Tendris Warpwood, Dire Maul)" },
  Leatherworking = { "Tanning Rack (Razorclaw the Butcher, Shadowfang Keep)", "Sewing Machine (Vectus, Scholomance)" },
  Mining = { "Rock Garden (Relic Guardian, Excavation Site: Wetlands)", "Molten Foundry (Ambassador Flamelash, Blackrock Depths)" },
  Skinning = { "Field Guide (Lady Anacondra, Wailing Caverns)", "Trapper's Workbench (The Beast, Upper Blackrock Spire, or Houndmaster Loksey, Scarlet Monastery Library)" },
  Tailoring = { "Spinning Wheel (Unstable Sentinel, City of Dalaran)", "Loom (Baroness Anastari, Stratholme)" },
}

local function copyWay(way) return function() if ns.TestWin and ns.TestWin.Copy then ns.TestWin.Copy(way .. "\n\nPaste this into chat if you use TomTom.") end end end

function C.StartRows()
  local out = { H("What camping is") }
  wrapRows("Camping rewards you for stopping to rest. You light a campfire, add objects made by your professions, then sit (/sit) near it for a minute to get buffs, crafting stations, vendors and extra rested experience. Friends can add their own objects to the same camp, so a group camp is stronger than a solo one.", out)
  out[#out + 1] = H("How to start")
  local cook, flint, wood = skill("Cooking"), count("Flint and Tinder"), count("Simple Wood")
  out[#out + 1] = { a = "1  Learn Cooking. The Basic Campfire comes from the Cooking trainer.", b = cook and (GOOD .. "Cooking " .. cook .. "|r") or (TODO .. "not learned|r"), tip = "Cooking makes the campfire itself. Other professions make the objects you add to it." }
  out[#out + 1] = { a = "2  Gather Flint and Tinder and one piece of Simple Wood.", b = ("Flint %d, wood %d"):format(flint, wood), tip = "Every campfire needs Flint and Tinder plus a wood that depends on the tier (Simple Wood, Star Wood, Thick Logs)." }
  out[#out + 1] = { a = "3  Craft the Basic Campfire kit and carry it with you.", tip = "Open your Cooking window and craft it. Each kit is used once." }
  out[#out + 1] = { a = "4  Learn your profession's Tier 1 camp object (skill 20).", tip = "From your profession trainer, or from the Camping 101 quest. Then craft it. See the Objects tab for materials and what each one gives." }
  out[#out + 1] = { a = "5  Place the campfire, then your object, then /sit for 1 minute.", tip = "See the Fire tab for each step in detail." }
  out[#out + 1] = { a = "6  Get the Cozy Sleeping Bag for Well-Rested (Bag tab).", tip = "The quest chain crosses both continents." }
  out[#out + 1] = H("Good to know")
  for _, l in ipairs({
    "Camp buffs do not stack with class buffs, but can stand in for them when no one has them.",
    "Each character adds one object, then waits 1 hour. Different characters can add to the same camp.",
    "Legacy perks help: Field Guide (cooldown), Permanence (longer buffs), Reagent Economy (free Tier 1 objects).",
  }) do wrapRows(l, out) end
  out[#out + 1] = { a = L.SOURCE }
  return out
end

function C.BagRows()
  local fac = _G.UnitFactionGroup and A.Safe(_G.UnitFactionGroup, "player")
  local horde = fac ~= "Alliance"
  local out = { H("Cozy Sleeping Bag quest chain (" .. (horde and "Horde" or "Alliance") .. ")") }
  wrapRows("Six quests across both continents end with the Cozy Sleeping Bag. It gives Well-Rested, which stacks with camp buffs, and you can lie in it at a camp. One guide recommends level 30 or higher for the Horde route.", out)
  local steps = {}
  for _, s in ipairs(horde and CHAIN.hordeFirst or CHAIN.allyFirst) do steps[#steps + 1] = s end
  for _, s in ipairs(CHAIN.common) do steps[#steps + 1] = s end
  for i, s in ipairs(steps) do
    out[#out + 1] = { a = ("%d  %s"):format(i, s[1]), b = s[3], tip = s[3] .. ": " .. s[4] .. "\nQuest " .. s[2] .. "\nWaypoint: " .. s[5] .. "\nClick to copy the waypoint.", click = copyWay(s[5]) }
  end
  out[#out + 1] = { a = "Reward: Cozy Sleeping Bag", link = "item:211527", short = true, tip = { "Cozy Sleeping Bag", "Gives Well-Rested and works at a camp. From the last quest, This Must be the Place." } }
  out[#out + 1] = { a = "Student Fodder (a heal) is also handed out during the chain.", tip = "One guide mentions it. Not confirmed." }
  out[#out + 1] = { a = "Click a quest to copy its waypoint. Quest-giver names are not in the guides yet." }
  out[#out + 1] = { a = L.SOURCE }
  return out
end

function C.FireRows()
  local cook, flint, wood = skill("Cooking"), count("Flint and Tinder"), count("Simple Wood")
  local out = { H("Campfire tutorial") }
  local function step(n, text, tip, b) out[#out + 1] = { a = n .. "  " .. text, b = b, tip = tip } end
  step(1, "Learn Cooking", "Visit a Cooking trainer. The Basic Campfire recipe is taught there.", cook and (GOOD .. "Cooking " .. cook .. "|r") or (TODO .. "not learned|r"))
  step(2, "Get Flint and Tinder", "Every campfire uses one. Check vendors and mobs near you.", flint > 0 and (GOOD .. "have " .. flint .. "|r") or (TODO .. "have none|r"))
  step(3, "Get wood: Simple Wood for the Basic fire", "Journeyman needs Star Wood, Expert needs Thick Logs.", wood > 0 and (GOOD .. "have " .. wood .. "|r") or (TODO .. "have none|r"))
  step(4, "Craft the Basic Campfire kit", "Open Cooking and craft it. The kit works at Cooking 1.")
  step(5, "Place it: right-click the kit, pick a spot", "It takes a few seconds to build. It burns for about 10 minutes (one guide says 15). You can place a new campfire every 5 minutes.")
  step(6, "Add objects: each person adds one", "Basic gives 3 object slots, Journeyman 5, Expert 10. Every character adds 1 object and then waits 1 hour. A higher tier object of the same profession can go over a lower one without waiting.")
  step(7, "Sit with /sit for 1 minute", "You must stay seated for at least a minute near the fire to get the buffs. Sit again later to pick up objects placed after you.")
  step(8, "Upgrade the fire as you level your cooking", "See the tiers below.")
  out[#out + 1] = H("Campfire tiers")
  for _, t in ipairs(TIERS) do
    local ok = cook and cook >= t[3]
    out[#out + 1] = { a = t[1], b = t[5] .. " slots", tip = t[1] .. "\nBlueprint: " .. t[2] .. "\nUse at Cooking skill " .. t[3] .. "\nWood: " .. t[4] .. "\nObject slots: " .. t[5] .. (cook and (ok and "\nYour Cooking skill is high enough." or ("\nYour Cooking skill is " .. cook .. ".")) or "\nYou have not learned Cooking.") }
  end
  out[#out + 1] = { a = "Hover a tier for its blueprint, wood and skill. Not checked in game." }
  return out
end

local show = "mine"
function C.ObjRows(paint)
  local mine = profs(); local haveAny = next(mine) ~= nil
  local out = { { a = "Showing: " .. ((show == "mine" and haveAny) and "my professions" or "all professions") .. "   (click to switch)", click = function() show = show == "mine" and "all" or "mine"; paint() end, tip = "Mentor shows only the professions you have, unless you switch to all." } }
  out[#out + 1] = H("Tier 1 objects (skill 20)")
  for _, o in ipairs(T1) do
    if show == "all" or not haveAny or mine[o[1]] then
      out[#out + 1] = { a = o[1] .. ": " .. o[2], b = mine[o[1]] and "yours" or nil, tip = o[2] .. "\n" .. o[3] .. "\nMaterials: " .. o[4] }
    end
  end
  out[#out + 1] = H("Tier 2 and 3 blueprints (dungeon drops)")
  local names = {}; for k in pairs(T23) do names[#names + 1] = k end; table.sort(names)
  for _, n in ipairs(names) do
    if show == "all" or not haveAny or mine[n] then
      out[#out + 1] = { a = n .. ": " .. T23[n][1]:match("^[^(]+"), b = "Tier 2", tip = n .. " Tier 2: " .. T23[n][1] .. "\nTier 3: " .. T23[n][2] .. "\nSkills: Tier 2 needs 140, Tier 3 needs 300." }
      out[#out + 1] = { a = n .. ": " .. T23[n][2]:match("^[^(]+"), b = "Tier 3", tip = n .. " Tier 3: " .. T23[n][2] .. "\nTier 2: " .. T23[n][1] .. "\nSkills: Tier 2 needs 140, Tier 3 needs 300." }
    end
  end
  out[#out + 1] = { a = "The Arcane Salvager's and Trapper's Workbench's effects are not known yet." }
  return out
end

function C.Report()
  local cook = skill("Cooking")
  local n = 0; for _ in pairs(profs()) do n = n + 1 end
  return ("Camp guide: faction %s, Cooking %s, Flint and Tinder %d, Simple Wood %d, professions read %d, Tier 1 objects %d, Tier 2-3 professions %d, sleeping bag steps %d"):format(
    tostring(_G.UnitFactionGroup and A.Safe(_G.UnitFactionGroup, "player")), tostring(cook), count("Flint and Tinder"), count("Simple Wood"), n, #T1, (function() local c = 0; for _ in pairs(T23) do c = c + 1 end return c end)(), #CHAIN.common + 2)
end
ns.Mark("Tools/CampGuide")

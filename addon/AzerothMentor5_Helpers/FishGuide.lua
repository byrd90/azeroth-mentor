-- FishGuide: the fishing guide from 4.6 (what to do at your skill, lures and poles you have, the Nat Pagle quest, trainers, good to know) and the fishing key window
-- (Set key..., Middle mouse, Mouse 4, Clear key). The facts are copied from 4.6 Fishing.lua (warcraft.wiki.gg "Forever fishing techniques", wow-professions.com Forever fishing guide).
local ns = AzerothMentor5NS
local G = {}
ns.FishGuide = G
local S, A, W = ns.Settings, ns.Api, ns.Window
-- ---------- facts ----------
-- lures: item id -> { name, skill bonus, needs fishing skill }
G.LURES = {
  { 6529, "Shiny Bauble", 25, 1 }, { 6530, "Nightcrawlers", 50, 50 }, { 6811, "Aquadynamic Fish Lens", 50, 50 },
  { 6532, "Bright Baubles", 75, 100 }, { 7307, "Flesh Eating Worm", 75, 100 }, { 6533, "Aquadynamic Fish Attractor", 100, 100 },
}
G.POLES = { [6256] = { "Fishing Pole", 0, 1 }, [12225] = { "Blump Family Fishing Pole", 3, 1 }, [6365] = { "Strong Fishing Pole", 5, 10 },
  [6366] = { "Darkwood Fishing Pole", 15, 50 }, [6367] = { "Big Iron Fishing Pole", 20, 100 }, [19022] = { "Nat Pagle's Extreme Angler FC-5000", 25, 100 }, [19970] = { "Arcanite Fishing Pole", 35, 300 } }
G.RANGES = {
  { 1, 75, "Apprentice, 1 to 75", "Fish in a starting zone: Dun Morogh, Durotar, Elwynn Forest, Mulgore, Teldrassil, Tirisfal Glades or Zephras Isle. Capital cities do not count as starting zones.", "Shiny Bauble" },
  { 75, 150, "Journeyman, 75 to 150", "Learn Journeyman Fishing at level 10 (the same trainer). Fish in a capital city (Stormwind, Darnassus, Orgrimmar, Undercity, Thunder Bluff) or The Barrens, Darkshore, Ironforge area, Loch Modan, Silverpine Forest or Westfall.", "Shiny Bauble, then Nightcrawlers from 50" },
  { 150, 225, "Expert, 150 to 225", "Buy the book 'Expert Fishing - The Bass and You' from Old Man Heming in Booty Bay (or the Auction House); you need level 20 and Fishing 125. Fish in Dustwallow Marsh, Alterac Mountains, Arathi Highlands, Desolace, Stranglethorn Vale, Swamp of Sorrows or Thousand Needles.", "Bright Baubles" },
  { 225, 300, "Artisan, 225 to 300", "Needs level 35 and the quest 'Nat Pagle, Angler Extreme' (Dustwallow Marsh, Fishing 225). Fish in Felwood, Feralas, The Hinterlands, Tanaris, Un'Goro Crater or Western Plaguelands.", "Bright Baubles or Aquadynamic Fish Attractor" },
}
G.NAT_FISH = { { "Feralas Ahi", "Feralas" }, { "Misty Reed Mahi Mahi", "Swamp of Sorrows" }, { "Sar'theris Striker", "Desolace" }, { "Savage Coast Blue Sailfin", "Stranglethorn Vale" } }
G.TRAINERS = {
  Alliance = "Stormwind: Arnold Leland. Ironforge: Grimnur Stonebrand. Darnassus: Astaia. Elwynn Forest: Lee Brown. Dun Morogh: Paxton Ganter. Teldrassil: Androl Oakhand. Zephras Isle: Baelann Swiftcurrent or Fenn Fairweather.",
  Horde = "Orgrimmar: Lumak. Undercity: Armand Cromwell. Thunder Bluff: Kah Mistrunner. Durotar: Lau'Tiki. Mulgore: Uthan Stillwater. Tirisfal Glades: Clyde Kellen. Zephras Isle: Baelann Swiftcurrent or Fenn Fairweather.",
}
G.FACTS = {
  "Fishing is a secondary profession: it does not use one of your two main profession slots.",
  "Skill-ups come only from caught fish. How hard the zone is does not change that.",
  "Each zone has a skill it needs. Once you have it, every cast there catches something. Some fish need more than 300; poles, lures and food add skill for a while.",
  "Some fish only appear in fishing pools. If your bobber missed a pool, cast again quickly.",
  "Fishing food (cooked) adds a little skill: Loch Frenzy Delight, Fillet of Frenzy, Bristle Whisker Catfish, Rockscale Cod, Filet of Redgill, Spinefin Halibut.",
  "Gear: Lucky Fishing Hat +5, Nat Pagle's Extreme Anglin' Boots +5, High Test Eternium Fishing Line +5 (from the Stranglethorn Fishing Extravaganza fish quest), Enchant Gloves - Fishing +2.",
  "Stranglethorn Fishing Extravaganza: every Sunday 2 to 4 PM region time. The first 50 players to hand in 'Master Angler' get the Arcanite Fishing Pole and a tradable coin.",
  "Legacy perks: Working Overtime, Dedicated Study, and Luremaster (25% or 50% chance of an extra fish while a lure is on).",
  "Camping items (Fish Bowl +8% stats, Fishing Rack, Fishing Hut) are made at skill 20, 140 and 300. The Rack is dropped by Gelihast in Blackfathom Deeps.",
  "Raw fish is used in many Cooking recipes and counts as meat for Hunter Feed Pet.",
}

-- 5.0.815 what can be caught where: per zone the kinds of water (item id, chance per catch in percent). Facts from wowhandbook.com "Fishing" (the game's fishing tables, read Jan 2027); they match his own catches so far.
-- Several fish chances can add up to less than 100: the rest is small things (bottles, chests, potions). Pools are not in it: a pool always gives its own fish.
G.NAMES = { [6291] = "Raw Brilliant Smallfish", [6289] = "Raw Longjaw Mud Snapper", [6303] = "Raw Slitherskin Mackerel", [6308] = "Raw Bristle Whisker Catfish", [6361] = "Raw Rainbow Fin Albacore", [6317] = "Raw Loch Frenzy", [6358] = "Oily Blackmouth",
  [6359] = "Firefin Snapper", [6362] = "Raw Rockscale Cod", [8365] = "Raw Mithril Head Trout", [4603] = "Raw Spotted Yellowtail", [13758] = "Raw Redgill", [13759] = "Raw Nightfin Snapper", [13760] = "Raw Sunscale Salmon", [13757] = "Lightning Eel",
  [13422] = "Stonescale Eel", [13754] = "Raw Glossy Mightfish", [13756] = "Raw Summer Bass", [13755] = "Winter Squid", [7973] = "Big-mouth Clam", [13889] = "Raw Whitescale Salmon", [13890] = "Plated Armorfish", [13888] = "Darkclaw Lobster",
  [13893] = "Large Raw Mightfish", [6299] = "Sickly Looking Fish", [6458] = "Oil Covered Fish", [6522] = "Deviate Fish", [12238] = "Darkshore Grouper", [21071] = "Raw Sagefish", [21153] = "Raw Greater Sagefish",
  [21113] = "Watertight Trunk", [21150] = "Iron Bound Trunk", [21228] = "Mithril Bound Trunk", [6307] = "Message in a Bottle", [21114] = "Rumsey Rum Dark" }
local W1 = {
  start = { 6291, 59, 6289, 40 }, scoast = { 6303, 98 }, sick = { 6291, 45, 6289, 30, 6299, 15 }, city = { 6289, 50, 6308, 30, 6291, 18 }, coast75 = { 6361, 50, 6303, 34, 6358, 15 },
  in55 = { 6308, 63, 6289, 35 }, coast55 = { 6361, 59, 6358, 25, 6359, 15 }, in130 = { 8365, 58, 6308, 40 }, coast130 = { 6362, 55, 4603, 20, 6358, 12, 6359, 12 },
  in205 = { 13758, 35, 13759, 18, 13760, 18, 6358, 10, 8365, 10, 13757, 7 }, coast205 = { 4603, 25, 13422, 15, 13754, 15, 13756, 15, 6359, 10, 6362, 10, 7973, 8 }, in330 = { 13889, 31, 13759, 17, 13760, 17, 13890, 17, 13757, 12, 13758, 5 },
  sludge = { 6289, 36, 6308, 15, 6458, 10, 6291, 7 } }
-- zone = { skill needed, { label, fish, "sub-areas" or nil for the rest of the zone } ... }
local one = function(sk, f) return { sk, { "All water", f } } end
G.ZONES = {
  ["Dun Morogh"] = one(1, W1.start), ["Elwynn Forest"] = one(1, W1.start), ["Mulgore"] = one(1, W1.start), ["Darnassus"] = one(1, W1.city), ["Ironforge"] = one(1, W1.city), ["City of Ironforge"] = one(1, W1.city), ["Orgrimmar"] = one(1, W1.city), ["Stormwind City"] = one(1, W1.city), ["Thunder Bluff"] = one(1, W1.city),
  ["Undercity"] = one(1, { 6289, 40, 6308, 15, 6299, 15, 6291, 13 }), ["Loch Modan"] = one(1, { 6289, 50, 6308, 30, 6317, 25, 6291, 18 }), ["Duskwood"] = one(55, W1.in55), ["Redridge Mountains"] = one(55, W1.in55), ["Alterac Mountains"] = one(130, W1.in130), ["Thousand Needles"] = one(130, W1.in130),
  ["Felwood"] = one(205, W1.in205), ["Moonglade"] = one(205, W1.in205), ["Un'Goro Crater"] = one(205, W1.in205), ["Western Plaguelands"] = one(205, W1.in205), ["Tanaris"] = one(205, W1.coast205),
  ["Burning Steppes"] = one(330, W1.in330), ["Eastern Plaguelands"] = one(330, W1.in330), ["Silithus"] = one(330, W1.in330), ["Winterspring"] = one(330, W1.in330),
  ["Durotar"] = { 1, { "Coast", W1.scoast }, { "River", W1.start, "Tor'kren Farm;Southfury River;Sen'jin Village" } }, ["Teldrassil"] = { 1, { "Inland", W1.start }, { "Coast", W1.scoast, "Rut'theran Village" } },
  ["Tirisfal Glades"] = { 1, { "Inland", W1.sick }, { "Coast", W1.scoast, "Whispering Shore;The Whispering Shore;North Coast;The North Coast" } },
  ["Silverpine Forest"] = { 1, { "Inland", W1.sick }, { "Coast", W1.coast75, "The Great Sea;South Tide's Run;North Tide's Run;The Skittering Dark" } },
  ["Westfall"] = { 1, { "Inland", W1.city }, { "Coast", W1.coast75, "Westfall Lighthouse;Longshore" } },
  ["Darkshore"] = { 1, { "Coast", { 6361, 30, 12238, 30, 6303, 19, 6358, 10 } }, { "River", { 6289, 35, 12238, 30, 6291, 18, 6308, 15 }, "Cliffspring River;Wildbend River;Grove of the Ancients;Cliffspring Falls;Twilight Vale;Ruins of Mathystra" } },
  ["The Barrens"] = { 1, { "Coast", W1.coast75 }, { "River", W1.city, "Blackthorn Ridge;Southern Barrens;Southfury River;Dreadmist Peak" }, { "Oases", { 6289, 40, 6522, 30, 6308, 15, 6291, 13 }, "The Stagnant Oasis;Lushwater Oasis;The Lushwater Oasis;The Forgotten Pools" }, { "Sludge Fen", W1.sludge, "The Sludge Fen" } },
  ["Ashenvale"] = { 55, { "Inland", W1.in55 }, { "Coast", W1.coast55, "The Zoram Strand;Zoram Strand" } }, ["Hillsbrad Foothills"] = { 55, { "Inland", W1.in55 }, { "Coast", W1.coast55, "Western Strand;Eastern Strand;Southshore" } },
  ["Stonetalon Mountains"] = { 55, { "Inland", W1.in55 }, { "Dirty", W1.sludge, "Blackwolf River;Cragpool Lake" } }, ["Wetlands"] = { 55, { "Inland", W1.in55 }, { "Coast", W1.coast55, "Deepwater Tavern;The Lost Fleet;Menethil Bay;Baradin Bay;Menethil Harbor" } },
  ["Arathi Highlands"] = { 130, { "Inland", W1.in130 }, { "Coast", W1.coast130, "The Drowned Reef;Faldir's Cove" } },
  ["Desolace"] = { 130, { "Inland", W1.in130 }, { "Coast", W1.coast130, "Sar'theris Strand;Shadowprey Village;Ranazjar Isle;Ethel Rethor;The Veiled Sea" } },
  ["Dustwallow Marsh"] = { 130, { "Inland", W1.in130 }, { "Coast", W1.coast130, "Alcaz Island;Dreadmurk Shore;Tidefury Cove;Dustwallow Bay;Theramore Isle" } },
  ["Stranglethorn Vale"] = { 130, { "Inland", W1.in130 }, { "Coast", W1.coast130, "Southern Savage Coast;The Savage Coast;Yojamba Isle;Bloodsail Compound;The Cape of Stranglethorn;Ruins of Aboraz;The Crystal Shore;Zuuldaia Ruins;Grom'gol Base Camp;The Vile Reef;Wild Shore;Booty Bay" }, { "Jaguero", W1.coast205, "Jaguero Isle", 205 } },
  ["Swamp of Sorrows"] = { 130, { "Inland", W1.in130 }, { "Coast", W1.coast130, "Misty Reed Strand;The Forbidding Sea;Stagalbog" } },
  ["Azshara"] = { 205, { "Inland", W1.in205 }, { "Coast", W1.coast205, "The Ruined Reaches;Southridge Beach;Jagged Reef;Tower of Eldara;The Shattered Strand;Temple of Arkkoran" }, { "Bay", { 13888, 40, 13756, 20, 13422, 18, 7973, 10, 4603, 5, 13893, 5 }, "Scalebeard's Cave;Bay of Storms;Hetaera's Clutch", 330 } },
  ["Feralas"] = { 205, { "Inland", W1.in130 }, { "Coast", W1.coast205, "The Forgotten Coast" }, { "Verdantis", W1.in205, "Verdantis River" }, { "Jademir", W1.in330, "Jademir Lake", 330 } },
  ["The Hinterlands"] = { 205, { "Inland", W1.in205 }, { "Coast", W1.coast205, "Revantusk Village;The Overlook Cliffs" } },
}
-- the waters of a zone: { { label, fish = { { id, chance } ... }, skill, here = true for the water you stand at } ... }; nil for a zone nobody knows. last = the name of your latest catch there: it tells the
-- coast from the inland water where the area's name alone does not
function G.Waters(zone, sub, last)
  local z = G.ZONES[zone or ""]; if not z then return nil end
  local out, hit = {}, nil
  for i = 2, #z do
    local w = z[i]; local e = { label = w[1], skill = w[4] or z[1], fish = {}, rest = w[3] == nil }
    for k = 1, #w[2], 2 do e.fish[#e.fish + 1] = { id = w[2][k], pct = w[2][k + 1] } end
    if w[3] and sub and sub ~= "" and (";" .. w[3] .. ";"):find(";" .. sub .. ";", 1, true) then hit = e end
    out[#out + 1] = e
  end
  if not hit then
    local function has(e) for _, f in ipairs(e.fish) do if G.NAMES[f.id] == last then return true end end return false end
    local rest, other, n; for _, e in ipairs(out) do if e.rest then rest = e elseif last and has(e) then other, n = other or e, (n or 0) + 1 end end
    hit = (last and rest and not has(rest) and other) or rest
  end
  if hit then hit.here = true end
  return out
end

local function db() AzerothMentor5DB.m = AzerothMentor5DB.m or {}; local d = AzerothMentor5DB.m.fishbutton or {}; AzerothMentor5DB.m.fishbutton = d; return d end
local function count(id) return A.ItemCount(id) or 0 end
local function faction() return A.Safe(_G.UnitFactionGroup, "player") end
-- ---------- the guide window ----------
local win
local function lines()
  local out = {}
  local function head(t) out[#out + 1] = { "h", t } end
  local function text(t, dim) out[#out + 1] = { dim and "d" or "t", t } end
  local FB = ns.FishButton
  local sk = FB and tonumber(FB.Skill()) or nil
  head("Your next step")
  if not sk or not (FB and FB.Knows()) then text("You do not know Fishing yet. Any fishing trainer teaches Apprentice (no level needed) and Journeyman. " .. (G.TRAINERS[faction()] or ""))
  else
    text(("Fishing %d"):format(sk))
    for _, r in ipairs(G.RANGES) do if sk >= r[1] - 1 and sk < r[2] then text("|cff66ff66" .. r[3] .. "|r"); text(r[4]); text("Lure: " .. r[5], true) end end
    if sk >= 300 then text("|cff66ff66Maxed. Fish for rare catches, or camp with a Fishing Hut.|r") end
  end
  head("Lures and poles you have")
  local have = {}
  for _, l in ipairs(G.LURES) do local n = count(l[1]); if n > 0 then have[#have + 1] = ("%s x%d (+%d, needs %d)"):format(l[2], n, l[3], l[4]) end end
  text(#have > 0 and table.concat(have, "; ") or "No lures in your bags. Shiny Bauble from a Fishing or Trade Supply vendor; Nightcrawlers from 50; Bright Baubles from Old Man Heming in Booty Bay.")
  local poles = {}
  for id, p in pairs(G.POLES) do if count(id) > 0 then poles[#poles + 1] = ("%s (+%d)"):format(p[1], p[2]) end end
  if #poles > 0 then text("Poles: " .. table.concat(poles, "; ")) end
  head("Artisan quest: Nat Pagle, Angler Extreme")
  text("Needs level 35 and Fishing 225. Catch one fish from each of four zones (Bright Baubles help in Feralas):", true)
  for _, f in ipairs(G.NAT_FISH) do
    local n = 0
    local C = _G.C_Container
    for bag = 0, 4 do for slot = 1, 40 do
      local ok, info = pcall(C and C.GetContainerItemInfo or function() end, bag, slot)
      if ok and type(info) == "table" and info.itemName == f[1] then n = n + (info.stackCount or 1) end
    end end
    text((n > 0 and "|cff66ff66have|r " or "|cffcccccc  -  |r") .. f[1] .. " - " .. f[2])
  end
  head("Trainers")
  text(G.TRAINERS[faction()] or (G.TRAINERS.Alliance .. "\n" .. G.TRAINERS.Horde))
  head("Good to know")
  for _, t in ipairs(G.FACTS) do text("- " .. t) end
  text("Sources: warcraft.wiki.gg (Forever fishing techniques) and wow-professions.com (Forever fishing guide). Written before launch; not every number is checked in the live game.", true)
  return out
end
function G.Open()
  if not win then
    win = W.New({ key = "fishguide", title = "Fishing guide", w = 520, h = 520 })
    win.body:ClearAllPoints(); win.body:SetPoint("TOPLEFT", 8, -32); win.body:SetPoint("BOTTOMRIGHT", -8, 8)
    win.fs = {}
  end
  local y, hn = 0, 0
  local HC = { { .4, .9, .5 }, { .35, .75, 1 }, { 1, .78, .3 }, { .75, .55, 1 }, { .4, .85, .85 } }
  for _, h in pairs(win.hb or {}) do h:Hide() end
  for _, fs in ipairs(win.fs) do fs:Hide() end
  for i, l in ipairs(lines()) do
    local fs = win.fs[i]
    if not fs then fs = win.body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); win.fs[i] = fs end
    fs:ClearAllPoints(); fs:SetWidth(490); fs:SetJustifyH("LEFT"); fs:SetWordWrap(true)
    local hb = win.hb and win.hb[i]; if hb then hb:Hide() end
    if l[1] == "h" then
      win.hb = win.hb or {}; hb = hb or CreateFrame("Frame", nil, win.body); win.hb[i] = hb; hb:SetFrameLevel(math.max(1, win.body:GetFrameLevel())); hb:SetSize(500, 20); y = y + 6; hb:ClearAllPoints(); hb:SetPoint("TOPLEFT", 0, -y + 3); W.Dress(hb, { head = true, rgb = HC[(hn % #HC) + 1] }); hb:Show(); hn = hn + 1
      fs:SetFontObject("GameFontNormal") else fs:SetFontObject("GameFontHighlightSmall") end
    fs:SetPoint("TOPLEFT", 8, -y); fs:SetText(l[2]); fs:Show()
    if l[1] == "h" then fs:SetTextColor(1, 1, 1) elseif l[1] == "d" then fs:SetTextColor(.62, .66, .72) else fs:SetTextColor(.9, .9, .95) end
    y = y + (tonumber(fs:GetStringHeight()) or 14) + (l[1] == "h" and 7 or 4)
  end
  win.fullH = math.min(740, y + 48); win:Apply(); win:Show()
end
-- ---------- the fishing key window ----------
local kw
function G.KeyWindow()
  if not kw then
    kw = W.New({ key = "fishkey", title = "Fishing key", w = 340, h = 166 })
    kw.body:ClearAllPoints(); kw.body:SetPoint("TOPLEFT", 8, -32); kw.body:SetPoint("BOTTOMRIGHT", -8, 8)
    kw.now = W.text(kw.body, "GameFontNormal", "text"); kw.now:SetPoint("TOPLEFT", 9, -3); kw.now:SetWidth(306); kw.band = CreateFrame("Frame", nil, kw.body); kw.band:SetFrameLevel(math.max(1, kw.body:GetFrameLevel())); kw.band:SetSize(322, 22); kw.band:SetPoint("TOPLEFT", 0, 1); W.Dress(kw.band, { head = true, rgb = { .35, .75, 1 } }); kw.now:SetJustifyH("LEFT")
    kw.mine = W.text(kw.body, "GameFontHighlightSmall", "dim"); kw.mine:SetPoint("TOPLEFT", kw.now, "BOTTOMLEFT", 0, -4); kw.mine:SetWidth(320); kw.mine:SetJustifyH("LEFT")
    local function setKey(k) db().ownKey = (k and k ~= "") and k or nil; ns.Settings.Set("fishing", "key", db().ownKey or ""); if ns.FishButton then ns.FishButton.Refresh() end; G.KeyWindow() end
    local list = { { "Set key", function() ns.FishButton.CaptureKey(setKey) end }, { "Middle", function() setKey("BUTTON3") end }, { "Mouse 4", function() setKey("BUTTON4") end }, { "Default", function() setKey("") end } }
    kw.b = {}
    for i, e in ipairs(list) do local b = W.Button(kw.body, e[1], e[2], 76, 22); b:SetPoint("TOPLEFT", (i - 1) * 80, -54); kw.b[i] = b end
    kw.note = W.text(kw.body, "GameFontDisableSmall", "dim"); kw.note:SetPoint("TOPLEFT", 0, -84); kw.note:SetWidth(320); kw.note:SetJustifyH("LEFT")
    kw.note:SetText("Works with a pole equipped, out of combat. Needs Options > Controls > Enable Interact Key.")
    W.Tip(kw.b[1], "Set key", "Press the key you want to fish with. It is added on top of the game's Interact key.", "ANCHOR_TOP"); W.Tip(kw.b[2], "Middle mouse", "Fish with the middle mouse button.", "ANCHOR_TOP"); W.Tip(kw.b[4], "Default", "Only the game's own Interact key fishes.", "ANCHOR_TOP")
  end
  local FB = ns.FishButton
  kw.now:SetText("Keys that fish now:  " .. (FB and FB.KeyText() or "none"))
  local mine = S.Get("fishing", "key")
  kw.mine:SetText("Your own key: " .. ((type(mine) == "string" and mine ~= "") and mine or "not set"))
  kw:Show()
end
function G.Status() return ("fishing guide: facts %d lures, %d ranges; keys now %s"):format(#G.LURES, #G.RANGES, ns.FishButton and ns.FishButton.KeyText() or "?") end
ns.Mark("Helpers/FishGuide")

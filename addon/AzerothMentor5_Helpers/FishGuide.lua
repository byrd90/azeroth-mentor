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
  local y = 0
  for _, fs in ipairs(win.fs) do fs:Hide() end
  for i, l in ipairs(lines()) do
    local fs = win.fs[i]
    if not fs then fs = win.body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); win.fs[i] = fs end
    fs:ClearAllPoints(); fs:SetWidth(490); fs:SetJustifyH("LEFT"); fs:SetWordWrap(true)
    if l[1] == "h" then fs:SetFontObject("GameFontNormal"); y = y + 6 else fs:SetFontObject("GameFontHighlightSmall") end
    fs:SetPoint("TOPLEFT", 0, -y); fs:SetText(l[2]); fs:Show()
    if l[1] == "h" then fs:SetTextColor(1, .82, 0) elseif l[1] == "d" then fs:SetTextColor(.62, .66, .72) else fs:SetTextColor(.9, .9, .95) end
    y = y + (tonumber(fs:GetStringHeight()) or 14) + 4
  end
  win.fullH = math.min(700, y + 48); win:Apply(); win:Show()
end
-- ---------- the fishing key window ----------
local kw
function G.KeyWindow()
  if not kw then
    kw = W.New({ key = "fishkey", title = "Fishing key", w = 340, h = 150 })
    kw.body:ClearAllPoints(); kw.body:SetPoint("TOPLEFT", 8, -32); kw.body:SetPoint("BOTTOMRIGHT", -8, 8)
    kw.now = W.text(kw.body, "GameFontNormal", "text"); kw.now:SetPoint("TOPLEFT", 0, 0); kw.now:SetWidth(320); kw.now:SetJustifyH("LEFT")
    kw.mine = W.text(kw.body, "GameFontHighlightSmall", "dim"); kw.mine:SetPoint("TOPLEFT", kw.now, "BOTTOMLEFT", 0, -4); kw.mine:SetWidth(320); kw.mine:SetJustifyH("LEFT")
    local function setKey(k) db().ownKey = (k and k ~= "") and k or nil; ns.Settings.Set("fishing", "key", db().ownKey or ""); if ns.FishButton then ns.FishButton.Refresh() end; G.KeyWindow() end
    local list = { { "Set key...", function() ns.FishButton.CaptureKey(setKey) end }, { "Middle mouse", function() setKey("BUTTON3") end }, { "Mouse 4", function() setKey("BUTTON4") end }, { "Default key", function() setKey("") end } }
    kw.b = {}
    for i, e in ipairs(list) do local b = W.Button(kw.body, e[1], e[2], 76, 22); b:SetPoint("TOPLEFT", (i - 1) * 80, -54); kw.b[i] = b end
    kw.note = W.text(kw.body, "GameFontDisableSmall", "dim"); kw.note:SetPoint("TOPLEFT", 0, -84); kw.note:SetWidth(320); kw.note:SetJustifyH("LEFT")
    kw.note:SetText("Your key is added on top of the Interact key and only works with a pole equipped, out of combat. One game switch is needed: Game Menu > Options > Controls > Enable Interact Key.")
  end
  local FB = ns.FishButton
  kw.now:SetText("Keys that fish now:  " .. (FB and FB.KeyText() or "none"))
  local mine = S.Get("fishing", "key")
  kw.mine:SetText("Your own fishing key: " .. ((type(mine) == "string" and mine ~= "") and mine or "not set"))
  kw:Show()
end
function G.Status() return ("fishing guide: facts %d lures, %d ranges; keys now %s"):format(#G.LURES, #G.RANGES, ns.FishButton and ns.FishButton.KeyText() or "?") end
ns.Mark("Helpers/FishGuide")

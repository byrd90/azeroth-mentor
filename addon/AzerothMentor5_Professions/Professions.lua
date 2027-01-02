-- Professions: ONE window. A tile for every profession your character has; the first tile is the overview (a small line per profession).
-- A profession tile shows only that profession: what to craft now, the colours, the materials (have / need), and the next trainer step.
-- Advice only: it never crafts, buys or trains for you. Leveling routes are the Forever data (5.0.836: trainer ranks and prices are Forever too).
-- Events (bag and skill changes) are listened to only while the window is open.
local ns = AzerothMentor5NS
local P = {}
ns.Professions = P
local S, A, W = ns.Settings, ns.Api, ns.Window
local KEYS = { "TAILORING", "ENCHANTING", "ALCHEMY", "BLACKSMITHING", "ENGINEERING", "LEATHERWORKING", "COOKING", "FIRSTAID", "MINING", "HERBALISM", "SKINNING", "FISHING" }
local I = "Interface\\Icons\\"
local ICON = { TAILORING = "Trade_Tailoring", ENCHANTING = "Trade_Engraving", ALCHEMY = "Trade_Alchemy", BLACKSMITHING = "Trade_BlackSmithing", ENGINEERING = "Trade_Engineering",
  LEATHERWORKING = "Trade_LeatherWorking", COOKING = "INV_Misc_Food_15", FIRSTAID = "Spell_Holy_SealOfSacrifice", MINING = "Trade_Mining", HERBALISM = "Trade_Herbalism",
  SKINNING = "INV_Misc_Pelt_Wolf_01", FISHING = "Trade_Fishing" }
function P.Icon(key) return I .. (ICON[key] or "INV_Misc_QuestionMark") end
local function secret(v) return A.IsSecret and A.IsSecret(v) end
local function cfg() AzerothMentor5DB.m = AzerothMentor5DB.m or {}; local d = AzerothMentor5DB.m.professions or {}; AzerothMentor5DB.m.professions = d; return d end
-- the data has one route for each faction; the route of your faction becomes .steps
local function data()
  local D = ns.ProfData
  if D and not D._fac then
    local f = A.Safe(_G.UnitFactionGroup, "player")
    for _, k in ipairs(KEYS) do local g = D[k]; if g and g.routes then g.guide = g.routes[f] or g.routes.Alliance; g.steps = g.guide end end; if ns.ProfRoute then ns.ProfRoute.Dirty() end
    if f == "Alliance" or f == "Horde" then D._fac = f end
  end
  if D and ns.ProfRoute then ns.ProfRoute.Check(D) end      -- 5.0.701: the guide's steps, or the cheapest ones
  return D
end
function P.Available() return data() ~= nil end
-- your rank in a profession: rank, max (nil when you do not have it)
function P.Skill(key)
  local D = data(); local g = D and D[key]; if not g then return nil end
  if _G.GetNumSkillLines and _G.GetSkillLineInfo then
    local n = A.Safe(_G.GetNumSkillLines)
    if type(n) == "number" then
      for i = 1, math.min(n, 80) do
        local ok, name, header, _, rank, _, _, maxRank = pcall(_G.GetSkillLineInfo, i)
        if ok and type(name) == "string" and not secret(name) and not header and name == g.name and type(rank) == "number" and not secret(rank) then return rank, tonumber(maxRank) or 75 end
      end
    end
  end
  -- some clients answer through the profession list instead of the skill list
  if _G.GetProfessions and _G.GetProfessionInfo then
    local list = { A.Safe(_G.GetProfessions) }
    for i = 1, 6 do
      local idx = list[i]
      if type(idx) == "number" then
        local nm, _, rank, maxRank = A.Safe(_G.GetProfessionInfo, idx)
        if type(nm) == "string" and not secret(nm) and nm == g.name and type(rank) == "number" and not secret(rank) then return rank, tonumber(maxRank) or 75 end
      end
    end
  end
  return nil
end
function P.Have() local out = {}; for _, k in ipairs(KEYS) do local r, m = P.Skill(k); if r then out[#out + 1] = { key = k, rank = r, max = m, name = data()[k].name } end end return out end
local function have(id, name)
  if id and id > 0 then
    -- 5.0.415: what you already own anywhere counts: this character live, plus its bank and mail, plus every other character's bags, bank and mail
    local live = A.ItemCount(id)
    local I = ns.Inv
    if live and I and I.Count then
      local ok, _, list = pcall(I.Count, id)
      if ok and type(list) == "table" then
        local t = 0
        for _, r in ipairs(list) do if r.me then t = t + math.max(live, r.bags or 0) + (r.bank or 0) + (r.mail or 0) else t = t + (r.total or 0) end end
        local mine; for _, r in ipairs(list) do if r.me then mine = true end end
        return mine and t or (t + live)
      end
    end
    return live
  end
  local fn = (_G.C_Item and _G.C_Item.GetItemCount) or ns.Api.Old.GetItemCount
  local n = type(name) == "string" and A.Num(A.Safe(fn, name)); return n
end
-- which step is the one to do now
function P.Current(key, skill, maxRank)
  local g = data()[key]; skill = skill or 0
  for i, s in ipairs(g.steps or {}) do
    if s.train then if (maxRank or 75) <= s.at and skill >= s.at then return s, i end
    elseif s.t > skill then if not (s.n == 1 and s.it and (have(s.it) or 0) > 0) then return s, i end end
  end
end
function P.Remaining(s, skill) if s.train then return 0 end if s.n == 1 then return 1 end local from = math.max(skill or 0, s.f); return math.max(0, math.ceil((ns.ProfLegacy and ns.ProfLegacy.Crafts(s, from) or s.n * (s.t - from) / math.max(1, s.t - s.f)) - 1e-6)) end
-- bolts (cloth made into bolts with the same profession): name -> { name, cloth, count }
local bolts
function P.Bolt(name)
  if not bolts then bolts = {}; local D = data(); for _, k in ipairs(KEYS) do local g = D and D[k]; if g then for _, b in ipairs(g.bolts or {}) do bolts[b[1]] = b end end end end
  return bolts[name]
end
local vendorByName
local function vendorOf(id, name)
  local V = data().VENDOR or {}
  if id and V[id] then return V[id][2] end
  if not vendorByName then vendorByName = {}; for _, v in pairs(V) do vendorByName[v[1]] = v[2] end end
  return vendorByName[name]
end
function P.VendorCost(id, name) return vendorOf(id, name) end
function P.HaveCount(id, name) return have(id, name) end
-- the next craft after step idx (skipping trainer steps)
function P.Next(key, idx)
  local g = data()[key]
  for i = (idx or 0) + 1, #(g.steps or {}) do if not g.steps[i].train then return g.steps[i], i end end
end
-- what the current step needs (withNext: and the step after it). A bolt you must make first also lists its cloth (for_ = the bolt's name).
function P.Needs(key, skill, maxRank, withNext)
  local list, by = {}, {}
  local cur, idx = P.Current(key, skill, maxRank); if not cur then return list end
  if cur.train then cur, idx = P.Next(key, idx), nil end
  local function add(name, id, n) local e = by[name]; if not e then e = { name = name, id = id, need = 0 }; by[name] = e; list[#list + 1] = e end e.need = e.need + n end
  local function steps(st)
    if not st or st.train then return end
    local crafts = st.n == 1 and 1 or P.Remaining(st, skill)
    for _, r in ipairs(st.re or {}) do add(r[1], r[3], r[2] * crafts) end
  end
  steps(cur)
  if withNext and cur then local ci; for i, st in ipairs(data()[key].steps or {}) do if st == cur then ci = i end end steps((P.Next(key, ci))) end
  for _, e in ipairs(list) do e.have = have(e.id, e.name); e.vendor = vendorOf(e.id, e.name); e.bolt = P.Bolt(e.name); e.lack = e.have and math.max(0, e.need - e.have) or e.need end
  local n0 = #list
  for i = 1, n0 do
    local e = list[i]
    if e.bolt and e.lack > 0 then
      local c = by[e.bolt[2]]
      if not c then c = { name = e.bolt[2], need = 0 }; by[e.bolt[2]] = c; list[#list + 1] = c end
      c.need = c.need + e.lack * e.bolt[3]; c.for_ = e.name
    end
  end
  for _, e in ipairs(list) do if e.for_ ~= nil or e.have == nil then e.have = have(e.id, e.name); e.vendor = e.vendor or vendorOf(e.id, e.name); e.lack = e.have and math.max(0, e.need - e.have) or e.need end end
  return list
end
-- everything the rest of this rank needs, raw (bolts counted as their cloth): about
function P.Total(key, skill, maxRank)
  local g = data()[key]; local step, idx = P.Current(key, skill, maxRank)
  if not (g and step and not step.train) then return {} end
  local by, list = {}, {}
  local function add(name, id, n) local e = by[name]; if not e then e = { name = name, id = id, need = 0 }; by[name] = e; list[#list + 1] = e end e.need = e.need + n end
  for i = idx, #g.steps do
    local st = g.steps[i]; if st.train then break end
    local crafts = P.Remaining(st, i == idx and skill or st.f)
    for _, r in ipairs(st.re or {}) do local b = P.Bolt(r[1]); if b then add(b[2], nil, r[2] * crafts * b[3]) else add(r[1], r[3], r[2] * crafts) end end
  end
  for _, e in ipairs(list) do e.have = have(e.id, e.name) or 0 end
  return list
end
-- where each raw material comes from (the cloth levels are "about": Forever did not publish them)
local CLOTH_AT = {
  ["Linen Cloth"] = { A = "Elwynn Forest and Westfall: Defias bandits, kobolds, gnolls", H = "Durotar, Mulgore and Tirisfal Glades: bandits, Venture Co., Scarlet and undead humanoids" },
  ["Wool Cloth"] = { A = "Westfall, Redridge Mountains and Duskwood: Defias, gnolls, ogres", H = "The Barrens, Silverpine Forest and Ashenvale: bandits, centaur, satyr humanoids" },
  ["Silk Cloth"] = { A = "Duskwood, Wetlands and Hillsbrad Foothills humanoids", H = "Hillsbrad Foothills, Stranglethorn Vale and Ashenvale humanoids" },
  ["Mageweave Cloth"] = { A = "Stranglethorn Vale, Badlands, Swamp of Sorrows humanoids", H = "Stranglethorn Vale, Badlands, Swamp of Sorrows humanoids" },
  ["Runecloth"] = { A = "Western and Eastern Plaguelands, Winterspring humanoids", H = "Western and Eastern Plaguelands, Winterspring humanoids" },
}
function P.SrcText(e)
  if e.vendor then
    local best = ns.Vendors and ns.Vendors.Available and ns.Vendors.Available() and ns.Vendors.For(e.name, 1)[1]
    return "buy from a vendor, " .. ((A.Money and A.Money(e.vendor, "colour")) or tostring(e.vendor)) .. " each" .. (best and (" (nearest: " .. best.name .. ", " .. best.zone .. ")") or "")
  end
  if e.bolt then return "craft it yourself from " .. e.bolt[3] .. " " .. e.bolt[2] .. " each" end
  local t = CLOTH_AT[e.name]
  if t then local f = A.Safe(_G.UnitFactionGroup, "player"); return "best: " .. (f == "Horde" and t.H or t.A) .. ". Or buy it on the Auction House" end
  if e.name:find("Dust$") or e.name:find("Essence$") then return "from disenchanting green (uncommon) armor and weapons" end
  return "Auction House, or farm it"
end
function P.SrcShort(e)
  if e.vendor then return "vendor" end
  if e.bolt then return "craft" end
  if CLOTH_AT[e.name] then return "mobs or AH" end
  if e.name:find("Dust$") or e.name:find("Essence$") then return "disenchant or AH" end
  return "AH or farm"
end
-- KEEP (a later step uses these crafts) names and whether the current craft is safe to sell or wear
function P.Keep(key, idx, step, firsts)
  local all = data()[key] and data()[key].steps or {}
  local later = {}
  for i = (tonumber(idx) or 0) + 1, #all do local st = all[i]; if st and not st.train and st.re then for _, rr in ipairs(st.re) do later[rr[1]] = later[rr[1]] or st.r end end end
  local keep = {}
  local function chk(nm) if type(nm) == "string" and later[nm] then keep[#keep + 1] = nm end end
  chk(step.r); for _, e in ipairs(firsts or {}) do chk(e.name) end
  return keep, (step.n ~= 1 and not later[step.r])
end
local function money(c) return (A.Money and A.Money(c, "colour")) or (tostring(c) .. "c") end
local function colorsText(s)
  if not (s.y and s.gn and s.gr) then return "Stop when the recipe turns grey (grey gives no skill)." end
  return ("Orange below %d: every craft gives skill. %d-%d yellow (usually), %d-%d green (sometimes), %d+ grey (never). Move on at green or grey."):format(s.y, s.y, s.gn - 1, s.gn, s.gr - 1, s.gr)
end
-- uiMapIDs of the zones the trainers stand in (for the arrow)
local MAPS = { ["Stormwind City"] = 1453, Ironforge = 1455, Darnassus = 1457, Orgrimmar = 1454, Undercity = 1458, ["Thunder Bluff"] = 1456, ["Elwynn Forest"] = 1429, ["Dun Morogh"] = 1426,
  Teldrassil = 1438, Durotar = 1411, ["Tirisfal Glades"] = 1420, Mulgore = 1412, Darkshore = 1439, ["Loch Modan"] = 1432, ["Silverpine Forest"] = 1421, ["The Barrens"] = 1413,
  ["Redridge Mountains"] = 1433, Duskwood = 1431, Wetlands = 1437, ["Hillsbrad Foothills"] = 1424, Ashenvale = 1440, ["Stonetalon Mountains"] = 1442, Desolace = 1443, ["Dustwallow Marsh"] = 1445,
  Feralas = 1444, Tanaris = 1446, ["Arathi Highlands"] = 1417, Badlands = 1418, ["Searing Gorge"] = 1427, ["Swamp of Sorrows"] = 1435, ["The Hinterlands"] = 1425, ["Stranglethorn Vale"] = 1434,
  Azshara = 1447, Moonglade = 1450 }
function P.LeadTrainer(t)
  local map = MAPS[t.zone]; local x, y = tostring(t.where or ""):match("([%d%.]+)%s+([%d%.]+)")
  x, y = tonumber(x), tonumber(y)
  if not (map and x and y) then if ns.Say then ns.Say("No map position for " .. t.name .. ".") end return false end
  ns.Load("world")
  if ns.Places and ns.Places.Lead then ns.Places.Lead({ label = t.name, map = map, get = function() return x, y end }); return true end
  return false
end
-- trainers for a rank on your side: { { name, zone, where, listedAs } ... }. Some professions (Cooking, First Aid, Fishing) list trainers for the lower ranks only:
-- when the rank you need has none, the nearest lower rank's trainers are used and marked listedAs.
local RANKS = { "Apprentice", "Journeyman", "Expert", "Artisan" }
function P.Trainers(key, rankName)
  local g = data()[key]; local fac = A.Safe(_G.UnitFactionGroup, "player")
  local at; for i, r in ipairs(RANKS) do if r == rankName then at = i end end
  for i = at or 1, 1, -1 do
    local out = {}
    for _, t in ipairs(g and g.trainers or {}) do
      if t[2] == RANKS[i] and (t[3] == "Both" or not fac or t[3] == fac) then out[#out + 1] = { name = t[1], zone = t[4], where = t[6], listedAs = (RANKS[i] ~= rankName) and RANKS[i] or nil } end
    end
    if #out > 0 then return out end
  end
  return {}
end
-- 3.68: on WoW Forever, Expert and Artisan Cooking, First Aid and Fishing are NOT taught by a trainer: Expert is a book from a vendor, Artisan is a quest.
-- Confirmed by two Forever guides each (wow-professions.com/forever and Method for First Aid and Fishing, Warcraft Tavern for Cooking). Coordinates are map percentages.
P.SOURCES = {
  COOKING = {
    Expert = { how = "book", item = "Expert Cookbook", req = "Cooking 125", gives = "skill up to 225", npcs = {
      { "Shandrina", "Alliance", "Ashenvale", "Mystral Lake", "49.6 67.0" }, { "Wulan", "Horde", "Desolace", "Shadowprey Village", "26.2 69.8" } } },
    Artisan = { how = "quest", item = "Clamlette Surprise", req = "Cooking 225, level 35", gives = "skill up to 300", note = "Bring 12 Giant Egg, 10 Zesty Clam Meat and 20 Alterac Swiss.", npcs = {
      { "Dirge Quikcleave", "Both", "Tanaris", "Gadgetzan inn", "52.6 28.1" } } },
  },
  FIRSTAID = {
    Expert = { how = "book", item = "Expert First Aid - Under Wraps", req = "First Aid 125", gives = "skill up to 225", npcs = {
      { "Deneb Walker", "Alliance", "Arathi Highlands", "Stromgarde Keep", "27.0 58.8" }, { "Balai Lok'Wein", "Horde", "Dustwallow Marsh", "Brackenwall Village", "36.4 30.4" } } },
    Artisan = { how = "quest", item = "Triage", req = "First Aid 225, level 35", gives = "skill up to 300", npcs = {
      { "Doctor Gustaf VanHowzen", "Alliance", "Dustwallow Marsh", "Foothold Citadel", "67.8 49.0" }, { "Doctor Gregory Victor", "Horde", "Arathi Highlands", "Hammerfall", "73.4 36.8" } } },
  },
  FISHING = {
    Expert = { how = "book", item = "Expert Fishing - The Bass and You", req = "Fishing 125, level 20", gives = "skill up to 225", note = "The book is tradeable, so the Auction House may have it.", npcs = {
      { "Old Man Heming", "Both", "Stranglethorn Vale", "Booty Bay", "27.4 77.0" } } },
    Artisan = { how = "quest", item = "Nat Pagle, Angler Extreme", req = "Fishing 225, level 35", gives = "skill up to 300", note = "Catch 4 quest fish from open water: Feralas Ahi (Feralas), Misty Reed Mahi Mahi (Swamp of Sorrows), Sar'theris Striker (Desolace), Savage Coast Blue Sailfin (Stranglethorn Vale). They only bite while the quest is active.", npcs = {
      { "Nat Pagle", "Both", "Dustwallow Marsh", "", "58.6 60.0" } } },
  },
}
-- where to learn `rank` when it is a book or a quest: { how, item, req, gives, note, npc = { name, faction, zone, place, xy } } or nil
function P.Source(key, rank)
  local e = P.SOURCES[key] and P.SOURCES[key][rank]; if not e then return nil end
  local fac = A.Safe(_G.UnitFactionGroup, "player"); local npc
  for _, n in ipairs(e.npcs) do if n[2] == "Both" or not fac or n[2] == fac then npc = n; break end end
  return { how = e.how, item = e.item, req = e.req, gives = e.gives, note = e.note, npc = npc or e.npcs[1] }
end
-- the next rank to learn, ahead of the step you are on (a rank you do not have yet): the train step in the route, or nil
function P.NextTrain(key, maxRank)
  local g = data()[key]
  for _, s in ipairs(g and g.steps or {}) do if s.train and (maxRank or 75) <= s.at then return s end end
end
-- who teaches a train step: { rank, train, need, lvl, how = "book" | "quest" | "trainer", item, list = { { name, zone, where, place, listedAs } }, req }
-- 5.0.427: a "buy the recipe" note is only useful until the recipe is learned or already in the bags
function P.RecipeDone(step)
  if not step or not step.learn or step.learn == "auto" or step.learn == "trainer" then return false end
  local known = step.sp and (_G.IsPlayerSpell and A.Safe(_G.IsPlayerSpell, step.sp) or (_G.IsSpellKnown and A.Safe(_G.IsSpellKnown, step.sp)))
  if known == true then return true end
  local C = _G.C_Container
  if C and C.GetContainerNumSlots and C.GetContainerItemLink and step.r then
    for _, pre in ipairs({ "Recipe: ", "Pattern: ", "Formula: " }) do
      local want = pre .. step.r
      for bag = 0, (tonumber(_G.NUM_TOTAL_EQUIPPED_BAG_SLOTS) or 4) do
        local n = A.Num(A.Safe(C.GetContainerNumSlots, bag)) or 0
        for slot = 1, n do
          local l = A.Safe(C.GetContainerItemLink, bag, slot)
          if type(l) == "string" and l:find("[" .. want .. "]", 1, true) then return true end
        end
      end
    end
  end
  return false
end
function P.Teacher(key, s)
  local rank = s and s.train and tostring(s.train):match("^(%a+)"); if not rank then return nil end
  local src = P.Source(key, rank)
  if src and src.npc then
    local n = src.npc
    return { rank = rank, train = s.train, need = s.need, lvl = s.lvl, how = src.how, item = src.item, req = src.req, note = src.note, list = { { name = n[1], zone = n[3], where = n[5], place = n[4] ~= "" and n[4] or nil } } }
  end
  local out = {}
  for _, t in ipairs(P.Trainers(key, rank)) do out[#out + 1] = t end
  return { rank = rank, train = s.train, need = s.need, lvl = s.lvl, how = "trainer", list = out }
end
function P.SourceText(src, prof, rank)
  local n = src.npc
  return ("%s %s is not taught by a trainer on WoW Forever. %s %s: %s, %s%s (%s). Needs %s; it raises your cap (%s)."):format(rank, prof,
    src.how == "book" and "Buy the book" or "Do the quest", src.item, n[1], n[3], n[4] ~= "" and (", " .. n[4]) or "", n[5], src.req, src.gives) .. (src.note and (" " .. src.note) or "")
end
-- what you can still learn: the secondary skills first, then the primaries (two slots); each with its nearest Apprentice trainer on your side (the one in your zone when there is one)
local SECOND = { COOKING = true, FIRSTAID = true, FISHING = true }
function P.Learnable()
  local hv, got, prim, out = P.Have(), {}, 0, {}
  for _, h in ipairs(hv) do got[h.key] = true; if not SECOND[h.key] then prim = prim + 1 end end
  local zone = A.Str(A.Safe(_G.GetZoneText))
  for _, k in ipairs({ "FIRSTAID", "FISHING", "COOKING", "ALCHEMY", "BLACKSMITHING", "ENCHANTING", "ENGINEERING", "HERBALISM", "LEATHERWORKING", "MINING", "SKINNING", "TAILORING" }) do
    if not got[k] and data()[k] then
      local tr = P.Trainers(k, "Apprentice"); local pick = tr[1]
      for _, t in ipairs(tr) do if t.zone == zone then pick = t; break end end
      out[#out + 1] = { key = k, name = data()[k].name, second = SECOND[k] and true or false, full = (not SECOND[k]) and prim >= 2, trainer = pick }
    end
  end
  return out, prim
end
-- ---------- the window ----------
local win, view = nil, "ALL"
local LT = { { key = "gear", label = "Gear you can craft" }, { key = "step", label = "What to craft now" }, { key = "colors", label = "Skill colours" }, { key = "chance", label = "Skill-up chance" }, { key = "mats", label = "Materials" }, { key = "source", label = "Where to get materials" }, { key = "keep", label = "Keep and sell advice" }, { key = "legacy", label = "Legacy points" }, { key = "next", label = "The step after this" }, { key = "total", label = "Total for the rank" }, { key = "trainer", label = "Next trainer step" } }
local function line(h, i, text, template)
  local lines = h.lines
  local fs = lines[i]
  if not fs then fs = h.body:CreateFontString(nil, "OVERLAY", template or "GameFontHighlightSmall"); fs:SetJustifyH("LEFT"); fs:SetWordWrap(true); lines[i] = fs end
  fs:SetFontObject(template or "GameFontHighlightSmall"); fs:SetWidth(h.lw or 446); fs:SetText(text); fs:Show()
  return fs
end
-- gear you can craft that beats what you wear: shown on the All page (every profession) and on a profession's own page (just that one)
local function qcol(q) local c = _G.ITEM_QUALITY_COLORS and _G.ITEM_QUALITY_COLORS[q or 1]; return c and c.hex or "|cffffffff" end
local function gearTip(b)
  local e = b.e; if not (e and GameTooltip) then return end
  GameTooltip:SetOwner(b, "ANCHOR_RIGHT")
  if not pcall(GameTooltip.SetHyperlink, GameTooltip, "item:" .. e.it) then GameTooltip:SetText(e.name) end
  GameTooltip:AddLine(" ")
  if e.learn then
    local L = e.learn
    GameTooltip:AddLine("You have not learned this recipe yet.", 1, .82, 0, true)
    GameTooltip:AddLine(("Learn it from %s%s for %s."):format(L.trainer or "a trainer", L.zone and (", " .. L.zone) or "", (L.cost or 0) > 0 and ((A.Money and A.Money(L.cost, "colour")) or tostring(L.cost)) or "free"), .8, .9, 1, true)
    if (L.skill or 0) > 0 then GameTooltip:AddLine(("Needs %s skill %d."):format(e.prof, L.skill), .7, .7, .75, true) end
  else GameTooltip:AddLine(("You already know this %s recipe."):format(e.prof), .6, .85, 1, true) end
  if e.reagents and #e.reagents > 0 then
    GameTooltip:AddLine("Materials", 1, .82, 0)
    for _, rg in ipairs(e.reagents) do
      local id, need = rg[1], rg[2]
      local it = A.ItemInfo(id); local nm = it and it.name or ("item " .. id)
      local hv = A.ItemCount(id)
      local ok = hv >= need
      GameTooltip:AddLine(("%s: %d/%d"):format(nm, hv, need), ok and .4 or 1, ok and 1 or .45, ok and .4 or .4)
      if not ok then
        local src = P.SrcText({ name = nm, id = id, vendor = P.VendorCost(id, nm) })
        if src then GameTooltip:AddLine("   where: " .. src, .7, .7, .75, true) end
      end
    end
  end
  if not e.learn then GameTooltip:AddLine("Mentor never crafts for you. Open the profession window to craft it.", .55, .55, .6, true) end
  GameTooltip:Show()
end
local function gearRow(h, i, e, y, only)
  h.gb = h.gb or {}
  local b = h.gb[i]
  if not b then
    b = CreateFrame("Button", nil, h.body); b:SetHeight(20)
    b.hl = b:CreateTexture(nil, "HIGHLIGHT"); b.hl:SetAllPoints(); b.hl:SetColorTexture(1, 1, 1, .08)
    b.ic = b:CreateTexture(nil, "ARTWORK"); b.ic:SetSize(18, 18); b.ic:SetPoint("LEFT", 2, 0); b.ic:SetTexCoord(.07, .93, .07, .93)
    b.tx = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); b.tx:SetPoint("LEFT", b.ic, "RIGHT", 6, 0); b.tx:SetJustifyH("LEFT"); b.tx:SetWordWrap(false)
    b:SetScript("OnEnter", gearTip)
    b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    h.gb[i] = b
  end
  b.e = e
  local _, _, _, _, tex = A.ItemFast(e.it)
  b.ic:SetTexture(tex or P.Icon(e.profKey or "TAILORING"))
  local slot = e.loc and _G[e.loc] or nil
  local gain = e.empty and "empty slot" or ("+" .. math.floor((e.pct or 0) + .5) .. "%")
  local st = e.learn and ("|cffffd24dlearn: " .. (((e.learn.cost or 0) > 0 and A.Money) and A.Money(e.learn.cost, "colour") or "free") .. "|r") or e.n > 0 and ("|cff60e070make " .. e.n .. " now|r") or ("|cffff7060missing " .. table.concat(e.lack or { "materials" }, ", ", 1, math.min(2, #(e.lack or { 1 }))) .. "|r")
  b:SetWidth((h.lw or 446) - 6); b.tx:SetWidth((h.lw or 446) - 36)
  b.tx:SetText(("%s%s|r  %s%s  %s%s"):format(qcol(e.q), e.name, slot and (slot .. " ") or "", gain, only and "" or ("|cff9a9a9a" .. e.prof .. "|r  "), st))
  b:ClearAllPoints(); b:SetPoint("TOPLEFT", 2, y); b:Show()
end
-- gear you can craft that beats what you wear: shown on the All page (every profession) and on a profession's own page (just that one)
local function gearLines(h, put, only, take)
  if not W.LineOn("professions", "gear") then return end
  -- 5.0.422: only professions that make wearable gear show the line (Cooking, First Aid, Mining... do not)
  local MAKERS = { TAILORING = true, LEATHERWORKING = true, BLACKSMITHING = true, ENGINEERING = true, JEWELCRAFTING = true }
  if only then
    local any; for k in pairs(MAKERS) do local g = data()[k]; if g and g.name == only then any = true end end
    if not any then return end
  else
    local any; for _, e in ipairs(P.Have()) do if MAKERS[e.key] then any = true end end
    if not any then return end
  end
  if not (ns.Modules.IsOn("crafts") and ns.Modules.Load) then put("Gear you can craft: turn on Craftable now to see it.", "GameFontDisableSmall", 6); return end
  ns.Modules.Load("crafts")
  local C = ns.Crafts; if not (C and C.Gear) then return end
  local list, seen, pending = C.Gear(only)
  put("Gear you can craft", "GameFontNormal", 4)
  if seen == 0 and #list == 0 then put("Open each profession window once so Mentor can read what it makes. Visit a profession trainer to see what you could learn.", "GameFontDisableSmall", 6, 2); return end
  if #list == 0 then put(pending > 0 and "Reading item data..." or "Nothing you can make beats what you wear right now.", "GameFontDisableSmall", 6, 1)
  else
    for i, e in ipairs(list) do
      if i > 8 then put(("and %d more"):format(#list - 8), "GameFontDisableSmall", 4); break end
      gearRow(h, i, e, take(22), only)
    end
    take(4)
  end
  if pending > 0 and not h.gearTry then h.gearTry = true; ns.Sched.After(1.5, function() h.gearTry = nil; if h.inline and ns.Settings.Layout then pcall(ns.Settings.Layout) else ns.Ev.Coalesce("profspaint", 0.4, function() P.Paint() end) end end) end
end
local function paintTiles(h)
  if h.inline then local have = P.Have(); h.have = have; local f2 = false; for _, e in ipairs(have) do if e.key == view then f2 = true end end if not f2 then view = "ALL" end return end
  local have = P.Have(); h.have = have
  local list = { { key = "ALL", name = "All professions", icon = I .. "INV_Misc_Book_09" } }
  for _, h in ipairs(have) do list[#list + 1] = { key = h.key, name = h.name .. " " .. h.rank .. "/" .. h.max, icon = I .. (ICON[h.key] or "INV_Misc_QuestionMark") } end
  local found = false
  for _, e in ipairs(list) do if e.key == view then found = true end end
  if not found then view = "ALL" end
  for i, e in ipairs(list) do
    local b = h.tiles[i]
    if not b then
      b = CreateFrame("Button", nil, h.body); b:SetSize(34, 34)
      b.edge = W.fill(b, "BACKGROUND", { 1, 1, 1 }, .15); b.edge:SetAllPoints()
      b.t = b:CreateTexture(nil, "ARTWORK"); b.t:SetPoint("TOPLEFT", 2, -2); b.t:SetPoint("BOTTOMRIGHT", -2, 2); b.t:SetTexCoord(.07, .93, .07, .93)
      b:SetScript("OnClick", function(s) view = s.key; P.Paint() end)
      b:SetScript("OnEnter", function(s) if GameTooltip then GameTooltip:SetOwner(s, "ANCHOR_BOTTOM"); GameTooltip:SetText(s.label or ""); GameTooltip:AddLine("Click to open this page.", .7, .7, .75); GameTooltip:Show() end end)
      b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
      h.tiles[i] = b
    end
    b.key, b.label = e.key, e.name; b.t:SetTexture(e.icon)
    b.edge:SetColorTexture(e.key == view and .45 or 1, e.key == view and .6 or 1, e.key == view and 1 or 1, e.key == view and .9 or .15)
    b:ClearAllPoints(); b:SetPoint("TOPLEFT", (i - 1) * 38, 0); b:Show()
  end
  for i = #list + 1, #h.tiles do h.tiles[i]:Hide() end
end
function P.Paint(h)
  h = h or win
  if not h or (not h.inline and not h:IsShown()) then return end
  paintTiles(h)
  for _, fs in ipairs(h.lines) do fs:Hide() end
  for _, b in ipairs(h.tb) do b:Hide() end
  h.bands = h.bands or {}; local nb = 0; for _, t in ipairs(h.bands) do t:Hide() end
  local n, y = 0, h.inline and -2 or -44
  local function put(text, template, gap, minLines)
    if template == "GameFontNormal" and not h.inline then      -- 5.0.828: a heading sits on a band in the accent colour
      if y < -44 then y = y - 5 end
      nb = nb + 1; local t = h.bands[nb]; if not t then t = h.body:CreateTexture(nil, "BACKGROUND", nil, 2); t:SetHeight(22); h.bands[nb] = t end
      local ar, ag, ab = ns.Theme.C("accent"); W.Grad(t, "H", ar, ag, ab, .28, ar, ag, ab, 0); t:ClearAllPoints(); t:SetPoint("TOPLEFT", -4, y + 4); t:SetPoint("RIGHT", h.body, "RIGHT", -2, 0); t:Show()
    end
    n = n + 1; local fs = line(h, n, text, template); if template == "GameFontNormal" then fs:SetTextColor(ns.Theme.C("accent")) else fs:SetTextColor(ns.Theme.C((template or ""):find("Disable") and "dim" or "text")) end; fs:ClearAllPoints(); fs:SetPoint("TOPLEFT", 2, y)
    y = y - math.max(minLines and (minLines * 12) or 12, tonumber(fs:GetStringHeight()) or 14) - (gap or 4)
  end
  local function take(hh) local yy = y; y = y - hh; return yy end
  for _, b in ipairs(h.gb or {}) do b:Hide() end
  if h.lb then h.lb:Hide() end
  for _, b in ipairs(h.mb or {}) do b:Hide() end
  if not P.Available() then put("The profession data could not be loaded.", "GameFontDisable") end
  if #h.have == 0 then put("This character has no profession yet. Learn one from a trainer and it appears here.", "GameFontDisable")
  elseif view == "ALL" then
    if not h.inline then put("Your professions", "GameFontNormal", 6) end
    for _, h in ipairs(h.inline and {} or h.have) do      -- on the menu page the tiles above already say this
      local cur = P.Current(h.key, h.rank, h.max)
      local what = "All done for now."
      if cur and cur.train then what = ("%s at skill %d."):format(P.TrainVerb(h.key, cur), cur.at)
      elseif cur then what = ("Craft %s (%d more)."):format(cur.r, P.Remaining(cur, h.rank)) end
      put(("|cffffffff%s|r  %d/%d   |cff9a9a9a%s|r"):format(h.name, h.rank, h.max, what), nil, 6)
    end
    if W.LineOn("professions", "legacy") and ns.ProfLegacy then      -- what your Legacy points change, for every profession (5.0.704)
      local PL, wo, first = ns.ProfLegacy, nil, true; local study
      for _, e in ipairs(h.have) do
        local o = PL.Advice(e.key, e.rank)
        if o then
          wo = o.rank
          if first then first = false; put("Legacy  |cffffffffWorking Overtime " .. (wo and (wo .. "/5") or "?") .. "|r", "GameFontNormal", 6) end
          if o.act then put(("|cffffffff%s|r  |cff60d060%s|r   |cff9a9a9a%s|r"):format(e.name, o.act, o.actB), nil, 6)
          elseif (o.saved or 0) > 0 then put(("|cffffffff%s|r  |cff9a9a9a%s%d fewer crafts|r"):format(e.name, (wo or 0) > 0 and "" or "5/5 would save ", o.saved), nil, 6) end
        end
      end
      if not first and not wo then put("Your points could not be read. Set them in Planner settings: Legacy.", "GameFontDisableSmall", 6) end
      if PL.Study() then put("|cff60d060Cast Dedicated Study: +1 skill is ready.|r", nil, 6) end
    end
    gearLines(h, put, nil, take)
  else
    local g, rank, max = data()[view], P.Skill(view)
    if not (g and rank) then view = "ALL"; return P.Paint(h) end
    put(("%s  %d/%d"):format(g.name, rank, max), "GameFontNormal", 6)
    gearLines(h, put, g.name, take)
    local cur = P.Current(view, rank, max)
    if not cur then put("Nothing left in the plan for your current skill range.", "GameFontDisable")
    elseif cur.train then
      if W.LineOn("professions", "trainer") then
        put(("Time to train: |cffffd100%s|r. Needs skill %d, character level %d, costs %s."):format(cur.train, cur.at, cur.lvl or 0, cur.cost or "?"), nil, 6)
        local rk = cur.train:match("^(%a+)")
        local src = P.Source(view, rk)
        local ts = P.Trainers(view, rk)
        if src then
          put(P.SourceText(src, g.name, rk), "GameFontDisableSmall", 6)
          ts = { { name = src.npc[1], zone = src.npc[3], where = src.npc[5] } }
        elseif ts[1] and ts[1].listedAs then
          put(("No %s trainer is listed for %s, so these are the nearest %s trainers. Ask there or in a capital city: %s trainers are not confirmed for WoW Forever."):format(rk, g.name, ts[1].listedAs, rk), "GameFontDisableSmall", 6)
        elseif #ts == 0 then put("No trainer is listed for your faction and this rank. Ask in a capital city.", "GameFontDisableSmall", 6) end
        for i, t in ipairs(ts) do
          if i > 4 then break end
          local b = h.tb[i]
          if not b then
            b = CreateFrame("Button", nil, h.body); b:SetHeight(16); b:SetWidth((h.lw or 446) - 6)
            b.hl = b:CreateTexture(nil, "HIGHLIGHT"); b.hl:SetAllPoints(); b.hl:SetColorTexture(1, 1, 1, .08)
            b.tx = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); b.tx:SetPoint("LEFT", 4, 0)
            b:SetScript("OnClick", function(s) if s.t then P.LeadTrainer(s.t) end end)
            b:SetScript("OnEnter", function(s) if GameTooltip then GameTooltip:SetOwner(s, "ANCHOR_RIGHT"); GameTooltip:SetText(s.t and s.t.name or ""); GameTooltip:AddLine("Click: lead me there (arrow and map pin).", .4, 1, .4); GameTooltip:Show() end end)
            b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
            h.tb[i] = b
          end
          b.t = t; b.tx:SetText(("%s - %s (%s)"):format(t.name, t.zone, t.where or "?")); b:ClearAllPoints(); b:SetPoint("TOPLEFT", 2, y); b:Show(); y = y - 18
        end
      end
    else
      if W.LineOn("professions", "step") then
        put(("Craft |cffffd100%s|r  x%d  (skill %d to %d)"):format(cur.r, P.Remaining(cur, rank), math.max(rank, cur.f), cur.t), nil, 4)
        if W.LineOn("professions", "legacy") and ns.ProfLegacy then for _, l in ipairs(ns.ProfLegacy.Lines(view, rank)) do put(l.a .. (l.b and ("   " .. l.b) or ""), nil, 4) end end
        if cur.note and cur.note ~= "" and not P.RecipeDone(cur) then put(cur.note, "GameFontDisableSmall", 4)
        elseif cur.learn == "pattern" then put("You need to learn this pattern first (a vendor sells it).", "GameFontDisableSmall", 4) end
        -- 5.0.422: where to learn it, as a clickable line (an arrow leads you to the vendor or trainer)
        local O = ns.ProfOverlays
        local ll, go; if O and O.LearnLine then ll, go = O.LearnLine(view, cur, rank) end      -- 5.0.441: 'a and f()' kept only the text, so the arrow line never showed
        if ll and not go then put("|cffff8866Learn:|r " .. ll, "GameFontDisableSmall", 4) end
        if ll and go then
          local b = h.lb
          if not b then
            b = CreateFrame("Button", nil, h.body); b:SetHeight(16)
            b.hl = b:CreateTexture(nil, "HIGHLIGHT"); b.hl:SetAllPoints(); b.hl:SetColorTexture(1, 1, 1, .08)
            b.tx = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); b.tx:SetPoint("LEFT", 4, 0)
            b:SetScript("OnClick", function(sf) if sf.go then pcall(sf.go) end end)
            b:SetScript("OnEnter", function(sf) if GameTooltip then GameTooltip:SetOwner(sf, "ANCHOR_RIGHT"); GameTooltip:SetText("Find it", 1, 1, 1); GameTooltip:AddLine("Click: an arrow leads you there.", .8, .8, .8, true); GameTooltip:Show() end end)
            b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
            h.lb = b
          end
          b:SetWidth((h.lw or 446) - 6); b.go = go
          b.tx:SetText("|cffff8866Learn:|r |cff66aaff" .. ll .. "|r")
          b:ClearAllPoints(); b:SetPoint("TOPLEFT", 2, y); b:Show(); y = y - 20
        end
      end
      if W.LineOn("professions", "colors") then put(colorsText(cur), "GameFontDisableSmall", 8) end
      if W.LineOn("professions", "mats") then
        put("Materials", "GameFontNormalSmall", 3)
        local needs = P.Needs(view, rank, max)
        h.mb = h.mb or {}
        for i2, b2 in ipairs(h.mb) do b2:Hide() end
        for mi, e in ipairs(needs) do
          local color = e.lack > 0 and "|cffff7060" or "|cff60e070"
          local b = h.mb[mi]
          if not b then
            b = CreateFrame("Button", nil, h.body); b:SetHeight(18)
            b.hl = b:CreateTexture(nil, "HIGHLIGHT"); b.hl:SetAllPoints(); b.hl:SetColorTexture(1, 1, 1, .08)
            b.ic = b:CreateTexture(nil, "ARTWORK"); b.ic:SetSize(16, 16); b.ic:SetPoint("LEFT", 2, 0); b.ic:SetTexCoord(.07, .93, .07, .93)
            b.tx = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); b.tx:SetPoint("LEFT", b.ic, "RIGHT", 6, 0); b.tx:SetJustifyH("LEFT")
            b:SetScript("OnEnter", function(sf) local O2 = ns.ProfOverlays; if sf.id and O2 and O2.ItemTip then O2.ItemTip(sf, sf.id, sf.nm, sf.need) end end)
            b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
            h.mb[mi] = b
          end
          b.id, b.nm, b.need = e.id, e.name, e.need
          local O2 = ns.ProfOverlays; b.ic:SetTexture((e.id and O2 and O2.IconOf and O2.IconOf(e.id)) or "Interface\\Icons\\INV_Misc_QuestionMark")
          b:SetWidth((h.lw or 446) - 6); b.tx:SetWidth((h.lw or 446) - 36)
          b.tx:SetText(("%s%s   need %d, have %s%s%s"):format(e.for_ and "make first: " or "", e.name, e.need, e.have and (color .. e.have .. "|r") or "?", e.lack > 0 and (" |cffff7060(missing " .. e.lack .. ")|r") or "", e.vendor and ("  |cff9a9a9a" .. ((A.Money and A.Money(e.vendor, "colour")) or tostring(e.vendor)) .. " each|r") or ""))
          b:ClearAllPoints(); b:SetPoint("TOPLEFT", 2, y); b:Show(); y = y - 20
          if W.LineOn("professions", "source") and e.lack > 0 then put("where: " .. P.SrcText(e), "GameFontDisableSmall", 6) end
        end
        if W.LineOn("professions", "keep") then
          local _, idx = P.Current(view, rank, max)
          local keep, sell = P.Keep(view, idx, cur, needs)
          if #keep > 0 then put("|cffffcc33KEEP|r " .. table.concat(keep, ", ") .. " (a later step uses it)", "GameFontDisableSmall", 6)
          elseif sell then put(cur.r:find("^Enchant ") and "|cff9ad0ffON GEAR|r the finished enchant can be put on gear." or "|cff9ad0ffSELL|r or wear what you make; no later step needs it.", "GameFontDisableSmall", 6) end
        end
        if W.LineOn("professions", "next") then
          local _, idx = P.Current(view, rank, max); local nx = P.Next(view, idx)
          if nx then put("|cffffcc33NEXT|r " .. nx.r .. " (skill " .. (nx.f or "?") .. " to " .. (nx.t or "?") .. ")", "GameFontDisableSmall", 6) end
        end
        if W.LineOn("professions", "total") then
          local tot = P.Total(view, rank, max)
          if #tot > 0 then
            local t = {}
            for _, e in ipairs(tot) do t[#t + 1] = ("%d %s%s"):format(e.need, e.name, (e.have or 0) >= e.need and " ok" or (" (have " .. (e.have or 0) .. ")")) end
            put("|cffffcc33TOTAL|r for the rest of this rank: " .. table.concat(t, ", "), "GameFontDisableSmall", 6)
          end
        end
      end
    end
  end
  if h.inline then h.height = math.abs(y) + 6; return h.height end
  win.fullH = math.max(140, 40 + math.abs(y) + 24); win:Apply()
end
local function onChange() ns.Ev.Coalesce("profspaint", 0.4, function() P.Paint() end) end
-- the verb for a train step: a trainer teaches it, or on Forever the rank is a book or a quest
local function trainVerb(key, cur)
  local rank = cur.train and tostring(cur.train):match("^(%a+)")
  local src = rank and P.Source and P.Source(key, rank)
  if src then return (src.how == "book" and "Buy the book for " or "Do the quest for ") .. cur.train end
  return "Train " .. cur.train
end
P.TrainVerb = trainVerb
function P.WhatNow(h)   -- the one line the main window shows under a profession
  local cur = P.Current(h.key, h.rank, h.max)
  if not cur then return "Nothing left in the plan for your skill.", "done" end
  if cur.train then return ("%s at skill %d"):format(trainVerb(h.key, cur), cur.at), "train" end
  local k = data()[h.key].kind
  if k == "fish" or k == "gather" or k == "skin" then
    -- 5.0.810: a gathering step can reach past the cap of your rank; then the line stops at the cap and names the rank to train next
    local hmax, rank, verb = tonumber(h.max) or 0, tonumber(h.rank) or 0, k == "fish" and "Fish" or k == "skin" and "Skin" or "Gather"
    local nt = hmax > 0 and (tonumber(cur.t) or 0) > hmax and P.NextTrain(h.key, hmax) or nil
    if nt then
      local name = tostring(nt.train):match("^(%a+)") or tostring(nt.train); local need, lv = tonumber(nt.need) or nt.at, tonumber(_G.UnitLevel and A.Safe(_G.UnitLevel, "player")) or 0
      if lv < (tonumber(nt.lvl) or 0) then return ("%s to %d, %s at level %d"):format(verb, hmax, name, nt.lvl), k end
      if rank < need then return ("%s to %d, then train %s"):format(verb, need, name), k end
      return trainVerb(h.key, nt) .. " now", k
    end
    return ("%s to skill %d"):format(k == "fish" and "Fish" or k == "skin" and "Skin" or "Gather", tonumber(cur.t) or h.max), k end
  return ("Craft %s x%d"):format(cur.r, P.Remaining(cur, h.rank)), "craft"
end
function P.Open()
  if not win then
    win = W.New({ key = "professions", title = "Professions", w = 470, h = 300 })
    win.tiles = {}; win.tb = {}; win.have = {}; win.lines = {}; win.lineTypes = LT
    win:HookScript("OnHide", function() ns.Ev.Off("BAG_UPDATE_DELAYED", "profs"); ns.Ev.Off("SKILL_LINES_CHANGED", "profs") end)
    win:HookScript("OnShow", function() ns.Ev.On("BAG_UPDATE_DELAYED", "profs", onChange); ns.Ev.On("SKILL_LINES_CHANGED", "profs", onChange) end)
  end
  win:Show(); P.Paint()
end
-- the guide drawn on the main window's Professions page (no window): host = { body = a frame, lw = line width }; returns its height
function P.Inline(host, key)
  host.inline = true; host.lines = host.lines or {}; host.tb = host.tb or {}; host.tiles = host.tiles or {}; host.have = host.have or {}
  view = key or view
  return P.Paint(host) or 0
end
function P.View() return view end
function P.Toggle() if win and win:IsShown() then win:Hide() else P.Open() end end
function P.Preview()
  ns.Preview.Show("professions", "Professions preview", function(p)
    p:Box(0, 0, 300, 74, .09, .09, .12, .96); p:Icon(6, 6, 24, I .. "Trade_Tailoring"); p:Text(36, 6, "Tailoring  112/150", 1, 1, 1)
    p:Text(36, 24, "Craft Woolen Cape  x44", 1, .82, 0, 250); p:Text(36, 42, "Bolt of Woolen Cloth  need 44, have 12", .6, .9, .6, 250)
  end)
end
function P.Status()
  local t = {}; for _, h in ipairs(P.Have()) do t[#t + 1] = h.name .. " " .. h.rank .. "/" .. h.max end
  return ("data %s, professions: %s, page %s"):format(P.Available() and "loaded" or "NOT loaded", #t > 0 and table.concat(t, ", ") or "none", view)
end
ns.Mark("Professions/Professions")

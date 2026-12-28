-- Supplies and wrong stats (ported from the 4.6 Pop supply check and the 4.6 Reminders wrong-stats line).
-- Supplies card: food, water, ammo, bandages, class reagents, bag space and worn gear, shown when you open a vendor or step into an inn/city, and quietly kept up to date after bag changes.
-- Wrong stats: worn gear whose stats your class does not use, as a line on the Reminders card. Nothing is bought, swapped or equipped for you.
local ns = AzerothMentor5NS
local P = {}
ns.Supply = P
local S, A = ns.Settings, ns.Api
local function class() local _, c = A.Safe(_G.UnitClass, "player"); return A.Str(c) end
local function level() return A.Num(A.Safe(_G.UnitLevel, "player")) or 1 end
local I = "Interface\\Icons\\"
-- Classic item IDs (from the 4.6 supply data): { itemID, required level }
local D = {
  arrows = { 2512, 2515, 3030, 11285 }, bullets = { 2516, 2519, 3033, 11284 },
  reagents = {
    { "PRIEST", 17028, "Prayer of Fortitude", "Holy Candle", 5, 0 }, { "PRIEST", 17029, "Prayer of Fortitude", "Sacred Candle", 5, 60 },
    { "MAGE", 17031, "Teleport: Stormwind", "Rune of Teleportation", 3, 0 }, { "MAGE", 17032, "Portal: Stormwind", "Rune of Portals", 3, 0 }, { "MAGE", 17020, "Arcane Brilliance", "Arcane Powder", 10, 0 },
    { "ROGUE", 5140, "Vanish", "Flash Powder", 5, 0 }, { "SHAMAN", 17030, "Reincarnation", "Ankh", 1, 0 },
    { "DRUID", 17034, "Rebirth", "Maple Seed", 2, 0 }, { "DRUID", 17026, "Gift of the Wild", "Wild Thornroot", 5, 0 }, { "PALADIN", 17033, "Divine Intervention", "Symbol of Divinity", 1, 0 },
    { "WARLOCK", 6265, "Summon Voidwalker", "Soul Shard", 3, 0 },
  },
}
local ALT = { ["Rune of Teleportation"] = { "Teleport: Ironforge", "Teleport: Darnassus", "Teleport: Orgrimmar", "Teleport: Undercity", "Teleport: Thunder Bluff" },
  ["Rune of Portals"] = { "Portal: Ironforge", "Portal: Darnassus", "Portal: Orgrimmar", "Portal: Undercity", "Portal: Thunder Bluff" } }
local function known(name) local r = { A.Safe(ns.Api.Old.GetSpellInfo, name) }; return r[1] ~= nil end
local kinds = {}
-- "food", "drink", "both" or nil, read from the bag slot's own tooltip ("while eating" / "while drinking")
local function kindOf(id, bag, slot)
  if kinds[id] then return kinds[id] ~= "none" and kinds[id] or nil end
  local lines = A.ScanTooltip("bag", bag, slot)
  if type(lines) ~= "table" or #lines == 0 then return nil end
  local t = ""
  for _, l in ipairs(lines) do t = t .. " " .. tostring(l.text or "") .. " " .. tostring(l.rtext or "") end
  t = t:lower()
  local e, d = t:find("while eating"), t:find("while drinking")
  local k = (e and d) and "both" or d and "drink" or e and "food" or "none"
  kinds[id] = k
  return k ~= "none" and k or nil
end
function P.Counts()
  local food, drink, band, hadAmmo = 0, 0, 0, 0
  A.EachBagSlot(function(bag, slot, info)
    local f = { A.ItemFast(info.link) }
    local classID, subID = f[6], f[7]
    local cnt = tonumber(info.count) or 1
    if classID == 0 then
      local nm = tostring(info.link):match("%[(.-)%]") or ""
      if subID == 7 or nm:lower():find("bandage") then band = band + cnt
      elseif subID == 5 or subID == 0 then
        local k = kindOf(info.id, bag, slot)
        if k == "food" or k == "both" then food = food + cnt end
        if k == "drink" or k == "both" then drink = drink + cnt end
      end
    end
  end)
  return food, drink, band
end
local function ammoCount()
  local a, any = 0, false
  for _, list in ipairs({ D.arrows, D.bullets }) do for _, id in ipairs(list) do a = a + A.ItemCount(id); any = true end end
  return any and a or nil
end
local function bandagesPossible(have)
  if have > 0 then AzerothMentor5DB.m.supplyHadBandages = true; return true end
  if (AzerothMentor5DB.m or {}).supplyHadBandages then return true end
  for _, id in ipairs({ 3273, 3274, 7924, 10846, 27028 }) do if A.SpellKnown(id) then return true end end
  return false
end
-- the cheapest things to get rid of: grey junk first (its total is what a vendor pays), then the bag slots that hold the least value. Quest items, anything rare or better,
-- and anything that would be an upgrade or fill an empty slot are left out.
-- things never offered for deleting: fishing poles, profession tools, and (when you have a profession) trade goods and recipes
local TOOLS = { "Fishing Pole", "Mining Pick", "Skinning Knife", "Blacksmith Hammer", "Arclight Spanner", "Runed .* Rod", "Gnomish Army Knife", "Master Fishing Pole" }
local KEEPIDS = { [6948] = true, [6265] = true }     -- Hearthstone, Soul Shard
local function protected(link, name, classID, subID, hasProf)
  local iid = type(link) == "string" and tonumber(link:match("item:(%d+)"))
  if iid and KEEPIDS[iid] then return true end
  if name == "Hearthstone" or classID == 6 or classID == 5 or classID == 13 then return true end   -- also ammo, class reagents and keys
  if classID == 2 and subID == 20 then return true end                      -- fishing poles
  for _, t in ipairs(TOOLS) do if name:find(t) then return true end end
  if hasProf and (classID == 7 or classID == 9) then return true end        -- reagents and recipes for the professions you have
  return false
end
function P.Clear()
  local junk, cand = { n = 0, value = 0 }, {}
  local G = ns.Gear
  local hasProf = false
  do
    if ns.Load then pcall(ns.Load, "profs") end
    local PR = ns.Professions
    if PR and PR.Have then local ok, h = pcall(PR.Have); hasProf = ok and type(h) == "table" and #h > 0 end
  end
  A.EachBagSlot(function(bag, slot, info)
    local _, _, q, _, _, _, _, _, _, icon, sell, classID = A.Safe(ns.Api.Old.GetItemInfo, info.link)
    do      -- 5.0.386: the shared item lookup (the loot rows use it and price correctly); the bare global gave 0c for a Bogling Root worth 1s 48c
      local ii = A.ItemInfo(info.link)
      if ii then q = ii.quality; icon = ii.icon or icon; classID = ii.classID or classID; if (ii.sell or 0) > 0 then sell = ii.sell end end
    end
    q = tonumber(q) or info.quality or 1; sell = tonumber(sell) or 0
    local cnt = tonumber(info.count) or 1
    if q == 0 then junk.n = junk.n + 1; junk.value = junk.value + sell * cnt; return end
    if q >= 3 or classID == 12 then return end
    do
      local nm = type(info.link) == "string" and info.link:match("%[(.-)%]") or ""
      local fi = _G.C_Item and _G.C_Item.GetItemInfoInstant or ns.Api.Old.GetItemInfoInstant
      local okI, _, _, _, _, _, cID, sID = false
      if fi then okI, _, _, _, _, _, cID, sID = pcall(fi, info.link) end
      if protected(info.link, nm, tonumber(cID) or classID, tonumber(sID), hasProf) then return end
    end
    if G and G.Compare and (classID == 2 or classID == 4) then local ok, c = pcall(G.Compare, info.link); if ok and type(c) == "table" and (c.kind == "upgrade" or c.kind == "empty") then return end end
    cand[#cand + 1] = { bag = bag, slot = slot, link = info.link, name = type(info.link) == "string" and info.link:match("%[(.-)%]") or "Item", count = cnt, value = sell * cnt, icon = icon or info.icon }
  end)
  table.sort(cand, function(a, b) return a.value < b.value end)
  return junk, cand
end
function P.Rows()
  AzerothMentor5DB.m = AzerothMentor5DB.m or {}
  local rows, cl, lv = {}, class(), level()
  local function add(kind, text, tag, bad) rows[#rows + 1] = { type = kind, text = (bad and "|cffff6655" or "|cffffd060") .. tag .. ":|r " .. text } end
  local food, drink, band = P.Counts()
  if food < 5 then add("food", "Food: " .. food .. " left. Eat between fights to heal faster than resting.", food == 0 and "None" or "Low", food == 0) end
  local pt = A.Safe(_G.UnitPowerType, "player")
  if pt == 0 and cl ~= "WARRIOR" and drink < 5 then add("water", "Water: " .. drink .. " left. Drinking brings your mana back.", drink == 0 and "None" or "Low", drink == 0) end
  if cl == "HUNTER" then
    local a = ammoCount()
    if a and a < 100 then add("ammo", "Ammo: " .. a .. " left. Buy a stack at a weapon vendor.", a < 20 and "Almost out" or "Low", a < 20) end
  end
  if lv >= 10 and band < 3 and bandagesPossible(band) then add("bandages", "Bandages: " .. band .. " left. First Aid heals you free between fights.", "Low", false) end
  for _, r in ipairs(D.reagents) do
    if r[1] == cl and lv >= r[6] then
      local ok = known(r[3]); if not ok and ALT[r[4]] then for _, n in ipairs(ALT[r[4]]) do if known(n) then ok = true; break end end end
      if ok then local n = A.ItemCount(r[2]); if n < r[5] then add("reagents", r[4] .. ": " .. n .. " left.", n == 0 and "None" or "Low", n == 0) end end
    end
  end
  local C = ns.Checks
  if C and C.FreeSlots then
    local free = C.FreeSlots()
    if free <= 3 then
      add("bags", free .. " free. Sell junk or buy a bigger bag.", free == 0 and "Bag space full" or "Bag space low", free == 0)
      local ok, junk, list = pcall(P.Clear)      -- what to sell or delete first, and what it is worth
      if ok and type(junk) == "table" and junk.n > 0 then
        rows[#rows + 1] = { type = "bags", text = ("|cff9d9d9dJunk:|r %d item%s, %s at a vendor"):format(junk.n, junk.n == 1 and "" or "s", A.Money(junk.value, "colour")) }
      end
      if ok and type(list) == "table" then
        for i, e in ipairs(list) do if i > 4 then break end rows[#rows + 1] = { type = "bags", icon = e.icon, text = ("Free a slot: %s%s  %s"):format(e.name, e.count > 1 and (" x" .. e.count) or "", A.Money(e.value, "colour")), tip = { e.name, e.count > 1 and ("%d in the stack, worth %s"):format(e.count, A.Money(e.value, "colour")) or ("Worth %s to a vendor"):format(A.Money(e.value, "colour")), "The lowest value per bag slot. Quest items, upgrades and good items are left out." } } end
      end
    end
  end
  local d = C and C.Durability and C.Durability()
  if d and d < .5 then add("gear", ("worn gear at %d%%. A repair vendor fixes it for gold."):format(d * 100), "Repair", d < .25) end
  return rows
end
local LINES = { { key = "food", label = "Food" }, { key = "water", label = "Water" }, { key = "ammo", label = "Ammo" }, { key = "bandages", label = "Bandages" }, { key = "reagents", label = "Class reagents" }, { key = "bags", label = "Bag space" }, { key = "gear", label = "Repair" } }
function P.Card(force)
  if not (ns.Modules.IsOn("checks") and S.Get("checks", "supply")) then ns.Dock.Hide("supply"); return end
  local rows = P.Rows()
  if #rows == 0 then ns.Dock.Hide("supply"); return end
  local out = false; for _, r in ipairs(rows) do if tostring(r.text):find("^|cffff6655") then out = true end end      -- something is at none: the dock icon turns red
  ns.Dock.Show("supply", { tint = out and { 1, .4, .35 } or nil, stack = true, force = force, title = "Supplies", icon = I .. "INV_Misc_Bag_08", w = 340, rows = rows, nobadge = true, lineTypes = LINES,
    tip = "Food, water, ammo, bandages, class reagents, bag space and repair. It checks at vendors and inns and after bag changes. Right-click to snooze." })
end

-- ---------- wrong stats (a line on the Reminders card) ----------
local STATNAME = { STRENGTH = "Strength", AGILITY = "Agility", INTELLECT = "Intellect", SPIRIT = "Spirit", ATTACK_POWER = "Attack Power", SPELL_POWER = "Spell Power", SPELL_DAMAGE = "Spell Damage", HEALING = "Healing" }
local CASTER = { "INTELLECT", "SPIRIT", "SPELL_POWER", "SPELL_DAMAGE", "HEALING" }
local CLASSSTATS = {
  WARRIOR = { want = { "STRENGTH", "AGILITY", "ATTACK_POWER" }, wrong = CASTER }, ROGUE = { want = { "AGILITY", "STRENGTH", "ATTACK_POWER" }, wrong = CASTER },
  HUNTER = { want = { "AGILITY", "INTELLECT", "ATTACK_POWER" }, wrong = { "STRENGTH", "SPIRIT", "SPELL_POWER", "SPELL_DAMAGE", "HEALING" } },
  MAGE = { want = { "INTELLECT", "SPELL_POWER", "SPELL_DAMAGE", "SPIRIT" }, wrong = { "STRENGTH", "AGILITY", "ATTACK_POWER", "HEALING" } },
  WARLOCK = { want = { "INTELLECT", "SPELL_POWER", "SPELL_DAMAGE" }, wrong = { "STRENGTH", "AGILITY", "ATTACK_POWER", "SPIRIT", "HEALING" } },
  PRIEST = { want = { "INTELLECT", "SPIRIT", "SPELL_POWER", "HEALING" }, wrong = { "STRENGTH", "AGILITY", "ATTACK_POWER" } },
}
local function hasStat(stats, token) for k in pairs(stats) do if k:find(token, 1, true) then return true end end return false end
-- a plain function (the smoke test feeds it fake stats): bad, want name lists, or nil when fine or unknown. Hybrid classes are left alone.
function P.WrongStats(cl, stats)
  local def = CLASSSTATS[cl]; if not (def and type(stats) == "table" and next(stats)) then return nil end
  for _, t in ipairs(def.want) do if hasStat(stats, t) then return nil end end
  local bad, want = {}, {}
  for _, t in ipairs(def.wrong) do if hasStat(stats, t) then bad[#bad + 1] = STATNAME[t] end end
  if #bad == 0 then return nil end
  for _, t in ipairs(def.want) do want[#want + 1] = STATNAME[t] end
  return bad, want
end
local SLOT = { [1] = "Head", [2] = "Neck", [3] = "Shoulders", [5] = "Chest", [6] = "Waist", [7] = "Legs", [8] = "Feet", [9] = "Wrists", [10] = "Hands", [11] = "Ring", [12] = "Ring", [13] = "Trinket", [14] = "Trinket", [15] = "Back", [16] = "Main hand", [17] = "Off hand" }
-- the best item in your bags for this slot (as the 4.6 line named it), by the gear compare; nil when there is none or the compare is not available
local function bagFix(slot)
  if not (ns.Load("items") and ns.Gear and ns.Gear.Compare) then return nil end
  local best, bestPct, bestName
  A.EachBagSlot(function(_, _, info)
    local ok, c = pcall(ns.Gear.Compare, info.link)
    if ok and type(c) == "table" and (c.kind == "upgrade" or c.kind == "empty") and (c.slot == slot or (slot == 12 and c.slot == 11) or (slot == 11 and c.slot == 12)) then
      local pc = c.kind == "empty" and 1e9 or (c.pct or 0)
      if not bestPct or pc > bestPct then best, bestPct, bestName = info.link, pc, tostring(info.link):match("%[(.-)%]") end
    end
  end)
  if not best then return nil end
  return bestName, (bestPct and bestPct < 1e8) and math.floor(bestPct + .5) or nil
end
function P.StatRows(rows)
  local cl = class(); if not CLASSSTATS[cl] then return end
  local fn = (_G.C_Item and _G.C_Item.GetItemStats) or _G.GetItemStats; if not fn then return end
  for _, slot in ipairs({ 1, 2, 3, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17 }) do
    local link = A.Safe(_G.GetInventoryItemLink, "player", slot)
    if type(link) == "string" then
      local bad, want = P.WrongStats(cl, A.Safe(fn, link))
      if bad then
        local fix, pct = bagFix(slot)
        rows[#rows + 1] = { type = "stats", text = ("|cffff6655Wrong stats:|r %s: %s (%s). %s wants %s. %s"):format(SLOT[slot] or ("slot " .. slot), link:match("%[(.-)%]") or "item", table.concat(bad, ", "), (cl:lower():gsub("^%l", string.upper)), table.concat(want, ", "),
          fix and ("Better in your bags: " .. fix .. (pct and (" (about " .. pct .. "% better)") or "") .. ".") or "Nothing in your bags fits better yet.") }
      end
    end
  end
end

-- ---------- when to look: opening a vendor, resting in an inn or city, and after a burst of bag changes ----------
ns.Ev.Login("supply", function()
  local function on() return ns.Modules.IsOn("checks") and S.Get("checks", "supply") end
  ns.Ev.On("MERCHANT_SHOW", "supply", function() if on() then P.Card() end end)
  ns.Ev.On("PLAYER_UPDATE_RESTING", "supply", function() if on() and A.Yes(_G.IsResting) then ns.Sched.After(2, function() P.Card() end) end end)
  ns.Ev.On("BAG_UPDATE_DELAYED", "supply", function() if on() then ns.Ev.Coalesce("supply", 2, function() P.Card() end) end end)
  if on() then ns.Sched.After(9, function() P.Card() end) end
end)
function P.Report()
  local f, d, b = P.Counts()
  local rows = P.Rows()
  local L = { ("Supplies: food %d, drink %d, bandages %d, ammo %s; %d line(s) shown"):format(f, d, b, tostring(ammoCount()), #rows) }
  for _, r in ipairs(rows) do L[#L + 1] = "  " .. r.type .. ": " .. r.text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "") end
  local sr = {}; P.StatRows(sr); L[#L + 1] = "Wrong-stats lines: " .. #sr
  return table.concat(L, "\n")
end
ns.Mark("Helpers/Supply")

-- VendorLookup: who sells an item, nearest first. Seed list (ForeverDB.net, QuestieDB, VMaNGOS; see the data folder header) loads only when a lookup is asked for.
-- Vendors you open yourself are remembered and win over the seed: a vendor you opened that does not sell the item is hidden. Nothing is bought or targeted for you.
local ns = AzerothMentor5NS
local V = {}
ns.Vendors = V
local S, A = ns.Settings, ns.Api
local DB, byName
local function db() if DB then return DB end ns.Load("vendordata"); DB = ns.VendorItemsDB; return DB end
local function learned() AzerothMentor5DB.m = AzerothMentor5DB.m or {}; local d = AzerothMentor5DB.m.vendorStock or {}; AzerothMentor5DB.m.vendorStock = d; return d end
local function nameIndex()
  if byName then return byName end
  byName = {}
  local D = db(); if not D then return byName end
  for id, it in pairs(D.items or {}) do if it.n then byName[it.n] = id end end
  return byName
end
local mapNames = {}
local function mapName(id)
  if not id then return "?" end
  if mapNames[id] == nil then
    local i = _G.C_Map and C_Map.GetMapInfo and A.Safe(C_Map.GetMapInfo, id)
    mapNames[id] = (type(i) == "table" and A.Str(i.name)) or false
  end
  return mapNames[id] or ("map " .. tostring(id))
end
function V.Available() return db() ~= nil end
-- vendors that sell an item (name or item id): { { npc, name, title, zone, place, x, y, conf, d, price }, ... } nearest and surest first
function V.For(ref, limit)
  local D = db()
  local id = type(ref) == "number" and ref or (D and nameIndex()[ref])
  local it = D and id and D.items and D.items[id]
  if not (it and it.v) then return V.FromFDB(id, limit) end
  local fac = A.Safe(_G.UnitFactionGroup, "player")
  local here = _G.C_Map and C_Map.GetBestMapForUnit and A.Safe(C_Map.GetBestMapForUnit, "player")
  local px, py
  if here and C_Map.GetPlayerMapPosition then local p = A.Safe(C_Map.GetPlayerMapPosition, here, "player"); if type(p) == "table" and p.GetXY then px, py = p:GetXY(); if px then px, py = px * 100, py * 100 end end end
  local seen = learned()
  local out = {}
  for npc, conf in pairs(it.v) do
    local n = D.npcs and D.npcs[npc]
    if n and n.m and (n.f == "B" or n.f == "N" or not fac or (fac == "Alliance" and n.f ~= "H") or (fac == "Horde" and n.f ~= "A")) then
      local st = seen[npc]
      if st and not st[id] then conf = nil elseif st then conf = 0 end      -- opened by you: it does not sell it / it does
      if conf then
        local d = 1e6
        if n.m == here and px and n.x and n.y then d = math.sqrt((n.x - px) ^ 2 + (n.y - py) ^ 2) elseif n.m == here then d = 5e5 end
        out[#out + 1] = { npc = npc, name = n.n, title = n.t, zone = mapName(n.m), place = n.sz, x = n.x, y = n.y, conf = conf, d = d, price = it.p, map = n.m }
      end
    end
  end
  table.sort(out, function(a, b)
    if (a.d < 1e5) ~= (b.d < 1e5) then return a.d < 1e5 end
    if a.d ~= b.d and a.d < 1e5 then return a.d < b.d end
    if a.conf ~= b.conf then return a.conf < b.conf end
    return a.npc < b.npc
  end)
  if limit then for i = #out, limit + 1, -1 do out[i] = nil end end
  return out
end
-- 5.0.350: what one vendor sells, from the seed list (and what you saw when you opened it). { { id, name, price, cat }, ... } dearest first, and the total.
local sellsCache = {}
function V.Sells(npc)
  if sellsCache[npc] then return sellsCache[npc].list, sellsCache[npc].total end
  local D = db(); if not (D and D.items) then return nil, 0 end
  local seen = learned()[npc]
  local list = {}
  for id, it in pairs(D.items) do
    local conf = it.v and it.v[npc]
    if conf and not (seen and not seen[id]) then list[#list + 1] = { id = id, name = it.n, price = tonumber(it.p) or 0, cat = it.cat } end
  end
  table.sort(list, function(a, b) if a.price ~= b.price then return a.price > b.price end return a.id < b.id end)
  sellsCache[npc] = { list = list, total = #list }
  return list, #list
end
-- the seed list has no entry for this item: ForeverDB's vendor list (who sells it, where) stands in
function V.FromFDB(id, limit)
  local F = ns.FDB; if not (id and F and F.Db()) then return {} end      -- 5.0.621: only when already loaded. This ran from tooltips, overlays and the quest shopping list, and loading it there froze the game.
  local list = F.Vendors(id); if type(list) ~= "table" then return {} end
  local here = _G.C_Map and C_Map.GetBestMapForUnit and A.Safe(C_Map.GetBestMapForUnit, "player")
  local out = {}
  for _, npc in ipairs(list) do
    local nm = F.Npc(npc)
    local m, x, y = F.Where("c", npc)
    if nm and m then out[#out + 1] = { npc = npc, name = nm, zone = mapName(m), x = x, y = y, conf = 2, d = (m == here) and 5e5 or 1e6, map = m } end
  end
  table.sort(out, function(a, b) if (a.d < 1e5) ~= (b.d < 1e5) then return a.d < b.d end return a.npc < b.npc end)
  if limit then for i = #out, limit + 1, -1 do out[i] = nil end end
  return out
end
-- 5.0.431: search by name: vendors (NPCs) and items a vendor sells. Only runs when you type 3+ letters in Mentor's search.
function V.Find(q, limit)
  q = (q or ""):lower(); limit = limit or 6
  local out = {}
  if #q < 3 then return out end
  local D = db(); if not (D and D.npcs) then return out end
  local sells = {}
  for npc, n in pairs(D.npcs) do
    if n.n and n.m and n.n:lower():find(q, 1, true) then
      out[#out + 1] = { kind = "npc", npc = npc, name = n.n, title = n.t, zone = mapName(n.m), place = n.sz, x = n.x, y = n.y, map = n.m }
      if #out >= limit then break end
    end
  end
  local items = 0
  for id, it in pairs(D.items or {}) do
    if it.n and it.n:lower():find(q, 1, true) then
      local v = V.For(id, 1)[1]
      out[#out + 1] = { kind = "item", id = id, name = it.n, price = it.p, v = v }
      items = items + 1; if items >= limit then break end
    end
  end
  return out
end
function V.Line(v)
  return ("%s - %s%s (%.1f, %.1f)%s"):format(v.name, v.zone, v.place and (", " .. v.place) or "", v.x or 0, v.y or 0, v.conf == 2 and " - older list, may differ" or "")
end
-- learn what each vendor you open really sells (the vendor module's MERCHANT_SHOW reaches this)
function V.OnEvent(ev)
  if ev ~= "MERCHANT_SHOW" or not ns.Modules.IsOn("vendor") then return end
  local g = A.Safe(_G.UnitGUID, "npc"); if type(g) ~= "string" or A.IsSecret(g) then return end
  local kind, _, _, _, _, id = strsplit("-", g); id = tonumber(id); if kind ~= "Creature" or not id then return end
  local n = tonumber((A.Safe(_G.GetMerchantNumItems))) or 0
  local st = {}
  for i = 1, math.min(n, 150) do
    local link = A.Safe(_G.GetMerchantItemLink, i)
    local itemID = type(link) == "string" and tonumber(link:match("item:(%d+)"))
    if itemID then st[itemID] = true end
  end
  if next(st) then learned()[id] = st end
end
-- the quest items you still need, with where to buy them (for the card and the tooltip)
function V.QuestShop()
  local want = ns.QuestBuy and ns.QuestBuy.Wanted() or {}
  local rows = {}
  for item, w in pairs(want) do
    local v = V.For(item, 1)[1]
    if v then rows[#rows + 1] = { item = item, need = w.need, quest = w.quest, v = v } end
  end
  table.sort(rows, function(a, b) if a.v.d ~= b.v.d then return a.v.d < b.v.d end return a.item < b.item end)
  return rows
end
-- 5.0.429: a card with what one vendor sells (from the seed list), opened from anywhere, even far from the vendor
function V.Open(v)
  if not (v and v.npc) then return end
  local list, total = V.Sells(v.npc)
  local rows = { { type = "head", text = ("%s - %s%s"):format(v.name or "Vendor", v.zone or "?", v.place and (", " .. v.place) or "") } }
  if not list or #list == 0 then rows[#rows + 1] = { type = "buy", text = "Nothing known yet. Open this vendor once and Mentor remembers it." }
  else
    for i, it in ipairs(list) do
      if i > 14 then rows[#rows + 1] = { type = "buy", text = ("+ %d more"):format(total - 14) }; break end
      local ic = it.id and ((_G.C_Item and C_Item.GetItemIconByID and A.Safe(C_Item.GetItemIconByID, it.id)) or (ns.Api.Old.GetItemIcon and A.Safe(ns.Api.Old.GetItemIcon, it.id)))
      rows[#rows + 1] = { type = "buy", icon = ic, text = ("%s  |cffa8adb8%s|r"):format(it.name or ("item " .. it.id), (it.price or 0) > 0 and A.Money(it.price, "icons") or "") }
    end
  end
  rows[1].click = function()
    if not (ns.Places and ns.Places.Lead) then ns.Load("world") end
    if ns.Places and ns.Places.Lead and v.map and v.x and v.y then ns.Places.Lead({ label = v.name, map = v.map, get = function() return v.x, v.y end }) end
  end
  rows[1].clickTip = "Click: an arrow leads you there."
  ns.Dock.Show("vendorshop", { force = true, title = v.name or "Vendor", icon = "Interface\\Icons\\INV_Misc_Coin_01", w = 340, rows = rows,
    tip = "What this vendor sells, from the saved vendor list. Right-click to snooze.", lineTypes = { { key = "buy", label = "Items" } } })
end
function V.Card(force)
  if not ns.Modules.IsOn("vendor") or (not force and S.Get("vendor", "lookup") == false) then return end
  local rows, list = {}, V.QuestShop()
  for i, r in ipairs(list) do
    if i > 6 then rows[#rows + 1] = { type = "more", text = ("+ %d more"):format(#list - 6) }; break end
    rows[#rows + 1] = { type = "buy", text = ("%s (%d) for %s: |cff9a9a9a%s|r"):format(r.item, r.need, tostring(r.quest), V.Line(r.v)) }
  end
  if #rows == 0 then if not force then return end rows[1] = { type = "none", text = "No quest in your log needs an item a vendor sells." } end
  ns.Dock.Show("vendorlookup", { force = force == true, title = "Vendors", icon = "Interface\\Icons\\INV_Misc_Coin_01", w = 380, rows = rows,
    tip = "Quest items you still need that a vendor sells, with the nearest vendor. Right-click to snooze.", lineTypes = { { key = "buy", label = "Items" } } })
end
-- item tooltip: who sells it, for an item a quest in your log still needs
ns.Tips.Add("item", "vendorlookup", function(tt, data, out)
  if not ns.Modules.IsOn("vendor") or S.Get("vendor", "lookup") == false then return end
  local link = data and data.link; if type(link) ~= "string" then return end
  local info = A.ItemInfo(link); if not (info and info.name) then return end
  local want = ns.QuestBuy and ns.QuestBuy.Wanted() or {}; if not want[info.name] then return end
  local v = V.For(info.name, 1)[1]; if not v then return end
  ns.Tips.Line(out, "Mentor: sold by " .. V.Line(v), nil, .3, 1, .4)
end, 70)
function V.Preview()
  ns.Preview.Show("vendor", "Where to buy preview", function(p)
    p:Box(0, 0, 330, 54, .09, .09, .12, .96); p:Icon(6, 6, 24, "Interface\\Icons\\INV_Misc_Coin_01"); p:Text(36, 6, "Where to buy", 1, 1, 1)
    p:Text(36, 24, "Rough Blasting Powder (4): Sample Vendor - Dun Morogh", .3, 1, .4, 290)
  end)
end
function V.Test() local v = V.For("Refreshing Spring Water", 2); ns.TestWin.Copy(("vendor data %s, %d vendors for Refreshing Spring Water%s"):format(V.Available() and "loaded" or "NOT loaded", #v, v[1] and (": " .. V.Line(v[1])) or "")) end
ns.Mark("Vendor/VendorLookup")

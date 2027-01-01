-- Worth: what a creature, a herb or ore node, a chest or a find is worth to you, from your own loot. Each time a loot window opens it writes down where the loot came from (the creature, the node,
-- the chest) and, a moment later, the coin that came with it; the items are priced at the Auction House price when Auctionator or TSM knows it, otherwise the vendor price. Nothing is read
-- between loots. Point at a creature or an object and its tooltip says what one is worth to you; the Worth window lists creatures, gathering, finds and zones, best first.
local ns = AzerothMentor5NS
local Wt = {}
ns.Worth = Wt
local S, A = ns.Settings, ns.Api
local function db() AzerothMentor5DB.m = AzerothMentor5DB.m or {}; local d = AzerothMentor5DB.m.worthData or {}; AzerothMentor5DB.m.worthData = d; d.src = d.src or {}; return d end
local function on() return ns.Modules.IsOn("worth") end
local CAP = 600
-- what the player was doing a moment ago (a gathering cast names its node): { kind, node, t }
local GATHER = { ["Mining"] = "mine", ["Herb Gathering"] = "herb", ["Skinning"] = "skin", ["Fishing"] = "fish", ["Opening"] = "open", ["Pick Lock"] = "open", ["Disarm Trap"] = "open", ["Salvaging"] = "open" }
local pending, last = nil, nil      -- last = { key, t }: the source of the newest loot, for the coin that follows
local function now() return (_G.GetTime and A.Num(A.Safe(_G.GetTime))) or 0 end
local function zone() local z = A.Str(A.Safe(_G.GetZoneText)); return (z and z ~= "") and z or "?" end
local function ahOf(link)
  local id = tonumber(tostring(link or ""):match("item:(%d+)")); if not id then return nil end
  local v
  if _G.Auctionator and _G.Auctionator.API and _G.Auctionator.API.v1 then local ok, r = pcall(_G.Auctionator.API.v1.GetAuctionPriceByItemID, "AzerothMentor5", id); if ok then v = tonumber(r) end end
  if not v and _G.TSM_API and _G.TSM_API.GetCustomPriceValue then local ok, r = pcall(_G.TSM_API.GetCustomPriceValue, "DBMarket", "i:" .. id); if ok then v = tonumber(r) end end
  return v and v > 0 and math.floor(v) or nil
end
local function worthOf(link) local i = link and A.ItemInfo(link); local ah = ahOf(link); local sell = i and i.sell or 0; return (ah and ah > sell) and ah or sell end
local function entry(key, kind, name)
  local d = db(); local e = d.src[key]
  if not e then local n = 0; for _ in pairs(d.src) do n = n + 1 end; if n >= CAP then return nil end e = { k = kind, n = 0, c = 0, v = 0, name = name, z = zone() }; d.src[key] = e end
  return e
end
function Wt.OnEvent(ev, a1, a2, a3, a4)
  if not on() then return end
  if Wt.PinHook and not Wt.pinHooked then pcall(Wt.PinHook) end
  if ev == "ZONE_CHANGED_NEW_AREA" then if Wt.Card then Wt.Card(0) end return end
  if ev == "LOOT_OPENED" then
    local guid = A.Str(A.Safe(_G.GetLootSourceInfo, 1))
    local kind, name
    local g = pending and (now() - pending.t) < 20 and pending or nil
    if g then kind, name = g.kind, g.node
    elseif guid and guid:find("^Creature") then kind = "mob"; local t = A.Str(A.Safe(_G.UnitGUID, "target")); name = (t == guid) and A.Str(A.Safe(_G.UnitName, "target")) or (A.Str(A.Safe(_G.UnitGUID, "mouseover")) == guid and A.Str(A.Safe(_G.UnitName, "mouseover")) or nil)
    elseif guid and guid:find("^GameObject") then kind = "open"; name = A.Str(A.Safe(_G.UnitName, "mouseover")) end
    if A.Yes(_G.IsFishingLoot) then kind, name = "fish", "Fishing" end
    if not (kind and name) then last = nil; return end
    local key = kind .. ":" .. name
    if kind == "fish" then key = "fish:" .. zone() end
    local e = entry(key, kind, name); if not e then last = nil; return end
    local worth = 0
    for slot = 1, math.min(tonumber(A.Num(A.Safe(_G.GetNumLootItems))) or 0, 40) do
      local link = _G.GetLootSlotLink and A.Safe(_G.GetLootSlotLink, slot)
      if type(link) == "string" then
        local _, _, qty = A.Safe(_G.GetLootSlotInfo, slot); qty = A.Num(qty) or 1
        worth = worth + worthOf(link) * math.max(1, qty)
      end
    end
    e.n = e.n + 1; e.v = e.v + worth; e.z = zone(); last = { key = key, t = now() }
    if (kind == "herb" or kind == "mine") and Wt.PinAdd then pcall(Wt.PinAdd, kind, name) end
  elseif ev == "CHAT_MSG_MONEY" then
    if not (last and now() - last.t <= 4 and type(a1) == "string") or A.IsSecret(a1) then return end
    local c = (tonumber(a1:match("(%d+) Gold")) or 0) * 10000 + (tonumber(a1:match("(%d+) Silver")) or 0) * 100 + (tonumber(a1:match("(%d+) Copper")) or 0)
    local e = db().src[last.key]; if e and c > 0 then e.c = e.c + c end
  elseif ev == "UNIT_SPELLCAST_SENT" then
    if a1 ~= "player" then return end
    local nm = A.Str(A.Safe(ns.Api.Old.GetSpellInfo, a4)) or (A.Safe(_G.C_Spell and _G.C_Spell.GetSpellName, a4)); local k = type(nm) == "string" and GATHER[nm]
    if k then pending = { kind = k, node = (k == "fish") and "Fishing" or A.Str(a2), t = now() } end
  end
end
local KIND = { mob = "Creatures", herb = "Herbs", mine = "Ore", skin = "Skinning", open = "Finds", fish = "Fishing" }
local function avg(e) return e.n > 0 and math.floor((e.c + e.v) / e.n + .5) or 0 end
-- the entries of a tab, best first: { key, e }
local function sorted(kinds)
  local out = {}
  for k, e in pairs(db().src) do if kinds[e.k] then out[#out + 1] = { k = k, e = e } end end
  table.sort(out, function(a, b) local x, y = avg(a.e), avg(b.e); if x ~= y then return x > y end return (a.e.name or "") < (b.e.name or "") end)
  return out
end
local TABS = { mob = { mob = true }, gather = { herb = true, mine = true, skin = true, fish = true }, finds = { open = true } }
local function tipFor(e)
  local n = math.max(1, e.n)
  return { e.name or "?", ("%d loot%s in %s"):format(e.n, e.n == 1 and "" or "s", e.z or "?"), "Coin per loot: " .. A.Money(math.floor(e.c / n + .5), "colour"), "Items per loot: " .. A.Money(math.floor(e.v / n + .5), "colour"), "Total: " .. A.Money(e.c + e.v, "colour") }
end
local rows = {}
function rows.mob() return Wt.TabRows("mob") end
function rows.gather() return Wt.TabRows("gather") end
function rows.finds() return Wt.TabRows("finds") end
function Wt.TabRows(tab)
  local out, list = {}, sorted(TABS[tab])
  for i, x in ipairs(list) do
    if i > 80 then break end
    local e = x.e
    out[#out + 1] = { a = (e.name or "?") .. (tab == "gather" and ("  |cff9a9a9a" .. (KIND[e.k] or "") .. "|r") or ""), b = ("%s  (%d)"):format(A.Money(avg(e), "colour"), e.n), tip = tipFor(e) }
  end
  return out
end
function rows.zones()
  local z = {}
  for _, e in pairs(db().src) do local t = z[e.z or "?"]; if not t then t = { n = 0, c = 0, v = 0 }; z[e.z or "?"] = t end t.n = t.n + e.n; t.c = t.c + e.c; t.v = t.v + e.v end
  local list = {}; for nm, t in pairs(z) do list[#list + 1] = { nm, t } end
  table.sort(list, function(a, b) local x, y = (a[2].c + a[2].v) / math.max(1, a[2].n), (b[2].c + b[2].v) / math.max(1, b[2].n); if x ~= y then return x > y end return a[1] < b[1] end)
  local out = {}
  for _, p in ipairs(list) do
    local t = p[2]; out[#out + 1] = { a = p[1], b = ("%s  (%d)"):format(A.Money(math.floor((t.c + t.v) / math.max(1, t.n) + .5), "colour"), t.n), tip = { p[1], ("%d loots"):format(t.n), "Coin: " .. A.Money(t.c, "colour"), "Items: " .. A.Money(t.v, "colour"), "Total: " .. A.Money(t.c + t.v, "colour") } }
  end
  return out
end

-- ---------- Here: what the creatures and chests of the zone you stand in are worth per kill or open. Your own collected loot where there is enough of it, ForeverDB for the rest;
-- items are priced like the rest of Worth (Auction House price when a price addon knows it, otherwise the vendor price). Built a few creatures per frame, only while the tab is open. ----------
local here = { key = nil, rows = nil, busy = false, tries = 0 }
local function zoneMap()
  local C = _G.C_Map; local m = C and C.GetBestMapForUnit and A.Num(A.Safe(C.GetBestMapForUnit, "player")); if not m then return nil end
  for _ = 1, 4 do
    local i = C.GetMapInfo and A.Safe(C.GetMapInfo, m)
    if type(i) == "table" and A.Num(i.mapType) and i.mapType > 3 and A.Num(i.parentMapID) and i.parentMapID > 0 then m = i.parentMapID else break end
  end
  return m
end
local function mapName(m) local i = _G.C_Map and _G.C_Map.GetMapInfo and A.Safe(_G.C_Map.GetMapInfo, m); return type(i) == "table" and A.Str(i.name) or ("map " .. tostring(m)) end
local function itemV(id)       -- value, name (nil until the game has the item)
  local info = A.ItemInfo(id); if not info then return nil end
  local ah = ahOf("item:" .. id)
  return math.max(ah or 0, info.sell or 0), info.name
end
local function isSkinItem(id)
  local gii = _G.C_Item and _G.C_Item.GetItemInfoInstant or ns.Api.Old.GetItemInfoInstant
  local r = gii and { A.Safe(gii, id) } or {}
  return tonumber(r[6]) == 7 and tonumber(r[7]) == 6
end
-- the drops of a creature as { [item] = count per `loots` kills }, loots, where it came from
local function lootOf(id)
  local seed = ns.Seed and ns.Seed.loot and ns.Seed.loot[id]
  local live = _G.AzerothMentor5Data and _G.AzerothMentor5Data.loot and _G.AzerothMentor5Data.loot[id]
  local items, loots = {}, 0
  for _, src in ipairs({ seed or {}, live or {} }) do
    loots = math.max(loots, tonumber(src.loots) or 0)
    for iid, n in pairs(src.i or {}) do if type(iid) == "number" and iid < 250000 then items[iid] = math.max(items[iid] or 0, tonumber(n) or 0) end end
  end
  if loots >= 3 then return items, loots, "seen" end
  local list = ns.FDB and ns.FDB.Drops(id)
  if list and #list > 0 then
    items = {}
    for _, e in ipairs(list) do if type(e.item) == "number" and e.item < 250000 then items[e.item] = math.floor(e.chance * 10000 + .5) end end
    return items, 10000, "ForeverDB"
  end
  return {}, 1, nil
end
local function valueOf(items, loots)      -- drop worth, skin worth, pending item count, top list
  local drop, skin, pend, top = 0, 0, 0, {}
  for iid, n in pairs(items) do
    local v, name = itemV(iid)
    if v then
      local x = v * n / loots
      if isSkinItem(iid) then skin = skin + x else drop = drop + x end
      if v > 0 then top[#top + 1] = { name = name, chance = n / loots, x = x } end
    else pend = pend + 1 end
  end
  table.sort(top, function(a, b) return a.x > b.x end)
  return drop, skin, pend, top
end
local function pct(c) c = c * 100; return c >= 10 and ("%d%%"):format(math.floor(c + .5)) or ("%.1f%%"):format(c) end
local function dropTip(top, n)
  local t = {}
  for i = 1, math.min(n or 5, #top) do t[#t + 1] = ("%s  %s  %s"):format(top[i].name, pct(top[i].chance), A.Money(math.floor(top[i].x + .5), "colour")) end
  return t
end
local function hereBuild(map, lvl, all, key)
  local F = ns.FDB
  if here.key ~= key then return end
  local d0 = F.Db(true); if not (d0 and d0.drop) then return end      -- this is an open window: the drop data may load
  local t = F.OnMap(map) or { c = {}, o = {} }
  local cand = {}
  for _, id in ipairs(t.c) do
    local name, lo, hi, rank = F.Npc(id)
    lo, hi = tonumber(lo), tonumber(hi)
    if name and lo and hi and (all or (hi >= lvl - 6 and lo <= lvl + 3)) then cand[#cand + 1] = { id = id, name = name, lo = lo, hi = hi, rank = tonumber(rank) or 0 } end
  end
  local done, pend, i = {}, 0, 1
  local function step()
    if here.key ~= key then return end
    local n = 0
    while i <= #cand and n < 6 do      -- one look-up of a creature's drops takes about 2 ms
      local c = cand[i]; i = i + 1; n = n + 1
      local items, loots, src = lootOf(c.id)
      local drop, skin, p, top = valueOf(items, loots); pend = pend + p
      local coin = F.Gold(c.id); coin = coin and math.floor(coin + .5) or nil
      local total = drop + skin + (coin or 0)
      if total > 0 then
        -- an estimate of the kill time: a creature above you takes longer, an elite about three times as long
        local secs = math.max(5, 8 + 3 * math.max(-3, (c.lo + c.hi) / 2 - lvl)); if c.rank >= 1 then secs = secs * 3 end
        done[#done + 1] = { c = c, drop = math.floor(drop + .5), skin = math.floor(skin + .5), coin = coin, total = math.floor(total + .5), top = top, src = src, secs = secs, pm = math.floor(total / secs * 60 + .5) }
      end
    end
    if i <= #cand then ns.Sched.After(0, step); return end
    local byMin = S.Get("worth", "hereSort") ~= "kill"
    table.sort(done, function(a, b) local x, y = byMin and a.pm or a.total, byMin and b.pm or b.total; if x ~= y then return x > y end return a.c.name < b.c.name end)
    here.done, here.map = done, map
    local rows = { { head = true, a = mapName(map) .. (all and "  all levels" or ("  levels " .. math.max(1, lvl - 6) .. " to " .. (lvl + 3))) } }
    if #done == 0 then rows[#rows + 1] = { a = "Nothing worth listing for these levels.", b = "" } end
    for k, d in ipairs(done) do
      if k > 40 then break end
      local c = d.c
      local tip = { c.name, ("Level %s%s"):format(c.lo == c.hi and c.lo or (c.lo .. " to " .. c.hi), c.rank == 1 and ", elite" or c.rank >= 3 and ", boss" or ""),
        d.coin and ("Coin: " .. A.Money(d.coin, "colour")) or "Coin: no data", "Drops: " .. A.Money(d.drop, "colour") }
      tip[#tip + 1] = ("Worth per kill %s | about %s a minute (a guess: %ds a kill)"):format(A.Money(d.total, "colour"), A.Money(d.pm, "colour"), math.floor(d.secs + .5))
      if d.skin > 0 then tip[#tip + 1] = "Skinning: " .. A.Money(d.skin, "colour") end
      for _, l in ipairs(dropTip(d.top, 5)) do tip[#tip + 1] = l end
      tip[#tip + 1] = d.src == "seen" and "From loot collected for Mentor." or "From ForeverDB (drop chances over many kills)."
      rows[#rows + 1] = { a = ("%s  |cff9a9a9a%s|r%s"):format(c.name, c.lo == c.hi and ("L" .. c.lo) or ("L" .. c.lo .. "-" .. c.hi), c.rank >= 1 and "  |cffffd060elite|r" or ""), b = byMin and (A.Money(d.pm, "colour") .. "/min") or A.Money(d.total, "colour"), tip = tip }
    end
    -- chests and finds on this map
    local chests = {}
    for _, o in ipairs(t.o) do
      local list = F.ObjDrops(o)
      if list and #list > 0 then
        local x, top = 0, {}
        for _, e in ipairs(list) do local v, nm = itemV(e.item); if v then x = x + v * e.chance; if v > 0 then top[#top + 1] = { name = nm, chance = e.chance, x = v * e.chance } end else pend = pend + 1 end end
        if x > 0 then table.sort(top, function(a, b) return a.x > b.x end); chests[#chests + 1] = { name = F.ObjName(o) or ("object " .. o), x = math.floor(x + .5), top = top } end
      end
    end
    table.sort(chests, function(a, b) return a.x > b.x end)
    if #chests > 0 then rows[#rows + 1] = { head = true, a = "Chests and finds" } end
    for k, c in ipairs(chests) do
      if k > 10 then break end
      local tip = { c.name, "Worth per open: " .. A.Money(c.x, "colour") }
      for _, l in ipairs(dropTip(c.top, 5)) do tip[#tip + 1] = l end
      rows[#rows + 1] = { a = c.name, b = A.Money(c.x, "colour"), tip = tip }
    end
    -- herbs, ore and the like: from what you have gathered here
    local zn = mapName(map); local gl = {}
    for k, e in pairs(db().src) do if (e.k == "herb" or e.k == "mine" or e.k == "skin") and e.z == zn and e.n > 0 then gl[#gl + 1] = { k = k, e = e } end end
    table.sort(gl, function(a, b) return avg(a.e) > avg(b.e) end)
    if #gl > 0 then rows[#rows + 1] = { head = true, a = "Gathered here" } end
    for k, x in ipairs(gl) do if k > 8 then break end rows[#rows + 1] = { a = (x.e.name or "?") .. "  |cff9a9a9a" .. (KIND[x.e.k] or "") .. "|r", b = ("%s  (%d)"):format(A.Money(avg(x.e), "colour"), x.e.n), tip = tipFor(x.e) } end
    here.rows, here.busy = rows, false
    if pend > 0 and here.tries < 3 then here.tries = here.tries + 1; here.busy = true; ns.Sched.After(2, function() hereBuild(map, lvl, all, key) end) end
    Wt.Paint()
  end
  step()
end
function rows.here()
  local F = ns.FDB
  if not (F and F.Db(true)) then return { { a = "ForeverDB is not installed, so there is nothing to list here yet.", b = "" } } end
  local map = zoneMap(); if not map then return { { a = "No zone to read yet.", b = "" } } end
  local lvl = A.Num(A.Safe(_G.UnitLevel, "player")) or 1
  local all = S.Get("worth", "hereAll") == true
  local key = map .. ":" .. lvl .. ":" .. tostring(all) .. ":" .. tostring(S.Get("worth", "hereSort"))
  if here.key == key and here.rows then return here.rows end
  if here.key ~= key then here.key, here.rows, here.tries, here.busy = key, nil, 0, false end
  if not here.busy then here.busy = true; ns.Sched.After(0, function() hereBuild(map, lvl, all, key) end) end
  return { { a = "Reading ForeverDB for this zone...", b = "" } }
end
-- Zone card: a small dock card when you enter a zone, listing the best creatures there by worth (the Here tab's first lines). Only runs on zone changes, never in a fight.
function Wt.Card(try)
  if S.Get("worth", "card") == false then ns.Dock.Hide("worthzone"); return end
  if A.InCombat() then return end
  -- 5.0.621: the zone card must never LOAD the game database: that is over 100 MB and froze the game for seconds on the first zone change of a session.
  -- It shows only when the database is already in memory (you opened a window that needs it, or another add-on loaded it).
  local F = ns.FDB; if not (F and F.Db and F.Db()) then return end
  -- 5.0.624: with the slim data packs the card is back: it asks for the three packs it needs (names, map spots, drops), loaded one at a time and never in a fight
  if F.Have and not F.Have("npc", "spm", "drop") then
    if F.Need and not Wt.needAsked then Wt.needAsked = true; F.Need({ "npc", "gold", "spm", "drop" }, function(ok) if ok then Wt.Card(0) end end) end
    return
  end
  local r = rows.here()
  if here.busy or not here.rows then
    if (try or 0) < 6 then ns.Sched.After(2, function() Wt.Card((try or 0) + 1) end) end
    return
  end
  local lines = {}
  for _, x in ipairs(r) do
    if not x.head and x.a and x.a ~= "" and x.b and x.b ~= "" and #lines < 3 then lines[#lines + 1] = { type = "line", text = x.a .. "  " .. x.b } end
  end
  if #lines == 0 then return end
  local z = A.Str(A.Safe(_G.GetZoneText)) or "Zone"
  ns.Dock.Show("worthzone", { stack = true, title = z .. " worth", icon = "Interface\\Icons\\INV_Misc_Coin_02", w = 300, rows = lines, tip = "The best creatures here by what a kill is worth (coin plus items). Open Worth > Here for the full list. Right-click to snooze." })
end
-- Route: the best creatures here by worth a minute, in the order that walks the shortest way from where you stand (nearest next). Click a stop to set a map waypoint.
local function setWay(map, x, y, name)
  if _G.TomTom and _G.TomTom.AddWaypoint then pcall(_G.TomTom.AddWaypoint, _G.TomTom, map, x / 100, y / 100, { title = name }); return true end
  local C = _G.C_Map
  if C and C.SetUserWaypoint and _G.UiMapPoint and _G.UiMapPoint.CreateFromCoordinates then
    local ok = pcall(C.SetUserWaypoint, UiMapPoint.CreateFromCoordinates(map, x / 100, y / 100))
    if ok and _G.C_SuperTrack and _G.C_SuperTrack.SetSuperTrackedUserWaypoint then pcall(_G.C_SuperTrack.SetSuperTrackedUserWaypoint, true) end
    return ok
  end
  return false
end
Wt.SetWay = setWay
function rows.route()
  local r = rows.here()      -- builds (or waits for) the Here list this route is cut from
  if not (here.done and here.rows == r) then return { { a = "Reading ForeverDB for this zone...", b = "" } } end
  local F, map = ns.FDB, here.map
  local pts = {}
  for _, d in ipairs(here.done) do
    local m, x, y = F.Where("c", d.c.id)
    if m == map and x and y and #pts < 8 then pts[#pts + 1] = { d = d, x = x, y = y } end
  end
  local out = { { head = true, a = mapName(map) .. "  best creatures, nearest next" } }
  if #pts == 0 then out[#out + 1] = { a = "No creature here has a known spot yet.", b = "" }; return out end
  local px, py
  do local C = _G.C_Map; local pos = C and C.GetPlayerMapPosition and A.Safe(C.GetPlayerMapPosition, map, "player"); if type(pos) == "table" and pos.GetXY then local ok, x, y = pcall(pos.GetXY, pos); if ok and x and y then px, py = x * 100, y * 100 end end end
  px, py = px or pts[1].x, py or pts[1].y
  local n, total = 0, 0
  while #pts > 0 do
    local bi, bd = 1, math.huge
    for i, p in ipairs(pts) do local dd = (p.x - px) ^ 2 + (p.y - py) ^ 2; if dd < bd then bi, bd = i, dd end end
    local p = table.remove(pts, bi); n = n + 1; total = total + math.sqrt(bd); px, py = p.x, p.y
    local c = p.d.c
    out[#out + 1] = { a = ("%d  %s  |cff9a9a9a%s  %.0f, %.0f|r"):format(n, c.name, c.lo == c.hi and ("L" .. c.lo) or ("L" .. c.lo .. "-" .. c.hi), p.x, p.y), b = A.Money(p.d.pm, "colour") .. "/min",
      tip = { c.name, ("About %s a minute, %s a kill."):format(A.Money(p.d.pm, "colour"), A.Money(p.d.total, "colour")), "Click: set a waypoint here (TomTom when you have it, the map pin otherwise)." },
      click = function() if not setWay(map, p.x, p.y, c.name) then print("Mentor: this game cannot place a map pin from here.") end end }
  end
  out[1].a = out[1].a .. ("  (about %.0f map steps)"):format(total)
  return out
end
function Wt.HereReport()
  local F = ns.FDB
  local map = zoneMap()
  local t = F and F.Db(true) and map and F.OnMap(map)
  return ("Here check\nForeverDB: %s | drop index: %s\nZone map: %s (%s)\nCreatures with a spawn here: %d | objects: %d\nRows built: %d | key %s"):format(tostring(F and F.Installed()), tostring(F and F.Ready()), tostring(map), map and mapName(map) or "?", t and #t.c or 0, t and #t.o or 0, here.rows and #here.rows or 0, tostring(here.key))
end
local win
-- 5.0.773: a banner on top of the window: how much was written down, and what all of it was worth
local function banner()
  if not ns.PageList and ns.Load then pcall(ns.Load, "ui") end
  local PLs = ns.PageList; if not (PLs and PLs.Hero and win.body) then return end
  local hh = win.whero; if not hh then hh = CreateFrame("Frame", nil, win.body); win.whero = hh end
  local w = math.max(300, (tonumber(win:GetWidth()) or 660) - 16)
  hh:ClearAllPoints(); hh:SetPoint("TOPLEFT", 4, -(win.headTop or 0) - 2); hh:SetSize(w, 94); hh:Show()
  local n, loots, copper, best, bestC = 0, 0, 0, nil, 0
  for name, e in pairs(db().src or {}) do
    local c = (tonumber(e.c) or 0) + (tonumber(e.v) or 0); n = n + 1; loots = loots + (tonumber(e.n) or 0); copper = copper + c
    if c > bestC then best, bestC = e.name or name, c end
  end
  PLs.Hero(hh, { icon = "Interface\\Icons\\INV_Misc_Coin_02", a = A.Money(copper), b = n == 0 and "Loot something and it is counted here" or ("looted from " .. n .. (n == 1 and " source" or " sources")),
    chips = { { "Loots", tostring(loots), { .45, .8, 1 }, { "Loots", "How many times you looted something that was written down." } },
      { "Sources", tostring(n), { .6, .9, .5 }, { "Sources", "Mobs, nodes and chests Mentor has a worth for." } },
      { "Each", loots > 0 and A.Money(math.floor(copper / loots)) or "-", { 1, .82, .3 }, { "Each", "What one loot was worth on average." } } },
    tint = { 1, .82, .3 } }, w)
end
function Wt.Paint() if win then pcall(banner); win:Set((rows[win.tab] or rows.mob)(), 0) end end
function Wt.Open(tab)
  if not on() then return end
  if not win then
    win = ns.LineWin.New({ key = "worth", compact = true, title = "Worth", w = 660, rows = 14, aw = 430, headH = 100, empty = "Nothing looted yet. Loot something and it shows up here.",
      -- 5.0.640: seven tabs fit one row (they wrapped to two), each with an icon and a one-word name
      tabs = { { "here", "Here", "Interface\\Icons\\INV_Misc_Map_01" }, { "route", "Route", "Interface\\Icons\\Ability_Hunter_Pathfinding" }, { "mob", "Mobs", "Interface\\Icons\\Ability_Creature_Cursed_02" },
        { "gather", "Gather", "Interface\\Icons\\Trade_Herbalism" }, { "nodes", "Nodes", "Interface\\Icons\\Trade_Mining" }, { "finds", "Finds", "Interface\\Icons\\INV_Box_01" }, { "zones", "Zones", "Interface\\Icons\\INV_Misc_Spyglass_02" } }, onTab = function(k) win.tab = k; Wt.Paint() end, foot = { { "Refresh", function() here.key = nil; here.rows = nil; Wt.Paint() end } } })
    win:HookScript("OnShow", Wt.Paint)
  end
  if tab then win.tab = tab end
  win:Show(); win:Raise(); Wt.Paint()
end
function Wt.Report()
  local d = db(); local n, loots, copper = 0, 0, 0
  for _, e in pairs(d.src) do n = n + 1; loots = loots + e.n; copper = copper + e.c + e.v end
  return ("Worth check\nModule on: %s\nSources written down: %d (cap %d) | loots %d | worth %s\nTooltips: %s"):format(tostring(on()), n, CAP, loots, A.Money(copper), tostring(S.Get("worth", "tip") ~= false))
end
function Wt.Reset() AzerothMentor5DB.m.worthData = nil; Wt.Paint() end
function Wt.Preview()
  ns.Preview.Show("worth", "Worth preview", function(p)
    p:Box(0, 0, 330, 80, .09, .09, .12, .96); p:Text(8, 6, "Worth to you", 1, .82, .3, 316)
    p:Text(8, 26, "Peacebloom  1s 20c  (14)", .9, .9, .9, 316); p:Text(8, 44, "Dragonmaw Warrior  36c  (22)", .9, .9, .9, 316); p:Text(8, 62, "Battered Chest  2s 80c  (3)", .9, .9, .9, 316)
    -- 5.0.639: the gather pins at the size and with the kinds you picked, on a stand-in map
    local sz = tonumber(S.Get("worth", "pinSize")) or 14
    p:Box(0, 86, 330, 120, .13, .17, .14, .96); p:Text(8, 90, "World map", .6, .7, .6, 316)
    if S.Get("worth", "pins") == false then p:Text(8, 136, "Pins are off", .7, .7, .7, 316)
    else
      if S.Get("worth", "pinOre") ~= false then p:Icon(70 - sz / 2, 140 - sz / 2, sz, "Interface\\Icons\\Trade_Mining"); p:Icon(230 - sz / 2, 122 - sz / 2, sz, "Interface\\Icons\\Trade_Mining") end
      if S.Get("worth", "pinHerb") ~= false then p:Icon(150 - sz / 2, 170 - sz / 2, sz, "Interface\\Icons\\Trade_Herbalism"); p:Icon(280 - sz / 2, 176 - sz / 2, sz, "Interface\\Icons\\Trade_Herbalism") end
    end
  end)
end
-- the tooltip line: what one of this creature, node or chest has been worth to you
local function line(tt, out, prefixes)
  if S.Get("worth", "tip") == false then return end
  local fs = _G.GameTooltipTextLeft1; local nm = fs and A.Str(A.Safe(fs.GetText, fs)); if not nm then return end
  local e
  for _, p in ipairs(prefixes) do e = db().src[p .. ":" .. nm]; if e then break end end
  if not e or e.n < 1 then return end
  -- 5.0.784: one line instead of two: the worth of one loot, and from how many loots that comes
  ns.Tips.Line(out, "Per loot (" .. e.n .. ")", A.Money(avg(e), "colour"), .3, .85, .45)
  if (e.c > 0 and e.v > 0) then ns.Tips.Line(out, ("Coin %s, items %s"):format(A.Money(math.floor(e.c / e.n + .5)), A.Money(math.floor(e.v / e.n + .5))), nil, .6, .6, .65) end
end
ns.Tips.Add("unit", "worthUnit", function(tt, data, out) line(tt, out, { "mob", "skin" }) end, 70)
-- 5.0.507: pointing at a dead creature you could loot while every bag slot is taken says so
ns.Tips.Add("unit", "bagsfull", function(tt, data, out)
  if S.Get("worth", "bagsFull") == false then return end
  local u = "mouseover"
  if not A.Yes(_G.UnitExists, u) or not A.Yes(_G.UnitIsDead, u) or A.Yes(_G.UnitIsPlayer, u) or A.Yes(_G.UnitIsFriend, "player", u) then return end
  local g = A.Safe(_G.UnitGUID, u)
  if type(g) == "string" and _G.CanLootUnit then local ok, can = pcall(_G.CanLootUnit, g); if ok and can == false then return end end
  local b = ns.State and ns.State.Bags and { ns.State.Bags() }
  local free = b and tonumber(b[3])
  if free == nil then return end
  if free <= 0 then ns.Tips.Line(out, "|TInterface\\Icons\\INV_Misc_Bag_08:14|t Bags full", "free a slot to loot", 1, .45, .3, .85, .85, .85) end
end, 71)
ns.Tips.Add("object", "worthObject", function(tt, data, out) line(tt, out, { "herb", "mine", "open" }) end, 70)
-- ---------- 5.0.803: a thing in the world that a quest in your log wants you to click says so on its tooltip ----------
-- "Blackwood Fruit Stores" with the goal "Blackwood Fruit Sample: 0/1" in your log: the tooltip names the quest and what the click gives. Matched by the words the two names share
-- (two or more), read from your quest log only when it changes. Nothing is added when the tooltip already names the quest (the game or another addon did).
do
  local goals
  local SKIP = { the = true, of = true, a = true, an = true, ["and"] = true, ["from"] = true, to = true, ["in"] = true }
  local function words(s2) local o = {}; for w in tostring(s2):lower():gmatch("%a[%a']+") do if not SKIP[w] then o[#o + 1] = w end end return o end
  local function split(t)      -- "Blackwood Fruit Sample: 0/1" or "0/1 Blackwood Fruit Sample": the label, have, need
    local lb, x, y = t:match("^(.-):%s*(%d+)%s*/%s*(%d+)%s*$"); if lb then return lb, tonumber(x), tonumber(y) end
    x, y, lb = t:match("^%s*(%d+)%s*/%s*(%d+)%s+(.+)$"); if lb then return lb, tonumber(x), tonumber(y) end
    return t
  end
  local function read()
    if goals then return goals end
    local out = {}
    local C = _G.C_QuestLog
    if C and C.GetNumQuestLogEntries and C.GetInfo and C.GetQuestObjectives then
      for i = 1, A.Num(A.Safe(C.GetNumQuestLogEntries)) or 0 do
        local d = A.Safe(C.GetInfo, i)
        if type(d) == "table" and not d.isHeader and d.questID then
          local objs = A.Safe(C.GetQuestObjectives, d.questID)
          for _, o in ipairs(type(objs) == "table" and objs or {}) do
            if type(o) == "table" and type(o.text) == "string" and not A.IsSecret(o.text) then local lb, x, y = split(o.text); out[#out + 1] = { quest = A.Str(d.title) or "a quest", label = lb, have = x or A.Num(o.numFulfilled), need = y or A.Num(o.numRequired), done = o.finished == true, w = words(lb) } end
          end
        end
      end
    elseif _G.GetNumQuestLogEntries and _G.GetQuestLogTitle and _G.GetNumQuestLeaderBoards and _G.GetQuestLogLeaderBoard then
      for i = 1, A.Num(A.Safe(_G.GetNumQuestLogEntries)) or 0 do
        local ok, title, _, _, header = pcall(_G.GetQuestLogTitle, i)
        if ok and not header then
          for j = 1, A.Num(A.Safe(_G.GetNumQuestLeaderBoards, i)) or 0 do
            local ok2, txt, _, fin = pcall(_G.GetQuestLogLeaderBoard, j, i)
            if ok2 and type(txt) == "string" and not A.IsSecret(txt) then local lb, x, y = split(txt); out[#out + 1] = { quest = A.Str(title) or "a quest", label = lb, have = x, need = y, done = fin and true or false, w = words(lb) } end
          end
        end
      end
    end
    goals = out; return out
  end
  -- the goal a world object belongs to: the one sharing the most words with its name (at least two), an open goal before a finished one
  function Wt.GoalFor(name)
    if A.IsSecret(name) or type(name) ~= "string" or name == "" then return nil end      -- 5.0.809: the secret check comes first (in a fight the name is hidden and cannot even be compared)
    local nw = words(name); if #nw < 2 then return nil end
    local has = {}; for _, w in ipairs(nw) do has[w] = true end
    local best, bs
    for _, g in ipairs(read()) do
      local n = 0; for _, w in ipairs(g.w) do if has[w] then n = n + 1 end end
      local sc = n * 2 + (g.done and 0 or 1)
      if n >= 2 and (not bs or sc > bs) then best, bs = g, sc end
    end
    return best
  end
  ns.Ev.On("QUEST_LOG_UPDATE", "worthgoal", function() goals = nil end)
  ns.Tips.Add("object", "worthGoal", function(tt, data, out)
    if S.Get("worth", "goal") == false then return end
    local nm = tt and tt.GetName and tt:GetName(); local l1 = nm and _G[nm .. "TextLeft1"]; local name = l1 and l1.GetText and l1:GetText()
    local g = Wt.GoalFor(name); if not g then return end
    for i = 2, math.min(tonumber(tt:NumLines()) or 0, 12) do local l = _G[nm .. "TextLeft" .. i]; local t = l and l.GetText and l:GetText(); if type(t) == "string" and not A.IsSecret(t) and (t:find(g.quest, 1, true) or t:find(g.label, 1, true)) then return end end
    ns.Tips.Line(out, "|TInterface\\GossipFrame\\AvailableQuestIcon:14|t " .. g.quest, nil, 1, .82, 0)
    if g.done then ns.Tips.Line(out, "You already have: " .. g.label, nil, .6, .6, .65)
    else ns.Tips.Line(out, "Click it: " .. g.label .. ((g.have and g.need) and ("  |cffffffff" .. g.have .. "/" .. g.need .. "|r") or ""), nil, .45, .9, .5) end
  end, 60)
end
-- ---------- 5.0.638 gather pins: where YOU gathered herbs and ore, as small pins on the world map (your own gathering only, no shipped data) ----------
-- Saved per map: AzerothMentor5DB.m.gatherPins[mapId] = { { x, y, kind, name, n }, ... } (x, y 0-1). At most 300 a map and 80 maps.
-- Nothing runs while the map is closed: pins are drawn when the map opens or changes zone.
-- ---------- 5.0.808: nodes coloured by the skill they need, the way the game colours recipes ----------
-- red = your skill is too low, orange = sure skill-up, yellow = likely, green = rare, grey = none. Used on the world-map pins (a coloured edge) and on the minimap tooltip (the node's name).
local NEED = { ["Peacebloom"] = 1, ["Silverleaf"] = 1, ["Earthroot"] = 15, ["Mageroyal"] = 50, ["Briarthorn"] = 70, ["Swiftthistle"] = 50, ["Stranglekelp"] = 85, ["Bruiseweed"] = 100, ["Wild Steelbloom"] = 115, ["Grave Moss"] = 120, ["Kingsblood"] = 125, ["Liferoot"] = 150,
  ["Fadeleaf"] = 160, ["Goldthorn"] = 170, ["Khadgar's Whisker"] = 185, ["Wintersbite"] = 195, ["Firebloom"] = 205, ["Purple Lotus"] = 210, ["Arthas' Tears"] = 220, ["Sungrass"] = 230, ["Blindweed"] = 235, ["Ghost Mushroom"] = 245, ["Gromsblood"] = 250, ["Golden Sansam"] = 260,
  ["Dreamfoil"] = 270, ["Mountain Silversage"] = 280, ["Plaguebloom"] = 285, ["Icecap"] = 290, ["Black Lotus"] = 300 }
local NEED_ORE = { { "Rich Thorium", 275 }, { "Thorium", 245 }, { "Dark Iron", 230 }, { "Truesilver", 230 }, { "Mithril", 175 }, { "Gold", 155 }, { "Indurium", 150 }, { "Iron", 125 }, { "Silver", 75 }, { "Bloodstone", 75 }, { "Incendicite", 65 }, { "Tin", 65 }, { "Copper", 1 } }
local SKC = { red = { 1, .25, .2 }, orange = { 1, .55, .15 }, yellow = { 1, .9, .2 }, green = { .3, .9, .35 }, grey = { .62, .62, .62 } }
-- a node's name -> the profession and the skill it needs (nil when it is not a herb or ore Mentor knows)
function Wt.NodeNeed(name)
  if type(name) ~= "string" then return nil end
  if NEED[name] then return "Herbalism", NEED[name] end
  if name:find(" Vein$") or name:find(" Deposit$") then for _, e in ipairs(NEED_ORE) do if name:find(e[1], 1, true) then return "Mining", e[2] end end end
  return nil
end
local function profSkill(prof)
  local str = ns.Party and ns.Party.MyProfs and A.Safe(ns.Party.MyProfs); local v = type(str) == "string" and tonumber(str:match(prof .. ":(%d+)")); if v then return v end
  if _G.GetProfessions and _G.GetProfessionInfo then
    local t = { pcall(_G.GetProfessions) }
    for k = 2, 7 do if type(t[k]) == "number" then local nm, _, rank = A.Safe(_G.GetProfessionInfo, t[k]); if nm == prof then return tonumber(rank) or 0 end end end
  end
  return nil
end
-- the colour word, its colour, the skill needed and yours
function Wt.NodeColor(name)
  local prof, need = Wt.NodeNeed(name); if not prof then return nil end
  local mine = profSkill(prof)
  local w = (not mine or mine < need) and "red" or mine < need + 25 and "orange" or mine < need + 50 and "yellow" or mine < need + 100 and "green" or "grey"
  return w, SKC[w], need, mine, prof
end
-- the minimap tooltip: the game's own dots cannot be recoloured, but the names in their tooltip can
local mmBusy
local function mmPaint(tt)
  if mmBusy or not on() or S.Get("worth", "nodeSkill") == false then return end
  local ow = tt.GetOwner and A.Safe(tt.GetOwner, tt); if ow ~= _G.Minimap then return end
  local fs = _G.GameTooltipTextLeft1; local txt = fs and A.Str(A.Safe(fs.GetText, fs)); if type(txt) ~= "string" or txt == "" or txt:find("|cff", 1, true) then return end
  local out, hit = {}, false
  for line in (txt .. "\n"):gmatch("(.-)\n") do
    local w, c, need = Wt.NodeColor(line)
    if w then hit = true; out[#out + 1] = ("|cff%02x%02x%02x%s|r |cff909090(%d)|r"):format(c[1] * 255, c[2] * 255, c[3] * 255, line, need) else out[#out + 1] = line end
  end
  if hit then mmBusy = true; pcall(fs.SetText, fs, table.concat(out, "\n")); pcall(tt.Show, tt); mmBusy = nil end
end
Wt.MinimapPaint = mmPaint
if _G.GameTooltip and _G.GameTooltip.HookScript then pcall(_G.GameTooltip.HookScript, _G.GameTooltip, "OnShow", function(tt) pcall(mmPaint, tt) end) end
function Wt.NodeStatus()
  local h, m = profSkill("Herbalism"), profSkill("Mining")
  local t = {}; for _, n in ipairs({ "Peacebloom", "Briarthorn", "Kingsblood", "Sungrass", "Copper Vein", "Iron Deposit", "Mithril Deposit" }) do local w, _, need = Wt.NodeColor(n); t[#t + 1] = ("%s %d = %s"):format(n, need or 0, tostring(w)) end
  return ("Node colours: %s | Herbalism %s, Mining %s | %s"):format(S.Get("worth", "nodeSkill") == false and "off" or "on", tostring(h or "none"), tostring(m or "none"), table.concat(t, ", "))
end
do local base = Wt.Report; Wt.Report = function() return base() .. "\n" .. Wt.NodeStatus() end end
local PIN_ICON = { herb = "Interface\\Icons\\Trade_Herbalism", mine = "Interface\\Icons\\Trade_Mining" }
local function pinDb() AzerothMentor5DB.m = AzerothMentor5DB.m or {}; local m = AzerothMentor5DB.m; m.gatherPins = m.gatherPins or {}; return m.gatherPins end
function Wt.PinAdd(kind, name)
  if S.Get("worth", "pins") == false then return end
  local C = _G.C_Map; if not (C and C.GetBestMapForUnit and C.GetPlayerMapPosition) then return end
  local map = A.Num(A.Safe(C.GetBestMapForUnit, "player")); if not map then return end
  local pos = A.Safe(C.GetPlayerMapPosition, map, "player"); if type(pos) ~= "table" or not pos.GetXY then return end
  local ok, x, y = pcall(pos.GetXY, pos); x, y = ok and A.Num(x), ok and A.Num(y)
  if not (x and y) or (x == 0 and y == 0) then return end
  local d = pinDb(); local list = d[map]
  if not list then local n = 0; for _ in pairs(d) do n = n + 1 end; if n >= 80 then return end; list = {}; d[map] = list end
  for _, p in ipairs(list) do
    if p[3] == kind and math.abs(p[1] - x) < 0.012 and math.abs(p[2] - y) < 0.012 then p[5] = (p[5] or 1) + 1; p[4] = name or p[4]; return end
  end
  if #list >= 300 then table.remove(list, 1) end
  list[#list + 1] = { math.floor(x * 10000 + .5) / 10000, math.floor(y * 10000 + .5) / 10000, kind, name or "?", 1 }
  if Wt.PinPaint then Wt.PinPaint() end
end
local pinHost, pinPool = nil, {}
function Wt.PinPaint()
  local W = _G.WorldMapFrame
  local canvas = W and W.ScrollContainer and W.ScrollContainer.Child
  if not (canvas and W.GetMapID) or not A.Yes(W.IsShown, W) then return end
  if not pinHost then pinHost = _G.CreateFrame("Frame", nil, canvas); pinHost:SetAllPoints(canvas) end
  pinHost:SetFrameLevel(math.max(1, (A.MapLevel()) - 1))      -- 5.0.755: over the explored parts of the map, just under the place icons
  for _, f in ipairs(pinPool) do f:Hide() end
  if not on() or S.Get("worth", "pins") == false then return end
  local map = A.Num(A.Safe(W.GetMapID, W)); local mine = map and pinDb()[map] or {}; local list = mine
  -- 5.0.687: the spots the shipped data knows, dimmer, for the gathering skills this character has; your own spots win
  local known = map and S.Get("worth", "known") ~= false and ns.GatherSpots and ns.GatherSpots[map]
  if known then
    local pr = ns.Party and ns.Party.MyProfs and A.Safe(ns.Party.MyProfs); pr = type(pr) == "string" and pr or ""
    local has = { herb = pr:find("Herbalism", 1, true) ~= nil, mine = pr:find("Mining", 1, true) ~= nil }
    list = {}; for i, p in ipairs(mine) do list[i] = p end
    for _, e in ipairs(known) do if has[e[2]] then for i = 3, #e - 1, 2 do
      local x, y, dup = e[i] / 1000, e[i + 1] / 1000, false
      for _, p in ipairs(mine) do if p[3] == e[2] and math.abs(p[1] - x) < .015 and math.abs(p[2] - y) < .015 then dup = true break end end
      if not dup then list[#list + 1] = { x, y, e[2], e[1], known = true } end
    end end end
  end
  if #list == 0 then return end
  local cw, ch = canvas:GetWidth() or 0, canvas:GetHeight() or 0; if cw <= 0 or ch <= 0 then return end
  local size = (tonumber(S.Get("worth", "pinSize")) or 14) * math.max(1, cw / 1000)
  local used = 0
  for _, p in ipairs(list) do
    if (p[3] == "herb" and S.Get("worth", "pinHerb") ~= false) or (p[3] == "mine" and S.Get("worth", "pinOre") ~= false) then
      used = used + 1
      local f = pinPool[used]
      if not f then
        f = _G.CreateFrame("Frame", nil, pinHost); pinPool[used] = f
        f.t = f:CreateTexture(nil, "OVERLAY"); f.t:SetAllPoints(); f.t:SetTexCoord(.08, .92, .08, .92)
        f.ring = f:CreateTexture(nil, "ARTWORK"); f.ring:SetPoint("TOPLEFT", -2, 2); f.ring:SetPoint("BOTTOMRIGHT", 2, -2)
        f:EnableMouse(true); if f.SetMouseClickEnabled then pcall(f.SetMouseClickEnabled, f, false) end      -- hover only: clicks still reach the map
        f:SetScript("OnEnter", function(self)
          local tt = _G.GameTooltip; tt:SetOwner(self, "ANCHOR_RIGHT"); local q = self.p
          local cw2, cc, need, mine, prof = nil, nil, nil, nil, nil; if S.Get("worth", "nodeSkill") ~= false then cw2, cc, need, mine, prof = Wt.NodeColor(q[4]) end
          if cc then tt:AddLine(q[4] or "?", cc[1], cc[2], cc[3]); tt:AddDoubleLine(prof .. " needed", tostring(need) .. (mine and ("  (yours " .. mine .. ")") or "  (you do not have it)"), .85, .85, .85, cc[1], cc[2], cc[3]) else tt:AddLine(q[4] or "?", 1, .82, .3) end
          if q.known then tt:AddLine("It can be here", .85, .85, .85) else tt:AddLine(("You gathered here %d time%s"):format(q[5] or 1, (q[5] or 1) == 1 and "" or "s"), .85, .85, .85) end
          local e = db().src[q[3] .. ":" .. tostring(q[4])]; if e and e.n > 0 then tt:AddDoubleLine("Worth per loot", A.Money(avg(e), "colour"), .3, .85, .45, 1, 1, 1) end
          tt:AddLine(q.known and "Mentor: known spot (Worth settings)" or "Mentor: your own gathering (Worth settings)", .55, .55, .6); tt:Show()
        end)
        f:SetScript("OnLeave", function() _G.GameTooltip:Hide() end)
      end
      do local _, cc = nil, nil; if S.Get("worth", "nodeSkill") ~= false then _, cc = Wt.NodeColor(p[4]) end
        if cc then f.ring:SetColorTexture(cc[1], cc[2], cc[3], 1); f.ring:Show() else f.ring:Hide() end end
      f.p = p; f.t:SetTexture(PIN_ICON[p[3]]); f:SetAlpha(p.known and .55 or 1); f:SetSize(size, size); f:ClearAllPoints(); f:SetPoint("CENTER", pinHost, "TOPLEFT", p[1] * cw, -p[2] * ch); f:Show()
    end
  end
end
function Wt.PinHook()
  local W = _G.WorldMapFrame; if Wt.pinHooked or not (W and W.HookScript) then return end
  Wt.pinHooked = true
  W:HookScript("OnShow", function() pcall(Wt.PinPaint) end)
  if _G.hooksecurefunc and W.OnMapChanged then pcall(_G.hooksecurefunc, W, "OnMapChanged", function() pcall(Wt.PinPaint) end) end
  S.OnChange("worth", "worthpins", function() pcall(Wt.PinPaint) end)
end
function Wt.PinStatus()
  local maps, pins = 0, 0; for _, l in pairs(pinDb()) do maps = maps + 1; pins = pins + #l end
  local W = _G.WorldMapFrame
  return ("Gather pins: %s | %d spots on %d maps | map hook %s | canvas %s | drawn now %d"):format(S.Get("worth", "pins") == false and "off" or "on", pins, maps, tostring(Wt.pinHooked == true),
    tostring(W and W.ScrollContainer and W.ScrollContainer.Child ~= nil), (function() local n = 0; for _, f in ipairs(pinPool) do if f:IsShown() then n = n + 1 end end return n end)())
end
pcall(Wt.PinHook)
-- 5.0.639: Nodes tab: the spots you gathered on the map you are on, nearest first. Click one for an arrow to it.
function rows.nodes()
  local C = _G.C_Map
  local map = C and C.GetBestMapForUnit and A.Num(A.Safe(C.GetBestMapForUnit, "player"))
  local list = map and pinDb()[map]
  if not list or #list == 0 then return { { head = true, a = "Nodes you gathered here" }, { a = "None yet. Gather a herb or an ore node in this zone and it is remembered.", b = "", dim = true } } end
  local px, py
  local pos = A.Safe(C.GetPlayerMapPosition, map, "player"); if type(pos) == "table" and pos.GetXY then local ok, x, y = pcall(pos.GetXY, pos); if ok then px, py = A.Num(x), A.Num(y) end end
  local sorted = {}
  for _, p in ipairs(list) do sorted[#sorted + 1] = { p = p, d = (px and py) and math.sqrt((p[1] - px) ^ 2 + (p[2] - py) ^ 2) * 100 or nil } end
  table.sort(sorted, function(a, b) if a.d and b.d and a.d ~= b.d then return a.d < b.d end return (a.p[5] or 1) > (b.p[5] or 1) end)
  local out = { { head = true, a = ("Nodes you gathered here  (%d)"):format(#list) } }
  for i, e in ipairs(sorted) do
    if i > 40 then break end
    local p = e.p
    out[#out + 1] = { a = ("%s  |cff9a9a9a%.0f, %.0f|r"):format(tostring(p[4]), p[1] * 100, p[2] * 100), b = (e.d and ("%.0f away  "):format(e.d) or "") .. ("x%d"):format(p[5] or 1), icon = PIN_ICON[p[3]],
      tip = { tostring(p[4]), ("You gathered here %d time%s."):format(p[5] or 1, (p[5] or 1) == 1 and "" or "s"), "Distance is in map steps (the map is 100 wide).", "Click: an arrow leads you there." },
      click = function() if ns.Places and ns.Places.LeadTo then pcall(ns.Places.LeadTo, { nil, p[1] * 100, p[2] * 100, tostring(p[4]), map = map }) end end }
  end
  return out
end
Wt.NodeRows = rows.nodes
S.Define("worth", {
  { key = "goal", default = true, kind = "check", label = "Quest", tip = "A thing in the world that a quest in your log wants you to click (a crate, a barrel, a book) says so on its tooltip: the quest, what the click gives and how many you have.", tab = "Tooltips" },
  { key = "pins", default = true, kind = "check", label = "Pins", tip = "Herbs and ore you gather are remembered and shown as small pins on the world map of that zone. Only your own gathering. Point at a pin for the node and how often you gathered there.", tab = "Map" },
  { key = "known", default = true, kind = "check", label = "Known", tip = "Also show the herb and ore spots Mentor's data knows, dimmer, for the gathering skills this character has. The list is not complete.", tab = "Map" },
  { key = "nodeSkill", default = true, kind = "check", label = "Skill", tip = "Herb and ore nodes are coloured by the skill they need, the way the game colours recipes: red = your skill is too low, orange = sure skill-up, yellow = likely, green = rare, grey = none. On the world-map pins (a coloured edge) and on the minimap tooltip (the node's name, with the skill it needs).", tab = "Map", preview = true },
  { key = "pinHerb", default = true, kind = "check", label = "Herbs", tip = "Show herb pins.", tab = "Map", preview = true },
  { key = "pinOre", default = true, kind = "check", label = "Ore", tip = "Show ore pins.", tab = "Map", preview = true },
  { key = "pinSize", default = 14, kind = "slider", min = 8, max = 28, step = 1, label = "Size", tip = "How big the pins are on the map.", tab = "Map", preview = true },
  { key = "card", default = true, kind = "check", label = "Zone card", tip = "A small card when you enter a zone: the best creatures there by what a kill is worth. Never in a fight.", tab = "Here" },
  { key = "hereAll", default = false, kind = "check", label = "All levels", tip = "The Here tab lists the creatures of this zone close to your level (6 below to 3 above). Turn this on to list every level.", tab = "Here" },
  { key = "hereSort", default = "minute", kind = "choice", label = "Order", tip = "The Here tab lists creatures best first: by what a minute of killing them is worth (a guess from level and elite rank), or by what one kill is worth.", choices = { { "minute", "Minute" }, { "kill", "Kill" } }, tab = "Here" },
  { key = "bagsFull", default = true, kind = "check", label = "Bags full", tip = "Point at a dead creature you could loot while all your bag slots are full and the tooltip says so.", tab = "Tooltips" },
  { key = "tip", default = true, kind = "check", label = "Tooltips", tip = "A creature, herb, ore node or chest you point at says what one has been worth to you (coin plus items, Auction House price when known, otherwise vendor), from your own loot.", tab = "Show" },
})
ns.Mark("Extras/Worth")

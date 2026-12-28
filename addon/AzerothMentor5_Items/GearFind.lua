-- GearFind: gear suggestions while you level. For every slot it looks through ForeverDB's items that a vendor sells, a quest hands out or a creature drops, at your level or a few below, keeps the ones
-- that would beat what you wear (the same comparison the loot and vendor arrows use) and lists the best, with where to get each. Advice only: nothing is bought or looted for you.
-- Reads ForeverDB the moment the window opens (a few items per frame, no waiting at login) and nothing is kept running.
local ns = AzerothMentor5NS
local GF = {}
ns.GearFind = GF
local S, A = ns.Settings, ns.Api
-- invType (the game's number) -> the inventory slots that hold it, and a short word
local SLOT = { [1] = { 1 }, [2] = { 2 }, [3] = { 3 }, [5] = { 5 }, [20] = { 5 }, [6] = { 6 }, [7] = { 7 }, [8] = { 8 }, [9] = { 9 }, [10] = { 10 }, [11] = { 11, 12 }, [12] = { 13, 14 }, [13] = { 16, 17 }, [21] = { 16 }, [14] = { 17 }, [22] = { 17 }, [23] = { 17 }, [15] = { 18 }, [25] = { 18 }, [26] = { 18 }, [16] = { 15 }, [17] = { 16 } }
local WORD = { [1] = "Head", [2] = "Neck", [3] = "Shoulder", [5] = "Chest", [20] = "Chest", [6] = "Waist", [7] = "Legs", [8] = "Feet", [9] = "Wrist", [10] = "Hands", [11] = "Ring", [12] = "Trinket", [13] = "One-hand", [21] = "Main hand", [14] = "Shield", [22] = "Off hand", [23] = "Held", [15] = "Ranged", [25] = "Ranged", [26] = "Ranged", [16] = "Back", [17] = "Two-hand" }
local PROF = { [1] = "Leatherworking", [2] = "Tailoring", [3] = "Engineering", [4] = "Blacksmithing", [5] = "Cooking", [6] = "Alchemy", [7] = "First Aid", [8] = "Enchanting", [9] = "Fishing", [10] = "Jewelcrafting" }
local MODES = { path = "Path", goals = "Goals", enchant = "Enchants", now = "Now", ahead = "Ahead", quest = "Quests", pattern = "Crafted" }
local st = { mode = "now", by = {}, pool = 0, checked = 0, found = 0, pend = 0, tries = 0 }      -- by[mode] = { key, rows, busy }
local win
local function cur() local b = st.by[st.mode]; if not b then b = {}; st.by[st.mode] = b end return b end
local function zoneOf(m)      -- climb a sub-zone map up to its zone map, so a quest giver and you compare on the same level of map
  local C = _G.C_Map; if not (m and C and C.GetMapInfo) then return m end
  for _ = 1, 4 do
    local i = A.Safe(C.GetMapInfo, m)
    if type(i) == "table" and A.Num(i.mapType) and i.mapType > 3 and A.Num(i.parentMapID) and i.parentMapID > 0 then m = i.parentMapID else break end
  end
  return m
end
local function hereZone() local C = _G.C_Map; return zoneOf(C and C.GetBestMapForUnit and A.Num(A.Safe(C.GetBestMapForUnit, "player"))) end
local function profsHave() local m = ns.State and ns.State.Professions and ns.State.Professions() or {}; local t = {}; for n in pairs(m) do t[n:lower()] = true end return t, next(m) == nil end
local function lvlNow() return A.Num(A.Safe(_G.UnitLevel, "player")) or 1 end
local function mapName(id) local i = id and _G.C_Map and _G.C_Map.GetMapInfo and A.Safe(_G.C_Map.GetMapInfo, id); return type(i) == "table" and A.Str(i.name) or nil end
local function ahOf(id)
  local v
  if _G.Auctionator and _G.Auctionator.API and _G.Auctionator.API.v1 then local ok, r = pcall(_G.Auctionator.API.v1.GetAuctionPriceByItemID, "AzerothMentor5", id); if ok then v = tonumber(r) end end
  if not v and _G.TSM_API and _G.TSM_API.GetCustomPriceValue then local ok, r = pcall(_G.TSM_API.GetCustomPriceValue, "DBMarket", "i:" .. id); if ok then v = tonumber(r) end end
  return v and v > 0 and math.floor(v) or nil
end
local wcache = {}
local function wornIlvl(slots)     -- the lowest item level worn in these slots (0 when one is empty)
  -- 5.0.562: the Dungeon journal asks this for every item of every dungeon in one go (hundreds of times): read it once and keep the answer for 3 seconds
  local key = table.concat(slots, ",")
  local c = wcache[key]; local now = A.Now()
  if c and now - c.t < 3 then return c.v end
  local v = (function()
  local low
  for _, sl in ipairs(slots) do
    local link = _G.GetInventoryItemLink and A.Safe(_G.GetInventoryItemLink, "player", sl)
    local il = 0
    if type(link) == "string" then local info = A.ItemInfo(link); il = info and info.ilvl or 0 end
    if not low or il < low then low = il end
  end
  return low or 0
  end)()
  wcache[key] = { t = now, v = v }
  return v
end
-- the candidates for a tab. now: usable at your level; ahead: needs 1 to 5 levels more; quest: quest rewards (this zone, or all zones); pattern: gear a vendor-sold pattern makes
-- 5.0.721: the data has no item level for most rings, necks, trinkets and cloaks, so Finder never listed them: then the level it needs plus five stands in (the game's own number is used once the item is loaded)
local function ilOf(e) local il = tonumber(e[4]); if il and il > 0 then return il end local r = tonumber(e[3]) or 0; return r > 0 and r + 5 or 0 end
local function slotWorn(worn, inv) local w = worn[inv]; if w == nil then w = wornIlvl(SLOT[inv]); worn[inv] = w end return w end
local function pool(lvl, mode)
  local F = ns.FDB; local D = F and F.Db(true); if not (D and D.item) then return nil end
  local worn, by = {}, {}
  local function add(inv, c) local l = by[inv]; if not l then l = {}; by[inv] = l end l[#l + 1] = c end
  if mode == "now" or mode == "ahead" then
    local lo, hi = (mode == "now") and math.max(1, lvl - 12) or (lvl + 1), (mode == "now") and lvl or (lvl + 5)
    for id, e in F.Each(D.item) do
      local cls, inv = e[5], e[7]
      if SLOT[inv] and (cls == 2 or cls == 4) and (tonumber(e[2]) or 0) >= 2 then
        local req = tonumber(e[3]) or 0
        if req <= hi and req >= lo and ((D.vend and D.vend[id]) or (D.rew and D.rew[id]) or (D.drop and D.drop[id])) and ilOf(e) > slotWorn(worn, inv) then
          add(inv, { id = id, ilvl = ilOf(e), inv = inv, req = req, q = tonumber(e[2]) or 2 })
        end
      end
    end
  elseif mode == "quest" then
    local all = S.Get("gearfind", "questAll") == true; local zone = hereZone()
    for id, qs in pairs(D.rew or {}) do
      local e = D.item[id]; local inv = e and e[7]
      if e and SLOT[inv] and (e[5] == 2 or e[5] == 4) and (tonumber(e[2]) or 0) >= 2 and (tonumber(e[3]) or 0) <= lvl + 5 and ilOf(e) > slotWorn(worn, inv) then
        local best
        for _, qid in ipairs(type(qs) == "table" and qs or { qs }) do
          local qi = D.quest and D.quest[qid]; local ml = tonumber(qi and qi[3]) or 0
          local rq = ns.QuestMap and D.qx and ns.QuestMap.Quest(qid)
          if qi and ml <= lvl and ml >= lvl - 14 and not (rq and not ns.QuestMap.ForMe(rq)) then      -- 5.0.721: only quests your side and class can take
            local g = D.qg and D.qg[qid] and D.qg[qid][1]; local gid = g and tonumber(tostring(g):match("%d+"))
            local gm = gid and F.Where("c", gid); gm = gm and zoneOf(gm)
            if all or (zone and gm == zone) then if not best or ml > best.ml then best = { qid = qid, name = qi[1], ql = tonumber(qi[2]), ml = ml, giver = gid, map = gm } end end
          end
        end
        if best then add(inv, { id = id, ilvl = ilOf(e), inv = inv, req = tonumber(e[3]) or 0, q = tonumber(e[2]) or 2, quest = best }) end
      end
    end
  else      -- pattern
    local have, unknown = profsHave(); local C = ns.Crafts
    local idx = st.nameIdx
    if not idx then idx = {}; for id, e in F.Each(D.item) do if e[1] and (e[5] == 2 or e[5] == 4) and SLOT[e[7]] then local k = e[1]:lower(); local o = idx[k]; if not o or (tonumber(D.item[o][4]) or 0) < ilOf(e) then idx[k] = id end end end st.nameIdx = idx end
    for rid, e in F.Each(D.item) do
      if e[5] == 9 and e[1] and ((D.vend and D.vend[rid]) or (D.drop and D.drop[rid]) or (D.rew and D.rew[rid])) then
        local nm = e[1]:match("^%a+: (.+)$"); local gid = nm and idx[nm:lower()]; local pn = PROF[e[6]]
        if gid and pn and (unknown or have[pn:lower()]) then
          local ge = D.item[gid]; local inv = ge[7]; local req = tonumber(ge[3]) or 0
          if req <= lvl + 3 and ilOf(ge) > slotWorn(worn, inv) and not (C and C.Knows and C.Knows(nm) == true) then
            add(inv, { id = gid, ilvl = ilOf(ge), inv = inv, req = req, q = tonumber(ge[2]) or 2, recipe = rid, prof = pn })
          end
        end
      end
    end
  end
  local out = {}
  for _, l in pairs(by) do
    table.sort(l, function(a, b) if a.ilvl ~= b.ilvl then return a.ilvl > b.ilvl end return a.id < b.id end)
    for i = 1, math.min(10, #l) do out[#out + 1] = l[i] end
  end
  return out
end
local function clean(n) return (tostring(n or "?"):gsub("%s*%(%d+%)%a*$", "")) end
-- where to get an item: { short word, { tooltip lines } }
local function sources(id)
  local F = ns.FDB; local D = F and F.Db(true); local lines, word = {}, nil
  local here = _G.C_Map and _G.C_Map.GetBestMapForUnit and A.Num(A.Safe(_G.C_Map.GetBestMapForUnit, "player"))
  local v = D and D.vend and D.vend[id]
  if type(v) == "table" and #v > 0 then
    local best
    for _, npc in ipairs(v) do local m, x, y = F.Where("c", npc); local nm = F.Npc(npc); if nm then local e = { nm = nm, m = m, x = x, y = y, here = m == here and m ~= nil }; if not best or (e.here and not best.here) then best = e end end end
    if best then lines[#lines + 1] = ("Sold by %s%s%s"):format(best.nm, mapName(best.m) and (", " .. mapName(best.m)) or "", (best.x and best.y) and (" (%.0f, %.0f)"):format(best.x, best.y) or ""); word = word or "Vendor" end
  end
  local q = D and D.rew and D.rew[id]
  if type(q) == "table" and #q > 0 then
    local qi = D.quest and D.quest[q[1]]
    lines[#lines + 1] = "Quest reward: " .. clean(qi and qi[1] or ("quest " .. q[1])) .. (#q > 1 and (" and " .. (#q - 1) .. " more") or ""); word = word or "Quest"
  end
  local d = F and F.Sources(id)
  if d and #d > 0 then
    table.sort(d, function(a, b) return a.chance > b.chance end)
    local nm, lo, hi = F.Npc(d[1].npc)
    if nm then
      local c = d[1].chance * 100
      lines[#lines + 1] = ("Dropped by %s%s%s, %s"):format(nm, (lo and hi) and (lo == hi and (" L" .. lo) or (" L" .. lo .. "-" .. hi)) or "", mapName((F.Where("c", d[1].npc))) and (", " .. mapName((F.Where("c", d[1].npc)))) or "", c >= 10 and ("%d%%"):format(math.floor(c + .5)) or ("%.1f%%"):format(c)); word = word or "Drop"
    end
  end
  local ah = ahOf(id)
  if ah then lines[#lines + 1] = "Auction House about " .. A.Money(ah, "colour"); word = (word or "") .. " | AH" end
  return word or "?", lines
end
local function quickPct(c, info)      -- an item you cannot use yet: only the item level against what you wear
  local w = wornIlvl(SLOT[c.inv]); local il = (info and info.ilvl) or c.ilvl
  if il <= w then return nil end
  return w == 0 and 0 or ((il - w) / w * 100), w == 0
end
-- 5.0.393 STYLE: one filter over every tab. all | nodungeon | dungeon | buy | zone | now. Advice only. It is skipped when GearQuestForever already does it (Style module detect).
local STYLES = { { "all", "All" }, { "nodungeon", "No dungeons" }, { "dungeon", "Dungeons" }, { "buy", "Buy it" }, { "zone", "This zone" }, { "now", "Get it now" } }
local STYLE_TIP = { all = "Everything that would improve what you wear.", nodungeon = "Leaves out gear that only drops in a dungeon.", dungeon = "Only gear that drops from a dungeon boss.",
  buy = "Only gear you can buy: from a vendor, or on the Auction House when a price is known.", zone = "Only gear sold, dropped or rewarded in the zone you stand in.", now = "Only gear you can get right now: level is enough, and it is sold in this zone or on the Auction House with a known price." }
local dungeonSet
local function inDungeon(id)
  if not dungeonSet then
    dungeonSet = {}; if ns.Load then ns.Load("dj") end
    for _, d in pairs(ns.Data and ns.Data.DJ or {}) do for _, bs in ipairs(d.boss or {}) do for _, it in ipairs(bs[3] or {}) do local n = type(it) == "table" and it[1] or it; if type(n) == "number" then dungeonSet[n] = true end end end end
  end
  return dungeonSet[id] == true
end
local function styleKey() if not (ns.Modules and ns.Modules.IsOn("style")) then return "all" end local v = S.Get("gearfind", "style"); return STYLE_TIP[v] and v or "all" end
local function styleLabel(k) for _, e in ipairs(STYLES) do if e[1] == k then return e[2] end end return "All" end
local function sourceHere(id, zone)      -- sold, dropped or rewarded on the map you stand in
  local F = ns.FDB; local D = F and F.Db(true); if not (D and zone) then return false end
  local v = D.vend and D.vend[id]
  if type(v) == "table" then for _, npc in ipairs(v) do local m = F.Where("c", npc); if m and zoneOf(m) == zone then return true end end end
  local d = F.Sources and F.Sources(id)
  if d then for _, x in ipairs(d) do local m = F.Where("c", x.npc); if m and zoneOf(m) == zone then return true end end end
  return false
end
local function passStyle(c, key, lvl, zone)
  if key == "all" then return true end
  local D = ns.FDB and ns.FDB.Db(true); local id = c.recipe or c.id
  if key == "nodungeon" then return not inDungeon(c.id)
  elseif key == "dungeon" then return inDungeon(c.id)
  elseif key == "buy" then return (D and D.vend and D.vend[id] ~= nil) or ahOf(c.id) ~= nil
  elseif key == "zone" then return c.quest ~= nil or sourceHere(id, zone)
  elseif key == "now" then return c.req <= lvl and (c.quest ~= nil or ahOf(c.id) ~= nil or sourceHere(id, zone)) end
  return true
end
-- 5.0.394 (for the Dungeon journal): does this item beat what you wear? Item data only (ForeverDB), no item cache needed. Returns req level, percent, empty
function GF.Beats(id, load)      -- 5.0.621: load = true only from a window you opened; cards and guides never load the database
  local F = ns.FDB; local D = F and F.Db(load and true or nil); local e = D and D.item and D.item[id]; if not e then return nil end
  local inv, cls = e[7], e[5]
  if not SLOT[inv] or (cls ~= 2 and cls ~= 4) or (tonumber(e[2]) or 0) < 2 then return nil end
  local il, w = ilOf(e), wornIlvl(SLOT[inv]); if il <= w then return nil end
  return tonumber(e[3]) or 0, (w == 0 and 0 or ((il - w) / w * 100)), w == 0, e[6], cls
end
function GF.StyleCycle() local k = styleKey(); local n = 1; for i, e in ipairs(STYLES) do if e[1] == k then n = i end end S.Set("gearfind", "style", STYLES[n % #STYLES + 1][1]); st.by = {}; GF.Paint() end
local function build(mode, lvl, key)
  local b = st.by[mode]; if not b or b.key ~= key then return end
  if not (ns.Gear and ns.Gear.Compare) then ns.Load("items") end
  local cand = pool(lvl, mode)
  if not cand then b.rows, b.busy = { { a = "ForeverDB is not installed, so there is nothing to suggest yet.", b = "" } }, false; if win and st.mode == mode then GF.Paint() end return end
  st.pool, st.checked, st.found, st.pend = #cand, 0, 0, 0
  local skey, szone = styleKey(), hereZone()
  local res, i = {}, 1
  local function step()
    if b.key ~= key then return end
    local n = 0
    while i <= #cand and n < 12 do
      local c = cand[i]; i = i + 1; n = n + 1
      local info = A.ItemInfo(c.id)
      if not passStyle(c, skey, lvl, szone) then
      elseif not info then st.pend = st.pend + 1
      else
        st.checked = st.checked + 1
        local pct, empty
        if c.req <= lvl then
          local ok, r = pcall(ns.Gear.Compare, "item:" .. c.id)
          if ok and type(r) == "table" then
            if r.kind == "pending" then st.pend = st.pend + 1
            elseif (r.kind == "upgrade" and not r.close) or r.kind == "empty" then pct, empty = r.pct or 0, r.kind == "empty"
            elseif r.kind == "later" then pct, empty = quickPct(c, info) end
          end
        else pct, empty = quickPct(c, info) end
        if pct then res[#res + 1] = { c = c, info = info, pct = pct, empty = empty } end
      end
    end
    if i <= #cand then ns.Sched.After(0, step); return end
    table.sort(res, function(a, b2) if a.empty ~= b2.empty then return a.empty end if (a.pct or 0) ~= (b2.pct or 0) then return (a.pct or 0) > (b2.pct or 0) end return a.c.id < b2.c.id end)
    local per = {}
    local title = ({ now = "Level %d: what would improve what you wear", ahead = "Level %d: gear to look forward to (needs more levels)", quest = "Level %d: quest rewards that beat what you wear", pattern = "Level %d: gear your professions can make" })[mode]
    local rows = { { head = true, a = title:format(lvl) .. (skey ~= "all" and ("  |  " .. styleLabel(skey)) or "") } }
    if mode == "quest" then rows[1].a = rows[1].a .. (S.Get("gearfind", "questAll") == true and "  (all zones)" or "  (this zone)") end
    local made, items, pics = {}, {}, {}      -- items: the same finds as records, up to 5 a slot, for the Gear window (5.0.687)
    if mode == "pattern" then      -- what you can already make or learn at a trainer comes first, then recipes you still have to find
      if not ns.Crafts then ns.Load("extras") end
      local C = ns.Crafts
      local list = C and C.Gear and select(1, C.Gear()) or {}
      for i, e in ipairs(list) do
        if i > 8 then break end
        made[e.it] = true
        local info = A.ItemInfo(e.it)
        local qc = _G.ITEM_QUALITY_COLORS and _G.ITEM_QUALITY_COLORS[(info and info.quality) or e.q or 2]
        local tip = { e.name, e.empty and "Fills an empty slot." or ("About %d%% better than what you wear."):format(math.floor((e.pct or 0) + .5)), e.prof }
        local word
        if e.learn then
          word = "Trainer"; tip[#tip + 1] = ("Learn it from %s%s%s."):format(e.learn.trainer or "your trainer", e.learn.zone and (", " .. e.learn.zone) or "", (e.learn.cost or 0) > 0 and (" for " .. A.Money(e.learn.cost, "colour")) or "")
          if e.learn.skill then tip[#tip + 1] = ("Needs %s skill %s."):format(e.prof, tostring(e.learn.skill)) end
        elseif e.n and e.n > 0 then word = "Make now"; tip[#tip + 1] = ("You have the materials for %d."):format(e.n)
        else word = "Know it"; tip[#tip + 1] = "You know this recipe."; if e.lack then tip[#tip + 1] = "Still needed: " .. table.concat(e.lack, ", ") .. "." end end
        items[#items + 1] = { id = e.it, name = e.name, q = (info and info.quality) or e.q or 2, icon = info and info.icon, ilvl = info and info.ilvl, loc = info and info.loc, word = word, src = e.prof, tip = tip, pct = e.pct or 0, empty = e.empty, make = true }
        rows[#rows + 1] = { a = ("%s%s|r  |cff9a9a9a%s %s|r"):format(qc and qc.hex or "|cffffffff", e.name, e.prof or "", e.empty and "empty" or ("+" .. math.floor((e.pct or 0) + .5) .. "%")), b = word, icon = info and info.icon, link = "item:" .. e.it, tip = tip }
      end
    end
    for _, r in ipairs(res) do
      local w = WORD[r.c.inv] or "?"
      per[w] = (per[w] or 0) + 1
      if per[w] <= 5 and not made[r.c.id] then
        local word, lines = sources(r.c.recipe or r.c.id)
        local qc = _G.ITEM_QUALITY_COLORS and _G.ITEM_QUALITY_COLORS[r.info.quality or 2]
        local tip = { r.info.name, (r.empty and "Fills an empty slot." or ("About %d%% better than what you wear."):format(math.floor((r.pct or 0) + .5))), (r.c.req > 0 and ("Needs level %d."):format(r.c.req) or "No level needed.") }
        local c = r.c
        if c.quest then
          local gn = c.quest.giver and ns.FDB.Npc(c.quest.giver)
          local gm, gx, gy; if c.quest.giver then gm, gx, gy = ns.FDB.Where("c", c.quest.giver) end
          tip[#tip + 1] = ("Quest: %s (level %s)"):format(clean(c.quest.name), tostring(c.quest.ql or "?"))
          if gn then tip[#tip + 1] = ("Given by %s%s%s"):format(gn, mapName(gm) and (", " .. mapName(gm)) or "", (gx and gy) and (" (%.0f, %.0f)"):format(gx, gy) or "") end
          word = "Quest"; local keep = {}; for _, l in ipairs(lines) do if not l:find("^Quest reward") then keep[#keep + 1] = l end end lines = keep
        elseif c.recipe then
          local re = ns.FDB.Db(true).item[c.recipe]; tip[#tip + 1] = ("%s: %s"):format(c.prof, re and re[1] or "pattern"); for _, l in ipairs(lines) do tip[#tip + 1] = (l:gsub("^Sold by", "Recipe sold by"):gsub("^Dropped by", "Recipe dropped by"):gsub("^Quest reward", "Recipe quest reward")) end
          word = c.prof; lines = {}
        end
        for _, l in ipairs(lines) do tip[#tip + 1] = l end
        if c.req > lvl then word = word .. " L" .. c.req end
        items[#items + 1] = { id = r.c.id, name = r.info.name, q = r.info.quality or 2, icon = r.info.icon, ilvl = r.info.ilvl or r.c.ilvl, slots = SLOT[r.c.inv], slot = w, word = word, src = (c.quest and clean(c.quest.name)) or (c.recipe and "Pattern") or (lines[1] and (lines[1]:gsub("^Sold by ", ""):gsub("^Dropped by ", ""):gsub("^Quest reward: ", ""):gsub(" %b()$", ""))) or "", tip = tip, pct = r.pct or 0, empty = r.empty, req = c.req > lvl and c.req or nil }
        if per[w] <= 2 and #rows < 31 then rows[#rows + 1] = { a = ("%s%s|r  |cff9a9a9a%s %s|r"):format(qc and qc.hex or "|cffffffff", r.info.name, w, r.empty and "empty" or ("+" .. math.floor((r.pct or 0) + .5) .. "%")), b = word, icon = r.info.icon, link = "item:" .. r.c.id, tip = tip } end
      end
    end
    if #rows == 1 and mode == "pattern" then rows[#rows + 1] = { a = st.pend > 0 and "Reading item data..." or "No crafted gear beats what you wear right now. Open each profession window once so Mentor can read what you can make.", b = "" }
    elseif #rows == 1 then rows[#rows + 1] = { a = st.pend > 0 and "Reading item data..." or "Nothing here beats what you wear right now.", b = "" } end
    b.rows, b.busy, st.found, b.items = rows, false, #res, items
    if st.pend > 0 and st.tries < 4 then st.tries = st.tries + 1; b.busy = true; ns.Sched.After(1.5, function() build(mode, lvl, key) end) end
    if win and st.mode == mode then GF.Paint() end
  end
  step()
end
function GF.Rows()
  local lvl, mode = lvlNow(), st.mode
  local b = cur()
  local key = lvl .. ":" .. styleKey() .. ":" .. tostring(mode == "quest" and (S.Get("gearfind", "questAll") == true and "all" or hereZone()) or "")
  if b.key == key and b.rows then return b.rows end
  if b.key ~= key then b.key, b.rows, b.busy, st.tries = key, nil, false, 0 end
  if not b.busy then b.busy = true; ns.Sched.After(0, function() build(mode, lvl, key) end) end
  return { { a = "Looking through ForeverDB...", b = "" } }
end
function GF.Paint() if win and win:IsShown() then
  local m = st.mode
  if m == "path" or m == "goals" or m == "enchant" then ns.GearWin.Paint(st, { extra = (m == "path" and GF.PathRows or m == "goals" and GF.GoalRows or GF.EnchantRows)() })
  else GF.Rows(); ns.GearWin.Paint(st, cur()) end
end end
function GF.Mode(k) if k and MODES[k] then st.mode = k end GF.Paint() end
function GF.Refresh() st.by = {}; if GF.PathReset then GF.PathReset() end wcache = {}; GF.Paint() end
GF.STYLES, GF.STYLE_TIP, GF.MODES = STYLES, STYLE_TIP, MODES
function GF.StyleKey() return styleKey() end
function GF.Open(mode)
  if not ns.Modules.IsOn("gearfind") then return end
  if not win then win = ns.GearWin.New() end
  if mode and MODES[mode] then st.mode = mode end
  win:Show(); win:Raise(); GF.Paint()
end
-- ================= Path, Goals and Enchants (5.0.721) =================
-- Path: per slot what you wear, the next piece you could get now and the one to aim for by 60, judged by the same stat values as everything else. Goals: pieces you pinned. Enchants: slots without one.
local ARM = { MAGE = "1", PRIEST = "1", WARLOCK = "1", ROGUE = "12", DRUID = "12", SHAMAN = "1236", HUNTER = "123", PALADIN = "12346", WARRIOR = "12346" }
local WSK = { [0] = "1H Axes", [1] = "2H Axes", [2] = "Bows", [3] = "Guns", [4] = "1H Maces", [5] = "2H Maces", [6] = "Polearms", [7] = "1H Swords", [8] = "2H Swords", [10] = "Staves", [13] = "Fist Weapons", [15] = "Daggers", [16] = "Thrown", [18] = "Crossbows", [19] = "Wands" }
local function myToken() local _, c = A.Safe(_G.UnitClass, "player"); return A.Str(c) end
local function fits(cls, sub, inv)      -- could your class wear it at 60
  local tok = myToken(); if not tok then return true end
  if cls == 4 then return sub == nil or sub == 0 or inv == 16 or (ARM[tok] or "12346"):find(tostring(sub), 1, true) ~= nil end
  local w = WSK[sub or -1]; if not w then return false end
  if not (ns.Gear and ns.Gear.SKILLS) then ns.Load("items") end
  for _, e in ipairs(ns.Gear.SKILLS or {}) do if e[1] == w then return (" " .. e[3] .. " "):find(" " .. tok .. " ", 1, true) ~= nil end end
  return false
end
local dungeonOf
function GF.Dungeon(id)      -- the dungeon and boss an item comes from, or nil
  if not dungeonOf then
    dungeonOf = {}; if ns.Load then ns.Load("dj") end
    for slug, d in pairs(ns.Data and ns.Data.DJ or {}) do for _, bs in ipairs(d.boss or {}) do for _, it in ipairs(bs[3] or {}) do local n = type(it) == "table" and it[1] or it; if type(n) == "number" and not dungeonOf[n] then dungeonOf[n] = { d.name, bs[1], slug, bs[2] } end end end end
  end
  return dungeonOf[id]
end
local function target(id)      -- can you go and get it: a dungeon boss, a quest, a vendor, or a drop you can aim for; not raids, rank gear and one-in-a-thousand drops
  local F, D = ns.FDB, ns.FDB.Db(true); if GF.Dungeon(id) then return true end
  local raids = S.Get("gearfind", "raids") == true
  if not raids and ilOf(D.item[id]) > 66 then return false end      -- beyond what dungeons and quests give
  if not raids and (tonumber(D.item[id][2]) or 0) >= 4 then return false end      -- epics outside dungeons: raids, reputation or luck
  if D.rew and D.rew[id] then      -- a quest your side and class can do, and not one that asks for raid tokens or a high reputation
    if not ns.QuestMap then ns.Load("world") end
    for _, qid in ipairs(D.rew[id]) do local q = ns.QuestMap and D.qx and ns.QuestMap.Quest(qid); if not q then if not ns.QuestMap or not D.qx then return true end elseif ns.QuestMap.ForMe(q) and (raids or not q.fl:find("[Rue]")) then return true end end
    if not (D.drop and D.drop[id]) then return false end
  end
  local e = D.item[id]; if D.vend and D.vend[id] then return not ((tonumber(e[2]) or 0) >= 3 and (tonumber(e[3]) or 0) >= 55) or S.Get("gearfind", "raids") == true end
  local top; for _, x in ipairs(F.Sources(id) or {}) do if not top or x.chance > top.chance then top = x end end
  if not top or top.chance < .03 then return false end
  local _, _, hiL, rank = F.Npc(top.npc); if not raids and (tonumber(hiL) or 0) > 62 then return false end      -- raid creatures
  if top.chance > .6 and tonumber(rank) ~= 3 then return false end      -- seen once on one kill: no promise
  return tonumber(rank) ~= 3 or S.Get("gearfind", "raids") == true
end
local path = { key = nil, rows = nil, busy = false, pend = 0, tries = 0 }
local PSLOT = { { 1, "Head", { 1 } }, { 2, "Neck", { 2 } }, { 3, "Shoulder", { 3 } }, { 15, "Back", { 16 } }, { 5, "Chest", { 5, 20 } }, { 9, "Wrist", { 9 } }, { 10, "Hands", { 10 } }, { 6, "Waist", { 6 } }, { 7, "Legs", { 7 } }, { 8, "Feet", { 8 } }, { 11, "Ring", { 11 } }, { 13, "Trinket", { 12 } }, { 16, "Weapon", { 13, 17, 21 } }, { 17, "Off hand", { 14, 22, 23 } }, { 18, "Ranged", { 15, 25, 26 } } }
local function late(lvl)      -- the best few for 60 by item level, per kind of slot
  local D = ns.FDB.Db(true); if not (D and D.item) then return nil end
  local by = {}
  for id, e in ns.FDB.Each(D.item) do
    local cls, inv, req, q, il = e[5], e[7], tonumber(e[3]) or 0, tonumber(e[2]) or 0, ilOf(e)
    if SLOT[inv] and (cls == 2 or cls == 4) and q >= 2 and req > lvl - 6 and req <= 60 and il >= 40 and ((D.vend and D.vend[id]) or (D.rew and D.rew[id]) or (D.drop and D.drop[id])) and fits(cls, e[6], inv) then
      local l = by[inv]; if not l then l = {}; by[inv] = l end l[#l + 1] = { id = id, ilvl = il, inv = inv, req = req, q = q }
    end
  end
  local out = {}
  for _, l in pairs(by) do
    table.sort(l, function(a, b) if a.ilvl ~= b.ilvl then return a.ilvl > b.ilvl end return a.id < b.id end)
    local n = 0; for _, c in ipairs(l) do if n >= 12 then break end if target(c.id) then n = n + 1; out[#out + 1] = c end end
  end
  return out
end
local function record(c, info, pct, empty, sl, word)      -- one find as the window wants it
  local w, lines = sources(c.id); local dg = GF.Dungeon(c.id); local tip = { info.name }
  if pct then tip[#tip + 1] = empty and "Fills an empty slot." or ("About %d%% better than what you wear."):format(math.floor(pct + .5)) end
  if (c.req or 0) > 0 then tip[#tip + 1] = ("Needs level %d."):format(c.req) end
  if dg then tip[#tip + 1] = ("%s in %s"):format(dg[2] or "A boss", dg[1]) end
  for _, l in ipairs(lines) do tip[#tip + 1] = l end
  return { id = c.id, name = info.name, q = info.quality or c.q or 2, icon = info.icon, ilvl = info.ilvl or c.ilvl, slots = { sl }, slot = word, word = dg and "Dungeon" or w, src = dg and dg[1] or (lines[1] and (lines[1]:gsub("^Sold by ", ""):gsub("^Dropped by ", ""):gsub("^Quest reward: ", ""))) or "", tip = tip, pct = pct or 0, empty = empty, req = (c.req or 0) > lvlNow() and c.req or nil }
end
local function buildPath(lvl, key)
  if not (ns.Gear and ns.Gear.Read and ns.Gear.Weights) then ns.Load("items") end
  local cand = late(lvl); if not cand then path.rows, path.busy = { { text = "The item data could not be loaded." } }, false; GF.Paint(); return end
  local w = ns.Gear.Weights(); local best, i = {}, 1; path.pend = 0
  local function step()
    if path.key ~= key then return end
    local n = 0
    while i <= #cand and n < 10 do
      local c = cand[i]; i = i + 1; n = n + 1
      local info = A.ItemInfo(c.id)
      if not info then path.pend = path.pend + 1
      else
        local stats, r = ns.Gear.Read("item:" .. c.id)
        if stats and w and not (type(r) == "table" and r.red and r.red[1]) then
          local sc = c.inv == 12 and c.ilvl / 100 or ns.Gear.Score(stats, w); if c.inv == 13 or c.inv == 21 then sc = sc * 1.35 end      -- a one-hander leaves room for something in the other hand
          for _, p in ipairs(PSLOT) do for _, v in ipairs(p[3]) do if v == c.inv then local b = best[p[1]]; if sc > 0 and (not b or sc > b.sc) then best[p[1]] = { sc = sc, c = c, info = info } end end end end
        elseif not stats then path.pend = path.pend + 1 end
      end
    end
    if i <= #cand then ns.Sched.After(0, step); return end
    local now = {}; for _, it in ipairs(st.by.now and st.by.now.items or {}) do local s1 = it.slots and it.slots[1]; if s1 and not now[s1] then now[s1] = it end end
    local rows = {}
    for _, p in ipairs(PSLOT) do local b = best[p[1]]; rows[#rows + 1] = { path = { sl = p[1], word = p[2], next = now[p[1]], late = b and record(b.c, b.info, nil, false, p[1], p[2]) or nil } } end
    path.rows, path.busy = rows, false
    if path.pend > 0 and path.tries < 5 then path.tries = path.tries + 1; path.busy = true; ns.Sched.After(1.2, function() if path.key == key then buildPath(lvl, key) end end) end      -- item data the game was still fetching
    if win and win:IsShown() and st.mode == "path" then GF.Paint() end
  end
  step()
end
function GF.PathRows()
  local lvl = lvlNow(); local key = lvl .. ":" .. tostring(S.Get("gearfind", "raids"))
  local mode = st.mode; st.mode = "now"; GF.Rows(); st.mode = mode      -- the next piece is the best of Now
  local nb = st.by.now; if nb and nb.busy then if not path.wait then path.wait = true; ns.Sched.After(.3, function() path.wait = nil; if win and win:IsShown() and st.mode == "path" then GF.Paint() end end) end return { { text = "Looking..." } } end
  key = key .. ":" .. tostring(nb and nb.items)
  if path.key ~= key then path.key, path.rows, path.busy, path.tries = key, nil, true, 0; ns.Sched.After(0, function() if path.key == key then buildPath(lvl, key) end end) end
  return path.rows or { { text = "Looking for the best pieces up to level 60..." } }
end

-- ---------- goals ----------
local function goalsOf() AzerothMentor5DB.m = AzerothMentor5DB.m or {}; local a = AzerothMentor5DB.m.goals or {}; AzerothMentor5DB.m.goals = a; local k = A.Str(A.Safe(_G.UnitGUID, "player")) or "?"; a[k] = a[k] or {}; return a[k] end
function GF.IsGoal(id) return goalsOf()[id] ~= nil end
function GF.HasGoals() local m = AzerothMentor5DB and AzerothMentor5DB.m; local a = m and m.goals; local k = a and A.Str(A.Safe(_G.UnitGUID, "player")); return k ~= nil and type(a[k]) == "table" and next(a[k]) ~= nil end
function GF.Goal(it)      -- pin a piece, or take it off again; where to get it is written down with it, so a reminder never has to load the data
  local l = goalsOf(); if not (it and it.id) then return end
  if l[it.id] then l[it.id] = nil
  else
    local F = ns.FDB; local D = F and F.Db(true); local dg = GF.Dungeon(it.id); local e = { t = _G.time and _G.time() or 0, name = it.name, q = it.q, icon = it.icon, req = it.req, sl = it.slots and it.slots[1], slot = it.slot }
    if dg then e.dungeon, e.boss, e.slug = dg[1], dg[2], dg[3] end
    local src = F and F.Sources(it.id); local top; for _, x in ipairs(src or {}) do if not top or x.chance > top.chance then top = x end end
    local kind, npc
    if D and D.rew and D.rew[it.id] and not dg then local qid = D.rew[it.id][1]; local qi = D.quest and D.quest[qid]; e.quest, e.qid = clean(qi and qi[1]), qid; local g1 = D.qg and D.qg[qid] and D.qg[qid][1]; npc = g1 and tonumber(tostring(g1):match("^c(%d+)")); kind = "Quest giver"
    elseif D and D.vend and D.vend[it.id] and not dg then npc = D.vend[it.id][1]; kind = "Vendor"
    elseif top then npc, kind = top.npc, "Drop"; e.chance = top.chance end
    if npc then e.npc, e.kind = F.Npc(npc), kind; local m, x, y; if ns.QuestMap then m, x, y = ns.QuestMap.Place("c" .. npc) end if not m then m, x, y = F.Where("c", npc) end; if m then e.m, e.x, e.y = zoneOf(m), x, y end end
    l[it.id] = e
  end
  GF.Paint()
end
local function pctText(c) c = c * 100; return c >= 10 and ("%d%%"):format(math.floor(c + .5)) or ("%.1f%%"):format(c) end
function GF.Step(id, e)      -- the next thing to do for a goal, in a few words
  local have = A.Yes(ns.Api.Old.IsEquippedItem, id) and "worn" or (A.ItemCount(id) or 0) > 0 and "bags" or nil
  if have then return have == "worn" and "Done: you wear it" or "Got it: put it on", true end
  local lvl = lvlNow(); if e.req and e.req > lvl then return ("From level %d. "):format(e.req) .. (e.dungeon or e.npc or e.quest or "") end
  if e.dungeon then return ("%s%s%s"):format(e.dungeon, e.boss and (": " .. e.boss) or "", e.chance and ("  " .. pctText(e.chance)) or "") end
  if e.quest then return "Quest: " .. e.quest .. (e.npc and (", from " .. e.npc) or "") end
  if e.kind == "Vendor" then return "Buy from " .. (e.npc or "a vendor") .. (mapName(e.m) and (", " .. mapName(e.m)) or "") end
  return (e.npc or "A drop") .. (mapName(e.m) and (", " .. mapName(e.m)) or "") .. (e.chance and ("  " .. pctText(e.chance)) or "")
end
function GF.GoalRows()
  local rows = {}
  for id, e in pairs(goalsOf()) do
    local info = A.ItemInfo(id); local step, done = GF.Step(id, e)
    local tip = { e.name, step }; if e.quest and e.qid then tip[#tip + 1] = "Quest reward" end
    rows[#rows + 1] = { goal = e, done = done, item = { id = id, name = info and info.name or e.name or "?", q = info and info.quality or e.q, icon = info and info.icon or e.icon, slots = { e.sl or 1 }, slot = e.slot, word = step, src = "", tip = tip, req = e.req and e.req > lvlNow() and e.req or nil } }
  end
  table.sort(rows, function(a, b) if a.done ~= b.done then return not a.done end local x, y = a.goal.req or 0, b.goal.req or 0; if x ~= y then return x < y end return a.item.name < b.item.name end)
  if #rows == 0 then rows[1] = { text = "Right-click a piece in any tab to pin it as a goal." } end
  return rows
end
function GF.GoalsIn(slug) local n = 0; for id, e in pairs(goalsOf()) do if e.slug == slug and (A.ItemCount(id) or 0) == 0 then n = n + 1 end end return n end
function GF.LeadGoal(e)
  if A.InCombat() then return end
  if e.slug and ns.Journal then ns.Journal.Open(e.slug); return end
  if e.m and e.x then if not (ns.Places and ns.Places.Lead) then ns.Load("world") end if ns.Places and ns.Places.Lead then ns.Places.Lead({ label = e.npc or e.name, map = e.m, get = function() return e.x, e.y end }) end end
end
local toldAt = {}
function GF.Here()      -- you came to a place one of your goals comes from: said once a session for each goal and place
  if not GF.HasGoals() or S.Get("gearfind", "remind") == false then return end
  local inst, kind = A.Safe(_G.GetInstanceInfo); inst = A.Str(inst); local inside = A.Str(kind); inside = inside and inside ~= "none"
  local zone = not inside and hereZone() or nil; local L = {}
  for id, e in pairs(goalsOf()) do
    local key = id .. ":" .. tostring(inside and inst or zone)
    if not toldAt[key] and not (e.req and e.req > lvlNow()) and (A.ItemCount(id) or 0) == 0 and not A.Yes(ns.Api.Old.IsEquippedItem, id) then
      if (inside and inst and e.dungeon and (inst == e.dungeon or inst:find(e.dungeon, 1, true) or e.dungeon:find(inst, 1, true))) or (zone and e.m == zone and not e.dungeon) then
        toldAt[key] = true; L[#L + 1] = ("%s, %s"):format(e.name or "?", e.dungeon and (e.boss or "a boss") or e.quest and ("quest " .. e.quest) or e.npc or "a drop")
      end
    end
  end
  if #L > 0 then ns.Say("Goal here: " .. table.concat(L, "; ") .. ".") end
end
function GF.OnEvent(ev) if ev == "ZONE_CHANGED_NEW_AREA" then ns.Sched.After(3, GF.Here) end end
ns.Tips.Add("item", "goal", function(_, data, out)
  local link = data and (data.link or data.hyperlink); if type(link) ~= "string" or A.IsSecret(link) or not GF.HasGoals() then return end
  local id = tonumber(link:match("item:(%d+)")); local e = id and goalsOf()[id]; if not e then return end
  out[#out + 1] = { left = "Goal: " .. (GF.Step(id, e)), r = 1, g = .82, b = .3 }
end, 40)

-- ---------- enchants ----------
-- slot, name, what it gives (Classic values), Enchanting skill, spell, materials { id, count, ... }. DMG = weapon damage.
local ENCH = {
  { "B", "Cloak - Minor Protection", { ARMOR = 10 }, 70, 7771, { 10940, 3, 10939, 1 } },
  { "B", "Cloak - Minor Agility", { AGI = 1 }, 110, 13419, { 10998, 1 } },
  { "B", "Cloak - Lesser Protection", { ARMOR = 20 }, 115, 13421, { 10940, 6, 10978, 1 } },
  { "B", "Cloak - Defense", { ARMOR = 30 }, 155, 13635, { 11138, 1, 11083, 3 } },
  { "B", "Cloak - Greater Defense", { ARMOR = 50 }, 205, 13746, { 11137, 3 } },
  { "B", "Cloak - Lesser Agility", { AGI = 3 }, 225, 13882, { 11174, 2 } },
  { "B", "Cloak - Superior Defense", { ARMOR = 70 }, 285, 20015, { 16204, 8 } },
  { "C", "Chest - Minor Health", { HP = 5 }, 15, 7420, { 10940, 1 } },
  { "C", "Chest - Lesser Health", { HP = 15 }, 60, 7748, { 10940, 2, 10938, 2 } },
  { "C", "Chest - Health", { HP = 25 }, 120, 7857, { 10940, 4, 10998, 1 } },
  { "C", "Chest - Minor Stats", { STR = 1, AGI = 1, STA = 1, INT = 1, SPI = 1 }, 150, 13626, { 11082, 1, 11083, 1, 11084, 1 } },
  { "C", "Chest - Greater Health", { HP = 35 }, 160, 13640, { 11083, 3 } },
  { "C", "Chest - Lesser Stats", { STR = 2, AGI = 2, STA = 2, INT = 2, SPI = 2 }, 200, 13700, { 11135, 2, 11137, 2, 11139, 1 } },
  { "C", "Chest - Superior Health", { HP = 50 }, 220, 13858, { 11137, 6 } },
  { "C", "Chest - Stats", { STR = 3, AGI = 3, STA = 3, INT = 3, SPI = 3 }, 245, 13941, { 11178, 1, 11176, 3, 11175, 2 } },
  { "C", "Chest - Major Health", { HP = 100 }, 275, 20026, { 16204, 6, 14343, 1 } },
  { "C", "Chest - Major Mana", { MANA = 100 }, 290, 20028, { 16203, 3, 14343, 1 } },
  { "C", "Chest - Greater Stats", { STR = 4, AGI = 4, STA = 4, INT = 4, SPI = 4 }, 300, 20025, { 14344, 4, 16204, 15, 16203, 10 } },
  { "W", "Bracer - Minor Stamina", { STA = 1 }, 50, 7457, { 10940, 3 } },
  { "W", "Bracer - Minor Agility", { AGI = 1 }, 80, 7779, { 10940, 2, 10939, 1 } },
  { "W", "Bracer - Minor Strength", { STR = 1 }, 80, 7782, { 10940, 5 } },
  { "W", "Bracer - Lesser Spirit", { SPI = 3 }, 120, 7859, { 10998, 2 } },
  { "W", "Bracer - Lesser Stamina", { STA = 3 }, 130, 13501, { 11083, 2 } },
  { "W", "Bracer - Lesser Strength", { STR = 3 }, 140, 13536, { 11083, 2 } },
  { "W", "Bracer - Lesser Intellect", { INT = 3 }, 150, 13622, { 11082, 2 } },
  { "W", "Bracer - Spirit", { SPI = 5 }, 165, 13642, { 11134, 1 } },
  { "W", "Bracer - Stamina", { STA = 5 }, 170, 13648, { 11083, 6 } },
  { "W", "Bracer - Strength", { STR = 5 }, 180, 13661, { 11137, 1 } },
  { "W", "Bracer - Intellect", { INT = 5 }, 210, 13822, { 11174, 2 } },
  { "W", "Bracer - Greater Spirit", { SPI = 7 }, 220, 13846, { 11174, 3, 11137, 1 } },
  { "W", "Bracer - Greater Strength", { STR = 7 }, 240, 13939, { 11176, 2, 11175, 1 } },
  { "W", "Bracer - Greater Stamina", { STA = 7 }, 245, 13945, { 11176, 5 } },
  { "W", "Bracer - Greater Intellect", { INT = 7 }, 255, 20008, { 16202, 3 } },
  { "W", "Bracer - Superior Spirit", { SPI = 9 }, 270, 20009, { 16202, 3, 11176, 10 } },
  { "W", "Bracer - Mana Regeneration", { MP5 = 4 }, 290, 23801, { 16204, 16, 16203, 4, 7080, 2 } },
  { "W", "Bracer - Superior Strength", { STR = 9 }, 295, 20010, { 16204, 6, 16203, 6 } },
  { "W", "Bracer - Superior Stamina", { STA = 9 }, 300, 20011, { 16204, 15 } },
  { "W", "Bracer - Healing Power", { HEAL = 24 }, 300, 23802, { 14344, 2, 16204, 20, 16203, 4, 12803, 6 } },
  { "G", "Gloves - Agility", { AGI = 5 }, 210, 13815, { 11174, 1, 11137, 1 } },
  { "G", "Gloves - Strength", { STR = 5 }, 225, 13887, { 11174, 2, 11137, 3 } },
  { "G", "Gloves - Greater Agility", { AGI = 7 }, 270, 20012, { 16202, 3, 16204, 3 } },
  { "G", "Gloves - Greater Strength", { STR = 7 }, 295, 20013, { 16203, 4, 16204, 4 } },
  { "G", "Gloves - Superior Agility", { AGI = 15 }, 300, 25080, { 20725, 3, 14344, 8, 7082, 4 } },
  { "G", "Gloves - Healing Power", { HEAL = 30 }, 300, 25079, { 20725, 3, 14344, 8, 12811, 1 } },
  { "G", "Gloves - Shadow Power", { SPS = 20 }, 300, 25073, { 20725, 3, 14344, 10, 12808, 6 } },
  { "G", "Gloves - Fire Power", { SPF = 20 }, 300, 25078, { 20725, 2, 14344, 10, 7078, 4 } },
  { "G", "Gloves - Frost Power", { SPFR = 20 }, 300, 25074, { 20725, 3, 14344, 10, 7080, 4 } },
  { "F", "Boots - Minor Stamina", { STA = 1 }, 125, 7863, { 10940, 8 } },
  { "F", "Boots - Minor Agility", { AGI = 1 }, 125, 7867, { 10940, 6, 10998, 2 } },
  { "F", "Boots - Lesser Agility", { AGI = 3 }, 160, 13637, { 11083, 1, 11134, 1 } },
  { "F", "Boots - Lesser Stamina", { STA = 3 }, 170, 13644, { 11083, 4 } },
  { "F", "Boots - Lesser Spirit", { SPI = 3 }, 190, 13687, { 11135, 1, 11134, 2 } },
  { "F", "Boots - Stamina", { STA = 5 }, 215, 13836, { 11137, 5 } },
  { "F", "Boots - Agility", { AGI = 5 }, 235, 13935, { 11175, 2 } },
  { "F", "Boots - Greater Stamina", { STA = 7 }, 260, 20020, { 11176, 10 } },
  { "F", "Boots - Spirit", { SPI = 5 }, 275, 20024, { 16203, 2, 16202, 1 } },
  { "F", "Boots - Greater Agility", { AGI = 7 }, 295, 20023, { 16203, 8 } },
  { "S", "Shield - Minor Stamina", { STA = 1 }, 105, 13378, { 10998, 1, 10940, 2 } },
  { "S", "Shield - Lesser Stamina", { STA = 3 }, 155, 13631, { 11134, 1, 11083, 1 } },
  { "S", "Shield - Stamina", { STA = 5 }, 210, 13817, { 11137, 5 } },
  { "S", "Shield - Greater Spirit", { SPI = 7 }, 230, 13905, { 11175, 1, 11176, 2 } },
  { "S", "Shield - Greater Stamina", { STA = 7 }, 265, 20017, { 11176, 10 } },
  { "S", "Shield - Superior Spirit", { SPI = 9 }, 280, 20016, { 16203, 2, 16204, 4 } },
  { "1", "Weapon - Minor Striking", { DMG = 1 }, 90, 7788, { 10940, 2, 10939, 1, 10978, 1 } },
  { "1", "Weapon - Lesser Striking", { DMG = 2 }, 140, 13503, { 11083, 2, 11084, 1 } },
  { "1", "Weapon - Striking", { DMG = 3 }, 195, 13693, { 11135, 2, 11139, 1 } },
  { "1", "Weapon - Greater Striking", { DMG = 4 }, 245, 13943, { 11178, 2, 11175, 2 } },
  { "1", "Weapon - Strength", { STR = 15 }, 290, 23799, { 14344, 6, 16203, 6, 16204, 4, 7076, 2 } },
  { "1", "Weapon - Agility", { AGI = 15 }, 290, 23800, { 14344, 6, 16203, 6, 16204, 4, 7082, 2 } },
  { "1", "Weapon - Superior Striking", { DMG = 5 }, 300, 20031, { 14344, 2, 16203, 10 } },
  { "1", "Weapon - Spell Power", { SP = 30 }, 300, 22749, { 14344, 4, 16203, 12, 7078, 4, 7080, 4, 7082, 4, 13926, 2 } },
  { "1", "Weapon - Healing Power", { HEAL = 55 }, 300, 22750, { 14344, 4, 16203, 8, 12803, 6, 7080, 6, 12811, 1 } },
  { "1", "Weapon - Mighty Spirit", { SPI = 20 }, 300, 23803, { 14344, 10, 16203, 8, 16204, 15 } },
  { "1", "Weapon - Mighty Intellect", { INT = 22 }, 300, 23804, { 14344, 15, 16203, 12, 16204, 20 } },
  { "2", "2H Weapon - Minor Impact", { DMG = 2 }, 100, 7745, { 10940, 4, 10978, 1 } },
  { "2", "2H Weapon - Lesser Intellect", { INT = 3 }, 100, 7793, { 10939, 3 } },
  { "2", "2H Weapon - Lesser Spirit", { SPI = 3 }, 110, 13380, { 10998, 1, 10940, 6 } },
  { "2", "2H Weapon - Lesser Impact", { DMG = 3 }, 145, 13529, { 11083, 3, 11084, 1 } },
  { "2", "2H Weapon - Impact", { DMG = 5 }, 200, 13695, { 11137, 4, 11139, 1 } },
  { "2", "2H Weapon - Greater Impact", { DMG = 7 }, 240, 13937, { 11178, 2, 11176, 2 } },
  { "2", "2H Weapon - Agility", { AGI = 25 }, 290, 27837, { 14344, 10, 16203, 6, 16204, 14, 7082, 4 } },
  { "2", "2H Weapon - Superior Impact", { DMG = 9 }, 295, 20030, { 14344, 4, 16204, 10 } },
  { "2", "2H Weapon - Major Intellect", { INT = 9 }, 300, 20036, { 16203, 12, 14344, 2 } },
  { "2", "2H Weapon - Major Spirit", { SPI = 9 }, 300, 20035, { 16203, 12, 14344, 2 } },
}
local ESLOT = { { 15, "Back", "B" }, { 5, "Chest", "C" }, { 9, "Wrist", "W" }, { 10, "Hands", "G" }, { 8, "Feet", "F" }, { 16, "Weapon", "1" }, { 17, "Off hand", "S" } }
local SW = { ARMOR = "Armor", HP = "Health", MANA = "Mana", STR = "Strength", AGI = "Agility", STA = "Stamina", INT = "Intellect", SPI = "Spirit", MP5 = "Mana per 5 sec", HEAL = "Healing", SP = "Spell power", SPS = "Shadow damage", SPF = "Fire damage", SPFR = "Frost damage", DMG = "Weapon damage" }
local function gives(t) if t.STR and t.INT then return "+" .. t.STR .. " all stats" end local k, v = next(t); return "+" .. v .. " " .. (SW[k] or k) end
function GF.EnchantRows()
  if not (ns.Gear and ns.Gear.Weights) then ns.Load("items") end
  local w = ns.Gear.Weights() or {}; local lvl = lvlNow(); local cap = lvl >= 60 and 300 or lvl * 5 + 25; local rows, full = {}, 0
  local prof = (ns.State.Professions() or {}).Enchanting; local mine = type(prof) == "table" and tonumber(prof.rank) or 0
  local function worth(t, two) local s = 0; for k, v in pairs(t) do if k == "DMG" then s = s + v / (two and 3.3 or 2.5) * (w.DPS or 0) elseif k == "HP" then s = s + v * (w.HP or (w.STA or 0) / 10) elseif k == "MANA" then s = s + v * (w.MANA or (w.INT or 0) / 15) elseif k == "SPS" or k == "SPF" or k == "SPFR" then s = s + v * (w[k] or 0) else s = s + v * (w[k] or 0) end end return s end
  for _, e in ipairs(ESLOT) do
    local link = _G.GetInventoryItemLink and A.Safe(_G.GetInventoryItemLink, "player", e[1])
    if type(link) == "string" and not A.IsSecret(link) then
      local info = A.ItemInfo(link); local loc = info and info.loc; local code = e[3]
      if code == "1" and loc == "INVTYPE_2HWEAPON" then code = "2" end
      if code == "S" and loc ~= "INVTYPE_SHIELD" then code = (loc == "INVTYPE_WEAPON" or loc == "INVTYPE_WEAPONOFFHAND") and "1" or nil end
      local has = tonumber(link:match("item:%-?%d+:(%d+)")) or 0
      if code and has ~= 0 then full = full + 1
      elseif code and info then
        local now, top
        for _, x in ipairs(ENCH) do if x[1] == code then local v = worth(x[3], code == "2"); if v > 0 then if x[4] <= cap and (not now or v > now.v) then now = { x = x, v = v } end if not top or v > top.v then top = { x = x, v = v } end end end end
        if now then
          local x = now.x; local tip = { "Enchant " .. x[2], gives(x[3]) .. " (Classic value)", ("Needs an enchanter with skill %d%s"):format(x[4], mine >= x[4] and ": yours is high enough if you know it." or ".") }
          for i = 1, #x[6], 2 do local mi = A.ItemInfo(x[6][i]); if not mi then path.epend = true end tip[#tip + 1] = ("%d x %s"):format(x[6][i + 1], mi and mi.name or "item " .. x[6][i]) .. ((A.ItemCount(x[6][i]) or 0) > 0 and ("  (you have " .. A.ItemCount(x[6][i]) .. ")") or "") end
          if top and top.x ~= x then tip[#tip + 1] = ("Best at 60: %s, %s"):format(top.x[2], gives(top.x[3])) end
          if lvl < 60 then tip[#tip + 1] = "Worth it on a piece you keep for a while." end
          rows[#rows + 1] = { ench = { sl = e[1], word = e[2], name = x[2]:gsub("^.- %- ", ""), gives = gives(x[3]), skill = x[4], tip = tip, link = link } }
        end
      end
    end
  end
  if path.epend then path.epend = nil; if (path.etry or 0) < 4 then path.etry = (path.etry or 0) + 1; ns.Sched.After(.6, function() if win and win:IsShown() and st.mode == "enchant" then GF.Paint() end end) end end
  if #rows == 0 then rows[1] = { text = full > 0 and "Every piece that can be enchanted has one." or "Nothing you wear can be enchanted yet." } end
  return rows, full
end
function GF.GoalReport()
  local L = {}; local n = 0; for id, e in pairs(goalsOf()) do n = n + 1; L[#L + 1] = ("  %s (%d): %s | map %s"):format(tostring(e.name), id, (GF.Step(id, e)), tostring(e.m)) end
  table.insert(L, 1, ("Goals: %d | path rows %s, waiting for item data %d, tries %d"):format(n, path.rows and #path.rows or "not built", path.pend or 0, path.tries or 0))
  local er, full = GF.EnchantRows(); L[#L + 1] = ("Enchants: %d pieces have one"):format(full); for _, r in ipairs(er) do if r.ench then L[#L + 1] = ("  %s: %s, %s, skill %d"):format(r.ench.word, r.ench.name, r.ench.gives, r.ench.skill) else L[#L + 1] = "  " .. r.text end end
  return table.concat(L, "\n")
end
function GF.PathReset() path.key = nil; path.etry = 0 end
function GF.Report()
  local L = { ("Finder check\nModule on: %s | level %d | tab %s\nForeverDB: %s\nLast run: candidates %d (item data pending %d) | would improve %d | retries %d"):format(tostring(ns.Modules.IsOn("gearfind")), lvlNow(), st.mode, tostring(ns.FDB and ns.FDB.Installed()), st.pool, st.pend, st.found, st.tries) }
  for _, m in ipairs({ "now", "ahead", "quest", "pattern" }) do local b = st.by[m]; L[#L + 1] = ("  %s: %s"):format(MODES[m], b and b.rows and (#b.rows - 1 .. " rows") or "not built yet") end
  local have, unknown = profsHave(); local pl = {}; for n in pairs(have) do pl[#pl + 1] = n end
  L[#L + 1] = GF.GoalReport()
  L[#L + 1] = "Professions seen: " .. (unknown and "none read (patterns for every profession are listed)" or table.concat(pl, ", "))
  L[#L + 1] = "Style: " .. styleKey() .. (ns.Modules.Other("style") and ("  (handled by " .. ns.Modules.Other("style") .. ")") or "")
  L[#L + 1] = "Quest tab zone: " .. (S.Get("gearfind", "questAll") == true and "all zones" or tostring(hereZone()))
  return table.concat(L, "\n")
end
function GF.Preview()
  ns.Preview.Show("gearfind", "Finder preview", function(p)
    p:Box(0, 0, 360, 80, .09, .09, .12, .96); p:Text(8, 6, "Level 20: what would improve what you wear", 1, .82, .3, 344)
    p:Text(8, 26, "Feet of the Lynx  Feet +18%     Vendor", .3, .55, 1, 344); p:Text(8, 44, "Ringmail Girdle  Waist empty     Quest L22", .3, 1, .4, 344)
  end)
end
S.Define("gearfind", {
  { key = "style", default = "all", kind = "choice", label = "Style", tip = "Which gear Finder lists: everything, no dungeons, dungeons only, gear you can buy, gear from this zone, or gear you can get right now.", choices = { { "all", "All" }, { "nodungeon", "No dungeons" }, { "dungeon", "Dungeons" }, { "buy", "Buy it" }, { "zone", "This zone" }, { "now", "Get it now" } } },
  { key = "remind", default = true, kind = "check", label = "Goal here", tip = "One line in chat when you come to a place or dungeon where one of your goals can be had." },
  { key = "raids", default = false, kind = "check", label = "Raids", tip = "Path also looks at raid bosses and reputation or rank vendors for the piece to aim for." },
  { key = "questAll", default = false, kind = "check", label = "All zones", tip = "The Quests tab lists quest rewards from quests given in the zone you stand in. Turn this on to look at every zone." },
})
ns.Mark("Items/GearFind")

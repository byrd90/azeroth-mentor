-- FdbTips: ForeverDB on item tooltips. "Dropped by" (who drops it, level, zone, the chance) and "Sold by" (which vendors, where). Nothing is read until a tooltip asks, and an item
-- another addon already says this for (Mentor looks for the words "Dropped by" and "Sold by" on the tooltip) is left alone.
local ns = AzerothMentor5NS
local S, A = ns.Settings, ns.Api
local FT = {}
ns.FdbTips = FT
local mapNames = {}
local function mapName(id)
  if not id then return nil end
  if mapNames[id] == nil then local i = _G.C_Map and _G.C_Map.GetMapInfo and A.Safe(_G.C_Map.GetMapInfo, id); mapNames[id] = type(i) == "table" and A.Str(i.name) or false end
  return mapNames[id] or nil
end
local function get(k) return S.Get("worth", k) ~= false end
local function pct(c) c = c * 100; return c >= 10 and ("%d%%"):format(math.floor(c + .5)) or (c >= 1 and ("%.0f%%"):format(c) or ("%.1f%%"):format(c)) end
-- 5.0.815 drop zones: the drop data and the spawn points put together, one entry per zone: { map, name, here, spots, mob, lo, hi, chance, more, x, y }.
-- Best first: a good chance with many spawn points beats a rare single creature, creatures far above your level count for less, and the zone you are in comes first. Worked out only while Shift is held
local zid, zl
function FT.Zones(id)
  if zid == id and zl then return zl end
  local F = ns.FDB; if not (F and F.Db() and F.Have and F.Have("drop", "spm")) then return nil end
  local list = F.Sources(id); if not list or #list == 0 then return nil end
  table.sort(list, function(a, b) return a.chance > b.chance end)
  local me = A.Num(A.Safe(_G.UnitLevel, "player")) or 60; local here = _G.C_Map and _G.C_Map.GetBestMapForUnit and A.Num(A.Safe(_G.C_Map.GetBestMapForUnit, "player"))
  local spm = F.Db().spm; local by, out = {}, {}
  for i = 1, math.min(80, #list) do
    local e = list[i]; local nm, lo, hi = F.Npc(e.npc); local m = nm and spm and spm["c" .. tostring(e.npc)]
    if type(m) == "table" then
      for map, pts in pairs(m) do
        local n = type(pts) == "table" and math.floor(#pts / 2) or 0; local zn = n > 0 and mapName(tonumber(map))
        if zn then
          local z = by[map]; if not z then z = { map = tonumber(map), name = zn, here = tonumber(map) == here, spots = 0, more = -1, best = 0, score = 0 }; by[map] = z; out[#out + 1] = z end
          local sc = e.chance * math.sqrt(n) * (((lo or 1) > me + 5) and .3 or 1)
          z.spots = z.spots + n; z.more = z.more + 1; z.score = z.score + sc
          if sc > z.best then
            z.best, z.mob, z.lo, z.hi, z.chance = sc, nm, lo, hi, e.chance
            local ax, ay = 0, 0; for k = 1, n * 2, 2 do ax, ay = ax + pts[k], ay + pts[k + 1] end; ax, ay = ax / n, ay / n      -- the spawn point nearest the middle of them all
            local bd; for k = 1, n * 2, 2 do local d = (pts[k] - ax) ^ 2 + (pts[k + 1] - ay) ^ 2; if not bd or d < bd then bd, z.x, z.y = d, pts[k] / 10, pts[k + 1] / 10 end end
          end
        end
      end
    end
  end
  table.sort(out, function(a, b) if a.here ~= b.here then return a.here end if a.score ~= b.score then return a.score > b.score end return a.map < b.map end)
  zid, zl = id, out; return out
end
local function zoneLines(id, out)
  local z = FT.Zones(id); if not z or #z == 0 then return false end
  local me = A.Num(A.Safe(_G.UnitLevel, "player")) or 60
  ns.Tips.Line(out, "Drop zones", #z > 6 and ("best 6 of " .. #z) or nil, 1, .82, .3)
  for i = 1, math.min(6, #z) do
    local e = z[i]; local lo, hi = tonumber(e.lo), tonumber(e.hi)
    local col = lo and (lo > me + 4 and "ff6b55" or (hi or lo) < me - 8 and "9a9fa8" or "ffe066") or "ffffff"
    ns.Tips.Line(out, ("|cff%s%s|r  %s |cff%sL%s|r |cff66dd77%s|r%s"):format(e.here and "66dd77" or "8fc7ff", e.name, e.mob or "?", col, lo and (lo == hi and lo or (lo .. "-" .. (hi or lo))) or "?", pct(e.chance), e.more > 0 and (" |cff9a9fa8+" .. e.more .. "|r") or ""),
      ("%d %s%s"):format(e.spots, e.spots == 1 and "spot" or "spots", e.x and ("  %.0f, %.0f"):format(e.x, e.y) or ""), .8, .83, .9)
  end
  return true
end
-- { text } lines for an item id: what drops it and who sells it
-- 5.0.815 compact: "Dropped by 94, sold by 30" on one row; who and where waits behind Shift
function FT.Counts(id, tt)
  local F = ns.FDB; if not (F and F.Db()) then return nil end
  if get("fdbDrop") and F.Need and F.Have and not FT.asked and not F.Have("drop", "spm") then FT.asked = true; F.Need({ "drop", "spm" }) end
  local d = get("fdbDrop") and not (tt and ns.Tips.Shows("dropped by", tt)) and F.Sources(id) or nil; local v = get("fdbSold") and not (tt and ns.Tips.Shows("sold by", tt)) and F.Vendors(id) or nil
  local p = {}; if d and #d > 0 then p[1] = "dropped by " .. #d end; if type(v) == "table" and #v > 0 then p[#p + 1] = "sold by " .. #v end
  if #p == 0 then return nil end
  local s = table.concat(p, ", "); return s:sub(1, 1):upper() .. s:sub(2)
end
-- Shift: the sellers, the ones in your zone first, each with its zone and place
local function sellerLines(id, out)
  local F = ns.FDB; local v = F.Vendors(id); if type(v) ~= "table" or #v == 0 then return end
  local here = _G.C_Map and _G.C_Map.GetBestMapForUnit and A.Num(A.Safe(_G.C_Map.GetBestMapForUnit, "player")); local pick = {}
  for _, npc in ipairs(v) do local nm = F.Npc(npc); local m, x, y = F.Where("c", npc); if nm then pick[#pick + 1] = { nm = nm, z = mapName(m), x = x, y = y, here = m ~= nil and m == here } end end
  table.sort(pick, function(a, b) if a.here ~= b.here then return a.here end if (a.z ~= nil) ~= (b.z ~= nil) then return a.z ~= nil end return a.nm < b.nm end)
  if #pick == 0 then return end
  ns.Tips.Line(out, "Sold by", #pick > 5 and ("5 of " .. #pick) or nil, .4, .9, .55)
  for i = 1, math.min(5, #pick) do local e = pick[i]; ns.Tips.Line(out, ("|cff%s%s|r%s"):format(e.here and "66dd77" or "8fc7ff", e.nm, e.z and ("  " .. e.z) or ""), e.x and e.y and ("%.0f, %.0f"):format(e.x, e.y) or nil, .8, .83, .9) end
end
function FT.Lines(id, tt)
  local F = ns.FDB; if not (F and F.Db()) then return nil end
  -- 5.0.632: "Dropped by" reads the drop and map data packs. The first item tooltip asks for them once (one at a time, never in a fight); the lines show from the next tooltip on.
  if get("fdbDrop") and F.Need and F.Have and not FT.asked and not F.Have("drop", "spm") then FT.asked = true; F.Need({ "drop", "spm" }) end
  local out = {}
  if get("fdbDrop") and not (tt and ns.Tips.Shows("dropped by", tt)) then
    local list = F.Sources(id)
    if list and #list > 0 then
      table.sort(list, function(a, b) return a.chance > b.chance end)
      local parts = {}
      for i = 1, math.min(3, #list) do
        local e = list[i]; local nm, lo, hi = F.Npc(e.npc)
        if nm then
          local zone = mapName((F.Where("c", e.npc)))
          local lv = (lo and hi) and (lo == hi and (" L" .. lo) or (" L" .. lo .. "-" .. hi)) or ""
          parts[#parts + 1] = ("%s%s%s %s"):format(nm, lv, zone and (", " .. zone) or "", pct(e.chance))
        end
      end
      if #parts > 0 then out[#out + 1] = { "Dropped by", table.concat(parts, "; ") .. (#list > 3 and (" and " .. (#list - 3) .. " more") or ""), 1, .82, .3 } end
    end
  end
  if get("fdbSold") and not (tt and ns.Tips.Shows("sold by", tt)) then
    local v = F.Vendors(id)
    if type(v) == "table" and #v > 0 then
      local here = _G.C_Map and _G.C_Map.GetBestMapForUnit and A.Num(A.Safe(_G.C_Map.GetBestMapForUnit, "player"))
      local pick = {}
      for _, npc in ipairs(v) do
        local m, x, y = F.Where("c", npc)
        pick[#pick + 1] = { npc = npc, m = m, x = x, y = y, here = (m ~= nil and m == here) }
      end
      table.sort(pick, function(a, b) if a.here ~= b.here then return a.here end return a.npc < b.npc end)
      local parts = {}
      for i = 1, math.min(2, #pick) do
        local e = pick[i]; local nm = F.Npc(e.npc)
        if nm then local zone = mapName(e.m); parts[#parts + 1] = nm .. (zone and (", " .. zone) or "") .. ((e.x and e.y) and (" (%.0f, %.0f)"):format(e.x, e.y) or "") end
      end
      if #parts > 0 then out[#out + 1] = { "Sold by", table.concat(parts, "; ") .. (#pick > 2 and (" and " .. (#pick - 2) .. " more") or ""), .3, 1, .5 } end
    end
  end
  return out
end
ns.Tips.Add("item", "fdbsrc", function(tt, data, out)
  if not ns.Modules.IsOn("worth") then return end
  local link = data and data.link; if type(link) ~= "string" then return end
  local id = tonumber(link:match("item:(%d+)")); if not id then return end
  if get("fdbShort") then
    if not (_G.IsShiftKeyDown and _G.IsShiftKeyDown()) then
      local s = FT.Counts(id, tt); if s then out[#out + 1] = { left = s, right = "Shift: details", r = .70, g = .74, b = .82, src = true }; out.zones = true end
      return
    end
    if not (tt and ns.Tips.Shows("sold by", tt)) and get("fdbSold") then sellerLines(id, out) end
  end
  local lines = FT.Lines(id, tt); if not lines then return end
  if get("fdbShort") then for i = #lines, 1, -1 do if lines[i][1] == "Sold by" then table.remove(lines, i) end end end
  if get("fdbZones") and get("fdbDrop") then
    if _G.IsShiftKeyDown and _G.IsShiftKeyDown() then
      if zoneLines(id, out) then for i = #lines, 1, -1 do if lines[i][1] == "Dropped by" then table.remove(lines, i) end end end
    else for _, l in ipairs(lines) do if l[1] == "Dropped by" then out.zones = true end end end      -- the hint under the tooltip says Shift shows them
  end
  for _, l in ipairs(lines) do ns.Tips.Line(out, l[1] .. ": " .. l[2], nil, l[3], l[4], l[5]) end
end, 26)
function FT.Report()
  local F = ns.FDB; local L = { "ForeverDB item lines | installed: " .. tostring(F and F.Installed()) }
  for _, id in ipairs({ 2589, 2592, 159, 1121 }) do
    local lines = FT.Lines(id)
    L[#L + 1] = ("item %d: %s"):format(id, lines and #lines > 0 and "" or "no lines")
    for _, l in ipairs(lines or {}) do L[#L + 1] = "  " .. l[1] .. ": " .. l[2] end
  end
  return table.concat(L, "\n")
end
S.Define("worth", {
  { key = "fdb", default = "request", kind = "choice", label = "Data", choices = { { "request", "On request" }, { "always", "Always" }, { "off", "Off" } }, tip = "ForeverDB is about 100 MB in memory. On request (default): it loads only when you open a window that needs it (Suggest, Journal, Crafts, Worth, Vendor); tooltips use it once it is loaded. Always: it loads the first time anything asks, even a tooltip. Off: Mentor never loads it. Memory is only given back on /reload.", tab = "Data" },
  { key = "fdbShort", default = true, kind = "check", label = "Compact", tip = "One short row on item tooltips: dropped by 94, sold by 30. Hold Shift for who and where. Off: the first names are always written out.", tab = "Items" },
  { key = "fdbZones", default = true, kind = "check", label = "Drop zones", tip = "Hold Shift on an item: the zones it drops in, best first, with the creature to hunt, its level and chance, how many spawn points there are and where the middle of them is. +3 = three more kinds of creature there drop it too.", tab = "Items" },
  { key = "fdbDrop", default = true, kind = "check", label = "Dropped by", tip = "Item tooltips say who drops the item (level, zone and the chance), from ForeverDB. Stays quiet when the tooltip already says it.", tab = "Items" },
  { key = "fdbSold", default = true, kind = "check", label = "Sold by", tip = "Item tooltips say which vendors sell the item and where, from ForeverDB. Stays quiet when the tooltip already says it.", tab = "Items" },
})
ns.Mark("Extras/FdbTips")

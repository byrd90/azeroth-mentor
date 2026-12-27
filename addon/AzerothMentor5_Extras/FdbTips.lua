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
-- { text } lines for an item id: what drops it and who sells it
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
  local lines = FT.Lines(id, tt); if not lines then return end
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
  { key = "fdbDrop", default = true, kind = "check", label = "Dropped by", tip = "Item tooltips say who drops the item (level, zone and the chance), from ForeverDB. Stays quiet when the tooltip already says it.", tab = "Items" },
  { key = "fdbSold", default = true, kind = "check", label = "Sold by", tip = "Item tooltips say which vendors sell the item and where, from ForeverDB. Stays quiet when the tooltip already says it.", tab = "Items" },
})
ns.Mark("Extras/FdbTips")

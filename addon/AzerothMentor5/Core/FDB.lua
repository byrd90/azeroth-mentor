-- Core/FDB: the shared ForeverDB addon (fatedfr's Forever database: drops, vendors, quests, NPCs, gold) as a quiet data source.
-- Nothing loads until a feature asks: then ForeverDB (load-on-demand) is loaded once and read. Not installed: every call answers nil and Mentor works from its own data.
local ns = AzerothMentor5NS
local F = {}
ns.FDB = F
local D, tried

-- 5.0.721 PACKED TABLES: the big tables hold one short string per entry and an entry is only opened when it is read (kept until the next clean-up). To a reader they look like the tables they were:
-- D.item[id][1]. To walk through one use F.Each(D.item); F.Raw gives the strings themselves.
local function tab(s, first) local o, n = {}, 0; for v in (s .. "\t"):gmatch("([^\t]*)\t") do n = n + 1; if v ~= "" then o[n] = n > first and tonumber(v) or v end end return o end
local function pairList(s) local o, n = {}, 0; for a, b in s:gmatch("(%d+):(%-?[%d%.]+)") do o[n + 1], o[n + 2] = tonumber(a), tonumber(b); n = n + 2 end return o end
local OPEN = {
  item = function(s) return tab(s, 1) end, npc = function(s) return tab(s, 2) end, obj = function(s) return { s ~= "" and s or nil } end, drop = pairList, odrop = pairList,
  spm = function(s) local o = {}; for m, l in s:gmatch("(%d+):([^;]*)") do local p, n = {}, 0; for v in l:gmatch("%-?[%d%.]+") do n = n + 1; p[n] = tonumber(v) end o[tonumber(m)] = p end return o end,
}
local RAW = setmetatable({}, { __mode = "k" })
_G.AM5DB = rawget(_G, "AM5DB") or {}
_G.AM5DB.wrap = function(kind, raw)
  local open = OPEN[kind]; if not open then return raw end
  local kept = setmetatable({}, { __mode = "v" })
  local t = setmetatable({}, { __index = function(_, id) local e = kept[id]; if e then return e end local s = raw[id]; if s == nil then return nil end e = open(s); kept[id] = e; return e end })
  RAW[t] = { raw, open }
  return t
end
function F.Raw(t) local r = RAW[t]; return r and r[1] or nil end
function F.Each(t)
  local r = RAW[t]; if not r then return pairs(t) end
  local raw, open, k = r[1], r[2], nil
  return function() local s; k, s = next(raw, k); if k ~= nil then return k, open(s) end end
end

-- Who loaded ForeverDB? (Data report in Dev tools.) ADDON_LOADED fires inside the LoadAddOn call, so the stack at that moment names the caller. One event, then it stops listening.
local W = { early = false }
F.watch = W
do
  local isl = (_G.C_AddOns and _G.C_AddOns.IsAddOnLoaded) or _G.IsAddOnLoaded
  if isl then local ok, v = pcall(isl, "ForeverDB"); W.early = ok and v and true or false end
  if _G.CreateFrame then
    local fr = CreateFrame("Frame"); fr:RegisterEvent("ADDON_LOADED")
    fr:SetScript("OnEvent", function(self, _, name)
      if name ~= "ForeverDB" then return end
      W.at = _G.GetTime and GetTime() or 0
      W.stack = _G.debugstack and debugstack(1, 14, 0) or nil
      self:UnregisterAllEvents()
    end)
  end
end
function F.Report()
  local isl = (_G.C_AddOns and _G.C_AddOns.IsAddOnLoaded) or _G.IsAddOnLoaded
  local loaded = isl and select(2, pcall(isl, "ForeverDB")) or false
  local L = { "Data report (ForeverDB)" }
  L[#L + 1] = "Installed: " .. tostring(F.Installed()) .. "   Loaded now: " .. tostring(loaded and true or false)
  if W.early then L[#L + 1] = "It was ALREADY loaded when Mentor started: another addon loaded it, not Mentor."
  elseif W.by then L[#L + 1] = "Mentor loaded it (" .. tostring(W.by) .. ")."
  elseif W.stack then L[#L + 1] = "Another addon loaded it after Mentor started (stack below)."
  elseif loaded then L[#L + 1] = "Loaded, but nothing was seen (it loaded before the watcher)."
  else L[#L + 1] = "Not loaded this session." end
  if W.at then L[#L + 1] = ("Loaded at %.1f s of game time."):format(W.at) end
  if W.trace then L[#L + 1] = "Mentor's own trace: " .. W.trace end
  if W.stack then L[#L + 1] = "Stack at load:"; for line in tostring(W.stack):gmatch("[^\n]+") do L[#L + 1] = "  " .. line:gsub("Interface\\AddOns\\", "") end end
  return table.concat(L, "\n")
end

-- the database table (loads the addon the first time it is asked for)
-- Data mode (Worth settings): "request" (default) loads ForeverDB (about 100 MB) only when a window that needs it asks (F.Db(true)); tooltips and cards use it only when it is already loaded
-- (by that, or by another addon). "always" loads it at the first question of any kind. "off" never loads it.
local function mode() local S = ns.Settings; local m = S and S.Get("worth", "fdb"); return m == "always" and m or (m == "off" and m or "request") end
function F.Mode() return mode() end
-- 5.0.624 SLIM DATA PACKS. The whole of ForeverDB is over 100 MB in memory and froze the game for seconds when it loaded. Mentor now carries the eleven
-- tables it reads as six small load-on-demand packs (AzerothMentor5_DB_*: data derived from ForeverDB by Fatedfr, GPL-3.0). A table is loaded the first
-- time it is asked for, and only that pack: names and gold (Npc) and vendors and quests (Quest) are small and may load by themselves; items, drops, map
-- spots and objects load when a window asks (F.Db(true)) or through F.Need (one pack at a time, never in a fight). If the real ForeverDB is already in
-- memory (another add-on loaded it) it is used as it is and no pack is loaded.
local PACK = { npc = "Npc", gold = "Npc", meta = "Npc", vend = "Quest", qg = "Quest", rew = "Quest", quest = "Quest", qitem = "Quest", qreq = "Quest", item = "Item", drop = "Drop", spm = "Map", qx = "Map", qby = "Map", qpos = "Map", obj = "Obj", odrop = "Obj" }
local LIGHT = { Npc = true, Quest = true }
local got, packMs = {}, {}
F.packMs = packMs
local function packsHere()
  if F.packs ~= nil then return F.packs end
  local f = (_G.C_AddOns and _G.C_AddOns.GetAddOnInfo) or _G.GetAddOnInfo
  local ok, name = false, nil
  if f then ok, name = pcall(f, "AzerothMentor5_DB_Npc") end
  F.packs = (ok and name ~= nil) and true or false
  return F.packs
end
local function loadPack(p)
  if got[p] ~= nil then return got[p] end
  local load_ = (_G.C_AddOns and _G.C_AddOns.LoadAddOn) or _G.LoadAddOn
  local t0 = _G.debugprofilestop and debugprofilestop() or 0
  if load_ then pcall(load_, "AzerothMentor5_DB_" .. p) end
  packMs[p] = (_G.debugprofilestop and debugprofilestop() or 0) - t0
  if packMs[p] >= 100 and ns.Ev and ns.Ev.Note then ns.Ev.Note(("Mentor data pack %s loaded: %.0f ms"):format(p, packMs[p])) end
  local A5 = rawget(_G, "AM5DB"); local okT = false
  if type(A5) == "table" then for k, pk in pairs(PACK) do if pk == p and k ~= "meta" and type(A5[k]) == "table" then okT = true end end end
  got[p] = okT
  return okT
end
local function real() local g = rawget(_G, "ForeverDB"); if type(g) == "table" and type(g.npc) == "table" then return g end end
local function view(full)
  return setmetatable({}, { __index = function(_, k)
    local g = real(); if g then return g[k] end
    local A5 = rawget(_G, "AM5DB"); local v = type(A5) == "table" and A5[k] or nil
    if v ~= nil then return v end
    local p = PACK[k]; if not p or got[p] == false then return nil end
    local m = mode(); if m == "off" then return nil end
    -- 5.0.746: a small pack asked for in the middle of a game event is not loaded there and then (that adds to one long step): it comes a moment later, and the next question finds it
    if not full and LIGHT[p] and ns.Ev and ns.Ev.cur and got[p] == nil then if not F.soon then F.soon = {} end if not F.soon[p] then F.soon[p] = true; F.Need({ k }) end return nil end
    if full or m == "always" or (LIGHT[p] and not (ns.Api and ns.Api.InCombat and ns.Api.InCombat())) then
      if loadPack(p) then A5 = rawget(_G, "AM5DB"); return A5 and A5[k] or nil end
    end
    return nil
  end })
end
local VA, VF = view(false), view(true)
-- is this table in memory now (no loading)
function F.Have(...)
  local g = real(); local A5 = rawget(_G, "AM5DB")
  for i = 1, select("#", ...) do local k = select(i, ...); if not ((g and g[k] ~= nil) or (type(A5) == "table" and A5[k] ~= nil)) then return false end end
  return true
end
-- load the packs for these tables one at a time, a moment apart and never in a fight, then call back (for cards that want the bigger tables without a hitch)
local needQ, needOn = {}, false
local function needStep()
  if #needQ == 0 then needOn = false; return end
  local e = needQ[1]
  if ns.Api and ns.Api.InCombat and ns.Api.InCombat() then ns.Sched.After(2, needStep); return end
  local nextP
  for _, k in ipairs(e.t) do local p = PACK[k]; if p and got[p] == nil and not F.Have(k) then nextP = p; break end end
  if nextP then loadPack(nextP); ns.Sched.After(0.3, needStep); return end
  table.remove(needQ, 1)
  if e.cb then pcall(e.cb, F.Have(unpack(e.t))) end
  ns.Sched.After(0, needStep)
end
function F.Need(tables, cb)
  if mode() == "off" or not packsHere() or real() then if cb then pcall(cb, F.Have(unpack(tables))) end return end
  needQ[#needQ + 1] = { t = tables, cb = cb }
  if not needOn and ns.Sched and ns.Sched.After then needOn = true; ns.Sched.After(0.2, needStep) end
end
function F.Db(load)
  if D then return D end
  if not real() and packsHere() then if mode() == "off" then return nil end return load and VF or VA end
  local g = rawget(_G, "ForeverDB")      -- already in memory (loaded here or by another addon): reading it costs nothing more
  if type(g) == "table" and type(g.npc) == "table" then D = g; return D end
  local m = mode()
  if m == "off" or (not load and m ~= "always") then return nil end
  if tried then return nil end
  tried = true
  if not W.early and not W.stack then W.by = "a Mentor window or feature"; W.trace = _G.debugstack and debugstack(2, 5, 0) or nil; if W.trace then W.trace = W.trace:gsub("Interface\\AddOns\\", ""):gsub("\n", " < ") end end
  local load_ = (_G.C_AddOns and _G.C_AddOns.LoadAddOn) or _G.LoadAddOn
  if load_ then pcall(load_, "ForeverDB") end
  g = rawget(_G, "ForeverDB")
  if type(g) == "table" and type(g.npc) == "table" then D = g end
  return D
end
function F.Installed()
  local f = (_G.C_AddOns and _G.C_AddOns.GetAddOnInfo) or _G.GetAddOnInfo
  if not f then return false end
  local ok, name = pcall(f, "ForeverDB")
  return (ok and name ~= nil) or packsHere()
end
function F.Meta() local d = F.Db(); return d and d.meta or nil end

-- an NPC: name, lowest level, highest level, rank (0 normal, 1 elite, 2 rare elite, 3 boss, 4 rare)
function F.Npc(id)
  local d = F.Db(); local e = d and d.npc and d.npc[tonumber(id) or -1]
  if not e then return nil end
  return e[1], e[3], e[4], e[5]
end
-- average copper per kill, the kills it was counted over
function F.Gold(id)
  local d = F.Db(); local e = d and d.gold and d.gold[tonumber(id) or -1]
  if not e then return nil end
  return tonumber(e[1]), tonumber(e[4])
end
-- who drops an item: { npc, chance (0-1), ... }
function F.Sources(item)
  local d = F.Db(); local e = d and d.drop and d.drop[tonumber(item) or -1]
  if not e then return nil end
  local out = {}
  for i = 1, #e - 1, 2 do out[#out + 1] = { npc = e[i], chance = (tonumber(e[i + 1]) or 0) / 10000 } end
  return out
end
function F.Vendors(item) local d = F.Db(); return d and d.vend and d.vend[tonumber(item) or -1] or nil end

-- what an NPC drops (5.0.721): looked up in the packed drop strings when it is asked for, and the last answers are kept. It used to turn the whole table around and hold both.
-- { { item, chance 0-1 }, ... } best first; nil while the drop data is not in memory
local dropsOf, dropsN = {}, 0
function F.Drops(npc)
  npc = tonumber(npc) or -1; local c = dropsOf[npc]; if c then return c end
  local d = D or F.Db(); local t = d and d.drop; if type(t) ~= "table" then return nil end
  local out = {}; local raw = F.Raw(t)
  if raw then
    local find, sub_ = string.find, string.match; local key = ";" .. npc .. ":"
    for item, s in next, raw do local _, e = find(s, key, 1, true); if e then out[#out + 1] = { item = item, chance = (tonumber(sub_(s, "^%d+", e + 1)) or 0) / 10000 } end end
  else for item, e in pairs(t) do for x = 1, #e - 1, 2 do if e[x] == npc then out[#out + 1] = { item = item, chance = (tonumber(e[x + 1]) or 0) / 10000 } end end end end
  table.sort(out, function(a, b) if a.chance ~= b.chance then return a.chance > b.chance end return a.item < b.item end)
  if dropsN > 120 then dropsOf, dropsN = {}, 0 end dropsOf[npc] = out; dropsN = dropsN + 1
  return out
end
function F.Warm() end      -- nothing to prepare any more
function F.Ready() local d = D or F.Db(); return d ~= nil and type(d.drop) == "table" end
-- an object (chest, node): name, and what it holds { { item, chance 0-1 } }
function F.ObjName(id) local d = F.Db(); local e = d and d.obj and d.obj[tonumber(id) or -1]; return e and e[1] or nil end
function F.ObjDrops(id)
  local d = F.Db(); local e = d and d.odrop and d.odrop[tonumber(id) or -1]
  if not e then return nil end
  local out = {}
  for i = 1, #e - 1, 2 do out[#out + 1] = { item = e[i], chance = (tonumber(e[i + 1]) or 0) / 10000 } end
  return out
end
-- where a creature ("c") or object ("o") stands: the map it has most spawn points on, and the first point there (percent of the map)
function F.Where(kind, id)
  local d = F.Db(); local m = d and d.spm and d.spm[kind .. tostring(id)]
  if type(m) ~= "table" then return nil end
  local best, bn
  for map, pts in pairs(m) do local n = type(pts) == "table" and #pts or 0; if not bn or n > bn then best, bn = map, n end end
  if not best then return nil end
  local p = m[best]
  return best, p and p[1] and p[1] / 10, p and p[2] and p[2] / 10
end
-- everything with a spawn on a map: { c = { npc ids }, o = { object ids } } (the index is built once, the first time it is asked for)
local onMap = {}
function F.OnMap(map)
  local d = F.Db(); map = tonumber(map) or -1; if not (d and type(d.spm) == "table") then return nil end
  if onMap[map] then return onMap[map] end
  local t, any = { c = {}, o = {} }, false; local raw = F.Raw(d.spm); local key = ";" .. map .. ":"
  for k, m in next, raw or d.spm do
    if (raw and m:find(key, 1, true)) or (not raw and type(m) == "table" and m[map]) then
      local kind, id = tostring(k):match("^(%a)(%d+)$"); id = tonumber(id); local l = id and ((kind == "c" and t.c) or (kind == "o" and t.o)) or nil
      if l then l[#l + 1] = id; any = true end
    end
  end
  table.sort(t.c); table.sort(t.o)
  local n = 0; for _ in pairs(onMap) do n = n + 1 end if n >= 4 then onMap = {} end      -- the last few maps only
  onMap[map] = any and t or nil
  return onMap[map]
end
function F.Status()
  local m = F.Meta()
  local pk = {}; for p, okp in pairs(got) do pk[#pk + 1] = ("%s %s (%.0f ms)"):format(p, okp and "loaded" or "FAILED", packMs[p] or 0) end; table.sort(pk)
  return table.concat({ "Slim data packs: " .. (packsHere() and (#pk > 0 and table.concat(pk, ", ") or "installed, none loaded yet") or "not installed"), "ForeverDB | installed: " .. tostring(F.Installed()), "loaded: " .. tostring(D ~= nil) .. (m and (" | build " .. tostring(m.build)) or ""),
    "drop index: " .. (F.Ready() and "ready" or "not in memory") }, "\n")
end
ns.Mark("Core/FDB")

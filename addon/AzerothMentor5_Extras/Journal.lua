-- Dungeon journal (ported from the 4.6 Journal): every dungeon the data knows, its bosses (with the game's own picture of the boss when the id is known), what each boss can drop with a tag
-- on the items that would beat what you wear, the dungeon's quests (with Done / You have it, your side first), and where each boss stands on the floor map. Inside a dungeon it opens on that
-- dungeon. Bosses you meet in a dungeon are learned (name -> creature id) for the picture, only while you are inside one. The game's own Adventure Guide (Encounter Journal) can be asked for
-- boss icons and loot where this client has one; it is saved so it works offline. A boss list is not a drop promise. The window itself is in JournalWin.lua (5.0.682).
local ns = AzerothMentor5NS
local J = {}
ns.Journal = J
local S, A = ns.Settings, ns.Api
local sel = { dungeon = nil, boss = nil, quest = nil }
J.sel = sel
local cmp = {}   -- item id -> comparison result (false = none)
local QC = { [1] = "ffffff", [2] = "1eff00", [3] = "0070dd", [4] = "a335ee", [5] = "ff8000" }
local function data() ns.Load("dj"); local D = ns.Data and ns.Data.DJ; return type(D) == "table" and D or {} end
local function norm(s) return (tostring(s or ""):lower():gsub("^the ", ""):gsub("[^%w]", "")) end
local function level() local P = ns.State and ns.State.Player and ns.State.Player() or {}; return tonumber(P.level) or 1 end
function J.Dungeons(all)      -- all: the raids too (5.0.839); without it only dungeons, for everything that looks for one at your level
  local out = {}
  if all then data(); for slug, d in pairs(ns.Data and ns.Data.RAIDS or {}) do out[#out + 1] = { slug = slug, d = d } end end
  for slug, d in pairs(data()) do if type(d) == "table" and type(d.boss) == "table" then out[#out + 1] = { slug = slug, d = d } end end
  table.sort(out, function(a, b) local la, lb = tonumber(a.d.lo) or 99, tonumber(b.d.lo) or 99; if la ~= lb then return la < lb end return tostring(a.d.name) < tostring(b.d.name) end)
  return out
end
-- the dungeon you are standing in, from the instance name
function J.Here()
  local inst, kind = A.Safe(_G.IsInInstance)
  if not inst or (kind ~= "party" and kind ~= "raid") then return nil end
  local name = A.Str((A.Safe(_G.GetInstanceInfo)))
  if not name then return nil end
  local nn = norm(name)
  for _, e in ipairs(J.Dungeons(true)) do local dn = norm(e.d.name); if dn == nn or dn:sub(1, #nn) == nn or nn:sub(1, #dn) == dn then return e.slug end end
end
local function compare(id)
  if cmp[id] ~= nil then return cmp[id] or nil end
  local G = ns.Gear
  if not (G and G.Compare) then return nil end
  local ok, c = pcall(G.Compare, "item:" .. id)
  if ok and type(c) == "table" then
    if c.kind == "pending" then return nil end
    cmp[id] = (c.kind == "empty" or c.kind == "upgrade") and c or false
  else cmp[id] = false end
  return cmp[id] or nil
end
local function itemRow(id, nm)
  local n, link, q, _, _, _, sub, _, loc, tex = A.Safe(ns.Api.Old.GetItemInfo, id)
  if not n then local _, _, s2, l2 = A.ItemFast(id); sub, loc = s2, l2 end      -- the game has not sent the item yet: its kind is known at once, so a drop never just says "Item"
  local locName = type(loc) == "string" and loc ~= "" and _G[loc] or nil
  local what = (type(locName) == "string" and locName or "") .. ((type(sub) == "string" and sub ~= "") and ((locName and ", " or "") .. sub) or "")
  local col = tonumber(q) and QC[math.max(1, math.min(5, q))]
  local c = compare(id)
  local tag = c and (c.kind == "empty" and "  |cff40d95aFills a slot|r" or ("  |cff40d95a+" .. math.floor((tonumber(c.pct) or 0) + .5) .. "%|r")) or ""
  return { a = (col and ("|cff" .. col) or "") .. (n or nm or ("item " .. id)) .. (col and "|r" or "") .. tag, b = what, icon = tex or select(5, A.ItemFast(id)) or "Interface\\Icons\\INV_Misc_QuestionMark", link = link or ("item:" .. id) }
end

-- ---------- extra data: Mentor's written quests and boss levels (DJX.lua), the quests and positions in DJ.lua ----------
local function jx(d)
  local t = ns.Data and rawget(ns.Data, "JOURNAL"); if type(t) ~= "table" then return {} end
  local nd = norm(d and d.name)
  for k, v in pairs(t) do if norm(k) == nd then return v end end
  return {}
end
local function mdb() AzerothMentor5DB.m = AzerothMentor5DB.m or {}; return AzerothMentor5DB.m end
local function cacheOf(d) local c = mdb().journalCache; return c and d and c[d.name] end
local function seen(name) local s = mdb().npcSeen; return s and s[name] or nil end
local function questsOf(d)
  local list, have = {}, {}; local _, cls = _G.UnitClass("player")
  for _, q in ipairs(jx(d).quests or {}) do list[#list + 1] = q; have[norm(q[1])] = true end
  for _, q in ipairs(d.quests or {}) do
    local k = norm(q[2]) .. (q[4] or "U")      -- by side too: two quests can share a name, one for each side (only the first was kept, so one side never saw theirs)
    if not have[norm(q[2])] and not have[k] and (not q[6] or q[6] == cls) then      -- 5.0.841: a class quest (q[6]) only for that class
      have[k] = true
      list[#list + 1] = { q[2], q[3] or 1, q[4] == "A" and "Alliance" or q[4] == "H" and "Horde" or "Both", objective = (q[5] and q[5] ~= "") and q[5] or nil, qid = q[1], unsure = q[4] == "U" }
    end
  end
  return list
end
J.QuestsOf = questsOf
local function doneQuest(qid)
  if not qid then return false end
  local QL = _G.C_QuestLog
  if QL and QL.IsQuestFlaggedCompleted and A.Yes(QL.IsQuestFlaggedCompleted, qid) then return true end
  return _G.IsQuestFlaggedCompleted and A.Yes(_G.IsQuestFlaggedCompleted, qid) or false
end
local function inQuestLog(title)
  local QL = _G.C_QuestLog
  if QL and QL.GetNumQuestLogEntries and QL.GetInfo then
    for i = 1, tonumber((A.Safe(QL.GetNumQuestLogEntries))) or 0 do local qi = A.Safe(QL.GetInfo, i); if type(qi) == "table" and qi.title == title then return true end end
  elseif _G.GetNumQuestLogEntries and _G.GetQuestLogTitle then
    for i = 1, tonumber((A.Safe(_G.GetNumQuestLogEntries))) or 0 do if (A.Safe(_G.GetQuestLogTitle, i)) == title then return true end end
  end
  return false
end
local function side()
  local v = mdb().journalSide; if v == "Alliance" or v == "Horde" then return v end
  local f = A.Safe(_G.UnitFactionGroup, "player"); return f == "Horde" and "Horde" or "Alliance"
end
-- text broken into rows (the list rows are one line each)
local function wrap(list, text, n, extra)
  text = tostring(text or ""); local line = ""
  for w in text:gmatch("%S+") do
    if #line + #w + 1 > n and line ~= "" then local r = { a = line }; if extra then for k, v in pairs(extra) do r[k] = v end end list[#list + 1] = r; line = w else line = (line == "" and w or (line .. " " .. w)) end
  end
  if line ~= "" then local r = { a = line }; if extra then for k, v in pairs(extra) do r[k] = v end end list[#list + 1] = r end
end

-- ---------- the game's Adventure Guide (Encounter Journal), when this client has one ----------
local function ejReady()
  return _G.EJ_GetNumTiers and _G.EJ_SelectTier and _G.EJ_GetInstanceByIndex and _G.EJ_SelectInstance and _G.EJ_GetEncounterInfoByIndex and _G.EJ_SelectEncounter and _G.EJ_GetNumLoot and _G.C_EncounterJournal and _G.C_EncounterJournal.GetLootInfoByIndex
end
function J.Scan(onlyName)
  local m = mdb()
  if not ejReady() then m.journalScan = { unavailable = true }; return 0, 0 end
  m.journalCache = m.journalCache or {}
  local scan, found = {}, 0
  pcall(function()
    for t = 1, math.min(tonumber(_G.EJ_GetNumTiers()) or 0, 40) do
      _G.EJ_SelectTier(t)
      for _, raid in ipairs({ false, true }) do
        local i = 1
        while i < 400 do
          local id, nm = _G.EJ_GetInstanceByIndex(i, raid)
          if type(id) ~= "number" or type(nm) ~= "string" then break end
          scan[#scan + 1] = (raid and "raid: " or "") .. nm
          if not raid and (not onlyName or norm(nm) == norm(onlyName)) then
            pcall(function()
              _G.EJ_SelectInstance(id)
              local j = 1
              while j < 60 do
                local en, _, eid = _G.EJ_GetEncounterInfoByIndex(j)
                if type(en) ~= "string" then break end
                _G.EJ_SelectEncounter(eid)
                local rec = { loot = {} }
                local _, _, _, _, icon; if _G.EJ_GetCreatureInfo then _, _, _, _, icon = _G.EJ_GetCreatureInfo(1, eid) end
                if icon then rec.icon = icon end
                for k = 1, math.min(tonumber(_G.EJ_GetNumLoot()) or 0, 60) do
                  local li = _G.C_EncounterJournal.GetLootInfoByIndex(k)
                  if li and li.name then rec.loot[#rec.loot + 1] = { li.name, li.itemID } end
                end
                m.journalCache[nm] = m.journalCache[nm] or {}
                m.journalCache[nm][en] = rec; found = found + 1
                j = j + 1
              end
            end)
          end
          i = i + 1
        end
      end
    end
  end)
  m.journalScan = scan
  return #scan, found
end

-- ---------- learning boss ids: only while you stand inside a dungeon ----------
local function learn(unit)
  if type(unit) ~= "string" or not A.Yes(_G.UnitExists, unit) then return end
  local c = A.Safe(_G.UnitClassification, unit)
  if c ~= "elite" and c ~= "worldboss" and c ~= "rareelite" then return end
  if A.Yes(_G.UnitPlayerControlled, unit) then return end
  local g, nm = A.Safe(_G.UnitGUID, unit), A.Safe(_G.UnitName, unit)
  if not (A.Str(g) and A.Str(nm)) then return end
  local id = tonumber((select(6, strsplit("-", g)))); if not id then return end
  local m = mdb(); m.npcSeen = m.npcSeen or {}
  if m.npcSeen[nm] ~= id then local n = 0; for _ in pairs(m.npcSeen) do n = n + 1 end if n < 600 then m.npcSeen[nm] = id end end
end
local learning
local function watch(on)
  if on == learning then return end
  learning = on
  if on then
    ns.Ev.On("PLAYER_TARGET_CHANGED", "journal", function() learn("target") end)
    ns.Ev.On("UPDATE_MOUSEOVER_UNIT", "journal", function() learn("mouseover") end)
    ns.Ev.On("NAME_PLATE_UNIT_ADDED", "journal", function(_, u) learn(u) end)
    ns.Ev.On("INSTANCE_ENCOUNTER_ENGAGE_UNIT", "journal", function() for i = 1, 5 do learn("boss" .. i) end end)
  else for _, e in ipairs({ "PLAYER_TARGET_CHANGED", "UPDATE_MOUSEOVER_UNIT", "NAME_PLATE_UNIT_ADDED", "INSTANCE_ENCOUNTER_ENGAGE_UNIT" }) do ns.Ev.Off(e, "journal") end end
end
local function atDoor()
  local on = false
  if ns.Modules.IsOn("journal") then local inst, kind = A.Safe(_G.IsInInstance); on = inst and (kind == "party" or kind == "raid") or false end
  watch(on)
end
ns.Ev.On("PLAYER_ENTERING_WORLD", "journal", atDoor)
ns.Ev.Login("journal", atDoor)

-- ---------- rows ----------
local function bossIcon(d, b, first)
  local c = cacheOf(d); local r = c and c[b[1]]
  if r and r.icon then return r.icon end
  if first then local ic = select(5, A.ItemFast(first)); if ic then return ic end end
  return "Interface\\Icons\\INV_Misc_Bone_HumanSkull_01"
end
local function lootOf(d, b)   -- { itemID, name, ... } from the data, else what the Adventure Guide gave
  if type(b[3]) == "table" and #b[3] > 0 then return b[3] end
  local c = cacheOf(d); local r = c and c[b[1]]
  if r and r.loot and #r.loot > 0 then local t = {}; for _, it in ipairs(r.loot) do t[#t + 1] = it[2] or 0; t[#t + 1] = it[1] end return t end
  return {}
end
-- 5.0.607: the pictures of what a boss drops, for the boss rows (the game knows an item's picture without loading the item)
local function lootIcons(loot)
  local out = {}
  for i = 1, #loot, 2 do
    local id = tonumber(loot[i])
    if id and id > 0 then
      local tex = (_G.C_Item and _G.C_Item.GetItemIconByID and A.Safe(_G.C_Item.GetItemIconByID, id)) or (ns.Api.Old.GetItemIcon and A.Safe(ns.Api.Old.GetItemIcon, id))
      out[#out + 1] = { tex, "item:" .. id }
    end
  end
  return out
end
-- instance ids of the dungeons, for runs saved before the name was kept
local INST = { [33] = "Shadowfang Keep", [34] = "The Stockade", [36] = "The Deadmines", [43] = "Wailing Caverns", [47] = "Razorfen Kraul", [48] = "Blackfathom Deeps", [70] = "Uldaman", [90] = "Gnomeregan", [109] = "Sunken Temple",
  [129] = "Razorfen Downs", [189] = "Scarlet Monastery", [209] = "Zul'Farrak", [229] = "Blackrock Spire", [230] = "Blackrock Depths", [289] = "Scholomance", [329] = "Stratholme", [349] = "Maraudon", [389] = "Ragefire Chasm", [429] = "Dire Maul",
  -- 5.0.644: the dungeons and raids that are new in Forever (ids from the game's own map table, the same ids the run log saves), so a run there has its name
  [2720] = "The Searing Basin", [2784] = "Demon Fall Canyon", [2789] = "The Tainted Scar", [2791] = "Storm Cliffs", [2804] = "The Crystal Vale", [2806] = "Shadow Hold", [2807] = "Burning of Andorhal",
  [2817] = "Starfall Barrow Den", [2832] = "Nightmare Grove", [2853] = "Deadwind Pass", [2856] = "Scarlet Enclave", [2875] = "Karazhan Crypts", [2902] = "The Scarab Dais", [2959] = "City of Dalaran",
  [2970] = "The Drowned City", [2974] = "Blackmaw Hold", [2994] = "Alcaz Prison", [2998] = "Excavation Site: Wetlands", [2999] = "Ruins of Lordaeron", [3065] = "The Hall of Thanes", [3109] = "Manor Mistmantle",
  [169] = "Emerald Dream", [269] = "Caverns of Time", [409] = "Molten Core", [469] = "Blackwing Lair", [533] = "Naxxramas" }
local GREEN, GOLD, BLUE, GREY = { .25, .85, .35 }, { 1, .82, .3 }, { .35, .6, 1 }, { .5, .5, .56 }
-- 5.0.394 UPGRADES: for every dungeon, how many boss drops beat what you wear (now), and which ones unlock in the next levels (look-ahead). ForeverDB item data only, counted when the tab opens.
local ARMOR = { MAGE = { 1 }, PRIEST = { 1 }, WARLOCK = { 1 }, ROGUE = { 1, 2 }, DRUID = { 1, 2 }, SHAMAN = { 1, 2 }, HUNTER = { 1, 2 }, PALADIN = { 1, 2, 3 }, WARRIOR = { 1, 2, 3 } }
local function wearable(sub, cls, lv)       -- armor only: the weapon types differ too much per class to guess, so weapons are left out of the count
  if cls ~= 4 then return false end
  local tok = _G.UnitClass and select(2, _G.UnitClass("player")); local list = tok and ARMOR[tok]; if not list then return false end
  if sub == 0 or sub == nil then return true end
  for _, k in ipairs(list) do if k == sub then return true end end
  return (tok == "SHAMAN" or tok == "HUNTER") and lv >= 40 and sub == 3 or ((tok == "PALADIN" or tok == "WARRIOR") and lv >= 40 and sub == 4) or false
end
-- can this class use the item at all: armor by kind (shields and relics by class), weapons by the list in Core/Api. nil = not worn (a quest item, a recipe): always shown
local function canUse(cls, sub)
  local tok = _G.UnitClass and select(2, _G.UnitClass("player")); sub = tonumber(sub)
  if cls == 2 then
    local l = tok and ns.WEAPON_USE[tok]; if not l or not sub then return true end
    if sub == 14 or sub == 20 then return true end      -- miscellaneous and fishing poles: anyone
    for _, k in ipairs(l) do if k == sub then return true end end
    return false
  elseif cls == 4 then
    if sub == 6 then return tok == "WARRIOR" or tok == "PALADIN" or tok == "SHAMAN" end
    if sub == 7 then return tok == "PALADIN" elseif sub == 8 then return tok == "DRUID" elseif sub == 9 then return tok == "SHAMAN" end
    if sub and sub >= 1 and sub <= 4 then return wearable(sub, cls, 60) end
  end
  return true
end
local upc = {}
function J.Upgrades(d, lv, load)       -- { now = n, ahead = { {req=, id=, name=, boss=} ... } }   load = true only from the journal window itself
  local k = tostring(d.name) .. ":" .. lv; if upc[k] then return upc[k] end
  local have = ns.FDB and ns.FDB.Db(load and true or nil)
  local GF = ns.GearFind; if not (GF and GF.Beats) then ns.Load("items"); GF = ns.GearFind end
  local r = { now = 0, ahead = {}, items = {} }
  if not (GF and GF.Beats) then return r end
  local span = tonumber(S.Get("journal", "aheadLevels")) or 5
  for _, b in ipairs(d.boss or {}) do
    local loot = lootOf(d, b)
    for i = 1, #loot, 2 do
      local id = tonumber(loot[i])
      local req, pct, empty, sub, cls; if id then req, pct, empty, sub, cls = GF.Beats(id, load) end
      if req and wearable(tonumber(sub), cls, lv) then
        if req <= lv then r.now = r.now + 1; r.items[#r.items + 1] = { id = id, name = loot[i + 1], boss = b[1], pct = pct, empty = empty }
        elseif req <= lv + span then r.ahead[#r.ahead + 1] = { req = req, id = id, name = loot[i + 1], boss = b[1], pct = pct, empty = empty } end
      end
    end
  end
  if have and (not ns.FDB.Have or ns.FDB.Have("item")) then upc[k] = r end      -- an answer made without the database is not kept
  return r
end
-- the quest giver's spot from ForeverDB, for the Lead me there arrow (Places)
local function giverSpot(qid)
  local F = ns.FDB; local D = F and F.Db(true); if not (qid and D and D.qg and D.qg[qid]) then return nil end
  local g = D.qg[qid][1]; local gid = g and tonumber(tostring(g):match("%d+")); if not gid then return nil end
  local m, x, y = F.Where("c", gid); if not (m and x and y) then return nil end
  return m, x, y, F.Npc(gid)
end
local function lead(label, m, x, y)
  if A.InCombat and A.InCombat() then return end
  if not (ns.Places and ns.Places.Lead) then ns.Load("world") end
  if ns.Places and ns.Places.Lead then ns.Places.Lead({ label = label, map = m, get = function() return x, y end }) end
end
function J.Rows()
  local win = J.win; if not win then return {} end
  local list = {}
  local D = data()
  if win.tab == "runs" then      -- 5.0.612: your run history (kept by the Dungeon bar at every boss kill and drop)
    local M = _G.AzerothMentor5DB and _G.AzerothMentor5DB.m or {}
    if not M.runLogSeeded then      -- once: the runs the bar already remembered (one per dungeon, no group) so the tab is not empty
      M.runLogSeeded = true; M.runLog = M.runLog or {}
      if #M.runLog == 0 and type(M.dungeonRuns) == "table" then
        local tmp = {}
        for inst, r in pairs(M.dungeonRuns) do
          if type(r) == "table" and type(r.k) == "table" and next(r.k) then
            local n = 0; for _ in pairs(r.k) do n = n + 1 end
            local e = { i = inst, n = INST[tonumber(inst) or 0], t1 = r.t or 0, k = n, of = n, g = {}, d = {}, old = true }
            for bi, dl in pairs(r.d or {}) do for _, x in ipairs(dl) do e.d[#e.d + 1] = { id = x.id, nm = x.nm, who = x.who, b = bi } end end
            tmp[#tmp + 1] = e
          end
        end
        table.sort(tmp, function(x, y) return (x.t1 or 0) < (y.t1 or 0) end)
        for _, e in ipairs(tmp) do M.runLog[#M.runLog + 1] = e end
      end
    end
    local log = M.runLog or {}
    for _, r in ipairs(log) do if r.old and r.n and not INST[tonumber(r.i) or 0] then r.n = nil end end      -- a carried-over run only keeps a name that is certain
    local me = A.Str(A.Safe(_G.UnitName, "player")) or ""
    local function mins(sec) sec = tonumber(sec) or 0; if sec < 60 then return "under 1m" end if sec >= 3600 then return ("%dh %dm"):format(math.floor(sec / 3600), math.floor(sec % 3600 / 60)) end return ("%dm"):format(math.floor(sec / 60 + .5)) end
    local function clean(w) w = tostring(w or "?"):gsub("^|H[^|]*|h%[[^%]]-%]|h:%s*", ""):gsub("^%[Loot%]:%s*", ""):gsub("^Loot:%s*", ""); return w end      -- "You" stays: it was whoever you played then
    -- 5.0.722: every class ever saved for a name, so a winner has a colour and icon even where the run itself did not keep the group
    local cls = {}
    for _, r in ipairs(log) do for _, m in ipairs(r.g or {}) do if (m[2] or "") ~= "" then cls[m[1]] = m[2] end end end
    cls[me] = ns.State.Player().classKey or cls[me]
    local function classOf(nm, r)      -- loot lines write "Tam Druid" where the group list says "Tam": a first name only counts inside its own run (several characters share one)
      local f, t = tostring(nm):match("^%S+"), nil
      for _, m in ipairs(r.g or {}) do if m[1] == nm and (m[2] or "") ~= "" then return m[2] end if tostring(m[1]):match("^%S+") == f then if t and t ~= m[2] then t = "?" else t = m[2] end end end
      if t and t ~= "?" and t ~= "" then return t end
      return cls[nm]
    end
    local function cname(nm, tok) local c = _G.RAID_CLASS_COLORS and tok and _G.RAID_CLASS_COLORS[tok]; if c and c.r then return ("|cff%02x%02x%02x%s|r"):format(c.r * 255, c.g * 255, c.b * 255, nm) end return nm end
    local by, order = {}, {}
    for _, r in ipairs(log) do
      local key = tostring((r.n and r.n ~= "") and r.n or r.i)
      if not by[key] then by[key] = { name = (r.n and r.n ~= "") and r.n or INST[tonumber(r.i) or 0] or ("Dungeon " .. tostring(r.i)), runs = {} }; order[#order + 1] = key end
      table.insert(by[key].runs, 1, r)      -- newest first
    end
    table.sort(order, function(x, y) return (by[x].runs[1].t1 or 0) > (by[y].runs[1].t1 or 0) end)
    list[#list + 1] = { a = ("Runs: %d kept"):format(#log), head = true }
    if #log == 0 then list[#list + 1] = { a = "No runs yet. A run is saved when you kill a dungeon boss with the Dungeon bar on." } return list end
    for _, key in ipairs(order) do
      local g = by[key]; local best, sum, cnt, wins, drops = nil, 0, 0, 0, 0
      for _, r in ipairs(g.runs) do
        local dur = (r.t0 and r.t1 and (r.k or 0) >= (r.of or 99) and r.t1 > r.t0) and (r.t1 - r.t0) or nil      -- only full clears count for the times
        if dur then cnt = cnt + 1; sum = sum + dur; if not best or dur < best then best = dur end end
        for _, x in ipairs(r.d or {}) do drops = drops + 1; local w = clean(x.who); if w == me or w == "You" then wins = wins + 1 end end
      end
      local bits = { (#g.runs == 1) and "1 run" or (#g.runs .. " runs") }
      if best then bits[#bits + 1] = "best " .. mins(best); bits[#bits + 1] = "average " .. mins(sum / cnt) end
      if drops > 0 then bits[#bits + 1] = (wins > 0) and ("%d %s, %d yours"):format(drops, drops == 1 and "drop" or "drops", wins) or (drops .. (drops == 1 and " drop" or " drops")) end
      list[#list + 1] = { a = g.name .. "   |cff9a9aa6" .. table.concat(bits, ", ") .. "|r", head = true }
      for ri, r in ipairs(g.runs) do
        if ri > 8 then list[#list + 1] = { a = ("... and %d older"):format(#g.runs - 8) } break end
        local who, tipG = {}, {}
        for _, m in ipairs(r.g or {}) do if m[1] ~= me then who[#who + 1] = cname(m[1], m[2]) end; tipG[#tipG + 1] = cname(m[1], m[2]) end
        local icons, tipD, mine = {}, {}, 0
        for _, x in ipairs(r.d or {}) do
          local id = tonumber(x.id)
          if id then icons[#icons + 1] = { (_G.C_Item and _G.C_Item.GetItemIconByID and A.Safe(_G.C_Item.GetItemIconByID, id)) or (ns.Api.Old.GetItemIcon and A.Safe(ns.Api.Old.GetItemIcon, id)), "item:" .. id } end
          local w = clean(x.who); if w == me or w == "You" then mine = mine + 1 end
          tipD[#tipD + 1] = ("%s: %s%s"):format(tostring(x.nm or ("item " .. tostring(x.id))), (w == me or w == "You") and "|cff66e673you|r" or w, x.bn and ("  (" .. x.bn .. ")") or "")
        end
        -- left: when, how long, how far. Right: who with, then the drops as pictures (so the text stays short enough for them to fit)
        local left = { date and date("%b %d", r.t1 or 0) or "?" }
        if r.t0 and r.t1 and r.t1 > r.t0 then left[#left + 1] = mins(r.t1 - r.t0) end
        left[#left + 1] = ("%d/%d bosses"):format(r.k or 0, math.max(r.of or 0, r.k or 0))
        if mine > 0 then left[#left + 1] = ("|cff66e673%d yours|r"):format(mine) end
        local parts = {}
        if #who > 2 then parts[#parts + 1] = table.concat({ who[1], who[2] }, ", ") .. " +" .. (#who - 2) elseif #who > 0 then parts[#parts + 1] = table.concat(who, ", ") elseif #(r.g or {}) == 1 then parts[#parts + 1] = "solo" end
        while #icons > 6 do table.remove(icons) end
        local tip = { g.name .. ", " .. (date and date("%b %d %H:%M", r.t1 or 0) or "") }
        if r.old then tip[#tip + 1] = "Saved before run history existed: no group or time." end
        if #tipG > 0 then tip[#tip + 1] = "Group: " .. table.concat(tipG, ", ") end
        for _, t in ipairs(tipD) do tip[#tip + 1] = t end
        -- 5.0.722: the group with classes and who won each drop, written out under the run. The newest run of a dungeon is open, a click opens or closes any run
        J.runOpen = J.runOpen or {}; local ok = tostring(r.t1) .. tostring(r.i); local open = J.runOpen[ok]; if open == nil then open = ri == 1 end
        local seen, names = {}, {}
        for _, m in ipairs(r.g or {}) do names[#names + 1] = m[1]; seen[tostring(m[1])] = true end
        local saved = #names > 0
        if not saved then for _, x in ipairs(r.d or {}) do local w = clean(x.who); if w ~= "?" and w ~= "Nobody" and not seen[w] then seen[w] = true; names[#names + 1] = w end end end
        local function person(nm)
          if nm == "You" then return "|cff66e673You|r" end
          local tok = classOf(nm, r); if not tok then return nm end
          return ("|TInterface\\Icons\\ClassIcon_%s:14:14:0:0:64:64:5:59:5:59|t %s"):format(tok:sub(1, 1) .. tok:sub(2):lower(), cname(nm, tok))
        end
        tip[#tip + 1] = open and "Click: close." or "Click: the group and who won what."
        list[#list + 1] = { a = table.concat(left, "   "), b = not open and table.concat(parts, ", ") or nil, icons = not open and icons or nil, tip = tip, click = function() J.runOpen[ok] = not open; J.Paint() end }
        if open then
          local p = {}; for _, nm in ipairs(names) do p[#p + 1] = person(nm) end
          if #p > 0 then list[#list + 1] = { a = (saved and "|cff9a9aa6Group|r   " or "|cff9a9aa6Winners|r   ") .. table.concat(p, "   "), tip = { saved and "Group" or "Winners", saved and "Everyone who was in the group at a boss or a roll, in class colour." or "This run was saved before the group was kept, so only the names from the loot are known, without classes." } } end
          for _, x in ipairs(r.d or {}) do
            local id = tonumber(x.id); local it = id and A.ItemInfo(id); local w = clean(x.who); local q = it and it.quality and _G.ITEM_QUALITY_COLORS and _G.ITEM_QUALITY_COLORS[it.quality]
            local nm = tostring(x.nm or (it and it.name) or ("item " .. tostring(x.id)))
            if q and q.r then nm = ("|cff%02x%02x%02x%s|r"):format(q.r * 255, q.g * 255, q.b * 255, nm) end
            local how = x.how and x.how ~= "Roll" and x.how ~= "Pass" and ("  |cff9a9aa6%s%s|r"):format(x.how, x.roll and (" " .. x.roll) or "") or ""
            list[#list + 1] = { icon = (it and it.icon) or (id and ns.Api.Old.GetItemIcon and A.Safe(ns.Api.Old.GetItemIcon, id)) or "Interface\\Icons\\INV_Misc_QuestionMark", a = nm, b = (w == "Nobody" and "|cff9a9aa6everyone passed|r" or w == "?" and "|cff9a9aa6winner not seen|r" or person(w)) .. how, link = id and ("item:" .. id) or nil }
          end
          if #(r.d or {}) == 0 then list[#list + 1] = { a = "|cff9a9aa6No drops saved.|r" } end
        end
      end
    end
    return list
  end
  if win.tab == "ahead" then
    local lv = level(); local span = tonumber(S.Get("journal", "aheadLevels")) or 5
    list[#list + 1] = { a = ("Look-ahead: armor that unlocks in the next %d levels"):format(span), head = true }
    local by = {}
    for _, e in ipairs(J.Dungeons()) do
      local u = J.Upgrades(e.d, lv, true)
      for _, it in ipairs(u.ahead) do local k = it.req; by[k] = by[k] or {}; by[k][e.slug] = by[k][e.slug] or { d = e.d, n = 0, first = it }; by[k][e.slug].n = by[k][e.slug].n + 1 end
    end
    local lvls = {}; for k in pairs(by) do lvls[#lvls + 1] = k end; table.sort(lvls)
    for _, k in ipairs(lvls) do
      local tot = 0; for _, v in pairs(by[k]) do tot = tot + v.n end
      list[#list + 1] = { a = ("Level %d"):format(k), head = true, tint = { 1, .82, .3, .10 }, accent = GOLD, chip = { ("in %d level%s"):format(k - lv, k - lv == 1 and "" or "s"), GOLD } }
      local ds = {}; for slug, v in pairs(by[k]) do ds[#ds + 1] = { slug = slug, v = v } end; table.sort(ds, function(x, y) return tostring(x.v.d.name) < tostring(y.v.d.name) end)
      for _, e in ipairs(ds) do
        list[#list + 1] = { a = tostring(e.v.d.name), b = tostring(e.v.first.name or "?"), slug = e.slug, link = "item:" .. e.v.first.id, accent = GOLD,
          chip = { ("%d item%s"):format(e.v.n, e.v.n == 1 and "" or "s"), GOLD }, frac = { e.v.n / math.max(1, tot), GOLD },
          tip = { tostring(e.v.d.name), ("%d armor drops unlock at level %d. First one: %s from %s."):format(e.v.n, k, tostring(e.v.first.name or "?"), tostring(e.v.first.boss)), "Click for its bosses." }, click = function() sel.dungeon, sel.boss, sel.quest = e.slug, nil, nil; win.tab = "bosses"; J.Paint() end }
      end
    end
    if #lvls == 0 then list[#list + 1] = { a = "Nothing in a dungeon beats what you wear in the next levels." } end
    return list
  end
  if win.tab == "pickup" then   -- 5.0.488: every dungeon quest you can pick up at your level, dungeons in the order to do them
    local lv, fac = level(), side()
    local ready, soon, doneN = {}, {}, 0
    for _, e in ipairs(J.Dungeons()) do
      local d = e.d; local r, nx, dn = {}, nil, 0
      for _, q in ipairs(questsOf(d)) do
        if q[3] == "Both" or q[3] == fac then
          local req = tonumber(q[2]) or 1
          if q.qid and doneQuest(q.qid) then dn = dn + 1
          elseif req <= lv then r[#r + 1] = q
          elseif not nx or req < nx then nx = req end
        end
      end
      doneN = doneN + dn
      table.sort(r, function(x, y) local a2, b2 = tonumber(x[2]) or 1, tonumber(y[2]) or 1; if a2 ~= b2 then return a2 < b2 end return tostring(x[1]) < tostring(y[1]) end)
      if #r > 0 then ready[#ready + 1] = { e = e, q = r } elseif nx then soon[#soon + 1] = { e = e, lvl = nx } end
    end
    table.sort(soon, function(x, y) if x.lvl ~= y.lvl then return x.lvl < y.lvl end return (tonumber(x.e.d.lo) or 99) < (tonumber(y.e.d.lo) or 99) end)
    list[#list + 1] = { a = "Dungeon quests: pick up in this order", head = true, accent = GOLD, tint = { 1, .82, .3, .08 }, chip = { ("level %d"):format(lv), GOLD } }
    if #ready == 0 then list[#list + 1] = { a = "|cff9a9a9aNo dungeon quest is open at your level right now.|r", accent = GREY } end
    for n, g in ipairs(ready) do
      local d = g.e.d; local lo, hi = tonumber(d.lo), tonumber(d.hi)
      local inr = lo and hi and lv >= lo and lv <= hi
      list[#list + 1] = { a = ("%d. %s"):format(n, tostring(d.name)), b = (lo and hi and ("levels %d-%d  "):format(lo, hi) or "") .. (d.zone and ("in " .. d.zone) or ""), slug = g.e.slug,
        accent = inr and GREEN or GOLD, tint = inr and { .25, .85, .35, .07 } or nil, chip = { ("%d to pick up"):format(#g.q), GREEN },
        tip = { tostring(d.name), inr and "Your level is inside this dungeon's range." or (lo and lv < lo and "Above your level for the run itself, but the quests can be picked up now." or "Past this dungeon's range: the quests are still open."), "Click for its quests, bosses and the map." },
        click = function() sel.dungeon, sel.boss, sel.quest = g.e.slug, nil, nil; win.tab = "quests"; J.Paint() end }
      for _, q in ipairs(g.q) do
        local log = inQuestLog(q[1])
        list[#list + 1] = { a = "      " .. tostring(q[1]), b = log and "in your log" or ("level " .. tostring(q[2])), accent = log and BLUE or GREEN, chip = log and { "have it", BLUE } or nil,
          tip = { tostring(q[1]), q.objective or "", q.start and ("Starts: " .. q.start) or nil } }
      end
    end
    if #soon > 0 then
      list[#list + 1] = { a = "Coming up", head = true, chip = { tostring(#soon), GOLD } }
      for _, g in ipairs(soon) do
        local d = g.e.d
        list[#list + 1] = { a = tostring(d.name), b = ("quests open at level %d"):format(g.lvl), slug = g.e.slug, accent = GREY, chip = { ("in %d level%s"):format(g.lvl - lv, g.lvl - lv == 1 and "" or "s"), GOLD },
          click = function() sel.dungeon, sel.boss, sel.quest = g.e.slug, nil, nil; win.tab = "quests"; J.Paint() end }
      end
    end
    if doneN > 0 then list[#list + 1] = { a = ("|cff9a9a9a%d dungeon quest%s already turned in.|r"):format(doneN, doneN == 1 and "" or "s"), accent = GREY } end
    return list
  end
  return list
end
-- a dungeon whose boss list has no drops yet: ask the game's own journal once per session, where this client has one
local asked = {}
local function fetch(d)
  if not d or asked[d] or not ejReady() or (_G.EncounterJournal and A.Yes(_G.EncounterJournal.IsShown, _G.EncounterJournal)) then return end
  asked[d] = true; for _, b in ipairs(d.boss) do if #lootOf(d, b) == 0 then J.Scan(d.name); return end end
end
local function plain(a, nm) a = tostring(a or nm or ""):gsub("|cff%x%x%x%x%x%x", ""):gsub("|r.*$", ""):gsub("  Fills a slot$", ""):gsub("  %+%d+%%$", ""); return a end
J.Data = data
J.X = { norm = norm, level = level, compare = compare, itemRow = itemRow, jx = jx, cacheOf = cacheOf, seen = seen, questsOf = questsOf, doneQuest = doneQuest, inQuestLog = inQuestLog, side = side, lootOf = lootOf, canUse = canUse, wearable = wearable, giverSpot = giverSpot, lead = lead, fetch = fetch, plain = plain }
function J.Report()
  local n, b, l = 0, 0, 0
  for _, e in ipairs(J.Dungeons()) do n = n + 1; for _, x in ipairs(e.d.boss) do b = b + 1; l = l + (type(x[3]) == "table" and #x[3] / 2 or 0) end end
  return ("Dungeon journal | module %s | %d dungeons, %d bosses, %d loot entries | standing in: %s | selected: %s"):format(ns.Modules.StatusText("journal"), n, b, l, tostring(J.Here()), tostring(sel.dungeon)) .. (J.Pictures and ("\n" .. J.Pictures()) or "")
end
function J.Preview() ns.Preview.Show("journal", "Dungeon journal preview", function(p) p:Box(0, 0, 300, 66, .09, .09, .12, .96); p:Text(8, 6, "Blackfathom Deeps  (levels 24-32)", 1, .82, .3); p:Text(8, 26, "Ghamoo-ra   3 items", .9, .9, .9); p:Text(8, 44, "Lady Sarevess   3 items", .9, .9, .9) end) end
S.Define("journal", {
  { key = "art", default = true, kind = "check", label = "Pictures", tip = "The game's own paintings on the tiles and the header. Off: plain dark tiles." },
  { key = "show", default = "all", kind = "choice", label = "Show", choices = { { "all", "All" }, { "fits", "Fits" }, { "stars", "Starred" } }, tip = "Which dungeons the Dungeons page shows: all, the ones for your level, or your starred ones." },
  { key = "usable", default = true, kind = "check", label = "Usable", tip = "Only show drops your class can use: armor and weapons." },
  { key = "aheadLevels", default = 5, kind = "slider", min = 2, max = 10, step = 1, label = "Look-ahead levels", tip = "How many levels ahead the Look-ahead tab looks for dungeon armor that unlocks." },
})
ns.Mark("Extras/Journal")

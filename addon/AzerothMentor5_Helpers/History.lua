-- History (ported from the 4.6 History): a quiet logbook of what you have been through. Passive; it only watches and never acts.
-- Your 4.6 history carries over: the first time 5.0 sees MentorNextDB (4.6 enabled once), every character's history is COPIED into 5.0's own store and carries on from there.
-- The old table is never changed. The tracking code is the 4.6 code; the window is new (tabs, scrolling list, copy as text).
local ns = AzerothMentor5NS
local RN = ns
local H = {}
RN.History = H
local W = RN.Window
local function store()
  local d = AzerothMentor5DB; d.history = d.history or {}; local st = d.history
  st.hist = st.hist or {}; st.sub = st.sub or {}; st.histShow = st.histShow or {}
  local old = _G.MentorNextDB
  if not st.imported and type(old) == "table" then
    st.imported = true
    if type(old.hist) == "table" then
      local function copy(t, n) if type(t) ~= "table" or n > 8 then return t end local r = {}; for k, v in pairs(t) do r[k] = copy(v, n + 1) end return r end
      for k, v in pairs(old.hist) do if st.hist[k] == nil then st.hist[k] = copy(v, 0) end end
      st.importedFrom = "4.6"
    end
  end
  return st
end
local X = {}
X.db = setmetatable({}, { __index = function(_, k) return store()[k] end, __newindex = function(_, k, v) store()[k] = v end })
X.Pcall = function(f, ...) if type(f) ~= "function" then return end local r = { pcall(f, ...) }; if r[1] then return unpack(r, 2) end end
X.Strip = function(s) s = tostring(s or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|H.-|h(.-)|h", "%1"); return s end
X.Game = { has = function(k) return k == "foreverData" end }
X.Player = function() local _, c = X.Pcall(_G.UnitClass, "player"); return { class = c, faction = X.Pcall(_G.UnitFactionGroup, "player"), level = tonumber(X.Pcall(_G.UnitLevel, "player")) or 1 } end
X.ClassIconFor = function(c) local t = _G.CLASS_ICON_TCOORDS and c and _G.CLASS_ICON_TCOORDS[c]; if t then return "Interface\\Glues\\CharacterCreate\\UI-CharacterCreate-Classes", t end end
X.FactionTex = function() return "" end
X.Rich = { ClassHex = function(c) local cc = _G.RAID_CLASS_COLORS and c and _G.RAID_CLASS_COLORS[c]; return cc and cc.colorStr and cc.colorStr:sub(3) or nil end }
X.Debug = { ShowText = function(_, _, txt) if RN.TestWin then RN.TestWin.Copy(txt) end end }
X.Go = function() end
X.Win = { Render = function() H.Render() end }
-- History: a quiet logbook of what you have been through. Passive; it only watches and never acts.
-- Per character. Kills, loot and gold come from chat and money events that work on every client.
-- The combat log is used only on Classic Era (killer names); elsewhere the killer is a best guess.
local I = "Interface\\Icons\\"
local MAXDEATH, MAXLOOT, KEEPDAYS = 200, 200, 180
local TABS = { { key = "characters", label = "Characters" }, { key = "overview", label = "Overview" }, { key = "progress", label = "Levels" }, { key = "deaths", label = "Deaths" }, { key = "fights", label = "Fights" }, { key = "pvplog", label = "World PvP" },
  { key = "loot", label = "Loot" }, { key = "supplies", label = "Supplies" }, { key = "improve", label = "Improve" }, { key = "alltime", label = "Sessions" }, { key = "fun", label = "Fun" } }
-- tabs that were merged: old links and saved choices still land in the right place
local ALIAS = { levels = "progress", gold = "loot", sessions = "alltime", mobs = "fights", pvp = "pvplog", places = "progress" }

-- ---------- storage ----------
-- One history per real character. Name + realm is not enough (a deleted and re-made character, or a transfer, can share it),
-- so the character's GUID is stored and a second character with the same name gets its own entry.
local ckey
local function maxLevelSeen(h) local mx = 0; for l in pairs(h.levels or {}) do l = tonumber(l); if l and l > mx then mx = l end end; return mx end
local function key()
  if ckey then return ckey end
  local base = (UnitName and UnitName("player") or "?") .. "-" .. (GetRealmName and GetRealmName() or "?")
  local guid = UnitGUID and UnitGUID("player")
  if not (X.db and X.db.hist and type(guid) == "string") then return base end
  local H = X.db.hist
  for k, h in pairs(H) do if h.guid == guid then ckey = k; return k end end
  local cand = H[base]
  local lvl = UnitLevel and tonumber(UnitLevel("player")) or 1
  if cand and not cand.guid and maxLevelSeen(cand) <= lvl + 1 then cand.guid = guid; ckey = base; return base end   -- same character, first time with a GUID
  if not cand then cand = nil; ckey = base; H[base] = nil; return base end
  -- the name is taken by a different character: keep that history as it is and start a new one
  if not cand.guid then
    local mx = maxLevelSeen(cand); if mx > 0 then cand.lvl = mx end
    cand.guid = "old"
  end
  local suffix = guid:match("(%x+)$") or tostring(time and time() or 0)
  ckey = base .. "#" .. suffix:sub(-6)
  return ckey
end
local function new() return { levels = {}, deaths = {}, loot = {}, kills = {}, quests = 0, questZone = {}, zoneTime = {}, deathZone = {}, gain = {}, spend = {}, pvp = { k = 0, d = 0, byClass = {}, zones = {} },
  played = 0, combat = 0, bestStreak = 0, streak = 0, fightStreak = 0, bestFightStreak = 0, sessions = {}, elites = 0, vendorSold = 0,
  consumed = {}, sold = { n = 0, gold = 0 }, repairs = 0, repairCount = 0, bag = { sum = 0, n = 0 }, notable = {}, bigKills = { elite = 0, rare = 0, boss = 0 },
  xpSrc = { kill = 0, quest = 0, explore = 0 }, rest = { gained = 0, used = 0 }, flightNodes = 0, talentLog = {}, dungeons = {}, bossKills = {}, subzones = {},
  groupTime = 0, hours = {}, days = {}, closeCalls = 0, resting = {}, firsts = {}, mounts = 0, pets = 0, trainCount = 0,
  lootGroups = {}, fightLog = {}, afk = 0, still = 0, partyTime = 0, raidTime = 0, cityTime = {}, innTime = {}, withTime = {}, daily = {}, life = { fights = 0, won = 0, dmgTaken = 0, dmgDone = 0, healed = 0, longest = 0, lootItems = 0, lootMoney = 0, lootByQ = {}, bestScore = 0 } } end
local function S()
  if not X.db then return nil end
  X.db.hist = X.db.hist or {}
  local k = key()
  X.db.hist[k] = X.db.hist[k] or new()
  local h = X.db.hist[k]
  if not h.guid and UnitGUID then h.guid = UnitGUID("player") end
  if not h.since then h.since = time and time() or 0 end
  h.name = UnitName and UnitName("player") or h.name
  local tok; if UnitClass then local _, t2 = UnitClass("player"); tok = t2 end
  if type(tok) == "string" then h.cls = tok end
  if UnitFactionGroup then local fg = UnitFactionGroup("player"); if type(fg) == "string" then h.faction = fg end end
  if UnitRace then local _, rf = UnitRace("player"); if type(rf) == "string" then h.race = rf end end
  if UnitLevel then local lv = tonumber((UnitLevel("player"))); if lv then h.maxLevel = math.max(h.maxLevel or 0, lv) end end
  h.lvl = (UnitLevel and tonumber(UnitLevel("player"))) or h.lvl; h.seen = time and time() or h.seen
  do   -- quick facts for the Characters list: last zone and the main professions
    local z = GetRealZoneText and X.Pcall(GetRealZoneText); if type(z) == "string" and z ~= "" then h.lastZone = z end
    if GetNumSkillLines and GetSkillLineInfo then
      local PRIM = { Alchemy = 1, Blacksmithing = 1, Enchanting = 1, Engineering = 1, Herbalism = 1, Leatherworking = 1, Mining = 1, Skinning = 1, Tailoring = 1, Cooking = 0, ["First Aid"] = 0, Fishing = 0, Jewelcrafting = 1, Inscription = 1 }
      local n = X.Pcall(GetNumSkillLines); local ps = {}
      if type(n) == "number" then for i = 1, n do
        local nm, hd, _, rank = X.Pcall(GetSkillLineInfo, i)
        if type(nm) == "string" and not hd and PRIM[nm] == 1 then ps[#ps + 1] = nm .. (type(rank) == "number" and (" " .. rank) or "") end
      end end
      if #ps > 0 or not h.profs then h.profs = ps end
    end
  end
  for kk, v in pairs(new()) do if h[kk] == nil then h[kk] = v end end
  return h
end
local cur   -- current session table (lives inside h.sessions)
local lastMoney, lastHit, lastEngaged, flags = nil, nil, nil, {}
local zone, lastXP, lastRest, lastInst, lastKill = "?", nil, nil, nil, nil

-- ---------- helpers ----------
local function now() return time and time() or 0 end
local function money(c)
  c = math.floor(math.abs(tonumber(c) or 0)); local g, s, cc = math.floor(c / 10000), math.floor(c % 10000 / 100), c % 100
  if g > 0 then return ("%dg %ds"):format(g, s) elseif s > 0 then return ("%ds %dc"):format(s, cc) else return cc .. "c" end
end
local function dur(sec)
  sec = math.floor(tonumber(sec) or 0)
  if sec >= 3600 then return ("%dh %dm"):format(math.floor(sec / 3600), math.floor(sec % 3600 / 60)) elseif sec >= 60 then return ("%dm %ds"):format(math.floor(sec / 60), sec % 60) end
  return sec .. "s"
end
local function stamp(t) return date and date("%b %d %H:%M", t) or tostring(t) end
local function zoneNow() return (GetRealZoneText and X.Pcall(GetRealZoneText)) or "?" end
local function subNow() local s = GetSubZoneText and X.Pcall(GetSubZoneText); return type(s) == "string" and s or "" end
local function lvl() return tonumber(UnitLevel and X.Pcall(UnitLevel, "player")) or 1 end
local function inInstance() local a = IsInInstance and X.Pcall(IsInInstance); return a == true end
local function inGroup() local a = IsInGroup and X.Pcall(IsInGroup); return a == true end
local function pvpArea()
  local _, t; if IsInInstance then _, t = X.Pcall(IsInInstance) end; return t == "pvp" or t == "arena"
end
local function bump(t, k, n) t[k] = (t[k] or 0) + (n or 1) end
local function first(h, name) if not h.firsts[name] then h.firsts[name] = { t = now(), level = lvl() } end end
-- Camp Benefits: the buff WoW Forever gives after you camp. Watched while it runs so the page can say how long it lasted.
local campT
local function hasCampBuff()
  if not (_G.C_UnitAuras and C_UnitAuras.GetAuraDataByIndex) then return nil end
  for i = 1, 40 do
    local ok, d = pcall(C_UnitAuras.GetAuraDataByIndex, "player", i, "HELPFUL")
    if not ok or type(d) ~= "table" then return false end
    local nm = d.name
    if type(nm) == "string" and not (_G.issecretvalue and _G.issecretvalue(nm)) and nm == "Camp Benefits" then return true, d end
  end
  return false
end
local function campWatch(h)
  local has, d = hasCampBuff()
  if has == nil then return end
  local last = h.camps and h.camps[#h.camps]
  if has and not h.campOn then
    h.campOn = now()
    if last and not last.benefit and now() - (last.t or 0) < 7200 then last.benefit = { gained = now() } end
    first(h, "First Camp Benefits")
  elseif not has and h.campOn then
    local secs = now() - h.campOn
    h.campOn = nil
    if last and last.benefit and not last.benefit.lost then last.benefit.lost = now(); last.benefit.secs = secs end
  end
end
local function today(h)
  local d = date and date("%Y-%m-%d") or "?"
  local e = h.daily[d]; if not e then e = { secs = 0, gold = 0, kills = 0, deaths = 0, quests = 0, fights = 0, items = 0 }; h.daily[d] = e end
  return e
end
local snap, grouped = {}, false
local function bagFns()
  local n = (C_Container and C_Container.GetContainerNumSlots) or GetContainerNumSlots
  local link = (C_Container and C_Container.GetContainerItemLink) or GetContainerItemLink
  return n, link
end
local snapKey, snapSeen = {}, {}   -- the slot names and the entries are reused, so a bag update makes almost no garbage
local function snapshot()
  local n, link = bagFns(); if not (n and link) then return end
  for k in pairs(snapSeen) do snapSeen[k] = nil end
  for b = 0, (tonumber(_G.NUM_TOTAL_EQUIPPED_BAG_SLOTS) or 4) do
    local slots = tonumber((X.Pcall(n, b))) or 0
    for s = 1, slots do
      local l = X.Pcall(link, b, s)
      if type(l) == "string" then
        local cnt = 1
        if C_Container and C_Container.GetContainerItemInfo then local i = X.Pcall(C_Container.GetContainerItemInfo, b, s); if type(i) == "table" and tonumber(i.stackCount) then cnt = i.stackCount end
        elseif GetContainerItemInfo then local _, c = X.Pcall(GetContainerItemInfo, b, s); if tonumber(c) then cnt = c end end
        local kb = snapKey[b]; if not kb then kb = {}; snapKey[b] = kb end
        local key = kb[s]; if not key then key = b .. ":" .. s; kb[s] = key end
        local e = snap[key]; if not e then e = {}; snap[key] = e end
        e.link, e.n = l, cnt; snapSeen[key] = true
      end
    end
  end
  for k in pairs(snap) do if not snapSeen[k] then snap[k] = nil end end
end
local function freeSlots()
  local f = (C_Container and C_Container.GetContainerNumFreeSlots) or GetContainerNumFreeSlots; if not f then return nil end
  local t = 0
  for b = 0, (tonumber(_G.NUM_TOTAL_EQUIPPED_BAG_SLOTS) or 4) do local a = X.Pcall(f, b); if type(a) == "number" then t = t + a end end
  return t
end
local function sorted(t, field)
  local o = {}; for k, v in pairs(t) do o[#o + 1] = { k = k, v = v } end
  table.sort(o, function(a, b) local x, y = field and a.v[field] or a.v, field and b.v[field] or b.v; if x == y then return tostring(a.k) < tostring(b.k) end; return x > y end)
  return o
end

-- ---------- recording ----------
local function startSession(h)
  local s = { t0 = now(), money0 = tonumber(GetMoney and GetMoney()) or 0, level0 = lvl(), deaths = 0, kills = 0, secs = 0, zones = {} }
  for i, o in ipairs(h.sessions) do if o.money1 == 0 and (o.money0 or 0) > 0 then local nx = h.sessions[i + 1]; o.money1 = nx and nx.money0 or s.money0 end end      -- sessions saved with an empty purse: what the next one started with
  h.sessions[#h.sessions + 1] = s
  local cutoff = now() - KEEPDAYS * 86400
  while h.sessions[1] and (h.sessions[1].t0 or 0) < cutoff and #h.sessions > 1 do table.remove(h.sessions, 1) end
  cur = s
end
local function touchSession(h)
  if not cur then return end
  cur.level1 = lvl(); local m = tonumber(GetMoney and GetMoney()); if m == 0 and (lastMoney or 0) > 0 then m = lastMoney end      -- 5.0.737: on leaving the game the purse already reads 0
  cur.money1 = m or cur.money1
end

local function onLevel(h, newLevel)
  local prev = h.levels[#h.levels]
  h.levels[#h.levels + 1] = { level = newLevel, t = now(), played = h.played, secs = h.played - (prev and prev.played or 0), deaths = h.levelDeaths or 0, gold = (h.levelGold or 0), zone = zoneNow() }
  h.levelDeaths, h.levelGold = 0, 0
end

-- ---------- world PvP log: who you killed and who killed you (never in battlegrounds, arenas or dungeons) ----------
local HORDE = { Orc = 1, Scourge = 1, Undead = 1, Tauren = 1, Troll = 1, BloodElf = 1, Goblin = 1, Nightborne = 1, HighmountainTauren = 1, MagharOrc = 1, ZandalariTroll = 1, Vulpera = 1 }
local PSEEN, PSEENG, lastThreat, lastKillRec = {}, {}, nil, {}
local function worldOnly() return not inInstance() end
local function pvpFaction(info)
  if info.faction == "Horde" or info.faction == "Alliance" then return info.faction end
  if info.raceTok and info.raceTok ~= "Pandaren" then return HORDE[info.raceTok] and "Horde" or "Alliance" end
end
local function pruneSeen()
  local n, t = 0, GetTime and GetTime() or 0
  for _ in pairs(PSEEN) do n = n + 1 end
  if n < 150 then return end
  for k, e in pairs(PSEEN) do if t - e.t > 120 then PSEEN[k] = nil; if e.guid then PSEENG[e.guid] = nil end end end
end
-- remember a player we can see right now (target, mouseover, nameplate): class, race, level and faction are only known from a unit
local function rememberUnit(unit)
  if type(unit) ~= "string" or X.Pcall(UnitExists, unit) ~= true or X.Pcall(UnitIsPlayer, unit) ~= true or X.Pcall(UnitIsUnit, unit, "player") == true then return end
  local name = X.Pcall(UnitName, unit); if type(name) ~= "string" or name == "" or name == "Unknown" then return end
  local _, cls = X.Pcall(UnitClass, unit)
  local rl, rt = X.Pcall(UnitRace, unit)
  local lv = tonumber((X.Pcall(UnitLevel, unit)))
  local fac = X.Pcall(UnitFactionGroup, unit)
  local g = X.Pcall(UnitGUID, unit)
  local e = { name = name, guid = type(g) == "string" and g or nil, class = type(cls) == "string" and cls or nil, race = type(rl) == "string" and rl or nil, raceTok = type(rt) == "string" and rt or nil,
    level = (lv and lv > 0) and lv or nil, faction = type(fac) == "string" and fac or nil, t = GetTime and GetTime() or 0 }
  PSEEN[name] = e; if e.guid then PSEENG[e.guid] = e end
  pruneSeen()
  -- an enemy player who is fighting you: the best guess for who killed you when the game hides the combat log
  if X.Pcall(UnitIsEnemy, "player", unit) == true and (X.Pcall(UnitIsUnit, unit .. "target", "player") == true or X.Pcall(UnitAffectingCombat, unit) == true) then lastThreat = e end
end
local function infoFromGuid(g)
  local e = {}
  if type(g) == "string" and GetPlayerInfoByGUID then
    local lc, ec, lr, er, sx, nm, rm = X.Pcall(GetPlayerInfoByGUID, g)
    if type(nm) == "string" then e.name = nm end
    if type(rm) == "string" and rm ~= "" then e.realm = rm end
    if type(ec) == "string" then e.class = ec end
    if type(lr) == "string" then e.race = lr end
    if type(er) == "string" then e.raceTok = er end
    e.guid = g
  end
  local sn = PSEENG[g]; if sn then for k, v in pairs(sn) do if e[k] == nil then e[k] = v end end end
  return e
end
local function pvpEntry(h, info)
  h.pvpLog = h.pvpLog or {}
  local k = info.guid or ("n:" .. tostring(info.name))
  local e = h.pvpLog[k]
  if not e then
    e = { kills = 0, deaths = 0, name = info.name }; h.pvpLog[k] = e
    h.pvpLogN = (h.pvpLogN or 0) + 1
    if h.pvpLogN > 400 then   -- keep the list small: drop the oldest
      local oldK, oldT
      for k2, v2 in pairs(h.pvpLog) do if k2 ~= k and (not oldT or (v2.last or 0) < oldT) then oldK, oldT = k2, v2.last or 0 end end
      if oldK then h.pvpLog[oldK] = nil; h.pvpLogN = h.pvpLogN - 1 end
    end
  end
  e.name = info.name or e.name; e.realm = info.realm or e.realm; e.class = info.class or e.class; e.race = info.race or e.race
  e.level = info.level or e.level; e.faction = pvpFaction(info) or e.faction
  e.last = now(); e.zone = zoneNow()
  return e
end
local function pvpKill(h, info)
  if not worldOnly() or not info or not info.name then return end
  local nk = tostring(info.name); local t = GetTime and GetTime() or 0
  if lastKillRec[nk] and t - lastKillRec[nk] < 4 then return end   -- the combat log and the honor message both report the same kill
  lastKillRec[nk] = t
  local e = pvpEntry(h, info); e.kills = e.kills + 1; e.lastKill = now()
end
local function pvpDeath(h, info, sure)
  if not worldOnly() or not info or not info.name then return end
  local e = pvpEntry(h, info); e.deaths = e.deaths + 1; e.lastDeath = now(); if sure then e.sure = true end
  return true
end

local function killerGuess()
  if lastHit and GetTime and GetTime() - lastHit.t < 15 then return lastHit.name, lastHit.player, true end
  if lastEngaged and GetTime and GetTime() - lastEngaged.t < 60 then return lastEngaged.name, false, false end
  return nil
end
local function onDeath(h)
  if h.deadAt and now() - h.deadAt < 3 then return end
  h.deadAt = now()
  local name, byPlayer, sure = killerGuess()
  local rec = { t = now(), level = lvl(), zone = zoneNow(), sub = subNow(), killer = name or "Unknown", sure = sure or false, player = byPlayer or false, inst = inInstance(), group = inGroup() }
  if C_Map and C_Map.GetBestMapForUnit then
    local m = X.Pcall(C_Map.GetBestMapForUnit, "player"); local p = m and C_Map.GetPlayerMapPosition and X.Pcall(C_Map.GetPlayerMapPosition, m, "player")
    if type(p) == "table" and p.GetXY then local x, y = p:GetXY(); if type(x) == "number" then rec.x, rec.y = math.floor(x * 1000) / 10, math.floor(y * 1000) / 10 end end
  end
  table.insert(h.deaths, 1, rec); while #h.deaths > MAXDEATH do table.remove(h.deaths) end
  h.totalDeaths = (h.totalDeaths or 0) + 1; first(h, "First death"); today(h).deaths = today(h).deaths + 1
  h.levelDeaths = (h.levelDeaths or 0) + 1
  bump(h.deathZone, rec.zone)
  h.mobDeaths = h.mobDeaths or {}; if name then bump(h.mobDeaths, name) end
  if cur then cur.deaths = (cur.deaths or 0) + 1 end
  if h.streak > h.bestStreak then h.bestStreak = h.streak end
  h.streak = 0; h.fightStreak = 0
  -- who it was: the combat log names the player exactly (Classic Era); elsewhere the enemy player who was fighting you is the guess
  local pinfo, sure
  if byPlayer and lastHit and lastHit.guid then pinfo = infoFromGuid(lastHit.guid); pinfo.name = pinfo.name or lastHit.name; sure = true
  elseif lastThreat and GetTime and GetTime() - lastThreat.t < 12 then pinfo = lastThreat end
  local logged = pinfo and pvpDeath(h, pinfo, sure)
  if (byPlayer or logged) and not pvpArea() and worldOnly() then h.pvp.d = h.pvp.d + 1 end
end

local function money_changed(h)
  local m = tonumber(GetMoney and GetMoney()); if not m then return end
  if lastMoney then
    local d = m - lastMoney
    if d ~= 0 then
      local gt = GetTime and GetTime() or 0
      local cat
      if flags.repair and gt - flags.repair < 3 and d < 0 then cat = "Repairs"; h.repairs = h.repairs - d; h.repairCount = h.repairCount + 1 elseif flags.merchant then cat = "Vendors and repairs" elseif flags.mail then cat = "Mail" elseif flags.trainer then cat = "Training"; if d < 0 then h.trainCount = h.trainCount + 1 end elseif flags.taxi then cat = "Flights"
      elseif flags.quest and gt - flags.quest < 3 then cat = "Quests" elseif flags.trade then cat = "Trades" elseif flags.ah then cat = "Auction house"
      elseif d > 0 then cat = "Looting and other" else cat = "Other spending" end
      today(h).gold = today(h).gold + d
      if d > 0 then bump(h.gain, cat, d); h.levelGold = (h.levelGold or 0) + d; if flags.merchant then h.vendorSold = (h.vendorSold or 0) + d end else bump(h.spend, cat, -d) end
    end
  end
  lastMoney = m
  touchSession(h)
end

local function onLoot(h, msg)
  if type(msg) ~= "string" then return end
  local link = msg:match("^You receive loot: (.+)%.$") or msg:match("^You receive item: (.+)%.$") or msg:match("^You won: (.+)%.$")
  if not link then return end
  local n = tonumber(link:match("x(%d+)$")) or 1
  local item = link:match("(|c%x+|Hitem:.-|h%[.-%]|h|r)") or link
  local q, price = 1, 0
  if GetItemInfo then local _, _, qq, _, _, _, _, _, _, _, p = X.Pcall(GetItemInfo, item); if type(qq) == "number" then q = qq end; if type(p) == "number" then price = p end end
  table.insert(h.loot, 1, { link = item, n = n, t = now(), zone = zoneNow(), q = q, price = price })
  while #h.loot > MAXLOOT do table.remove(h.loot) end
  -- one line per loot: everything that dropped together
  local gt = GetTime and GetTime() or 0
  local g = h.lootGroups[1]
  if not (g and g.gt and gt - g.gt <= 3) then
    g = { t = now(), gt = gt, zone = zoneNow(), items = {}, money = 0 }
    if lastKill and gt - lastKill.t < 20 then g.src = lastKill.name end
    table.insert(h.lootGroups, 1, g); while #h.lootGroups > 300 do table.remove(h.lootGroups) end
  end
  g.gt = gt
  g.items[#g.items + 1] = { link = item, n = n, q = q, price = price }
  h.life.lootItems = h.life.lootItems + n; bump(h.life.lootByQ, tostring(q), n); today(h).items = today(h).items + n
  local _, cls, sc
  if GetItemInfoInstant then local _, _, _, _, _, c1, c2 = X.Pcall(GetItemInfoInstant, item); cls, sc = c1, c2 end
  local mountPet = cls == 15 and (sc == 5 or sc == 2)
  if q >= 4 or mountPet then
    table.insert(h.notable, 1, { link = item, t = now(), zone = zoneNow(), q = q, kind = mountPet and (sc == 5 and "Mount" or "Pet") or nil }); while #h.notable > 30 do table.remove(h.notable) end
    if q >= 4 then first(h, "First epic item") end
  end
  if price * n > (h.bestLootValue or 0) then h.bestLootValue, h.bestLoot = price * n, item end
end

local function onMoneyLoot(h, msg)
  if type(msg) ~= "string" then return end
  local g, s, c = tonumber(msg:match("(%d+) Gold")) or 0, tonumber(msg:match("(%d+) Silver")) or 0, tonumber(msg:match("(%d+) Copper")) or 0
  local amt = g * 10000 + s * 100 + c; if amt <= 0 then return end
  local gt = GetTime and GetTime() or 0
  local grp = h.lootGroups[1]
  if not (grp and grp.gt and gt - grp.gt <= 3) then
    grp = { t = now(), gt = gt, zone = zoneNow(), items = {}, money = 0 }
    if lastKill and gt - lastKill.t < 20 then grp.src = lastKill.name end
    table.insert(h.lootGroups, 1, grp); while #h.lootGroups > 300 do table.remove(h.lootGroups) end
  end
  grp.gt = gt; grp.money = grp.money + amt; h.life.lootMoney = h.life.lootMoney + amt
end
local function onKillText(h, msg)
  if type(msg) ~= "string" then return end
  local name = msg:match("^(.-) dies, you gain %d+ experience")
  if name then
    local e = h.kills[name] or { n = 0, zone = zoneNow(), lo = lvl(), hi = lvl() }
    e.n = e.n + 1; e.lo = math.min(e.lo or lvl(), lvl()); e.hi = math.max(e.hi or lvl(), lvl()); e.zone = zoneNow()
    h.kills[name] = e
    h.totalKills = (h.totalKills or 0) + 1; today(h).kills = today(h).kills + 1; lastKill = { name = name, t = GetTime() }
    local xp = tonumber(msg:match("you gain (%d+) experience")); if xp then h.xpSrc.kill = h.xpSrc.kill + xp end
    if lastEngaged and lastEngaged.name == name and lastEngaged.cls then
      local c = lastEngaged.cls
      if c == "worldboss" then h.bigKills.boss = h.bigKills.boss + 1; first(h, "First boss") elseif c == "elite" or c == "rareelite" then h.bigKills.elite = h.bigKills.elite + 1 end
      if c == "rare" or c == "rareelite" then h.bigKills.rare = h.bigKills.rare + 1 end
    end
    if cur then cur.kills = (cur.kills or 0) + 1 end
  end
end
local function onHonor(h, msg)
  if type(msg) ~= "string" then return end
  local name = msg:match("^(.-) dies, honorable kill")
  if name and not pvpArea() then
    local seenE = PSEEN[name]; local info = (seenE and GetTime and GetTime() - seenE.t < 300) and seenE or { name = name }
    pvpKill(h, info)
    h.pvp.k = h.pvp.k + 1; bump(h.pvp.zones, zoneNow())
    local cls = lastEngaged and lastEngaged.class; if cls then bump(h.pvp.byClass, cls) end
  end
end

-- ---------- time keeping (only counts while you are playing) ----------
local acc, bagT = 0, 0
-- AM-PERF: a once-a-second timer instead of a function that ran on every frame just to add up time
local lastTick = GetTime and GetTime() or 0
local function historyTick()
  local tNow = GetTime and GetTime() or 0
  local d = math.min(tNow - lastTick, 9); lastTick = tNow   -- a long gap (sleep, loading screen) is not play time
  if d <= 0 then return end
  local h = X.db and S(); if not h then return end
  h.played = h.played + d; h.streak = h.streak + d
  if h.streak > h.bestStreak then h.bestStreak = h.streak end
  if flags.combat then h.combat = h.combat + d; h.fightStreak = h.fightStreak + d; if h.fightStreak > h.bestFightStreak then h.bestFightStreak = h.fightStreak end end
  if grouped then
    h.groupTime = h.groupTime + d
    local raid = IsInRaid and X.Pcall(IsInRaid) == true
    if raid then h.raidTime = h.raidTime + d else h.partyTime = h.partyTime + d end
    -- who you are grouped with
    local n = tonumber(GetNumGroupMembers and X.Pcall(GetNumGroupMembers)) or 0
    for i = 1, (raid and n or math.min(n, 5) - 1) do
      local u = (raid and "raid" or "party") .. i
      if X.Pcall(UnitExists, u) == true and X.Pcall(UnitIsUnit, u, "player") ~= true then
        local nm = X.Pcall(UnitName, u)
        if type(nm) == "string" and nm ~= "" and nm ~= "Unknown" then
          local e = h.withTime[nm]
          if not e then
            e = { t = 0 }; h.withTime[nm] = e
            h.withCount = (h.withCount or 0) + 1
            if h.withCount > 300 then   -- keep the list small: drop the shortest
              local low, lk
              for k2, v2 in pairs(h.withTime) do if k2 ~= nm and (not low or v2.t < low) then low, lk = v2.t, k2 end end
              if lk then h.withTime[lk] = nil; h.withCount = h.withCount - 1 end
            end
          end
          e.t = e.t + d; e.last = now()
          if not e.class then local _, cls = X.Pcall(UnitClass, u); if type(cls) == "string" then e.class = cls end end
        end
      end
    end
  end
  if UnitIsAFK and X.Pcall(UnitIsAFK, "player") == true then h.afk = h.afk + d
  elseif GetUnitSpeed and not flags.combat and X.Pcall(GetUnitSpeed, "player") == 0 then h.still = h.still + d end
  if IsResting and X.Pcall(IsResting) == true then
    local zn = zoneNow(); if zn ~= "?" then h.cityTime[zn] = (h.cityTime[zn] or 0) + d end
    local sz = subNow(); if sz:find("Inn") or sz:find("Tavern") or sz:find("Lodge") or sz:find("Rest") then h.innTime[sz] = (h.innTime[sz] or 0) + d end
  end
  campT = (campT or 0) + d
  if campT >= 5 then campT = 0; pcall(campWatch, h) end
  local td = today(h); td.secs = td.secs + d
  if date then local hr, wd = tonumber(date("%H")), tonumber(date("%w")); if hr then h.hours[hr] = (h.hours[hr] or 0) + d end; if wd then h.days[wd] = (h.days[wd] or 0) + d end end
  bagT = (bagT or 0) + d
  if bagT >= 60 then bagT = 0; local fs = freeSlots(); if fs then h.bag.sum = h.bag.sum + fs; h.bag.n = h.bag.n + 1 end end
  if cur then cur.secs = (cur.secs or 0) + d end
  local z = zoneNow(); if z ~= "?" and z ~= "" then h.zoneTime[z] = (h.zoneTime[z] or 0) + d; if cur then cur.zones[z] = true end end
end
local function tickLoop() pcall(historyTick); RN.Sched.After(3, tickLoop) end   -- chained: one wake-up every 3 s, nothing running between
RN.Sched.After(3, tickLoop)   -- AM-PERF: every 3 s (was every second); the time added is the real gap

local ev = CreateFrame("Frame")
local EV = { "PLAYER_LOGIN", "PLAYER_LOGOUT", "PLAYER_LEVEL_UP", "PLAYER_DEAD", "PLAYER_MONEY", "CHAT_MSG_LOOT", "CHAT_MSG_MONEY", "CHAT_MSG_COMBAT_XP_GAIN", "CHAT_MSG_COMBAT_HONOR_GAIN",
  "QUEST_TURNED_IN", "MERCHANT_SHOW", "MERCHANT_CLOSED", "MAIL_SHOW", "MAIL_CLOSED", "TRAINER_SHOW", "TRAINER_CLOSED", "TAXIMAP_OPENED", "TAXIMAP_CLOSED",
  "TRADE_SHOW", "TRADE_CLOSED", "AUCTION_HOUSE_SHOW", "AUCTION_HOUSE_CLOSED", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "BAG_UPDATE_DELAYED", "PLAYER_XP_UPDATE", "PLAYER_UPDATE_RESTING", "CHAT_MSG_SYSTEM",
  "CHARACTER_POINTS_CHANGED", "PLAYER_TALENT_UPDATE", "ACTIVE_TALENT_GROUP_CHANGED", "PLAYER_ENTERING_WORLD", "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "ZONE_CHANGED_NEW_AREA",
  "GROUP_ROSTER_UPDATE", "PLAYER_TARGET_CHANGED", "UPDATE_MOUSEOVER_UNIT", "NAME_PLATE_UNIT_ADDED", "NEW_MOUNT_ADDED", "NEW_PET_ADDED", "COMPANION_LEARNED", "BOSS_KILL", "PLAYER_CAMPING" }
for _, e in ipairs(EV) do pcall(ev.RegisterEvent, ev, e) end
pcall(ev.RegisterUnitEvent, ev, "UNIT_HEALTH", "player")   -- 3.4.0: only your own health, not every nameplate and party member
-- killer names come from the combat log, on Classic Era only (it is not readable on the newer clients)
if X.Game.has("readsCombatLog") then pcall(ev.RegisterEvent, ev, "COMBAT_LOG_EVENT_UNFILTERED") end
local function combatLog()
  local _, sub, _, sg, sn, _, _, dg, dn = CombatLogGetCurrentEventInfo()
  if sub == "PARTY_KILL" and type(sg) == "string" and UnitGUID and sg == UnitGUID("player") and type(dg) == "string" and dg:find("^Player") then
    local h = X.db and S(); if h then local info = infoFromGuid(dg); info.name = info.name or dn; pvpKill(h, info) end
    return
  end
  if type(dg) == "string" and UnitGUID and dg == UnitGUID("player") and type(sn) == "string" and not ns.Api.IsSecret(sn) and sub and sub:find("DAMAGE") then
    lastHit = { name = sn, guid = type(sg) == "string" and sg:find("^Player") and sg or nil, player = type(sg) == "string" and sg:find("^Player") ~= nil, t = GetTime() }
  end
end
ev:SetScript("OnEvent", (function(_, e, a, b)
  if a ~= nil and ns.Api.IsSecret(a) then a = nil end      -- a hidden (protected) value cannot be read: it is dropped before any handler looks at it
  if e == "COMBAT_LOG_EVENT_UNFILTERED" then pcall(combatLog); return end
  if e == "PLAYER_TARGET_CHANGED" then pcall(rememberUnit, "target"); return
  elseif e == "UPDATE_MOUSEOVER_UNIT" then pcall(rememberUnit, "mouseover"); return
  elseif e == "NAME_PLATE_UNIT_ADDED" then pcall(rememberUnit, a); return end
  local h = X.db and S(); if not h then return end
  if e == "PLAYER_LOGIN" then
    lastMoney = tonumber(GetMoney and GetMoney()); zone = zoneNow(); startSession(h)
    if #h.levels == 0 then h.levels[1] = { level = lvl(), t = now(), played = 0, secs = 0, deaths = 0, gold = 0, zone = zone, start = true } end
  elseif e == "PLAYER_CAMPING" then pcall(function()
    h.camps = h.camps or {}
    local sub = _G.GetSubZoneText and X.Pcall(_G.GetSubZoneText) or ""
    h.camps[#h.camps + 1] = { t = now(), zone = zoneNow(), sub = type(sub) == "string" and sub or "", level = lvl(), resting = (_G.IsResting and X.Pcall(_G.IsResting)) == true }
    while #h.camps > 40 do table.remove(h.camps, 1) end
    first(h, "First camp")
  end)
  elseif e == "PLAYER_LOGOUT" then touchSession(h)
  elseif e == "PLAYER_LEVEL_UP" then onLevel(h, tonumber(a) or lvl())
  elseif e == "PLAYER_DEAD" then pcall(onDeath, h)
  elseif e == "PLAYER_MONEY" then money_changed(h)
  elseif e == "CHAT_MSG_LOOT" then onLoot(h, a)
  elseif e == "CHAT_MSG_MONEY" then onMoneyLoot(h, a)
  elseif e == "CHAT_MSG_COMBAT_XP_GAIN" then onKillText(h, a)
  elseif e == "CHAT_MSG_COMBAT_HONOR_GAIN" then onHonor(h, a)
  elseif e == "QUEST_TURNED_IN" then h.quests = h.quests + 1; today(h).quests = today(h).quests + 1; first(h, "First quest"); bump(h.questZone, zoneNow()); flags.quest = GetTime()
  elseif e == "MERCHANT_SHOW" then flags.merchant = true; snapshot()
  elseif e == "MERCHANT_CLOSED" then flags.merchant = nil
  elseif e == "MAIL_SHOW" then flags.mail = true elseif e == "MAIL_CLOSED" then flags.mail = nil
  elseif e == "TRAINER_SHOW" then flags.trainer = true elseif e == "TRAINER_CLOSED" then flags.trainer = nil
  elseif e == "TAXIMAP_OPENED" then
    flags.taxi = true; first(h, "First flight path seen")
    local n = tonumber(NumTaxiNodes and X.Pcall(NumTaxiNodes, 1)) or tonumber(NumTaxiNodes and X.Pcall(NumTaxiNodes)) or 0
    local c = 0
    for i = 1, n do local t = TaxiNodeGetType and X.Pcall(TaxiNodeGetType, i); if t == "REACHABLE" or t == "CURRENT" then c = c + 1 end end
    if c > h.flightNodes then h.flightNodes = c end elseif e == "TAXIMAP_CLOSED" then C_Timer.After(2, function() flags.taxi = nil end)
  elseif e == "TRADE_SHOW" then flags.trade = true elseif e == "TRADE_CLOSED" then flags.trade = nil
  elseif e == "AUCTION_HOUSE_SHOW" then flags.ah = true elseif e == "AUCTION_HOUSE_CLOSED" then flags.ah = nil
  elseif e == "PLAYER_REGEN_DISABLED" then
    flags.combat = true; lastEngaged = nil
    local nm = UnitName and X.Pcall(UnitName, "target")
    if type(nm) == "string" and not ns.Api.IsSecret(nm) and UnitCanAttack and X.Pcall(UnitCanAttack, "player", "target") == true then
      local _, cls; if UnitClass then _, cls = X.Pcall(UnitClass, "target") end
      local kl = UnitClassification and X.Pcall(UnitClassification, "target"); if ns.Api.IsSecret(kl) then kl = nil end
      if ns.Api.IsSecret(cls) then cls = nil end
      lastEngaged = { name = nm, t = GetTime(), cls = kl, class = (UnitIsPlayer and X.Pcall(UnitIsPlayer, "target") == true) and cls or nil }
    end
  elseif e == "PLAYER_REGEN_ENABLED" then
    flags.combat = nil
    if flags.low then flags.low = nil; local dead = UnitIsDeadOrGhost and X.Pcall(UnitIsDeadOrGhost, "player"); if dead ~= true then h.closeCalls = h.closeCalls + 1 end end
  elseif e == "UNIT_HEALTH" then
    if a == "player" and flags.combat and not flags.low then
      local hp, mx = X.Pcall(UnitHealth, "player"), X.Pcall(UnitHealthMax, "player")
      local sec = _G.issecretvalue
      if type(hp) == "number" and type(mx) == "number" and not (sec and (sec(hp) or sec(mx))) then   -- in a fight the game hands addons "secret" numbers that cannot be compared: skip them
        local ok, low = pcall(function() return mx > 0 and hp > 0 and hp / mx < .15 end)
        if ok and low then flags.low = true end
      end
    end
  elseif e == "BAG_UPDATE_DELAYED" then snapshot()
  elseif e == "PLAYER_XP_UPDATE" then
    local x = tonumber(UnitXP and X.Pcall(UnitXP, "player"))
    if x and lastXP and x > lastXP and flags.quest and GetTime() - flags.quest < 3 then h.xpSrc.quest = h.xpSrc.quest + (x - lastXP) end
    lastXP = x or lastXP
    local r = tonumber(GetXPExhaustion and X.Pcall(GetXPExhaustion)) or 0
    if lastRest then if r < lastRest then h.rest.used = h.rest.used + (lastRest - r) elseif r > lastRest then h.rest.gained = h.rest.gained + (r - lastRest) end end
    lastRest = r
  elseif e == "PLAYER_UPDATE_RESTING" then
    local rs = IsResting and X.Pcall(IsResting)
    if rs == true then local sz = subNow(); bump(h.resting, zoneNow() .. (sz ~= "" and (": " .. sz) or "")) end
    local r = tonumber(GetXPExhaustion and X.Pcall(GetXPExhaustion)) or 0
    if lastRest and r > lastRest then h.rest.gained = h.rest.gained + (r - lastRest) end
    lastRest = r
  elseif e == "CHAT_MSG_SYSTEM" then
    local n = type(a) == "string" and tonumber(a:match("^Discovered .-: (%d+) experience gained"))
    if n then h.xpSrc.explore = h.xpSrc.explore + n; first(h, "First area discovered") end
  elseif e == "CHARACTER_POINTS_CHANGED" or e == "PLAYER_TALENT_UPDATE" or e == "ACTIVE_TALENT_GROUP_CHANGED" then
    if e == "ACTIVE_TALENT_GROUP_CHANGED" then first(h, "First spec swap") end
    local spent = 0
    if GetNumTalentTabs and GetTalentTabInfo then
      for i = 1, (tonumber((X.Pcall(GetNumTalentTabs))) or 0) do local _, _, pts = X.Pcall(GetTalentTabInfo, i); if type(pts) == "number" then spent = spent + pts end end
    end
    local last = h.talentLog[#h.talentLog]
    if spent > 0 and (not last or last.spent ~= spent) then h.talentLog[#h.talentLog + 1] = { t = now(), level = lvl(), spent = spent }; while #h.talentLog > 60 do table.remove(h.talentLog, 1) end end
  elseif e == "PLAYER_ENTERING_WORLD" then
    zone = zoneNow()
    local nm, it
    if GetInstanceInfo then nm, it = X.Pcall(GetInstanceInfo) end
    local typ      -- 5.0.654: "IsInInstance and X.Pcall(...)" kept only the first value, so the kind was never read and no dungeon was ever counted
    if IsInInstance then local _, t2 = X.Pcall(IsInInstance); typ = t2 end
    if typ ~= "party" and typ ~= "raid" and (it == "party" or it == "raid") then typ = it end
    if (typ == "party" or typ == "raid") and type(nm) == "string" and nm ~= lastInst then bump(h.dungeons, nm); first(h, "First dungeon") end
    lastInst = (typ == "party" or typ == "raid") and nm or nil
    grouped = inGroup()
  elseif e == "ZONE_CHANGED" or e == "ZONE_CHANGED_INDOORS" or e == "ZONE_CHANGED_NEW_AREA" then
    local sz = subNow(); h.subzones[zoneNow() .. (sz ~= "" and (": " .. sz) or "")] = true
  elseif e == "GROUP_ROSTER_UPDATE" then grouped = inGroup()
  elseif e == "NEW_MOUNT_ADDED" then h.mounts = h.mounts + 1; first(h, "First mount")
  elseif e == "NEW_PET_ADDED" or e == "COMPANION_LEARNED" then h.pets = h.pets + 1; first(h, "First pet or mount learned")
  elseif e == "BOSS_KILL" then      -- 5.0.654: the event gives (id, name); the id was read as the name, so no boss kill was ever counted
    local nm = (type(a) == "string" and a) or (type(b) == "string" and not ns.Api.IsSecret(b) and b) or nil
    if nm and nm ~= "" then bump(h.bossKills, nm); first(h, "First boss") end
  end
end))

-- right-clicking an item: it is a sale at a vendor, or you used a consumable (read from the bag as it was just before)
local function onUseItem(bag, slot)
  local h = X.db and S(); if not h then return end
  local s = snap[tostring(bag) .. ":" .. tostring(slot)]; if not s then return end
  local nm = X.Strip(s.link):match("%[(.-)%]") or "Item"
  local _, _, _, _, _, cls = nil, nil, nil, nil, nil, nil
  if GetItemInfoInstant then local _, _, _, _, _, c1 = X.Pcall(GetItemInfoInstant, s.link); cls = c1 end
  if flags.merchant then
    h.sold.n = h.sold.n + (s.n or 1)
    local price = GetItemInfo and select(11, X.Pcall(GetItemInfo, s.link)); if type(price) == "number" then h.sold.gold = h.sold.gold + price * (s.n or 1) end
  elseif cls == 0 then bump(h.consumed, nm); first(h, "First consumable used") end
end
pcall(function()
  if C_Container and C_Container.UseContainerItem then hooksecurefunc(C_Container, "UseContainerItem", onUseItem)
  elseif UseContainerItem then hooksecurefunc("UseContainerItem", onUseItem) end
  if RepairAllItems then hooksecurefunc("RepairAllItems", function() flags.repair = GetTime() end) end
end)

-- ---------- the page ----------
local function sub(page, default) return X.db.sub[page] or default end
local function setSub(page, k) X.db.sub[page] = k; X.Win:Render(true) end
local QCOL = { [0] = { .62, .62, .62 }, [1] = { 1, 1, 1 }, [2] = { .12, 1, 0 }, [3] = { 0, .44, .87 }, [4] = { .64, .21, .93 }, [5] = { 1, .5, 0 } }
-- long lists show a few at a time; "Show more" adds 25
local function shown(key) X.db.histShow = X.db.histShow or {}; return X.db.histShow[key] or 25 end
local function more(v, key, total)
  local n = shown(key)
  if total > n then v:Button(("Show 25 more (%d left)"):format(total - n), function() X.db.histShow[key] = n + 25; X.Win:Render(true) end, 200) end
end
local function card(v, o) o.quiet = o.quiet ~= false; v:Card(o) end
local function empty(v, what) card(v, { title = "Nothing yet", body = what, quiet = true }) end

local function text(h)
  local L = { "Azeroth Mentor History for " .. key(), ("Time played with Mentor on: %s"):format(dur(h.played)),
    ("Deaths: %d | Kills: %d | Quests: %d"):format(h.totalDeaths or 0, h.totalKills or 0, h.quests) }
  for _, l in ipairs(h.levels) do if not l.start then L[#L + 1] = ("Level %d: %s (%d deaths)"):format(l.level, dur(l.secs), l.deaths or 0) end end
  for i, d in ipairs(h.deaths) do if i <= 10 then L[#L + 1] = ("Died to %s in %s at level %d (%s)"):format(d.killer, d.zone, d.level, stamp(d.t)) end end
  return table.concat(L, "\n")
end

local function overview(v, h)
  local totalG = 0; for _, g in pairs(h.gain) do totalG = totalG + g end
  local totalS = 0; for _, g in pairs(h.spend) do totalS = totalS + g end
  card(v, { title = "Your logbook", body = { "Here is what you have been through. Mentor only watches. Nothing here changes how you play.", "It starts counting the day you installed this version, so earlier history is not included." }, plain = true })
  v:Heading("At a glance")
  v:GridStart(4)
  v:Tile({ title = "Time played", icon = I .. "INV_Misc_PocketWatch_01", tag = dur(h.played), line = "Combat: " .. dur(h.combat), tip = { "Counts only while you are in the game with Mentor loaded." } })
  v:Tile({ title = "Deaths", icon = I .. "Ability_Rogue_FeignDeath", tag = tostring(h.totalDeaths or 0), tagColor = (h.totalDeaths or 0) > 0 and { 1, .4, .4 } or { .25, .85, .35 }, line = ("Best streak %s, now %s"):format(dur(h.bestFightStreak), dur(h.fightStreak)), tip = { "Time in combat without dying. It starts over from zero when you die." } })
  v:Tile({ title = "Kills", icon = I .. "Ability_DualWield", tag = tostring(h.totalKills or 0), line = "Counted when an enemy dies and you get experience.", tip = { "Grey enemies are not counted." } })
  v:Tile({ title = "Quests done", icon = I .. "INV_Misc_Note_01", tag = tostring(h.quests), line = "Quests you turned in." })
  v:Tile({ title = "Gold earned", icon = I .. "INV_Misc_Coin_01", tag = money(totalG), tagColor = { .25, .85, .35 }, line = "Spent: " .. money(totalS), tip = { "Everything you gained and spent while Mentor was watching." } })
  if h.bestLoot then v:Tile({ title = "Best single find", icon = I .. "INV_Misc_Gem_01", tag = money(h.bestLootValue), tagColor = { .25, .85, .35 }, line = tostring(h.bestLoot):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""), tip = { "The most valuable stack you looted, by vendor price." } }) end
  local topZone = sorted(h.zoneTime)[1]
  if topZone then v:Tile({ title = "Most time spent in", icon = I .. "INV_Misc_Map_01", tag = dur(topZone.v), line = topZone.k }) end
  v:GridEnd()
  v:Gap(6)
  v:Button("Copy as text", function() X.Debug.ShowText("Mentor History", "Click in the box, press Ctrl+A then Ctrl+C.", text(h)) end, 140)
end

local function levels(v, h)
  v:Text("How long each level took. Green is your fastest, red is your slowest.", { dim = true })
  local rows, fast, slow = {}, nil, nil
  for _, l in ipairs(h.levels) do if not l.start and l.secs and l.secs > 0 then rows[#rows + 1] = l end end
  if #rows == 0 then empty(v, "Level up once and it shows here."); return end
  local sum = 0
  for _, l in ipairs(rows) do sum = sum + l.secs; if not fast or l.secs < fast.secs then fast = l end; if not slow or l.secs > slow.secs then slow = l end end
  card(v, { title = "Average per level", tag = dur(sum / #rows), body = ("%d levels recorded"):format(#rows), icon = I .. "INV_Misc_PocketWatch_02" })
  -- levels are grouped in tens; only the newest group is open, click a group to open or close it
  X.db.sub.hband = X.db.sub.hband or {}
  local top = math.floor(rows[#rows].level / 10)
  local bands = {}
  for i = #rows, 1, -1 do local b = math.floor(rows[i].level / 10); bands[b] = bands[b] or {}; table.insert(bands[b], rows[i]) end
  for b = top, 0, -1 do
    local list = bands[b]
    if list then
      local open = X.db.sub.hband[b]; if open == nil then open = (b == top) end
      local lo, hi = b * 10, b * 10 + 9
      v:Row({ text = ("Levels %d-%d"):format(math.max(lo, 1), hi), noIcon = true, right = (open and "open" or "click to open") .. "  (" .. #list .. ")", rightTint = open, onClick = function() X.db.sub.hband[b] = not open; X.Win:Render(true) end })
      if open then
        v:ColStart(2)
        for _, l in ipairs(list) do
          local tint = (l == fast and #rows > 1) and "good" or (l == slow and #rows > 1) and "bad" or nil
          v:Col(function() card(v, { title = "Level " .. l.level, tag = dur(l.secs), tint = tint, tagTint = tint, body = ("%d death%s - %s gained - %s"):format(l.deaths or 0, (l.deaths or 0) == 1 and "" or "s", money(l.gold or 0), l.zone or ""),
            tip = ("Reached %s. Total time at level-up: %s."):format(stamp(l.t), dur(l.played)) }) end)
        end
        v:ColEnd()
      end
    end
  end
end

local function deaths(v, h)
  if #h.deaths == 0 then empty(v, "No deaths recorded. Keep it up."); return end
  v:Text(("Total %d. Most in one zone: %s. Killers marked 'best guess' are the last enemy you fought."):format(h.totalDeaths or 0, (sorted(h.deathZone)[1] or {}).k or "-"), { dim = true })
  v:Text("Click a death to open its report: who hit you, for how much, your last hits and your health over time.", { dim = true })
  v:TabGroup("Deaths", "deaths", { { key = "Most dangerous", label = "Most dangerous" }, { key = "Deaths by zone", label = "By zone" }, { key = "Recent", label = "Recent" } })
  v:Heading("Most dangerous")
  for i, e in ipairs(sorted(h.mobDeaths or {})) do if i <= 5 then card(v, { title = e.k, tag = e.v .. "x", tint = "bad", tagTint = "bad", icon = I .. "Ability_Creature_Cursed_02" }) end end
  v:Heading("Deaths by zone")
  for i, e in ipairs(sorted(h.deathZone)) do if i <= 6 then card(v, { title = e.k, tag = e.v .. "x", icon = I .. "INV_Misc_Map_01" }) end end
  v:Heading("Recent")
  for di, d in ipairs(h.deaths) do if di > shown("deaths") then break end
    local where = d.zone .. ((d.sub and d.sub ~= "") and (", " .. d.sub) or "") .. (d.x and (" (%.0f, %.0f)"):format(d.x, d.y) or "")
    local rep
    if d.f then
      rep = "Fight lasted " .. dur(d.f.dur or 0) .. "."
      if not X.Game.has("foreverData") or d.f.damageKnown or d.f.takenKnown or (d.f.takenTotal or 0) > 0 then
        rep = rep .. (" You took %d damage."):format(d.f.takenTotal or 0)
      end
    end
    card(v, { title = ("Died to %s%s"):format(d.killer, d.sure and "" or " (best guess)"), tag = "Level " .. d.level, tint = "bad", tagTint = "bad",
      onClick = d.f and function() if X.Recap then X.Recap.Open({ f = d.f, died = true, killer = d.killer, sure = d.sure }) end end or nil,
      body = (rep and (rep .. "\n") or "") .. where .. (d.inst and " - in a dungeon" or "") .. (d.group and " - in a group" or " - solo") .. " - " .. stamp(d.t), icon = I .. "Ability_Rogue_FeignDeath",
      tip = (d.f and "Click to open the full report of what happened.\n" or "") .. (d.sure and "Read from the combat log." or "The game does not tell addons who killed you on this version, so this is the last enemy you fought.") })
  end
  more(v, "deaths", #h.deaths)
end

local COIN = "|TInterface\\Icons\\INV_Misc_Coin_01:14|t "
local QHEX = { [0] = "9d9d9d", [1] = "ffffff", [2] = "1eff00", [3] = "0070dd", [4] = "a335ee", [5] = "ff8000" }
local function loot(v, h)
  local G = h.lootGroups or {}
  if #G == 0 and #h.loot == 0 then empty(v, "Each loot shows here as one line: the items that dropped together, plus the money."); return end
  v:Text("One line per loot. Items that dropped together are together, with the money that came with them. Hover for the list.", { dim = true })
  if #G == 0 then v:Text("Loot from before this version is not grouped, so new loot will show here.", { dim = true }) end
  for gi, g in ipairs(G) do
    if gi > shown("loot") then break end
    local names, best, worth, tip = {}, nil, 0, {}
    for _, it in ipairs(g.items) do
      local nm = (X.Strip(it.link):match("%[(.-)%]")) or "Item"
      names[#names + 1] = nm .. (it.n > 1 and (" x" .. it.n) or "")
      worth = worth + (it.price or 0) * (it.n or 1)
      if not best or (it.q or 0) > (best.q or 0) then best = it end
      tip[#tip + 1] = "|cff" .. (QHEX[it.q or 1] or "ffffff") .. nm .. "|r" .. (it.n > 1 and (" x" .. it.n) or "")
    end
    if g.money and g.money > 0 then tip[#tip + 1] = COIN .. money(g.money) end
    local title = #names > 0 and table.concat(names, ", ") or "Money"
    local icon = I .. "INV_Misc_Bag_10"
    if best and GetItemInfoInstant then local _, _, _, _, ic = X.Pcall(GetItemInfoInstant, best.link); if ic then icon = ic end elseif #names == 0 then icon = I .. "INV_Misc_Coin_01" end
    card(v, { fit = true, title = title, color = best and QCOL[best.q or 1] or { 1, .82, 0 }, tag = (g.money and g.money > 0) and (COIN .. money(g.money)) or stamp(g.t), icon = icon,
      link = (#g.items == 1 and (not g.money or g.money == 0)) and best.link or nil,
      tip = table.concat(tip, "\n"),
      body = (g.src and ("From " .. g.src .. " - ") or "") .. g.zone .. (worth > 0 and (" - items worth " .. money(worth)) or "") .. (g.money and g.money > 0 and (" - " .. stamp(g.t)) or "") })
  end
  more(v, "loot", #G)
end

local function gold(v, h)
  local g = sorted(h.gain)
  if #g == 0 and #sorted(h.spend) == 0 then empty(v, "Your money coming in and going out shows here."); return end
  v:Text("Where your gold came from. Sorted from most to least.", { dim = true })
  v:Heading("Coming in")
  for _, e in ipairs(g) do card(v, { title = e.k, tag = money(e.v), tint = "good", tagTint = "good", icon = I .. "INV_Misc_Coin_01" }) end
  v:Heading("Going out")
  for _, e in ipairs(sorted(h.spend)) do card(v, { title = e.k, tag = money(e.v), tint = "warn", tagTint = "warn", icon = I .. "INV_Misc_Coin_02" }) end
  if cur and cur.secs and cur.secs > 60 and cur.money1 then
    local d = cur.money1 - cur.money0
    v:Heading("This session")
    card(v, { title = "Gold per hour", tag = money(d * 3600 / cur.secs), tint = d >= 0 and "good" or "warn", tagTint = d >= 0 and "good" or "warn", body = ("%s in %s"):format(money(d), dur(cur.secs)), tip = "Change in your money this session, scaled to one hour." })
  end
  card(v, { title = "Note", body = "Money is sorted by what you had open (vendor, mail, trainer) or a quest turn-in. Anything else counts as looting and other.", quiet = true, plain = true })
end

local function mobs(v, h)
  local k = sorted(h.kills, "n")
  if #k == 0 then empty(v, "Enemies you kill show here with how many."); return end
  v:Text(("%d kills in total. Top 10 below."):format(h.totalKills or 0), { dim = true })
  if cur and cur.secs and cur.secs > 60 then card(v, { title = "Kills per hour", tag = tostring(math.floor((cur.kills or 0) * 3600 / cur.secs)), body = "This session", icon = I .. "Ability_DualWield" }) end
  for i, e in ipairs(k) do
    if i <= 10 then local d = e.v; card(v, { title = e.k, tag = d.n .. "x", body = ("%s - level %s"):format(d.zone or "", d.lo == d.hi and d.lo or (d.lo .. "-" .. d.hi)), icon = I .. "Ability_Hunter_SniperShot" }) end
  end
end

local function pvp(v, h)
  local p = h.pvp
  v:Text("World PvP only (not battlegrounds). Kills come from honorable-kill messages. Deaths to players need the combat log" .. (X.Game.has("readsCombatLog") and "." or ", which this game does not give to addoX."), { dim = true })
  card(v, { title = "Kills", tag = tostring(p.k), tint = "good", tagTint = "good", icon = I .. "Ability_DualWield" })
  card(v, { title = "Deaths to players", tag = tostring(p.d), tint = p.d > 0 and "bad" or nil, tagTint = p.d > 0 and "bad" or nil, icon = I .. "Ability_Rogue_FeignDeath", tip = (X.Game.has("readsCombatLog") or X.combatLogSeen) and "Read from the combat log." or "Limited on this version: the game hides who killed you." })
  card(v, { title = "Kill / death", tag = p.d > 0 and ("%.1f"):format(p.k / p.d) or tostring(p.k), icon = I .. "INV_Misc_Note_01" })
  local z = sorted(p.zones)[1]; if z then card(v, { title = "Most PvP in", tag = z.k, body = z.v .. " kills", icon = I .. "INV_Misc_Map_01" }) end
end

local function places(v, h)
  local z = sorted(h.zoneTime)
  if #z == 0 then empty(v, "Time in each zone shows here."); return end
  v:Heading("Time in each zone")
  for i, e in ipairs(z) do if i <= 15 then card(v, { title = e.k, tag = dur(e.v), body = (h.questZone[e.k] and (h.questZone[e.k] .. " quests turned in")) or nil, icon = I .. "INV_Misc_Map_01" }) end end
end

local function sessions(v, h)
  if #h.sessions == 0 then empty(v, "Each time you log in is one session."); return end
  v:Text(("The last %d days. Best session by gold is green."):format(KEEPDAYS), { dim = true })
  local best
  for _, s in ipairs(h.sessions) do local d = (s.money1 or 0) - (s.money0 or 0); if not best or d > best.d then best = { s = s, d = d } end end
  local sc = 0
  for i = #h.sessions, 1, -1 do
    sc = sc + 1; if sc > shown("sessions") then break end
    local s = h.sessions[i]; local d = (s.money1 or 0) - (s.money0 or 0)
    local lv = (s.level1 or s.level0 or 0) - (s.level0 or 0)
    local zc = 0; for _ in pairs(s.zones or {}) do zc = zc + 1 end
    card(v, { title = stamp(s.t0), tag = dur(s.secs), tint = best and best.s == s and #h.sessions > 1 and "good" or nil, icon = I .. "INV_Misc_PocketWatch_01",
      body = ("%+d levels - %s - %d deaths - %d kills - %d zones"):format(lv, (d >= 0 and "+" or "-") .. money(d), s.deaths or 0, s.kills or 0, zc) })
  end
  more(v, "sessions", #h.sessions)
end

local function bar(v, label, frac, right) if v.Bar then v:Bar(label, frac, right) end end
local function soon(v, title, why) card(v, { title = title, tag = "Coming soon", tagTint = "warn", body = why, icon = I .. "INV_Misc_QuestionMark", tip = "Mentor is not tracking this yet. It needs game events that are not confirmed, so it will be added once they can be tested." }) end

local function fights(v, h)
  v:Heading("In a fight")
  card(v, { title = "Time in combat", tag = dur(h.combat), body = ("%d%% of your time played"):format(h.played > 0 and math.floor(h.combat / h.played * 100) or 0), icon = I .. "Ability_DualWield" })
  card(v, { title = "Close calls", tag = tostring(h.closeCalls), tint = h.closeCalls > 0 and "warn" or nil, tagTint = h.closeCalls > 0 and "warn" or nil, icon = I .. "Spell_Holy_HealingAura",
    body = "Fights you won with under 15% health left.", tip = "Best effort. Counted when your health fell under 15% in a fight and you were alive when it ended. Limited on versions that hide health numbers." })
  card(v, { title = "Elites, rares and bosses", tag = ("%d / %d / %d"):format(h.bigKills.elite, h.bigKills.rare, h.bigKills.boss), icon = I .. "Achievement_Boss_Onyxia", body = "Elite / rare / boss kills.", tip = "Read from the enemy's type when you start the fight." })
  local FL = h.fightLog or {}
  v:Heading("Recent fights")
  if #FL == 0 then v:Text("Fights of 5 seconds or more are kept here, up to 60. Click one to open its recap.", { dim = true })
  else
    v:Text("Click a fight to open its recap card.", { dim = true })
    for ri, r in ipairs(FL) do
      if ri > shown("fightlog") then break end
      local f = r.f or {}
      local en = 0; for _ in pairs(f.enemies or {}) do en = en + 1 end
      local sc = f.imp and f.imp.score
      card(v, { title = r.died and ("Died to " .. tostring(r.killer)) or "Fight won", tag = dur(f.dur or 0) .. (sc and ("  -  " .. sc) or ""), tint = r.died and "bad" or (sc and X.Improve and X.Improve.Judge(sc / 100)) or "good", tagTint = r.died and "bad" or (sc and X.Improve and X.Improve.Judge(sc / 100)) or "good", icon = I .. "Ability_DualWield",
        body = ("%s - %d enem%s"):format(r.zone or "", math.max(en, 1), en <= 1 and "y" or "ies") .. ((not X.Game.has("foreverData") or f.damageKnown or f.takenKnown or (f.takenTotal or 0) > 0) and (" - took %d damage"):format(f.takenTotal or 0) or "") .. (f.minHp and (" - lowest health " .. math.floor(f.minHp * 100) .. "%") or "") .. " - " .. stamp(r.t),
        tip = "Click to open this fight's recap." .. (sc and ("\nFight score " .. sc .. " out of 100.") or ""), onClick = function() if X.Recap and X.Recap.Open then X.Recap.Open(r) end end })
    end
    more(v, "fightlog", #FL)
  end
  mobs(v, h)
  v:Heading("World PvP")
  pvp(v, h)
end

local function supplies(v, h)
  v:Heading("Consumables you used")
  local c = sorted(h.consumed)
  if #c == 0 then empty(v, "Food, drinks and potions you use from your bags show here.")
  else
    card(v, { title = "Favorite", tag = c[1].k, body = c[1].v .. " used", icon = I .. "INV_Misc_Food_33", tip = "The consumable you use the most." })
    for i, e in ipairs(c) do if i <= 12 then card(v, { title = e.k, tag = e.v .. "x", icon = I .. "INV_Potion_54" }) end end
  end
  v:Heading("Spending")
  card(v, { title = "Repairs", tag = money(h.repairs), tint = "warn", tagTint = "warn", body = h.repairCount .. " repair trips (Repair All)", icon = I .. "Trade_BlackSmithing", tip = "Counted when you press Repair All at a vendor." })
  card(v, { title = "Training", tag = money(h.spend.Training or 0), tint = "warn", tagTint = "warn", body = h.trainCount .. " things learned", icon = I .. "INV_Misc_Book_09" })
  v:Heading("Selling")
  card(v, { title = "Items sold to vendors", tag = tostring(h.sold.n), body = "Worth about " .. money(h.sold.gold) .. " at vendor prices", icon = I .. "INV_Misc_Coin_01", tip = "Counted when you right-click an item at a vendor." })
  v:Heading("Bags")
  if h.bag.n > 0 then card(v, { title = "Free bag slots on average", tag = ("%.1f"):format(h.bag.sum / h.bag.n), body = "Sampled once a minute.", icon = I .. "INV_Misc_Bag_08", tip = "Low means you often run close to full bags." }) else empty(v, "Bag space is sampled once a minute.") end
  v:Heading("Notable drops")
  if #h.notable == 0 then empty(v, "Epic items, mounts and pets show here.")
  else for _, l in ipairs(h.notable) do card(v, { title = X.Strip(l.link):match("%[(.-)%]") or "Item", color = QCOL[l.q] or QCOL[4], tag = l.kind or "Epic", link = l.link, body = l.zone .. " - " .. stamp(l.t), icon = I .. "INV_Misc_Gem_01" }) end end
end

local function progress(v, h)
  v:Heading("Where your experience came from")
  local tot = h.xpSrc.kill + h.xpSrc.quest + h.xpSrc.explore
  if tot == 0 then empty(v, "Experience from kills, quests and discovering places shows here.")
  else
    for _, e in ipairs({ { "Kills", h.xpSrc.kill }, { "Quests", h.xpSrc.quest }, { "Exploring", h.xpSrc.explore } }) do
      card(v, { title = e[1], tag = ("%d%%"):format(math.floor(e[2] / tot * 100)), body = e[2] .. " experience", icon = I .. "INV_Misc_Note_01" })
    end
  end
  v:Heading("Rested experience")
  card(v, { title = "Rest bonus", tag = tostring(h.rest.used) .. " used", body = h.rest.gained .. " earned by resting", icon = I .. "Spell_Nature_Sleep", tip = "You earn rest by logging out in an inn or city. It doubles experience from kills." })
  v:Heading("Getting around")
  card(v, { title = "Flight paths known", tag = tostring(h.flightNodes), body = "Seen the last time you opened a flight map.", icon = I .. "Ability_Mount_Gryphon_01" })
  local nsz = 0; for _ in pairs(h.subzones) do nsz = nsz + 1 end
  card(v, { title = "Areas visited", tag = tostring(nsz), body = "Zones and sub-areas you walked into.", icon = I .. "INV_Misc_Map_01" })
  soon(v, "Map explored %", "How much of each zone map you have uncovered.")
  v:Heading("Dungeons")
  local d = sorted(h.dungeons)
  if #d == 0 then empty(v, "Dungeons you enter show here.") else for _, e in ipairs(d) do card(v, { title = e.k, tag = e.v .. " runs", icon = I .. "INV_Misc_Key_03" }) end end
  local bk = sorted(h.bossKills); for _, e in ipairs(bk) do card(v, { title = e.k, tag = e.v .. " kills", body = "Boss", icon = I .. "Achievement_Boss_Onyxia" }) end
  v:Heading("Talents")
  if #h.talentLog == 0 then empty(v, "Every time you spend talent points, it shows here.")
  else for i = #h.talentLog, 1, -1 do local t = h.talentLog[i]; if i > #h.talentLog - 8 then card(v, { title = t.spent .. " points spent", tag = "Level " .. t.level, body = stamp(t.t), icon = I .. "Ability_Marksmanship" }) end end end
  v:Heading("Time and quests in each zone")
  places(v, h)
end

local function fun(v, h)
  local P = X.Player()
  v:Heading("Personal records")
  local rows = {}
  for _, l in ipairs(h.levels) do if not l.start and l.level % 10 == 0 then rows[#rows + 1] = { "Reached level " .. l.level, l.t, l.level } end end
  for k, f in pairs(h.firsts) do rows[#rows + 1] = { k, f.t, f.level } end
  table.sort(rows, function(a, b) return a[2] < b[2] end)
  if #rows == 0 then empty(v, "Your firsts show here: first death, first dungeon, first mount, level 10, 20 and more.")
  else for _, r in ipairs(rows) do card(v, { title = r[1], tag = "Level " .. r[3], body = stamp(r[2]), tint = "good", icon = I .. "Achievement_Level_10" }) end end
  v:Heading("Favorites")
  local c = sorted(h.consumed)[1]
  card(v, { title = "Favorite food or drink", tag = c and c.k or "-", body = c and (c.v .. " used") or "Use something from your bags.", icon = I .. "INV_Misc_Food_33" })
  local r = sorted(h.resting)[1]
  card(v, { title = "Favorite place to rest", tag = r and r.k or "-", body = r and (r.v .. " visits to an inn or city") or "Rest in an inn or city.", icon = I .. "Spell_Nature_Sleep", tip = "Counted each time you enter a rested area." })
  card(v, { title = "Mounts and pets learned", tag = tostring(h.mounts + h.pets), icon = I .. "Ability_Mount_RidingHorse" })
  v:Heading("When you play")
  local names = { [0] = "Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat" }
  local maxd = 1; for _, s in pairs(h.days) do if s > maxd then maxd = s end end
  for d = 0, 6 do bar(v, names[d], (h.days[d] or 0) / maxd, dur(h.days[d] or 0)) end
  local bestH, bestS = nil, 0; for hr, s in pairs(h.hours) do if s > bestS then bestH, bestS = hr, s end end
  if bestH then card(v, { title = "Busiest hour", tag = ("%02d:00"):format(bestH), body = dur(bestS), icon = I .. "INV_Misc_PocketWatch_01" }) end
  v:Heading("Time")
  card(v, { title = "Away from keyboard", tag = dur(h.afk), icon = I .. "Spell_Nature_Sleep", body = ("%d%% of your time played"):format(h.played > 0 and math.floor(h.afk / h.played * 100) or 0), tip = "Time you were flagged AFK." })
  card(v, { title = "Standing still", tag = dur(h.still), icon = I .. "INV_Misc_PocketWatch_02", body = "Not moving, not in a fight, not AFK.", tip = "Standing around: talking, trading, reading, waiting." })
  card(v, { title = "In a party", tag = dur(h.partyTime), icon = I .. "Spell_Holy_PrayerOfHealing", body = "Groups of up to five." })
  card(v, { title = "In a raid", tag = dur(h.raidTime), icon = I .. "Spell_Holy_PrayerOfHealing" })
  card(v, { title = "Solo", tag = dur(math.max(0, h.played - h.groupTime)), icon = I .. "INV_Misc_Head_Human_01" })
  v:Heading("Cities and inns")
  local cs = sorted(h.cityTime)
  if #cs == 0 then empty(v, "Time in cities and inns shows here, one line for each.") end
  for i, e in ipairs(cs) do if i <= 8 then card(v, { title = e.k, tag = dur(e.v), icon = I .. "INV_Misc_Map_01", body = "Time spent resting here", tip = "Counted while the game says you are in a rested area." }) end end
  for i, e in ipairs(sorted(h.innTime)) do if i <= 5 then card(v, { title = e.k, tag = dur(e.v), icon = I .. "Spell_Nature_Sleep", body = "Inn" }) end end
  v:Heading("People you group with")
  local ppl = sorted(h.withTime, "t")
  if #ppl == 0 then empty(v, "Group up and the people you play with show here, with the time together.") end
  for i, e in ipairs(ppl) do
    if i > shown("withlist") then break end
    local c = e.v.class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[e.v.class]
    card(v, { title = e.k, color = c and { c.r, c.g, c.b } or nil, tag = dur(e.v.t), icon = I .. "Spell_Holy_PrayerOfHealing", body = e.v.last and ("Last together " .. stamp(e.v.last)) or nil, tip = "Total time you were in a group with " .. e.k .. "." })
  end
  more(v, "withlist", #ppl)
  if X.Game.has("foreverData") then   -- camping and the Legacy Challenge are WoW Forever features
    v:Heading("Camping")
    local camps = h.camps or {}
    if #camps == 0 then empty(v, "Use Camp from the game menu and each camp shows here, with the Camp Benefits buff you came back with (WoW Forever).") end
    for i = #camps, math.max(1, #camps - 7), -1 do
      local cp = camps[i]
      local b = cp.benefit
      local body = b and (b.secs and ("Camp Benefits lasted " .. dur(b.secs) .. " after you came back") or "Camp Benefits buff seen after you came back") or "No Camp Benefits buff seen afterwards"
      card(v, { title = (cp.zone or "?") .. ((cp.sub and cp.sub ~= "") and (" - " .. cp.sub) or ""), tag = stamp(cp.t), icon = I .. "Spell_Fire_Fire", body = body .. (cp.resting and ". You camped in a rested area." or "."), tip = "Mentor notes each time the game says you are camping (the Camp button). The buff length is measured while you play." })
    end
    soon(v, "Legacy Challenge milestones", "Progress in the Legacy Challenge (WoW Forever).")
  end
  -- every race and class combination you have played, across your characters
  do
    local combos, n = {}, 0
    for _, ch in pairs(X.db.hist or {}) do
      if type(ch) == "table" and ch.race and ch.cls then
        local k = ch.race .. " " .. ch.cls:sub(1, 1) .. ch.cls:sub(2):lower()
        local c = combos[k]; if not c then c = { key = k, race = ch.race, cls = ch.cls, names = {}, top = 0 }; combos[k] = c; n = n + 1 end
        c.names[#c.names + 1] = ch.name or "?"; c.top = math.max(c.top, ch.maxLevel or 0)
      end
    end
    v:Heading("Race and class combinations")
    if n == 0 then empty(v, "Log in with a character and its race and class combination is kept here. Characters you played before need one login each.")
    else
      local list = {}; for _, c in pairs(combos) do list[#list + 1] = c end
      table.sort(list, function(a, b) return a.key < b.key end)
      card(v, { title = n .. (n == 1 and " combination" or " combinations") .. " played", icon = I .. "INV_Misc_Head_Human_01", body = "One line for each race and class you have played, with your first character and its highest level." })
      for _, c in ipairs(list) do
        local col = RAID_CLASS_COLORS and RAID_CLASS_COLORS[c.cls]
        card(v, { fit = true, title = (c.race:gsub("(%l)(%u)", "%1 %2")) .. " " .. c.cls:sub(1, 1) .. c.cls:sub(2):lower(), color = col and { col.r, col.g, col.b } or nil,
          tag = c.top > 0 and ("level " .. c.top) or nil, icon = I .. "INV_Misc_Head_Human_01", body = table.concat(c.names, ", ") })
      end
    end
  end
  local hic, hco; if X.ClassIconFor and P.class then hic, hco = X.ClassIconFor(P.class) end
  card(v, { title = "Your character", tag = (P.class or "?"):sub(1, 1) .. (P.class or "?"):sub(2):lower(), body = (X.FactionTex and X.FactionTex(P.faction) or "") .. "Level " .. tostring(P.level), icon = hic or (I .. "INV_Misc_Head_Human_01"), coords = hco })
end

local function improve(v, h)
  local Imp = X.Improve
  local L = Imp and Imp.Lifetime and Imp.Lifetime()
  if not L or not L.log or #L.log == 0 then empty(v, "Fight for a few seconds and your fight scores show here. Mentor keeps the last 150."); return end
  local a, b, an, bn = Imp.Trend(L.log, "score")
  v:Text("A fight score is 0 to 100: how well you used your cooldowns, damage-over-time spells and buffs. Green is 80 and up.", { dim = true })
  v:Heading("All time")
  if (L.scoreN or 0) > 0 then
    local all = L.scoreSum / L.scoreN
    card(v, { title = "Average score", tag = tostring(math.floor(all)), tint = Imp.Judge(all / 100), tagTint = Imp.Judge(all / 100), icon = I .. "Spell_Holy_BlessingOfStrength", body = ("Over %d fights"):format(L.scoreN),
      tip = "Every scored fight since you started. The numbers below show how your recent fights compare." })
    card(v, { title = "Best fight", tag = tostring(L.best or 0), tint = "good", tagTint = "good", icon = I .. "Spell_Holy_BlessingOfStrength" })
    card(v, { title = "Worst fight", tag = tostring(L.worst or 0), tint = Imp.Judge((L.worst or 0) / 100), tagTint = Imp.Judge((L.worst or 0) / 100), icon = I .. "Spell_Holy_BlessingOfStrength" })
    if a then card(v, { title = "Recent vs all time", tag = (a >= all and "+" or "-") .. math.floor(math.abs(a - all)), tint = a >= all and "good" or "warn", tagTint = a >= all and "good" or "warn", icon = I .. "Spell_Holy_BlessingOfStrength", body = a >= all and "Your last 5 fights beat your all-time average." or "Your last 5 fights are under your all-time average." }) end
  else
    card(v, { title = "Scores since this version", body = "Your all-time average starts counting from your next scored fight. The list below covers your last " .. #L.log .. ".", quiet = true })
  end
  v:Heading("Your trend")
  card(v, { title = "Last 5 fights", tag = a and tostring(math.floor(a)) or "-", tint = a and Imp.Judge(a / 100) or nil, tagTint = a and Imp.Judge(a / 100) or nil, icon = I .. "Spell_Holy_BlessingOfStrength", body = "Average fight score." })
  if b then card(v, { title = "The 5 before that", tag = tostring(math.floor(b)), tint = Imp.Judge(b / 100), tagTint = Imp.Judge(b / 100), icon = I .. "Spell_Holy_BlessingOfStrength", body = a >= b and ("Up %d points. Nice."):format(math.floor(a - b)) or ("Down %d points."):format(math.floor(b - a)) }) end
  v:Heading("Abilities: getting better or worse")
  local list = {}
  for n, e in pairs(L.abil) do local x, y = Imp.Trend(e.recent); if x then list[#list + 1] = { n = n, x = x, y = y, e = e } end end
  table.sort(list, function(p, q) return p.x < q.x end)
  if #list == 0 then empty(v, "Abilities with a cooldown show here once you have used them in a few fights.") end
  for _, it in ipairs(list) do
    local change = it.y and (it.x - it.y) or nil
    local allp = it.e.possible and it.e.possible > 0 and math.min(1, it.e.casts / it.e.possible) or nil
    local tag = ("%d%% used"):format(math.floor(it.x * 100))
    card(v, { title = it.n, tag = tag, tint = Imp.Judge(it.x), tagTint = Imp.Judge(it.x), icon = I .. "Spell_Nature_TimeStop",
      body = (allp and ("All time " .. math.floor(allp * 100) .. "%. ") or "") .. (change and (change >= .05 and ("Up from %d%%"):format(math.floor(it.y * 100)) or change <= -.05 and ("Down from %d%%"):format(math.floor(it.y * 100)) or "About the same as before") or "Not enough fights to compare yet"),
      tip = ("Newest 5 fights versus the 5 before. %d fights recorded with this ability.%s"):format(it.e.fights or 0, allp and ("\nAll time: " .. math.floor(allp * 100) .. "% used.") or "") })
  end
  v:Text("Uptime for each damage-over-time spell and buff is on Character > Improve.", { dim = true })
  v:Button("Open Improve", function() X.Go("improve") end, 170)
  v:Heading("Past fights")
  for i, e in ipairs(L.log) do
    if i > shown("improvelog") then break end
    card(v, { title = ("Score %d"):format(e.score), tag = dur(e.len), tint = Imp.Judge(e.score / 100), tagTint = Imp.Judge(e.score / 100), body = (e.zone ~= "" and (e.zone .. " - ") or "") .. (e.tip or "Nicely done."), icon = I .. "Spell_Holy_BlessingOfStrength", tip = stamp(e.t) })
  end
  more(v, "improvelog", #L.log)
end

local function alltime(v, h)
  local L = h.life
  local function row(title, tag, body, icon, tint) card(v, { title = title, tag = tag, body = body, icon = icon or I .. "INV_Misc_Note_01", tint = tint, tagTint = tint }) end
  v:Text("Small totals that are kept forever. Fight breakdowns and long lists are trimmed, these are not.", { dim = true })
  v:Heading("Since you started")
  v:Text("Time played, deaths, kills, quests and gold are on the Overview tab.", { dim = true })
  row("Tracking since", date and date("%b %d, %Y", h.since or 0) or "?", "Mentor started watching this character then.", I .. "INV_Misc_PocketWatch_01")
  local lv = 0; for _, l in ipairs(h.levels) do if not l.start then lv = lv + 1 end end
  row("Levels gained", tostring(lv), nil, I .. "Achievement_Level_10")
  v:Heading("Fights")
  row("Fights recorded", tostring(L.fights), ("Won %d, died in %d."):format(L.won, L.fights - L.won), I .. "Ability_DualWield")
  if not X.Game.has("foreverData") or L.dmgTaken > 0 or L.dmgDone > 0 then row("Damage taken / dealt", ("%d / %d"):format(L.dmgTaken, L.dmgDone), "Read from the combat log, so only where the game allows it.", I .. "Spell_Fire_Fire") end
  row("Longest fight", dur(L.longest), nil, I .. "INV_Misc_PocketWatch_01")
  if L.biggestHit then row("Biggest hit you took", tostring(L.biggestHit.amount), (L.biggestHit.src or "?") .. " with " .. (L.biggestHit.spell or "?"), I .. "Spell_Shadow_ShadowBolt", "warn") end
  local Il = X.Improve and X.Improve.Lifetime and X.Improve.Lifetime()
  if Il and Il.fights > 0 then row("Fights scored", tostring(Il.fights), (L.bestScore or 0) > 0 and ("Best score " .. L.bestScore) or nil, I .. "Spell_Holy_BlessingOfStrength") end
  v:Heading("Loot")
  row("Items looted", tostring(L.lootItems), ("Grey %d, white %d, green %d, blue %d, epic %d"):format(L.lootByQ["0"] or 0, L.lootByQ["1"] or 0, L.lootByQ["2"] or 0, L.lootByQ["3"] or 0, (L.lootByQ["4"] or 0) + (L.lootByQ["5"] or 0)), I .. "INV_Misc_Bag_10")
  row("Money looted from enemies", money(L.lootMoney), "Not counting vendor sales or quests.", I .. "INV_Misc_Coin_01", "good")
  if h.bestLoot then card(v, { title = "Best single find", link = h.bestLoot, tag = money(h.bestLootValue), tint = "good", tagTint = "good", icon = I .. "INV_Misc_Gem_01" }) end
  v:Heading("Records")
  local bestG, bestK, bestT, worstD
  for d, e in pairs(h.daily) do
    if not bestG or e.gold > bestG.e.gold then bestG = { d = d, e = e } end
    if not bestK or e.kills > bestK.e.kills then bestK = { d = d, e = e } end
    if not bestT or e.secs > bestT.e.secs then bestT = { d = d, e = e } end
    if not worstD or e.deaths > worstD.e.deaths then worstD = { d = d, e = e } end
  end
  if bestG then row("Best day for gold", money(bestG.e.gold), bestG.d, I .. "INV_Misc_Coin_01", "good") end
  if bestK then row("Most kills in a day", tostring(bestK.e.kills), bestK.d, I .. "Ability_DualWield") end
  if bestT then row("Longest day played", dur(bestT.e.secs), bestT.d, I .. "INV_Misc_PocketWatch_01") end
  if worstD and worstD.e.deaths > 0 then row("Most deaths in a day", tostring(worstD.e.deaths), worstD.d, I .. "Ability_Rogue_FeignDeath", "bad") end
  v:Heading("Last 14 days")
  local days = {}; for d, e in pairs(h.daily) do days[#days + 1] = { d = d, e = e } end
  table.sort(days, function(p, q) return p.d > q.d end)
  local mx = 1; for i = 1, math.min(14, #days) do if days[i].e.secs > mx then mx = days[i].e.secs end end
  for i = 1, math.min(14, #days) do
    local e = days[i].e
    bar(v, ("%s   %d kills, %d deaths, %s"):format(days[i].d, e.kills, e.deaths, (e.gold >= 0 and "+" or "-") .. money(e.gold)), e.secs / mx, dur(e.secs))
  end
  if #days == 0 then empty(v, "Each day you play adds a line here.") end
end

local function progressTab(v, h) v:Heading("Time per level"); levels(v, h); v:Heading("Progress"); progress(v, h) end
local function lootGold(v, h)
  v:TabGroup("Money and loot", "lg", { { key = "in", label = "Coming in", heads = { "Gold", "Coming in" } }, { key = "out", label = "Going out", heads = { "Going out", "This session" } }, { key = "loot", label = "Loot", heads = { "Loot" } } })
  v:Heading("Gold"); gold(v, h); v:Heading("Loot"); loot(v, h); v:TabEnd()
end
local function alltimeTab(v, h) alltime(v, h); v:Heading("Sessions"); sessions(v, h) end
-- Characters: every character keeps its own history; pick one to read it. Nothing is merged between characters.
local function charactersTab(v, h)
  v:Text("Each character has its own history. Click a character to read theirs; the other tabs then show that character. Nothing rolls over between characters. A character shows up here after you log in on it once with this version of Mentor.", { dim = true, size = 12 })
  local list = {}
  for k, d in pairs(X.db.hist or {}) do list[#list + 1] = { k = k, d = d } end
  table.sort(list, function(a, b) return (a.d.seen or 0) > (b.d.seen or 0) end)
  local me = key()
  local sel = X.db.sub.histChar or me
  for _, e in ipairs(list) do
    local d = e.d
    local nm = d.name or e.k:match("^(.-)%-") or e.k
    local hex = d.cls and X.Rich and X.Rich.ClassHex and X.Rich.ClassHex(d.cls)
    local deaths = d.totalDeaths or #(d.deaths or {})
    local altLine = d.guid and X.Alts and X.Alts.Line and X.Alts.Line(d.guid)
    local cic, cco = X.ClassIconFor(d.cls)
    local zone = d.lastZone
    local gsum = 0; for _, gv in pairs(d.gain or {}) do if type(gv) == "number" then gsum = gsum + gv end end
    local pr = d.profs and #d.profs > 0 and table.concat(d.profs, ", ") or nil
    v:Card({ icon = cic, coords = cco, title = (X.FactionTex and X.FactionTex(d.faction) or "") .. (hex and ("|cff" .. hex .. nm .. "|r") or nm), tag = e.k == me and "You are playing" or (e.k == sel and "Viewing" or nil),
      body = ("%s%sLevel %s  -  %s played  -  %d deaths%s"):format("", d.cls and (d.cls:sub(1, 1) .. d.cls:sub(2):lower() .. ", ") or "", tostring(d.lvl or "?"), dur(d.played or 0), deaths, gsum > 0 and ("  -  " .. money(gsum) .. " earned") or "") .. ((zone and zone ~= "") and ("\nLast seen: " .. zone) or "") .. (pr and ("\n" .. pr) or "") .. (altLine and ("\n" .. altLine) or ""), plain = true, quiet = e.k ~= sel,
      tint = e.k == sel and "good" or nil,
      onClick = function() X.db.sub.histDel = nil; X.db.sub.histMerge = nil; X.db.sub.histChar = (e.k ~= me) and e.k or nil; X.db.sub.history = "overview"; X.Win:Render(true) end })
  end
end

local FACTION_TINT = { Horde = "|cffe0453a", Alliance = "|cff4a8de0" }
local function pvpLogTab(v, h)
  v:Text("World PvP only: battlegrounds, arenas and dungeons are never counted. On older clients the combat log names who killed you exactly. On other versions the game hides it, so Mentor names the enemy player who was fighting you when you died (a good guess, not a promise). Class, race, level and faction are filled in when you have seen the player (target, mouseover or name plate).", { dim = true, size = 12 })
  local p = h.pvp
  v:Heading("Totals")
  card(v, { title = "Players killed", tag = tostring(p.k), tint = "good", tagTint = "good", icon = I .. "Ability_DualWield" })
  card(v, { title = "Deaths to players", tag = tostring(p.d), tint = p.d > 0 and "bad" or nil, tagTint = p.d > 0 and "bad" or nil, icon = I .. "Ability_Rogue_FeignDeath" })
  card(v, { title = "Kill / death", tag = p.d > 0 and ("%.1f"):format(p.k / p.d) or tostring(p.k), icon = I .. "INV_Misc_Note_01" })
  local list = {}
  for k, e in pairs(h.pvpLog or {}) do list[#list + 1] = e end
  -- nemesis (most deaths to one player) and favorite target (most kills of one player)
  do
    local nem, fav
    for _, e in ipairs(list) do
      if (e.deaths or 0) >= 2 and (not nem or e.deaths > nem.deaths or (e.deaths == nem.deaths and (e.last or 0) > (nem.last or 0))) then nem = e end
      if (e.kills or 0) >= 2 and (not fav or e.kills > fav.kills or (e.kills == fav.kills and (e.last or 0) > (fav.last or 0))) then fav = e end
    end
    local function who(e)
      local nm = e.name or "?"; if e.realm then nm = nm .. "-" .. e.realm end
      local hex = e.class and X.Rich and X.Rich.ClassHex and X.Rich.ClassHex(e.class)
      return hex and ("|cff" .. hex .. nm .. "|r") or nm
    end
    if nem or fav then
      v:Heading("Rivals")
      if nem then card(v, { fit = true, title = "Your nemesis: " .. who(nem), tag = "Died " .. nem.deaths .. "x", tint = "bad", tagTint = "bad", icon = I .. "Ability_Rogue_FeignDeath", plain = true,
        body = ("Level %s %s %s. You have killed them %d time%s."):format(tostring(nem.level or "?"), nem.race or "", nem.class and (nem.class:sub(1, 1) .. nem.class:sub(2):lower()) or "", nem.kills or 0, (nem.kills or 0) == 1 and "" or "s") }) end
      if fav then card(v, { fit = true, title = "Favorite target: " .. who(fav), tag = "Killed " .. fav.kills .. "x", tint = "good", tagTint = "good", icon = I .. "Ability_DualWield", plain = true,
        body = ("Level %s %s %s. They have killed you %d time%s."):format(tostring(fav.level or "?"), fav.race or "", fav.class and (fav.class:sub(1, 1) .. fav.class:sub(2):lower()) or "", fav.deaths or 0, (fav.deaths or 0) == 1 and "" or "s") }) end
    end
  end
  local mode = sub("pvpMode", "all")
  v:Heading("Players")
  v:Choice({ { key = "all", label = "Everyone" }, { key = "killed", label = "I killed" }, { key = "died", label = "Killed me" } }, mode, function(k) setSub("pvpMode", k) end)
  local out = {}
  for _, e in ipairs(list) do if mode == "all" or (mode == "killed" and e.kills > 0) or (mode == "died" and e.deaths > 0) then out[#out + 1] = e end end
  table.sort(out, function(a, b) return (a.last or 0) > (b.last or 0) end)
  if #out == 0 then empty(v, "Players you kill in the open world, and players who kill you there, will be listed here with their class, level, race and faction."); return end
  local n = shown("pvplog")
  for i, e in ipairs(out) do
    if i > n then break end
    local hex = e.class and X.Rich and X.Rich.ClassHex and X.Rich.ClassHex(e.class)
    local nm = e.name or "?"; if e.realm then nm = nm .. "-" .. e.realm end
    local cls = e.class and (e.class:sub(1, 1) .. e.class:sub(2):lower()) or nil
    local bits = {}
    bits[#bits + 1] = "Level " .. (e.level and tostring(e.level) or "?")
    if e.race then bits[#bits + 1] = e.race end
    if cls then bits[#bits + 1] = cls end
    if e.faction then bits[#bits + 1] = (FACTION_TINT[e.faction] or "") .. e.faction .. "|r" end
    local tags = {}
    if e.kills > 0 then tags[#tags + 1] = "Killed " .. e.kills .. "x" end
    if e.deaths > 0 then tags[#tags + 1] = "Died " .. e.deaths .. "x" end
    local where = (e.zone and (e.zone .. ", ") or "") .. (e.last and stamp(e.last) or "")
    card(v, { title = hex and ("|cff" .. hex .. nm .. "|r") or nm, tag = table.concat(tags, "  -  "), tint = (e.deaths > e.kills) and "bad" or (e.kills > 0 and "good" or nil), tagTint = (e.deaths > e.kills) and "bad" or "good",
      body = table.concat(bits, "  -  ") .. "\n" .. where, icon = (X.ClassIconFor and (X.ClassIconFor(e.class))) or (I .. (e.deaths > 0 and e.kills == 0 and "Ability_Rogue_FeignDeath" or "Ability_DualWield")), coords = X.ClassIconFor and select(2, X.ClassIconFor(e.class)) or nil, plain = true })
  end
  more(v, "pvplog", #out)
end

local PAGES = { pvplog = pvpLogTab, characters = charactersTab, alltime = alltimeTab, improve = improve, overview = overview, progress = progressTab, deaths = deaths, loot = lootGold, fights = fights, supplies = supplies, fun = fun, }

-- ---------- the window ----------
-- The 4.6 pages draw through a "view" (v:Heading, v:Card ...). This small view collects them as lines; the window shows the lines in a scroll list.
local V = {}
V.__index = function(t, k) return rawget(V, k) or function() end end
local function plain(s) return tostring(s or "") end
function V.new() return setmetatable({ items = {} }, V) end
local function add(v, it) v.items[#v.items + 1] = it end
function V:Title() end
function V:Heading(t) add(self, { k = "h", t = plain(t) }) end
function V:Text(t, o) add(self, { k = "t", t = plain(t), dim = (type(o) == "table" and o.dim) or o == true }) end
function V:Gap() add(self, { k = "gap" }) end
function V:Button(label, fn) add(self, { k = "b", t = plain(label), fn = fn }) end
function V:Bar(label, frac, right) add(self, { k = "bar", t = plain(label), frac = math.max(0, math.min(1, tonumber(frac) or 0)), right = right and plain(right) or nil }) end
function V:Tile(o) add(self, { k = "c", title = plain(o.title), tag = o.tag and plain(o.tag) or nil, body = o.line and plain(o.line) or nil, tint = o.tint }) end
function V:Row(o) add(self, { k = "r", t = plain(o.text), right = o.right and plain(o.right) or nil, fn = o.onClick }) end
function V:Card(o)
  if type(o.body) == "table" then local t = {}; for _, l in ipairs(o.body) do t[#t + 1] = tostring(l) end o.body = table.concat(t, "\n") end
  add(self, { k = "c", title = plain(o.title), tag = (o.tag and o.tag ~= "") and plain(o.tag) or nil, body = (o.body and o.body ~= "") and plain(o.body) or nil, icon = type(o.icon) == "string" and o.icon or nil,
    coords = type(o.coords) == "table" and #o.coords >= 4 and o.coords or nil, tint = o.tint, fn = o.onClick })
end
function V:Col(fn) if type(fn) == "function" then fn() end end
function V:Choice(choices, cur, fn) for _, c in ipairs(choices or {}) do add(self, { k = "b", t = (c.key == cur and "[x] " or "[ ] ") .. plain(c.label), fn = function() fn(c.key) end }) end end

local win
local function rowsPool(f, kind, n, make) f.pool = f.pool or {}; f.pool[kind] = f.pool[kind] or {}; local p = f.pool[kind]; if not p[n] then p[n] = make() end return p[n] end
function H.Render()
  if not (win and win:IsShown()) then return end
  local f = win
  local h = S(); if not h then return end
  local v = V.new()
  local vk = X.db.sub.histChar
  local viewing
  if vk and vk ~= key() and X.db.hist and X.db.hist[vk] then viewing = X.db.hist[vk]; h = viewing else X.db.sub.histChar = nil end
  local c = X.db.sub.history or "overview"; c = ALIAS[c] or c
  if not PAGES[c] then c = "overview" end
  for i, t in ipairs(TABS) do
    local b = f.tabs[i]; if b then b:SetSelected(t.key == c) end
  end
  if viewing then
    v:Text("Reading " .. (viewing.name or vk) .. "'s history. This is another character; nothing here changes while you play.")
    v:Button("Back to the character I am playing", function() X.db.sub.histChar = nil; H.Render() end)
    local mArmed = X.db.sub.histMerge == vk
    v:Button(mArmed and "Click again: yes, this is the character I am playing" or "This is actually the character I am playing", function()
      if mArmed then
        local me2 = key(); local src = X.db.hist[vk]
        if src and me2 and me2 ~= vk then src.guid = UnitGUID and UnitGUID("player") or src.guid; src.lvl = (UnitLevel and tonumber(UnitLevel("player"))) or src.lvl; X.db.hist[me2] = src; X.db.hist[vk] = nil end
        X.db.sub.histChar = nil; X.db.sub.histMerge = nil
      else X.db.sub.histMerge = vk; X.db.sub.histDel = nil end
      H.Render()
    end)
    local armed = X.db.sub.histDel == vk
    v:Button(armed and "Click again to delete this history for good" or "Delete this character's history", function()
      if armed then if X.db.hist then X.db.hist[vk] = nil end X.db.sub.histChar = nil; X.db.sub.histDel = nil else X.db.sub.histDel = vk; X.db.sub.histMerge = nil end
      H.Render()
    end)
  end
  local ok, err = pcall(PAGES[c], v, h)
  if not ok then v.items[#v.items + 1] = { k = "t", t = "This tab hit a problem: " .. tostring(err) } end
  local y, nt, nb = 0, 0, 0
  for _, fs in ipairs(f.pool and f.pool.t or {}) do fs:Hide() end
  for _, b in ipairs(f.pool and f.pool.b or {}) do b:Hide() end
  for _, kind in ipairs({ "c", "bar", "r", "hl" }) do for _, o in ipairs(f.pool and f.pool[kind] or {}) do o:Hide() end end
  local nc, nbar, nr, nhl = 0, 0, 0, 0
  local width = 470
  for _, it in ipairs(v.items) do
    if it.k == "gap" then y = y + 8
    elseif it.k == "c" then      -- a card: tinted edge, icon, title, tag on the right, dim body
      nc = nc + 1
      local c = rowsPool(f, "c", nc, function()
        local b = CreateFrame("Button", nil, f.child)
        b.bg = W.RTex(b, "BACKGROUND", 0, "card"); b.bg:SetAllPoints(); b.wash = b:CreateTexture(nil, "BACKGROUND", nil, 3); b.wash:SetPoint("TOPLEFT", 3, -2); b.wash:SetPoint("BOTTOMRIGHT", -3, 2)
        b.edge = b:CreateTexture(nil, "BORDER"); b.edge:SetPoint("TOPLEFT", 0, -5); b.edge:SetPoint("BOTTOMLEFT", 0, 5); b.edge:SetWidth(3)
        b.hl = b:CreateTexture(nil, "HIGHLIGHT"); b.hl:SetAllPoints(); b.hl:SetColorTexture(1, 1, 1, .06)
        b.ic = b:CreateTexture(nil, "ARTWORK"); b.ic:SetSize(18, 18); b.ic:SetPoint("TOPLEFT", 9, -6)
        b.title = W.text(b, "GameFontNormalSmall", "text"); b.title:SetJustifyH("LEFT")
        b.tag = W.text(b, "GameFontHighlightSmall", "text"); b.tag:SetJustifyH("RIGHT"); b.tag:SetPoint("TOPRIGHT", -8, -8)
        b.body = W.text(b, "GameFontHighlightSmall", "text"); b.body:SetJustifyH("LEFT"); b.body:SetTextColor(.62, .64, .7)
        return b
      end)
      local tr, tg, tb = .45, .5, .75
      if it.tint == "good" then tr, tg, tb = .3, .75, .4 elseif it.tint == "bad" then tr, tg, tb = .85, .3, .3 end
      do local x, y2, z = tostring(it.title or ""):match("|c%x%x(%x%x)(%x%x)(%x%x)"); if x then tr, tg, tb = tonumber(x, 16) / 255, tonumber(y2, 16) / 255, tonumber(z, 16) / 255 end end      -- 5.0.828: a card takes the colour of its name (a class, an enemy)
      c.bg:SetColorTexture(ns.Theme.C("panel")); W.Grad(c.wash, "H", tr, tg, tb, it.tint == "good" and .34 or .22, tr, tg, tb, 0)
      c.edge:SetColorTexture(tr, tg, tb, 1)
      local left = 9
      if it.icon then
        c.ic:SetTexture(it.icon)
        if it.coords then c.ic:SetTexCoord(it.coords[1], it.coords[2], it.coords[3], it.coords[4]) else c.ic:SetTexCoord(.07, .93, .07, .93) end
        c.ic:Show(); left = 32
      else c.ic:Hide() end
      c.tag:SetText(it.tag or ""); c.tag:SetWidth(0)
      local tagW = it.tag and math.min(200, math.ceil(tonumber(c.tag:GetStringWidth()) or 0) + 8) or 0
      c.tag:SetWidth(math.max(1, tagW))
      c.title:ClearAllPoints(); c.title:SetPoint("TOPLEFT", left, -8); c.title:SetWidth(math.max(40, width - left - tagW - 12)); c.title:SetText(it.title or "")
      local th = math.max(14, math.ceil(tonumber(c.title:GetStringHeight()) or 12))
      local bh = 0
      if it.body then c.body:ClearAllPoints(); c.body:SetPoint("TOPLEFT", left, -(8 + th + 2)); c.body:SetWidth(width - left - 8); c.body:SetText(it.body); c.body:Show(); bh = math.ceil(tonumber(c.body:GetStringHeight()) or 12) + 2 else c.body:Hide() end
      local ch = math.max(it.icon and 30 or 0, 8 + th + bh + 8)
      c:SetSize(width, ch); c:ClearAllPoints(); c:SetPoint("TOPLEFT", 4, -y)
      c:SetScript("OnClick", function() if it.fn then it.fn(); H.Render() end end); c:EnableMouse(it.fn ~= nil); c:Show()
      y = y + ch + 4
    elseif it.k == "bar" then
      nbar = nbar + 1
      local b = rowsPool(f, "bar", nbar, function()
        local fr = CreateFrame("Frame", nil, f.child)
        fr.lab = W.text(fr, "GameFontHighlightSmall", "text"); fr.lab:SetPoint("TOPLEFT", 4, 0); fr.lab:SetJustifyH("LEFT")
        fr.rt = W.text(fr, "GameFontHighlightSmall", "text"); fr.rt:SetPoint("TOPRIGHT", -4, 0); fr.rt:SetJustifyH("RIGHT"); fr.rt:SetTextColor(.62, .64, .7)
        fr.track = fr:CreateTexture(nil, "BACKGROUND"); fr.track:SetColorTexture(.05, .05, .08, 1); fr.gl = fr:CreateTexture(nil, "ARTWORK", nil, 2)      -- a light upper half
        fr.fill = fr:CreateTexture(nil, "ARTWORK"); W.Grad(fr.fill, "H", .2, .3, .62, 1, .45, .65, 1, 1)
        return fr
      end)
      b:SetSize(width, 28); b:ClearAllPoints(); b:SetPoint("TOPLEFT", 4, -y)
      b.lab:SetText(it.t); b.rt:SetText(it.right or "")
      b.track:ClearAllPoints(); b.track:SetPoint("BOTTOMLEFT", 4, 2); b.track:SetSize(width - 8, 8)
      b.fill:ClearAllPoints(); b.fill:SetPoint("BOTTOMLEFT", 4, 2); b.fill:SetSize(math.max(1, (width - 8) * it.frac), 8)
      b.gl:ClearAllPoints(); b.gl:SetPoint("TOPLEFT", b.fill); b.gl:SetSize(math.max(1, (width - 8) * it.frac), 4); W.Grad(b.gl, "V", 1, 1, 1, .03, 1, 1, 1, .22)
      b:Show(); y = y + 32
    elseif it.k == "r" then
      nr = nr + 1
      local r = rowsPool(f, "r", nr, function()
        local b = CreateFrame("Button", nil, f.child)
        b.hl = b:CreateTexture(nil, "HIGHLIGHT"); b.hl:SetAllPoints(); b.hl:SetColorTexture(1, 1, 1, .06)
        b.l = W.text(b, "GameFontHighlightSmall", "text"); b.l:SetPoint("LEFT", 4, 0); b.l:SetJustifyH("LEFT")
        b.r = W.text(b, "GameFontHighlightSmall", "text"); b.r:SetPoint("RIGHT", -4, 0); b.r:SetJustifyH("RIGHT"); b.r:SetTextColor(1, .82, 0)
        return b
      end)
      r.r:SetText(it.right or ""); r.r:SetWidth(0)
      local rw = it.right and math.min(220, math.ceil(tonumber(r.r:GetStringWidth()) or 0) + 8) or 0
      r.l:SetWidth(math.max(40, width - rw - 12)); r.l:SetText(it.t)
      local rh = math.max(18, math.ceil(tonumber(r.l:GetStringHeight()) or 12) + 6)
      r:SetSize(width, rh); r:ClearAllPoints(); r:SetPoint("TOPLEFT", 4, -y)
      r:SetScript("OnClick", function() if it.fn then it.fn(); H.Render() end end); r:EnableMouse(it.fn ~= nil); r:Show()
      W.Dress(r, { i = nr })
      y = y + rh
    elseif it.k == "h" or it.k == "t" then
      nt = nt + 1
      local fs = rowsPool(f, "t", nt, function() local s = W.text(f.child, "GameFontHighlightSmall", "text"); s:SetJustifyH("LEFT"); s:SetWidth(width); return s end)
      fs:ClearAllPoints(); fs:SetPoint("TOPLEFT", 4, -y - (it.k == "h" and 8 or 0)); fs:SetWidth(width)
      fs:SetText(it.k == "h" and ("|cffffd100" .. it.t .. "|r") or ((it.dim and "|cff9a9aa6" or "") .. it.t .. (it.dim and "|r" or ""))); fs:Show()
      local used = (it.k == "h" and 8 or 0) + math.max(14, math.ceil(tonumber(fs:GetStringHeight()) or 12)) + 3
      if it.k == "h" then   -- a thicker line under every section heading
        nhl = nhl + 1
        local ln = rowsPool(f, "hl", nhl, function() local t = f.child:CreateTexture(nil, "ARTWORK"); W.Grad(t, "H", 1, .82, .3, .9, 1, .82, .3, 0); t:SetHeight(2); return t end)
        ln:ClearAllPoints(); ln:SetPoint("TOPLEFT", 4, -(y + used - 1)); ln:SetWidth(width); ln:Show(); used = used + 5
      end
      y = y + used
    elseif it.k == "b" then
      nb = nb + 1
      local b = rowsPool(f, "b", nb, function() return W.Button(f.child, "", nil, width, 20) end)
      b:ClearAllPoints(); b:SetPoint("TOPLEFT", 4, -y); b:SetWidth(width); b:SetLabel(it.t); b:SetScript("OnClick", function() if it.fn then it.fn(); H.Render() end end); b:Show()
      y = y + 24
    end
  end
  f.child:SetHeight(math.min(20000, y + 10)); f.child:SetWidth(width + 8)
  if f.bar and f.thumbSync then f.thumbSync() end
end
function H.Open()
  if not win then
    win = W.New({ key = "history", title = "History", w = 520, h = 520 })
    win.tabs = {}
    for i, t in ipairs(TABS) do
      local b = W.Button(win.body, t.label, function() X.db.sub.history = t.key; X.db.sub.histChar = nil; if win.scroll then win.scroll:SetVerticalScroll(0) end H.Render() end, 118, 20)
      b:SetPoint("TOPLEFT", ((i - 1) % 4) * 122, -math.floor((i - 1) / 4) * 24); win.tabs[i] = b
    end
    local rows = math.ceil(#TABS / 4)
    win.scroll = CreateFrame("ScrollFrame", nil, win.body); win.child = CreateFrame("Frame", nil, win.scroll); win.child:SetSize(480, 100); win.scroll:SetScrollChild(win.child)
    win.scroll:SetPoint("TOPLEFT", 0, -rows * 24 - 4); win.scroll:SetPoint("BOTTOMRIGHT", win.body, "BOTTOMRIGHT", -6, 4)
    win.scroll:EnableMouseWheel(true)
    win.scroll:SetScript("OnMouseWheel", function(s, d) local mx = math.max(0, (tonumber(win.child:GetHeight()) or 0) - (tonumber(s:GetHeight()) or 0)); s:SetVerticalScroll(math.max(0, math.min(mx, s:GetVerticalScroll() - d * 40))) end)
    local track = win.body:CreateTexture(nil, "ARTWORK"); track:SetPoint("TOPRIGHT", win.body, "TOPRIGHT", -1, -rows * 24 - 4); track:SetPoint("BOTTOMRIGHT", win.body, "BOTTOMRIGHT", -1, 4); track:SetWidth(4); track:SetColorTexture(1, 1, 1, .08)
    local thumb = win.body:CreateTexture(nil, "OVERLAY"); thumb:SetWidth(4); thumb:SetColorTexture(.7, .7, .8, .55); win.bar = true
    function win.thumbSync()
      local ch, vh = tonumber(win.child:GetHeight()) or 0, tonumber(win.scroll:GetHeight()) or 0
      if ch <= vh or vh <= 0 then thumb:Hide(); return end
      local th = math.max(20, vh * vh / ch); local pos = (win.scroll:GetVerticalScroll() or 0) / (ch - vh)
      thumb:ClearAllPoints(); thumb:SetPoint("TOPRIGHT", track, "TOPRIGHT", 0, -pos * (vh - th)); thumb:SetHeight(th); thumb:Show()
    end
    win.scroll:SetScript("OnVerticalScroll", function() win.thumbSync() end)
    win:HookScript("OnShow", function() H.Render() end)
  end
  win:Show(); win:Raise(); H.Render()
end
function H.Status()
  local st = store(); local n = 0; for _ in pairs(st.hist) do n = n + 1 end
  local h = S()
  return ("history: %d character(s) stored, imported from 4.6: %s, current character tracked: %s, played %s, kills %d, deaths %d, events registered %s"):format(n, tostring(st.importedFrom or "no"), tostring(h ~= nil), h and dur(h.played) or "-", h and (h.totalKills or 0) or 0, h and (h.totalDeaths or 0) or 0, tostring(ev:IsEventRegistered("PLAYER_DEATH") or ev:IsEventRegistered("PLAYER_DEAD")))
end
function H.Preview() H.Open() end
H.Store = S
-- your kills of and deaths to one enemy player (this character, world PvP), by name: kills, deaths, or nil when never recorded
function H.KD(name)
  if type(name) ~= "string" then return nil end
  local ok, h = pcall(S); if not ok or type(h) ~= "table" or type(h.pvpLog) ~= "table" then return nil end
  local k, d, found = 0, 0, false
  for _, e in pairs(h.pvpLog) do if type(e) == "table" and e.name == name then k = k + (e.kills or 0); d = d + (e.deaths or 0); found = true end end
  if not found then return nil end
  return k, d
end
function H.KDText(name)
  local k, d = H.KD(name); k, d = k or 0, d or 0
  local ratio = d > 0 and ("%.1f"):format(k / d) or (k > 0 and (k .. ".0") or "-")
  local col = k > d and "55e070" or (d > k and "ff6a6a" or "e0d070")
  return ("|cffc8c8c8K/D|r |cff%s%d / %d|r  |cffc8c8c8(%s)|r"):format(col, k, d, ratio), k, d
end
H.Today = function(h) return today(h) end
function H.Mark(name) local h = S(); if h then first(h, name) end end
-- the game may already be past PLAYER_LOGIN when this file loads: start the session now
do local h = S(); if h then lastMoney = tonumber(GetMoney and GetMoney()); zone = zoneNow(); startSession(h); if #h.levels == 0 then h.levels[1] = { level = lvl(), t = now(), played = 0, secs = 0, deaths = 0, gold = 0, zone = zone, start = true } end end end
RN.Mark("Helpers/History")

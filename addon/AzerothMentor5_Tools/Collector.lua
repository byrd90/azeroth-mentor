-- Data collector (ported from the 4.6 Collector, read from the real 4.6 code): quietly writes down what you see while you play so it can be shipped as seed data:
-- mobs (level, zone, rough position, kills, experience), loot (every mob and item), vendors (full stock and prices), trainers, quests, gathering, spells learned at each level,
-- flight paths, profession skill by level. It goes into its own saved file (AzerothMentor5Data: 5.0's own store, same shape as 4.6's AzerothMentorData, which is merged into it read-only so the two addons can never overwrite each other). No character names, no realm, no chat.
-- It is a TESTER tool: it only collects while Debug mode is on (/am5 debug; Dev mode counts too) and its own switch is on, and it listens to nothing otherwise. Hidden (secret) values are skipped, never guessed.
-- Not ported: the read-back helpers 4.6 pages used (MobInfo, DropRate, Sellers, XpAt); 5.0 reads its own shipped data.
local ns = AzerothMentor5NS
local C = {}
ns.Collector = C
local S = ns.Settings
local VERSION = 1
local CAP = { mobs = 4000, loot = 4000, items = 6000, vendors = 600, trainers = 200, quests = 3000, gather = 400, fish = 120, flights = 400 }
local function D() return rawget(_G, "AzerothMentor5Data") end
function C.On() return ns.FeatureOn("collector") and ns.Modules.IsOn("collector") and S.Get("collector", "collect") ~= false end
function C.Set(on) S.Set("collector", "collect", on and true or false); C.Apply() end
S.Define("collector", { { key = "collect", default = true, kind = "check", label = "Collect", tip = "Collect game data (Debug mode). Writes down mobs, loot, vendors, trainers, quests, gathering, spells and flights into AzerothMentor5Data so it can be shipped as seed data. Works while Debug mode (/am5 debug) is on. Send it with /am5 share. No names, no chat.", tab = "Collector" } })
local function str(v) return type(v) == "string" and not (_G.issecretvalue and _G.issecretvalue(v)) and v ~= "" and v or nil end   -- 4.6.113: secret check FIRST (comparing a secret string errored)
local function num(v) return type(v) == "number" and not (_G.issecretvalue and _G.issecretvalue(v)) and v or nil end
local function P(f, ...) if type(f) ~= "function" then return nil end local ok, a, b, c, d, e = pcall(f, ...); if ok then return a, b, c, d, e end end
local function count(t) local n = 0; for _ in pairs(t or {}) do n = n + 1 end return n end
local function myLevel() return num(P(_G.UnitLevel, "player")) or 0 end

-- creature or object id out of a GUID ("Creature-0-1234-0-56-6-00001234AB" -> 6)
local function idOf(guid)
  guid = str(guid); if not guid then return nil end
  local kind, id = guid:match("^(%a+)%-%d+%-%d+%-%d+%-%d+%-(%d+)")
  if kind == "Creature" or kind == "Vehicle" or kind == "GameObject" then return tonumber(id), kind end
end
local function where()
  local CM = _G.C_Map
  local m = CM and CM.GetBestMapForUnit and P(CM.GetBestMapForUnit, "player")
  local x, y
  if m and CM.GetPlayerMapPosition then
    local pos = P(CM.GetPlayerMapPosition, m, "player")
    if type(pos) == "table" and pos.GetXY then x, y = pos:GetXY() end
  end
  x, y = num(x), num(y)
  return num(m), x and math.floor(x * 1000 + .5) or nil, y and math.floor(y * 1000 + .5) or nil   -- 0.1 map percent
end
local function room(tbl, key, cap) if tbl[key] ~= nil then return true end return count(tbl) < cap end

-- ---------- mobs ----------
local lastMob = {}   -- name -> id (to match experience messages)
local seenSession = {}
local function seeMob(unit)
  if not (C.On() and D()) then return end
  if P(_G.UnitExists, unit) ~= true or P(_G.UnitCanAttack, "player", unit) ~= true or P(_G.UnitIsPlayer, unit) == true then return end
  local id, kind = idOf(P(_G.UnitGUID, unit)); if not id or kind == "GameObject" then return end
  local name = str(P(_G.UnitName, unit)); if not name then return end
  lastMob[name] = id
  local lv = num(P(_G.UnitLevel, unit)); if lv and lv < 1 then lv = 99 end
  local m, x, y = where()
  local key = id .. ":" .. tostring(m)
  if seenSession[key] then return end
  seenSession[key] = true
  local mobs = D().mobs
  if not room(mobs, id, CAP.mobs) then return end
  local e = mobs[id] or { n = name, k = 0, z = {} }; mobs[id] = e
  if lv then e.lo = math.min(e.lo or lv, lv); e.hi = math.max(e.hi or lv, lv) end
  e.t = e.t or str(P(_G.UnitCreatureType, unit))
  e.f = e.f or str(P(_G.UnitCreatureFamily, unit))
  e.d = e.d or ((function() local d = num(P(_G.UnitCreatureDisplayID, unit)); return d and d > 0 and d or nil end)())      -- 5.0.289: the face (model) id, so the Dungeon bar can show real boss portraits from shipped data
  local cl = str(P(_G.UnitClassification, unit)); if cl and cl ~= "normal" then e.r = cl end
  if m then
    e.z[m] = (e.z[m] or 0) + 1
    e.p = e.p or {}
    if x and y and #e.p < 6 then
      local near = false
      for _, q in ipairs(e.p) do if q[1] == m and math.abs(q[2] - x) < 30 and math.abs(q[3] - y) < 30 then near = true end end
      if not near then e.p[#e.p + 1] = { m, x, y } end
    end
  end
end

-- ---------- loot, gathering, fishing ----------
local lastGather   -- { kind, node, t }
local GATHER = { ["Mining"] = "mine", ["Herb Gathering"] = "herb", ["Skinning"] = "skin", ["Fishing"] = "fish", ["Opening"] = "open", ["Disarm Trap"] = "open", ["Pick Lock"] = "open", ["Salvaging"] = "open" }
local function itemId(link) link = str(link); return link and tonumber(link:match("item:(%d+)")) end
local function onLoot()
  if not (C.On() and D()) then return end
  local d = D()
  local n = num(P(_G.GetNumLootItems)) or 0
  local seen = {}
  local gather = lastGather and ((_G.GetTime and _G.GetTime() or 0) - lastGather.t) < 15 and lastGather or nil
  local m = where()
  for slot = 1, math.min(n, 40) do
    local link = P(_G.GetLootSlotLink, slot)
    local id = itemId(link)
    if id then
      local q = num(select(3, P(_G.GetLootSlotInfo, slot))) or 1
      local name = str(P(ns.Api.Old.GetItemInfo, id)) or (str(link) and link:match("%[(.-)%]"))
      if room(d.items, id, CAP.items) then local it = d.items[id] or {}; d.items[id] = it; it.n = it.n or name; it.q = it.q or num(select(4, P(ns.Api.Old.GetItemInfo, id))) end
      -- sources of this slot: pairs of (guid, quantity)
      local srcs = { P(_G.GetLootSourceInfo, slot) }
      for i = 1, math.min(#srcs, 12), 2 do
        local sid, kind = idOf(srcs[i])
        if sid and kind ~= "GameObject" then
          local e = d.loot[sid]
          if not e and count(d.loot) < CAP.loot then e = { loots = 0, i = {} }; d.loot[sid] = e end
          if e then
            if not seen[sid] then seen[sid] = true; e.loots = e.loots + 1; local mob = d.mobs[sid]; if mob then mob.k = (mob.k or 0) + 1 end end
            if count(e.i) < 80 or e.i[id] then e.i[id] = (e.i[id] or 0) + (q or 1) end
          end
        end
      end
      if gather then
        if gather.kind == "fish" then
          local f = m and d.fish[m]
          if not f and m and count(d.fish) < CAP.fish then f = {}; d.fish[m] = f end
          if f then f[id] = (f[id] or 0) + (q or 1) end
        else
          local key = gather.kind .. ":" .. (gather.node or "?")
          local g = d.gather[key]
          if not g and count(d.gather) < CAP.gather then g = { n = gather.node, kind = gather.kind, c = 0, i = {}, z = {} }; d.gather[key] = g end
          if g then
            if not g.once then g.c = g.c + 1; g.once = true end
            g.i[id] = (g.i[id] or 0) + (q or 1)
            if m then g.z[m] = (g.z[m] or 0) + 1 end
          end
        end
      end
    end
  end
  if gather then local g = d.gather[gather.kind .. ":" .. (gather.node or "?")]; if g then g.once = nil end end
end

-- ---------- vendors and trainers ----------
local function npcInfo()
  local guid = P(_G.UnitGUID, "npc") or P(_G.UnitGUID, "target")
  local id = idOf(guid); local name = str(P(_G.UnitName, "npc")) or str(P(_G.UnitName, "target"))
  return id, name
end
local function onMerchant()
  if not (C.On() and D()) then return end
  local id, name = npcInfo(); if not id then return end
  local d = D()
  if not room(d.vendors, id, CAP.vendors) then return end
  local n = num(P(_G.GetMerchantNumItems)) or 0
  local v = { n = name, s = {} }
  for i = 1, math.min(n, 150) do
    local link = P(_G.GetMerchantItemLink, i); local iid = itemId(link)
    if iid then
      local price, qty, avail
      local mi = _G.C_MerchantFrame and _G.C_MerchantFrame.GetItemInfo and P(_G.C_MerchantFrame.GetItemInfo, i)
      if type(mi) == "table" then price, qty, avail = mi.price, mi.stackCount, mi.numAvailable
      elseif ns.Api.Old.GetMerchantItemInfo then local _, _, p2, q2, a2 = P(ns.Api.Old.GetMerchantItemInfo, i); price, qty, avail = p2, q2, a2 end
      v.s[iid] = { num(price) or 0, num(qty) or 1, (num(avail) and avail >= 0) and avail or nil }
    end
  end
  if next(v.s) == nil then return end
  v.rep = P(_G.CanMerchantRepair) == true or nil
  local fac = P(_G.UnitFactionGroup, "player"); v.f = fac == "Alliance" and "A" or fac == "Horde" and "H" or nil   -- which side saw it (a Horde player must not be sent to an Alliance repairer)
  local m, x, y = where(); v.m, v.x, v.y = m, x, y
  d.vendors[id] = v
end
local lastTrainer
local function onTrainer()
  if not (C.On() and D()) then return end
  do local g = D(); g.diag = g.diag or {}; g.diag.trainerCalls = (g.diag.trainerCalls or 0) + 1 end
  local id, name = npcInfo(); if not id then return end
  local d = D()
  if not room(d.trainers, id, CAP.trainers) then return end
  local CT = _G.C_Trainer   -- newer clients (and Forever's trainer window) use the C_Trainer table; the old global calls are the fallback
  local n = num(P(CT and CT.GetNumTrainerServices or _G.GetNumTrainerServices)) or 0
  local t = { n = name, s = {} }
  local fInfo = (CT and CT.GetTrainerServiceInfo) or _G.GetTrainerServiceInfo
  local fCost = (CT and CT.GetTrainerServiceCost) or _G.GetTrainerServiceCost
  local fLvl = (CT and CT.GetTrainerServiceLevelReq) or _G.GetTrainerServiceLevelReq
  for i = 1, math.min(n, 150) do
    local sn, rank, cat = P(fInfo, i)
    if type(sn) == "table" then sn, rank, cat = sn.serviceName or sn.name, sn.serviceSubText or sn.rank, sn.serviceType or sn.type end
    if type(rank) == "string" and (rank == "available" or rank == "unavailable" or rank == "used" or rank == "header") then cat, rank = rank, nil end      -- 5.0.757: this game hands the state second, where the rank used to be
    sn = str(sn)
    if sn and cat ~= "header" then t.s[sn .. (str(rank) and (" " .. rank) or "")] = { num(P(fCost, i)) or 0, num(P(fLvl, i)) or 0 } end
  end
  do local g = D(); g.diag = g.diag or {}; g.diag.trainerRows = n; g.diag.trainerId = id; g.diag.trainerKept = next(t.s) ~= nil end
  if next(t.s) == nil then return end   -- the list is often still empty when the window opens: TRAINER_UPDATE calls this again when it fills
  local cnt = 0; for _ in pairs(t.s) do cnt = cnt + 1 end
  if lastTrainer and lastTrainer.id == id and lastTrainer.n == cnt then return end   -- same trainer, same list: nothing new to save
  lastTrainer = { id = id, n = cnt }
  local m, x, y = where(); t.m, t.x, t.y = m, x, y
  d.trainers[id] = t
end

-- ---------- quests ----------
local lastNpc
local function remember() local id, name = npcInfo(); if id then lastNpc = { id = id, n = name } end end
local function onQuest(event, a, b, c)
  if not (C.On() and D()) then return end
  local d = D()
  local qid
  if event == "QUEST_ACCEPTED" then qid = num(b) or num(a) elseif event == "QUEST_TURNED_IN" then qid = num(a) end
  if not qid then return end
  local title = _G.C_QuestLog and _G.C_QuestLog.GetTitleForQuestID and str(P(_G.C_QuestLog.GetTitleForQuestID, qid))
  if not room(d.quests, qid, CAP.quests) then return end
  local q = d.quests[qid] or {}; d.quests[qid] = q
  q.n = q.n or title
  local m, x, y = where()
  if event == "QUEST_ACCEPTED" then q.lv = q.lv or myLevel(); if lastNpc then q.giver = q.giver or lastNpc.id; q.gn = q.gn or lastNpc.n end; q.gm, q.gx, q.gy = q.gm or m, q.gx or x, q.gy or y
  else
    if lastNpc then q.turn = lastNpc.id; q.tn = lastNpc.n end
    q.tm, q.tx, q.ty = m, x, y; q.xp = num(b) or q.xp; q.money = num(c) or q.money; q.done = (q.done or 0) + 1
  end
end

-- ---------- spells by level, professions, flights, experience ----------
local function onSpells()
  if not (C.On() and D()) then return end
  local n = ns.NP; local A = n and n.API
  local names = A and A.KnownNames and A.KnownNames(); if type(names) ~= "table" then return end
  local d = D(); local _, cls = P(_G.UnitClass, "player"); cls = str(cls) or "?"
  d.spells[cls] = d.spells[cls] or { seen = {}, at = {} }
  local S = d.spells[cls]
  local lv = myLevel(); local fresh
  for i = 1, math.min(#names, 400) do
    local nm = names[i]
    if str(nm) and not S.seen[nm] then S.seen[nm] = lv; S.at[lv] = S.at[lv] or {}; table.insert(S.at[lv], nm); fresh = true end
  end
end
local function onSkills()
  if not (C.On() and D()) then return end
  local d = D(); local lv = myLevel()
  if not _G.GetNumSkillLines and _G.GetProfessions and _G.GetProfessionInfo then   -- newer clients have no skill list, only the profession list
    for _, idx in ipairs({ P(_G.GetProfessions) }) do
      if type(idx) == "number" then
        local nm, _, rank, maxr = P(_G.GetProfessionInfo, idx)
        if str(nm) and num(rank) and (num(maxr) or 0) >= 75 then d.prof[nm] = d.prof[nm] or {}; d.prof[nm][lv] = rank end
      end
    end
    return
  end
  local nl = num(P(_G.GetNumSkillLines)) or 0
  for i = 1, math.min(nl, 60) do
    local nm, hdr, _, rank, _, _, maxr = P(_G.GetSkillLineInfo, i)
    if str(nm) and not hdr and num(rank) and (num(maxr) or 0) >= 75 then
      d.prof[nm] = d.prof[nm] or {}; d.prof[nm][lv] = rank
    end
  end
end
local function onTaxi()
  if not (C.On() and D()) then return end
  local d = D(); local n = num(P(_G.NumTaxiNodes)) or 0
  for i = 1, math.min(n, 60) do
    local nm = str(P(_G.TaxiNodeName, i))
    if nm and room(d.flights, nm, CAP.flights) then d.flights[nm] = d.flights[nm] or { P(_G.TaxiNodeGetType, i) } end
  end
end
local function onXp(msg)
  if not (C.On() and D()) then return end
  msg = str(msg); if not msg then return end
  local name, xp = msg:match("^(.-) dies, you gain (%d+) experience")
  if name and lastMob[name] then
    local mob = D().mobs[lastMob[name]]
    if mob then mob.xp = mob.xp or {}; local lv = myLevel(); local cur = mob.xp[lv]; mob.xp[lv] = tonumber(xp) end
  end
end

-- ---------- wiring: events are registered only while collecting ----------
local EVENTS = { "PLAYER_TARGET_CHANGED", "UPDATE_MOUSEOVER_UNIT", "LOOT_OPENED", "MERCHANT_SHOW", "TRAINER_SHOW", "TRAINER_UPDATE", "QUEST_ACCEPTED", "QUEST_TURNED_IN",
  "QUEST_DETAIL", "QUEST_COMPLETE", "QUEST_PROGRESS", "GOSSIP_SHOW", "PLAYER_LEVEL_UP", "SPELLS_CHANGED", "SKILL_LINES_CHANGED", "TAXIMAP_OPENED", "UNIT_SPELLCAST_SENT", "CHAT_MSG_COMBAT_XP_GAIN" }
local waitSpells, waitSkills
local function handle(e, a, b, c, d4)
  if not (D() and C.On()) then return end
  if e == "PLAYER_TARGET_CHANGED" then seeMob("target")
  elseif e == "UPDATE_MOUSEOVER_UNIT" then seeMob("mouseover")
  elseif e == "LOOT_OPENED" then onLoot()
  elseif e == "MERCHANT_SHOW" then onMerchant()
  elseif e == "TRAINER_SHOW" or e == "TRAINER_UPDATE" then ns.Ev.Coalesce("collecttrainer", .5, onTrainer)      -- 5.0.744: the game repeats this event very often (48,811 times in one saved file): one look for each burst
  elseif e == "QUEST_DETAIL" or e == "QUEST_COMPLETE" or e == "QUEST_PROGRESS" or e == "GOSSIP_SHOW" then remember()
  elseif e == "QUEST_ACCEPTED" or e == "QUEST_TURNED_IN" then onQuest(e, a, b, c)
  elseif e == "PLAYER_LEVEL_UP" or e == "SPELLS_CHANGED" then
    if not waitSpells then waitSpells = true; ns.Sched.After(5, function() waitSpells = nil; pcall(onSpells); pcall(onSkills) end) end
  elseif e == "SKILL_LINES_CHANGED" then
    if not waitSkills then waitSkills = true; ns.Sched.After(5, function() waitSkills = nil; pcall(onSkills) end) end
  elseif e == "TAXIMAP_OPENED" then onTaxi()
  elseif e == "UNIT_SPELLCAST_SENT" then
    if a == "player" then
      local spell = _G.C_Spell and C_Spell.GetSpellName and P(C_Spell.GetSpellName, d4) or (ns.Api.Old.GetSpellInfo and P(ns.Api.Old.GetSpellInfo, d4))
      local kind = str(spell) and GATHER[spell]
      if kind then lastGather = { kind = kind, node = str(b) or (kind == "fish" and "fishing") or nil, t = (_G.GetTime and _G.GetTime() or 0) } end
    end
  elseif e == "CHAT_MSG_COMBAT_XP_GAIN" then onXp(a)
  end
end
local active = false
function C.Apply()
  local on = C.On()
  if on and not active then
    active = true
    _G.AzerothMentor5Data = _G.AzerothMentor5Data or {}
    local d = _G.AzerothMentor5Data
    d.id = d.id or ("%d-%d"):format(_G.time and _G.time() or 0, math.random(100000, 999999))   -- the generator merges one saved file once, by this id
    d.v = VERSION; d.game = "forever"
    if _G.GetBuildInfo then d.build = select(2, _G.GetBuildInfo()) end
    for _, k in ipairs({ "mobs", "loot", "items", "vendors", "trainers", "quests", "gather", "fish", "spells", "prof", "flights" }) do d[k] = d[k] or {} end
    for _, e in ipairs(EVENTS) do ns.Ev.On(e, "collector", function(ev, ...) handle(ev, ...) end) end
  elseif not on and active then
    active = false
    for _, e in ipairs(EVENTS) do ns.Ev.Off(e, "collector") end
  end
end
function C.OnLogin() S.OnChange("collector", "collector", C.Apply); C.Apply() end
function C.Reset()
  _G.AzerothMentor5Data = { v = VERSION, game = "forever", id = ("%d-%d"):format(_G.time and _G.time() or 0, math.random(100000, 999999)) }
  for _, k in ipairs({ "mobs", "loot", "items", "vendors", "trainers", "quests", "gather", "fish", "spells", "prof", "flights" }) do _G.AzerothMentor5Data[k] = {} end
end
-- ---------- report ----------
function C.Section()
  local L = { "--- data collector ---" }
  local d = D()
  if not d then L[#L + 1] = "No collector file yet."; return L end
  L[#L + 1] = ("Collector is %s (debug mode %s). Saved in its own store (AzerothMentor5Data), version %s, game %s, build %s. Listening to %d events."):format(C.On() and "ON" or "OFF", ns.DebugMode() and "on" or "off", tostring(d.v), tostring(d.game), tostring(d.build), active and #EVENTS or 0)
  local items = 0; for _, e in pairs(d.loot or {}) do items = items + count(e.i) end
  local stock = 0; for _, v in pairs(d.vendors or {}) do stock = stock + count(v.s) end
  L[#L + 1] = ("  mobs %d | loot sources %d (%d item rows) | items %d | vendors %d (%d stock rows) | trainers %d | quests %d | gather types %d | fishing zones %d | flight points %d"):format(
    count(d.mobs), count(d.loot), items, count(d.items), count(d.vendors), stock, count(d.trainers), count(d.quests), count(d.gather), count(d.fish), count(d.flights))
  local sp = 0; for _, Sx in pairs(d.spells or {}) do sp = sp + count(Sx.seen) end
  local pf = 0; for _, t in pairs(d.prof or {}) do pf = pf + count(t) end
  L[#L + 1] = ("  spells seen %d | profession skill points by level %d"):format(sp, pf)
  return L
end
function C.Report() return table.concat(C.Section(), "\n") end
-- ---------- the stats page: what this install has collected, shown on the Data collector page ----------
local function zoneName(id)
  local CM = _G.C_Map
  local i = CM and CM.GetMapInfo and P(CM.GetMapInfo, tonumber(id))
  return (type(i) == "table" and str(i.name)) or ("zone " .. tostring(id))
end
local function top(list, n, key) table.sort(list, function(a, b) if a[key] ~= b[key] then return a[key] > b[key] end return tostring(a.n) < tostring(b.n) end) local o = {}; for i = 1, math.min(n, #list) do o[i] = list[i] end return o end
function C.Rows()
  local d = D(); local R = {}
  local function head(t) R[#R + 1] = { head = true, a = t } end
  local function row(a, b, tip, icon) R[#R + 1] = { a = a, b = tostring(b), tip = tip and { a, tip } or nil, icon = icon } end
  if not d then
    head("Nothing collected yet")
    R[#R + 1] = { a = "Turn on Debug mode (/am5 debug) and play. Mobs, loot, vendors, trainers, quests, gathering, fishing, spells and flights are written down as you see them." }
    return R
  end
  head(C.On() and "Collecting now" or "Collecting is off")
  if not C.On() then R[#R + 1] = { a = ns.DebugMode() and "Turn on Collect game data in the settings below." or "It only collects while Debug mode is on (/am5 debug).", dim = true } end
  local nMobs, nLoot, nItems, nVend, nTr, nQ, nG, nF, nFl = count(d.mobs), count(d.loot), count(d.items), count(d.vendors), count(d.trainers), count(d.quests), count(d.gather), count(d.fish), count(d.flights)
  local rows = 0; for _, e in pairs(d.loot or {}) do rows = rows + count(e.i) end
  local stock = 0; for _, v in pairs(d.vendors or {}) do stock = stock + count(v.s) end
  local kills, mobsXP = 0, 0; for _, m in pairs(d.mobs or {}) do if (num(m.k) or 0) > 0 then kills = kills + 1 end; if next(m.xp or {}) then mobsXP = mobsXP + 1 end end
  local done = 0; for _, q in pairs(d.quests or {}) do if q.done then done = done + 1 end end
  local sp = 0; for _, Sx in pairs(d.spells or {}) do sp = sp + count(Sx.seen) end
  local pf = 0; for _, t in pairs(d.prof or {}) do pf = pf + count(t) end
  head("What you have collected")
  row("Mobs", nMobs, ("%d you killed, %d with experience values."):format(kills, mobsXP), "Interface\\Icons\\Ability_Hunter_BeastCall")
  row("Loot sources", nLoot, ("%d drop rows: which item came off which mob or chest."):format(rows), "Interface\\Icons\\INV_Misc_Bag_10")
  row("Items seen", nItems, nil, "Interface\\Icons\\INV_Misc_Gem_01")
  row("Vendors", nVend, ("%d stock and price rows."):format(stock), "Interface\\Icons\\INV_Misc_Coin_01")
  row("Trainers", nTr, nil, "Interface\\Icons\\INV_Misc_Book_09")
  row("Quests", nQ, ("%d of them finished by you: giver, turn-in, level and reward."):format(done), "Interface\\Icons\\INV_Misc_Note_01")
  row("Gathering spots", nG, nil, "Interface\\Icons\\INV_Misc_Herb_07")
  row("Fishing zones", nF, nil, "Interface\\Icons\\Trade_Fishing")
  row("Flight points", nFl, nil, "Interface\\Icons\\Ability_Mount_Gryphon_01")
  row("Spells seen at a level", sp, nil, "Interface\\Icons\\INV_Misc_Book_07")
  row("Profession skill points by level", pf, nil, "Interface\\Icons\\Trade_Engraving")
  -- where the mob data comes from
  local zc = {}
  for _, m in pairs(d.mobs or {}) do for z, c in pairs(m.z or {}) do zc[z] = (zc[z] or 0) + (num(c) or 1) end end
  local zl = {}; for z, c in pairs(zc) do zl[#zl + 1] = { n = zoneName(z), c = c } end
  if #zl > 0 then
    head("Zones with the most mob sightings")
    for _, e in ipairs(top(zl, 8, "c")) do row(e.n, e.c) end
    if #zl > 8 then R[#R + 1] = { a = ("+ %d more zones"):format(#zl - 8), dim = true } end
  end
  -- the richest drop tables and vendor stocks
  local dl = {}; for id, e in pairs(d.loot or {}) do local m = d.mobs and d.mobs[id]; dl[#dl + 1] = { n = (m and str(m.n)) or ("source " .. tostring(id)), c = count(e.i), loots = num(e.loots) or 0 } end
  if #dl > 0 then
    head("Biggest drop tables")
    for _, e in ipairs(top(dl, 6, "c")) do row(e.n, e.c .. " items", ("Looted %d times."):format(e.loots)) end
  end
  local vl = {}; for _, v in pairs(d.vendors or {}) do vl[#vl + 1] = { n = str(v.n) or "Vendor", c = count(v.s), z = zoneName(v.m) } end
  if #vl > 0 then
    head("Biggest vendor stocks")
    for _, e in ipairs(top(vl, 6, "c")) do row(e.n, e.c .. " items", e.z) end
  end
  head("Sending it")
  R[#R + 1] = { a = ("Saved file version %s, game %s, build %s. Send it with /am5 share (no character names, no chat)."):format(tostring(d.v), tostring(d.game), tostring(d.build)) }
  return R
end
function C.Preview()
  ns.Preview.Show("collector", "Data collector preview", function(p)
    p:Box(0, 0, 300, 60, .09, .09, .12, .96); p:Text(8, 6, "Collector is ON (dev mode)", 1, 1, 1, 280); p:Text(8, 26, "mobs 812 | vendors 41 | quests 120", .7, .9, .7, 280)
  end)
end
ns.Mark("Tools/Collector")

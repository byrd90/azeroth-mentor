-- Quest items (5.0.680): is a quest item still useful, and to whom? Looks up which quests ask for it (data derived from ForeverDB by Fatedfr, GPL-3.0), checks whether
-- this character has done them, then your other characters, and says so. On another character a card tells what is waiting for it. Advice only: nothing is moved or sold.
-- Each character's finished quests are written down when it logs in and after each turn-in (only the quests that ask for items; a short text per character).
local ns = AzerothMentor5NS
local Q = {}
ns.QuestItems = Q
local S, A = ns.Settings, ns.Api
local CLASS = { WARRIOR = 1, PALADIN = 2, HUNTER = 4, ROGUE = 8, PRIEST = 16, SHAMAN = 64, MAGE = 128, WARLOCK = 256, DRUID = 1024 }
local RACE = { human = 1, orc = 2, dwarf = 4, nightelf = 8, undead = 16, scourge = 16, tauren = 32, gnome = 64, troll = 128 }
local SIDE = { Alliance = 77, Horde = 178 }
local SKILL = { [164] = "Blacksmithing", [165] = "Leatherworking", [171] = "Alchemy", [182] = "Herbalism", [185] = "Cooking", [186] = "Mining", [197] = "Tailoring", [202] = "Engineering", [333] = "Enchanting", [356] = "Fishing", [393] = "Skinning", [129] = "First Aid" }
local function has(mask, bits) if not mask or mask == 0 then return true end if not bits then return true end if _G.bit and _G.bit.band then return _G.bit.band(mask, bits) ~= 0 end return true end
local function data() local F = ns.FDB; local D = F and F.Db(); local i = D and D.qitem; if i then return i, D.qreq end end
function Q.QuestsFor(id) local i, r = data(); local l = i and i[id]; if not l then return nil end return l, r end
local function guid() local g = A.Safe(_G.UnitGUID, "player"); return type(g) == "string" and not A.IsSecret(g) and g or nil end
local function realm(g) return type(g) == "string" and g:match("^Player%-(%d+)%-") end
local function store() AzerothMentor5DB.m = AzerothMentor5DB.m or {}; local d = AzerothMentor5DB.m.questDone; if type(d) ~= "table" then d = {}; AzerothMentor5DB.m.questDone = d end return d end
local function isDone(q)
  local L = _G.C_QuestLog; local f = (L and L.IsQuestFlaggedCompleted) or _G.IsQuestFlaggedCompleted
  return f and A.Yes(f, q) or false
end
local function inLog(q) local L = _G.C_QuestLog; if L and L.IsOnQuest then return A.Yes(L.IsOnQuest, q) end return false end

-- ---------- this character's finished quests ----------
function Q.Record()
  local g = guid(); if not g or A.InCombat() then return end
  local all, L = nil, _G.C_QuestLog
  if L and L.GetAllCompletedQuestIDs then all = A.Safe(L.GetAllCompletedQuestIDs) end
  if type(all) ~= "table" and _G.GetQuestsCompleted then local t = A.Safe(_G.GetQuestsCompleted); if type(t) == "table" then all = {}; for q, v in pairs(t) do if v then all[#all + 1] = q end end end end
  if type(all) ~= "table" then return end
  local _, req = data(); if not req then return end
  local o = {}; for _, q in ipairs(all) do if type(q) == "number" and req[q] then o[#o + 1] = q end end
  table.sort(o)
  store()[g] = { s = "," .. table.concat(o, ",") .. ",", n = #o, t = _G.time and _G.time() or 0 }
end

-- ---------- who is who ----------
-- { me, name, class (key), level, side, race bits, done(q) -> true / false / nil (not known yet) }
local function mine()
  local P = ns.State.Player()
  local _, rf = A.Safe(_G.UnitRace, "player")
  return { me = true, g = guid(), name = P.name or "You", class = P.classKey, level = tonumber(P.level) or 1, side = A.Safe(_G.UnitFactionGroup, "player"), race = type(rf) == "string" and RACE[rf:lower()] or nil,
    profs = ns.State.Professions and ns.State.Professions() or nil, done = isDone }
end
local function others()
  local me, out = guid(), {}
  for g, a in pairs(AzerothMentor5DB.alts or {}) do
    if g ~= me and type(a) == "table" and a.classKey and realm(g) == realm(me) then
      local v = type(AzerothMentor5DB.altsv) == "table" and AzerothMentor5DB.altsv[g] or {}
      local d = store()[g]
      out[#out + 1] = { g = g, name = a.name or "?", class = a.classKey, level = tonumber(v.level) or tonumber(a.level) or 1, side = v.faction, race = type(v.race) == "string" and RACE[(v.race:lower():gsub("[^a-z]", ""))] or nil,
        profs = type(v.profs) == "table" and v.profs or a.trades, done = function(q) if not d then return nil end return d.s:find("," .. q .. ",", 1, true) ~= nil end }
    end
  end
  return out
end
Q.Others = others
-- could this character ever do the quest?
local function fits(r, c)
  if r[8]:find("x", 1, true) then return false end
  if r[4] >= 4294967296 and r[4] % 256 == 0 then if c.race then return false end      -- only the Skyborne (a race the list above does not know)
  elseif not has(r[4], c.race or SIDE[c.side or ""]) then return false end
  if not has(r[5], CLASS[c.class or ""]) then return false end
  if r[6] > 0 and SKILL[r[6]] and type(c.profs) == "table" and c.profs[SKILL[r[6]]] == nil then return false end
  return true
end
-- finished: this quest, or one of the quests that shut it out (you can only do one of them); a repeatable quest is never finished
local function finished(q, r, c)
  if r[8]:find("r", 1, true) then return false end
  local d = c.done(q); if d then return true end
  if r[9] then for _, x in ipairs(r[9]) do if x ~= q and c.done(x) then return true end end end
  if d == nil then return nil end
  return false
end
local function when(r) return (r[8]:find("d", 1, true) and ", at the Darkmoon Faire") or (r[8]:find("e", 1, true) and ", only during its event") or "" end
local function who(c) local k = _G.LOCALIZED_CLASS_NAMES_MALE and _G.LOCALIZED_CLASS_NAMES_MALE[c.class] or (c.class:sub(1, 1) .. c.class:sub(2):lower()); return ns.Api.ClassText(("%s (%s %d)"):format(c.name, k, c.level), c.class) end
local function giver(q)
  local F = ns.FDB; local D = F and F.Db(); local g = D and D.qg and D.qg[q] and D.qg[q][1]; local id = type(g) == "string" and tonumber(g:match("^c(%d+)"))
  local n = id and D.npc and D.npc[id]; return type(n) == "table" and type(n[1]) == "string" and n[1] or nil
end

-- the best open quest for one character: quest id, its row, and how far away it is (0 = can do it now)
local function open(list, req, c)
  local bq, br, bs, unsure
  for _, q in ipairs(list) do
    local r = req[q]
    if r and fits(r, c) then
      local f = finished(q, r, c)
      if f ~= true then
        local s = (c.level >= r[3]) and 0 or (r[3] - c.level)
        if not bs or s < bs then bq, br, bs, unsure = q, r, s, f == nil end
      end
    end
  end
  return bq, br, bs, unsure
end

-- the advice for one item: { group, text, conf, source } or nil (no quest known)
function Q.Advice(id, bound)
  local list, req = Q.QuestsFor(id); if not list or not req then return nil end
  local me = mine()
  local q, r, s = open(list, req, me)
  if q then
    local g = giver(q)
    local t = ("Keep it. You can still do \"%s\"%s%s%s."):format(r[1], s > 0 and (" at level " .. r[3]) or "", g and (" (from " .. g .. ")") or "", when(r))
    if r[8]:find("r", 1, true) then t = t .. " It can be handed in again and again." end
    return { group = "keep", text = t, conf = 3, source = "quest data and your finished quests", quest = q, title = r[1], lv = r[3], away = s, giver = g }
  end
  local live, did, dead
  for _, x in ipairs(list) do local e = req[x]; if e then if e[8]:find("x", 1, true) then dead = dead or e else live = live or e; if me.done(x) then did = did or e end end end end
  if not live then
    if not dead then return nil end
    return { group = "vendor", text = ("Sell it. Its quest, \"%s\"%s, is not in WoW Forever right now."):format(dead[1], dead[8]:find("d", 1, true) and " at the Darkmoon Faire" or ""), conf = 2, source = "quest data" }
  end
  local why = did and ("You finished \"" .. did[1] .. "\".") or ("\"" .. live[1] .. "\" is not for your class, race or side.")
  if bound ~= false then
    return { group = "vendor", text = why .. " It is bound to you, so nobody else can use it: you can let it go.", conf = 2, source = "quest data and your finished quests" }
  end
  local best, bq, bs, bu
  for _, c in ipairs(others()) do
    if not (c.side and me.side) or c.side == me.side then
      local x, e, d, u = open(list, req, c)
      if x then
        local score = d * 10 + (u and 5 or 0) + math.abs(c.level - math.max(e[2], e[3])) / 100
        if not bs or score < bs then best, bq, bs, bu = c, e, score, u end
      end
    end
  end
  if best then
    local t = ("%s Mail it to %s for \"%s\"%s%s."):format(why, who(best), bq[1], best.level < bq[3] and (" at level " .. bq[3]) or "", when(bq))
    if bu then t = t .. " Mentor learns what that character finished the next time it logs in." end
    return { group = "keep", text = t, conf = bu and 2 or 3, source = "your characters", alt = best }
  end
  return { group = "keep", text = why .. (" None of your characters needs it. Save it in the bank for a new one (\"%s\", level %d), or sell it."):format(live[1], math.max(1, live[3])), conf = 2, source = "your characters" }
end

-- ---------- 5.0.843: where a quest item stands on this character (the smart bags sort by it) ----------
-- -> { k = "turnin" | "working" | "start" | "next" | "later" | "alt" | "vendor" | "toss" | "spare" | "unsure", quest, text, n, m, g (the alt), lv } or nil when no quest wants it
-- log: the list of ns.Verdict.LogQuests(), read once for all items. Items that are not quest items are only looked up in your quest log.
function Q.State(rec, info, bound, log)
  local isQ = info and info.classID == 12
  local nm = info and info.name and info.name:lower()
  local function onQuest(q, o)
    local n, m = nil, nil; if o then n, m = o:match("(%d+)%s*/%s*(%d+)") end
    return { k = q.ready and "turnin" or "working", qid = q.qid, quest = q.title, n = tonumber(n), m = tonumber(m), text = q.ready and "Ready to turn in." or "For a quest you are on." }
  end
  if nm and nm ~= "" then for _, q in ipairs(log or {}) do for _, o in ipairs(q.objs) do if o:lower():find(nm, 1, true) then return onQuest(q, o) end end end end
  local byId = {}; for _, q in ipairs(log or {}) do byId[q.qid] = q end
  local CC = _G.C_Container; local f = (CC and CC.GetContainerItemQuestInfo) or _G.GetContainerItemQuestInfo
  local ci = f and rec.bag and A.Safe(f, rec.bag, rec.slot); local qid = type(ci) == "table" and tonumber(ci.questID) or nil
  if qid and qid > 0 then
    if byId[qid] then return onQuest(byId[qid]) end
    if not isDone(qid) then
      local L = _G.C_QuestLog; local t = L and L.GetTitleForQuestID and A.Str(A.Safe(L.GetTitleForQuestID, qid))
      return { k = "start", qid = qid, quest = t ~= "" and t or nil, text = "Right-click it: it starts a quest." }
    end
  end
  if not isQ then return nil end
  for _, x in ipairs(Q.QuestsFor(rec.id) or {}) do if byId[x] then return onQuest(byId[x]) end end
  local a = Q.Advice(rec.id, bound)
  if not a then return { k = "unsure", text = "No quest Mentor knows asks for it." } end
  if a.quest then return { k = (a.away or 0) > 0 and "later" or "next", qid = a.quest, quest = a.title, text = a.text, lv = a.lv, giver = a.giver } end
  if a.alt then return { k = "alt", g = a.alt.g, text = a.text } end
  if a.group == "vendor" then return { k = (info.sell or 0) > 0 and not rec.noValue and "vendor" or bound == true and "toss" or "unsure", text = a.text } end
  return { k = "spare", text = a.text }
end

-- ---------- the card on the character that needs it ----------
-- items on your other characters, or in your own bank or mail, for a quest this character is on or can take now
function Q.Waiting()
  local me, rows = mine(), {}; Q.pending = nil
  local inv = AzerothMentor5DB.inv; if type(inv) ~= "table" or not me.g then return rows end
  local inst = (_G.C_Item and _G.C_Item.GetItemInfoInstant) or ns.Api.Old.GetItemInfoInstant; if not inst then return rows end
  local at = {}
  for g, r in pairs(inv) do
    if type(r) == "table" and realm(g) == realm(me.g) and (g == me.g or not r.faction or not me.side or r.faction == me.side) then
      for _, p in ipairs(g == me.g and { "bank", "mail" } or { "bags", "bank", "mail" }) do
        for id, n in pairs(type(r[p]) == "table" and r[p] or {}) do
          local _, _, _, _, _, cid = A.Safe(inst, id)
          if cid == 12 then at[id] = at[id] or {}; at[id][#at[id] + 1] = { name = g == me.g and "Your" or r.name or "?", mine = g == me.g, class = r.class, p = p, n = n } end
        end
      end
    end
  end
  if not next(at) then return rows end
  local own = inv[me.g] and inv[me.g].bags or {}
  for id, l in pairs(at) do
    local list, req = Q.QuestsFor(id)
    if list and not own[id] then
      local q, r, s = open(list, req, me)
      for _, x in ipairs(list) do if req[x] and inLog(x) then q, r, s = x, req[x], 0 end end
      -- soulbound items on another character cannot come over: only ones the game says can be traded
      local bind = select(14, A.Safe(_G.C_Item and _G.C_Item.GetItemInfo or ns.Api.Old.GetItemInfo, id))
      if bind == nil and q and s == 0 then Q.pending = true; if _G.C_Item and _G.C_Item.RequestLoadItemDataByID then pcall(_G.C_Item.RequestLoadItemDataByID, id) end end      -- the game has not sent this item yet
      for _, e in ipairs(l) do
        if q and s == 0 and (e.mine or bind == 0 or bind == 2 or bind == 3) then rows[#rows + 1] = { id = id, q = q, quest = r[1], log = inLog(q), giver = giver(q), at = e, lv = r[2] } end
      end
    end
  end
  table.sort(rows, function(a, b) if a.log ~= b.log then return a.log end if a.quest ~= b.quest then return a.quest < b.quest end return a.id < b.id end)
  while #rows > 8 do rows[#rows] = nil end
  return rows
end
function Q.Card(force)
  if not ns.Modules.IsOn("items") or A.InCombat() or (not force and not S.Get("items", "questWait")) then return end
  local rows = Q.Waiting()
  if Q.pending and (Q.tries or 0) < 3 then Q.tries = (Q.tries or 0) + 1; ns.Sched.After(10, function() Q.Card(force) end) end
  if #rows == 0 and not force then ns.Dock.Hide("questwait"); return end
  local out = {}
  for i, r in ipairs(rows) do
    local info = A.ItemInfo("item:" .. r.id) or {}
    local place = ({ bags = "bags", bank = "bank", mail = "mailbox" })[r.at.p]
    local from = r.at.mine and ("Your " .. place) or (r.at.name .. " " .. ((_G.LOCALIZED_CLASS_NAMES_MALE and r.at.class and _G.LOCALIZED_CLASS_NAMES_MALE[r.at.class]) or r.at.class or "") .. ", " .. place)
    out[i] = { type = "item", icon = info.icon or "Interface\\Icons\\INV_Misc_QuestionMark", text = ("%s x%d  |cff9a9a9a%s|r"):format(info.name or ("Item " .. r.id), r.at.n, from),
      tip = { info.name or "Quest item", ("For \"%s\"%s."):format(r.quest, r.log and ", in your quest log" or r.giver and (", from " .. r.giver) or ""), r.at.mine and ("It is in your own " .. place .. ".") or ("Log in to " .. r.at.name .. " and mail it to this character.") } }
  end
  if #out == 0 then out[1] = { type = "item", text = "Nothing is waiting for this character." } end
  ns.Dock.Show("questwait", { title = "Waiting", icon = "Interface\\Icons\\INV_Misc_Bag_10_Green", w = 340, rows = out, lineTypes = { { key = "item", label = "Items" } },
    tip = "Quest items your other characters (or your own bank and mail) hold for quests this character can do now. Right-click to snooze." })
  return rows
end
local function look() ns.Ev.Coalesce("questwait", 6, function() if A.InCombat() then ns.Sched.After(30, function() Q.Card() end) else Q.Card() end end) end
function Q.OnEvent(e)
  if e == "QUEST_TURNED_IN" then ns.Ev.Coalesce("questdone", 5, Q.Record) else look() end
end
ns.Ev.Login("questitems", function()
  if not ns.Modules.IsOn("items") then return end
  ns.Ev.On("QUEST_TURNED_IN", "questitems", Q.OnEvent); ns.Ev.On("QUEST_ACCEPTED", "questitems", Q.OnEvent); ns.Ev.On("PLAYER_LEVEL_UP", "questitems", Q.OnEvent)
  ns.Sched.After(20, function() Q.Record(); if S.Get("items", "questWait") then Q.Card() end end)
end)
-- ---------- 5.0.850: where a quest is handed in (hold Shift on its item) ----------
local function zone(id) local i = id and _G.C_Map and _G.C_Map.GetMapInfo and A.Safe(_G.C_Map.GetMapInfo, id); return type(i) == "table" and A.Str(i.name) or nil end
local function spot(D, key)      -- "c2277" -> name, zone, x, y, map
  local kind, id = key:match("^([co])(%d+)$"); if not id then return nil end
  local nm; if kind == "c" then local n = D.npc and D.npc[tonumber(id)]; nm = type(n) == "table" and n[1] or nil else nm = ns.FDB.ObjName(id) end
  local here = A.Num(A.Safe(_G.C_Map and _G.C_Map.GetBestMapForUnit, "player")); local pts = D.spm and D.spm[key]
  if type(pts) == "table" and here and type(pts[here]) == "table" and pts[here][1] then return nm, zone(here), pts[here][1] / 10, pts[here][2] / 10, here end
  local m, x, y = ns.FDB.Where(kind, id); if m then return nm, zone(m), x, y, m end
  local s = D.qpos and D.qpos[key]; local i, wx, wy = tostring(s or ""):match("^(%d+):(%-?%d+),(%-?%d+)")      -- only its place in the world is known: the game turns that into a zone and a spot
  if i and _G.C_Map and _G.C_Map.GetMapPosFromWorldPos and _G.CreateVector2D then
    local m2, v = A.Safe(_G.C_Map.GetMapPosFromWorldPos, tonumber(i), _G.CreateVector2D(tonumber(wx), tonumber(wy))); m2 = A.Num(m2)
    if m2 and v and v.GetXY then local ok, a, b = pcall(v.GetXY, v); if ok and A.Num(a) and A.Num(b) then return nm, zone(m2), a * 100, b * 100, m2 end end
  end
  for _, e in pairs(ns.Seed and ns.Seed.quests or {}) do      -- or where somebody met it before
    if e.turn == tonumber(id) and e.tm and e.tx then return nm or e.tn, zone(e.tm), e.tx / 10, e.ty / 10, e.tm elseif e.giver == tonumber(id) and e.gm and e.gx then return nm or e.gn, zone(e.gm), e.gx / 10, e.gy / 10, e.gm end
  end
  return nm
end
-- -> { { name, zone, x, y, here } }, or nil while the quest data is not in memory yet ("wait"), or an empty list when nobody knows
function Q.TurnIn(qid)
  local F = ns.FDB; if not F then return {} end
  if not F.Have("qx", "spm", "npc") then
    if F.Mode and F.Mode() == "off" then return {} end
    if not Q.asked then Q.asked = true; F.Need({ "npc", "qx", "spm" }, function(ok) Q.asked = ok and true or nil; local T = ns.ItemTip; if ok and T and T.Rebuild and _G.GameTooltip and _G.GameTooltip:IsShown() then T.Rebuild(_G.GameTooltip) end end) end
    return nil
  end
  local D = F.Db(); local s = D.qx and D.qx[qid]; if type(s) ~= "string" then return {} end
  local n, E = 0, nil; for c in (s .. "\t"):gmatch("(.-)\t") do n = n + 1; if n == 10 then E = c; break end end
  local out = {}; for key in tostring(E or ""):gmatch("[co]%d+") do local nm, z, x, y, m = spot(D, key); if nm or z then out[#out + 1] = { name = nm or "?", zone = z, x = x, y = y, map = m } end end
  local here = A.Num(A.Safe(_G.C_Map and _G.C_Map.GetBestMapForUnit, "player")); table.sort(out, function(a, b) if (a.map == here) ~= (b.map == here) then return a.map == here end return a.name < b.name end)
  return out
end
ns.Tips.Add("item", "questwhere", function(tt, data, out)
  if not ns.Modules.IsOn("items") or S.Get("items", "questWhere") == false then return end
  local link = data and data.link; if type(link) ~= "string" then return end
  local id = tonumber(link:match("item:(%d+)")); local info = id and A.ItemInfo(link); if not info or (info.classID ~= 12 and not Q.QuestsFor(id)) then return end
  local st = Q.State({ id = id, link = link }, info, nil, ns.Verdict.LogQuests()); if not st or not st.qid then return end
  if not (_G.IsShiftKeyDown and _G.IsShiftKeyDown()) then out.turnin = true; if not (ns.ItemTip and ns.ItemTip.CleanOn and ns.ItemTip.CleanOn()) then ns.Tips.Small(out, "Shift: where to turn it in", .45, .85, .5) end return end
  local n0 = #out
  local l = Q.TurnIn(st.qid)
  local function done() for i = n0 + 1, #out do out[i].where = true end end
  if l == nil then ns.Tips.Line(out, "Turn in: reading the quest data...", nil, .6, .65, .7); done(); return end
  if #l == 0 then ns.Tips.Line(out, "Turn in: not in the quest data.", nil, .6, .65, .7); done(); return end
  for i = 1, math.min(3, #l) do local e = l[i]
    ns.Tips.Line(out, (i == 1 and "Turn in: " or "Or: ") .. e.name, nil, .4, 1, .5)
    if e.zone then ns.Tips.Line(out, "  " .. e.zone .. (e.x and e.y and (" (%.0f, %.0f)"):format(e.x, e.y) or ""), nil, .85, .88, .95) end
  end
  done()
end, 12)
ns.Mark("Items/QuestItems")

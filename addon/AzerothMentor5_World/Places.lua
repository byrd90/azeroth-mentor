-- Places: banks, auction houses, flight masters, inns, mailboxes, stable masters, spirit healers, battlemasters, repair vendors, your class trainer and class quests near you,
-- with a "lead me there" arrow. Nothing runs until you open the list or start an arrow; the arrow updates ten times a second only while it is on screen.
-- Position APIs return nothing inside instances; then the arrow says so. Data: PlacesData.lua (moved in from 4.6).
local ns = AzerothMentor5NS
local P = {}
ns.Places = P
local S, A, W = ns.Settings, ns.Api, ns.Window
local I = "Interface\\Icons\\"
local PD = setmetatable({}, { __index = function(_, k) ns.Load("pd"); return (ns.PD or {})[k] end })   -- the position data lives in its own folder and loads the first time a position is needed
local function say(t) ns.Say(t) end

-- ================= where you are =================
local function num(v) return type(v) == "number" and not A.IsSecret(v) and v or nil end
local mtypes = {}
function P.MapType(m)   -- 2 = continent, 3 = zone; kept, a map never changes its kind
  local t = mtypes[m]; if t then return t end
  local mi = _G.C_Map and C_Map.GetMapInfo and A.Safe(C_Map.GetMapInfo, m); t = type(mi) == "table" and num(mi.mapType) or nil
  mtypes[m] = t; return t
end
function P.Here()   -- map, x, y (percent)
  local CM = _G.C_Map
  if not (CM and CM.GetBestMapForUnit and CM.GetPlayerMapPosition) then return nil end
  local m = num(A.Safe(CM.GetBestMapForUnit, "player")); if not m then return nil end
  local pos = A.Safe(CM.GetPlayerMapPosition, m, "player")
  if type(pos) ~= "table" or not pos.GetXY then return m end
  local ok, x, y = pcall(pos.GetXY, pos); x, y = ok and num(x), ok and num(y)
  if not (x and y) or (x == 0 and y == 0) then return m end
  -- 5.0.722: at some spots (The Darkened Bank in Duskwood) the game only names the continent. The zone under you is looked up then, with your spot in it.
  if P.MapType(m) == 2 and CM.GetMapInfoAtPosition and CM.GetMapRectOnMap then
    local z = A.Safe(CM.GetMapInfoAtPosition, m, x, y); local zid = type(z) == "table" and num(z.mapID)
    if zid and zid ~= m and P.MapType(zid) == 3 then
      local ok2, l, r, t, b = pcall(CM.GetMapRectOnMap, zid, m); l, r, t, b = ok2 and num(l), ok2 and num(r), ok2 and num(t), ok2 and num(b)
      if l and r and t and b and r > l and b > t then return zid, (x - l) / (r - l) * 100, (y - t) / (b - t) * 100 end
    end
  end
  return m, x * 100, y * 100
end
local sizes = {}
local function mapSize(m)
  if sizes[m] then return sizes[m][1], sizes[m][2] end
  local w, h
  if _G.C_Map and C_Map.GetMapWorldSize then w, h = A.Safe(C_Map.GetMapWorldSize, m) end
  if not (num(w) and num(h) and w > 0 and h > 0) then w, h = 1500, 1000 end
  sizes[m] = { w, h }; return w, h
end
-- yards and bearing (radians clockwise from north) from (x1,y1) to (x2,y2) on map m
function P.Vector(m, x1, y1, x2, y2)
  local w, h = mapSize(m)
  local dx, dy = (x2 - x1) / 100 * w, (y2 - y1) / 100 * h
  return math.sqrt(dx * dx + dy * dy), math.atan2(dx, -dy)
end

function P.UnitPos(unit, map)
  if not (_G.C_Map and C_Map.GetPlayerMapPosition) then return nil end
  local pos = A.Safe(C_Map.GetPlayerMapPosition, map, unit)
  if type(pos) ~= "table" or not pos.GetXY then return nil end
  local ok, x, y = pcall(pos.GetXY, pos); x, y = ok and num(x), ok and num(y)
  if not (x and y) or (x == 0 and y == 0) then return nil end
  return x * 100, y * 100
end
-- party and raid members other than you, as unit tokens
local function groupUnits()
  local out, n = {}, 0
  local raid = A.Yes(_G.IsInRaid)
  n = num(A.Safe(_G.GetNumGroupMembers)) or 0
  for i = 1, raid and n or math.max(0, n - 1) do out[#out + 1] = (raid and "raid" or "party") .. i end
  return out
end
-- the nearest member of your group on this map: unit, yards
function P.NearestMember()
  local m, px, py = P.Here(); if not (m and px) then return nil end
  local best, bd
  for _, u in ipairs(groupUnits()) do
    if A.Yes(_G.UnitExists, u) and not A.Yes(_G.UnitIsUnit, u, "player") then
      local x, y = P.UnitPos(u, m)
      if x then local d = P.Vector(m, px, py, x, y); if not bd or d < bd then best, bd = u, d end end
    end
  end
  return best, bd
end
-- ================= the arrow =================
local ar
local function cfgAr() AzerothMentor5DB.m = AzerothMentor5DB.m or {}; local d = AzerothMentor5DB.m.places or {}; AzerothMentor5DB.m.places = d; return d end
local function setText(txt) if ar then ar.dist:SetText(S.Get("places", "p_ydist") ~= false and txt or "") end end
function P.Pin(spec)
  if S.Get("places", "pin") == false or not spec.map then return end
  local CM, UP = _G.C_Map, _G.UiMapPoint
  if not (CM and CM.SetUserWaypoint and UP and UP.CreateFromCoordinates) then return end
  local x, y = spec.get(spec.map); if not (num(x) and num(y)) then return end
  local pt = A.Safe(UP.CreateFromCoordinates, spec.map, x / 100, y / 100); if type(pt) ~= "table" then return end
  if not pcall(CM.SetUserWaypoint, pt) then return end
  P.pinned = true
  local ST = _G.C_SuperTrack; if ST and ST.SetSuperTrackedUserWaypoint then pcall(ST.SetSuperTrackedUserWaypoint, true) end
end
function P.Unpin() if not P.pinned then return end P.pinned = nil; if _G.C_Map and C_Map.ClearUserWaypoint then pcall(C_Map.ClearUserWaypoint) end end
function P.Stop() P.spec = nil; P.Unpin(); ns.Sched.Stop("placesarrow"); if ar then ar.arrived = nil; ar:Hide() end end
local function tick()
  local sp = P.spec; if not (sp and ar) then return end
  local m, px, py = P.Here()
  if not (m and px) then setText("Position is hidden here"); return end
  if sp.map and sp.map ~= m then setText("Not in this zone"); return end
  local tx, ty = sp.get(m); if not tx then setText("Can't find it"); return end
  local yd, bearing = P.Vector(m, px, py, tx, ty)
  local facing = num(A.Safe(_G.GetPlayerFacing)) or 0
  if ar.tex.SetRotation then ar.tex:SetRotation(-bearing - facing) end
  if yd < 12 and not sp.party then
    setText("You are here!"); ar.arrived = ar.arrived or A.Now()
    if A.Now() - ar.arrived > 6 then P.Stop() end
  else ar.arrived = nil; setText(("%d yards"):format(math.floor(yd))) end
end
-- the arrow's look (ported from the 4.6 arrow settings): colour (or the class colour of the member it points to), size, text size, outline, text colour
P.COLORS = { { "white", "White" }, { "accent", "Mentor colour" }, { "class", "Class colour" }, { "gold", "Gold" }, { "green", "Green" }, { "red", "Red" }, { "orange", "Orange" }, { "blue", "Blue" }, { "pink", "Pink" }, { "grey", "Grey" } }
local RGBS = { white = { 1, 1, 1 }, gold = { 1, .82, 0 }, green = { .3, 1, .3 }, red = { 1, .3, .3 }, orange = { 1, .55, .1 }, blue = { .35, .65, 1 }, pink = { 1, .5, .8 }, grey = { .7, .7, .7 }, accent = { 1, .6, .82 } }
function P.RGB(col, unit)
  if col == "class" and unit then
    local _, cls = A.Safe(_G.UnitClass, unit)
    local cc = type(cls) == "string" and _G.RAID_CLASS_COLORS and _G.RAID_CLASS_COLORS[cls]
    if type(cc) == "table" and type(cc.r) == "number" then return { cc.r, cc.g, cc.b } end
  end
  return RGBS[col] or RGBS.white
end
function P.Outline() local o = S.Get("places", "p_outline"); return o == "none" and "" or o == "thick" and "THICKOUTLINE" or "OUTLINE" end
function P.Style()
  if not ar then return end
  local unit = P.spec and P.spec.unit
  local rgb = P.RGB(S.Get("places", "p_color"), unit)
  local tc = S.Get("places", "p_tcolor"); local trgb = (tc and tc ~= "same") and P.RGB(tc, unit) or nil
  local asz, ts, ol = tonumber(S.Get("places", "p_size")) or 52, tonumber(S.Get("places", "p_text")) or 12, P.Outline()
  ar.tex:SetVertexColor(rgb[1], rgb[2], rgb[3]); ar.tex:SetSize(asz, asz)
  local font = _G.STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
  ar.label:SetFont(font, ts, ol); ar.dist:SetFont(font, ts + 1, ol)
  local lc, dc = trgb or rgb, trgb or { 1, 1, 1 }
  ar.label:SetTextColor(lc[1], lc[2], lc[3]); ar.dist:SetTextColor(dc[1], dc[2], dc[3])
  ar:SetWidth(math.max(200, asz + 90)); ar.fullH = asz + 62 + ts; ar:Apply()
end
function P.Lead(spec)   -- spec = { label =, map =, get = function() return x, y end }
  P.Unpin(); pcall(P.Pin, spec); P.spec = spec
  if not ar then
    ar = W.New({ key = "arrow", title = "Arrow", w = 200, h = 120 })
    ar.tex = ar.body:CreateTexture(nil, "ARTWORK"); ar.tex:SetTexture("Interface\\AddOns\\AzerothMentor5_World\\arrow.tga"); ar.tex:SetSize(52, 52); ar.tex:SetPoint("TOP", 0, -2)
    ar.label = ar.body:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall"); ar.label:SetPoint("TOP", ar.tex, "BOTTOM", 0, -4); ar.label:SetWidth(150)
    ar.dist = ar.body:CreateFontString(nil, "OVERLAY", "GameFontHighlight"); ar.dist:SetPoint("TOP", ar.label, "BOTTOM", 0, -2)
    ar.close:SetScript("OnClick", function() P.Stop() end)
    S.OnChange("places", "arrowstyle", function() P.Style() end)
    W.Tip(ar.tex, "Lead me there", "Points at the place you picked. Close this window to stop. The game's own map pin is set too (Settings).", "ANCHOR_RIGHT")
  end
  ar.label:SetText(spec.label or "Destination"); ar.label:SetShown(S.Get("places", "p_name") ~= false); P.Style(); ar:Show(); tick()
  ns.Sched.Every("placesarrow", 0.1, tick, function() return ar and ar:IsShown() and P.spec ~= nil end)
end

-- ================= the list: built-in + learned + the world list =================
local boundsCache, orient = {}, nil
local function mapBounds(m)
  if boundsCache[m] ~= nil then return boundsCache[m] or nil end
  boundsCache[m] = false
  if not (_G.C_Map and C_Map.GetWorldPosFromMapPos and _G.CreateVector2D) then return nil end
  local ok, inst, center, tl = pcall(function()
    local i1, c = C_Map.GetWorldPosFromMapPos(m, CreateVector2D(.5, .5))
    local _, t = C_Map.GetWorldPosFromMapPos(m, CreateVector2D(0, 0))
    return i1, c, t
  end)
  if not (ok and type(inst) == "number" and type(center) == "table" and type(tl) == "table") then return nil end
  local ok2, a1, a2, b1, b2 = pcall(function() local x1, y1 = tl:GetXY(); local x2, y2 = center:GetXY(); return x1, y1, x2, y2 end)
  if not (ok2 and num(a1) and num(a2) and num(b1) and num(b2)) then return nil end
  boundsCache[m] = { inst = inst, f1 = a1, f2 = a2, h1 = (a1 - b1) * 2, h2 = (a2 - b2) * 2 }
  return boundsCache[m]
end
local function toMap(b, o, gx, gy)
  local x, y
  if o == 1 then x, y = (b.f2 - gy) / b.h2, (b.f1 - gx) / b.h1 else x, y = (b.f1 - gy) / b.h1, (b.f2 - gx) / b.h2 end
  return x * 100, y * 100
end
local function pickOrient()   -- Elwynn Forest: Kurran Steele stands at 41.4, 65.6 (world -9458, 100); if the check fails nothing is derived
  if orient ~= nil then return orient or nil end
  orient = false
  local b = mapBounds(1429); if not b then return nil end
  for _, o in ipairs({ 1, 2 }) do
    local x, y = toMap(b, o, -9458, 100)
    if math.abs(x - 41.4) < 2 and math.abs(y - 65.6) < 2 then orient = o; return o end
  end
  return nil
end
local derived = {}
local function worldSpots(m, kind)
  local rows = PD.WORLD_SPOTS and PD.WORLD_SPOTS[kind]; if not rows then return {} end
  local key = m .. ":" .. kind
  if derived[key] then return derived[key] end
  local o = pickOrient(); local b = o and mapBounds(m)
  if not (o and b and b.inst) then return {} end
  derived[key] = {}
  local mi = _G.C_Map and C_Map.GetMapInfo and A.Safe(C_Map.GetMapInfo, m)
  local town = type(mi) == "table" and A.Str(mi.name) or "this zone"
  for _, r in ipairs(rows) do
    if r[1] == b.inst then
      local x, y = toMap(b, o, r[2], r[3])
      if x >= 0 and x <= 100 and y >= 0 and y <= 100 then
        derived[key][#derived[key] + 1] = { kind, math.floor(x * 10 + .5) / 10, math.floor(y * 10 + .5) / 10, r[4], ((r[5] ~= "" and kind ~= "repair") and (r[5] .. " - ") or "") .. town, side = (PD.WORLD_SIDE or {})[r[6]], extra = r[7] ~= "" and r[7] or nil }
      end
    end
  end
  return derived[key]
end
local function near(list, s) for _, t in ipairs(list) do if t[4] == s[4] and math.abs(t[2] - s[2]) < 3 and math.abs(t[3] - s[3]) < 3 then if type(s[5]) == "string" and s[5]:find(" - ", 1, true) then t.title = s[5] end return true end end return false end      -- the same person on two lists: keep the title one of them has (Expert Tailor)
local PROFS = { alchemy = true, blacksmithing = true, cooking = true, enchanting = true, engineering = true, firstaid = true, fishing = true, herbalism = true, leatherworking = true, mining = true, skinning = true, tailoring = true }
local CLS = { WARRIOR = true, PALADIN = true, HUNTER = true, ROGUE = true, PRIEST = true, SHAMAN = true, MAGE = true, WARLOCK = true, DRUID = true }
local function myClass() local _, c = A.Safe(_G.UnitClass, "player"); return A.Str(c) end
local function mySide() local f = A.Safe(_G.UnitFactionGroup, "player"); return f == "Alliance" and "A" or f == "Horde" and "H" or nil end
-- the professions you should train now: the ones whose skill is at the top of its rank (next rank is due), else every profession you have. { key = "Name" }, names in skill order
function P.NeededProfs()
  local owned, due = {}, {}
  local n = tonumber(_G.GetNumSkillLines and A.Safe(_G.GetNumSkillLines)) or 0
  for i = 1, n do
    local name, header, _, rank, _, _, max = A.Safe(_G.GetSkillLineInfo, i)
    if type(name) == "string" and not header then
      local k = name:lower():gsub("%s", "")
      owned[k] = name
      if (tonumber(max) or 0) > 0 and (tonumber(rank) or 0) >= tonumber(max) then due[k] = name end
    end
  end
  local want = next(due) and due or owned
  -- First Aid, Cooking and Fishing can be learned by anyone at any time: their trainers are always listed
  local out = {}; for k, v in pairs(want) do out[k] = v end
  out.firstaid = out.firstaid or "First Aid"; out.cooking = out.cooking or "Cooking"; out.fishing = out.fishing or "Fishing"
  return out, next(due) ~= nil
end
-- the places of one kind on map m: { { kind, x, y, name, where, map = m }, ... } without doubles and without the other side's
function P.List(m, kind, all)      -- all: every class's or every profession's trainers, not only yours (the map icons)
  local out, want, cls = {}, mySide(), myClass()
  local need = (kind == "prof") and P.NeededProfs() or nil
  local function add(s)
    local side = s.side
    if not side and type(s[6]) == "number" then side = (PD.WORLD_SIDE or {})[s[6]] end      -- 5.0.563: a hand-listed spot carries its faction template in the 6th place
    if not side and kind == "flight" then   -- 5.0.539: a flight master's title tells the side when the data does not (gryphon and hippogryph = Alliance, wind rider and bat = Horde)
      local t = type(s[5]) == "string" and s[5]:lower() or ""
      if t:find("gryphon", 1, true) or t:find("hippogryph", 1, true) then side = "A" elseif t:find("wind rider", 1, true) or t:find("bat handler", 1, true) or t:find("wyvern", 1, true) then side = "H" end
    end
    if want and side and side ~= want then return end
    if not want and side and kind == "flight" then return end      -- 5.0.563: your side is not known yet: show no flight master rather than the other side's
    if kind == "classquest" and s[6] ~= cls then return end
    if kind == "trainer" and not all and s.extra ~= cls then return end
    local ex = s.extra or (type(s[6]) == "string" and s[6] or nil)   -- the hand-listed spots keep the profession in the 6th place
    if kind == "prof" and not (ex and (need[ex] or all and PROFS[ex])) then return end
    if near(out, s) then return end
    out[#out + 1] = { s[1], s[2], s[3], s[4], s[5], map = m, extra = ex, title = type(s[5]) == "string" and s[5]:find(" - ", 1, true) and s[5] or nil }
  end
  local spots = (kind == "classquest") and (PD.QUEST_SPOTS or {})[m] or (PD.MAP_SPOTS or {})[m]
  for _, s in ipairs(spots or {}) do
    if s[1] == kind then add(s)
    elseif kind == "trainer" and CLS[s[1]:upper()] then add({ "trainer", s[2], s[3], s[4], s[5], extra = s[1]:upper() }) end      -- the hand-listed class trainers carry the class as their kind
  end
  for _, s in ipairs(worldSpots(m, kind)) do add(s) end
  if kind == "flight" and m == 1450 and cls == "DRUID" then      -- 5.0.755: Nighthaven's own flight for druids; nobody else can use it
    add({ "flight", 44.1, 45.2, "Silva Fil'naveth", "Druids only, to Rut'theran - Nighthaven", side = "A" }); add({ "flight", 44.3, 45.7, "Bunthen Plainswind", "Druids only, to Thunder Bluff - Nighthaven", side = "H" })
  end
  if S.Get("places", "learn") ~= false then
    local lr = cfgAr().learned and cfgAr().learned[m]
    for _, s in ipairs(lr or {}) do if s[1] == kind and (kind ~= "classquest" and kind ~= "trainer") then add(s) end end
    -- spots 4.6 wrote down (its saved file is only read, never changed)
    local old = rawget(_G, "MentorNextDB"); local ol = type(old) == "table" and type(old.learnedSpots) == "table" and old.learnedSpots[m]
    if type(ol) == "table" and kind ~= "classquest" and kind ~= "trainer" then
      for _, s in ipairs(ol) do if type(s) == "table" and s[1] == kind and type(s[2]) == "number" and type(s[3]) == "number" then add(s) end end
    end
  end
  -- repair vendors the collector saw (5.0 keeps AzerothMentor5Data; 4.6's AzerothMentorData is read too); your own records are always your side
  if kind == "repair" then
    for _, gname in ipairs({ "AzerothMentor5Data", "AzerothMentorData" }) do
      local cd = rawget(_G, gname)
      for _, v in pairs(type(cd) == "table" and type(cd.vendors) == "table" and cd.vendors or {}) do
        if type(v) == "table" and v.rep and v.m == m and type(v.x) == "number" and type(v.y) == "number" and v.n then add({ "repair", math.floor(v.x) / 10, math.floor(v.y) / 10, v.n, "seen while playing" }) end
      end
    end
  end
  return out
end
function P.MapName(m)
  local n = (PD.MAP_NAMES or {})[m] or (PD.MAP_NAMES_EXTRA or {})[m]; if n then return n end
  local mi = _G.C_Map and C_Map.GetMapInfo and A.Safe(C_Map.GetMapInfo, m); return type(mi) == "table" and A.Str(mi.name) or nil
end
-- the nearest places of a kind from where you stand, nearest first: { { s=place, d=yards }, ... }
function P.Nearest(kind, limit)
  local m, px, py = P.Here(); if not m then return {}, nil end
  local rows = {}
  for _, s in ipairs(P.List(m, kind)) do
    local d = px and P.Vector(m, px, py, s[2], s[3]) or nil
    rows[#rows + 1] = { s = s, d = d }
  end
  table.sort(rows, function(a, b) if a.d and b.d then return a.d < b.d end return (a.d and 1 or 0) > (b.d and 1 or 0) end)
  while #rows > (limit or 8) do rows[#rows] = nil end
  return rows, m
end
local PROFNAME = { firstaid = "First Aid" }
function P.ProfName(k) k = tostring(k); return PROFNAME[k] or (k:sub(1, 1):upper() .. k:sub(2)) end
-- lead to the nearest trainer of one profession (key like "cooking", "firstaid"); false when none is on the list for this zone
-- the trainers of one profession on this map, nearest first: { { s=place, d=yards }, ... }
function P.ProfTrainers(key)
  local m, px, py = P.Here(); if not m then return {}, nil end
  local out = {}
  for _, s in ipairs(P.List(m, "prof")) do if s.extra == key then out[#out + 1] = { s = s, d = px and P.Vector(m, px, py, s[2], s[3]) or nil } end end
  table.sort(out, function(a, b) return (a.d or 1e9) < (b.d or 1e9) end)
  return out, m
end
function P.LeadProf(key)
  local m, px, py = P.Here(); if not m then return false end
  local best, bd
  for _, s in ipairs(P.List(m, "prof")) do
    if s.extra == key then local d = px and P.Vector(m, px, py, s[2], s[3]) or 0; if not bd or d < bd then best, bd = s, d end end
  end
  if best then P.LeadTo(best); return true end
  return false
end
function P.LeadTo(s)
  P.Lead({ label = s[4], map = s.map, get = function() return s[2], s[3] end })
end
-- the party arrow: points at the nearest group member and follows whoever is nearest (it picks again every second)
function P.LeadParty()
  local u = P.NearestMember()
  if not u then say("No group member with a known position on this map."); return false end
  local cur
  P.Lead({ label = (A.Str(A.Safe(_G.UnitName, u)) or "Party"), party = true, unit = u, get = function(m)
    local now = A.Now()
    if not cur or now - cur.t > 1 then local nu = P.NearestMember(); cur = { t = now, u = nu or (cur and cur.u) or u } ; if P.spec and nu then P.spec.unit = nu; P.Style(); P.spec.label = A.Str(A.Safe(_G.UnitName, nu)) or P.spec.label; if ar then ar.label:SetText(P.spec.label) end end end
    return P.UnitPos(cur.u, m)
  end })
  return true
end
function P.LeadNearest(kind)
  local rows = P.Nearest(kind, 1)
  if not rows[1] then say("No " .. kind .. " for this zone on its list. Try a capital city."); return false end
  P.LeadTo(rows[1].s); return true
end

-- 5.0.727: the nearest place of a kind in ANOTHER zone of the same continent: place, yards. Only for a click: it goes through every zone's list once.
local function worldPos(m, x, y)
  if not (_G.C_Map and C_Map.GetWorldPosFromMapPos and _G.CreateVector2D) then return nil end
  local ok, inst, v = pcall(function() return C_Map.GetWorldPosFromMapPos(m, CreateVector2D(x / 100, y / 100)) end)
  if not (ok and num(inst) and type(v) == "table" and v.GetXY) then return nil end
  local ok2, a, b = pcall(v.GetXY, v); if ok2 and num(a) and num(b) then return inst, a, b end
end
function P.NearestFar(kind)
  local m, px, py = P.Here(); if not (m and px) then return nil end
  local inst, wx, wy = worldPos(m, px, py); if not inst then return nil end
  local best, bd
  for zone in pairs(PD.MAP_NAMES or {}) do
    local b = zone ~= m and mapBounds(zone)
    if b and b.inst == inst then
      for _, s in ipairs(P.List(zone, kind)) do
        local i, x, y = worldPos(zone, s[2], s[3])
        if i == inst then local d = math.sqrt((x - wx) ^ 2 + (y - wy) ^ 2); if not bd or d < bd then best, bd = s, d end end
      end
    end
  end
  return best, bd
end
-- Find (5.0.727): an arrow to the nearest place of a kind here, else the map pin to the nearest one in another zone. Used by the Gear card and the dock's right-click menu.
-- a vendor to sell to is any repair or supplies vendor
local FIND = { repair = { "Repair", "Trade_BlackSmithing" }, vendor = { "Vendor", "INV_Misc_Coin_02", { "repair", "supply" } }, supply = { "Supplies", "INV_Misc_Bag_10_Blue" }, trainer = { "Trainer", "INV_Misc_Book_09" },
  prof = { "Professions", "INV_Misc_Gear_01" }, bank = { "Bank", "INV_Box_02" }, inn = { "Inn", "INV_Drink_05" }, mail = { "Mailbox", "INV_Letter_15" }, flight = { "Flight", "Ability_Mount_Gryphon_01" },
  auction = { "Auction", "INV_Misc_Coin_01" }, stable = { "Stable", "Ability_Hunter_BeastCall" }, spirit = { "Spirit", "Spell_Holy_GuardianSpirit" }, battle = { "Battle", "Ability_Warrior_Challange" } }
function P.FindHere(kind)
  local best
  for _, k in ipairs((FIND[kind] or {})[3] or { kind }) do local r = P.Nearest(k, 1)[1]; if r and (not best or (r.d or 1e9) < (best.d or 1e9)) then best = r end end
  return best
end
function P.Find(kind)
  local F = FIND[kind]; if not F then return false end
  local r = P.FindHere(kind)
  if r then P.LeadTo(r.s); say(r.d and ("%s: %s, %d yards."):format(F[1], r.s[4], math.floor(r.d + .5)) or ("%s: %s."):format(F[1], r.s[4])); return true end
  local s, d
  for _, k in ipairs(F[3] or { kind }) do local s2, d2 = P.NearestFar(k); if s2 and (not d or d2 < d) then s, d = s2, d2 end end
  if not s then say(F[1] .. ": none known near here. Try the nearest town."); return false end
  P.LeadTo(s); say(("%s: %s in %s, about %d yards. The arrow points the way once you are in that zone."):format(F[1], s[4], P.MapName(s.map) or "another zone", math.floor(d / 10 + .5) * 10)); return true
end
-- the menu under a dock icon: the places that go with it, then what a right-click did before (rows = { { label, icon, fn, tip }, ... })
local dm
function P.DockMenu(tile, title, kinds, rows)
  if dm and dm:IsShown() and dm.tile == tile then dm:Hide(); return end
  if not dm then
    dm = _G.CreateFrame("Frame", "AM5DockMenu", UIParent); dm:SetFrameStrata("TOOLTIP"); dm:EnableMouse(true); dm.r = {}
    dm.edge = W.fill(dm, "BACKGROUND", "line", nil, "card", { plus = 1 }); dm.edge:SetAllPoints()
    dm.bg = W.fill(dm, "BORDER", "panel", nil, "card"); dm.bg:SetPoint("TOPLEFT", 1, -1); dm.bg:SetPoint("BOTTOMRIGHT", -1, 1)
    dm.t = dm:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall"); dm.t:SetPoint("TOPLEFT", 9, -7)
    if type(_G.UISpecialFrames) == "table" then table.insert(_G.UISpecialFrames, "AM5DockMenu") end      -- Esc closes it
    dm:SetScript("OnHide", function() ns.Sched.Stop("dockmenu") end)
  end
  local list = {}
  for _, k in ipairs(kinds or {}) do
    local F, h = FIND[k], P.FindHere(k)
    if F then list[#list + 1] = { F[1], I .. F[2], function() P.Find(k) end, h and ("An arrow to " .. h.s[4] .. ".") or "None known in this zone. Click to look in the zones around you.", h and (h.s[4] .. (h.d and ("  %d yd"):format(math.floor(h.d + .5)) or "")) or "other zone" } end
  end
  local nf = #list
  for _, r in ipairs(rows or {}) do list[#list + 1] = r end
  dm.t:SetText(title or ""); dm.t:SetTextColor(ns.Theme.C("accent"))
  if not dm.ln then dm.ln = W.fill(dm, "ARTWORK", "line") end
  local y, wide = 24, 150
  for i, e in ipairs(list) do
    local b = dm.r[i]
    if not b then
      b = _G.CreateFrame("Button", nil, dm); b:SetHeight(22); b:RegisterForClicks("AnyUp")
      b.hl = b:CreateTexture(nil, "HIGHLIGHT"); b.hl:SetAllPoints(); b.hl:SetColorTexture(1, 1, 1, .1)
      b.ic = b:CreateTexture(nil, "ARTWORK"); b.ic:SetSize(16, 16); b.ic:SetPoint("LEFT", 5, 0); b.ic:SetTexCoord(.07, .93, .07, .93)
      b.l = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); b.l:SetPoint("LEFT", 27, 0)
      b.n = b:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); b.n:SetPoint("RIGHT", -6, 0); b.n:SetJustifyH("RIGHT")
      b:SetScript("OnClick", function(s) dm:Hide(); if s.fn then s.fn() end end)
      b:SetScript("OnEnter", function(s) if GameTooltip and s.tip then GameTooltip:SetOwner(s, "ANCHOR_RIGHT"); GameTooltip:SetText(s.l:GetText() or ""); GameTooltip:AddLine(s.tip, 1, 1, 1, true); GameTooltip:Show() end end)
      b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
      dm.r[i] = b
    end
    if i == nf + 1 and nf > 0 then dm.ln:ClearAllPoints(); dm.ln:SetPoint("TOPLEFT", 8, -y - 2); dm.ln:SetPoint("TOPRIGHT", -8, -y - 2); dm.ln:SetHeight(1); y = y + 6 end
    b.fn, b.tip = e[3], e[4]; b.ic:SetTexture(e[2]); b.l:SetText(e[1]); b.n:SetText(e[5] or "")
    b:ClearAllPoints(); b:SetPoint("TOPLEFT", 4, -y); b:SetPoint("TOPRIGHT", -4, -y); b:Show(); y = y + 23
    wide = math.max(wide, 27 + (tonumber(b.l:GetStringWidth()) or 50) + 16 + (tonumber(b.n:GetStringWidth()) or 0) + 18)
  end
  for i = #list + 1, #dm.r do dm.r[i]:Hide() end
  dm.ln:SetShown(nf > 0 and #list > nf)
  dm:SetSize(math.ceil(wide), y + 5); dm.tile, dm.away = tile, 0
  if GameTooltip then GameTooltip:Hide() end
  W.KeepOnScreen(dm, tile); dm:Show()
  ns.Sched.Every("dockmenu", .25, function()      -- it closes when the pointer has been away for a moment
    dm.away = (A.Over(dm) or A.Over(tile)) and 0 or dm.away + .25
    if dm.away > 1.2 then dm:Hide() end
  end)
end

-- ================= places you find by using them =================
-- Opening a repair vendor, bank, auction house or flight master, or a mailbox, writes the spot down (once) so it shows in your list. No name or position: nothing is saved.
local LEARN = { MERCHANT_SHOW = "repair", BANKFRAME_OPENED = "bank", AUCTION_HOUSE_SHOW = "auction", TAXIMAP_OPENED = "flight", MAIL_SHOW = "mail" }
local LEARN_NAME = { mail = "Mailbox" }
function P.Learn(kind)
  if S.Get("places", "learn") == false or not kind then return false end
  if kind == "repair" and not A.Yes(_G.CanMerchantRepair) then return false end
  local name = LEARN_NAME[kind]
  if not name then
    name = A.Str(A.Safe(_G.UnitName, "npc")) or A.Str(A.Safe(_G.UnitName, "target"))
    if not name or name == "" then return false end
  end
  local m, px, py = P.Here(); if not (m and px and py) then return false end
  px, py = math.floor(px * 10 + .5) / 10, math.floor(py * 10 + .5) / 10
  for _, s in ipairs(P.List(m, kind)) do if (s[4] == name and not LEARN_NAME[kind]) or (math.abs(s[2] - px) < 1.5 and math.abs(s[3] - py) < 1.5) then return false end end
  local c = cfgAr(); c.learned = c.learned or {}
  local list = c.learned[m] or {}; c.learned[m] = list
  list[#list + 1] = { kind, px, py, name, "found by you" }
  say(name .. " added to Places (" .. kind .. ").")
  return true
end
function P.OnEvent(ev) P.Learn(LEARN[ev]) end

-- ================= the window =================
P.KINDS = {
  { "bank", "Bank", "INV_Misc_Bag_10_Blue" }, { "auction", "Auction House", "INV_Misc_Coin_01" }, { "flight", "Flight master", "Ability_Mount_Gryphon_01" },
  { "inn", "Inn", "INV_Drink_05" }, { "repair", "Repair", "Trade_BlackSmithing" }, { "mail", "Mailbox", "INV_Letter_15" }, { "trainer", "Class trainer", "INV_Misc_Book_09" }, { "prof", "Professions", "INV_Misc_Gear_01" },
  { "classquest", "Class quest", "INV_Misc_Note_06" }, { "stable", "Stable master", "Ability_Hunter_BeastCall" }, { "spirit", "Spirit healer", "Spell_Holy_GuardianSpirit" },
  { "battle", "Battlemaster", "Ability_Warrior_Challange" },
}
local win
local ROWS = 8
local function kindIcon(k) for _, e in ipairs(P.KINDS) do if e[1] == k then return I .. e[3] end end return I .. "INV_Misc_Map_01" end
function P.Paint()
  if not (win and win:IsShown()) then return end
  local kind = cfgAr().kind or "bank"
  for _, b in ipairs(win.kb) do local sel = (b.kind == kind) or nil; b:SetAlpha((b.kind == nil or sel) and 1 or .78); b.primary = sel; if b.paint then b.paint(b, b.hot) end end
  local rows, m = P.Nearest(kind, ROWS)
  local zone = m and P.MapName(m)
  local why = ""
  if kind == "prof" then local need, due = P.NeededProfs(); local t = {}; for _, nm in pairs(need) do t[#t + 1] = nm end table.sort(t); why = #t > 0 and ((due and "  |cffffd24d(next rank: " or "  |cffffd24d(yours: ") .. table.concat(t, ", ") .. ")|r") or "  |cffaaaaaa(no profession)|r" end
  win.head:SetText((zone and ("Near you: " .. zone) or "Position is hidden here") .. why)
  local plain = ((zone and ("Near you: " .. zone) or "Position is hidden here") .. why):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
  win.head:SetJustifyV("TOP"); win.head:SetHeight(#plain > 46 and 32 or 16)   -- room for two lines: the game cut the long line to "..."
  for i = 1, ROWS do
    local r, e = win.rows[i], rows[i]
    if e then
      r.s = e.s
      local ic = S.Get("places", "p_icon") ~= false
      r.ic:SetShown(ic); r.ic:SetTexture(kindIcon(e.s[1]))
      r.text:ClearAllPoints(); r.text:SetPoint("TOPLEFT", ic and 32 or 4, -2)
      r.text:SetText(e.s[4] .. ((e.d and S.Get("places", "p_dist") ~= false) and ("  |cff66ff66" .. math.floor(e.d + .5) .. " yd|r") or ""))
      r.sub:SetText(S.Get("places", "p_sub") ~= false and (((e.s.extra and e.s[1] == "prof") and (P.ProfName(e.s.extra) .. ", ") or "") .. (e.s[5] or "")) or ""); r:Show()
    else r:Hide() end
  end
  win.none:SetShown(#rows == 0)
  win.none:SetText(m and "Nothing of this kind is on the list for this zone. Try a capital city." or "")
  -- fit the height to the lines shown (no big empty box when few places match)
  local hh = tonumber(win.head:GetHeight()) or 16
  local nh = 34 + (win.rowsTop or 96) + 6 + hh + 4 + math.max(#rows, 2) * 32 + 16
  if win.fullH ~= nh then win.fullH = nh; if win.Apply then pcall(win.Apply, win) end end
end
-- what a place does, for its tooltip: a profession trainer shows your rank and the next step you can learn there
local DOES = { bank = "Keeps your items safe.", auction = "Buy and sell with other players.", flight = "Fly to towns you have found.", inn = "Set your hearthstone and rest.",
  repair = "Repairs your gear.", mail = "Send and collect mail.", trainer = "Teaches your class spells.", classquest = "Gives class quests.",
  stable = "Keeps hunter pets.", spirit = "Brings you back to life.", battle = "Joins battlegrounds." }
local TIERS = { { "Apprentice", 0, 1 }, { "Journeyman", 50, 10 }, { "Expert", 125, 20 }, { "Artisan", 200, 35 }, { "Master", 275, 50 } }
local function tierMax(r) if r <= 75 then return 1 elseif r <= 150 then return 2 elseif r <= 225 then return 3 elseif r <= 300 then return 4 end return 5 end
function P.PlaceTip(sp)
  local out = {}
  local kind = sp[1]
  if kind == "prof" and sp.extra then
    local nm = P.ProfName(sp.extra)
    out[#out + 1] = { "Teaches " .. nm, .8, .8, .85 }
    local rank, max
    local n = tonumber(_G.GetNumSkillLines and A.Safe(_G.GetNumSkillLines)) or 0
    for i = 1, n do
      local name, header, _, rk, _, _, mx = A.Safe(_G.GetSkillLineInfo, i)
      if type(name) == "string" and not header and name:lower():gsub("%s", "") == sp.extra then rank, max = tonumber(rk) or 0, tonumber(mx) or 0 end
    end
    if not rank then
      out[#out + 1] = { "You do not have it yet: learn Apprentice " .. nm .. " here.", 1, .82, .3 }
    else
      out[#out + 1] = { "You: " .. rank .. " / " .. max, 1, 1, 1 }
      if max > 0 and rank >= max then
        local nx = TIERS[math.min(tierMax(max) + 1, #TIERS)]
        local lvl = tonumber(_G.UnitLevel and A.Safe(_G.UnitLevel, "player")) or 0
        if tierMax(max) >= #TIERS then out[#out + 1] = { "Nothing more to learn here at this tier.", .7, .7, .7 }
        else out[#out + 1] = { "Next: " .. nx[1] .. " " .. nm .. " (needs skill " .. nx[2] .. ", level " .. nx[3] .. ")", lvl >= nx[3] and .4 or 1, lvl >= nx[3] and 1 or .5, lvl >= nx[3] and .4 or .3 } end
      else out[#out + 1] = { "Keep practising: the next step opens at " .. max .. ".", .7, .7, .7 } end
    end
  elseif DOES[kind] then out[#out + 1] = { DOES[kind], .8, .8, .85 } end
  return out
end
function P.Window(show)
  if show == false then if win then win:Hide() end return end
  if not win then
    win = W.New({ key = "places", title = "Places", w = 400, h = 360 })
    win.kb, win.rows = {}, {}
    for i, k in ipairs(P.KINDS) do
      local b = W.Button(win.body, "   " .. k[2], function() cfgAr().kind = k[1]; P.Paint() end, 118, 22); b.kind = k[1]; win.kb[i] = b
      local bi = b:CreateTexture(nil, "OVERLAY"); bi:SetSize(14, 14); bi:SetPoint("LEFT", 4, 0); bi:SetTexture(I .. k[3])
      W.Tip(b, k[2], "Shows the nearest ones. Click a line to be led there.", "ANCHOR_BOTTOM")
    end
    local pb = W.Button(win.body, "Party arrow", function() P.LeadParty() end, 100, 20); win.kb[#win.kb + 1] = pb
    W.Tip(pb, "Party arrow", "Points at the nearest member of your group and follows whoever is nearest. Close the arrow window to stop.", "ANCHOR_BOTTOM")
    local rowsY = W.Flow(win.kb, 0, 0, 384, 4, 22, 22) or 0; win.rowsTop = -(tonumber(rowsY) or -70)
    win.head = win.body:CreateFontString(nil, "OVERLAY", "GameFontNormal"); win.head:SetPoint("TOPLEFT", 0, (tonumber(rowsY) or -70) - 6)
    win.head:SetWidth(384); win.head:SetJustifyH("LEFT"); win.head:SetWordWrap(true)
    win.none = win.body:CreateFontString(nil, "OVERLAY", "GameFontDisable"); win.none:SetPoint("TOPLEFT", win.head, "BOTTOMLEFT", 0, -8)
    win.none:SetWidth(384); win.none:SetJustifyH("LEFT"); win.none:SetWordWrap(true)
    for i = 1, ROWS do
      local r = CreateFrame("Button", nil, win.body); r:SetSize(380, 30); r:SetPoint("TOPLEFT", win.head, "BOTTOMLEFT", 0, -4 - (i - 1) * 32)
      r.bg = W.fill and W.fill(r, "BACKGROUND", "btn", nil, "field"); if r.bg then r.bg:SetAllPoints() end
      r.hi = r:CreateTexture(nil, "HIGHLIGHT"); r.hi:SetAllPoints(); r.hi:SetColorTexture(1, 1, 1, .08)
      r.wash = r:CreateTexture(nil, "BORDER"); r.wash:SetPoint("TOPLEFT", 3, -2); r.wash:SetPoint("BOTTOMRIGHT", -3, 2); W.Grad(r.wash, "H", .3, .85, .7, .22, .3, .85, .7, 0); r.edge = r:CreateTexture(nil, "ARTWORK"); r.edge:SetWidth(3); r.edge:SetPoint("TOPLEFT", 0, -4); r.edge:SetPoint("BOTTOMLEFT", 0, 4); r.edge:SetColorTexture(.3, .85, .7, 1)
      r.ic = r:CreateTexture(nil, "ARTWORK"); r.ic:SetSize(24, 24); r.ic:SetPoint("TOPLEFT", 6, -3)
      r.text = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight"); r.text:SetPoint("TOPLEFT", 36, -2)
      r.sub = r:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); r.sub:SetPoint("TOPLEFT", r.text, "BOTTOMLEFT", 0, -1)
      r:SetScript("OnClick", function(s) if s.s then P.LeadTo(s.s) end end)
      r:SetScript("OnEnter", function(s) if GameTooltip and s.s then GameTooltip:SetOwner(s, "ANCHOR_RIGHT"); GameTooltip:SetText(s.s[4]); GameTooltip:AddLine(s.s[5] or "", .8, .8, .85); local okT, tl = pcall(P.PlaceTip, s.s); if okT and tl then for _, l in ipairs(tl) do GameTooltip:AddLine(l[1], l[2], l[3], l[4], true) end end; GameTooltip:AddLine("Click: lead me there", .4, 1, .4); GameTooltip:Show() end end)
      r:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
      r:Hide(); win.rows[i] = r
    end
    win.fullH = 130 + ROWS * 32 + 40; win:SetHeight(win.fullH)
  end
  win:Show(); P.Paint()
end
function P.Toggle() if win and win:IsShown() then win:Hide() else P.Window(true) end end
function P.Preview()
  ns.Preview.Show("places", "Lead me there preview", function(p)
    p:Box(0, 0, 150, 90, .09, .09, .12, .96); p:Icon(52, 6, 36, I .. "INV_Misc_Map_01"); local c = P.RGB(S.Get("places", "p_color"), "player"); p:Box(8, 10, 24, 24, c[1], c[2], c[3], 1); p:Text(8, 46, "Stormwind Bank", 1, 1, 1, 134); p:Text(8, 64, "212 yards", .4, 1, .4, 134)
  end)
end
function P.Status()
  local m, x, y = P.Here()
  return ("map %s, position %s, orientation check %s, leading %s"):format(tostring(m), x and ("%.1f,%.1f"):format(x, y) or "hidden", tostring(pickOrient() ~= nil), P.spec and P.spec.label or "nothing")
end

S.Define("places", {
  { key = "learn", default = true, kind = "check", label = "Remember places", tip = "Write down places you use. Opening a repair vendor, bank, auction house, flight master or mailbox adds that spot to your Places list (once), so the list grows from where you really play.", tab = "Arrow" },
  { key = "p_name", default = true, kind = "check", label = "Destination", tip = "Arrow: destination name. Shows the name of where you are being led under the arrow.", tab = "Arrow" },
  { key = "p_ydist", default = true, kind = "check", label = "Arrow: distance", tip = "Shows the distance in yards under the arrow, and the 'You are here!' message.", tab = "Arrow" },
  { key = "p_icon", default = true, kind = "check", label = "List: icons", tip = "A picture for the kind of place at the start of each line.", tab = "List" },
  { key = "p_dist", default = true, kind = "check", label = "List: distance", tip = "Shows how far each place is, in yards, next to its name.", tab = "List" },
  { key = "p_sub", default = true, kind = "check", label = "List: zone line", tip = "Shows the second line under each place (its zone, or 'found by you').", tab = "List" },
  { key = "p_color", default = "white", kind = "choice", label = "Arrow colour", tip = "The colour of the arrow. Class colour follows the class of the group member it points to.", choices = P.COLORS, tab = "Arrow look", preview = true },
  { key = "p_tcolor", default = "same", kind = "choice", label = "Arrow text colour", tip = "The colour of the name and distance. Same: the name takes the arrow's colour and the distance is white.", choices = { { "same", "Same as arrow" }, { "white", "White" }, { "gold", "Gold" }, { "green", "Green" }, { "red", "Red" }, { "orange", "Orange" }, { "blue", "Blue" }, { "pink", "Pink" }, { "grey", "Grey" }, { "class", "Class colour" } }, tab = "Arrow look", preview = true },
  { key = "p_size", default = 52, kind = "slider", min = 20, max = 120, step = 2, label = "Arrow size", tip = "How big the arrow is.", tab = "Arrow look", preview = true },
  { key = "p_text", default = 12, kind = "slider", min = 8, max = 28, step = 1, label = "Arrow text size", tip = "The size of the name and distance.", tab = "Arrow look", preview = true },
  { key = "p_outline", default = "thin", kind = "choice", label = "Arrow text outline", tip = "A dark edge on the text so it reads over any scene.", choices = { { "none", "None" }, { "thin", "Thin" }, { "thick", "Thick" } }, tab = "Arrow look", preview = true },
  { key = "pin", default = true, kind = "check", label = "Map pin", tip = "Also set the game's map pin. Lead me there also sets the game's own map pin and tracking arrow, so you can follow it on the map and minimap.", tab = "Arrow" },
})

-- ================= map icons: the places on the world map and round your minimap =================
-- World map: painted when the map opens, changes zone or zooms, never in between. Minimap: one look every 1.5 seconds; only while a place is near does it follow you, and it moves nothing while you stand still.
-- An icon is a dark disc with a ring in the colour of its kind and the game's own symbol. Places that would sit on top of each other are one icon that lists them all.
-- Detect: a kind that Questie or Polestar already draws is left to that addon; switch it off there and Mentor's comes back by itself.
local MI = {}
ns.MapIcons = MI
local TR, DISC = "Interface\\Minimap\\Tracking\\", "Interface\\CharacterFrame\\TempPortraitAlphaMask"
-- key, name, symbol, ring colour, on from the start, the class it is for
MI.KINDS = {
  { "bank", "Bank", TR .. "Banker", { 1, .82, .3 }, true }, { "auction", "Auction House", TR .. "Auctioneer", { 1, .6, .2 }, true },
  { "mail", "Mailbox", TR .. "Mailbox", { .85, .85, .9 }, true }, { "inn", "Inn", TR .. "Innkeeper", { .55, .8, 1 }, true },
  { "flight", "Flight master", TR .. "FlightMaster", { .45, 1, .5 }, true }, { "repair", "Repair", TR .. "Repair", { .75, .7, .65 }, true },
  { "trainer", "Class trainer", TR .. "Class", { .75, .55, 1 }, true }, { "prof", "Professions", TR .. "Profession", { .4, .9, .85 }, true },
  { "supply", "Supplies", TR .. "Reagents", { .7, .9, .5 }, true }, { "classquest", "Class quest", I .. "INV_Misc_Note_06", { 1, 1, .4 }, true },
  { "stable", "Stable master", TR .. "StableMaster", { .8, .6, .4 }, true, "HUNTER" }, { "battle", "Battlemaster", TR .. "BattleMaster", { 1, .4, .35 }, true },
  { "spirit", "Spirit healer", I .. "Spell_Holy_GuardianSpirit", { .7, .85, 1 }, true },
  { "qnew", "New quests", "Interface\\GossipFrame\\AvailableQuestIcon", { 1, .82, .1 }, true, nil, true }, { "qdone", "Turn-ins", "Interface\\GossipFrame\\ActiveQuestIcon", { .45, 1, .35 }, true, nil, true },
  { "qgoal", "Quest goals", I .. "Ability_Hunter_SniperShot", { .45, .75, 1 }, true, nil, true },
}
local PROFICON = { alchemy = "Trade_Alchemy", blacksmithing = "Trade_BlackSmithing", cooking = "INV_Misc_Food_15", enchanting = "Trade_Engraving", engineering = "Trade_Engineering", firstaid = "Spell_Holy_SealOfSacrifice",
  fishing = "Trade_Fishing", herbalism = "Trade_Herbalism", leatherworking = "Trade_LeatherWorking", mining = "Trade_Mining", skinning = "INV_Misc_Pelt_Wolf_01", tailoring = "Trade_Tailoring" }
local byKind = {}; for _, k in ipairs(MI.KINDS) do byKind[k[1]] = k end
local function g(k) return S.Get("mapicons", k) end
local function modOn() return ns.Modules.IsOn("mapicons") end
local function kindOn(k) return (not k[6] or k[6] == myClass()) and g("k_" .. k[1]) ~= false end

-- which other addon already draws this kind ("map" or "mini"), or nil
local QNAME = { bank = "Banker", auction = "Auctioneer", mail = "Mailbox", inn = "Innkeeper", flight = "Flight Master", repair = "Repair", trainer = "Class Trainer", stable = "Stable Master", battle = "Battlemaster", spirit = "Spirit Healer" }
local PNAME = { bank = "banker", auction = "auctioneer", mail = "mailbox", repair = "repair", trainer = "class", prof = "trainer", stable = "stablemaster", battle = "battlemaster", spirit = "spirithealer" }
local PDEF = { mailbox = true, class = true }
function MI.Other(kind, where)
  if g("detect") == false then return nil end
  local ok, who = pcall(function()
    local Q = rawget(_G, "Questie"); local pr = type(Q) == "table" and type(Q.db) == "table" and Q.db.profile
    if type(pr) == "table" and pr.enabled ~= false and pr[where == "mini" and "enableMiniMapIcons" or "enableMapIcons"] ~= false then
      if kind == "qnew" and pr.enableAvailable ~= false or kind == "qdone" and pr.enableTurnins ~= false or kind == "qgoal" and pr.enableObjectives ~= false then return "Questie" end
      local t = pr.townsfolkConfig; if QNAME[kind] and type(t) == "table" and t[QNAME[kind]] == true then return "Questie" end
    end
    local D = rawget(_G, "PolestarDB"); local m = rawget(_G, "Polestar") ~= nil and type(D) == "table" and type(D.settings) == "table" and D.settings.maps
    if type(m) == "table" then
      if kind == "flight" and m.taxiPins == true and (where ~= "mini" or m.travelMinimap == true) then return "Polestar" end
      if kind == "inn" and m.innPins == true and (where ~= "mini" or m.travelMinimap == true) then return "Polestar" end
      local n = PNAME[kind]
      if n and m.servicePins == true and (where ~= "mini" or m.serviceMinimap == true) then
        local f = type(m.serviceFilters) == "table" and m.serviceFilters[n]; if f == nil or f == false and type(m.serviceFilters) ~= "table" then f = PDEF[n] end
        if f == true then return "Polestar" end
      end
    end
  end)
  return ok and who or nil
end

-- ================= quests on the map (5.0.721) =================
-- "!" where someone has a quest for you now, "?" where one of yours can be handed in, a small sign where a goal is. The rules (level, class, side, what has to be done first) and the world spots are in the
-- Map data pack; what you have done and what is in your log is asked from the game. One map is worked out when it is needed and kept until your quests change; nothing runs in between.
local QM = {}
ns.QuestMap = QM
do
local raw = function(k) local D = ns.FDB and ns.FDB.Db(); return D and D[k] or nil end
local SKILL = { [171] = "Alchemy", [164] = "Blacksmithing", [333] = "Enchanting", [202] = "Engineering", [182] = "Herbalism", [165] = "Leatherworking", [186] = "Mining", [393] = "Skinning", [197] = "Tailoring", [129] = "First Aid", [185] = "Cooking", [356] = "Fishing" }
local function learnt() AzerothMentor5DB.m = AzerothMentor5DB.m or {}; local d = AzerothMentor5DB.m.questLearn or {}; AzerothMentor5DB.m.questLearn = d; return d end
-- one quest, opened from its string
local open_ = setmetatable({}, { __mode = "v" })
function QM.Quest(id)
  local q = open_[id]; if q then return q end
  local X = raw("qx"); local s = X and X[id]; if type(s) ~= "string" then return nil end
  local f, n = {}, 0; for v in (s .. "\t"):gmatch("([^\t]*)\t") do n = n + 1; f[n] = v end
  q = { id = id, lvl = tonumber(f[1]) or 0, min = tonumber(f[2]) or 0, races = tonumber(f[3]), classes = tonumber(f[4]), skill = f[5] ~= "" and f[5] or nil, prev = f[6] ~= "" and f[6] or nil, ex = f[7] ~= "" and f[7] or nil, fl = f[8] or "", from = f[9] or "", to = f[10] or "", goals = f[11] or "", name = f[12] or "?" }
  open_[id] = q; return q
end
local function bitOn(mask, n) return math.floor(mask / 2 ^ (n - 1)) % 2 == 1 end
function QM.Done(id) local C = _G.C_QuestLog; if C and C.IsQuestFlaggedCompleted then return A.Yes(C.IsQuestFlaggedCompleted, id) end return A.Yes(_G.IsQuestFlaggedCompleted, id) end
-- your quest log: { [questID] = { name =, done = } }
function QM.Log()
  local o = {}; local QL = _G.C_QuestLog
  if QL and QL.GetInfo and QL.GetNumQuestLogEntries then      -- 5.0.853: Forever's own way. Only the old one was asked, which this game does not have: the log always looked empty, so no turn-in and no goal ever showed
    for i = 1, num(A.Safe(QL.GetNumQuestLogEntries)) or 0 do
      local e = A.Safe(QL.GetInfo, i); local id = type(e) == "table" and not e.isHeader and num(e.questID)
      if id and id > 0 then
        local done = QL.IsComplete and A.Yes(QL.IsComplete, id) or QL.ReadyForTurnIn and A.Yes(QL.ReadyForTurnIn, id) or false; local failed = QL.IsFailed and A.Yes(QL.IsFailed, id)
        if not done and QL.GetQuestObjectives then local l = A.Safe(QL.GetQuestObjectives, id); done = type(l) == "table" and #l == 0 end      -- nothing to do but to bring the news
        o[id] = { name = A.Str(e.title), lvl = num(e.level), done = done and not failed or false, idx = i }
      end
    end
    return o
  end
  if not _G.GetQuestLogTitle then return o end
  for i = 1, num(A.Safe(_G.GetNumQuestLogEntries)) or 0 do
    local ok, title, level, _, hdr, _, done, _, qid = pcall(_G.GetQuestLogTitle, i)
    if ok and not hdr and num(qid) and qid > 0 then
      local C = _G.C_QuestLog; local ready = done == 1 or done == true or (C and C.ReadyForTurnIn and A.Yes(C.ReadyForTurnIn, qid)) or false
      if not ready and done ~= -1 then local goals = num(A.Safe(_G.GetNumQuestLeaderBoards, i)); ready = goals == 0 end      -- nothing to do but to bring the news
      o[qid] = { name = A.Str(title), lvl = num(level), done = ready and done ~= -1, idx = i }
    end
  end
  return o
end
-- can you take it now? true, or false and the reason
local me
local function who()
  if me then return me end
  local _, _, race = A.Safe(_G.UnitRace, "player"); local _, _, cls = A.Safe(_G.UnitClass, "player")
  me = { race = num(race), cls = num(cls), side = mySide(), lvl = num(A.Safe(_G.UnitLevel, "player")) or 1, profs = ns.State.Professions() or {} }
  return me
end
function QM.ForMe(q)      -- your side, race and class only
  local w = who()
  if q.races then local alli = q.races % 2 == 1 or bitOn(q.races, 3) or bitOn(q.races, 4) or bitOn(q.races, 7); local full = q.races == 77 or q.races == 178
    if full or not (w.race and w.race <= 8) then if (w.side == "A") ~= alli then return false end elseif not bitOn(q.races, w.race) then return false end end
  if q.fl:find("s", 1, true) and w.race and w.race <= 8 then return false end      -- 5.0.839: a quest only the Skyborne get
  return not (q.classes and w.cls and not bitOn(q.classes, w.cls))
end
function QM.Can(q, log)
  local w = who()
  if q.fl:find("e", 1, true) then return false, "season" end
  if q.fl:find("r", 1, true) and g("qrepeat") ~= true then return false, "repeat" end
  if q.min > w.lvl then return false, "level" end
  if log[q.id] or QM.Done(q.id) then return false, "done" end
  if q.races then local alli = q.races % 2 == 1 or bitOn(q.races, 3) or bitOn(q.races, 4) or bitOn(q.races, 7); local full = q.races == 77 or q.races == 178
    if full or not (w.race and w.race <= 8) then if (w.side == "A") ~= alli then return false, "side" end elseif not bitOn(q.races, w.race) then return false, "race" end end
  if q.fl:find("s", 1, true) and w.race and w.race <= 8 then return false, "race" end
  if q.classes and w.cls and not bitOn(q.classes, w.cls) then return false, "class" end
  if q.fl:find("n", 1, true) then
    if g("qunsure") == false then return false, "unsure" end
    local N = raw("npc"); local e = N and N[tonumber(q.from:match("^c(%d+)")) or -1]; local t = e and e[2]; t = type(t) == "string" and t:match("^(%a+) Trainer$"); local up = t and t:upper()      -- a class trainer's own quest is for that class
    if up and _G.RAID_CLASS_COLORS and _G.RAID_CLASS_COLORS[up] and up ~= myClass() then return false, "class" end
  end
  if q.skill then local sk, v = q.skill:match("(%d+):(%d+)"); local n = SKILL[tonumber(sk)]; local p = n and w.profs[n]; if not p or (tonumber(p.rank) or 0) < tonumber(v) then return false, "skill" end end
  if q.ex then for x in q.ex:gmatch("%d+") do x = tonumber(x); if log[x] or QM.Done(x) then return false, "other" end end end
  if q.prev then
    local ok = false
    for p in q.prev:gmatch("[^+]+") do
      local all = true; for x in p:gmatch("%-?%d+") do x = tonumber(x); if x < 0 then all = all and log[-x] ~= nil else all = all and QM.Done(x) end end
      if all then ok = true break end
    end
    if not ok then return false, "before" end
  end
  if g("qlow") ~= true and q.lvl > 0 then local green = num(A.Safe(_G.GetQuestGreenRange, "player")) or 8; if q.lvl < w.lvl - green then return false, "low" end end
  return true
end
-- where someone (or something) stands on map m, in percent: { { x, y }, ... }
local spot = {}
local function zoneIs(inst, wx, wy, m)
  if not (_G.C_Map and C_Map.GetMapPosFromWorldPos and _G.CreateVector2D) then return true end
  local id = A.Safe(C_Map.GetMapPosFromWorldPos, inst, CreateVector2D(wx, wy)); id = num(id); if not id then return true end
  for _ = 1, 4 do if id == m then return true end local i = A.Safe(C_Map.GetMapInfo, id); id = type(i) == "table" and num(i.parentMapID) or nil; if not id or id == 0 then return false end end
  return false
end
function QM.Spots(k, m)
  local key = k .. ":" .. m; local c = spot[key]; if c then return c end
  local out = {}; local X = raw("qpos"); local s = X and X[k]; local b, o = mapBounds(m), pickOrient()
  if type(s) == "string" and b and o then
    for inst, l in s:gmatch("(%d+):([^|]+)") do if tonumber(inst) == b.inst then for wx, wy in l:gmatch("(%-?%d+),(%-?%d+)") do
      wx, wy = tonumber(wx), tonumber(wy); local x, y = toMap(b, o, wx, wy)
      if x > 0 and x < 100 and y > 0 and y < 100 and zoneIs(b.inst, wx, wy, m) then out[#out + 1] = { x, y } end
    end end end
  end
  if #out == 0 then local S2 = raw("spm"); local e = S2 and S2[k]; local l = type(e) == "table" and e[m]; if type(l) == "table" then for i = 1, math.min(#l - 1, 27), 2 do out[#out + 1] = { l[i] / 10, l[i + 1] / 10 } end end end
  spot[key] = out; return out
end
-- the zone map someone stands on, and where: for an arrow to them from anywhere
function QM.Place(k)
  local X = raw("qpos"); local s = X and X[k]; if type(s) ~= "string" or not (_G.C_Map and C_Map.GetMapPosFromWorldPos and _G.CreateVector2D) then return nil end
  local inst, wx, wy = s:match("^(%d+):(%-?%d+),(%-?%d+)"); if not inst then return nil end
  local m, v = A.Safe(C_Map.GetMapPosFromWorldPos, tonumber(inst), CreateVector2D(tonumber(wx), tonumber(wy))); m = num(m)
  if not m or type(v) ~= "table" or not v.GetXY then return nil end
  local ok, x, y = pcall(v.GetXY, v); if ok and num(x) and num(y) then return m, x * 100, y * 100 end
end
local function npcName(k) local F = ns.FDB; local id = tonumber(k:sub(2)); return F and (k:sub(1, 1) == "c" and F.Npc(id) or k:sub(1, 1) == "o" and F.Have("obj") and F.ObjName(id)) or nil end
local onMapNow, givers = {}, {}
function QM.Forget() onMapNow = {}; me = nil end
-- the people and signs of map m that have anything to do with quests (worked out once a map)
local function peopleOf(m)
  if givers[m] then return givers[m] end
  local out, by = {}, raw("qby"); if not by then return nil end
  for k, s in pairs(by) do local l = QM.Spots(k, m); if #l > 0 then out[#out + 1] = { k = k, s = s, at = l[1] } end end
  table.sort(out, function(a, b2) return a.k < b2.k end)
  givers[m] = out; spot = {}
  return out
end
local function goalLeft(id, name)      -- false when the game says this one is finished
  local C = _G.C_QuestLog; local l = C and C.GetQuestObjectives and A.Safe(C.GetQuestObjectives, id); if type(l) ~= "table" or not name then return true end
  for _, e in ipairs(l) do local t = A.Str(e.text); if t and t:find(name, 1, true) then return e.finished ~= true end end
  return true
end
-- every quest icon of map m: { { kind =, x =, y =, s = { spot } } }; nil while the data is on its way
function QM.List(m)
  local c = onMapNow[m]; if c then return c end
  if not ns.FDB or not ns.FDB.Have("qx") then
    if not QM.asked and ns.FDB and ns.FDB.Need then QM.asked = true; ns.FDB.Need({ "npc", "qx" }, function(ok) QM.asked = ok and true or nil; if ok then QM.Forget(); MI.Forget(); if MI.Repaint then MI.Repaint() end end end) end
    return nil
  end
  local people = peopleOf(m); if not people then return nil end
  local out, log, seen = {}, QM.Log(), {}
  local function add(kind, k, x, y, ids, name) out[#out + 1] = { kind = kind, x = x, y = y, s = { { kind, x, y, name or npcName(k) or "?", ids = ids, map = m, who = k } } } end
  for _, p in ipairs(people) do
    local a, b2 = p.s:match("^([^;]*);(.*)$"); local new, back = nil, nil
    for id in (b2 or ""):gmatch("%d+") do id = tonumber(id); local e = log[id]; if e and e.done then back = back or {}; back[#back + 1] = id; seen[id] = true end end
    if g("k_qnew") ~= false then for id in (a or ""):gmatch("%d+") do local q = QM.Quest(tonumber(id)); if q and QM.Can(q, log) then new = new or {}; new[#new + 1] = q.id end end end
    if back and g("k_qdone") ~= false then add("qdone", p.k, p.at[1], p.at[2], back) end
    if new then add("qnew", p.k, p.at[1], p.at[2], new) end
  end
  local L = learnt()
  for id, e in pairs(log) do
    if e.done and not seen[id] and g("k_qdone") ~= false then      -- not in the lists: where you or the game know it ends
      local l = L[id]; local x, y, nm
      if l and l.m == m then x, y, nm = l.x, l.y, l.n
      else local q = QM.Quest(id); local C = _G.C_QuestLog; local wx, wy = nil, nil
        if not (q and q.to ~= "") and C and C.GetNextWaypointForMap then wx, wy = A.Safe(C.GetNextWaypointForMap, id, m) end
        if num(wx) and num(wy) and wx > 0 and wy > 0 then x, y, nm = wx * 100, wy * 100, "Turn in here" end end
      if x then add("qdone", "c0", x, y, { id }, nm) end
    elseif not e.done and g("k_qgoal") ~= false then
      local q = QM.Quest(id)
      for o in (q and q.goals or ""):gmatch("[^;]+") do
        local item, l = o:match("^i(%d+)=(.+)$"); local names = nil
        if item then local i = A.ItemInfo(tonumber(item)); names = i and i.name else names = npcName(o) end
        if goalLeft(id, names) then for k in (l or o):gmatch("[co]%d+") do for _, at in ipairs(QM.Spots(k, m)) do out[#out + 1] = { kind = "qgoal", x = at[1], y = at[2], s = { { "qgoal", at[1], at[2], npcName(k) or names or "?", ids = { id }, map = m, who = k, item = item and names } } } end end end
      end
    end
  end
  onMapNow[m] = out; return out
end
local function lvlColour(l) if l <= 0 then return 1, .82, .3 end local c = _G.GetQuestDifficultyColor and A.Safe(_G.GetQuestDifficultyColor, l); if type(c) == "table" and num(c.r) then return c.r, c.g, c.b end return 1, .82, .3 end
function QM.Lines(p, L)      -- the tooltip: the quests behind one icon
  local seen, n, lim = {}, 0, (_G.IsShiftKeyDown and _G.IsShiftKeyDown()) and 20 or 6
  local C = _G.C_QuestLog
  for _, s in ipairs(p.s) do for _, id in ipairs(s.ids or {}) do if not seen[id] then
    seen[id] = true; n = n + 1
    if n <= lim then
      local q = QM.Quest(id) or { lvl = 0, name = "Quest " .. id, fl = "" }; local r, g2, b = lvlColour(q.lvl)
      local tag = q.fl:find("g", 1, true) and "elite" or q.fl:find("d", 1, true) and "dungeon" or q.fl:find("R", 1, true) and "raid" or q.fl:find("p", 1, true) and "PvP" or nil
      L[#L + 1] = { (q.lvl > 0 and ("[" .. q.lvl .. "] ") or "") .. q.name, r, g2, b, tag }
      if p.kind == "qgoal" then local l = C and C.GetQuestObjectives and A.Safe(C.GetQuestObjectives, id); for _, e in ipairs(type(l) == "table" and l or {}) do local t = A.Str(e.text); if t and not e.finished then L[#L + 1] = { "  " .. t, .85, .85, .9 } end end
      elseif p.kind == "qnew" and (q.fl:find("n", 1, true) or q.fl:find("u", 1, true)) then L[#L + 1] = { "  May need another quest first.", .6, .6, .65 } end
    end
  end end end
  if n > lim then L[#L + 1] = { ("and %d more (hold Shift)"):format(n - lim), .6, .6, .65 } end
end
QM.GoalLeft = goalLeft
-- Mentor writes down where a quest ends when the lists do not know it (many of Forever's own quests)
function QM.Learn()
  local id = num(A.Safe(_G.GetQuestID)); if not id or id <= 0 then return end
  local q = QM.Quest(id); if q and q.to ~= "" then return end
  local m, x, y = P.Here(); if not (m and x) then return end
  local gu = A.Str(A.Safe(_G.UnitGUID, "npc")); learnt()[id] = { m = m, x = math.floor(x * 10 + .5) / 10, y = math.floor(y * 10 + .5) / 10, n = A.Str(A.Safe(_G.UnitName, "npc")), e = gu and tonumber(gu:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)")) }
end
function QM.Changed() QM.Forget(); MI.Forget(); if MI.Repaint then MI.Repaint() end end
local EV = { "QUEST_ACCEPTED", "QUEST_TURNED_IN", "QUEST_REMOVED", "QUEST_LOG_UPDATE", "PLAYER_LEVEL_UP" }
local sig
function QM.Start()
  local want = modOn() and (g("m_on") ~= false or g("mm_on") ~= false) and (g("k_qnew") ~= false or g("k_qdone") ~= false or g("k_qgoal") ~= false)
  if want and not QM.on then
    QM.on = true
    for _, e in ipairs(EV) do ns.Ev.On(e, "questmap", function(ev)
      ns.Ev.Coalesce("questmap", 1.5, function()
        local t, l = {}, QM.Log(); for id, x in pairs(l) do local C = _G.C_QuestLog; local o = C and C.GetQuestObjectives and A.Safe(C.GetQuestObjectives, id); local f = 0; for _, y in ipairs(type(o) == "table" and o or {}) do if y.finished then f = f + 1 end end t[#t + 1] = id .. (x.done and "!" or "") .. f end
        table.sort(t); local s = table.concat(t, ",") .. ":" .. tostring(num(A.Safe(_G.UnitLevel, "player"))); if s ~= sig or ev == "QUEST_TURNED_IN" then sig = s; QM.Changed() end      -- the log speaks often; only a real change counts
      end)
    end) end
    ns.Ev.On("QUEST_COMPLETE", "questmap", function() QM.Learn() end)
  elseif not want and QM.on then QM.on = nil; for _, e in ipairs(EV) do ns.Ev.Off(e, "questmap") end ns.Ev.Off("QUEST_COMPLETE", "questmap") end
end
function QM.Report(m)
  local L = {}; local log = QM.Log(); local n, d = 0, 0; for _, e in pairs(log) do n = n + 1; if e.done then d = d + 1 end end
  L[#L + 1] = ("quests: on %s | data in memory %s | in your log %d, ready to hand in %d | places learnt %d"):format(tostring(QM.on == true), tostring(ns.FDB and ns.FDB.Have("qx") or false), n, d, (function() local c = 0; for _ in pairs(learnt()) do c = c + 1 end return c end)())
  local l = m and QM.List(m); if not l then L[#L + 1] = "  no quest data for this map yet: open the world map and run this again"; return table.concat(L, "\n") end
  local c = { qnew = 0, qdone = 0, qgoal = 0 }; for _, p in ipairs(l) do c[p.kind] = c[p.kind] + 1 end
  local why = {}; for _, p in ipairs(givers[m] or {}) do for id in (p.s:match("^[^;]*") or ""):gmatch("%d+") do local q = QM.Quest(tonumber(id)); local ok, r = QM.Can(q, log); if not ok then why[r] = (why[r] or 0) + 1 end end end
  local w = {}; for k, v in pairs(why) do w[#w + 1] = k .. " " .. v end table.sort(w)
  L[#L + 1] = ("  map %s: people with quests %d | ! %d, ? %d, goals %d | left out: %s"):format(tostring(m), #(givers[m] or {}), c.qnew, c.qdone, c.qgoal, table.concat(w, ", "))
  for i, p in ipairs(l) do if i > 12 then break end local nm = {}; for _, id in ipairs(p.s[1].ids) do local q = QM.Quest(id); nm[#nm + 1] = (q and q.name or "?") .. " (" .. id .. ")" end L[#L + 1] = ("    %s %s %.1f, %.1f: %s"):format(p.kind, p.s[1][4], p.x, p.y, table.concat(nm, ", ")) end
  return table.concat(L, "\n")
end
end

-- every place to draw on map m: { kind =, x =, y =, s = { places } }. Spots of a city inside the zone belong to the city's own map.
function MI.All(kind, where) if where == "mini" then return false end return (kind == "prof" and g("prof") or kind == "trainer" and g("cls")) == "all" end      -- the minimap keeps to your own
function MI.Owned() local o = {}; for name, t in pairs(ns.State.Professions() or {}) do if type(name) == "string" and type(t) == "table" then o[(name:lower():gsub("%s", ""))] = true end end return o end
local cache = {}
function MI.Forget() cache = {} end
local function inCity(m, x, y)
  local CM = _G.C_Map; if not (CM and CM.GetMapInfoAtPosition) or (PD.MAP_SPOTS or {})[m] and (PD.MAP_NAMES or {})[m] == nil then return false end
  local i = A.Safe(CM.GetMapInfoAtPosition, m, x / 100, y / 100)
  local id = type(i) == "table" and num(i.mapID); return id ~= nil and id ~= m and (PD.MAP_SPOTS or {})[id] ~= nil
end
function MI.Spots(m, where)
  local key = m .. where; local c = cache[key]; if c and A.Now() - c.t < 60 then return c.list end
  local out = {}
  for _, k in ipairs(MI.KINDS) do
    local who = kindOn(k) and MI.Other(k[1], where)
    local own = who and k[1] == "trainer" and MI.All("trainer", where)      -- the other addon draws your own class only: the other classes stay Mentor's
    if k[7] then      -- quests: worked out on their own, because they change with you
      if kindOn(k) and not who then for _, p in ipairs(QM.List(m) or {}) do if p.kind == k[1] and not inCity(m, p.x, p.y) then out[#out + 1] = p end end end
    elseif kindOn(k) and (not who or own) then
      local only = k[1] == "prof" and not MI.All("prof", where) and MI.Owned() or nil      -- Yours: the professions you have, no others
      for _, s in ipairs(P.List(m, k[1], only and true or MI.All(k[1], where))) do if not (only and not only[s.extra or ""]) and not (own and s.extra == myClass()) and not inCity(m, s[2], s[3]) then out[#out + 1] = { kind = k[1], x = s[2], y = s[3], s = { s } } end end
    end
  end
  if ns.FDB and ns.FDB.Have("qx") or not (kindOn(byKind.qnew) or kindOn(byKind.qdone) or kindOn(byKind.qgoal)) then cache[key] = { t = A.Now(), list = out } end
  return out
end
-- spots of one kind closer than d (in the units of w and h) become one; different kinds on the same spot step aside
function MI.Group(list, w, h, d)
  local out = {}
  for _, p in ipairs(list) do
    local px, py, hit = p.x / 100 * w, p.y / 100 * h, nil
    for _, o in ipairs(out) do
      if o.kind == p.kind and ((p.kind ~= "prof" and p.kind ~= "trainer") or o.s[1].extra == p.s[1].extra) and (o.px - px) ^ 2 + (o.py - py) ^ 2 < d * d then hit = o break end
    end
    if hit then hit.s[#hit.s + 1] = p.s[1] else out[#out + 1] = { kind = p.kind, px = px, py = py, x = p.x, y = p.y, s = { p.s[1] } } end
  end
  for i = 2, #out do
    for try = 1, 6 do
      local o, moved = out[i], false
      for j = 1, i - 1 do
        local b = out[j]; local dx, dy = o.px - b.px, o.py - b.py; local r = math.sqrt(dx * dx + dy * dy)
        if r < d * .9 then if r < .01 then dx, dy, r = 1, 0, 1 end o.px = b.px + dx / r * d * .95; o.py = b.py + dy / r * d * .95; moved = true end
      end
      if not moved then break end
    end
  end
  return out
end

-- ---------- one icon ----------
function MI.Colour(p)      -- the ring: the class colour for a class trainer, else the colour of the kind
  local cc = p.kind == "trainer" and p.s[1].extra and _G.RAID_CLASS_COLORS and _G.RAID_CLASS_COLORS[p.s[1].extra]
  if type(cc) == "table" and type(cc.r) == "number" then return { cc.r, cc.g, cc.b } end
  return byKind[p.kind][4]
end
-- the picture of a place: texture, its crop, true when it is a square picture that has to be cut round
function MI.Picture(kind, extra)
  local tc = kind == "trainer" and _G.CLASS_ICON_TCOORDS and _G.CLASS_ICON_TCOORDS[extra or myClass() or ""]
  if type(tc) == "table" then return "Interface\\TargetingFrame\\UI-CLASSES-CIRCLES", tc, false, true end
  local tex = byKind[kind][3]; if kind == "prof" and PROFICON[extra or ""] then tex = I .. PROFICON[extra] end
  local pic = tex:find("\\Icons\\", 1, true) ~= nil
  return tex, pic and { .08, .92, .08, .92 } or { 0, 1, 0, 1 }, pic, pic
end
-- ---------- what a place has for you (5.0.714) ----------
-- Read when you point at an icon, never before: a vendor's goods (what you saw there yourself first, then the shipped lists), what a trainer teaches and what you could learn now, what waits in your mailbox.
-- Each adds { left, r, g, b [, right] } lines. short = how many entries before "and N more"; Shift shows the long list.
local INFO, pend = {}, false
local function shortN() return (_G.IsShiftKeyDown and _G.IsShiftKeyDown()) and 30 or 6 end
local function ago(t) if not t or t <= 0 then return nil end local d = math.floor(((_G.time and _G.time() or 0) - t) / 86400); return d <= 0 and "today" or d == 1 and "yesterday" or d .. " days ago" end
local function invMe() local g = A.Str(A.Safe(_G.UnitGUID, "player")); local i = AzerothMentor5DB.inv; return g and type(i) == "table" and i[g] or nil end
local function itemRow(id, n)
  local i = A.ItemInfo(id)
  if not (i and i.name) then pend = true; if _G.C_Item and _G.C_Item.RequestLoadItemDataByID then pcall(_G.C_Item.RequestLoadItemDataByID, id) end return nil end
  local c = _G.ITEM_QUALITY_COLORS and _G.ITEM_QUALITY_COLORS[i.quality or 1] or { r = 1, g = 1, b = 1 }
  return { (i.icon and ("|T" .. i.icon .. ":14:14:0:0:64:64:5:59:5:59|t ") or "") .. i.name .. ((n or 1) > 1 and ("  x" .. n) or ""), c.r or 1, c.g or 1, c.b or 1, q = i.quality or 1, n = n or 1, name = i.name }
end
local function itemList(L, ids, head, byCount)      -- ids = { [itemID] = count }
  local rows, all = {}, 0
  for id, n in pairs(ids) do all = all + 1; local rw = itemRow(id, n); if rw then rows[#rows + 1] = rw end end
  if all == 0 then return false end
  table.sort(rows, function(x, y) if byCount and x.n ~= y.n then return x.n > y.n end if x.q ~= y.q then return x.q > y.q end return x.name < y.name end)
  L[#L + 1] = { head, 1, .82, .3, tostring(all) }
  local lim = shortN(); for i = 1, math.min(lim, #rows) do L[#L + 1] = rows[i] end
  if all > lim then L[#L + 1] = { ("and %d more%s"):format(all - lim, lim < 10 and " (hold Shift)" or ""), .6, .6, .65 } elseif #rows < all then L[#L + 1] = { "loading names ...", .6, .6, .65 } end
  return true
end
-- the goods of a vendor by name: one look through the lists the first time you point at it, then remembered
local goods = {}
local function goodsOf(s)
  local key = s[4]; if goods[key] then return goods[key] end
  local out, D = {}, ns.FDB and ns.FDB.Db(); local seen = AzerothMentor5DB.m and AzerothMentor5DB.m.vendorStock or {}
  local ids = {}; if D and D.npc then for id, e in ns.FDB.Each(D.npc) do if e[1] == key then ids[id] = true end end end
  for id in pairs(ids) do for it in pairs(type(seen[id]) == "table" and seen[id] or {}) do if tonumber(it) then out[tonumber(it)] = 1 end end end
  if D and D.vend and next(ids) then for it, l in pairs(D.vend) do for _, n in ipairs(l) do if ids[n] then out[it] = 1 break end end end end
  for part in tostring(s.extra or ""):gmatch("=([%d,]+)") do for it in part:gmatch("%d+") do out[tonumber(it)] = 1 end end
  if D and D.npc and D.vend then goods[key] = out end
  return out
end
function INFO.vendor(s, L)
  if not itemList(L, goodsOf(s), "Sells") then L[#L + 1] = { "Goods not known yet. Visit once and Mentor writes them down.", .6, .6, .65 } end
end
INFO.supply = INFO.vendor
function INFO.repair(s, L)
  local C = ns.Checks; local d = C and C.Durability and tonumber((A.Safe(C.Durability)))
  if d then if d <= 1 then d = d * 100 end L[#L + 1] = { "Your gear", 1, .82, .3, ("%d%%"):format(math.floor(d + .5)) } end
  INFO.vendor(s, L)
end
local RANKMAX = { Apprentice = 75, Journeyman = 150, Expert = 225, Artisan = 300 }
local RANKS = { "Apprentice", "Journeyman", "Expert", "Artisan" }
local function myProf(key) for name, t in pairs(ns.State.Professions() or {}) do if type(name) == "string" and name:lower():gsub("%s", "") == key and type(t) == "table" then return name, t.rank or 0, t.max or 0 end end end
function INFO.prof(s, L, p)
  local key = tostring(s.extra or ""); if not (ns.Professions and ns.ProfData) then ns.Load("profs") end
  if ns.Professions and ns.Professions.Available then pcall(ns.Professions.Available) end      -- picks the guide of your side
  local G = ns.ProfData and ns.ProfData[key:upper()]; local name, skill, max = myProf(key)
  local rank      -- the highest rank anyone on this spot teaches: from their title, else from the guide's trainer list
  local function up(i) if i and i > (rank or 0) then rank = i end end
  for _, o in ipairs(p and p.s or { s }) do
    local tt = tostring(o.title or ""); for i, rk in ipairs(RANKS) do if tt:find(rk, 1, true) then up(i) end end if tt:find("Master ", 1, true) then up(4) end
    for _, t in ipairs(G and G.trainers or {}) do if t[1] == o[4] then for i, rk in ipairs(RANKS) do if rk == t[2] then up(i) end end end end
  end
  if rank and rank < 2 then rank = 2 end      -- a trainer of beginners also teaches the second rank
  if name then L[#L + 1] = { "Your skill", 1, .82, .3, skill .. " / " .. max } else L[#L + 1] = { "You do not have this profession.", .6, .6, .65 } end
  if rank then L[#L + 1] = { "Teaches", 1, .82, .3, ("%s, skill up to %d"):format(RANKS[rank], RANKMAX[RANKS[rank]]) } end
  local seen = {}
  for _, st in ipairs(G and G.steps or {}) do if st.train and not seen[st.train] then      -- what each rank asks for
    seen[st.train] = true; local rk = st.train:match("^(%a+)"); local i; for n, x in ipairs(RANKS) do if x == rk then i = n end end
    local other = ns.Professions.Source and ns.Professions.Source(key:upper(), rk)
    if i and (not rank or i <= rank) and not other then
      local have = name and max >= RANKMAX[rk]; local ok = name and not have and skill >= (st.need or 0) and (tonumber(A.Safe(_G.UnitLevel, "player")) or 0) >= (st.lvl or 0)
      local c = have and { .5, .5, .55 } or ok and { .4, .9, .45 } or { .85, .85, .9 }
      L[#L + 1] = { "  " .. rk, c[1], c[2], c[3], have and "learned" or ("skill %d, level %d%s%s"):format(st.need or 0, st.lvl or 0, type(st.cost) == "string" and st.cost:find("%d") and (", " .. st.cost) or "", ok and "  (now)" or "") }
    end
  end end
  if not name then return end
  local d = AzerothMentor5DB.m and AzerothMentor5DB.m.craftLearn; d = type(d) == "table" and d[name]; local rows, cost = {}, 0      -- recipes: from your own last look at a trainer
  for _, e in ipairs(type(d) == "table" and d.list or {}) do if (e.skill or 0) <= skill and not (ns.Crafts and ns.Crafts.Knows and ns.Crafts.Knows(e.name)) then rows[#rows + 1] = e; cost = cost + (e.cost or 0) end end
  if #rows > 0 then
    table.sort(rows, function(x, y) return (x.skill or 0) > (y.skill or 0) end)      -- the ones nearest your skill first
    L[#L + 1] = { "Recipes for you now", 1, .82, .3, #rows .. ", " .. A.Money(cost, "colour") }
    for i = 1, math.min(shortN(), #rows) do L[#L + 1] = { "  " .. rows[i].name, .85, .85, .9, ("skill %d, %s"):format(rows[i].skill or 0, A.Money(rows[i].cost or 0, "colour")) } end
    if #rows > shortN() then L[#L + 1] = { ("and %d more (hold Shift)"):format(#rows - shortN()), .6, .6, .65 } end
    L[#L + 1] = { ("Seen at %s."):format(tostring(d.trainer or "a trainer")), .55, .55, .6 }
  elseif not d then L[#L + 1] = { "Recipes: talk to a trainer once and Mentor writes them down.", .6, .6, .65 } end
end
function INFO.trainer(s, L)
  local T = ns.Trainer; if not T then ns.Load("helpers"); T = ns.Trainer end; if not T then return end
  local cls, mine = s.extra, s.extra == myClass(); local book, lvl, whoIs
  if mine then book, lvl = T.Book(), tonumber(A.Safe(_G.UnitLevel, "player")) or 1
  else      -- another class: your own character of that class, when there is one
    for _, x in pairs(AzerothMentor5DB.inv or {}) do if type(x) == "table" and x.class == cls and (x.level or 0) > (lvl or 0) then lvl = x.level end end
    if not lvl then return end
    local td = AzerothMentor5DB.m and AzerothMentor5DB.m.trainerData; book = td and td.book and td.book[cls]; whoIs = A.ClassText(("Your level %d"):format(lvl), cls)
  end
  if not (book and next(book.spells or {})) then L[#L + 1] = { (whoIs and (whoIs .. ": s") or "S") .. "pells not known yet. Talk to a trainer once.", .6, .6, .65 }; return end
  local list, cost = {}, 0
  for _, e in pairs(book.spells) do if not e.used and (e.level or 0) <= lvl and (e.kind ~= "unavailable" or (e.level or 0) > 0) then list[#list + 1] = e; cost = cost + (e.cost or 0) end end
  table.sort(list, function(x, y) if (x.level or 0) ~= (y.level or 0) then return (x.level or 0) > (y.level or 0) end return (x.name or "") < (y.name or "") end)
  if #list > 0 then
    L[#L + 1] = { whoIs and (whoIs .. " can learn") or "You can learn", 1, .82, .3, #list .. ", " .. A.Money(cost, "colour") }
    for i = 1, math.min(shortN(), #list) do local e = list[i]; L[#L + 1] = { "  " .. (e.icon and ("|T" .. e.icon .. ":14:14:0:0:64:64:5:59:5:59|t ") or "") .. (e.name or "?") .. (e.rank and (" |cff8d92a0" .. e.rank .. "|r") or ""), .9, .9, .92, (e.cost or 0) > 0 and A.Money(e.cost, "colour") or "free" } end
    if #list > shortN() then L[#L + 1] = { ("and %d more (hold Shift)"):format(#list - shortN()), .6, .6, .65 } end
  else L[#L + 1] = { (whoIs or "You") .. (whoIs and ": nothing new" or ": nothing new to learn"), .6, .6, .65 } end
  local nxt; for _, e in pairs(book.spells) do if not e.used and (e.level or 0) > lvl and (not nxt or e.level < nxt) then nxt = e.level end end
  if nxt then L[#L + 1] = { "More at", 1, .82, .3, "level " .. nxt } end
end
function INFO.mail(_, L)
  local m = invMe(); local g = A.Str(A.Safe(_G.UnitGUID, "player")); local v = AzerothMentor5DB.altsv and AzerothMentor5DB.altsv[g or ""]
  local new = A.Yes(_G.HasNewMail); if new then L[#L + 1] = { "New mail is waiting", .4, .9, .45 } end
  if m and type(m.mail) == "table" and next(m.mail) then
    itemList(L, m.mail, "In your mailbox", true); local t = ago(m.seen and m.seen.mail); if t then L[#L + 1] = { "As of " .. t .. ".", .55, .55, .6 } end
  elseif not new then L[#L + 1] = { (m and m.seen and m.seen.mail) and "Empty when you last looked." or "Open your mailbox once and Mentor remembers what is in it.", .6, .6, .65 } end
end
function INFO.bank(_, L)
  local m = invMe(); if not (m and type(m.bank) == "table" and next(m.bank)) then L[#L + 1] = { "Open your bank once and Mentor remembers what is in it.", .6, .6, .65 }; return end
  if ns.Wanted and ns.Wanted.Jobs then for _, j in ipairs(ns.Wanted.Jobs()) do if (m.bank[j.e.id] or 0) > 0 then L[#L + 1] = { ("Take out %d %s for %s"):format(math.min(m.bank[j.e.id], j.left), j.e.name or "item", ns.Wanted.Who(j.e.g)), .4, .9, .45 } end end end
  itemList(L, m.bank, "In your bank", true); local t = ago(m.seen and m.seen.bank); if t then L[#L + 1] = { "As of " .. t .. ".", .55, .55, .6 } end
end
function INFO.auction(_, L)
  if not (ns.Items and ns.Items.Entries) then return end
  local ids, any = {}, false; for _, e in ipairs(ns.Items.Entries()) do if e.group == "ah" and e.rec then ids[e.rec.id] = (ids[e.rec.id] or 0) + (e.rec.count or 1); any = true end end
  if any then itemList(L, ids, "In your bags to sell here") else L[#L + 1] = { "Nothing in your bags that is worth selling here.", .6, .6, .65 } end
end
function INFO.qnew(_, L, p) QM.Lines(p, L) end
INFO.qdone, INFO.qgoal = INFO.qnew, INFO.qnew
function INFO.inn(_, L) local h = A.Str(A.Safe(_G.GetBindLocation)); if h and h ~= "" then L[#L + 1] = { "Your hearthstone", 1, .82, .3, h } end end
function MI.Info(p) local L = {}; pend = false
  if g("info") == false then return L end
  local fn = INFO[p.kind]; if not fn then return L end
  local many = (p.kind == "repair" or p.kind == "supply") and #p.s > 1
  for i, s in ipairs(p.s) do
    if i > (many and (shortN() > 10 and 4 or 2) or 1) then break end
    if many then L[#L + 1] = { s[4] or "?", .62, .85, 1 } end
    local ok, e = pcall(fn, s, L, p); if not ok then ns.Err("map icon info " .. p.kind, e) end
  end
  return L, pend
end
local function pinTip(f, again)
  local tt, p = _G.GameTooltip, f.p; if not (tt and p) then return end
  local k = byKind[p.kind]
  tt:SetOwner(f, "ANCHOR_RIGHT")
  local head = k[2]; if p.kind == "prof" then head = P.ProfName(p.s[1].extra or "?") .. " trainer" end
  local c = k[4]; if p.kind == "trainer" and p.s[1].extra then local L = _G.LOCALIZED_CLASS_NAMES_MALE; head = (type(L) == "table" and L[p.s[1].extra] or p.s[1].extra) .. " trainer"; c = MI.Colour(p) end
  tt:AddLine(head, c[1], c[2], c[3])
  local lines, waiting = MI.Info(p)
  local names, had = {}, {}; if k[7] then for _, s in ipairs(p.s) do if s[4] and not had[s[4]] and #names < 4 then had[s[4]] = true; names[#names + 1] = s[4] end end else for i, s in ipairs(p.s) do if i > 6 then names[#names + 1] = ("and %d more"):format(#p.s - 6) break end if s[4] and s[4] ~= head then names[#names + 1] = s[4] end end end
  if #names > 0 then tt:AddLine(table.concat(names, ", "), 1, 1, 1, true) end
  for _, l in ipairs(lines) do if l[5] then tt:AddDoubleLine(l[1], l[5], l[2], l[3], l[4], .9, .9, .92) else tt:AddLine(l[1], l[2], l[3], l[4], #l[1] > 60 and not l[1]:find("|T", 1, true)) end end
  local m, x, y = P.Here(); if m and x and m == p.s[1].map then tt:AddLine(("%d yards"):format(math.floor(P.Vector(m, x, y, p.x, p.y))), .7, .7, .75) end
  if f.click then tt:AddLine("Click: lead me there", .4, .9, .45) end
  tt:Show(); MI.hover = f
  if waiting and (again or 0) < 3 then ns.Sched.After(.4, function() if MI.hover == f and f:IsShown() and tt:GetOwner() == f then pinTip(f, (again or 0) + 1) end end) end      -- item names the game was still loading
end
local function newPin(parent, click)
  local f = CreateFrame("Button", nil, parent); f.click = click
  f.ring = f:CreateTexture(nil, "BACKGROUND"); f.ring:SetAllPoints(); f.ring:SetTexture(DISC)
  f.disc = f:CreateTexture(nil, "BORDER"); f.disc:SetTexture(DISC); f.disc:SetVertexColor(.07, .07, .10)
  f.t = f:CreateTexture(nil, "ARTWORK"); f.t:SetPoint("CENTER")
  if f.CreateMaskTexture and f.t.AddMaskTexture then pcall(function() f.mask = f:CreateMaskTexture(); f.mask:SetTexture(DISC, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE"); f.mask:SetAllPoints(f.t) end) end
  f.n = f:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
  f:SetScript("OnEnter", function(s2) pinTip(s2); ns.Ev.Off("MODIFIER_STATE_CHANGED", "mapicons"); ns.Ev.On("MODIFIER_STATE_CHANGED", "mapicons", function() if MI.hover == s2 and s2:IsShown() then pinTip(s2) end end) end)
  f:SetScript("OnLeave", function() MI.hover = nil; ns.Ev.Off("MODIFIER_STATE_CHANGED", "mapicons"); if _G.GameTooltip then _G.GameTooltip:Hide() end end)
  if click then
    f:RegisterForClicks("LeftButtonUp"); f:SetScript("OnClick", function(s) if s.p then P.LeadTo(s.p.s[1]) end end)
    if f.SetPassThroughButtons and not A.Yes(_G.InCombatLockdown) then pcall(f.SetPassThroughButtons, f, "RightButton") end      -- a right-click still zooms the map out
  else f:EnableMouse(true); if f.SetMouseClickEnabled then pcall(f.SetMouseClickEnabled, f, false) end end      -- minimap: hover only, clicks reach the minimap
  return f
end
-- 5.0.722: a new-quest icon is red when every quest behind it is far above you (5 levels or more, where the game's own colour turns red)
function QM.Hard(p)
  if p.kind ~= "qnew" or g("qred") == false then return false end
  local me2, any = num(A.Safe(_G.UnitLevel, "player")), false; if not me2 then return false end
  for _, s in ipairs(p.s) do for _, id in ipairs(s.ids or {}) do local q = QM.Quest(id); if not q or q.lvl <= 0 or q.lvl - me2 < 5 then return false end any = true end end
  return any
end
local function dress(f, p, size)
  f.p = p; if p.kind == "qgoal" then size = size * .7 end
  local bare = g("ring") == false      -- 5.0.722: no ring means the picture alone, without the dark plate behind it
  f:SetSize(size, size); local e = math.max(size * .08, .5); f.ring:SetShown(not bare); f.disc:SetShown(not bare)
  f.disc:ClearAllPoints(); f.disc:SetPoint("TOPLEFT", e, -e); f.disc:SetPoint("BOTTOMRIGHT", -e, e)
  local hard = QM.Hard(p); local c = hard and { 1, .2, .15 } or MI.Colour(p); if hard then f.t:SetVertexColor(1, .15, .12) else f.t:SetVertexColor(1, 1, 1) end
  f.ring:SetVertexColor(c[1], c[2], c[3])
  local tex, tc, pic, full = MI.Picture(p.kind, p.s[1].extra)      -- a square picture is cut round, a symbol is drawn as it is
  f.t:SetTexture(tex); f.t:SetTexCoord(tc[1], tc[2], tc[3], tc[4]); local z = size * (bare and 1 or full and .86 or .8); f.t:SetSize(z, z)
  if f.mask then if pic and not f.masked then f.t:AddMaskTexture(f.mask); f.masked = true elseif not pic and f.masked then f.t:RemoveMaskTexture(f.mask); f.masked = nil end end
  f:SetAlpha((tonumber(g("alpha")) or 100) / 100)
end

-- ---------- the world map ----------
local host, pool, strip = nil, {}, nil
local function canvasOf() local M = _G.WorldMapFrame; return M, M and M.ScrollContainer and M.ScrollContainer.Child end
function MI.Level() return (A.MapLevel()) end      -- above the map art and the explored parts, OpenMap's stitched art too
function MI.Paint()
  local M, canvas = canvasOf(); if not (canvas and M.GetMapID) or not A.Yes(M.IsShown, M) then return 0 end
  if not host then host = CreateFrame("Frame", nil, canvas); host:SetAllPoints(canvas) end
  host:SetFrameLevel(MI.Level(canvas))
  for _, f in ipairs(pool) do f:Hide() end
  MI.Strip()
  MI.shown = 0
  if not modOn() or g("m_on") == false then return 0 end
  local m = num(A.Safe(M.GetMapID, M)); if not m then return 0 end
  local mi = _G.C_Map and C_Map.GetMapInfo and A.Safe(C_Map.GetMapInfo, m)
  if type(mi) == "table" and num(mi.mapType) and mi.mapType < 3 then return 0 end      -- a continent or the world: hundreds of places, no use
  local w, h = canvas:GetWidth() or 0, canvas:GetHeight() or 0; if w <= 0 or h <= 0 then return 0 end
  local sc = tonumber(canvas:GetScale()) or 1; if sc <= 0 then sc = 1 end
  local size = (tonumber(g("size")) or 22) / sc
  for i, p in ipairs(MI.Group(MI.Spots(m, "map"), w, h, size)) do
    local f = pool[i]; if not f then f = newPin(host, true); pool[i] = f end
    dress(f, p, size)
    f.n:SetText("")
    f:ClearAllPoints(); f:SetPoint("CENTER", host, "TOPLEFT", p.px, -p.py); f:Show(); MI.shown = i
  end
  return MI.shown
end
-- the small button on the map: which kinds to draw
function MI.Strip()
  local M = canvasOf(); local sc = M and M.ScrollContainer; if not sc then return end
  local want = modOn() and g("btn") ~= false
  if not strip then
    if not want then return end
    strip = newPin(sc, false); strip:SetSize(28, 28); strip:SetPoint("BOTTOMLEFT", sc, "BOTTOMLEFT", 10, 10); strip.p = nil
    if strip.SetMouseClickEnabled then pcall(strip.SetMouseClickEnabled, strip, true) end
    strip.disc:SetPoint("TOPLEFT", 2, -2); strip.disc:SetPoint("BOTTOMRIGHT", -2, 2); strip.ring:SetVertexColor(ns.Theme.C("accent")); strip.t:SetTexture(I .. "INV_Misc_Map_01"); strip.t:SetTexCoord(.08, .92, .08, .92); strip.t:SetSize(21, 21)
    if strip.mask then strip.t:AddMaskTexture(strip.mask) end
    strip:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    strip:SetScript("OnEnter", function(s) local t = _G.GameTooltip; t:SetOwner(s, "ANCHOR_RIGHT"); t:SetText("Map icons"); t:AddLine("Pick what the map shows: bank, mailbox, trainers ...", 1, 1, 1, true); t:AddLine("Right-click: settings", .7, .7, .75); t:Show() end)
    strip:SetScript("OnClick", function(_, b) if b == "RightButton" then ns.Shell.OpenSetting("mapicons", "size") else MI.Menu() end end)
  end
  strip:SetFrameLevel(MI.Level(canvasOf() and select(2, canvasOf())) + 30); strip:SetShown(want and true or false)
  if not want and MI.menu then MI.menu:Hide() end
end
function MI.Menu(show)
  local M = canvasOf(); local f = MI.menu; if not strip then return end
  if not f then
    f = CreateFrame("Frame", nil, M.ScrollContainer); MI.menu = f; f:EnableMouse(true); f:SetPoint("BOTTOMLEFT", strip, "TOPLEFT", 0, 6); f:Hide(); f.rows = {}
    f.bg = f:CreateTexture(nil, "BACKGROUND"); f.bg:SetAllPoints(); f.bg:SetColorTexture(.07, .07, .10, 1)
    f.title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal"); f.title:SetPoint("TOPLEFT", 10, -8); f.title:SetText("Map icons")
    f.set = W.Button(f, "Settings", function() ns.Shell.OpenSetting("mapicons", "size") end, 70, 18); f.set:SetPoint("TOPRIGHT", -8, -6)
  elseif f:IsShown() and not show then f:Hide(); return end
  f:SetFrameLevel(strip:GetFrameLevel() + 2)
  local n = 0
  for _, k in ipairs(MI.KINDS) do if not k[6] or k[6] == myClass() then
    n = n + 1; local b = f.rows[n]
    if not b then
      b = CreateFrame("Button", nil, f); b:SetSize(140, 24); b.pin = newPin(b, false); b.pin:EnableMouse(false); b.pin:SetPoint("LEFT", 0, 0)
      b.fs = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); b.fs:SetPoint("LEFT", 26, 0); b.fs:SetPoint("RIGHT"); b.fs:SetJustifyH("LEFT"); f.rows[n] = b
      b:SetScript("OnClick", function(s) S.Set("mapicons", "k_" .. s.k[1], not kindOn(s.k)); MI.Menu(true) end)
      b:SetScript("OnEnter", function(s) local t = _G.GameTooltip; t:SetOwner(s, "ANCHOR_RIGHT"); t:SetText(s.k[2]); local o = MI.Other(s.k[1], "map")
        t:AddLine(o and (o .. " already draws these, so Mentor leaves them to it. Switch them off there, or turn off Detect in the settings.") or (kindOn(s.k) and "On. Click to hide them." or "Off. Click to show them."), 1, 1, 1, true); t:Show() end)
      b:SetScript("OnLeave", function() _G.GameTooltip:Hide() end)
    end
    b.k = k; b:ClearAllPoints(); b:SetPoint("TOPLEFT", 10 + ((n - 1) % 2) * 146, -32 - math.floor((n - 1) / 2) * 26)
    dress(b.pin, { kind = k[1], s = { {} } }, 20); local other = MI.Other(k[1], "map"); local on = kindOn(k)
    b.pin:SetAlpha(on and not other and 1 or .35); b.fs:SetText(k[2] .. (on and other and ("  |cff8d92a0" .. other .. "|r") or "")); b.fs:SetTextColor(ns.Theme.C(on and "text" or "dim")); b:Show()
  end end
  local y = -36 - math.ceil(n / 2) * 26
  if not f.who then
    f.who = {}
    for i, e in ipairs({ { "cls", "Classes", "Which class trainers the map shows: every class, or only your own." }, { "prof", "Professions", "Which profession trainers the map shows: every profession, or only the ones you have." } }) do
      local b = W.Button(f, e[2], function() S.Set("mapicons", e[1], g(e[1]) == "all" and "mine" or "all"); MI.Menu(true) end, 138, 20); b.e = e; f.who[i] = b; W.Tip(b, e[2], e[3])
    end
  end
  for i, b in ipairs(f.who) do b:ClearAllPoints(); b:SetPoint("TOPLEFT", 10 + (i - 1) * 146, y); b:SetLabel(b.e[2] .. ": " .. (g(b.e[1]) == "all" and "All" or "Yours")); b:SetSelected(g(b.e[1]) ~= "all") end
  f:SetSize(306, 64 + math.ceil(n / 2) * 26); f:Show()
end
local function later() ns.Ev.Coalesce("mapicons", 0.08, function() MI.Paint() end) end
function MI.Repaint() later() end
function MI.Hook()
  local M = _G.WorldMapFrame; if MI.hooked or not (M and M.HookScript) then return end
  MI.hooked = true
  M:HookScript("OnShow", later); M:HookScript("OnHide", function() if MI.menu then MI.menu:Hide() end end)
  if _G.hooksecurefunc then for _, fn in ipairs({ "OnMapChanged", "OnCanvasScaleChanged" }) do if type(M[fn]) == "function" then pcall(_G.hooksecurefunc, M, fn, later) end end end
  local O = rawget(_G, "OpenMapAPI")      -- OpenMap: a switch in its own menu
  if type(O) == "table" and type(O.RegisterMenuToggle) == "function" then
    pcall(O.RegisterMenuToggle, "AzerothMentor5", { id = "places", label = "Mentor places", icon = I .. "INV_Misc_Map_01", get = function() return modOn() and g("m_on") ~= false end, set = function(v) S.Set("mapicons", "m_on", v and true or false) end })
  end
  later()
end

-- ---------- the minimap ----------
local mhost, mpool, near, curMap = nil, {}, {}, nil
local ZOOM = { [0] = 233, 200, 167, 133, 100, 67 }      -- yards from the middle to the edge at each zoom, outdoors (only when the game does not tell)
function MI.Radius()
  local CM = _G.C_Minimap; local r = CM and CM.GetViewRadius and num(A.Safe(CM.GetViewRadius)); if r and r > 0 then return r end
  local z = _G.Minimap and num(A.Safe(_G.Minimap.GetZoom, _G.Minimap)); return ZOOM[z or 0] or 233
end
-- the real size of a map in yards, nil when the game gives none (then nothing is drawn: a guess would put icons in the wrong place)
local real = {}
function MI.Yards(m)
  if real[m] == nil then
    local w, h; if _G.C_Map and C_Map.GetMapWorldSize then w, h = A.Safe(C_Map.GetMapWorldSize, m) end
    if not (num(w) and num(h) and w > 0 and h > 0) then local b, o = mapBounds(m), pickOrient(); if b and o then if o == 1 then w, h = math.abs(b.h2), math.abs(b.h1) else w, h = math.abs(b.h1), math.abs(b.h2) end end end
    real[m] = (num(w) and num(h) and w > 0 and h > 0) and { w, h } or false
  end
  return real[m] or nil
end
local function hideMini() for _, f in ipairs(mpool) do f:Hide() end near = {}; MI.nearN = 0; ns.Sched.Stop("mapmini") end
local last = {}
local function place()
  local mm = _G.Minimap; local m, x, y = P.Here(); if not (mm and m and x) or m ~= curMap then hideMini(); return end
  local rot = A.Str(A.Safe(_G.GetCVar, "rotateMinimap")) == "1"; local face = rot and num(A.Safe(_G.GetPlayerFacing)) or 0; local r = MI.Radius()
  if last.x == x and last.y == y and last.f == face and last.r == r and last.near == near then return end      -- standing still: nothing to move
  last.x, last.y, last.f, last.r, last.near = x, y, face, r, near
  local half = (mm:GetWidth() or 140) / 2; local sz = MI.Yards(m); local sq = type(_G.GetMinimapShape) == "function" and A.Safe(_G.GetMinimapShape) == "SQUARE"
  for i, p in ipairs(near) do
    local dx, dy = (p.x - x) / 100 * sz[1], (y - p.y) / 100 * sz[2]      -- yards east, yards north
    if rot then local c, s = math.cos(face), math.sin(face); dx, dy = dx * c + dy * s, dy * c - dx * s end
    local inside = sq and math.max(math.abs(dx), math.abs(dy)) < r * .93 or not sq and dx * dx + dy * dy < (r * .93) ^ 2
    local f = mpool[i]; if inside then f:ClearAllPoints(); f:SetPoint("CENTER", mhost, "CENTER", dx / r * half, dy / r * half) end
    f:SetShown(inside and true or false)
  end
end
function MI.Look()      -- the slow look: which places are close enough to matter
  local mm = _G.Minimap; if not mm or not modOn() or g("mm_on") == false then hideMini(); return end
  local m, x, y = P.Here(); if not (m and x) then hideMini(); return end
  local sz = MI.Yards(m); if not sz then hideMini(); return end
  local r = MI.Radius() + 40; local list = {}
  for _, p in ipairs(MI.Spots(m, "mini")) do local dx, dy = (p.x - x) / 100 * sz[1], (p.y - y) / 100 * sz[2]; if dx * dx + dy * dy < r * r then list[#list + 1] = p end end
  if #list == 0 then hideMini(); return end
  if not mhost then mhost = CreateFrame("Frame", nil, mm); mhost:SetAllPoints(mm); mhost:SetFrameLevel((mm:GetFrameLevel() or 1) + 6) end
  curMap = m
  local size = tonumber(g("msize")) or 15; local half = (mm:GetWidth() or 140) / 2; local perYard = half / MI.Radius()
  near = MI.Group(list, sz[1] * perYard, sz[2] * perYard, size * .8); MI.nearN = #near
  for _, p in ipairs(near) do p.x, p.y = p.px / (sz[1] * perYard) * 100, p.py / (sz[2] * perYard) * 100 end      -- where it stands after stepping aside
  for i, p in ipairs(near) do local f = mpool[i]; if not f then f = newPin(mhost, false); mpool[i] = f end dress(f, p, size); f.n:SetText("") end
  for i = #near + 1, #mpool do mpool[i]:Hide() end
  place()
  ns.Sched.Every("mapmini", 0.05, place)
end
function MI.Start()
  MI.Hook(); QM.Start()
  if modOn() and g("mm_on") ~= false and _G.Minimap then ns.Sched.Every("mapminilook", 1.5, MI.Look) else ns.Sched.Stop("mapminilook"); hideMini() end
end
-- ---------- doubles: another addon draws the same places ----------
local dwin
function MI.Doubles()      -- { Questie = { "Inn", ... }, Polestar = { ... } }
  local out, n, keep = {}, 0, g("detect")
  if keep == false then S.Set("mapicons", "detect", true) end
  for _, k in ipairs(MI.KINDS) do if kindOn(k) then local o = MI.Other(k[1], "map"); if o then out[o] = out[o] or {}; table.insert(out[o], k[2]); n = n + 1 end end end
  if keep == false then S.Set("mapicons", "detect", false) end
  return out, n
end
local function dsig(d) local t = {}; for a, l in pairs(d) do t[#t + 1] = a .. ":" .. table.concat(l, ",") end table.sort(t); return table.concat(t, ";") end
function MI.Ask(force)
  if not force and (not modOn() or g("ask") == false or g("detect") == false) then return end
  if A.Yes(_G.InCombatLockdown) then ns.Sched.After(20, MI.Ask); return end
  local d, n = MI.Doubles(); local c = cfgAr(); if not force and (n == 0 or c.doubles == dsig(d)) then return end
  if not dwin then
    dwin = W.New({ key = "mapdoubles", title = "Doubles", w = 360, h = 150 })
    dwin.t = dwin.body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); dwin.t:SetPoint("TOPLEFT", 2, -2); dwin.t:SetPoint("TOPRIGHT", -2, -2); dwin.t:SetJustifyH("LEFT"); dwin.t:SetSpacing(3)
    local function done(v) cfgAr().doubles = dsig((MI.Doubles())); if v ~= nil then S.Set("mapicons", "detect", v) end dwin:Hide() end
    dwin.b1 = W.Button(dwin.body, "Use Mentor", function() done(false) end, 100, 22); dwin.b1:SetPoint("BOTTOMLEFT", 0, 0)
    dwin.b2 = W.Button(dwin.body, "Use theirs", function() done(true) end, 100, 22); dwin.b2:SetPoint("LEFT", dwin.b1, "RIGHT", 6, 0)
    dwin.b3 = W.Button(dwin.body, "Later", function() dwin:Hide() end, 70, 22); dwin.b3:SetPoint("LEFT", dwin.b2, "RIGHT", 6, 0)
    W.Tip(dwin.b1, "Use Mentor", "Mentor draws all of its own places. Switch the same ones off in the other addon, or you see two icons on one spot.")
    W.Tip(dwin.b2, "Use theirs", "Mentor leaves these to the other addon and draws the rest. When that addon is gone, Mentor's come back by themselves.")
    W.Tip(dwin.b3, "Later", "Asks again the next time you log in.")
  end
  local L = {}; for a, l in pairs(d) do L[#L + 1] = "|cffffd24d" .. a .. "|r draws: " .. table.concat(l, ", "):lower() end table.sort(L)
  dwin.t:SetText(#L > 0 and (table.concat(L, "\n") .. "\nMentor can draw these too. Pick one, so each place has one icon.") or "No other addon draws the same places.")
  dwin.fullH = 32 + (dwin.t:GetStringHeight() or 48) + 22 + 34; dwin:Apply(); dwin:Show(); dwin:Raise()
end
function MI.OnEvent() MI.Forget(); later() end
S.Define("mapicons", {
  { key = "m_on", default = true, kind = "check", label = "World map", tip = "Bank, Auction House, mailboxes, inn, flight master, repair, your trainers and more as icons on the map of a zone or city. Hover for names, click for an arrow to it.", tab = "Icons", preview = true },
  { key = "mm_on", default = true, kind = "check", label = "Minimap", tip = "The same places on your minimap while they are close. Nothing runs when none is near.", tab = "Icons", preview = true },
  { key = "btn", default = true, kind = "check", label = "Map button", tip = "A small round button in the corner of the world map: pick what the map shows.", tab = "Icons" },
  { key = "detect", default = true, kind = "check", label = "Detect", tip = "Leave a kind to Questie or Polestar when that addon already draws it, so you never see two icons on one spot. Off: Mentor draws all of its own.", tab = "Icons" },
  { key = "cls", default = "all", kind = "choice", label = "Classes", tip = "Which class trainers the world map shows, each with its class icon. The minimap always keeps to your own class.", choices = { { "mine", "Yours" }, { "all", "All" } }, tab = "Icons" },
  { key = "info", default = true, kind = "check", label = "Details", tip = "What a place has for you, when you point at its icon: a vendor's goods, what a trainer teaches and what you can learn now, what is in your mailbox and bank. Hold Shift for the long list.", tab = "Icons", preview = true },
  { key = "ask", default = true, kind = "check", label = "Doubles", tip = "Tells you once when another addon draws the same places, and asks which one to use. It asks again only when something changes.", tab = "Icons" },
  { key = "prof", default = "all", kind = "choice", label = "Professions", tip = "Which profession trainers the world map shows, each with the profession's icon. Yours: only the ones you have. The minimap always keeps to yours.", choices = { { "mine", "Yours" }, { "all", "All" } }, tab = "Icons" },
  { key = "qlow", default = false, kind = "check", label = "Low quests", tip = "Also show new quests far below your level (grey ones).", tab = "Quests" },
  { key = "qred", default = true, kind = "check", label = "Red", tip = "New quests 5 or more levels above you get a red icon. An icon stays yellow while one quest behind it fits you.", tab = "Quests" },
  { key = "qunsure", default = true, kind = "check", label = "Unsure", tip = "Also show Forever's own quests, where Mentor does not know if another quest comes first.", tab = "Quests" },
  { key = "qrepeat", default = false, kind = "check", label = "Repeatable", tip = "Also show quests you can do again and again, such as cloth and token turn-ins.", tab = "Quests" },
  { key = "size", default = 22, kind = "slider", min = 12, max = 44, step = 1, label = "Map size", tip = "How big the icons are on the world map. They keep this size when you zoom.", tab = "Look", preview = true },
  { key = "msize", default = 15, kind = "slider", min = 8, max = 30, step = 1, label = "Minimap size", tip = "How big the icons are on the minimap.", tab = "Look", preview = true },
  { key = "alpha", default = 100, kind = "slider", min = 20, max = 100, step = 5, label = "Opacity", tip = "How solid the icons are.", tab = "Look", preview = true },
  { key = "ring", default = true, kind = "check", label = "Ring", tip = "A ring round each icon in the colour of its kind. Off: the picture alone, without a border.", tab = "Look", preview = true },
})
do local rows = {}; for _, k in ipairs(MI.KINDS) do rows[#rows + 1] = { key = "k_" .. k[1], default = k[5], kind = "check", class = k[6], label = k[2], tip = k[2] .. " icons on the world map and the minimap.", tab = k[7] and "Quests" or "Kinds", preview = true } end S.Define("mapicons", rows) end
S.OnChange("mapicons", "mapicons", function() MI.Forget(); QM.Forget(); last = {}; MI.Start(); MI.Look(); later() end)
function MI.Preview()
  ns.Preview.Show("mapicons", "Map icons", function(p)
    local sz, ms, x, y = tonumber(g("size")) or 22, tonumber(g("msize")) or 15, 0, 0
    p:Box(0, 0, 250, 150, .16, .15, .13, 1)
    for _, k in ipairs(MI.KINDS) do if kindOn(k) then
      p:Icon(10 + x, 10 + y, sz, k[1] == "trainer" and "Interface\\Icons\\ClassIcon_" .. ((myClass() or "Mage"):sub(1, 1) .. (myClass() or "Mage"):sub(2):lower()) or k[3]); p:Text(10 + x + sz + 4, 10 + y + sz / 2 - 6, k[2], k[4][1], k[4][2], k[4][3], 90); y = y + sz + 6; if y + sz > 140 then y = 0; x = x + 120 end
    end end
    if g("info") ~= false then p:Text(0, 180, "Tailoring trainer", .4, .9, .85); p:Text(0, 196, "Your skill 104 / 150. Teaches Expert: skill 125, level 20, 45s", .85, .85, .9, 250) end
    p:Text(0, 158, "Minimap:", .7, .7, .7); local mx = 60; for _, k in ipairs(MI.KINDS) do if kindOn(k) and mx < 235 then p:Icon(mx, 156, ms, k[3]); mx = mx + ms + 4 end end
  end)
end
function MI.Report()
  local M, canvas = canvasOf(); local m, x, y = P.Here(); local L = { "Map icons check" }
  L[#L + 1] = ("on %s | world map %s, minimap %s, detect %s | map hook %s"):format(tostring(modOn()), tostring(g("m_on")), tostring(g("mm_on")), tostring(g("detect")), tostring(MI.hooked == true))
  L[#L + 1] = ("you: map %s (%s) at %s | orientation check %s"):format(tostring(m), tostring(m and P.MapName(m)), x and ("%.1f, %.1f"):format(x, y) or "hidden", tostring(pickOrient()))
  local sz = m and MI.Yards(m); L[#L + 1] = ("map size in yards %s | minimap radius %s | near you now %d | rotate %s"):format(sz and ("%.0f x %.0f"):format(sz[1], sz[2]) or "not known: no minimap icons", tostring(MI.Radius()), MI.nearN or 0, tostring(A.Safe(_G.GetCVar, "rotateMinimap")))
  L[#L + 1] = ("open map: %s, drawn %s, canvas %s x %s at scale %s, level %s"):format(tostring(M and M.GetMapID and A.Safe(M.GetMapID, M)), tostring(MI.shown), canvas and math.floor(canvas:GetWidth() or 0) or "-", canvas and math.floor(canvas:GetHeight() or 0) or "-", tostring(canvas and canvas:GetScale()), tostring(host and host:GetFrameLevel()))
  do local lv, how = A.MapLevel(); L[#L + 1] = ("icon level %s (from: %s) | OpenMap running: %s"):format(tostring(lv), how, tostring(rawget(_G, "OpenMapAPI") ~= nil)) end
  local at = (M and A.Yes(M.IsShown, M) and num(A.Safe(M.GetMapID, M))) or m
  L[#L + 1] = QM.Report(at)
  for _, k in ipairs(MI.KINDS) do if not k[7] then L[#L + 1] = ("  %s: %s, %d on map %s%s%s"):format(k[2], kindOn(k) and "on" or "off", at and #P.List(at, k[1], MI.All(k[1], "map")) or 0, tostring(at), MI.Other(k[1], "map") and (", map left to " .. MI.Other(k[1], "map")) or "", MI.Other(k[1], "mini") and (", minimap left to " .. MI.Other(k[1], "mini")) or "") end end
  return table.concat(L, "\n")
end
ns.Ev.Login("mapicons", function() ns.Sched.After(4, MI.Start, "map icons"); ns.Sched.After(14, function() MI.Ask() end, "map doubles") end)
-- ====================================================================================================================================================
-- 5.0.851 The flight map: your turn-ins, quest goals and new quests as icons on the flight master's map, and beside it a list of where to fly for them.
-- Mentor knows where quest people stand in the world, but not how this map is drawn. It works that out from the flight points themselves: it knows where the flight masters of some of them
-- stand, compares that with where the map shows them, and lays everything else on the same scale. When that does not fit, it draws nothing rather than something wrong.
-- ====================================================================================================================================================
do
local FM = {}; ns.FlightMap = FM
local T = { ["booty bay"] = { "Gyll", "Gringer" }, stonard = { "Thysta" }, ["nethergarde keep"] = { "Alexandra Constantine" }, ["sentinel hill"] = { "Thor" }, darkshire = { "Felicia Maline" }, lakeshire = { "Ariena Stormfeather" }, stormwind = { "Dungar Longdrink" }, ["stormwind city"] = { "Dungar Longdrink" },
  ["morgan's vigil"] = { "Borgus Stoutarm" }, ["flame crest"] = { "Vahgruk" }, kargath = { "Gorrik" }, ["thorium point"] = { "Lanie Reed", "Grisha" }, thelsamar = { "Thorgrum Borrelson" }, ironforge = { "Gryth Thurden" }, ["menethil harbor"] = { "Shellei Brondir" }, ["refuge pointe"] = { "Cedrik Prose" },
  hammerfall = { "Urda" }, southshore = { "Darla Harris" }, ["tarren mill"] = { "Zarise" }, ["aerie peak"] = { "Guthrum Thunderfist" }, ["the sepulcher"] = { "Karos Razok" }, ["revantusk village"] = { "Gorkas" }, ["chillwind camp"] = { "Bibilfaz Featherwhistle" }, undercity = { "Michael Garrett" }, ["light's hope chapel"] = { "Khaelyn Steelwing", "Georgia" },
  gadgetzan = { "Bera Stonehammer", "Bulkrek Ragefist" }, ["cenarion hold"] = { "Cloud Skydancer", "Runk Windtamer" }, ["marshal's refuge"] = { "Gryfe" }, theramore = { "Baldruc" }, ["theramore isle"] = { "Baldruc" }, ["brackenwall village"] = { "Shardi" }, ["feathermoon"] = { "Fyldren Moonfeather" }, ["feathermoon stronghold"] = { "Fyldren Moonfeather" },
  ["camp mojache"] = { "Shyn" }, ["nijel's point"] = { "Baritanas Skyriver" }, ["shadowprey village"] = { "Thalon" }, ["thunder bluff"] = { "Tal" }, ["camp taurajo"] = { "Omusa Thunderhorn" }, ["the crossroads"] = { "Devrak" }, crossroads = { "Devrak" }, ratchet = { "Bragok" }, orgrimmar = { "Doras" }, ["sun rock retreat"] = { "Tharm" },
  ["stonetalon peak"] = { "Teloren" }, ["splintertree post"] = { "Vhulgra" }, auberdine = { "Caylais Moonfeather" }, astranaar = { "Daelyshia" }, ["brackenwall"] = { "Shardi" }, moonglade = { "Sindrayl", "Faustron" }, ["nighthaven"] = { "Sindrayl", "Faustron" }, ["rut'theran village"] = { "Vesprystus" }, ["talonbranch glade"] = { "Mishellena" }, ["bloodvenom post"] = { "Brakkar" }, everlook = { "Maethrya", "Yugrek" }, valormok = { "Kroum" }, ["talrendis point"] = { "Jarrodenus" }, ["freewind post"] = { "Nyse" }, thalanaar = { "Thyssiana" }, ["zoram'gar outpost"] = { "Andruk" } }
local KIND = { qdone = { "Interface\\GossipFrame\\ActiveQuestIcon", "Turn in", { .45, 1, .35 } }, qgoal = { I .. "Ability_Hunter_SniperShot", "Goal", { .45, .75, 1 } }, qnew = { "Interface\\GossipFrame\\AvailableQuestIcon", "New", { 1, .82, .1 } } }
local function fg(k) return S.Get("mapicons", k) end
local function shown(f) return type(f) == "table" and A.Yes(f.IsVisible, f) end
-- the map's own frame: everything is placed from its lower left corner
local function board()
  local t = _G.TaxiFrame; if shown(t) then local r = _G.TaxiRouteMap or t.InsetBg or _G.TaxiMap or t.MapTexture or t; return r, t, 1 end
  local f = _G.FlightMapFrame; if shown(f) then local c = f.ScrollContainer and f.ScrollContainer.Child; if c then return c, f, 1 / (num(A.Safe(c.GetScale, c)) or 1) end end
end
-- the flight points on it: { i, name, x, y (0-1 from the lower left), kind }
local function nodes()
  local out = {}; local b, f = board(); if not b then return out end
  if f == _G.FlightMapFrame and _G.C_TaxiMap and _G.C_TaxiMap.GetAllTaxiNodes then
    local l = A.Safe(_G.C_TaxiMap.GetAllTaxiNodes, A.Safe(f.GetMapID, f) or A.Safe(_G.GetTaxiMapID)); local st = _G.Enum and _G.Enum.FlightPathState or {}
    for _, n in ipairs(type(l) == "table" and l or {}) do local p = n.position; if p and num(p.x) and n.state ~= st.Unreachable then out[#out + 1] = { i = n.slotIndex, name = A.Str(n.name) or "?", x = p.x, y = 1 - p.y, kind = n.state == st.Current and "CURRENT" or "REACHABLE" } end end
    return out
  end
  local bw, bh, bl, bb = num(A.Safe(b.GetWidth, b)), num(A.Safe(b.GetHeight, b)), num(A.Safe(b.GetLeft, b)), num(A.Safe(b.GetBottom, b))
  for i = 1, num(A.Safe(_G.NumTaxiNodes)) or 0 do
    local k = A.Str(A.Safe(_G.TaxiNodeGetType, i)); local x, y = A.Safe(_G.TaxiNodePosition, i); x, y = num(x), num(y)
    local bt = _G["TaxiButton" .. i]; local cx, cy; if bt and bt.GetCenter and bw and bh and bl and bb and bw > 0 then cx, cy = A.Safe(bt.GetCenter, bt) end      -- where the button really is, whatever way the numbers run
    if num(cx) and num(cy) then x, y = (cx - bl) / bw, (cy - bb) / bh end
    if x and y and k and k ~= "NONE" then out[#out + 1] = { i = i, name = A.Str(A.Safe(_G.TaxiNodeName, i)) or "?", x = x, y = y, kind = k } end
  end
  return out
end
FM.Nodes = nodes
-- the towns a flight master flies from ("Bibilfaz Featherwhistle" -> { "chillwind camp" }), in small letters as the flight map writes them
local towns
function FM.Towns(who) if not towns then towns = {}; for t, l in pairs(T) do for _, n in ipairs(l) do towns[n] = towns[n] or {}; table.insert(towns[n], t) end end end return towns[who or ""] end
-- one line through the points (least squares): v = a * u + b
local function line(pts, u, v)
  local n, su, sv, suu, suv = #pts, 0, 0, 0, 0; for _, p in ipairs(pts) do su, sv, suu, suv = su + p[u], sv + p[v], suu + p[u] * p[u], suv + p[u] * p[v] end
  local d = n * suu - su * su; if n < 2 or math.abs(d) < 1e-6 then return nil end
  local a = (n * suv - su * sv) / d; return a, (sv - a * su) / n
end
-- -> { inst, ax, bx, ay, by, n, err }: world place -> place on this map
function FM.Fit(list)
  local by, pts, seen = {}, {}, {}; for _, r in ipairs(PD.WORLD_SPOTS and PD.WORLD_SPOTS.flight or {}) do by[r[4]] = r end
  for _, n in ipairs(list) do local who = T[(n.name:lower():gsub(",.*$", ""))]; local r; for _, w in ipairs(who or {}) do r = r or by[w] end if r then pts[#pts + 1] = { inst = r[1], n = r[2], w = r[3], x = n.x, y = n.y, name = n.name }; seen[n.name] = true end end
  -- what the lists do not know the game may: the same point on the map of its zone
  local CT, CM = _G.C_TaxiMap, _G.C_Map
  if CT and CT.GetTaxiNodesForMap and CM and CM.GetMapChildrenInfo and CM.GetWorldPosFromMapPos and #pts < 3 then
    local want = {}; for _, n in ipairs(list) do if not seen[n.name] then want[n.name] = n end end
    local m = P.Here(); local top = m; for _ = 1, 6 do local i = top and A.Safe(CM.GetMapInfo, top); if type(i) ~= "table" or i.mapType == 2 then break end top = num(i.parentMapID) end
    for _, z in ipairs(top and A.Safe(CM.GetMapChildrenInfo, top, 3, true) or {}) do for _, t in ipairs(A.Safe(CT.GetTaxiNodesForMap, z.mapID) or {}) do
      local n = A.Str(t.name); n = n and want[n]; if n and t.position then local inst, v = A.Safe(CM.GetWorldPosFromMapPos, z.mapID, t.position); if num(inst) and v and v.GetXY then local a, b = v:GetXY(); if num(a) and num(b) then pts[#pts + 1] = { inst = inst, n = a, w = b, x = n.x, y = n.y, name = n.name }; want[n.name] = nil end end end
    end end
  end
  for _ = 1, 4 do
    if #pts < 3 then return nil, "only " .. #pts .. " known flight points" end
    local ax, bx = line(pts, "w", "x"); local ay, by2 = line(pts, "n", "y"); if not (ax and ay) then return nil, "no scale" end
    local worst, wi, sum = 0, nil, 0; for i, p in ipairs(pts) do local e = math.sqrt((ax * p.w + bx - p.x) ^ 2 + (ay * p.n + by2 - p.y) ^ 2); sum = sum + e; if e > worst then worst, wi = e, i end end
    if worst <= .03 then return { inst = pts[1].inst, ax = ax, bx = bx, ay = ay, by = by2, n = #pts, err = sum / #pts } end
    table.remove(pts, wi)      -- one that does not stand where the list says: without it
  end
  return nil, "the points do not fit"
end
-- where somebody stands in the world: "c2277" -> inst, north, west
local function world(k)
  local X = ns.FDB and ns.FDB.Db(); X = X and X.qpos; local s = X and X[k]; if type(s) ~= "string" then return nil end
  local i, a, b = s:match("^(%d+):(%-?%d+),(%-?%d+)"); return tonumber(i), tonumber(a), tonumber(b)
end
local function worldOf(m, x, y)      -- a place on a zone map -> world
  local b, o = mapBounds(m), pickOrient(); if not (b and o) then return nil end
  if o == 1 then return b.inst, b.f1 - y / 100 * b.h1, b.f2 - x / 100 * b.h2 end return b.inst, b.f2 - y / 100 * b.h2, b.f1 - x / 100 * b.h1
end
local function nameOf(k) local id = tonumber(k:sub(2)); return k:sub(1, 1) == "c" and ns.FDB.Npc(id) or ns.FDB.Have("obj") and ns.FDB.ObjName(id) or nil end
-- what there is to do: { kind, id, name (the quest), who, inst, n, w }. New quests come in small portions: there are thousands to look at
function FM.Collect()
  local out, log = {}, QM.Log(); local L = AzerothMentor5DB.m and AzerothMentor5DB.m.questLearn or {}
  for id, e in pairs(log) do
    local q = QM.Quest(id); local nm = e.name or q and q.name or "Quest " .. id
    if e.done then
      local l = L[id]; local i, a, b, who
      for k in (q and q.to or ""):gmatch("[co]%d+") do local i2, a2, b2 = world(k); if i2 and not i then i, a, b, who = i2, a2, b2, nameOf(k) elseif not i2 and not who then who = nameOf(k) end end
      if not i and l and l.m then i, a, b = worldOf(l.m, l.x, l.y); who = l.n end
      if not i then      -- nobody knows: the game's own pointer for it
        local C = _G.C_QuestLog; local m, x, y; if C and C.GetNextWaypoint then m, x, y = A.Safe(C.GetNextWaypoint, id) end
        if num(m) and num(x) and num(y) and x > 0 and y > 0 then i, a, b = worldOf(m, x * 100, y * 100) end
      end
      out[#out + 1] = { kind = "qdone", id = id, name = nm, who = who, inst = i, n = a, w = b, lvl = e.lvl or q and q.lvl }
    elseif q then
      for g1 in q.goals:gmatch("[^;]+") do      -- one mark for each goal that is still open
        local item, l = g1:match("^i(%d+)=(.+)$"); local inf = item and A.ItemInfo(tonumber(item)); local what; if item then what = inf and inf.name else what = nameOf(g1) end
        if QM.GoalLeft(id, what) then for k in (l or g1):gmatch("[co]%d+") do local i, a, b = world(k); if i then out[#out + 1] = { kind = "qgoal", id = id, name = nm, who = (item and what and what .. ", " or "") .. (nameOf(k) or ""), inst = i, n = a, w = b, lvl = e.lvl or q.lvl }; break end end end
      end
    end
  end
  return out, log
end
local fresh, job = {}, 0
function FM.New(inst, log, done)      -- new quests on this continent -> done(list)
  job = job + 1; local me2 = job; local D = ns.FDB.Db(); local qx, qpos = D and D.qx, D and D.qpos; if not (qx and qpos) then return end
  local ids, out = {}, {}; for id in pairs(qx) do ids[#ids + 1] = id end local at = 0
  local function step()
    if me2 ~= job or not board() then return end
    for _ = 1, 260 do at = at + 1; local id = ids[at]; if not id then done(out); return end
      local s = qx[id]; local mn = type(s) == "string" and tonumber(s:match("^[^\t]*\t(%d*)")); local lv = num(A.Safe(_G.UnitLevel, "player")) or 1
      if mn and mn <= lv then local q = QM.Quest(id); local k = q and q.from:match("[co]%d+"); if k then local i, a, b = world(k); if i == inst and QM.Can(q, log) then out[#out + 1] = { kind = "qnew", id = id, name = q.name, who = nameOf(k), inst = i, n = a, w = b, lvl = q.lvl } end end end
    end
    ns.Sched.After(.01, step)
  end
  step()
end
-- ---------- drawing ----------
local host, pins, win = nil, {}, nil
local function levelText(l) local r, g2, b = 1, .82, .3; local c = num(l) and l > 0 and _G.GetQuestDifficultyColor and A.Safe(_G.GetQuestDifficultyColor, l); if type(c) == "table" and num(c.r) then r, g2, b = c.r, c.g, c.b end return num(l) and l > 0 and ("|cff%02x%02x%02x[%d]|r "):format(r * 255, g2 * 255, b * 255, l) or "" end
local function near(st, p)      -- the flight point closest to it, and how far that is on foot in yards
  local best, bd; for _, n in ipairs(st.nodes) do if n.kind ~= "DISTANT" then local d = math.sqrt(((n.x - p.x) / st.fit.ax) ^ 2 + ((n.y - p.y) / st.fit.ay) ^ 2); if not bd or d < bd then best, bd = n, d end end end
  return best, bd
end
local function town(n) return (n.name:gsub(",.*$", "")) end
local function pin(i)
  local f = pins[i]; if f then return f end
  f = CreateFrame("Button", nil, host); pins[i] = f; f.bg = f:CreateTexture(nil, "BACKGROUND"); f.bg:SetTexture(DISC); f.bg:SetVertexColor(0, 0, 0, .75); f.ring = f:CreateTexture(nil, "BACKGROUND", nil, -1); f.ring:SetTexture(DISC); f.ring:SetAllPoints(); f.bg:SetPoint("TOPLEFT", 1.5, -1.5); f.bg:SetPoint("BOTTOMRIGHT", -1.5, 1.5)
  f.t = f:CreateTexture(nil, "ARTWORK"); f.t:SetPoint("CENTER"); f.n = f:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall"); f.n:SetPoint("BOTTOMRIGHT", 5, -3)
  f:SetScript("OnEnter", function(s)
    local GT = _G.GameTooltip; if not GT then return end
    local k = KIND[s.kind]; GT:SetOwner(s, "ANCHOR_RIGHT"); GT:SetText(s.kind == "qdone" and "Turn in here" or s.kind == "qgoal" and "Quest goal" or s.kind == "qnew" and "New quests" or k[2], k[3][1], k[3][2], k[3][3])
    for j, p in ipairs(s.list) do if j > 9 then GT:AddLine("and " .. (#s.list - 9) .. " more", .6, .6, .65); break end GT:AddLine(levelText(p.lvl) .. p.name .. (p.who and "  |cff9aa0b0" .. p.who .. "|r" or ""), 1, 1, 1) end
    if s.node then GT:AddLine(s.node.kind == "CURRENT" and ("You are at the closest flight point, about %d yards away."):format(s.yards) or ("Closest: %s, then about %d yards. Click to fly."):format(town(s.node), s.yards), .5, .9, .55, true) end
    GT:Show()
  end)
  f:SetScript("OnLeave", function() if _G.GameTooltip then _G.GameTooltip:Hide() end end)
  f:SetScript("OnClick", function(s) FM.Fly(s.node) end)
  return f
end
function FM.Fly(n) if not n or n.kind ~= "REACHABLE" or not n.i or A.InCombat() then return end if _G.GameTooltip then _G.GameTooltip:Hide() end if _G.TakeTaxiNode then pcall(_G.TakeTaxiNode, n.i) end end
local KEY = { qdone = "fm_done", qgoal = "fm_goal", qnew = "fm_new" }
local function wanted(k) return fg(KEY[k] or "fm_k_" .. k) ~= false end
-- the places the filter can add, as on the main map: { key, name }
FM.PLACES = { "trainer", "prof", "inn", "bank", "auction", "repair", "supply", "stable", "battle" }
for _, k in ipairs(FM.PLACES) do local b = byKind[k]; KIND[k] = { b[3], b[2], b[4] } end
local function places(kind, st)      -- the people of one kind on this continent, your side and what you can use
  local out, side, cls = {}, mySide(), myClass(); local need = kind == "prof" and P.NeededProfs() or nil
  for _, r in ipairs(PD.WORLD_SPOTS and PD.WORLD_SPOTS[kind] or {}) do
    local s = r[6] == "A" and "A" or r[6] == "H" and "H" or (PD.WORLD_SIDE or {})[r[6]]
    if r[1] == st.fit.inst and not (s and side and s ~= side) and not (kind == "trainer" and r[7] ~= cls) and not (need and not need[r[7]]) then
      local x, y = st.fit.ax * r[3] + st.fit.bx, st.fit.ay * r[2] + st.fit.by; if x > 0 and x < 1 and y > 0 and y < 1 then out[#out + 1] = { kind = kind, name = r[4], who = r[5] ~= "" and r[5] or nil, x = x, y = y, extra = r[7] ~= "" and r[7] or nil } end
    end
  end
  return out
end
local state
function FM.Draw()
  local st = state; local b, f, k = board(); if not (st and b) then return end
  if not host then host = CreateFrame("Frame", "AM5FlightPins", b) end
  host:SetParent(b.GetObjectType and b:GetObjectType() == "Texture" and f or b); host:ClearAllPoints(); host:SetAllPoints(b); host:SetFrameLevel((num(A.Safe(f.GetFrameLevel, f)) or 1) + 12); host:Show()
  local w, h = num(b:GetWidth()) or 1, num(b:GetHeight()) or 1; local size = (tonumber(fg("fm_size")) or 18) * k; local groups = {}
  if fg("fm_pins") ~= false and st.fit then
    for _, kind in ipairs({ "qdone", "qgoal", "qnew" }) do if wanted(kind) then for _, p in ipairs(st.all) do if p.kind == kind and p.x then
      local g2; local reach = size * (kind == "qnew" and 2.2 or .8)      -- new quests: one mark for a whole camp
      for _, q in ipairs(groups) do if q.kind == kind and math.abs(q.x - p.x) * w < reach and math.abs(q.y - p.y) * h < reach then g2 = q break end end
      if g2 then g2.list[#g2.list + 1] = p else groups[#groups + 1] = { kind = kind, x = p.x, y = p.y, list = { p } } end
    end end end end
  end
  if fg("fm_pins") ~= false and st.fit then for _, kind in ipairs(FM.PLACES) do if fg("fm_k_" .. kind) == true and not (kind == "stable" and myClass() ~= "HUNTER") then
    local reach = size * 1.3; for _, p in ipairs(places(kind, st)) do local g2; for _, q in ipairs(groups) do if q.kind == kind and math.abs(q.x - p.x) * w < reach and math.abs(q.y - p.y) * h < reach then g2 = q break end end
      if g2 then g2.list[#g2.list + 1] = p else groups[#groups + 1] = { kind = kind, x = p.x, y = p.y, list = { p } } end end
  end end end
  local put = {}; for _, n in ipairs(st.nodes) do put[#put + 1] = { n.x * w, n.y * h, 9 * k } end      -- never on top of a flight point, nor of each other
  for i, q in ipairs(groups) do
    local s = pin(i); local sz = q.kind == "qdone" and size * 1.3 or KEY[q.kind] and q.kind ~= "qnew" and size or size * .82; local x, y = q.x * w, q.y * h
    for turn = 0, 11 do
      local a, r = turn * 2.4, turn == 0 and 0 or sz * (.75 + turn * .09); local px, py = x + math.cos(a) * r, y + math.sin(a) * r; local free = true
      for _, o in ipairs(put) do if (o[1] - px) ^ 2 + (o[2] - py) ^ 2 < (o[3] + sz * .48) ^ 2 then free = false break end end
      if free or turn == 11 then x, y = px, py; break end
    end
    put[#put + 1] = { x, y, sz * .48 }
    s.kind, s.list = q.kind, q.list; s.node, s.yards = near(st, q); s.yards = math.floor((s.yards or 0) / 10 + .5) * 10
    s:SetSize(sz, sz); s:ClearAllPoints(); s:SetPoint("CENTER", host, "BOTTOMLEFT", x, y); local c = KIND[q.kind]; s.ring:SetVertexColor(c[3][1], c[3][2], c[3][3], 1); if KEY[q.kind] then s.t:SetTexture(c[1]); s.t:SetTexCoord(0, 1, 0, 1) else local tx, tc = MI.Picture(q.kind, #q.list == 1 and q.list[1].extra or nil); s.t:SetTexture(tx); s.t:SetTexCoord(tc[1], tc[2], tc[3], tc[4]) end s.t:SetSize(sz * .72, sz * .72); s.n:SetText(#q.list > 1 and #q.list or ""); s.n:SetTextColor(1, 1, 1); s:SetAlpha(q.kind == "qnew" and .9 or 1); s:SetFrameLevel((num(host:GetFrameLevel()) or 1) + (q.kind == "qdone" and 3 or q.kind == "qgoal" and 2 or 1)); s:Show()
  end
  for i = #groups + 1, #pins do pins[i]:Hide() end
  FM.Filter(k); FM.List()
end
-- ---------- the filter: a round button in the corner, like the one on the main map ----------
local btn, menu
function FM.Filter(k)
  if not btn then
    btn = newPin(host, false); btn.disc:SetPoint("TOPLEFT", 2, -2); btn.disc:SetPoint("BOTTOMRIGHT", -2, 2); btn.ring:SetVertexColor(ns.Theme.C("accent")); btn.t:SetTexture(I .. "INV_Misc_Map_01"); btn.t:SetTexCoord(.08, .92, .08, .92); btn.t:SetSize(21, 21); if btn.mask then btn.t:AddMaskTexture(btn.mask) end
    if btn.SetMouseClickEnabled then pcall(btn.SetMouseClickEnabled, btn, true) end btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    btn:SetScript("OnEnter", function(s) local t = _G.GameTooltip; if not t then return end t:SetOwner(s, "ANCHOR_RIGHT"); t:SetText("Filter"); t:AddLine("Pick what the flight map shows.", 1, 1, 1, true); t:AddLine("Right-click: settings", .7, .7, .75); t:Show() end); btn:SetScript("OnLeave", function() if _G.GameTooltip then _G.GameTooltip:Hide() end end)
    btn:SetScript("OnClick", function(_, b) if b == "RightButton" then ns.Shell.OpenSetting("mapicons", "fm_on") else FM.Menu() end end)
  end
  btn:SetParent(host); btn:SetSize(28, 28); btn:SetScale(k or 1); btn:ClearAllPoints(); btn:SetPoint("BOTTOMLEFT", host, "BOTTOMLEFT", 10, 10); btn:SetFrameLevel((num(host:GetFrameLevel()) or 1) + 20); btn:Show()
  if menu and menu:IsShown() then FM.Menu(true) end
end
local function counts(kind) if not state then return 0 end if KEY[kind] then local n, seen = 0, {}; for _, p in ipairs(state.all) do if p.kind == kind and p.x and not seen[p.id] then seen[p.id] = true; n = n + 1 end end return n end return state.fit and #places(kind, state) or 0 end
function FM.Menu(keep)
  if not btn then return end
  if not menu then
    menu = CreateFrame("Frame", nil, host); menu:EnableMouse(true); menu:Hide(); menu.rows = {}; menu.bg = W.RTex(menu, "BACKGROUND", nil, "card"); menu.bg:SetAllPoints(); menu.bg:SetColorTexture(.07, .07, .10, 1)
    menu.title = menu:CreateFontString(nil, "OVERLAY", "GameFontNormal"); menu.title:SetPoint("TOPLEFT", 10, -8); menu.title:SetText("Filter")
    menu.set = W.Button(menu, "Settings", function() ns.Shell.OpenSetting("mapicons", "fm_on") end, 70, 18); menu.set:SetPoint("TOPRIGHT", -8, -6)
  elseif menu:IsShown() and not keep then menu:Hide(); return end
  menu:SetParent(host); menu:SetScale(btn:GetScale() or 1); menu:ClearAllPoints(); menu:SetPoint("BOTTOMLEFT", btn, "TOPLEFT", 0, 6); menu:SetFrameLevel((num(btn:GetFrameLevel()) or 1) + 4)
  local l = { { "qdone", "Turn-ins" }, { "qgoal", "Goals" }, { "qnew", "New quests" }, { "low", "Low quests" } }; for _, k in ipairs(FM.PLACES) do if k ~= "stable" or myClass() == "HUNTER" then l[#l + 1] = { k, KIND[k][2] } end end l[#l + 1] = { "list", "Flights list" }
  for i, e in ipairs(l) do
    local b = menu.rows[i]
    if not b then
      b = CreateFrame("Button", nil, menu); b:SetSize(146, 24); menu.rows[i] = b; b.ring = b:CreateTexture(nil, "BACKGROUND"); b.ring:SetTexture(DISC); b.ring:SetSize(20, 20); b.ring:SetPoint("LEFT"); b.disc = b:CreateTexture(nil, "BORDER"); b.disc:SetTexture(DISC); b.disc:SetVertexColor(.07, .07, .10); b.disc:SetSize(17, 17); b.disc:SetPoint("CENTER", b.ring)
      b.t = b:CreateTexture(nil, "ARTWORK"); b.t:SetSize(14, 14); b.t:SetPoint("CENTER", b.ring); b.fs = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); b.fs:SetPoint("LEFT", 26, 0); b.fs:SetPoint("RIGHT"); b.fs:SetJustifyH("LEFT")
      b.hl = b:CreateTexture(nil, "HIGHLIGHT"); b.hl:SetAllPoints(); b.hl:SetColorTexture(1, 1, 1, .07)
      b:SetScript("OnClick", function(s) S.Set("mapicons", s.key, fg(s.key) ~= true); FM.Menu(true) end)
      b:SetScript("OnEnter", function(s) local t = _G.GameTooltip; if not t then return end t:SetOwner(s, "ANCHOR_RIGHT"); t:SetText(s.nm); t:AddLine(s.key == "qlow" and "New quests far below your level, here and on the main map." or fg(s.key) == true and "On. Click to hide." or "Off. Click to show.", 1, 1, 1, true); t:Show() end); b:SetScript("OnLeave", function() if _G.GameTooltip then _G.GameTooltip:Hide() end end)
    end
    b.nm, b.key = e[2], KEY[e[1]] or e[1] == "low" and "qlow" or e[1] == "list" and "fm_list" or "fm_k_" .. e[1]; local on = fg(b.key) == true; local kd = KIND[e[1]]; local c = kd and kd[3] or { .6, .62, .7 }
    if kd and not KEY[e[1]] then local tx, tc = MI.Picture(e[1]); b.t:SetTexture(tx); b.t:SetTexCoord(tc[1], tc[2], tc[3], tc[4]) else b.t:SetTexture(kd and kd[1] or e[1] == "low" and KIND.qnew[1] or I .. "Ability_Mount_Gryphon_01"); if e[1] == "list" then b.t:SetTexCoord(.08, .92, .08, .92) else b.t:SetTexCoord(0, 1, 0, 1) end end
    b.t:SetDesaturated(e[1] == "low"); b.ring:SetVertexColor(c[1], c[2], c[3]); for _, x in ipairs({ b.ring, b.disc, b.t }) do x:SetAlpha(on and 1 or .35) end
    local n = on and (kd and counts(e[1]) or nil); b.fs:SetText(e[2] .. (n and "  |cff8d92a0" .. n .. "|r" or "")); b.fs:SetTextColor(ns.Theme.C(on and "text" or "dim")); b:ClearAllPoints(); b:SetPoint("TOPLEFT", 10 + ((i - 1) % 2) * 150, -32 - math.floor((i - 1) / 2) * 26); b:Show()
  end
  for i = #l + 1, #menu.rows do menu.rows[i]:Hide() end
  menu:SetSize(316, 40 + math.ceil(#l / 2) * 26); menu:Show()
end
-- ---------- where to fly ----------
local tab = "all"
local function cost(i) local c = i and num(A.Safe(_G.TaxiNodeCost, i)); return c and c > 0 and A.Money(c, "icons") or nil end
local function flyTime(n)
  local d = AzerothMentor5DB.m and AzerothMentor5DB.m.smallhelpFlights; local z = A.Str(A.Safe(_G.GetMinimapZoneText)); local s = type(d) == "table" and z and d[z .. ">" .. n.name]; return tonumber(s) and ("%d:%02d"):format(s / 60, s % 60) or nil
end
function FM.Rows(st, t)
  local by, L, far, lost = {}, {}, {}, {}
  for _, p in ipairs(st.all) do if t == "all" and p.kind ~= "qnew" or t == p.kind then
    if p.x and st.fit then local n, d = near(st, p); if n then local e = by[n.name]; if not e then e = { n = n, l = {}, done = 0 }; by[n.name] = e; by[#by + 1] = e end e.l[#e.l + 1] = { p, d }; if p.kind == "qdone" then e.done = e.done + 1 end end
    elseif p.inst then far[#far + 1] = p elseif p.kind == "qdone" then lost[#lost + 1] = p end
  end end
  table.sort(by, function(a, b) if a.done ~= b.done then return a.done > b.done end if #a.l ~= #b.l then return #a.l > #b.l end return a.n.name < b.n.name end)
  local function row(p, d) local k = KIND[p.kind]; return { icon = k[1], a = levelText(p.lvl) .. p.name, b = d and ("%d yd"):format(math.floor(d / 10 + .5) * 10) or nil, tip = { p.name, (p.kind == "qdone" and "Turn in" or p.kind == "qgoal" and "Goal" or "Starts") .. (p.who and " at " .. p.who or "") .. "." .. (d and (" About %d yards from the flight point."):format(math.floor(d / 10 + .5) * 10) or "") } } end
  for _, e in ipairs(by) do
    local n, here = e.n, e.n.kind == "CURRENT"; local r = {}; if here then r[1] = "you are here" else local tm, c = flyTime(n), cost(n.i); if tm then r[#r + 1] = tm end if c then r[#r + 1] = c end end
    L[#L + 1] = { head = true, icon = I .. "Ability_Mount_Gryphon_01", a = (here and "" or "|cff66e673Fly|r  ") .. town(n) .. (#r > 0 and "   |cffb4b9c6" .. table.concat(r, "  ") .. "|r" or ""), click = not here and function() FM.Fly(n) end or nil, tip = not here and { town(n), "Click: fly there now." } or nil }
    table.sort(e.l, function(a, b) if a[1].kind ~= b[1].kind then return a[1].kind == "qdone" or (a[1].kind == "qgoal" and b[1].kind ~= "qdone") end return a[2] < b[2] end)
    for i, x in ipairs(e.l) do if i > 8 then L[#L + 1] = { a = "|cff9a9a9aand " .. (#e.l - 8) .. " more|r" }; break end local rr = row(x[1], x[2]); rr.click = not here and function() FM.Fly(n) end or nil; L[#L + 1] = rr end
  end
  if #far > 0 then L[#L + 1] = { head = true, icon = I .. "INV_Misc_Map_01", a = "Other continent" }; for i, p in ipairs(far) do if i > 6 then L[#L + 1] = { a = "|cff9a9a9aand " .. (#far - 6) .. " more|r" }; break end L[#L + 1] = row(p) end end
  if #lost > 0 then L[#L + 1] = { head = true, icon = I .. "INV_Misc_QuestionMark", a = "Place not known" }; for i, p in ipairs(lost) do if i > 6 then break end L[#L + 1] = row(p) end end
  return L
end
function FM.List()
  local _, f = board(); if not (f and state) or fg("fm_list") == false then if win then win:Hide() end return end
  if not win then
    pcall(ns.Load, "extras"); if not ns.LineWin then return end
    win = ns.LineWin.New({ key = "flightmap", title = "Flights", w = 300, rows = 20, grow = 2, over = 40, rh = 22, aw = 210, fit = true, minW = 240, empty = "Nothing to fly for.", tabs = { { "all", "Yours" }, { "qnew", "New" } }, onTab = function(t) tab = t; FM.List() end }); win.tab = tab
  end
  win:Set(FM.Rows(state, tab)); local first = not win:IsShown(); win:Show()
  local c = W.cfg("flightmap"); if first and not c.x and not c.pos and not c.point then
    local r, s = num(A.Safe(f.GetRight, f)), num(A.Safe(f.GetEffectiveScale, f)) or 1; local us = num(A.Safe(UIParent.GetEffectiveScale, UIParent)) or 1; local sw = num(UIParent:GetWidth()) or 1900
    win:ClearAllPoints(); if r and r * s / us + (num(win:GetWidth()) or 260) + 10 < sw then win:SetPoint("TOPLEFT", f, "TOPRIGHT", 8, 0) else win:SetPoint("TOPRIGHT", f, "TOPLEFT", -8, 0) end
  end
end
-- ---------- the flight master opens the map ----------
local hooked
local function place() local st = state; for _, p in ipairs(st.all) do if st.fit and p.inst == st.fit.inst then p.x, p.y = st.fit.ax * p.w + st.fit.bx, st.fit.ay * p.n + st.fit.by; if p.x < -.02 or p.x > 1.02 or p.y < -.02 or p.y > 1.02 then p.x, p.y = nil, nil end end end end
function FM.Open()
  if not modOn() or fg("fm_on") == false or not board() then return end
  if not ns.FDB.Have("qx", "qpos", "npc") then
    if not FM.asked then FM.asked = true; ns.FDB.Need({ "npc", "qx", "qpos" }, function(ok) FM.asked = nil; if ok then FM.Open() end end) end return end
  local list = nodes(); if #list == 0 then return end
  local all, log = FM.Collect(); local fit, why = FM.Fit(list); state = { nodes = list, all = all, fit = fit, why = why }; place(); FM.Draw()
  if fit and fg("fm_new") ~= false then FM.New(fit.inst, log, function(l) if not (state and board()) then return end for _, p in ipairs(l) do state.all[#state.all + 1] = p end place(); FM.Draw() end) end
  if not hooked and _G.hooksecurefunc and _G.TaxiNodeOnButtonEnter then hooked = true      -- pointing at a flight point says what is there
    _G.hooksecurefunc("TaxiNodeOnButtonEnter", function(bt)
      local st, GT = state, _G.GameTooltip; if not (st and st.fit and GT and A.Yes(GT.IsShown, GT)) or fg("fm_on") == false then return end
      local id = bt and A.Num(A.Safe(bt.GetID, bt)); local c = { qdone = {}, qgoal = {}, qnew = {} }
      for _, p in ipairs(st.all) do if p.x and wanted(p.kind) then local n = near(st, p); if n and n.i == id then table.insert(c[p.kind], p) end end end
      local any; for _, k in ipairs({ "qdone", "qgoal" }) do for i, p in ipairs(c[k]) do if i <= 5 then any = true; local q = KIND[k]; GT:AddLine("|T" .. q[1] .. ":13|t " .. p.name, q[3][1], q[3][2], q[3][3]) end end end
      if #c.qnew > 0 then any = true; GT:AddLine("|T" .. KIND.qnew[1] .. ":13|t " .. #c.qnew .. " new quest" .. (#c.qnew == 1 and "" or "s"), 1, .82, .1) end
      if any then GT:Show() end
    end)
  end
end
function FM.Close() job = job + 1; state = nil; if menu then menu:Hide() end if host then host:Hide() end if win then win:Hide() end end
function FM.State() return state end
function FM.Report()
  local L = { "Flight map check" }; local b, f = board(); L[#L + 1] = ("map open: %s (%s) | data in memory %s"):format(tostring(b ~= nil), b and f == _G.FlightMapFrame and "FlightMapFrame" or b and "TaxiFrame" or "-", tostring(ns.FDB.Have("qx", "qpos", "npc")))
  local st = state; if not st then L[#L + 1] = "Open a flight master's map first, then run this again."; return table.concat(L, "\n") end
  L[#L + 1] = ("flight points %d | scale: %s"):format(#st.nodes, st.fit and ("from %d points, off by %.1f%% on average, continent %s"):format(st.fit.n, st.fit.err * 100, tostring(st.fit.inst)) or "none, " .. tostring(st.why))
  local n = { qdone = 0, qgoal = 0, qnew = 0 }; local on = 0; for _, p in ipairs(st.all) do n[p.kind] = n[p.kind] + 1; if p.x then on = on + 1 end end
  L[#L + 1] = ("turn-ins %d, goals %d, new %d | on this map %d"):format(n.qdone, n.qgoal, n.qnew, on)
  for _, p in ipairs(st.nodes) do L[#L + 1] = ("  %s  %.3f %.3f  %s%s"):format(p.name, p.x, p.y, p.kind, T[(p.name:lower():gsub(",.*$", ""))] and "" or "  (not in the list)") end
  for _, p in ipairs(st.all) do if p.kind == "qdone" then L[#L + 1] = ("  turn in: %s, %s, %s"):format(p.name, tostring(p.who), p.x and ("%.3f %.3f"):format(p.x, p.y) or p.inst and "other continent" or "place not known") end end
  return table.concat(L, "\n")
end
S.Define("mapicons", {
  { key = "fm_on", default = true, kind = "check", label = "Flight map", tip = "Turn-ins, quest goals and new quests on the flight master's map.", tab = "Flight" },
  { key = "fm_list", default = true, kind = "check", label = "Flights list", tip = "A list beside the flight map: where to fly for your quests. Click a line to fly there.", tab = "Flight" },
  { key = "fm_pins", default = true, kind = "check", label = "Flight icons", tip = "Icons on the flight map itself. Click one to fly to the closest flight point.", tab = "Flight" },
  { key = "fm_done", default = true, kind = "check", label = "Turn-ins", tip = "Finished quests, where they are handed in.", tab = "Flight" },
  { key = "fm_goal", default = true, kind = "check", label = "Goals", tip = "Where the quests in your log are done.", tab = "Flight" },
  { key = "fm_new", default = true, kind = "check", label = "New quests", tip = "Quests you can take now.", tab = "Flight" },
  { key = "fm_k_trainer", default = false, kind = "check", label = "Class trainer", tip = "Your class trainers on the flight map.", tab = "Flight" },
  { key = "fm_k_prof", default = false, kind = "check", label = "Professions", tip = "Trainers of the professions you have on the flight map.", tab = "Flight" },
  { key = "fm_k_inn", default = false, kind = "check", label = "Inn", tip = "Inns on the flight map.", tab = "Flight" },
  { key = "fm_k_bank", default = false, kind = "check", label = "Bank", tip = "Banks on the flight map.", tab = "Flight" },
  { key = "fm_k_auction", default = false, kind = "check", label = "Auction House", tip = "Auctioneers on the flight map.", tab = "Flight" },
  { key = "fm_k_repair", default = false, kind = "check", label = "Repair", tip = "Who repairs, on the flight map.", tab = "Flight" },
  { key = "fm_k_supply", default = false, kind = "check", label = "Supplies", tip = "Who sells supplies, on the flight map.", tab = "Flight" },
  { key = "fm_k_stable", default = false, kind = "check", class = "HUNTER", label = "Stable master", tip = "Stable masters on the flight map.", tab = "Flight" },
  { key = "fm_k_battle", default = false, kind = "check", label = "Battlemaster", tip = "Battlemasters on the flight map.", tab = "Flight" },
  { key = "fm_size", default = 18, kind = "slider", min = 10, max = 34, step = 1, label = "Flight icon size", tip = "How big the icons are on the flight map.", tab = "Flight" },
})
S.OnChange("mapicons", "flightmap", function(k) if k == nil or tostring(k):find("^fm_") or k == "qlow" then if fg("fm_on") == false then FM.Close() elseif board() then FM.Open() end end end)
ns.Ev.Login("flightmap", function()
  ns.Ev.On("TAXIMAP_OPENED", "flightmap", function() ns.Sched.After(.05, FM.Open) end); ns.Ev.On("TAXIMAP_CLOSED", "flightmap", FM.Close)
end)
end
ns.Mark("World/Places")

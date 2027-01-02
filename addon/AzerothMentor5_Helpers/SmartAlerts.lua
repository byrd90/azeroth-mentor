-- Smart alerts: a card that tells you about something worth doing right now, in the place you just arrived at. First one: a flight master in the zone or city you entered whose
-- flight path you have not picked up yet ("it only takes a moment and saves long runs later"). The card leads you there with a click. Which paths you hold is learned from the
-- flight map the game shows when you talk to a flight master (every path on it that you can fly from), so nothing is guessed. Reads events only; nothing runs idle.
local ns = AzerothMentor5NS
local X = {}
ns.SmartAlerts = X
local S, A = ns.Settings, ns.Api
local function get(k) return S.Get("smartalerts", k) end
local function db() AzerothMentor5DB.m = AzerothMentor5DB.m or {}; local d = AzerothMentor5DB.m.smart or {}; AzerothMentor5DB.m.smart = d; d.nodes = d.nodes or {}; return d end
local function me() local g = A.Safe(_G.UnitGUID, "player"); return type(g) == "string" and not A.IsSecret(g) and g or "?" end
-- the flight map was opened: every node you can fly from is a path you hold
function X.ReadMap()
  local n = A.Num(A.Safe(_G.NumTaxiNodes)) or 0; if n <= 0 then return end
  -- 5.0.563: every node on the map is one you hold (also the ones this master cannot fly to), and what earlier maps showed is kept: a path is never forgotten
  local names, seen = {}, {}
  for _, nm in ipairs(db().nodes[me()] or {}) do if not seen[nm] then seen[nm] = true; names[#names + 1] = nm end end
  for i = 1, n do
    local t = A.Safe(_G.TaxiNodeGetType, i)
    if t == "REACHABLE" or t == "CURRENT" or t == "DISTANT" then local nm = A.Str(A.Safe(_G.TaxiNodeName, i)); nm = nm and nm ~= "" and nm:lower(); if nm and not seen[nm] then seen[nm] = true; names[#names + 1] = nm end end
  end
  if #names > 0 then db().nodes[me()] = names end
  X.shown = nil; ns.Dock.Hide("smartfp")
end
-- 5.0.661: the flight map says "Booty Bay, Stranglethorn" for a path in "Stranglethorn Vale", "Refuge Pointe, Arathi" for "Arathi Highlands", "Stormwind, Elwynn"
-- for "Stormwind City". Only a full zone name was looked for, so a path you hold there was offered again. Town and short zone name are both compared now.
local function starts(long, short) return #short >= 4 and (long == short or long:sub(1, #short + 1) == short .. " ") end
local function nodeIn(nm, z)
  if nm:sub(1, #z) == z or nm:find(z, 1, true) then return true end
  local town, zn = nm:match("^(.-),%s*(.+)$")
  if town then return starts(z, town) or starts(z, zn) end
  return starts(z, nm)
end
X.NodeIn = nodeIn
-- a flight map only shows the continent you are on: with no path known anywhere on this continent, nothing is known about your paths here
local function continentKnown(m, list)
  local CM = _G.C_Map; if not (CM and CM.GetMapInfo and CM.GetMapChildrenInfo) then return true end
  local id, hops = m, 0
  while id and hops < 6 do
    local mi = A.Safe(CM.GetMapInfo, id); if type(mi) ~= "table" then return true end
    if mi.mapType == 2 then break end
    id = mi.parentMapID; if id == 0 then id = nil end; hops = hops + 1
  end
  if not id then return true end
  local kids = A.Safe(CM.GetMapChildrenInfo, id, 3); if type(kids) ~= "table" or #kids == 0 then return true end
  for _, k in ipairs(kids) do
    local z = A.Str(k.name); z = z and z:lower()
    if z and z ~= "" then for _, nm in ipairs(list) do if nodeIn(nm, z) then return true end end end
  end
  return false
end
-- you hold the path of this zone: learned from the game's "new flight path" message, or from the card's Have it line
function X.Learn(zone)
  zone = A.Str(zone); if not zone or zone == "" then return end
  local d = db(); local l = d.nodes[me()] or {}; d.nodes[me()] = l
  zone = zone:lower(); for _, nm in ipairs(l) do if nm == zone then zone = nil break end end
  if zone then l[#l + 1] = zone end
  X.shown = nil; ns.Dock.Hide("smartfp")
end
local function holds(zone, m)
  local list = db().nodes[me()]; if not list or not zone then return true end      -- 5.0.563: no flight map seen yet = nothing known about your paths: say nothing instead of guessing
  local z = zone:lower()
  for _, nm in ipairs(list) do if nodeIn(nm, z) then return true end end
  if m and not continentKnown(m, list) then return true end
  return false
end
-- 5.0.852: do you hold THIS flight master's path? By its town, not its zone: Chillwind Camp is "Western Plaguelands" on the flight map, but its flight master stands in Alterac Mountains
function X.Held(spot, m)
  local list = db().nodes[me()]; if not list or not spot then return false end
  local have = {}; for _, nm in ipairs(list) do have[nm] = true; have[(nm:gsub(",.*$", ""))] = true end
  for _, t in ipairs(ns.FlightMap and ns.FlightMap.Towns and ns.FlightMap.Towns(spot[4]) or {}) do if have[t] then return true end end
  -- a flight master Mentor has no town for: the game's own flight point at that spot of the map
  local C = _G.C_TaxiMap; local l = C and C.GetTaxiNodesForMap and m and A.Safe(C.GetTaxiNodesForMap, m); local best, bd
  for _, n in ipairs(type(l) == "table" and l or {}) do local p = n.position; local x, y = p and A.Num(p.x), p and A.Num(p.y); if x and y and tonumber(spot[2]) and tonumber(spot[3]) then local d = math.abs(x * 100 - spot[2]) + math.abs(y * 100 - spot[3]); if d < 5 and (not bd or d < bd) then best, bd = n, d end end end
  if best then local nm = A.Str(best.name); nm = nm and nm:lower(); if nm and (have[nm] or have[(nm:gsub(",.*$", ""))]) or best.isUndiscovered == false then return true end end
  return false
end
function X.Check(force)
  if not (ns.Modules.IsOn("smartalerts") and get("flight") ~= false) then ns.Dock.Hide("smartfp"); return end
  if A.InCombat() or not ns.Places then return end
  local m = ns.Places.Here and ns.Places.Here(); if not m then return end
  local mt = ns.Places.MapType and ns.Places.MapType(m); if mt and mt < 3 then return end      -- 5.0.722: only a continent is known here: it offered "Felicia Maline in Eastern Kingdoms", a path already held
  local zone = ns.Places.MapName and ns.Places.MapName(m) or A.Str(A.Safe(_G.GetZoneText))
  if not zone or holds(zone, m) then ns.Dock.Hide("smartfp"); return end
  if X.shown == m and not force then return end
  local list = ns.Places.List(m, "flight"); if not (list and list[1]) then return end
  local left = {}; for _, s in ipairs(list) do if not X.Held(s, m) then left[#left + 1] = s end end
  if #left == 0 then ns.Dock.Hide("smartfp"); return end
  list = left
  local rows, picks = {}, {}
  local best = ns.Places.Nearest("flight", 1)[1]
  local spot = best and best.s; if not spot or X.Held(spot, m) then spot = list[1] end
  X.shown = m
  rows[1] = { type = "fp", icon = "Interface\\Icons\\Ability_Mount_Gryphon_01", text = "|cffffd060" .. tostring(spot[4]) .. "|r in " .. tostring(zone), click = function() ns.Places.LeadTo(spot) end, clickTip = "Click: point me to the flight master.",
    tip = { "Flight path", "You have not picked up the flight path here yet. It only takes a moment: talk to " .. tostring(spot[4]) .. ".", "Click for an arrow to them." } }
  rows[2] = { type = "why", text = "|cffc8c8c8Smart and easy to grab now: it saves a long run later.|r" }
  -- 5.0.625: a visible Arrow line (the click on the name was there, but nothing showed it), and an option to start the arrow by itself
  rows[3] = { type = "go", icon = "Interface\\Icons\\Ability_Hunter_Pathfinding", text = "|cff66e673Lead me|r", click = function() ns.Places.LeadTo(spot) end, clickTip = "Click: an arrow leads you to " .. tostring(spot[4]) .. ".",
    tip = { "Lead me", "An arrow on screen leads you to " .. tostring(spot[4]) .. ", the flight master.", "Settings: Lead me can also start by itself." } }
  rows[4] = { type = "have", icon = "Interface\\Icons\\Ability_Mount_Gryphon_01", text = "|cffa0a8b8Have it|r", click = function() X.Learn(zone) end, clickTip = "Click: you already hold this flight path. The card closes and stays away here.",
    tip = { "Have it", "You already hold this flight path. The card closes and does not come back for " .. tostring(zone) .. "." } }
  if get("flightArrow") == true and X.arrowFor ~= m and ns.Places.LeadTo then X.arrowFor = m; pcall(ns.Places.LeadTo, spot) end
  ns.Dock.Show("smartfp", { force = true, title = "Flight path", icon = "Interface\\Icons\\Ability_Mount_Gryphon_01", w = 300, rows = rows, fit = true,
    lineTypes = { { key = "fp", label = "Flight master" }, { key = "why", label = "Reason" }, { key = "go", label = "Lead me" }, { key = "have", label = "Have it" } }, tip = "A flight path in this place you have not picked up yet. Right-click to snooze." })
end
-- ---------- 5.0.641 rare creatures: a card and a sound when a rare or rare elite shows up (nameplate, target or mouseover) ----------
-- Once per creature name every 10 minutes; not in dungeons; dead ones are skipped. Values are read safely (a hidden value is ignored).
local rareSeen, RARE_GAP = {}, 600
local RARE_ICON = "Interface\\Icons\\INV_Misc_Head_Dragon_01"
local rareLog = {}      -- this session's rares, newest last (for the check report)
-- 5.0.643: what the rare is known to drop that is worth having (a pet, mount, recipe, epic or rare item), from the game data and your own loot
local DROP_ORDER = { "legend", "mount", "pet", "epic", "recipe", "rare" }
local DROP_HEX = { legend = "ff8000", mount = "ffd100", pet = "40e0d0", epic = "a335ee", recipe = "c8a050", rare = "0070dd" }
function X.RareDrops(unit)
  if get("rareDrops") == false then return nil end
  local guid = A.Str(A.Safe(_G.UnitGUID, unit)); if not guid then return nil end
  local kind, _, _, _, _, id = strsplit("-", guid); id = tonumber(id)
  if kind ~= "Creature" or not id or not (ns.UnitTip and ns.UnitTip.Notable) then return nil end
  local ok, k = pcall(ns.UnitTip.Notable, id); if not ok or type(k) ~= "table" then return nil end
  local out = {}
  for _, kd in ipairs(DROP_ORDER) do local e = k[kd]; if e and #out < 3 then out[#out + 1] = { icon = e.icon, text = ("|cff%s%s|r%s"):format(DROP_HEX[kd], tostring(A.Str(e.name) or kd), e.pc and (" |cff9a9a9a%.0f%%|r"):format(e.pc) or "") } end end
  return #out > 0 and out or nil
end
function X.RareCard(name, lvl, elite, sample, drops)
  local rows = { { type = "rare", icon = RARE_ICON, text = "|cffc0c8ff" .. tostring(name) .. "|r" },
    { type = "lvl", text = ("|cffc8c8c8%s%s|r"):format(elite and "Rare elite" or "Rare", lvl and (", level " .. tostring(lvl)) or "") } }
  for _, d in ipairs(drops or {}) do rows[#rows + 1] = { type = "drop", icon = d.icon, text = d.text } end
  ns.Dock.Show("smartrare", { force = true, title = sample and "Rare (sample)" or "Rare", icon = RARE_ICON, w = 240, rows = rows, fit = true,
    lineTypes = { { key = "rare", label = "Name" }, { key = "lvl", label = "Level" }, { key = "drop", label = "Drops" } }, tip = "A rare creature is near you. Right-click to snooze." })
end
function X.RareCheck(unit)
  if get("rare") == false or type(unit) ~= "string" then return end
  local cl = A.Str(A.Safe(_G.UnitClassification, unit)); if cl ~= "rare" and cl ~= "rareelite" then return end
  if A.Yes(_G.UnitIsDead, unit) or A.Yes(_G.UnitIsPlayer, unit) then return end
  local inInst = A.Safe(_G.IsInInstance); if inInst == true then return end
  local name = A.Str(A.Safe(_G.UnitName, unit)); if not name then return end
  local now = A.Now(); if rareSeen[name] and now - rareSeen[name] < RARE_GAP then return end
  rareSeen[name] = now; X.rareLast = name
  local lvl = A.Num(A.Safe(_G.UnitLevel, unit)); if lvl and lvl < 1 then lvl = nil end
  local drops = X.RareDrops(unit)
  rareLog[#rareLog + 1] = ("%s%s%s"):format(name, lvl and (" L" .. lvl) or "", drops and (" (" .. #drops .. " notable drop" .. (#drops == 1 and "" or "s") .. ")") or ""); if #rareLog > 20 then table.remove(rareLog, 1) end
  X.RareCard(name, lvl, cl == "rareelite", nil, drops)
  if get("rareSound") ~= false and _G.PlaySound then pcall(_G.PlaySound, 8959, "Master") end
  if get("rareMark") == true and _G.SetRaidTarget and not A.InCombat() then
    local cur = A.Num(A.Safe(_G.GetRaidTargetIndex, unit)); if not cur then pcall(_G.SetRaidTarget, unit, 8) end
  end
end
local RARE_EV = { NAME_PLATE_UNIT_ADDED = function(_, u) X.RareCheck(u) end, PLAYER_TARGET_CHANGED = function() X.RareCheck("target") end, UPDATE_MOUSEOVER_UNIT = function() X.RareCheck("mouseover") end }
local function applyRare()
  local want = ns.Modules.IsOn("smartalerts") and get("rare") ~= false
  for e, f in pairs(RARE_EV) do if want then ns.Ev.On(e, "smartrare", f) else ns.Ev.Off(e, "smartrare") end end
  if not want then pcall(ns.Dock.Hide, "smartrare") end
end
function X.Apply()
  applyRare()
  local on = ns.Modules.IsOn("smartalerts") and get("flight") ~= false
  if on then
    local f = function() ns.Sched.After(2, X.Check) end
    ns.Ev.On("ZONE_CHANGED_NEW_AREA", "smartalerts", f); ns.Ev.On("PLAYER_ENTERING_WORLD", "smartalerts", f); ns.Ev.On("PLAYER_REGEN_ENABLED", "smartalerts", f)
    ns.Ev.On("TAXIMAP_OPENED", "smartalerts", function() X.ReadMap() end)
    ns.Ev.On("UI_INFO_MESSAGE", "smartalerts", function(_, a, b)      -- "New flight path discovered!"
      local want = _G.ERR_NEWTAXIPATH; if type(want) ~= "string" then return end
      if (A.Str(a) == want) or (A.Str(b) == want) then local m = ns.Places and ns.Places.Here and ns.Places.Here(); X.Learn((m and ns.Places.MapName and ns.Places.MapName(m)) or A.Str(A.Safe(_G.GetZoneText))) end
    end)
    f()
  else for _, e in ipairs({ "ZONE_CHANGED_NEW_AREA", "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED", "TAXIMAP_OPENED", "UI_INFO_MESSAGE" }) do ns.Ev.Off(e, "smartalerts") end ns.Dock.Hide("smartfp") end
end
function X.OnLogin() S.OnChange("smartalerts", "smartalerts", function() X.shown = nil; X.Apply() end); X.Apply() end
function X.Sample()
  X.RareCard("Deathmaw", 53, false, true, { { icon = "Interface\\Icons\\INV_Misc_Pelt_Wolf_01", text = "|cff0070ddDeathmaw Pelt Leggings|r |cff9a9a9a22%|r" } })
  ns.Dock.Show("smartfp", { force = true, title = "Flight path (sample)", icon = "Interface\\Icons\\Ability_Mount_Gryphon_01", w = 300, fit = true,
    rows = { { type = "fp", icon = "Interface\\Icons\\Ability_Mount_Gryphon_01", text = "|cffffd060Doras|r in Orgrimmar" }, { type = "why", text = "|cffc8c8c8Smart and easy to grab now: it saves a long run later.|r" } }, tip = "A sample of the card." })
end
function X.Report()
  local m = ns.Places and ns.Places.Here and ns.Places.Here()
  local zone = m and ns.Places.MapName and ns.Places.MapName(m)
  local L = { ("Smart alerts check: module %s, flight switch %s, map %s (%s)"):format(tostring(ns.Modules.IsOn("smartalerts")), tostring(get("flight") ~= false), tostring(m), tostring(zone)) }
  local list = db().nodes[me()]
  L[#L + 1] = "Flight nodes you can fly from (read from the flight map): " .. (list and #list > 0 and table.concat(list, "; ") or "none read yet; open any flight map")
  L[#L + 1] = "Holds a path here: " .. tostring(zone and holds(zone))
  local fl = m and ns.Places and ns.Places.List(m, "flight") or {}
  L[#L + 1] = "Flight masters listed here: " .. #fl
  local n = 0; for _ in pairs(rareSeen) do n = n + 1 end
  L[#L + 1] = ("Rare alert: switch %s, sound %s, mark %s | rares seen this session %d, last %s"):format(tostring(get("rare") ~= false), tostring(get("rareSound") ~= false), tostring(get("rareMark") == true), n, tostring(X.rareLast or "none"))
  if #rareLog > 0 then L[#L + 1] = "Rares this session: " .. table.concat(rareLog, "; ") end
  return table.concat(L, "\n")
end
function X.Preview()
  ns.Preview.Show("smartalerts", "Smart alerts preview", function(p)
    p:Box(0, 0, 280, 58, .05, .06, .08, .9); p:Text(8, 8, "Doras in Orgrimmar", 1, .82, .38, 260); p:Text(8, 30, "Smart and easy to grab now", .78, .78, .78, 260)
    if get("rare") ~= false then
      p:Box(0, 64, 280, 50, .05, .06, .08, .9); p:Icon(8, 72, 32, RARE_ICON); p:Text(48, 72, "Deathmaw", .75, .78, 1, 220); p:Text(48, 92, "Rare, level 53" .. (get("rareSound") ~= false and "  (sound)" or "") .. (get("rareMark") == true and "  (skull)" or ""), .78, .78, .78, 220)
      if get("rareDrops") ~= false then p:Box(0, 116, 280, 26, .05, .06, .08, .9); p:Icon(8, 120, 18, "Interface\\Icons\\INV_Misc_Pelt_Wolf_01"); p:Text(32, 122, "Deathmaw Pelt Leggings  22%", 0, .44, .87, 240) end
    else p:Text(8, 70, "Rare alert: off", .6, .6, .65, 260) end
  end)
end
S.Define("smartalerts", {
  { key = "flight", default = true, kind = "check", label = "Flight paths", tip = "When you arrive somewhere with a flight master whose flight path you have not picked up, a card says so and can point you to them. What you hold is learned from the flight map when you open it." },
  { key = "flightArrow", default = false, kind = "check", label = "Lead me", tip = "Start the arrow to the flight master by itself when the Flight path card appears (once per place). Off: click Lead me on the card." },
})
S.Define("smartalerts", {
  { key = "rare", default = true, kind = "check", label = "Rares", tip = "When a rare or rare elite creature shows up near you (its nameplate, your target or your mouseover), a card names it and a sound plays. Once per creature every 10 minutes. Not in dungeons.", tab = "Rares", preview = true },
  { key = "rareSound", default = true, kind = "check", label = "Sound", tip = "Play a warning sound with the Rare card.", tab = "Rares", preview = true },
  { key = "rareDrops", default = true, kind = "check", label = "Drops", tip = "The Rare card lists up to three things the creature is known to drop that are worth having (a pet, mount, recipe, epic or rare item), from the game data and your own loot.", tab = "Rares", preview = true },
  { key = "rareMark", default = false, kind = "check", label = "Skull", tip = "Put the skull raid icon on the rare so it is easy to find (only when it has no icon yet and you are not in a fight). Others in your group see it too. Off by default.", tab = "Rares", preview = true },
})
ns.Mark("Helpers/SmartAlerts")

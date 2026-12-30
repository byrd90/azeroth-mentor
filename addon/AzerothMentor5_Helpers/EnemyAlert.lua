-- EnemyAlert: when a player you can attack shows up on a nameplate, a card pops up (and a sound plays if you pick one).
-- "Can attack" is the game's own answer (UnitCanAttack): true only for the other faction on a PvP realm, or when you are flagged. Never inside instances or sanctuaries.
-- Nothing runs while it is off, and the core only wakes this folder for a nameplate that is a player you can attack. Original idea and 4.6 code: byrd90.
local ns = AzerothMentor5NS
local E = {}
ns.EnemyAlert = E
local S, A = ns.Settings, ns.Api
local SOUNDS = { { "none", "No sound" }, { "raid", "Raid warning", 8959 }, { "ready", "Ready check", 8960 }, { "alarm", "Alarm", 12867 } }
local lastSeen, lastAny = {}, -100

-- the unit is a living player you can attack right now
function E.Threat(unit)
  if type(unit) ~= "string" then return false end
  if not A.Yes(_G.UnitIsPlayer, unit) or A.Yes(_G.UnitIsUnit, unit, "player") then return false end
  if A.Yes(_G.UnitIsDeadOrGhost, unit) then return false end
  return A.Yes(_G.UnitCanAttack, "player", unit)
end
-- core asks this BEFORE loading the folder (a cheap test on every nameplate)
function E.Gate(_, unit) return E.Threat(unit) end
-- 5.0.278: the neutral goblin towns and ports, where enemy players mill about and nobody fights (the game does not call them sanctuaries)
local TOWNS = { ["booty bay"] = true, ["gadgetzan"] = true, ["ratchet"] = true, ["everlook"] = true, ["port of steamwheedle"] = true, ["steamwheedle port"] = true, ["moonglade"] = true }
local function inTown()
  if S.Get("alerts", "towns") == false then return false end
  if A.Yes(_G.IsResting) then return true end      -- inns and cities: the game's own "resting" state
  if _G.C_Map and A.Safe(_G.C_Map.GetBestMapForUnit, "player") == 1450 then return true end      -- 5.0.747: Moonglade, in any language. Contested land by the rules, but the druids of both sides go there to train
  for _, fn in ipairs({ _G.GetSubZoneText, _G.GetRealZoneText, _G.GetZoneText }) do
    local z = A.Safe(fn); if type(z) == "string" and not A.IsSecret(z) and TOWNS[z:lower()] then return true end
  end
  return false
end
E.InTown = inTown
local function placeOK()
  local inI = A.Safe(_G.IsInInstance); if inI == true then return false end
  if inTown() then return false end
  local fn = _G.GetZonePVPInfo or (_G.C_PvP and _G.C_PvP.GetZonePVPInfo)
  local z = A.Safe(fn); if type(z) == "string" and not A.IsSecret(z) and z:lower() == "sanctuary" then return false end
  return true
end
function E.Hear(v)   -- plays one sound by its key (a click on a sound choice)
  for _, s in ipairs(SOUNDS) do if s[1] == v and s[3] and _G.PlaySound then pcall(_G.PlaySound, s[3]) end end
end
local function sound()
  local pick = S.Get("alerts", "sound")
  for _, s in ipairs(SOUNDS) do if s[1] == pick and s[3] and _G.PlaySound then pcall(_G.PlaySound, s[3]) end end
end
-- the text of the card for one unit (a plain function so the test windows can check it)
function E.Describe(unit)
  local nm = A.Str(A.Safe(_G.UnitName, unit)); if nm == "" or nm == "Unknown" then nm = nil end
  local _, cls = A.Safe(_G.UnitClass, unit); cls = A.Str(cls)
  local lv = A.Num(A.Safe(_G.UnitLevel, unit))
  local fac = A.Str(A.Safe(_G.UnitFactionGroup, unit))
  local info = {}
  if lv and lv > 0 then info[#info + 1] = "level " .. lv elseif lv == -1 then info[#info + 1] = "level ??" end
  if cls then info[#info + 1] = cls:sub(1, 1) .. cls:sub(2):lower() end
  return { name = nm or "An enemy player", level = lv, info = #info > 0 and table.concat(info, " ") or nil, faction = fac, cls = cls, key = nm or A.Str(A.Safe(_G.UnitGUID, unit)) or "?" }
end
-- history: one line per player name (kept on this account's saved data): how many times you have met them, when and where, so the card can say "seen 3 times before"
local function sighting(d)
  AzerothMentor5DB.m = AzerothMentor5DB.m or {}
  local h = AzerothMentor5DB.m.enemySeen or {}; AzerothMentor5DB.m.enemySeen = h
  local nm = d.name; if not nm or nm == "An enemy player" then return end
  local e = h[nm]
  d.before = e and e.n or 0
  if not e then
    e = { n = 0, first = _G.time and _G.time() or 0 }; h[nm] = e
    local cnt = 0; for _ in pairs(h) do cnt = cnt + 1 end
    if cnt > 300 then local oK, oT; for k, v in pairs(h) do if k ~= nm and (not oT or (v.last or 0) < oT) then oK, oT = k, v.last or 0 end end if oK then h[oK] = nil end end
  end
  e.n = e.n + 1; e.last = _G.time and _G.time() or 0
  e.cls, e.level, e.faction = d.cls or e.cls, d.level or e.level, d.faction or e.faction
  local z, sz = A.Safe(_G.GetZoneText), A.Safe(_G.GetSubZoneText)
  if type(z) == "string" then e.zone = (type(sz) == "string" and sz ~= "") and (z .. " - " .. sz) or z end
end
function E.Alert(unit)
  local d = E.Describe(unit)
  local t = A.Now()
  if lastSeen[d.key] and t - lastSeen[d.key] < (tonumber(S.Get("alerts", "every")) or 60) then return false end
  if t - lastAny < 4 then return false end              -- several at once: one card is enough
  lastSeen[d.key], lastAny = t, t
  if S.Get("alerts", "history") ~= false then pcall(sighting, d) end
  if S.Get("alerts", "card") then E.Card(d) end
  sound()
  return true
end
function E.Card(d)
  local force = d.targeting == true
  -- row 1: class icon, the name in its class colour, then level and class; row 2: the side and what it means
  local col = d.cls and _G.RAID_CLASS_COLORS and _G.RAID_CLASS_COLORS[d.cls]
  local hex = col and ("%02x%02x%02x"):format(math.floor((col.r or 1) * 255 + .5), math.floor((col.g or 1) * 255 + .5), math.floor((col.b or 1) * 255 + .5)) or "ffffff"
  local fcol = d.faction == "Horde" and "ff5a4a" or d.faction == "Alliance" and "5aa0ff" or "ffd24d"
  local rows = { { type = "who", icon = d.cls and ("Interface\\Icons\\ClassIcon_" .. d.cls:sub(1, 1) .. d.cls:sub(2):lower()) or "Interface\\Icons\\Ability_DualWield", text = "|cff" .. hex .. d.name .. "|r  |cffc8c8c8" .. (d.info or "") .. "|r" },
    { type = "fight", icon = d.faction == "Horde" and "Interface\\Icons\\INV_BannerPVP_01" or d.faction == "Alliance" and "Interface\\Icons\\INV_BannerPVP_02" or nil, text = "|cff" .. fcol .. (d.faction or "Enemy") .. "|r  " .. (d.released and "|cff8fd18bno longer targeting you|r" or d.targeting and "|cffff3030is targeting YOU|r" or "|cffff8a5fclose, can fight you now|r") } }
  if d.before ~= nil then rows[#rows + 1] = { type = "seen", icon = "Interface\\Icons\\INV_Misc_Spyglass_02", text = d.before == 0 and "|cffc8c8c8First time seen|r" or ("|cffffd24dSeen " .. d.before .. " time" .. (d.before == 1 and "" or "s") .. " before|r") } end
  if S.Get("alerts", "history") ~= false and ns.History and ns.History.KDText and d.name and d.name ~= "An enemy player" then
    local okK, kt = pcall(ns.History.KDText, d.name)
    if okK and kt then rows[#rows + 1] = { type = "kd", icon = "Interface\\Icons\\Ability_Rogue_Eviscerate", text = kt } end
  end
  ns.Dock.Show("enemyplayer", { title = "Enemy", icon = "Interface\\Icons\\Ability_DualWield", w = 300, rows = rows,
    tip = "Shown when a nameplate has a player you can attack (a PvP realm, or you are flagged). Right-click to snooze. K/D is your kills of them / their kills of you.",
    lineTypes = { { key = "who", label = "Who" }, { key = "fight", label = "Why" }, { key = "seen", label = "Seen before" }, { key = "kd", label = "Kills and deaths" } },
    fit = true, force = force, headBtn = { icon = "Interface\\Icons\\INV_Misc_Book_09", tip = "History", fn = function() if ns.Modules.Load then ns.Modules.Load("combat") end if ns.Combat then ns.Combat.Open("seen") end end } })
  -- 5.0.759: the card closes by itself (Close setting). It stays while a player is targeting you, and a newer card starts the count again.
  E.shown = (E.shown or 0) + 1; local mine = E.shown
  local sec = tonumber(S.Get("alerts", "close")) or 0
  if sec > 0 then ns.Sched.After(sec, function() if E.shown == mine and not (E.Targeted and E.Targeted()) and ns.Dock and ns.Dock.Hide then pcall(ns.Dock.Hide, "enemyplayer") end end) end
end
-- "targeted by a player": the enemy players whose nameplates are on screen are watched, a few times a second, only while there is at least one; when one of them has you as its target
-- you get a sound (its own choice) and a card line. The same player does not repeat for 10 seconds.
local watch, tSeen = {}, {}
local function tsound()
  local pick = S.Get("alerts", "tsound")
  for _, sd in ipairs(SOUNDS) do if sd[1] == pick and sd[3] and _G.PlaySound then pcall(_G.PlaySound, sd[3]) end end
end
local tOn = {}      -- guid -> true while that player has you targeted
function E.Targeted() return next(tOn) ~= nil end
local function released(unit, guid)
  tOn[guid] = nil
  if S.Get("alerts", "tcard") ~= false then local d = E.Describe(unit); d.released = true; E.Card(d) end      -- the same card changes to "no longer targeting you"
end
local function targetTick()
  local allowed = placeOK()
  for unit, guid in pairs(watch) do
    if not A.Yes(_G.UnitExists, unit) or A.Safe(_G.UnitGUID, unit) ~= guid or A.Yes(_G.UnitIsDeadOrGhost, unit) then
      if tOn[guid] then tOn[guid] = nil; if ns.Dock and ns.Dock.Hide then pcall(ns.Dock.Hide, "enemyplayer") end end
      watch[unit] = nil
    elseif A.Yes(_G.UnitIsUnit, unit .. "target", "player") then
      local t = A.Now()
      if not tOn[guid] and allowed then
        tOn[guid] = true
        if S.Get("alerts", "tcard") ~= false then local d = E.Describe(unit); d.targeting = true; E.Card(d) end
        if not tSeen[guid] or t - tSeen[guid] > 10 then tSeen[guid] = t; tsound() end
      end
    elseif tOn[guid] then released(unit, guid) end
  end
end
local function watchStart(unit)
  if S.Get("alerts", "target") == false then return end
  local g = A.Safe(_G.UnitGUID, unit); if type(g) ~= "string" or A.IsSecret(g) then return end
  watch[unit] = g
  ns.Sched.Every("enemytarget", 0.5, targetTick, function() return next(watch) ~= nil end)
end
function E.OnEvent(ev, unit)
  if ev ~= "NAME_PLATE_UNIT_ADDED" or not ns.Modules.IsOn("alerts") then return end
  if A.Yes(_G.IsInInstance) or not E.Threat(unit) then return end
  watchStart(unit)      -- 5.0.281: watched even in a town, so walking out of town with someone already on you still alerts
  if placeOK() then E.Alert(unit) end
end
function E.Preview()
  ns.Preview.Show("alerts", "Enemy alert preview", function(p)
    p:Box(0, 0, 300, 54, .1, .08, .08, .96); p:Icon(6, 6, 24, "Interface\\Icons\\Ability_DualWield")
    p:Text(36, 6, "Enemy player nearby", 1, .35, .3); p:Text(36, 24, "Sample (level 60 Rogue) is close.", 1, 1, 1, 255)
  end)
end
function E.Test() lastSeen, lastAny = {}, -100; E.Card({ name = "Sample", info = "level 60 Rogue", faction = "Horde", cls = "ROGUE" }) end
S.Define("alerts", {
  { key = "towns", default = true, kind = "check", label = "Quiet in towns", tip = "No alerts in cities, inns and the neutral towns (Booty Bay, Gadgetzan, Ratchet, Everlook and the like) or in Moonglade, where enemy players are just passing through. Off: alert there too.", tab = "Alert" },
  { key = "card", default = true, kind = "check", label = "Pop up a card", tip = "A small card with the name, level and class. Right-click it to snooze.", tab = "Alert" },
  { key = "sound", default = "none", kind = "choice", label = "Sound", test = function(v) E.Hear(v) end, tip = "A sound with the card. Off by default. Click one to hear it.", choices = (function() local c = {}; for _, s in ipairs(SOUNDS) do c[#c + 1] = { s[1], s[2] } end return c end)(), tab = "Alert" },
  { key = "target", default = true, kind = "check", label = "Targeted", tip = "Alert when a player targets me. While an enemy player is on a nameplate, Mentor checks a couple of times a second whether it has you targeted. When it does you get a sound and the card says so. Nothing is checked while no enemy player is near.", tab = "Alert" },
  { key = "tsound", default = "raid", kind = "choice", label = "Targeted sound", test = function(v) E.Hear(v) end, tip = "The sound for 'a player targets me'. Click one to hear it. Separate from the sound when a player first shows up.", choices = (function() local c = {}; for _, sd in ipairs(SOUNDS) do c[#c + 1] = { sd[1], sd[2] } end return c end)(), tab = "Alert" },
  { key = "history", default = true, kind = "check", label = "History", tip = "Track who I have seen. Writes down each enemy player you meet (name, class, how many times, when and where) so the card can say how often you have seen them. The list is in the Combat window under Seen. Off: nothing is written.", tab = "Alert" },
  { key = "tcard", default = true, kind = "check", label = "Card when targeted", tip = "Also pop up the Enemy card (with 'is targeting YOU') when a player targets you.", tab = "Alert" },
  { key = "close", default = 20, kind = "choice", label = "Close", tip = "Close the Enemy card by itself after this many seconds. It stays open while that player is targeting you. Off: it stays until you close it.", choices = { { 0, "Off" }, { 10, "10" }, { 20, "20" }, { 30, "30" }, { 60, "60" } }, tab = "Alert" },
  { key = "every", default = 60, kind = "choice", label = "Repeat", tip = "Alert again for the same player after (seconds). How long before the same player can set off another card.", choices = { { 30, "30" }, { 60, "60" }, { 180, "180" } }, tab = "Alert" },
})
ns.Mark("Helpers/EnemyAlert")
AzerothMentor5NS.disk = "5.0.778"      -- the version of these files (Core/Lazy.lua: Disk)

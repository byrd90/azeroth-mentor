-- PvPZone (ported from the 4.6 PvPZone): one dock card that changes with who holds the zone you are in, so you know at a glance whether other players can attack you.
--   Alliance land, Horde land, contested, sanctuary (no player combat), free-for-all. It says whether YOU are PvP flagged right now.
-- It reads only the game's own zone call (GetZonePVPInfo) and your own flag; the zone table (a small data folder) fills a gap or adds a note for towns and sanctuary pockets.
-- The live game is the boss: a disagreement with the table is saved (AzerothMentor5DB.m.pvpzone.mismatch) so the table can be fixed.
local ns = AzerothMentor5NS
local P = {}
ns.PvPZone = P
local S, A = ns.Settings, ns.Api
local function get(k) return S.Get("pvpzone", k) end
local function sv() AzerothMentor5DB.m = AzerothMentor5DB.m or {}; local d = AzerothMentor5DB.m.pvpzone or {}; AzerothMentor5DB.m.pvpzone = d; return d end

local COLOR = { Alliance = { .35, .6, 1 }, Horde = { 1, .3, .3 }, contested = { 1, .82, .2 }, sanctuary = { .3, .9, .8 }, combat = { .8, .45, 1 }, none = { .7, .7, .7 } }
local ICON = { Alliance = "Interface\\Icons\\INV_BannerPVP_02", Horde = "Interface\\Icons\\INV_BannerPVP_01", contested = "Interface\\Icons\\Ability_DualWield",
  sanctuary = "Interface\\Icons\\Spell_Holy_DivineIntervention", combat = "Interface\\Icons\\Achievement_PVP_A_A", none = "Interface\\Icons\\INV_Misc_QuestionMark" }
-- used only when the game's own zone call gives no answer
local LAND = { ["Elwynn Forest"] = "Alliance", ["Westfall"] = "Alliance", ["Dun Morogh"] = "Alliance", ["Loch Modan"] = "Alliance", ["Darkshore"] = "Alliance", ["Teldrassil"] = "Alliance",
  ["Stormwind City"] = "Alliance", ["Ironforge"] = "Alliance", ["Darnassus"] = "Alliance", ["Azuremyst Isle"] = "Alliance", ["Bloodmyst Isle"] = "Alliance",
  ["Durotar"] = "Horde", ["Mulgore"] = "Horde", ["Tirisfal Glades"] = "Horde", ["Silverpine Forest"] = "Horde", ["Orgrimmar"] = "Horde", ["Thunder Bluff"] = "Horde",
  ["Undercity"] = "Horde", ["Eversong Woods"] = "Horde", ["Ghostlands"] = "Horde" }

-- Forever's zone table: the holder of the zone you are in, a note for towns and sanctuary pockets, and a fallback when the game says nothing
function P.Table()
  if not ns.Load("zd") then return nil end
  local D = ns.PvPZoneData; if not D then return nil end
  local sub = A.Str(A.Safe(_G.GetSubZoneText)) or ""
  local out = {}
  if sub ~= "" then
    for _, s in pairs(D.subzones or {}) do
      if s.n == sub and s.c ~= 3 then
        out.subzone = s
        if s.sanct then out.kind, out.note = "sanctuary", sub .. " is a sanctuary pocket: nobody can attack another player here."
        elseif s.status == "neutral_town" then out.note = sub .. " is a neutral town. It is not a sanctuary: you can still be attacked here." end
        break
      end
    end
  end
  local m = _G.C_Map and _G.C_Map.GetBestMapForUnit and A.Safe(_G.C_Map.GetBestMapForUnit, "player")
  local z = type(m) == "number" and D.byUiMap and D.byUiMap[m] and D.zones[D.byUiMap[m]] or nil
  if not z then
    local name = A.Str(A.Safe(_G.GetZoneText)) or ""
    for _, row in pairs(D.zones or {}) do if row.n == name then z = row; break end end
  end
  if z and z.c ~= 3 then
    out.zone = z
    if not out.kind then
      if z.status == "sanctuary" or z.sanct then out.kind = "sanctuary"
      elseif z.holder == "Alliance" or z.holder == "Horde" then out.kind = z.holder
      elseif z.status == "contested" then out.kind = "contested" end
    end
    if z.c == 2 then out.soft = true end   -- a hint carried over from the older tables, not seen in the Forever tables
  end
  return out
end
-- who owns the zone, and what that means
function P.Read()
  local pvp, ffa, owner
  local fn = _G.GetZonePVPInfo or (_G.C_PvP and _G.C_PvP.GetZonePVPInfo)
  if fn then pvp, ffa, owner = A.Safe(fn) end
  if type(pvp) == "string" then pvp = pvp:lower() else pvp = nil end
  local mine = A.Str(A.Safe(_G.UnitFactionGroup, "player"))
  if mine ~= "Alliance" and mine ~= "Horde" then mine = nil end
  local other = mine and (mine == "Alliance" and "Horde" or "Alliance") or nil
  local flagged = A.Yes(_G.UnitIsPVP, "player")
  local zone = A.Str(A.Safe(_G.GetZoneText)) or ""
  local kind
  if pvp == "sanctuary" then kind = "sanctuary"
  elseif pvp == "friendly" then kind = mine or "none"
  elseif pvp == "hostile" then kind = other or "none"
  elseif pvp == "contested" then kind = "contested"
  elseif pvp == "arena" or pvp == "combat" or ffa == true then kind = "combat"
  else
    local tb = P.Table()
    if tb and tb.kind and not tb.soft then kind = tb.kind
    else local land = LAND[zone]; if land == "Alliance" or land == "Horde" then kind = land else kind = "none" end end
  end
  local note
  local okT, tb2 = pcall(P.Table)
  if okT and tb2 then
    note = tb2.note
    if pvp and tb2.kind and not tb2.soft and kind ~= tb2.kind and not tb2.subzone then
      local d = sv(); local mm = d.mismatch or {}; d.mismatch = mm
      if not mm[zone] then local n = 0; for _ in pairs(mm) do n = n + 1 end; if n < 60 then mm[zone] = { api = kind, table = tb2.kind, raw = tostring(pvp) } end end
    end
  end
  return { note = note, kind = kind, flagged = flagged, zone = zone, mine = mine, raw = tostring(pvp) .. (owner and (" / " .. tostring(owner)) or "") }
end

local function words(r)
  local k, L = r.kind, {}
  local you = r.flagged and "You ARE PvP flagged: players of the other faction can attack you, and you can attack them." or "You are NOT PvP flagged right now."
  if k == "sanctuary" then L[1] = "Sanctuary: nobody can attack another player here."
  elseif k == "contested" then L[1] = "Contested land: neither faction owns it. On a PvP realm you are open to attack here, and you can attack the other faction."; L[2] = you
  elseif k == "combat" then L[1] = "Free-for-all zone: anyone can attack anyone here, even players of your own faction."; L[2] = you
  elseif k == "none" then L[1] = "Mentor cannot tell who holds this zone. The game says: " .. tostring(r.raw) .. "."
  elseif k == r.mine then L[1] = k .. " land (yours). Guards help you. The other faction can still hunt you if you are flagged; you are safest unflagged."; L[2] = you
  else L[1] = k .. " land (enemy). On a PvP realm you are open to attack and can attack them. Guards will attack you on sight."; L[2] = you end
  if r.note then L[#L + 1] = r.note end
  return L
end
local NAME = { Alliance = "Blue: Alliance land", Horde = "Red: Horde land", contested = "Yellow: contested land", sanctuary = "Teal: sanctuary (no player combat)", combat = "Purple: free-for-all (anyone attacks anyone)" }
local ORDER = { "Alliance", "Horde", "contested", "sanctuary", "combat" }
local function hex(c) return ("|cff%02x%02x%02x"):format(math.floor(c[1] * 255), math.floor(c[2] * 255), math.floor(c[3] * 255)) end
local cur
-- the card's tip: the colour you are in now and what it means, and every colour

-- the card's tooltip lines: the colour you are in and what it means; hold Shift to see every colour
function P.Tip(shift)
  local r = cur or P.Read(); local c = COLOR[r.kind] or COLOR.none
  local out = { NAME[r.kind] and (hex(c) .. NAME[r.kind] .. "|r") or "Zone owner unknown" }
  for _, l in ipairs(words(r)) do out[#out + 1] = l end
  if r.zone ~= "" then out[#out + 1] = "|cffa8adb8Zone: " .. r.zone .. "|r" end
  if shift then
    out[#out + 1] = "All colours:"
    for _, k in ipairs(ORDER) do out[#out + 1] = hex(COLOR[k]) .. NAME[k] .. "|r" end
    out[#out + 1] = "|cffa8adb8A PvP badge on the card means you are PvP flagged.|r"
  else out[#out + 1] = "|cffa8adb8Hold Shift to see every colour. Right-click to snooze.|r" end
  return out
end
local sig, lastZone
-- the "Show the card" button: brings the card back even if it was closed with the x, snoozed or switched off (it has no dock tile, so this is the way back)
function P.Show()
  ns.Window.cfg("card_pvpzone").off = nil
  if ns.Dock.Unsnooze then ns.Dock.Unsnooze("pvpzone") end
  sig = nil; P.Update(true)
end
local function close() if sig then ns.Dock.Hide("pvpzone"); sig = nil end end
function P.Update(force)
  if not ns.Modules.IsOn("pvpzone") then close(); return end
  if A.Yes(_G.IsInInstance) then close(); return end   -- dungeons, raids, battlegrounds and arenas have their own rules
  local r = P.Read(); cur = r
  local s = r.kind .. "|" .. tostring(r.flagged) .. "|" .. r.zone
  if s == sig and not force then return end
  sig = s
  local title = (r.kind == "Alliance" or r.kind == "Horde") and r.kind or (r.kind == "contested" and "Contested") or (r.kind == "sanctuary" and "Sanctuary") or (r.kind == "combat" and "Free-for-all") or "PvP"
  local rows = {}
  for i, l in ipairs(words(r)) do rows[#rows + 1] = { type = i == 1 and "owner" or (l == r.note and "note" or "flag"), text = l } end
  if r.zone ~= "" then rows[#rows + 1] = { type = "zone", text = "Zone: " .. r.zone } end
  local zoneNew = r.zone ~= lastZone; lastZone = r.zone
  ns.Dock.Show("pvpzone", { force = force or nil, nobadge = true, icon = ICON[r.kind] or ICON.none, title = title, tint = COLOR[r.kind] or COLOR.none, badge = r.flagged and "PvP" or nil, w = 340, rows = rows, tipFn = P.Tip,
    lineTypes = { { key = "owner", label = "Who holds it" }, { key = "flag", label = "Your PvP flag" }, { key = "note", label = "Town or sanctuary note" }, { key = "zone", label = "Zone name" } } })
end
function P.OnLogin()
  for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "ZONE_CHANGED", "ZONE_CHANGED_NEW_AREA", "ZONE_CHANGED_INDOORS", "PLAYER_FLAGS_CHANGED" }) do
    ns.Ev.On(e, "pvpzone", function() ns.Ev.Coalesce("pvpzone", 1, function() P.Update() end) end)
  end
  ns.Ev.OnUnit("UNIT_FACTION", "player", "pvpzone", function() ns.Ev.Coalesce("pvpzone", 1, function() P.Update() end) end)
  S.OnChange("pvpzone", "pvpzone", function() P.Update(true) end)
  ns.Sched.After(6, function() P.Update() end)
end
function P.OnEvent() end
function P.Status()
  local r = P.Read(); local tb = P.Table()
  local l = { "PvP zone | module " .. ns.Modules.StatusText("pvpzone"), "zone: " .. r.zone .. " | kind: " .. tostring(r.kind) .. " | PvP flagged: " .. tostring(r.flagged) .. " | game says: " .. r.raw,
    "table: " .. (tb and ((tb.zone and ("zone " .. tostring(tb.zone.n) .. " holder " .. tostring(tb.zone.holder)) or "no zone row") .. (tb.subzone and (" | subzone " .. tostring(tb.subzone.n)) or "")) or "not loaded") }
  local n = 0; for z, m in pairs(sv().mismatch or {}) do n = n + 1; l[#l + 1] = ("mismatch %s: game %s, table %s (%s)"):format(z, tostring(m.api), tostring(m.table), tostring(m.raw)) end
  if n == 0 then l[#l + 1] = "mismatches saved: none" end
  return table.concat(l, "\n")
end
function P.Preview()
  ns.Preview.Show("pvpzone", "PvP zone card preview", function(p)
    p:Box(0, 0, 340, 90, .09, .09, .12, .96); p:Icon(6, 6, 24, ICON.Horde); p:Text(36, 6, "Horde land  (PvP)", .95, .45, .4)
    p:Text(36, 26, "Horde land (enemy). On a PvP realm you are open to attack.", .8, .8, .85, 296); p:Text(36, 44, "You ARE PvP flagged.", .8, .8, .85, 296); p:Text(36, 62, "Zone: Durotar", .7, .7, .75, 296)
  end)
end
S.Define("pvpzone", {})
ns.Mark("World/PvPZone")

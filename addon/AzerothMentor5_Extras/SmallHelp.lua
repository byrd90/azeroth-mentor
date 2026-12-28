-- Small helpers (ported from the 4.6 Extras.lua): gathering skill on node tooltips, flight timer, stance/form icon, zone levels and fishing skill on the world map,
-- plain words after item stats, and the newest spell rank on your action bars. Every one has its own switch. Nothing polls: the flight timer ticks only while you fly,
-- events are added only for the helpers that are on (stance only for classes with forms, spell rank only when you turn it on).
-- Differs from 4.6: positions are set with sliders and the Move list; the Forever Essentials check is kept (that addon's own switch wins).
local ns = AzerothMentor5NS
local function P46() local p, o = AzerothMentor5DB.parked46 or {}, _G.MentorNextDB; return setmetatable({}, { __index = function(_, k) if p[k] ~= nil then return p[k] end if type(o) == "table" then return o[k] end end }) end   -- 4.6 data: the parked copy, else the 4.6 file itself (the park has a size cap)
local H = {}
ns.SmallHelp = H
local S, A = ns.Settings, ns.Api

S.Define("smallhelp", {
  { key = "explain", default = true, kind = "check", label = "Explain", tip = "Buffs on you get a line in plain words: what it does for you, with your own numbers. Spell damage +26 becomes: Shadow Bolt does about 22 more each time.", tab = "Tooltips", preview = true },
  { key = "gather", default = true, kind = "check", label = "Gather skill", tip = "Gathering skill on node tooltips. Hover a mining vein or herb: the skill it needs is added, coloured orange / yellow / green / grey by your skill.", tab = "Tooltips" },
  { key = "plain", default = true, kind = "check", label = "Plain words", tip = "Plain words on item stats. Adds what a stat does after +Stamina, +Spirit and the like on item tooltips.", tab = "Tooltips" },
  { key = "flight", default = true, kind = "check", label = "Flight timer", tip = "Shows how long the flight has taken, and after the first time, about how long it lasts.", tab = "Travel" },
  { key = "stance", default = true, kind = "check", label = "Stance / form icon", tip = "Shows your current stance or form as an icon. A warrior with no stance gets a red reminder.", tab = "Stance" },
  { key = "gsize", default = 36, kind = "slider", min = 20, max = 80, step = 2, label = "Stance icon size", tip = "Size in pixels.", tab = "Stance", preview = true },
  { key = "sx", default = 0, kind = "slider", min = -600, max = 600, step = 5, label = "Stance left / right", tip = "Distance from the middle of the screen.", tab = "Stance", preview = true },
  { key = "sy", default = -200, kind = "slider", min = -400, max = 400, step = 5, label = "Stance up / down", tip = "Distance from the middle of the screen.", tab = "Stance", preview = true },
  { key = "zones", default = true, kind = "check", label = "Zone levels", tip = "Zone levels on the map. Hover a zone on the continent map: its level range is shown, coloured by how it fits your level.", tab = "Map" },
  { key = "zfish", default = true, kind = "check", label = "Zone fishing", tip = "Fishing skill on the map. The fishing skill a zone needs: red too low, yellow some get away, green none get away. Steps aside when OpenMap or EllesmereUI already writes it.", tab = "Map" },
  { key = "uprank", default = false, kind = "check", label = "Newest rank", tip = "Use the newest spell rank on my bars. After you learn a new rank, spells on your bars are swapped to it (out of combat). Off by default because it moves things on your bars.", tab = "Bars" },
})
local function get(k) return S.Get("smallhelp", k) end

-- if EllesmereUI Forever Essentials does one of these and has it on, leave it alone
local function essential(key)
  local db = _G.EllesmereUIDB
  if not A.AddonLoaded("EllesmereUIForeverEssentials") then return false end
  return type(db) == "table" and type(db[key]) == "table" and db[key].enabled == true
end
-- 5.0.722: OpenMap writes zone levels and the fishing skill under the same zone name (one switch for both), EllesmereUI has a switch of its own for fishing
local function openMap()
  local d = A.AddonLoaded("OpenMap") and _G.OpenMapDB; if type(d) ~= "table" then return false end
  for _, v in pairs(d) do if type(v) == "table" and v.zoneLevels == true then return true end end
  return false
end
function H.Handled(which)
  if (which == "zones" or which == "zfish") and openMap() then return true end
  if which == "zfish" then local e = A.AddonLoaded("EllesmereUIForeverEssentials") and _G.EllesmereUIDB; return type(e) == "table" and type(e.zoneLevels) == "table" and e.zoneLevels.fishing == true or false end
  local k = ({ gather = "gatherSkill", stance = "activeForm", zones = "zoneLevels", uprank = "spellUprank" })[which]; return k and essential(k) or false end
local function active(k) return ns.Modules.IsOn("smallhelp") and get(k) == true and not H.Handled(k) end

local function txt(s) if type(s) ~= "string" or A.IsSecret(s) then return nil end return s end

-- ---------- 1 gathering skill on node tooltips ----------
local ORES = { ["copper vein"] = 1, ["tin vein"] = 65, ["incendicite mineral vein"] = 65, ["silver vein"] = 75, ["lesser bloodstone deposit"] = 75, ["iron deposit"] = 125,
  ["indurium mineral vein"] = 150, ["gold vein"] = 155, ["mithril deposit"] = 175, ["truesilver deposit"] = 230, ["dark iron deposit"] = 230,
  ["small thorium vein"] = 245, ["rich thorium vein"] = 275 }
local HERBS = { [765] = 1, [2447] = 1, [2449] = 15, [785] = 50, [2450] = 70, [3820] = 85, [2453] = 100, [3355] = 115, [3369] = 120, [3356] = 125, [3357] = 150, [3818] = 160,
  [3821] = 170, [3358] = 185, [3819] = 195, [4625] = 205, [8831] = 210, [8836] = 220, [8838] = 230, [8839] = 235, [8845] = 245, [8846] = 250, [13464] = 260, [13463] = 270,
  [13465] = 280, [13466] = 285, [13467] = 290, [13468] = 300 }
local nodes
local function nkey(n) return (tostring(n):gsub("\226\128\153", "'"):lower()) end
local function build()
  nodes = {}
  for n, l in pairs(ORES) do nodes[n] = { "Mining", l } end
  for id, l in pairs(HERBS) do
    local n = _G.C_Item and _G.C_Item.GetItemNameByID and _G.C_Item.GetItemNameByID(id)
    if n then nodes[nkey(n)] = { "Herbalism", l } elseif _G.C_Item and _G.C_Item.RequestLoadItemDataByID then pcall(_G.C_Item.RequestLoadItemDataByID, id) end
  end
end
local function skillOf(name)
  if _G.GetNumSkillLines then
    for i = 1, _G.GetNumSkillLines() do local n, hdr, _, rank = _G.GetSkillLineInfo(i); if not hdr and n == name then return rank end end
  end
  if _G.GetProfessions then
    for _, ix in ipairs({ _G.GetProfessions() }) do if ix then local n, _, rank = _G.GetProfessionInfo(ix); if n == name then return rank end end end
  end
end
local function odds(skill, need) local o = skill - need
  if o < 25 then return "|cffff8040" elseif o < 50 then return "|cffffff00" elseif o < 100 then return "|cff40c040" end return "|cff808080" end
-- the skill a vein or herb needs, by its name (used by the party lines on the same tooltip)
function H.NodeNeed(title) title = txt(title); if not title then return nil end if not nodes or not next(nodes) then build() end local n = nodes[nkey(title)]; return n and n[2] end
-- the least skill somebody needs to have gathered this ore or herb (by its item number)
local OREITEM = { [2770] = 1, [2771] = 65, [2775] = 75, [2772] = 125, [2776] = 155, [3858] = 175, [7911] = 230, [11370] = 230, [10620] = 245 }
function H.ItemNeed(id) id = tonumber(id); return id and (OREITEM[id] or HERBS[id]) end
function H.Gather(tt)
  if not active("gather") then return end
  local t = _G.GameTooltipTextLeft1; local title = t and txt(t:GetText())
  if not title then return end
  if not nodes or not next(nodes) then build() end
  local node = nodes and nodes[nkey(title)]; if not node then return end
  for i = 2, tt:NumLines() do
    local fs = _G["GameTooltipTextLeft" .. i]; local s = fs and txt(fs:GetText())
    if s and s:find(node[1], 1, true) and not s:find("%(%d+%)") then      -- 5.0.633: any skill number already on the line counts (a red line ends in a colour code, so the old end-of-line test missed it and the number showed twice)
      local sk = skillOf(node[1])
      fs:SetText(s .. " " .. (sk and odds(sk, node[2]) or "|cffff4040") .. "(" .. node[2] .. ")|r"); tt:Show(); return
    end
  end
end

-- ---------- 2 flight timer ----------
local ff, flight
local function fmt(s) s = math.max(0, math.floor(s + .5)); return ("%d:%02d"):format(s / 60, s % 60) end
local function flights() AzerothMentor5DB.m.smallhelpFlights = AzerothMentor5DB.m.smallhelpFlights or {}; return AzerothMentor5DB.m.smallhelpFlights end
local function flightFrame()
  if ff then return ff end
  ff = _G.CreateFrame("Frame", "AzerothMentor5FlightTimer", _G.UIParent); ff:SetSize(220, 24); ff:SetPoint("TOP", _G.UIParent, "TOP", 0, -120); ff:Hide()
  ff.t = ff:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge"); ff.t:SetPoint("CENTER")
  return ff
end
local function flightTick()
  if not flight then ns.Sched.Stop("smallhelp-flight"); if ff then ff:Hide() end return end
  local now = _G.GetTime()
  if not (_G.UnitOnTaxi and _G.UnitOnTaxi("player")) then
    if now - flight.t0 > 3 then
      if flight.route then flights()[flight.route] = math.floor(now - flight.t0 + .5) end
      flight = nil; ns.Sched.Stop("smallhelp-flight"); if ff then ff:Hide() end
    end
    return
  end
  local d = now - flight.t0
  local known = flight.route and flights()[flight.route]
  flightFrame().t:SetText(known and ("Flight " .. fmt(d) .. " / about " .. fmt(known)) or ("Flight " .. fmt(d)))
end
function H.StartFlight(dest)
  if not active("flight") or flight then return end
  local here = (_G.GetMinimapZoneText and _G.GetMinimapZoneText()) or "?"
  flight = { t0 = _G.GetTime(), route = dest and (here .. ">" .. dest) or nil }
  flightFrame():Show(); flightFrame().t:SetText("Flight 0:00")
  ns.Sched.Every("smallhelp-flight", .5, flightTick)
end

-- ---------- 3 stance icon ----------
local sf
local function stanceFrame()
  if sf then return sf end
  sf = _G.CreateFrame("Frame", "AzerothMentor5StanceIcon", _G.UIParent); sf:SetSize(36, 36)
  sf.ic = sf:CreateTexture(nil, "ARTWORK"); sf.ic:SetAllPoints()
  sf.t = sf:CreateFontString(nil, "OVERLAY", "GameFontNormal"); sf.t:SetPoint("TOP", sf, "BOTTOM", 0, -2)
  return sf
end
function H.Stance()
  if not active("stance") or not (_G.GetShapeshiftForm and _G.GetShapeshiftFormInfo) then if sf then sf:Hide() end return end
  local n = _G.GetNumShapeshiftForms and _G.GetNumShapeshiftForms() or 0
  if n == 0 then if sf then sf:Hide() end return end
  local f = stanceFrame(); local sz = tonumber(get("gsize")) or 36; f:SetSize(sz, sz)
  f:ClearAllPoints(); f:SetPoint("CENTER", _G.UIParent, "CENTER", tonumber(get("sx")) or 0, tonumber(get("sy")) or -200)
  local i = _G.GetShapeshiftForm()
  if i and i > 0 then
    f.ic:SetTexture((_G.GetShapeshiftFormInfo(i))); f.ic:SetVertexColor(1, 1, 1); f.t:SetText(""); f:Show()
  elseif select(2, _G.UnitClass("player")) == "WARRIOR" then
    f.ic:SetTexture((_G.GetShapeshiftFormInfo(1))); f.ic:SetVertexColor(1, .3, .3); f.t:SetText("|cffff4040No stance|r"); f:Show()
  else f:Hide() end
end

-- ---------- 4 zone levels and fishing skill on the world map ----------
local LEVELS = { [1426]={1,10},[1429]={1,10},[1420]={1,10},[1432]={10,20},[1436]={10,20},[1421]={10,20},[1433]={15,25},[1431]={18,30},[1437]={20,30},[1424]={20,30},
  [1416]={30,40},[1417]={30,40},[1434]={30,45},[1418]={35,45},[1435]={35,45},[1425]={40,50},[1427]={43,50},[1419]={45,55},[1428]={50,58},[1422]={51,58},[1423]={53,60},
  [1430]={55,60},[1411]={1,10},[1412]={1,10},[1438]={1,10},[1439]={10,20},[1413]={10,25},[1442]={15,27},[1440]={18,30},[1441]={25,35},[1443]={30,40},[1445]={35,45},
  [1444]={40,50},[1446]={40,50},[1447]={45,55},[1448]={48,55},[1449]={48,55},[1451]={55,60},[1452]={55,60},[2548]={35,45},[2482]={55,60},[2652]={35,45},[2521]={1,12} }
local FISH = { [1426]=-70,[1429]=-70,[1420]=-70,[1432]=-20,[1436]=-20,[1421]=-20,[1433]=55,[1431]=55,[1437]=55,[1424]=55,[1416]=130,[1417]=130,[1434]=130,[1435]=130,
  [1425]=205,[1422]=205,[1423]=330,[1428]=330,[1430]=330,[1411]=-70,[1412]=-70,[1438]=-70,[1439]=-20,[1413]=-20,[1442]=55,[1440]=55,[1441]=130,[1443]=130,[1445]=130,
  [1444]=205,[1446]=205,[1447]=205,[1448]=205,[1449]=205,[1451]=330,[1452]=330 }
local zhook, zbyName, ztext, zfish
local function fishSkill()
  if _G.GetNumSkillLines then for i = 1, _G.GetNumSkillLines() do local n, h, _, r, _, m = _G.GetSkillLineInfo(i); if not h and n == "Fishing" then return r + (m or 0) end end end
  if _G.GetProfessions then local _, _, _, f = _G.GetProfessions(); if f then local _, _, r, _, _, _, _, m = _G.GetProfessionInfo(f); return r + (m or 0) end end
end
local function onZoneName(_, name)
  if not (ztext and ns.Modules.IsOn("smallhelp")) then return end
  local wantLv, wantFish = get("zones") == true and not H.Handled("zones"), get("zfish") == true and not H.Handled("zfish")
  local zone, cont
  if name and name ~= "" and _G.WorldMapFrame and _G.WorldMapFrame.GetMapID then
    local id = _G.WorldMapFrame:GetMapID(); local info = id and _G.C_Map.GetMapInfo(id)
    if info and info.mapType == _G.Enum.UIMapType.Continent then zone, cont = zbyName[name], true
    elseif info and info.mapType == _G.Enum.UIMapType.Zone then zone = id end
  end
  local lv = wantLv and cont and zone and LEVELS[zone]; local base = wantFish and zone and FISH[zone]
  if not (lv or base) then ztext:Hide(); zfish:Hide(); return end
  if lv then
    local pl = _G.UnitLevel("player"); local c = (pl < lv[1] and _G.GetQuestDifficultyColor(lv[1])) or (pl > lv[2] and _G.GetQuestDifficultyColor(lv[2] - 2)) or { r = 1, g = .5, b = .25 }
    ztext:SetText(("|cff%02x%02x%02x(%d-%d)|r"):format((c.r or 1) * 255, (c.g or 1) * 255, (c.b or 1) * 255, lv[1], lv[2])); ztext:Show()
  else ztext:Hide() end
  if base then
    local lo, hi = math.max(base, 1), base + 95; local sk = fishSkill()
    local col = not sk and "|cffffffff" or sk < lo and "|cffff4040" or sk < hi and "|cffffd100" or "|cff40ff40"
    zfish:SetText(col .. "Fishing " .. lo .. "|r"); zfish:ClearAllPoints(); zfish:SetPoint("TOP", lv and ztext or zhook.Name, "BOTTOM", 0, -4); zfish:Show()
  else zfish:Hide() end
end
local function buildZones()
  if zhook or not _G.WorldMapFrame then return end
  local label
  for p in pairs(_G.WorldMapFrame.dataProviders or {}) do if type(p) == "table" and p.Label and p.Label.Name and p.Label.labelInfoByType then label = p.Label; break end end
  if not label then return end
  zhook = label; zbyName = {}
  for id in pairs(LEVELS) do local i = _G.C_Map.GetMapInfo(id); if i and i.name then zbyName[i.name] = id end end
  for id in pairs(FISH) do local i = _G.C_Map.GetMapInfo(id); if i and i.name then zbyName[i.name] = id end end
  local h = _G.CreateFrame("Frame", nil, _G.WorldMapFrame.ScrollContainer); h:SetAllPoints(); h:SetFrameStrata("HIGH")
  ztext = h:CreateFontString(nil, "OVERLAY", "SubZoneTextFont"); zfish = h:CreateFontString(nil, "OVERLAY", "SubZoneTextFont")
  local f, sz, fl = label.Name:GetFont(); if f and sz then ztext:SetFont(f, math.floor(sz * .7 + .5), fl); zfish:SetFont(f, math.max(9, math.floor(sz * .4 + .5)), fl) end
  ztext:SetPoint("TOP", label.Name, "BOTTOM", 0, -6); ztext:Hide(); zfish:Hide()
  _G.hooksecurefunc(label.Name, "SetText", onZoneName)
end
local function applyZones()
  if zhook then return end
  if not (get("zones") or get("zfish")) then return end
  if A.AddonLoaded("Blizzard_WorldMap") then pcall(buildZones); return end
  ns.Ev.On("ADDON_LOADED", "smallhelp-map", function(_, n) if n == "Blizzard_WorldMap" then ns.Ev.Off("ADDON_LOADED", "smallhelp-map"); pcall(buildZones) end end)
end

-- ---------- 5 plain words on item stats ----------
local HINT = { Stamina = "more health", Intellect = "more mana and spell power", Spirit = "faster health and mana regen", Strength = "more attack power and block",
  Agility = "more attack power, crit and dodge", Armor = "less physical damage taken" }
local function plainTip(tt)
  if not active("plain") then return end
  for i = 2, math.min(tt:NumLines(), 24) do
    local fs = _G[(tt:GetName() or "GameTooltip") .. "TextLeft" .. i]; local s = fs and txt(fs:GetText())
    if s and not s:find("%(") then
      local stat = s:match("^%+%d+ (%a+)$")
      if stat and HINT[stat] then fs:SetText(s .. " |cff9a9a9a(" .. HINT[stat] .. ")|r") end
    end
  end
end

-- ---------- 6 newest spell rank on the bars ----------
local pend
local function upgradeBars()
  pend = false
  if A.InCombat() or (_G.GetCursorInfo and _G.GetCursorInfo()) then pend = true; return end
  if not (_G.C_Spell and _G.C_Spell.GetSpellInfo and _G.GetActionInfo) then return end
  local n = 0
  for slot = 1, (_G.MAX_ACTION_SLOT or 180) do
    local kind, id = _G.GetActionInfo(slot)
    if kind == "spell" and type(id) == "number" and not A.IsSecret(id) then
      local name = _G.C_Spell.GetSpellName and _G.C_Spell.GetSpellName(id)
      local top = name and _G.C_Spell.GetSpellInfo(name)
      if top and top.spellID and top.spellID ~= id and _G.IsSpellKnown and _G.IsSpellKnown(id) then
        _G.C_Spell.PickupSpell(top.spellID); _G.PlaceAction(slot); _G.ClearCursor(); n = n + 1
      end
    end
  end
  H.lastUpranked = n
  if n > 0 then ns.Say(("Upranked %d action bar slot%s to the newest spell rank."):format(n, n == 1 and "" or "s")) end
end

-- ---------- one-time copy of the 4.6 choices (4.6 kept them in db.extras; the 4.6 settings migration parks that table) ----------
function H.Import()
  local m = AzerothMentor5DB.m
  if m.smallhelpImported then return end
  m.smallhelpImported = true
  local old = P46().extras
  if type(old) ~= "table" then return end
  for _, k in ipairs({ "gather", "plain", "flight", "stance", "zones", "zfish", "uprank", "gsize", "sx", "sy" }) do
    local sp, v = S.Spec("smallhelp", k), old[k]
    if sp and v ~= nil and type(v) == type(sp.default) then S.Set("smallhelp", k, v) end
  end
  if type(old.flights) == "table" then local f = flights(); for r, secs in pairs(old.flights) do if type(r) == "string" and type(secs) == "number" and f[r] == nil then f[r] = secs end end end
end

-- ---------- 5.0.676 what a buff really does, in plain words with your own numbers ----------
-- spells to show spell damage with: { name, share of the spell damage one cast gets, true = spread over its whole run }
local SHOWS = {
  WARLOCK = { { "Shadow Bolt", .857 }, { "Corruption", 1, true } }, MAGE = { { "Frostbolt", .814 }, { "Fireball", 1 } }, PRIEST = { { "Smite", .714 }, { "Shadow Word: Pain", 1, true } },
  DRUID = { { "Wrath", .571 }, { "Starfire", 1 } }, SHAMAN = { { "Lightning Bolt", .794 } }, PALADIN = { { "Holy Light", .714 } },
}
local function knows(n) local f = _G.C_Spell and _G.C_Spell.GetSpellInfo; if f then return A.Safe(f, n) ~= nil end return ns.Api.Old.GetSpellInfo and A.Safe(ns.Api.Old.GetSpellInfo, n) ~= nil end
local function amount(t, w) return tonumber(t:match(w .. " increased by u?p? ?t?o? ?(%d+)%f[^%d%%]") or t:match(w .. " by u?p? ?t?o? ?(%d+)%f[^%d%%]") or t:match("%+(%d+) " .. w)) end
local function round(v) return math.floor(v + .5) end
function H.Meaning(text)
  local t = tostring(text):lower():gsub("\n", " "); local out = {}
  local _, cls = A.Safe(_G.UnitClass, "player"); local lvl = A.Num(A.Safe(_G.UnitLevel, "player")) or 1
  local function say(s) out[#out + 1] = s end
  local mana = (A.Num(A.Safe(_G.UnitPowerMax, "player", 0)) or 0) > 0
  local sp = amount(t, "spell damage") or amount(t, "magical spells and effects") or amount(t, "spell power")
  if sp then
    local p = {}; for _, e in ipairs(SHOWS[cls] or {}) do if knows(e[1]) then p[#p + 1] = e[1] .. " does about " .. round(sp * e[2]) .. " more" .. (e[3] and " over its whole run" or " each time") end end
    say("Your spells hit harder." .. (#p > 0 and (" " .. table.concat(p, ", ") .. ".") or ""))
  end
  local all = amount(t, "all stats") or amount(t, "all attributes")
  local v = amount(t, "stamina") or all; if v then say("You have about " .. v * 10 .. " more health.") end
  v = amount(t, "intellect") or all; if v and mana then say("You have about " .. v * 15 .. " more mana, and your spells crit a little more often.") end
  v = amount(t, "spirit"); if v and mana then say("Your mana comes back faster while you are not casting.") end
  v = amount(t, "attack power"); if v then say("Your weapon does about " .. ("%.1f"):format(v / 14):gsub("%.0$", "") .. " more damage every second.") end
  v = amount(t, "armor")
  if v then
    local _, eff = A.Safe(_G.UnitArmor, "player"); eff = A.Num(eff)
    if eff and eff > v then local K = 400 + 85 * lvl; local with, without = K / (eff + K), K / (eff - v + K); say("Weapon hits on you are about " .. math.max(1, round((1 - with / without) * 100)) .. "% smaller. Magic is not changed.") else say("Weapon hits on you are smaller. Magic is not changed.") end
  end
  local n, s = t:match("(%d+) mana every (%d+) sec"); if not n then n, s = t:match("(%d+) mana per (%d+) sec") end
  if n and tonumber(s) > 0 then say("That is about " .. round(tonumber(n) * 60 / tonumber(s)) .. " mana a minute.") end
  n, s = t:match("(%d+) health every (%d+) sec"); if n and tonumber(s) > 0 then say("That is about " .. round(tonumber(n) * 60 / tonumber(s)) .. " health a minute.") end
  v = tonumber(t:match("critical[%a ]- by (%d+)%%") or t:match("crit[%a ]- by (%d+)%%")); if v then say("About " .. v .. " more of every 100 hits are crits, which do extra damage.") end
  v = tonumber(t:match("casting speed[%a ]- by (%d+)%%")); if v then say(("A 2.5 second cast takes %.1f seconds."):format(2.5 / (1 + v / 100))) end
  v = tonumber(t:match("damage[%a ]- increased by (%d+)%%") or t:match("damage dealt by (%d+)%%")); if v then say("Where you did 100 damage, you now do " .. 100 + v .. ".") end
  local sch; sch, v = t:match("(%a+) resistance[%a ]- by (%d+)"); if v and sch ~= "all" and lvl > 0 then say(("From a mob of your level you take about %d%% less %s damage on average."):format(math.min(75, round(tonumber(v) / (5 * lvl) * 75)), sch)) end
  return out
end
ns.Tips.Add("aura", "smallhelp_plain", function(tt, data, out)
  if not active("explain") or not tt or not tt.GetName then return end
  local id = type(data) == "table" and data.id; if id and A.IsSecret(id) then return end
  local mine = _G.C_UnitAuras and _G.C_UnitAuras.GetPlayerAuraBySpellID
  if id and mine and A.Safe(mine, id) == nil then return end      -- somebody else's buff: the numbers would not be about you
  local b = {}
  for i = 2, math.min(tonumber(tt:NumLines()) or 0, 8) do local fs = _G[tt:GetName() .. "TextLeft" .. i]; local s = fs and txt(fs:GetText()); if s then b[#b + 1] = s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "") end end
  local l = H.Meaning(table.concat(b, " "))
  for i = 1, math.min(#l, 2) do ns.Tips.Line(out, l[i], nil, .55, .85, 1) end
end, 60)
ns.Tips.Want("aura", "smallhelp")

-- ---------- switching on what is wanted ----------
local tipHooked, plainHooked, tidHooked
local function listen()
  local on = ns.Modules.IsOn("smallhelp")
  if on and get("gather") and not tipHooked and _G.GameTooltip and _G.GameTooltip.HookScript then
    tipHooked = true; _G.GameTooltip:HookScript("OnShow", function(tt) pcall(H.Gather, tt) end)
  end
  if on and get("plain") and not plainHooked then
    plainHooked = true
    local TDP = _G.TooltipDataProcessor
    if TDP and TDP.AddTooltipPostCall and _G.Enum and _G.Enum.TooltipDataType then pcall(TDP.AddTooltipPostCall, _G.Enum.TooltipDataType.Item, function(tt) pcall(plainTip, tt) end)
    elseif _G.GameTooltip then _G.GameTooltip:HookScript("OnTooltipSetItem", function(tt) pcall(plainTip, tt) end) end
  end
  if on and get("flight") and not tidHooked and _G.TakeTaxiNode then
    tidHooked = true
    _G.hooksecurefunc("TakeTaxiNode", function(i)
      local ok, nm = pcall(_G.TaxiNodeName, i); H.dest = ok and nm or nil
      ns.Sched.After(1.5, function() if _G.UnitOnTaxi and _G.UnitOnTaxi("player") then H.StartFlight(H.dest) end end)
    end)
  end
  -- stance: events only if the class has forms and the helper is on
  local forms = _G.GetNumShapeshiftForms and _G.GetNumShapeshiftForms() or 0
  if on and get("stance") and forms > 0 then
    for _, e in ipairs({ "UPDATE_SHAPESHIFT_FORM", "UPDATE_SHAPESHIFT_FORMS" }) do ns.Ev.On(e, "smallhelp", function() H.Stance() end) end
  else
    for _, e in ipairs({ "UPDATE_SHAPESHIFT_FORM", "UPDATE_SHAPESHIFT_FORMS" }) do ns.Ev.Off(e, "smallhelp") end
  end
  if on and get("uprank") and not H.Handled("uprank") then
    ns.Ev.On("SPELLS_CHANGED", "smallhelp", function() pend = true; ns.Sched.After(1.5, function() if pend then upgradeBars() end end) end)
    ns.Ev.On("PLAYER_REGEN_ENABLED", "smallhelp", function() if pend then upgradeBars() end end)
  else ns.Ev.Off("SPELLS_CHANGED", "smallhelp"); ns.Ev.Off("PLAYER_REGEN_ENABLED", "smallhelp") end
  if on then applyZones() end
  H.Stance()
end
H.Refresh = listen
S.OnChange("smallhelp", "smallhelp", function() ns.Sched.After(.1, function() pcall(listen) end) end)
ns.Ev.Login("smallhelp", function() ns.Sched.After(2, function() pcall(H.Import); pcall(listen) end) end)

-- ---------- check and preview ----------
function H.Report()
  local L = { "Small helpers check", ("Module on: %s"):format(tostring(ns.Modules.IsOn("smallhelp"))) }
  for _, k in ipairs({ "gather", "plain", "flight", "stance", "zones", "zfish", "uprank" }) do
    L[#L + 1] = ("%-8s setting %-5s  other addon handles it: %s"):format(k, tostring(get(k)), tostring(H.Handled(k)))
  end
  L[#L + 1] = ("Forms on this character: %d. Stance icon shown: %s"):format(_G.GetNumShapeshiftForms and _G.GetNumShapeshiftForms() or 0, tostring(sf and sf:IsShown() or false))
  L[#L + 1] = ("Flight running: %s. Routes learned: %d"):format(tostring(flight ~= nil), (function() local n = 0 for _ in pairs(flights()) do n = n + 1 end return n end)())
  L[#L + 1] = ("World map hooked: %s. Last upranked slots: %s"):format(tostring(zhook ~= nil), tostring(H.lastUpranked))
  L[#L + 1] = "Not ported: nothing from 4.6 Extras is left out."
  return table.concat(L, "\n")
end
function H.Preview()
  ns.Preview.Show("smallhelp", "Small helpers preview", function(p)
    p:Box(0, 0, 330, get("explain") and 130 or 92, .09, .09, .12, .96)
    if get("explain") then p:Text(8, 92, "Demonic Knowledge: spell damage +26", 1, .82, 0, 300); p:Text(8, 108, "Your spells hit harder. Shadow Bolt does about 22 more.", .55, .85, 1, 300) end
    p:Text(8, 6, "Mithril Deposit", 1, 1, 1); p:Text(8, 22, "Requires Mining (175)", .8, .8, .8, 300)
    p:Text(8, 40, "+8 Stamina |cff9a9a9a(more health)|r", .3, 1, .3, 300)
    p:Text(8, 58, "Flight 1:12 / about 3:05", 1, .82, 0, 300)
    p:Text(8, 74, "Stance icon: red 'No stance' for a warrior without one", .8, .4, .4, 316)
  end)
end
function H.Open() if ns.TestWin and ns.TestWin.Copy then ns.TestWin.Copy(H.Report()) end end

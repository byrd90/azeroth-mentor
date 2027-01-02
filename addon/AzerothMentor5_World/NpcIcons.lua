-- NPC icons: a small picture over the nameplate of friendly NPCs that matter: repair (anvil), class trainer (class icon), profession trainer, vendor,
-- flight master, auction house, banker, innkeeper, stable master, quartermaster. Mentor learns what an NPC is the first time it sees it (the subtitle
-- line under the name) and from the windows you open yourself. It only draws its own small frame; it never touches the nameplate.
local ns = AzerothMentor5NS
local I = {}
ns.NpcIcons = I
local S, A = ns.Settings, ns.Api
local function db() AzerothMentor5DB.m = AzerothMentor5DB.m or {}; local d = AzerothMentor5DB.m.npcKinds or {}; AzerothMentor5DB.m.npcKinds = d; return d end
local function get(k) return S.Get("nameplates", k) end
local T = "Interface\\Minimap\\Tracking\\"
local ART = { repair = T .. "Repair", vendor = "Interface\\GossipFrame\\VendorGossipIcon", flight = T .. "FlightMaster", auction = T .. "Auctioneer",
  bank = T .. "Banker", inn = T .. "Innkeeper", stable = T .. "StableMaster", prof = T .. "Profession", quartermaster = "Interface\\Icons\\INV_BannerPVP_02", guard = "Interface\\Icons\\INV_Shield_05", transmog = "Interface\\Icons\\INV_Shirt_White_01", escort = "Interface\\Icons\\Ability_Tracking" }
local EXTRA = {   -- flag, setting, words in the subtitle, hover text
  { "f", "flight", { "flight master", "flight point", "gryphon master", "hippogryph master", "wind rider master", "windrider master", "bat handler", "wyvern master", "dragonhawk master", "gryphon handler" }, "Flight master" },
  { "a", "auction", { "auctioneer" }, "Auction house" },
  { "b", "bank", { "banker" }, "Bank" },
  { "i", "inn", { "innkeeper" }, "Innkeeper" },
  { "s", "stable", { "stable master" }, "Stable master" },
  { "q", "quartermaster", { "quartermaster" }, "PvP quartermaster: battleground and honor gear" },
  { "t", "transmog", { "transmogrif" }, "Transmogrifier: change how your gear looks" },
}
-- guards have no subtitle; their name says it (Stormwind City Guard, Orgrimmar Grunt, Darnassus Sentinel ...). Only the city guards that give directions (ask them for the bank, auction house,
-- trainers ...): militia, "Protector", village sentinels and zone defenders only fight, so they get no icon. (ported from 4.6)
local GUARDWORDS = { "city guard", "ironforge guard", "darnassus sentinel", "orgrimmar grunt", "thunder bluff brave", "undercity guardian", "stormwind guard", "silvermoon guardian", "exodar peacekeeper", "city patroller" }
local FACTINT = { Alliance = { .35, .6, 1 }, Horde = { 1, .3, .3 } }   -- the guard icon: blue for the Alliance, red for the Horde
local function guardName(unit)
  local nm = A.Safe(_G.UnitName, unit)
  if type(nm) ~= "string" or A.IsSecret(nm) then return false end
  local low = nm:lower()
  for _, w in ipairs(GUARDWORDS) do if low:find(w, 1, true) then return true end end
  return false
end
local PROFWORDS = { "alchemy", "alchemist", "blacksmith", "cook", "enchant", "engineer", "first aid", "fishing", "herbalis", "leatherwork", "mining", "miner", "skinning", "skinner", "tailor", "smelting", "jewelcraft", "inscription", "scribe" }
local WORDS = { "vendor", "merchant", "goods", "supplies", "armorer", "weaponsmith", "reagents", "trader", "provisioner" }
local seen = {}   -- npc id -> false (nothing) or { r, v, c, p, f, a, b, i, s, q }
local classByName
local function className(txt)
  if not classByName then
    classByName = {}
    for _, tbl in ipairs({ _G.LOCALIZED_CLASS_NAMES_MALE or {}, _G.LOCALIZED_CLASS_NAMES_FEMALE or {} }) do for tok, nm in pairs(tbl) do if type(nm) == "string" then classByName[nm:lower()] = tok end end end
  end
  local low = txt:lower()
  for nm, tok in pairs(classByName) do if low:find(nm, 1, true) then return tok end end
end
local function npcId(guid)
  if type(guid) ~= "string" or A.IsSecret(guid) then return nil end
  local kind, _, _, _, _, id = strsplit("-", guid)
  if kind ~= "Creature" then return nil end
  return tonumber(id)
end
local tip
local function subtitle(unit)
  local lines = {}
  if _G.GetGuildInfo and unit ~= "npc" then local g = A.Safe(_G.GetGuildInfo, unit); if type(g) == "string" and g ~= "" and not A.IsSecret(g) then lines[#lines + 1] = g end end
  if _G.C_TooltipInfo and _G.C_TooltipInfo.GetUnit then
    local d = A.Safe(_G.C_TooltipInfo.GetUnit, unit)
    if type(d) == "table" and type(d.lines) == "table" then
      for i = 2, math.min(#d.lines, 4) do local t = d.lines[i] and d.lines[i].leftText; if type(t) == "string" and not A.IsSecret(t) then lines[#lines + 1] = t end end
    end
    return lines
  end
  if not tip then tip = CreateFrame("GameTooltip", "AzerothMentor5NpcTip", nil, "GameTooltipTemplate") end
  pcall(function()
    tip:SetOwner(UIParent, "ANCHOR_NONE"); tip:ClearLines(); tip:SetUnit(unit)
    for i = 2, math.min(tip:NumLines() or 0, 4) do local fs = _G["AzerothMentor5NpcTipTextLeft" .. i]; local t = fs and fs:GetText(); if type(t) == "string" and not A.IsSecret(t) then lines[#lines + 1] = t end end
  end)
  return lines
end
local function kindOf(unit, id)
  local c = seen[id]; if c ~= nil then return c or nil end
  local k = {}
  -- the roles shipped with the addon (learned in earlier play), the vendor list, then what 4.6 learned (read only), what 5.0 learned, and the vendors the collector saw
  local NS = ns.NpcSeed and ns.NpcSeed[id]; if NS then for _, f in ipairs({ "r", "v", "c", "f", "a", "b", "i", "s", "p" }) do if NS[f] ~= nil then k[f] = NS[f] end end end
  local VF = ns.VendorFlags and ns.VendorFlags[id]; if VF then k.v = true; if VF == 2 then k.r = true end end
  local o46 = rawget(_G, "MentorNextDB"); local L46 = type(o46) == "table" and type(o46.npcKinds) == "table" and o46.npcKinds[id]
  if type(L46) == "table" then for _, f in ipairs({ "r", "v", "c", "f", "a", "b", "i", "s", "p" }) do if L46[f] ~= nil then k[f] = L46[f] end end end
  local L = db()[id]; if L then for f, v in pairs(L) do k[f] = v end end
  local c5, c4 = rawget(_G, "AzerothMentor5Data"), rawget(_G, "AzerothMentorData")
  local O = (type(c5) == "table" and type(c5.vendors) == "table" and c5.vendors[id]) or (type(c4) == "table" and type(c4.vendors) == "table" and c4.vendors[id])
  if type(O) == "table" then k.v = true; if O.rep then k.r = true end end
  if guardName(unit) then k.g = true end
  if not (k.c or k.r or k.p or k.f or k.a or k.b or k.i or k.s or k.q or k.g or k.t) then
    for _, line in ipairs(subtitle(unit)) do
      local low = line:lower()
      if low:find("trainer", 1, true) and not k.c then
        k.c = className(line)
        if not k.c then for _, w in ipairs(PROFWORDS) do if low:find(w, 1, true) then k.p = true; break end end end
      end
      if not k.c and not k.p and #low <= 16 and not low:find("trainer", 1, true) then
        local bad = false; for _, w in ipairs(WORDS) do if low:find(w, 1, true) then bad = true end end
        if not bad then for _, w in ipairs(PROFWORDS) do if low:find(w, 1, true) then k.p = true; break end end end
      end
      for _, e in ipairs(EXTRA) do for _, w in ipairs(e[3]) do if low:find(w, 1, true) then k[e[1]] = true end end end
      if not low:find("innkeeper", 1, true) then for _, w in ipairs(WORDS) do if low:find(w, 1, true) then k.v = true end end end
      if low:find("repair", 1, true) then k.r = true end
    end
  end
  if k.r or k.v or k.c or k.p or k.f or k.a or k.b or k.i or k.s or k.q or k.g or k.t then seen[id] = k else seen[id] = false end
  return seen[id] or nil
end
function I.KindFor(unit)   -- 5.0.350: what Mentor knows this NPC is ({ v = vendor, r = repairs, ... }), for the unit tooltip
  local id = npcId(A.Safe(_G.UnitGUID, unit)); if not id then return nil, nil end
  return kindOf(unit, id), id
end
local function myClass() local _, c = A.Safe(_G.UnitClass, "player"); return c end
local function faction(unit) local f = A.Safe(_G.UnitFactionGroup, unit); if f ~= "Alliance" and f ~= "Horde" then f = A.Safe(_G.UnitFactionGroup, "player") end return f end
-- the 4.6 addon paints the same icons; with both installed every NPC showed two. Yield to it while its icons are on.
function I.Older()
  if not _G.SLASH_MENTORNEXT1 then return false end      -- 4.6's Lua is not loaded (the AzerothMentor folder is only the stub that keeps its saved data): nothing to yield to
  local d = _G.MentorNextDB; local c = type(d) == "table" and d.npcIcons
  return not (type(c) == "table" and c.on == false)
end
-- escort: a quest in your log whose objective says "Escort <name> ..." marks the NPC with that name. Read from the quest log when it changes, never per frame.
local escorts, escortNames = nil, nil
local STOP = { sentinel = true, guard = true, captain = true, master = true, lieutenant = true, innkeeper = true, the = true, out = true, ["of"] = true }
local function questTexts()
  local out = {}
  local C = _G.C_QuestLog
  if C and C.GetNumQuestLogEntries and C.GetInfo then
    local n = A.Num(A.Safe(C.GetNumQuestLogEntries)) or 0
    for i = 1, n do
      local d = A.Safe(C.GetInfo, i)
      if type(d) == "table" and not d.isHeader and d.questID and C.GetQuestObjectives then
        local objs = A.Safe(C.GetQuestObjectives, d.questID)
        if type(objs) == "table" then for _, o in ipairs(objs) do if type(o) == "table" and type(o.text) == "string" then out[#out + 1] = o.text end end end
      end
    end
  elseif _G.GetNumQuestLogEntries and _G.GetQuestLogTitle and _G.GetNumQuestLeaderBoards and _G.GetQuestLogLeaderBoard then
    local n = A.Num(A.Safe(_G.GetNumQuestLogEntries)) or 0
    for i = 1, n do
      local nb = A.Num(A.Safe(_G.GetNumQuestLeaderBoards, i)) or 0
      for j = 1, nb do local t = A.Safe(_G.GetQuestLogLeaderBoard, j, i); if type(t) == "string" then out[#out + 1] = t end end
    end
  end
  return out
end
function I.ScanEscorts()
  escorts = {}
  for _, t in ipairs(questTexts()) do
    if type(t) == "string" and not A.IsSecret(t) then
      local low = t:lower()
      local nm = low:match("^escort%s+(.-)%s+out of") or low:match("^escort%s+(.-)%s+to ") or low:match("^escort%s+(.-)%s+from ") or low:match("^escort%s+(.-)%s+back") or low:match("^escort%s+(.-)%s+safely") or low:match("^escort%s+(.-)%s+through") or low:match("^escort%s+(.-)%s+across") or low:match("^escort%s+(.-)%s*%(") or low:match("^escort%s+(.-)%s*:") or low:match("^escort%s+(.+)$")
      if nm and nm ~= "" then escorts[#escorts + 1] = nm end
    end
  end
  return #escorts
end
function I.IsEscort(unit)
  if not escorts then I.ScanEscorts() end
  if #escorts == 0 then return false end
  local nm = A.Safe(_G.UnitName, unit); if type(nm) ~= "string" or A.IsSecret(nm) then return false end
  nm = nm:lower()
  for _, e in ipairs(escorts) do
    if nm:find(e, 1, true) or e:find(nm, 1, true) then return true end
    local hit = 0; for w in nm:gmatch("%a%a%a%a+") do if not STOP[w] and e:find(w, 1, true) then hit = hit + 1 end end
    if hit > 0 then return true end
  end
  return false
end
function I.For(unit)
  if type(unit) ~= "string" or get("on") == false or I.Older() then return nil end
  if A.Yes(_G.UnitIsPlayer, unit) or A.Yes(_G.UnitCanAttack, "player", unit) then return nil end
  local id = npcId(A.Safe(_G.UnitGUID, unit)); if not id then return nil end
  local k = kindOf(unit, id)
  local out = {}
  if get("escort") ~= false and I.IsEscort(unit) then out[#out + 1] = { "escort", "Escort quest: this NPC follows you" } end
  if not k then if #out == 0 then return nil end return out end
  if get("repair") and k.r then out[#out + 1] = { "repair", "Repairs your gear" } end
  if get("trainer") and k.c and (not get("onlyMine") or k.c == myClass()) then out[#out + 1] = { "class", (_G.LOCALIZED_CLASS_NAMES_MALE and _G.LOCALIZED_CLASS_NAMES_MALE[k.c] or k.c) .. " trainer", k.c } end
  if get("prof") and k.p then out[#out + 1] = { "prof", "Profession trainer" } end
  for _, e in ipairs(EXTRA) do if get(e[2]) ~= false and k[e[1]] then out[#out + 1] = { e[2], e[4], e[2] == "quartermaster" and faction(unit) or nil } end end
  if get("guard") ~= false and k.g then local fc = faction(unit); out[#out + 1] = { "guard", fc .. " guard: ask them for directions to city places", fc } end
  if get("vendor") and k.v and not k.r then out[#out + 1] = { "vendor", "Sells goods" } end
  if #out == 0 then return nil end
  if not get("stack") then out = { out[1] } end
  return out
end

local pool, byPlate = {}, {}
local FACART = { Alliance = "Interface\\Icons\\INV_BannerPVP_02", Horde = "Interface\\Icons\\INV_BannerPVP_01" }
local function newIcon()
  local f = CreateFrame("Frame", nil, UIParent); f:SetSize(22, 22)
  f.tex = f:CreateTexture(nil, "OVERLAY"); f.tex:SetAllPoints(f)
  f:SetScript("OnEnter", function(s)
    if not (s.info and get("tips") and _G.GameTooltip) then return end
    GameTooltip:SetOwner(s, "ANCHOR_TOP"); GameTooltip:AddLine(s.info[2] or "NPC", 1, 1, 1); GameTooltip:AddLine("Azeroth Mentor NPC icon. Turn this tooltip off in Settings > Screen > Nameplates.", .7, .7, .7, true); GameTooltip:Show()
  end)
  f:SetScript("OnLeave", function() if _G.GameTooltip then GameTooltip:Hide() end end)
  return f
end
-- some plate styles draw a health bar and a level badge over friendly NPCs even with the game's names-only option on: fade those two (and put them back when the plate is reused)
local hidden = {}
local barCache = setmetatable({}, { __mode = "k" })   -- a plate frame is reused, so its bars are looked up once, not on every NPC that appears
local function bars(plate)
  local cached = barCache[plate]; if cached then return cached end
  local out, seen = {}, {}
  local function scan(fr, depth)
    if seen[fr] or depth > 3 then return end
    seen[fr] = true
    local okp, pairsT = pcall(function() local t = {}; for k, v in pairs(fr) do t[#t + 1] = { k, v } end return t end)
    if okp then
      for _, kv in ipairs(pairsT) do
        local k, v = kv[1], kv[2]
        if type(k) == "string" and (type(v) == "table" or type(v) == "userdata") and v ~= fr and v ~= plate then
          local lk = k:lower()
          local isBar = lk:find("health", 1, true) or lk:find("level", 1, true)
          local function has(n) local okh, r = pcall(function() return v[n] end); return okh and r or nil end   -- other plate addons hand out frames we may not touch (tainted): ask safely
          if isBar and has("SetAlpha") then out[#out + 1] = v
          elseif depth < 3 and (lk == "unitframe" or lk == "healthbarscontainer" or lk == "healthbarcontainer") and has("GetChildren") then scan(v, depth + 1) end
        end
      end
    end
    local okc, kids = pcall(function() return { fr:GetChildren() } end)
    if okc then for _, ch in ipairs(kids) do if depth < 3 then scan(ch, depth + 1) end end end
  end
  pcall(scan, plate, 0)
  barCache[plate] = out
  return out
end
local function hideBars(plate)
  if get("namesonly") == false or hidden[plate] then return end
  local list = {}
  for _, o in ipairs(bars(plate)) do local ok, a = pcall(o.GetAlpha, o); list[#list + 1] = { o, ok and tonumber(a) or 1 }; pcall(o.SetAlpha, o, 0) end
  hidden[plate] = list
end
local function release(plate)
  if ns.QuestMarks then ns.QuestMarks.Clear(plate) end
  local hl = hidden[plate]
  if hl then for _, e in ipairs(hl) do pcall(e[1].SetAlpha, e[1], e[2]) end hidden[plate] = nil end
  local set = byPlate[plate]
  if set then for _, f in ipairs(set) do f:Hide(); f:ClearAllPoints(); f:SetParent(UIParent); pool[#pool + 1] = f end byPlate[plate] = nil end
end
function I.Style(f, e, s)
  f:SetSize(s, s); f:SetAlpha(tonumber(get("alpha")) or 1); f.info = e
  f.tex:SetVertexColor(1, 1, 1); f.tex:SetTexCoord(0, 1, 0, 1)
  f.tex:SetBlendMode(e[1] == "guard" and "ADD" or "BLEND")      -- the guard shield is a square game icon: added to the scene its black background disappears and only the shield shows
  if e[1] == "class" then
    local tc = _G.CLASS_ICON_TCOORDS and _G.CLASS_ICON_TCOORDS[e[3]]
    f.tex:SetTexture("Interface\\TargetingFrame\\UI-CLASSES-CIRCLES")
    if type(tc) == "table" then f.tex:SetTexCoord(tc[1], tc[2], tc[3], tc[4]) end
  elseif e[1] == "boss" then f.tex:SetTexture("Interface\\TargetingFrame\\UI-TargetingFrame-Skull"); f.tex:SetTexCoord(0, 1, 0, 1)
  elseif e[1] == "escort" then f.tex:SetTexture(ART.escort); f.tex:SetTexCoord(.07, .93, .07, .93)
  elseif e[1] == "guard" then f.tex:SetTexture(ART.guard); f.tex:SetTexCoord(.07, .93, .07, .93); local t = FACTINT[e[3] or "Alliance"]; f.tex:SetVertexColor(math.min(1, t[1] * 1.25), math.min(1, t[2] * 1.25), math.min(1, t[3] * 1.25))
  elseif e[1] == "quartermaster" then f.tex:SetTexture(FACART[e[3] or "Alliance"]); f.tex:SetTexCoord(.07, .93, .07, .93)
  else f.tex:SetTexture(ART[e[1]] or ART.vendor) end
  if f.tex.SetDesaturated then f.tex:SetDesaturated(false) end
  if e[1] == "repair" then   -- the anvil's colour shows how worn your gear is
    local d = I.Durability()
    if d then if f.tex.SetDesaturated then f.tex:SetDesaturated(true) end
      if d <= .35 then f.tex:SetVertexColor(1, .25, .2) elseif d <= .65 then f.tex:SetVertexColor(1, .85, .2) else f.tex:SetVertexColor(.3, 1, .35) end end
  end
end
function I.Durability()
  local lo
  for slot = 1, 19 do
    local cur, mx = A.Safe(_G.GetInventoryItemDurability, slot)
    cur, mx = A.Num(cur), A.Num(mx)
    if cur and mx and mx > 0 then local p = cur / mx; if not lo or p < lo then lo = p end end
  end
  return lo
end
function I.Place(f, plate, i, n, s)
  local step = s + 2
  local dx = (i - (n + 1) / 2) * step
  local x, y = (tonumber(get("x")) or 0) + dx, (tonumber(get("y")) or 4)
  f:ClearAllPoints()
  local pos = get("pos")
  if pos == "below" then f:SetPoint("TOP", plate, "BOTTOM", x, -y)
  elseif pos == "left" then f:SetPoint("RIGHT", plate, "LEFT", x - 2, y - 4)
  elseif pos == "right" then f:SetPoint("LEFT", plate, "RIGHT", x + 2, y - 4)
  else
    local uf = plate.unitFrame; local nm = ns.PlateStyle and ns.PlateStyle.NameOf(plate) or type(uf) == "table" and uf.unitName or nil
    if nm and nm.GetTop and nm:IsShown() then f:SetPoint("BOTTOM", nm, "TOP", x, y + 2) else f:SetPoint("BOTTOM", plate, "TOP", x, y) end
  end
end
local function plateOf(unit) local p = _G.C_NamePlate and A.Safe(_G.C_NamePlate.GetNamePlateForUnit, unit); if type(p) == "table" or type(p) == "userdata" then return p end end
-- 5.0.245: boss icon on enemy plates. A boss is a world boss or a unit whose level shows as a skull (-1).
local function isBoss(unit)
  -- 5.0.320: in a fight inside a dungeon the game hides unit facts as secret values, and comparing one raised an error that left the plate without its skull: every test goes through A.Yes / A.Str / A.Num now
  if A.Yes(_G.UnitIsPlayer, unit) or not A.Yes(_G.UnitCanAttack, "player", unit) then return false end
  local cl = A.Str(A.Safe(_G.UnitClassification, unit))
  if cl == "worldboss" then return true end
  local lv = A.Num(A.Safe(_G.UnitLevel, unit))
  if lv == -1 then return true end
  for i = 1, 8 do if A.Yes(_G.UnitIsUnit, unit, "boss" .. i) then return true end end   -- the game's own boss units in a dungeon or raid
  -- 5.0.304: inside any dungeon, an elite whose npc id is a boss in the dungeon journal data is a boss, even when the dungeon bar has not picked its list
  local inInst = A.Yes(_G.IsInInstance)
  if (cl == "elite" or cl == "rareelite" or cl == "rare") and inInst then
    if not I.bossIds or not next(I.bossIds) then      -- 5.0.321: an empty list is never kept (it was built once before the data had loaded)
      local ids = {}
      if ns.Load and ns.Load("dj") then local D = ns.Data and rawget(ns.Data, "DJ"); if type(D) == "table" then for _, d in pairs(D) do for _, b in ipairs(type(d) == "table" and d.boss or {}) do local n = tonumber(b[2]); if n then ids[n] = true end end end end end
      I.bossIds = ids
    end
    local g = A.Str(A.Safe(_G.UnitGUID, unit)); local id = g and tonumber(g:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)"))
    if id and I.bossIds[id] then return true end
  end
  if ns.DungeonBar and ns.DungeonBar.IsBoss then local ok, r = pcall(ns.DungeonBar.IsBoss, unit); if ok and r == true then return true end end   -- a boss on the dungeon bar's list
  return false
end
local function placeBoss(f, plate)
  local pos, y = get("bossPos"), tonumber(get("y")) or 4
  f:ClearAllPoints()
  f:SetFrameStrata("HIGH"); f:SetFrameLevel(math.min(65000, (plate.GetFrameLevel and plate:GetFrameLevel() or 1) + 60))   -- 5.0.309: above another add-on's wide plate bar, which could cover the skull
  if pos == "right" then f:SetPoint("LEFT", plate, "RIGHT", 2, 0)
  elseif pos == "above" then f:SetPoint("BOTTOM", plate, "TOP", 0, y + 14)
  else f:SetPoint("RIGHT", plate, "LEFT", -2, 0) end
end
-- the settings preview: the same icons on a stand-in plate, placed by the same code
function I.Stage(plate, boss)
  plate.am5st = plate.am5st or {}; for _, f in ipairs(plate.am5st) do f:Hide() end
  local l = {}
  if boss then if get("boss") ~= false then l[1] = { "boss", "Boss" } end
  elseif get("on") ~= false then
    if get("repair") then l[#l + 1] = { "repair", "Repairs your gear" } end
    if get("trainer") then l[#l + 1] = { "class", "Class trainer", myClass() } end
    for _, k in ipairs({ "flight", "inn", "auction", "bank" }) do if get(k) ~= false and #l < 5 then l[#l + 1] = { k, k } end end
    if get("guard") ~= false and #l < 5 then l[#l + 1] = { "guard", "Guard", "Alliance" } end
    if not get("stack") then l = { l[1] } end
  end
  local s = boss and tonumber(get("bossSize")) or tonumber(get("size")) or 22
  for i, e in ipairs(l) do
    local f = plate.am5st[i] or newIcon(); plate.am5st[i] = f; f:SetParent(plate); f:EnableMouse(false); I.Style(f, e, s)
    if boss then placeBoss(f, plate) else I.Place(f, plate, i, #l, s) end
    f:SetFrameStrata(plate:GetFrameStrata() or "HIGH"); f:SetFrameLevel((tonumber(plate:GetFrameLevel()) or 1) + 3); f:Show()
  end
  return #l > 0 and not boss and (tonumber(get("pos") == "above" and s) or 0) + 4 or 0
end
function I.Apply(unit)
  local plate = plateOf(unit); if not plate then return end
  release(plate)
  if get("boss") ~= false and isBoss(unit) then
    local f = table.remove(pool) or newIcon()
    local sz = tonumber(get("bossSize")) or 26
    f:SetParent(plate); I.Style(f, { "boss", "Boss" }, sz); f:EnableMouse(false); placeBoss(f, plate); f:Show(); byPlate[plate] = { f }
    return
  end
  if get("npcplates") == true and not A.Yes(_G.UnitIsPlayer, unit) and not A.Yes(_G.UnitCanAttack, "player", unit) then hideBars(plate) end   -- every friendly NPC plate, icon or not
  local list = I.For(unit)
  if not list then if ns.QuestMarks then pcall(ns.QuestMarks.Mark, unit, plate, 0) end return end
  local set = {}; byPlate[plate] = set
  local s = tonumber(get("size")) or 22
  for i, e in ipairs(list) do
    local f = table.remove(pool) or newIcon()
    f:SetParent(plate); I.Style(f, e, s); f:EnableMouse(get("tips") == true); I.Place(f, plate, i, #list, s); f:Show(); set[#set + 1] = f
  end
  if ns.QuestMarks then pcall(ns.QuestMarks.Mark, unit, plate, I.RowHeight(plate)) end
end
function I.Refresh()
  for plate in pairs(byPlate) do release(plate) end
  for plate in pairs(hidden) do release(plate) end
  if get("on") == false then return end
  local list = _G.C_NamePlate and A.Safe(_G.C_NamePlate.GetNamePlates)
  if type(list) ~= "table" then return end
  for _, p in ipairs(list) do local unit = p.namePlateUnitToken or (p.UnitFrame and p.UnitFrame.unit); if type(unit) == "string" then ns.Try("npcicons apply", I.Apply, unit) end end
end
-- learn from what you open
local function learn(kind)
  local id = npcId(A.Safe(_G.UnitGUID, "npc")); if not id then return end
  local d = db(); local k = d[id] or {}; d[id] = k
  if kind == "merchant" then k.v = true; if A.Yes(_G.CanMerchantRepair) then k.r = true end
  elseif kind == "flight" then k.f = true
  elseif kind == "auction" then k.a = true
  elseif kind == "bank" then k.b = true
  elseif kind == "trainer" then
    if A.Yes(_G.IsTradeskillTrainer) then k.p = true
    else for _, line in ipairs(subtitle("npc")) do if line:lower():find("trainer", 1, true) then local tok = className(line); if tok then k.c = tok end end end end
  end
  seen[id] = nil; I.Refresh()
end
-- many plates arrive in one frame in a city: paint them from a queue, about 3 ms per frame
local q, head, tail, waiting = {}, 1, 0, false
local function drain()
  waiting = false
  local clock = _G.debugprofilestop or function() return 0 end
  local t0 = clock()
  while head <= tail do
    local u = q[head]; q[head] = nil; head = head + 1
    if u and A.Safe(_G.UnitExists, u) and get("on") ~= false then ns.Try("npcicons apply", I.Apply, u) end
    if head <= tail and clock() - t0 > 3 then waiting = true; ns.Sched.After(0, drain); return end
  end
  q, head, tail = {}, 1, 0
end
local WATCH = { MERCHANT_SHOW = "merchant", TRAINER_SHOW = "trainer", TAXIMAP_OPENED = "flight", AUCTION_HOUSE_SHOW = "auction", BANKFRAME_OPENED = "bank" }
local active = false
function I.Apply_()   -- turn listening on or off with the module switch
  local want = ns.Modules.IsOn("nameplates") and get("on") ~= false
  if want and not active then
    active = true
    ns.Ev.On("NAME_PLATE_UNIT_ADDED", "npcicons", function(_, unit) tail = tail + 1; q[tail] = unit; if not waiting then drain() end end)
    ns.Ev.On("NAME_PLATE_UNIT_REMOVED", "npcicons", function(_, unit) local p = plateOf(unit); if p then release(p) end end)
    for e, kind in pairs(WATCH) do ns.Ev.On(e, "npcicons", function() learn(kind) end) end
    ns.Ev.On("QUEST_LOG_UPDATE", "npcicons", function() ns.Ev.Coalesce("npcicons_quest", 2, function() local before = #(escorts or {}); I.ScanEscorts(); if #escorts > 0 or before > 0 then I.Refresh() end end) end)
    ns.Ev.On("UPDATE_INVENTORY_DURABILITY", "npcicons", function() if next(byPlate) then ns.Ev.Coalesce("npcicons_dur", 2, I.Refresh) end end)
    I.Refresh()
  elseif not want and active then
    active = false
    for _, e in ipairs({ "NAME_PLATE_UNIT_ADDED", "NAME_PLATE_UNIT_REMOVED", "UPDATE_INVENTORY_DURABILITY", "QUEST_LOG_UPDATE" }) do ns.Ev.Off(e, "npcicons") end
    for e in pairs(WATCH) do ns.Ev.Off(e, "npcicons") end
    for plate in pairs(byPlate) do release(plate) end for plate in pairs(hidden) do release(plate) end
  end
end
-- The icons hang on nameplates, and the game draws none over friendly NPCs unless its own option is on. This switch sets that option and remembers the old value.
local function plateCVar() return A.Safe(_G.GetCVar, "nameplateShowFriendlyNPCs") end
function I.SetPlates(on)
  if A.Yes(_G.InCombatLockdown) then ns.Say("Change this after the fight, please."); return false end
  AzerothMentor5DB.m = AzerothMentor5DB.m or {}
  local d = AzerothMentor5DB.m.npcPlates or {}; AzerothMentor5DB.m.npcPlates = d
  if on then
    if d.before == nil then d.before = plateCVar() or "0" end
    pcall(_G.SetCVar, "nameplateShowFriendlyNPCs", "1")
    if get("namesonly") ~= false then
      if d.beforeNames == nil then d.beforeNames = A.Safe(_G.GetCVar, "nameplateShowOnlyNames") or "0" end
      pcall(_G.SetCVar, "nameplateShowOnlyNames", "1")
    end
  else
    if d.beforeNames ~= nil then pcall(_G.SetCVar, "nameplateShowOnlyNames", d.beforeNames) end
    d.beforeNames = nil
    if d.before ~= nil then pcall(_G.SetCVar, "nameplateShowFriendlyNPCs", d.before) end
    d.before = nil
  end
  return true
end
function I.OnLogin()
  S.OnChange("nameplates", "npcicons", function(key, v)
    if key == "npcplates" then I.SetPlates(v == true)
    elseif key == "namesonly" and get("npcplates") == true then I.SetPlates(false); I.SetPlates(true) end
    I.Apply_(); if active then I.Refresh() end
  end)
  I.Apply_()
  if ns.NameMarks then ns.NameMarks.OnLogin() end
  if ns.DropMarks then ns.DropMarks.OnLogin() end
  if ns.PlateStyle then ns.PlateStyle.OnLogin() end
  if get("npcplates") == true and tostring(plateCVar()) ~= "1" then I.SetPlates(true) end   -- the game forgot it (or another addon changed it)
end
-- height the icon row takes above a plate (0 when none is drawn there), so other marks can sit above it
function I.RowHeight(plate) local set = byPlate[plate]; if set and #set > 0 then return (tonumber(get("size")) or 18) + 4 end return 0 end
function I.Count() local n = 0 for _ in pairs(byPlate) do n = n + 1 end return n end
-- what Mentor sees on every plate right now (opens in the copy window): why an icon is or is not there
function I.Probe()
  local out = { ("friendly NPC nameplates option: %s"):format(tostring(plateCVar())), ("npc icons: %s, switch on %s, module on %s, plates with icons %d"):format(active and "listening" or "NOT listening", tostring(get("on")), tostring(ns.Modules.IsOn("nameplates")), I.Count()) }
  local list = _G.C_NamePlate and A.Safe(_G.C_NamePlate.GetNamePlates)
  if type(list) ~= "table" then out[#out + 1] = "no nameplate list from the game"; return table.concat(out, "\n") end
  out[#out + 1] = ("plates: %d"):format(#list)
  if list[1] then
    local keys = {}
    for _, o in ipairs(bars(list[1])) do keys[#keys + 1] = tostring(A.Safe(o.GetObjectType, o)) .. ":" .. tostring(A.Safe(o.GetName, o) or "") end
    local top = {}
    pcall(function() for k, v in pairs(list[1]) do if type(k) == "string" then top[#top + 1] = k end end end)
    out[#out + 1] = "first plate keys: " .. table.concat(top, ", ")
    out[#out + 1] = "health/level parts found on it: " .. (#keys > 0 and table.concat(keys, ", ") or "none")
  end
  for n, p in ipairs(list) do
    if n > 12 then break end
    local unit = p.namePlateUnitToken or (p.UnitFrame and p.UnitFrame.unit) or "?"
    local nm = A.Safe(_G.UnitName, unit)
    local g = A.Safe(_G.UnitGUID, unit)
    local id = npcId(g)
    local sub = subtitle(unit)
    local k = id and kindOf(unit, id)
    local ks = {}; if k then for f, v in pairs(k) do if v then ks[#ks + 1] = f end end end
    local icons = I.For(unit)
    local set = byPlate[p]
    local shown = set and set[1] and set[1]:IsShown() and "yes" or "no"
    out[#out + 1] = ("%s | %s | player %s | attackable %s | guid %s | npc id %s | subtitle [%s] | kinds [%s] | icons %d | frame shown %s"):format(tostring(unit), tostring(nm), tostring(A.Safe(_G.UnitIsPlayer, unit)), tostring(A.Safe(_G.UnitCanAttack, "player", unit)),
      type(g) == "string" and (A.IsSecret(g) and "secret" or g:sub(1, 12)) or tostring(g), tostring(id), table.concat(sub, " / "), table.concat(ks, ","), icons and #icons or 0, shown)
  end
  return table.concat(out, "\n")
end
local function statusBase()
  local n = 0; for _ in pairs(db()) do n = n + 1 end
  local cv = tostring(plateCVar())
  if I.Older() then return "npc icons: paused, because the 4.6 Azeroth Mentor addon is loaded and draws the same icons (turn its NPC icons off, or disable that addon, to use these)" end
  return ("npc icons: %s, plates with icons now %d, npcs learned %d, game option 'friendly NPC nameplates' = %s%s"):format(active and "listening" or "off", I.Count(), n, cv, cv ~= "1" and " (OFF: the game draws no plates over friendly NPCs, so there is nothing to put icons on; switch on 'Also turn on friendly NPC nameplates')" or "")
end
function I.Status()
  local out = statusBase()
  local u = "target"
  if A.Safe(_G.UnitExists, u) then
    local tk = {}; for i = 1, 8 do if A.Yes(_G.UnitIsUnit, u, "boss" .. i) then tk[#tk + 1] = "boss" .. i end end
    local db_ = ns.DungeonBar and ns.DungeonBar.IsBoss and select(2, pcall(ns.DungeonBar.IsBoss, u))
    out = out .. ("\nboss skull (target): setting %s | enemy %s | classification %s | level %s | boss units %s | on dungeon bar list %s | decision %s | plate icons now %d"):format(
      tostring(get("boss") ~= false), tostring(A.Safe(_G.UnitCanAttack, "player", u)), tostring(A.Safe(_G.UnitClassification, u)), tostring(A.Safe(_G.UnitLevel, u)),
      #tk > 0 and table.concat(tk, ",") or "none", tostring(db_), tostring(isBoss(u)), I.Count())
    do   -- 5.0.321: the facts the in-dungeon boss lookup needs, and whether the game lets us read them
      local g = A.Safe(_G.UnitGUID, u); local gs = A.Str(g); local id = gs and tonumber(gs:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)"))
      local nmv = A.Safe(_G.UnitName, u)
      local nb = 0; if I.bossIds then for _ in pairs(I.bossIds) do nb = nb + 1 end end
      local dd = ns.Data and rawget(ns.Data, "DJ")
      out = out .. ("\nboss lookup: in instance %s | guid readable %s | npc id %s | name readable %s | boss ids loaded %d | journal loaded %s | id in list %s | classification read %s"):format(
        tostring(A.Yes(_G.IsInInstance)), tostring(gs ~= nil), tostring(id), tostring(A.Str(nmv) ~= nil), nb, tostring(type(dd) == "table"), tostring(id and I.bossIds and I.bossIds[id] or false), tostring(A.Str(A.Safe(_G.UnitClassification, u))))
    end
  else out = out .. "\nboss skull: target the boss, then run this check again." end
  return out
end
function I.Preview()
  if ns.SettingsUI and ns.SettingsUI.PlanWindow and not (ns.Preview and ns.Preview.capture) then ns.SettingsUI.PlanWindow("nameplates", "Nameplates"); return end      -- 5.0.848: the settings window carries its own live preview
  if ns.NameMarks and S.Get("nameplates", "m_on") == true then ns.NameMarks.Preview(true); ns.Sched.After(8, function() ns.NameMarks.Preview(false) end) end   -- the name mark sample, on screen for a few seconds
  ns.Preview.Show("nameplates", "NPC icons preview", function(p)
    local s = tonumber(get("size")) or 22
    p:Box(0, 0, 220, 96 + 2 * s, .09, .09, .12, .96)
    p:Text(8, 6, "Icons over a friendly NPC's plate:", .7, .7, .8, 210)
    local x = 8
    local NAMES = { repair = "Repairs gear", vendor = "Vendor", flight = "Flight master", guard = "City guard: ask for directions", inn = "Innkeeper" }
    local note = "Azeroth Mentor NPC icon. Turn this tooltip off in Settings > Screen > Nameplates."
    for _, key in ipairs({ "repair", "vendor", "flight", "guard", "inn" }) do p:Icon(x, 26, s, ART[key]); if p.Hover then p:Hover(x, 26, s, s, { { NAMES[key], 1, 1, 1 }, { note, .7, .7, .7 } }) end x = x + s + 4 end
    p:Text(8, 30 + s, "Brimstone the Innkeeper", 1, 1, 1, 210)
    if get("boss") ~= false then local bs = tonumber(get("bossSize")) or 26; p:Icon(176, 26 + s, bs, "Interface\\TargetingFrame\\UI-TargetingFrame-Skull"); if p.Hover then p:Hover(176, 26 + s, bs, bs, { { "Boss", 1, .3, .3 }, { "A dungeon boss. Azeroth Mentor boss icon.", .7, .7, .7 } }) end end
    if ns.DropMarks then p:Text(8, 56 + s, "Drop icons over a creature's plate:", .7, .7, .8, 210); ns.DropMarks.Sample(p, 8, 72 + s) end
    if ns.QuestMarks then ns.QuestMarks.Sample(p, 170, 28) end
  end)
end
-- the game's own colours for these groups (its chat colours for party and guild, its friends-list colours), so the marks look like everything else in the game until you pick your own
local function gameCol(chat, r, g, b) local t = _G.ChatTypeInfo and _G.ChatTypeInfo[chat]; if type(t) == "table" and tonumber(t.r) then return { t.r, t.g, t.b } end return { r, g, b } end
local function gameRGB(name, r, g, b) local t = _G[name]; if type(t) == "table" and tonumber(t.r) then return { t.r, t.g, t.b } end return { r, g, b } end   -- the game's own friends-list colours when it exposes them
S.Define("nameplates", {
  { key = "m_col_party", default = gameCol("PARTY", .667, .667, 1), kind = "color", label = "Party colour", tip = "Colour: party and raid. Starts as the game's own party colour.", tab = "Name marks", preview = true },
  { key = "m_col_friends", default = gameRGB("FRIENDS_WOW_NAME_COLOR", 1, .82, 0), kind = "color", label = "Colour: friends", tip = "Starts as the game's own friends-list colour.", tab = "Name marks", preview = true },
  { key = "m_col_bnet", default = gameRGB("FRIENDS_BNET_NAME_COLOR", .51, .773, 1), kind = "color", label = "Friend colour", tip = "Colour: Battle.net friends. Starts as the game's own Battle.net friend colour.", tab = "Name marks", preview = true },
  { key = "m_col_guild", default = gameCol("GUILD", .251, 1, .251), kind = "color", label = "Colour: guild", tip = "Starts as the game's own guild chat colour.", tab = "Name marks", preview = true },
  { key = "m_on", default = false, kind = "check", label = "Name marks on", tip = "Draws a name, tag and colour over the nameplates of people you care about. Mentor draws its own small frame above each plate and never changes the plate itself, so it works next to Plater, Platynator and the game's plates. Off until you turn it on.", tab = "Name marks", preview = true },
  { key = "m_party", default = true, kind = "check", label = "Party and raid", tip = "Mark the people in your group.", tab = "Name marks", preview = true },
  { key = "m_friends", default = true, kind = "check", label = "Friends", tip = "Mark players on your friends list.", tab = "Name marks", preview = true },
  { key = "m_bnet", default = true, kind = "check", label = "Battle.net friends", tip = "Mark Battle.net friends who are playing on this realm.", tab = "Name marks", preview = true },
  { key = "m_guild", default = false, kind = "check", label = "Guild", tip = "Mark your guild mates.", tab = "Name marks", preview = true },
  { key = "m_showName", default = true, kind = "check", label = "Show the name", tip = "Their name in the mark.", tab = "Name marks", preview = true },
  { key = "m_showTag", default = false, kind = "check", label = "Group word", tip = "Show the group word (PARTY, FRIEND, GUILD). A small word under or beside the name.", tab = "Name marks", preview = true },
  { key = "m_classColorName", default = false, kind = "check", label = "Class colour", tip = "Colour the name by class. Off: the name takes the group's colour.", tab = "Name marks", preview = true },
  { key = "m_hideOwn", default = true, kind = "check", label = "Hide own name", tip = "Hide the plate's own name. When Mentor's mark sits on the name, the plate's own name text is hidden so they do not overlap.", tab = "Name marks", preview = true },
  { key = "m_size", default = 18, kind = "slider", min = 10, max = 32, step = 1, label = "Size", tip = "Text size of the mark.", tab = "Name marks", preview = true },
  { key = "m_pos", default = "above", kind = "choice", label = "Place", tip = "Where the mark sits: above the plate, on the plate's own name, below, or in the middle.", choices = { { "above", "Above", "Interface\\Buttons\\Arrow-Up-Up" }, { "name", "On the name" }, { "below", "Below", "Interface\\Buttons\\Arrow-Down-Up" }, { "center", "Middle" } }, tab = "Name marks", preview = true },
  { key = "m_icon", default = "none", kind = "choice", label = "Icon", tip = "A small picture beside the name.", choices = { { "none", "None" }, { "class", "Class" }, { "star", "Star" }, { "circle", "Circle" }, { "diamond", "Diamond" }, { "triangle", "Triangle" }, { "moon", "Moon" }, { "square", "Square" }, { "cross", "Cross" }, { "skull", "Skull" } }, tab = "Name marks", preview = true },
  { key = "m_border", default = "none", kind = "choice", label = "Border", tip = "A frame round the mark.", choices = { { "none", "None" }, { "thin", "Thin" }, { "thick", "Thick" } }, tab = "Name marks", preview = true },
  { key = "m_shape", default = "line", kind = "choice", label = "Border shape", tip = "The shape of the frame (needs a border).", choices = { { "line", "Square" }, { "double", "Double" }, { "corners", "Corners" }, { "brackets", "Brackets" }, { "glow", "Glow" } }, tab = "Name marks", preview = true },
  { key = "m_box", default = "none", kind = "choice", label = "Background", tip = "A box behind the mark so it can be read on a busy scene.", choices = { { "none", "None" }, { "solid", "Dark" }, { "tint", "Group colour" } }, tab = "Name marks", preview = true },
  { key = "m_bar", default = true, kind = "check", label = "Colour bar", tip = "A thin bar in the group's colour under the mark.", tab = "Name marks", preview = true },
  { key = "m_pulse", default = "none", kind = "choice", label = "Pulse", tip = "Makes the frame or the whole mark pulse.", choices = { { "none", "None" }, { "frame", "Frame" }, { "all", "Whole mark" } }, tab = "Name marks", preview = true },
  { key = "on", default = true, kind = "check", label = "NPC icons", tip = "A small picture over friendly NPCs that matter: repair, trainers, vendors, flight masters and more. Mentor learns what an NPC is the first time it sees it.", tab = "NPC icons" },
  { key = "repair", default = true, kind = "check", label = "Repair", tip = "Repair vendors (anvil). The anvil is green when your gear is fine, yellow when worn, red when damaged.", tab = "NPC icons" },
  { key = "trainer", default = true, kind = "check", label = "Class trainers", tip = "The class icon over a class trainer.", tab = "NPC icons" },
  { key = "onlyMine", default = false, kind = "check", label = "My trainers", tip = "Only my class's trainers. Hide other classes' trainers.", tab = "NPC icons" },
  { key = "prof", default = true, kind = "check", label = "Profession trainers", tip = "A profession icon over profession trainers.", tab = "NPC icons" },
  { key = "vendor", default = true, kind = "check", label = "Vendors (coin bag)", tip = "A general goods vendor that does not repair.", tab = "NPC icons" },
  { key = "flight", default = true, kind = "check", label = "Flight masters", tip = "Flight masters and bat, wyvern and gryphon handlers.", tab = "NPC icons" },
  { key = "auction", default = true, kind = "check", label = "Auctioneers", tip = "The auction house.", tab = "NPC icons" },
  { key = "bank", default = true, kind = "check", label = "Bankers", tip = "The bank.", tab = "NPC icons" },
  { key = "inn", default = true, kind = "check", label = "Innkeepers", tip = "Where you can set your hearthstone.", tab = "NPC icons" },
  { key = "stable", default = true, kind = "check", label = "Stable masters", tip = "Pet stables.", tab = "NPC icons" },
  { key = "escort", default = true, kind = "check", label = "Escort quest NPCs", tip = "A tracking icon over the NPC you have to escort, found from an \"Escort ...\" objective in your quest log.", tab = "NPC icons" },
  { key = "guard", default = true, kind = "check", label = "Guards", tip = "City guards (directions). A shield over the city guards you can ask for directions to the bank, auction house and trainers. Blue for Alliance, red for Horde.", tab = "NPC icons" },
  { key = "transmog", default = true, kind = "check", label = "Transmogrifiers", tip = "Over the transmogrifier, the NPC who changes how your gear looks.", tab = "NPC icons" },
  { key = "quartermaster", default = true, kind = "check", label = "PvP quartermasters", tip = "Battleground and honor gear sellers.", tab = "NPC icons" },
  { key = "boss", default = true, kind = "check", label = "Boss skull", tip = "A skull beside the plate of a boss (world boss or a skull-level enemy).", tab = "NPC icons" },
  { key = "bossPos", default = "left", kind = "choice", label = "Boss place", tip = "Where the boss skull sits. Left and right keep clear of the debuff icons above the plate.", choices = { { "left", "Left", "Interface\\Buttons\\UI-SpellbookIcon-PrevPage-Up" }, { "right", "Right", "Interface\\Buttons\\UI-SpellbookIcon-NextPage-Up" }, { "above", "Above", "Interface\\Buttons\\Arrow-Up-Up" } }, tab = "NPC icons" },
  { key = "bossSize", default = 26, kind = "slider", min = 14, max = 48, step = 1, label = "Boss size", tip = "How big the skull is.", tab = "NPC icons" },
  { key = "npcplates", default = false, kind = "check", label = "NPC plates", tip = "Also turn on friendly NPC nameplates. The icons hang on nameplates, and the game draws none over friendly NPCs unless its own option is on. This switches that game option on for you. Switching it off puts it back the way it was before Mentor changed it.", tab = "NPC icons" },
  { key = "namesonly", default = true, kind = "check", label = "Names only", tip = "Names only on friendly plates (no health bar). Friendly plates show just the name and the icon, with no health bar or level badge. Uses the game's own names-only option and puts it back when you switch this off.", tab = "NPC icons" },
  { key = "stack", default = true, kind = "check", label = "All icons", tip = "Show every icon an NPC has. Off: only the first icon.", tab = "Look" },
  { key = "tips", default = false, kind = "check", label = "Hover text on icons", tip = "Hover an icon to read what it is. Off by default because the icon then catches the mouse and blocks a click on the NPC under it.", tab = "Look" },
  { key = "size", default = 22, kind = "slider", min = 12, max = 40, step = 1, label = "Icon size", tip = "How big each icon is.", tab = "Look" },
  { key = "alpha", default = 1, kind = "slider", min = .3, max = 1, step = .1, label = "See-through", tip = "1 is solid, lower is fainter.", tab = "Look" },
  { key = "pos", default = "above", kind = "choice", label = "Place", tip = "Where the icons sit on the plate.", choices = { { "above", "Above", "Interface\\Buttons\\Arrow-Up-Up" }, { "below", "Below", "Interface\\Buttons\\Arrow-Down-Up" }, { "left", "Left", "Interface\\Buttons\\UI-SpellbookIcon-PrevPage-Up" }, { "right", "Right", "Interface\\Buttons\\UI-SpellbookIcon-NextPage-Up" } }, tab = "Look" },
  { key = "x", default = 0, kind = "slider", min = -60, max = 60, step = 1, label = "Move sideways", tip = "Nudge the icons left or right.", tab = "Look" },
  { key = "y", default = 4, kind = "slider", min = -30, max = 60, step = 1, label = "Move up or down", tip = "Nudge the icons up or down.", tab = "Look" },
})
ns.Mark("World/NpcIcons")

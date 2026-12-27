-- Beacon (5.0.687 as Sparkle, our own look and name since 5.0.698): soft rings open on herbs, ore, chests and other things you can use as you walk up to them, each kind in its own colour; red when your skill is too low.
-- Addons cannot see the world, so this uses the one thing the game does tell: what your Interact key would pick right now. For that the game's Interact key setting has to be on while you
-- travel. Mentor writes down how you had it, turns it off the moment a fight starts, and puts your own settings back when you switch it off. One thing at a time: the one in front of you.
-- On from the start since 5.0.715. Nothing runs between two things: the game says when the thing in front of you changes, and the rings are the game's own animation.
local ns = AzerothMentor5NS
local K = {}
ns.Sparkle = K
local S, A = ns.Settings, ns.Api
local function get(k) return S.Get("sparkle", k) end
local function db() AzerothMentor5DB.m = AzerothMentor5DB.m or {}; local d = AzerothMentor5DB.m.sparkle or {}; AzerothMentor5DB.m.sparkle = d; return d end
local SKILL = { ["Peacebloom"] = 1, ["Silverleaf"] = 1, ["Earthroot"] = 15, ["Mageroyal"] = 50, ["Briarthorn"] = 70, ["Swiftthistle"] = 50, ["Stranglekelp"] = 85, ["Bruiseweed"] = 100, ["Wild Steelbloom"] = 115, ["Grave Moss"] = 120, ["Kingsblood"] = 125, ["Liferoot"] = 150,
  ["Fadeleaf"] = 160, ["Goldthorn"] = 170, ["Khadgar's Whisker"] = 185, ["Wintersbite"] = 195, ["Firebloom"] = 205, ["Purple Lotus"] = 210, ["Arthas' Tears"] = 220, ["Sungrass"] = 230, ["Blindweed"] = 235, ["Ghost Mushroom"] = 245, ["Gromsblood"] = 250, ["Golden Sansam"] = 260,
  ["Dreamfoil"] = 270, ["Mountain Silversage"] = 280, ["Plaguebloom"] = 285, ["Icecap"] = 290, ["Black Lotus"] = 300 }
local ORE = { { "Rich Thorium", 275 }, { "Thorium", 245 }, { "Dark Iron", 230 }, { "Truesilver", 230 }, { "Mithril", 175 }, { "Gold", 155 }, { "Indurium", 150 }, { "Iron", 125 }, { "Silver", 75 }, { "Bloodstone", 75 }, { "Incendicite", 65 }, { "Tin", 65 }, { "Copper", 1 } }
-- a name -> kind, the skill it needs
function K.Kind(n)
  if type(n) ~= "string" or n == "" then return "other" end
  if SKILL[n] then return "herb", SKILL[n] end
  if n:find(" Vein$") or n:find(" Deposit$") then for _, e in ipairs(ORE) do if n:find(e[1], 1, true) then return "ore", e[2] end end return "ore" end
  if n:find("Chest") or n:find("Footlocker") or n:find("Coffer") or n:find("Strongbox") or n:find("Lockbox") or n:find("Crate$") or n:find("Cache") then return "chest" end
  return "other"
end
-- your level in a gathering profession; nil + true = you do not have it, nil + false = the game has not said yet
local function mySkill(prof)
  local s = ns.Party and ns.Party.MyProfs and A.Safe(ns.Party.MyProfs); s = type(s) == "string" and s or ""
  local v = tonumber(s:match(prof .. ":(%d+)")); if v then return v end
  if _G.GetProfessions and _G.GetProfessionInfo then      -- 5.0.718: a closed group in the skill window hides its lines from the list above; this one always answers
    local t = { pcall(_G.GetProfessions) }; local any = false
    for k = 2, 7 do local nm, _, rank; if type(t[k]) == "number" then nm, _, rank = A.Safe(_G.GetProfessionInfo, t[k]) end; if type(nm) == "string" then any = true; if nm == prof then return tonumber(rank) or 0 end end end
    if any then return nil, true end
  end
  return nil, s ~= ""
end
function K.Other()
  if not get("defer") then return nil end
  local on = (_G.C_AddOns and _G.C_AddOns.IsAddOnLoaded) or _G.IsAddOnLoaded
  for _, n in ipairs({ "NodeSight", "NodeSightSparkles", "ForeverLootSparkles", "ForeverLootSparkles_Coloring" }) do if on and A.Safe(on, n) == true then return n end end
  return nil
end

-- ---------- the game's settings ----------
local CV = { SoftTargetInteract = "3", SoftTargetInteractArc = "2", SoftTargetInteractRange = "30", SoftTargetIconGameObject = "1" }
local function getcv(k) local f = (_G.C_CVar and _G.C_CVar.GetCVar) or _G.GetCVar; local v = f and A.Safe(f, k); return v ~= nil and tostring(v) or nil end
local function setcv(k, v) local f = (_G.C_CVar and _G.C_CVar.SetCVar) or _G.SetCVar; if f then pcall(f, k, v) end end
local function cvOn()
  local d = db(); if A.InCombat() then return end
  if not d.saved then d.saved = {}; for k in pairs(CV) do d.saved[k] = getcv(k) end end
  for k, v in pairs(CV) do if getcv(k) ~= v then setcv(k, v) end end
end
local function cvOff(keep)
  local d = db(); if not d.saved then return end
  for k in pairs(CV) do if d.saved[k] then setcv(k, d.saved[k]) end end
  if not keep then d.saved = nil end
end

-- ---------- the rings ----------
local f
local RING = "Interface\\AddOns\\AzerothMentor5_Helpers\\fish_ring.tga"
local COL = { herb = "colHerb", ore = "colOre", chest = "colChest", other = "colOther" }
local function build()
  f = CreateFrame("Frame", nil, _G.UIParent); f:SetSize(40, 40); f:SetFrameStrata("HIGH"); f:EnableMouse(false); f:Hide(); f.s = {}
  for i = 1, 3 do      -- rings that open up one after the other and fade, like a drop in water
    local t = f:CreateTexture(nil, "OVERLAY"); t:SetTexture(RING); t:SetBlendMode("ADD"); t:SetPoint("CENTER"); t:SetAlpha(0); f.s[i] = t
    if t.CreateAnimationGroup then
      local g = t:CreateAnimationGroup(); g:SetLooping("REPEAT"); t.g = g; local wait = (i - 1) * .55
      pcall(function()
        local sc = g:CreateAnimation("Scale"); if sc.SetScaleFrom then sc:SetScaleFrom(.35, .35); sc:SetScaleTo(1.25, 1.25) else sc:SetScale(1.8, 1.8) end sc:SetDuration(1.5); sc:SetStartDelay(wait); sc:SetOrder(1); sc:SetSmoothing("OUT")
        local up = g:CreateAnimation("Alpha"); up:SetFromAlpha(0); up:SetToAlpha(.9); up:SetDuration(.25); up:SetStartDelay(wait); up:SetOrder(1)
        local dn = g:CreateAnimation("Alpha"); dn:SetFromAlpha(.9); dn:SetToAlpha(0); dn:SetDuration(1.25); dn:SetStartDelay(wait + .25); dn:SetOrder(1)
        local wt = g:CreateAnimation("Alpha"); wt:SetFromAlpha(0); wt:SetToAlpha(0); wt:SetDuration(math.max(.05, 1.2 - wait)); wt:SetOrder(2)
      end)
    end
  end
end
local function look(kind, low, lc)
  local c = get(COL[kind] or "colOther") or { 1, .85, .4 }; if low then c = get("colLow") or { 1, .2, .15 } elseif lc and get("match") == true then c = lc end
  local size = (tonumber(get("size")) or 26) * 1.7; local n = tonumber(get("rings")) or 2
  for i, t in ipairs(f.s) do t:SetVertexColor(c[1], c[2], c[3]); t:SetSize(size, size); t:SetShown(i <= n); if t.g then if i <= n then t.g:Play() else t.g:Stop() end end end
end
-- 5.0.720: how likely a skill point is, in the game's own colours: red too low, orange always, yellow often, green seldom, grey never
local SKILLCOL = { { "orange", 1, .50, .25 }, { "yellow", 1, 1, .10 }, { "green", .25, .85, .25 }, { "grey", .62, .62, .62 } }
function K.Level(need, have)
  if not (need and have) then return nil end
  if have < need then local c = get("colLow") or { 1, .2, .15 }; return "red", c end
  local over = have - need; local e = SKILLCOL[over < 25 and 1 or over < 50 and 2 or over < 100 and 3 or 4]
  return e[1], { e[2], e[3], e[4] }
end
local hid
-- the name the game (or a nameplate addon) writes over the thing: in the skill colour while it is marked, its own colour again afterwards
local red = {}
local hooked, busy, found = {}, false, 0      -- 5.0.739: a nameplate addon writes its own colour again after us; while a name is marked ours goes back on
local function unred() for fs, c in pairs(red) do red[fs] = nil; if c.raw then pcall(fs.SetText, fs, c.raw) end pcall(fs.SetTextColor, fs, c[1], c[2], c[3], c[4]) end found = 0 end
local function mark(r, t, c)
  if not red[r] then red[r] = { r:GetTextColor() } end
  local o = red[r]; o.c = c; found = found + 1; busy = true
  if t:find("|c", 1, true) then o.raw = t; pcall(r.SetText, r, (t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))) end      -- a colour written into the text beats ours
  pcall(r.SetTextColor, r, c[1], c[2], c[3]); busy = false
  if not hooked[r] and _G.hooksecurefunc then
    hooked[r] = true
    pcall(_G.hooksecurefunc, r, "SetTextColor", function(fs) local m = red[fs]; if m and not busy then busy = true; pcall(fs.SetTextColor, fs, m.c[1], m.c[2], m.c[3]); busy = false end end)
  end
end
local function paintName(p, n, depth, c)
  if type(p) ~= "table" or depth > 4 or (p.IsForbidden and A.Yes(p.IsForbidden, p)) then return end
  if p.GetRegions then for _, r in ipairs({ p:GetRegions() }) do
    if type(r) == "table" and r.GetObjectType and A.Safe(r.GetObjectType, r) == "FontString" then
      local t = A.Safe(r.GetText, r)
      if type(t) == "string" and not A.IsSecret(t) and t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "") == n then
        mark(r, t, c)
      end
    end
  end end
  if p.GetChildren then for _, k in ipairs({ p:GetChildren() }) do if k ~= f then paintName(k, n, depth + 1, c) end end end
end
-- the plate itself, and what a nameplate addon hangs beside it (Plater keeps its frame and its names outside the plate and only points to them)
local function paintAll(p, n, c)
  paintName(p, n, 1, c)
  for _, k in ipairs({ "unitFrame", "UnitFrame", "unitFramePlater", "PlateFrame", "ActorNameSpecial", "CurrentUnitNameString" }) do
    local x = p[k]
    if type(x) == "table" and x.GetObjectType then
      if A.Safe(x.GetObjectType, x) == "FontString" then local t = A.Safe(x.GetText, x); if type(t) == "string" and not A.IsSecret(t) and t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "") == n then mark(x, t, c) end
      else paintName(x, n, 1, c); for _, k2 in ipairs({ "unitName", "actorName", "name", "Name" }) do local y = x[k2] or (type(x.healthBar) == "table" and x.healthBar[k2]); if type(y) == "table" and y.GetText then local t = A.Safe(y.GetText, y); if type(t) == "string" and not A.IsSecret(t) and t == n then mark(y, t, c) end end end end
    end
  end
end
local function off() unred(); if f then f:Hide(); if f.need then f.need:Hide() end for _, t in ipairs(f.s) do if t.g then t.g:Stop() end end end if hid then pcall(hid.SetAlpha, hid, 1); hid = nil end end
K.last = "nothing yet"
K.seen, K.events = {}, 0      -- the last few things and what the game said about them, for the Beacon check
local function str(v) return type(v) == "string" and not A.IsSecret(v) and v ~= "" and v or nil end
local function plate() local ok, p = pcall(function() return _G.C_NamePlate.GetNamePlateForUnit("softinteract") end); return ok and type(p) == "table" and p or nil end
-- the name written on the plate, for when the game does not give the name itself
local function plateName(p, depth)
  if type(p) ~= "table" or depth > 4 or (p.IsForbidden and A.Yes(p.IsForbidden, p)) then return nil end
  if p.GetRegions then for _, x in ipairs({ p:GetRegions() }) do if type(x) == "table" and x.GetObjectType and A.Safe(x.GetObjectType, x) == "FontString" then local t = str(A.Safe(x.GetText, x)); if t then t = t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""); if #t > 2 then return t end end end end end
  if p.GetChildren then for _, k in ipairs({ p:GetChildren() }) do if k ~= f then local t = plateName(k, depth + 1); if t then return t end end end end
end
local try, tryId = 0, 0
local function again() if try < 4 then try = try + 1; local id = tryId; ns.Sched.After(try == 1 and .05 or .2, function() if id == tryId and K.running then K.Paint() end end) end end      -- the plate can come a moment after the event
local function note(t) K.last = t; if K.seen[1] ~= t then table.insert(K.seen, 1, t); K.seen[7] = nil end end
function K.Changed() K.events = K.events + 1; try, tryId = 0, tryId + 1; K.Paint() end
function K.Paint()
  if not f then build() end; off()
  if not K.running or A.InCombat() then return end
  -- 5.0.719: on this client UnitExists says no for a herb, a vein or a chest, so nothing was ever marked. UnitIsGameObject is the one that knows; the id and the plate are asked too.
  local g = str(A.Safe(_G.UnitGUID, "softinteract")); local thing = A.Yes(_G.UnitIsGameObject, "softinteract") or (g and g:find("^GameObject") ~= nil) or false
  if not thing then
    if g or A.Yes(_G.UnitExists, "softinteract") then return end      -- people and creatures are not things
    if not plate() then return end
  end
  local p = plate(); local n = str(A.Safe(_G.UnitName, "softinteract")) or (p and plateName(p, 1))
  if n == "Fishing Bobber" then return end      -- the fishing ring marks that one
  local kind, need = K.Kind(n); if get(kind) == false then return end
  local prof = kind == "herb" and "Herbalism" or kind == "ore" and "Mining" or nil; local have, none; if prof then have, none = mySkill(prof) end
  if prof and get("mine") ~= false and not have and none then note(tostring(n) .. ": no " .. prof); return end
  if not p then note(tostring(n) .. ": the game gave no place for it"); again(); return end
  if not n then note("a thing without a name"); again() end
  local low = need and have and have < need; f:ClearAllPoints(); f:SetPoint("CENTER", p, "CENTER", 0, tonumber(get("height")) or 0)
  local lname, lc = K.Level(need, have)
  look(kind, low, lc); f:Show()
  if low and get("names") ~= false then
    if not f.need then f.need = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall"); f.need:SetPoint("TOP", f, "CENTER", 0, -14); pcall(f.need.SetShadowOffset, f.need, 1, -1) end
    local c = get("colLow") or { 1, .2, .15 }; f.need:SetText(("Needs %d, you have %d"):format(need, have)); f.need:SetTextColor(c[1], c[2], c[3]); f.need:Show()
  end
  if lc and n and get("names") ~= false then
    paintAll(p, n, lc); local id = tryId; for _, w in ipairs({ .15, .5 }) do ns.Sched.After(w, function() if id == tryId and f:IsShown() then paintAll(p, n, lc) end end) end      -- once more: the plate may get its own colour a moment later
  end
  note(("%s (%s%s)"):format(tostring(n), kind, lname and (", needs %d, you have %d, %s"):format(need, have, lname) or ""))
  if get("icon") == false then local sf = p.UnitFrame and p.UnitFrame.SoftTargetFrame; if sf and sf.SetAlpha then sf:SetAlpha(0); hid = sf end end
end
function K.Apply()
  local want = ns.Modules.IsOn("sparkle") and get("on") == true and not K.Other()
  if want and not K.running then
    K.running = true; cvOn()
    ns.Ev.On("PLAYER_SOFT_INTERACT_CHANGED", "sparkle", K.Changed)
    ns.Ev.On("PLAYER_REGEN_DISABLED", "sparkle", function() off(); cvOff(true) end)      -- fires just before the game locks its settings
    ns.Ev.On("PLAYER_REGEN_ENABLED", "sparkle", function() cvOn(); K.Paint() end)
    for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_CONTROL_GAINED" }) do ns.Ev.On(e, "sparkle", function() ns.Ev.Coalesce("sparklecv", 2, function() if K.running and not A.InCombat() then cvOn() end end) end) end      -- 5.0.723: after a flight, a portal or a login the game can put its own settings back, and the rings stopped
  elseif not want then
    if K.running then K.running = false; for _, e in ipairs({ "PLAYER_SOFT_INTERACT_CHANGED", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_ENTERING_WORLD", "PLAYER_CONTROL_GAINED" }) do ns.Ev.Off(e, "sparkle") end off() end
    if not A.InCombat() then cvOff() end
  end
  if K.running then K.Paint() end
end
function K.OnLogin() K.Apply() end
function K.Report()
  local L = { "Beacon check", ("on %s, running %s, other addon %s"):format(tostring(get("on") == true), tostring(K.running == true), tostring(K.Other())), "last things: " .. (#K.seen > 0 and table.concat(K.seen, "; ") or "nothing yet"), "the game changed what is in front of you " .. K.events .. " times",
    ("in front of you now: thing %s, name %s, plate %s"):format(tostring(A.Yes(_G.UnitIsGameObject, "softinteract")), tostring(str(A.Safe(_G.UnitName, "softinteract"))), tostring(plate() ~= nil)) }
  L[#L + 1] = "names coloured now: " .. found
  for k, v in pairs(CV) do L[#L + 1] = ("  %s = %s (Beacon wants %s, yours was %s)"):format(k, tostring(getcv(k)), v, tostring(db().saved and db().saved[k])) end
  L[#L + 1] = "herbalism " .. tostring(mySkill("Herbalism")) .. ", mining " .. tostring(mySkill("Mining"))
  return table.concat(L, "\n")
end
function K.Preview()
  ns.Preview.Show("sparkle", "Beacon preview", function(p)
    p:Box(0, 0, 300, get("names") ~= false and 118 or 96, .09, .11, .10, 1)
    if get("names") ~= false then local lc = get("colLow") or { 1, .2, .15 }; p:Text(12, 98, "Red", lc[1], lc[2], lc[3]); for i, e in ipairs(SKILLCOL) do p:Text(12 + i * 56, 98, e[1]:sub(1, 1):upper() .. e[1]:sub(2), e[2], e[3], e[4]) end end
    local size = tonumber(get("size")) or 26; local n = tonumber(get("rings")) or 2
    for i, e in ipairs({ { "Herb", "colHerb" }, { "Ore", "colOre" }, { "Chest", "colChest" }, { "Too low", "colLow" } }) do
      local x = 38 + (i - 1) * 74; local c = e[2] and get(e[2]) or { .55, .55, .58 }
      for j = 1, n do local s = size * (.5 + j * .45); local t = p:Icon(x - s / 2, 40 - s / 2, s, RING); if type(t) == "table" and t.SetBlendMode then t:SetBlendMode("ADD"); t:SetTexCoord(0, 1, 0, 1); t:SetVertexColor(c[1], c[2], c[3], 1.1 - j * .3) end end
      local lo = i == 4 and get("names") ~= false; p:Text(x - 16, 76, lo and "Needs 50" or e[1], lo and c[1] or .8, lo and c[2] or .82, lo and c[3] or .86)
    end
  end)
end
S.Define("sparkle", {
  { key = "on", default = true, kind = "check", label = "Beacon", tip = "Soft rings on herbs, ore and chests as you walk up to them. Good to know: for this the game's Interact key setting is on while you travel, so that key picks the thing in front of you. Mentor turns it off in fights and puts your own settings back when you switch this off.", tab = "Beacon", preview = true },
  { key = "herb", default = true, kind = "check", label = "Herbs", tip = "Rings on herbs.", tab = "Beacon" }, { key = "ore", default = true, kind = "check", label = "Ore", tip = "Rings on ore veins.", tab = "Beacon" },
  { key = "chest", default = true, kind = "check", label = "Chests", tip = "Rings on chests, footlockers and crates.", tab = "Beacon" }, { key = "other", default = true, kind = "check", label = "Other", tip = "Rings on everything else you can use: quest objects, mailboxes, doors.", tab = "Beacon" },
  { key = "mine", default = true, kind = "check", label = "Mine", tip = "Only herbs with Herbalism and ore with Mining on this character. Red means your skill is too low.", tab = "Beacon" },
  { key = "icon", default = true, kind = "check", label = "Icon", tip = "Also show the game's own icon (leaf, pickaxe, bag) on it.", tab = "Beacon" },
  { key = "names", default = true, kind = "check", label = "Skill", tip = "The name of a herb or vein in the game's skill colours. Red: your skill is too low, and a line says what it needs. Orange: always a skill point. Yellow: often. Green: seldom. Grey: none.", tab = "Beacon", preview = true },
  { key = "match", default = false, kind = "check", label = "Match", tip = "The rings on herbs and ore take the skill colour too, instead of one colour for herbs and one for ore.", tab = "Beacon" },
  { key = "defer", default = true, kind = "check", label = "Detect", tip = "While NodeSight or Forever Loot Sparkles is on, Mentor leaves it to them.", tab = "Beacon" },
  { key = "size", default = 26, kind = "slider", min = 12, max = 60, step = 1, label = "Size", tip = "How big the rings get.", tab = "Look", preview = true }, { key = "rings", default = 2, kind = "slider", min = 1, max = 3, step = 1, label = "Rings", tip = "How many rings open one after the other.", tab = "Look", preview = true },
  { key = "height", default = 0, kind = "slider", min = -60, max = 80, step = 2, label = "Height", tip = "Move the rings up or down on the thing.", tab = "Look" },
  { key = "colHerb", default = { .45, 1, .45 }, kind = "color", label = "Herbs", tip = "The colour of herbs.", tab = "Look", preview = true }, { key = "colOre", default = { 1, .72, .30 }, kind = "color", label = "Ore", tip = "The colour of ore.", tab = "Look", preview = true },
  { key = "colChest", default = { 1, .92, .45 }, kind = "color", label = "Chests", tip = "The colour of chests.", tab = "Look", preview = true }, { key = "colOther", default = { .55, .78, 1 }, kind = "color", label = "Other", tip = "The colour of everything else.", tab = "Look", preview = true },
  { key = "colLow", default = { 1, .20, .15 }, kind = "color", label = "Too low", tip = "The colour of herbs and ore you cannot gather yet.", tab = "Look", preview = true },
})
S.OnChange("sparkle", "sparkle", K.Apply)
ns.Mark("Helpers/Sparkle")

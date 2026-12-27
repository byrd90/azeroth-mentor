-- Plate style: Mentor's own nameplate, drawn on every enemy plate (and friendly players, if you turn that on): health bar, name and level, cast bar, raid mark, elite badge.
-- Two ways to use it: "Beside" keeps the plate your plate addon (Plater, EllesmereUI, Platynator or the game's own) draws and adds Mentor's next to it; "Replace" fades that plate's own
-- parts while Mentor's is shown and gives them back the moment you turn it off. Mentor only draws its own frame and never changes another addon's settings.
-- Off until you turn it on. While off, nothing is listening and nothing is drawn.
local ns = AzerothMentor5NS
local P = {}
ns.PlateStyle = P
local S, A = ns.Settings, ns.Api
local function g(k) return S.Get("nameplates", k) end
local frames, pool, hidden = {}, {}, {}     -- plate -> our frame; spare frames; plate -> faded parts
local active = false
local TEX = { flat = "Interface\\Buttons\\WHITE8X8", blizzard = "Interface\\TargetingFrame\\UI-StatusBar", smooth = "Interface\\RaidFrame\\Raid-Bar-Hp-Fill" }
local OUT = { none = "", outline = "OUTLINE", thick = "THICKOUTLINE" }
local RT = "Interface\\TargetingFrame\\UI-RaidTargetingIcons"
local function num(v) local n = A.Num and A.Num(v); if n ~= nil then return n end if type(v) == "number" and not (A.IsSecret and A.IsSecret(v)) then return v end end
local function str(v) if A.Str then return A.Str(v) end if type(v) == "string" and not (A.IsSecret and A.IsSecret(v)) then return v end end

-- ---------- one plate frame ----------
local function edge(f, tex) local t = f:CreateTexture(nil, "BORDER"); t:SetTexture(tex); return t end
local function build()
  local f = table.remove(pool)
  if f then return f end
  f = CreateFrame("Frame", nil, UIParent)
  f:SetFrameStrata("BACKGROUND"); f:SetFrameLevel(5)
  f.bg = f:CreateTexture(nil, "BACKGROUND"); f.bg:SetTexture(TEX.flat); f.bg:SetVertexColor(0, 0, 0, .65)
  f.hp = CreateFrame("StatusBar", nil, f); f.hp:SetFrameLevel(f:GetFrameLevel() + 1)
  f.bd = {}; for i = 1, 4 do f.bd[i] = edge(f, TEX.flat) end
  f.text = CreateFrame("Frame", nil, f); f.text:SetFrameLevel(f:GetFrameLevel() + 4); f.text:SetAllPoints(f)
  f.name = f.text:CreateFontString(nil, "OVERLAY"); f.hpt = f.text:CreateFontString(nil, "OVERLAY"); f.badge = f.text:CreateFontString(nil, "OVERLAY")
  f.mark = f.text:CreateTexture(nil, "OVERLAY"); f.mark:SetTexture(RT)
  f.cast = CreateFrame("StatusBar", nil, f); f.cast:SetFrameLevel(f:GetFrameLevel() + 1)
  f.cbg = f.cast:CreateTexture(nil, "BACKGROUND"); f.cbg:SetAllPoints(f.cast); f.cbg:SetTexture(TEX.flat); f.cbg:SetVertexColor(0, 0, 0, .65)
  f.ctext = f.text:CreateFontString(nil, "OVERLAY"); f.ctime = f.text:CreateFontString(nil, "OVERLAY")
  f.cicon = f.text:CreateTexture(nil, "OVERLAY"); f.cicon:SetTexCoord(.07, .93, .07, .93)
  f.shield = f.text:CreateTexture(nil, "OVERLAY"); f.shield:SetTexture("Interface\\CastingBar\\UI-CastingBar-Arena-Shield"); f.shield:SetSize(14, 14)
  f.cast:Hide()
  return f
end
local function font(fs, size) fs:SetFont(_G.STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", size, OUT[g("ps_outline") or "outline"] or "OUTLINE") end

-- sizes, fonts, colours and places: everything the settings control, applied to one frame
function P.Style(f)
  local w, h = tonumber(g("ps_w")) or 120, tonumber(g("ps_h")) or 10
  local ns_, ch = tonumber(g("ps_nsize")) or 11, tonumber(g("ps_ch")) or 10
  local tex = TEX[g("ps_tex") or "flat"] or TEX.flat
  f:SetSize(w, h); f:SetAlpha(tonumber(g("ps_alpha")) or 1); f:SetScale(tonumber(g("ps_scale")) or 1)
  f.bg:ClearAllPoints(); f.bg:SetAllPoints(f)
  f.hp:ClearAllPoints(); f.hp:SetAllPoints(f); f.hp:SetStatusBarTexture(tex)
  local bw = (g("ps_border") == "thick") and 2 or ((g("ps_border") == "thin") and 1 or 0)
  for i, t in ipairs(f.bd) do t:ClearAllPoints(); t:SetShown(bw > 0); t:SetVertexColor(0, 0, 0, 1) end
  if bw > 0 then
    f.bd[1]:SetPoint("TOPLEFT", f, "TOPLEFT", -bw, bw); f.bd[1]:SetPoint("TOPRIGHT", f, "TOPRIGHT", bw, bw); f.bd[1]:SetHeight(bw)
    f.bd[2]:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", -bw, -bw); f.bd[2]:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", bw, -bw); f.bd[2]:SetHeight(bw)
    f.bd[3]:SetPoint("TOPLEFT", f, "TOPLEFT", -bw, 0); f.bd[3]:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", -bw, 0); f.bd[3]:SetWidth(bw)
    f.bd[4]:SetPoint("TOPRIGHT", f, "TOPRIGHT", bw, 0); f.bd[4]:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", bw, 0); f.bd[4]:SetWidth(bw)
  end
  font(f.name, ns_); font(f.hpt, math.max(7, ns_ - 2)); font(f.badge, ns_); font(f.ctext, math.max(7, ns_ - 2)); font(f.ctime, math.max(7, ns_ - 2))
  f.name:ClearAllPoints(); f.hpt:ClearAllPoints(); f.badge:ClearAllPoints()
  local np = g("ps_npos") or "above"
  f.name:SetJustifyH("CENTER")
  if np == "inside" then f.name:SetPoint("CENTER", f, "CENTER", 0, 0); f.name:SetWidth(w - 4)
  elseif np == "below" then f.name:SetPoint("TOP", f, "BOTTOM", 0, -2); f.name:SetWidth(w + 40)
  else f.name:SetPoint("BOTTOM", f, "TOP", 0, 2); f.name:SetWidth(w + 40) end
  f.name:SetWordWrap(false)
  f.hpt:SetPoint("RIGHT", f, "RIGHT", -2, 0); f.hpt:SetJustifyH("RIGHT")
  f.badge:SetPoint("LEFT", f, "RIGHT", 3, 0)
  local ms = tonumber(g("ps_msize")) or 18
  f.mark:ClearAllPoints(); f.mark:SetSize(ms, ms)
  local mp = g("ps_mpos") or "left"
  if mp == "above" then f.mark:SetPoint("BOTTOM", f, "TOP", 0, np == "above" and (ns_ + 4) or 2) elseif mp == "right" then f.mark:SetPoint("LEFT", f, "RIGHT", 4 + ((g("ps_badge") ~= false) and 14 or 0), 0) else f.mark:SetPoint("RIGHT", f, "LEFT", -3, 0) end
  f.cast:ClearAllPoints(); f.cast:SetSize(w, ch); f.cast:SetStatusBarTexture(tex)
  local below = (g("ps_cpos") or "below") == "below"
  if below then f.cast:SetPoint("TOP", f, "BOTTOM", 0, np == "below" and -(ns_ + 4) or -2) else f.cast:SetPoint("BOTTOM", f, "TOP", 0, np == "above" and (ns_ + 4) or 2) end
  f.cicon:ClearAllPoints(); f.cicon:SetSize(ch + 4, ch + 4); f.cicon:SetPoint("RIGHT", f.cast, "LEFT", -2, 0)
  f.shield:ClearAllPoints(); f.shield:SetPoint("CENTER", f.cast, "LEFT", 0, 0)
  f.ctext:ClearAllPoints(); f.ctext:SetPoint("LEFT", f.cast, "LEFT", 3, 0); f.ctext:SetJustifyH("LEFT"); f.ctext:SetWidth(w - 34)
  f.ctime:ClearAllPoints(); f.ctime:SetPoint("RIGHT", f.cast, "RIGHT", -3, 0); f.ctime:SetJustifyH("RIGHT")
end

-- ---------- colours ----------
local function reactionColour(unit)
  local r = num(A.Safe(_G.UnitReaction, unit, "player"))
  if r and r >= 5 then return .2, .8, .3 elseif r == 4 then return 1, .85, .2 end
  return .85, .2, .2
end
local function colourFor(unit)
  local mode = g("ps_color") or "reaction"
  if mode == "class" and A.Yes(_G.UnitIsPlayer, unit) then
    local _, tok = A.Safe(_G.UnitClass, unit); tok = str(tok)
    local c = tok and _G.RAID_CLASS_COLORS and _G.RAID_CLASS_COLORS[tok]
    if c then return c.r, c.g, c.b end
  elseif mode == "threat" then
    local st = num(A.Safe(_G.UnitThreatSituation, "player", unit))
    if st == 3 then return .9, .15, .15 elseif st == 2 then return 1, .5, .1 elseif st == 1 then return 1, .85, .2 end
    local r = g("ps_col_calm"); if type(r) == "table" then return r[1], r[2], r[3] end
    return .55, .6, .7
  elseif mode == "custom" then
    local c = g("ps_col_custom"); if type(c) == "table" then return c[1], c[2], c[3] end
  end
  return reactionColour(unit)
end

-- ---------- painting ----------
local function paintHealth(f, unit)
  local mx, cur = A.Safe(_G.UnitHealthMax, unit), A.Safe(_G.UnitHealth, unit)
  pcall(f.hp.SetMinMaxValues, f.hp, 0, mx or 1); pcall(f.hp.SetValue, f.hp, cur or 0)
  local r, gr, b = colourFor(unit); f.hp:SetStatusBarColor(r, gr, b)
  local mode, txt = g("ps_hptext") or "none", nil
  if mode ~= "none" then
    local c, m = num(cur), num(mx)
    if c and m and m > 0 then
      local pct = math.floor(c / m * 100 + .5)
      local function short(v) if v >= 1e6 then return ("%.1fm"):format(v / 1e6) elseif v >= 1e3 then return ("%.1fk"):format(v / 1e3) end return tostring(math.floor(v)) end
      if mode == "percent" then txt = pct .. "%" elseif mode == "value" then txt = short(c) else txt = short(c) .. "  " .. pct .. "%" end
    elseif mode ~= "value" and _G.UnitHealthPercent then   -- the game hides the numbers in combat: it can still give a percent
      local ok, p = pcall(_G.UnitHealthPercent, unit, true, _G.CurveConstants and _G.CurveConstants.ScaleTo100)
      if ok and p ~= nil then local ok2, s = pcall(string.format, "%d%%", p); if ok2 then txt = s end end
    end
  end
  f.hpt:SetText(txt or ""); f.hpt:SetShown(txt ~= nil)
end
local function paintName(f, unit)
  local nm = str(A.Safe(_G.UnitName, unit)) or ""
  local out = nm
  if g("ps_level") ~= false then
    local lv = num(A.Safe(_G.UnitLevel, unit))
    local col = "ffffff"
    if lv and lv > 0 and _G.GetQuestDifficultyColor then local c = _G.GetQuestDifficultyColor(lv); if type(c) == "table" then col = ("%02x%02x%02x"):format((c.r or 1) * 255, (c.g or 1) * 255, (c.b or 1) * 255) end end
    out = ("|cff%s%s|r %s"):format(col, (lv and lv > 0) and lv or "??", nm)
  end
  f.name:SetText(out)
  if g("ps_ncolor") == "class" and A.Yes(_G.UnitIsPlayer, unit) then
    local _, tok = A.Safe(_G.UnitClass, unit); tok = str(tok); local c = tok and _G.RAID_CLASS_COLORS and _G.RAID_CLASS_COLORS[tok]
    if c then f.name:SetTextColor(c.r, c.g, c.b) else f.name:SetTextColor(1, 1, 1) end
  elseif g("ps_ncolor") == "bar" then f.name:SetTextColor(colourFor(unit)) else f.name:SetTextColor(1, 1, 1) end
  f.name:SetShown(g("ps_name") ~= false)
end
local function paintBadge(f, unit)
  local c = str(A.Safe(_G.UnitClassification, unit)); local t, col
  if g("ps_badge") == false then f.badge:SetText(""); return end
  if c == "worldboss" then t, col = "BOSS", { 1, .3, .3 } elseif c == "rareelite" then t, col = "R+", { .8, .6, 1 } elseif c == "rare" then t, col = "R", { .7, .8, 1 } elseif c == "elite" then t, col = "+", { 1, .82, .2 } end
  f.badge:SetText(t or ""); if col then f.badge:SetTextColor(col[1], col[2], col[3]) end
end
local function paintMark(f, unit)
  local idx = g("ps_mark") ~= false and num(A.Safe(_G.GetRaidTargetIndex, unit))
  if idx and idx >= 1 and idx <= 8 and _G.SetRaidTargetIconTexture then _G.SetRaidTargetIconTexture(f.mark, idx); f.mark:Show() else f.mark:Hide() end
end
local function castDone(f) f.cast:Hide(); f.cast:SetScript("OnUpdate", nil); f.cicon:Hide(); f.shield:Hide(); f.ctext:SetText(""); f.ctime:SetText(""); f.casting = nil end
local function paintCast(f, unit)
  if g("ps_cast") == false then castDone(f); return end
  local name, _, icon, st, en, _, _, notInt = A.Safe(_G.UnitCastingInfo, unit)
  local channel
  if name == nil then name, _, icon, st, en, _, notInt = A.Safe(_G.UnitChannelInfo, unit); channel = name ~= nil end
  if name == nil then castDone(f); return end
  local s, e = num(st), num(en)
  f.cast:Show(); f.casting = true
  local interruptible = notInt ~= true
  local c = interruptible and (g("ps_col_cast") or { 1, .8, .2 }) or (g("ps_col_nocast") or { .6, .6, .65 })
  f.cast:SetStatusBarColor(c[1], c[2], c[3])
  f.shield:SetShown(not interruptible and g("ps_shield") ~= false)
  if g("ps_ctext") ~= false then local n = str(name); f.ctext:SetText(n or "") else f.ctext:SetText("") end
  if g("ps_cicon") ~= false and icon then f.cicon:SetTexture(icon); f.cicon:Show() else f.cicon:Hide() end
  if s and e and e > s then
    f.cast:SetMinMaxValues(s, e)
    f.cast:SetScript("OnUpdate", function(self)    -- runs only while this plate is casting
      local now = (_G.GetTime and GetTime() or 0) * 1000
      if now >= e + 200 then castDone(f); return end
      self:SetValue(channel and (s + e - now) or now)
      if g("ps_ctime") ~= false then local left = (e - now) / 1000; f.ctime:SetText(left > 0 and ("%.1f"):format(left) or "") end
    end)
  else f.cast:SetMinMaxValues(0, 1); f.cast:SetValue(1); f.cast:SetScript("OnUpdate", nil) end
end

-- ---------- fading the plate addon's own parts (Replace mode) ----------
local function fadeTheirs(plate)
  if g("ps_mode") ~= "replace" or hidden[plate] then return end
  local list = {}
  local function take(o) if o and o.SetAlpha and o ~= frames[plate] then local ok, a = pcall(o.GetAlpha, o); list[#list + 1] = { o, ok and tonumber(a) or 1 }; pcall(o.SetAlpha, o, 0) end end
  pcall(function() take(plate.UnitFrame); take(plate.unitFrame) end)
  pcall(function() for _, ch in ipairs({ plate:GetChildren() }) do take(ch) end end)
  hidden[plate] = list
end
local function giveBack(plate)
  local l = hidden[plate]; if not l then return end
  for _, e in ipairs(l) do pcall(e[1].SetAlpha, e[1], e[2]) end
  hidden[plate] = nil
end
local function release(plate)
  local f = frames[plate]; giveBack(plate)
  if f then castDone(f); f:Hide(); f:ClearAllPoints(); f.unit = nil; f.dimmed = nil; frames[plate] = nil; pool[#pool + 1] = f end
end
local function wanted(unit)
  if not A.Yes(_G.UnitExists, unit) then return false end
  if A.Yes(_G.UnitCanAttack, "player", unit) then return g("ps_enemy") ~= false end
  if A.Yes(_G.UnitIsPlayer, unit) then return g("ps_friends") == true end
  return false
end
local function plateOf(unit) local p = _G.C_NamePlate and A.Safe(_G.C_NamePlate.GetNamePlateForUnit, unit); if type(p) == "table" or type(p) == "userdata" then return p end end
-- 5.0.598: Combat dim. While you are fighting, a creature that is NOT in the fight is drawn faint, so you can tell at a glance which ones a stray hit would pull.
-- Only what the game says plainly counts: a hidden answer leaves the plate solid.
local function dimNow(unit)
  if g("ps_dim") == false or not A.InCombat() then return false end
  local v = A.Safe(_G.UnitAffectingCombat, unit)
  if v == nil or (A.IsSecret and A.IsSecret(v)) then return false end
  return v == false
end
local function paintDim(f, unit)
  local base = tonumber(g("ps_alpha")) or 1
  local d = dimNow(unit)
  f.dimmed = d or nil
  f:SetAlpha(d and math.min(base, tonumber(g("ps_dimalpha")) or .35) or base)
end
local dimTick
local function dimAll() for _, f in pairs(frames) do if f.unit then paintDim(f, f.unit) end end end
local function dimWatch(on)      -- a light check twice a second, only while you are in a fight and the dim is on
  if dimTick then pcall(dimTick.Cancel, dimTick); dimTick = nil end
  if on and g("ps_dim") ~= false and _G.C_Timer and _G.C_Timer.NewTicker then dimTick = _G.C_Timer.NewTicker(.5, dimAll) end
  dimAll()
end
function P.Paint(plate, unit)
  local f = frames[plate]; if not f then return end
  f.unit = unit; paintDim(f, unit)
  paintHealth(f, unit); paintName(f, unit); paintBadge(f, unit); paintMark(f, unit); paintCast(f, unit)
  local tgt = g("ps_target") ~= false and A.Yes(_G.UnitIsUnit, unit, "target")
  f:SetScale((tonumber(g("ps_scale")) or 1) * (tgt and 1.15 or 1))
  local bw = (g("ps_border") == "thick") and 2 or ((g("ps_border") == "thin") and 1 or 0)
  for _, t in ipairs(f.bd) do local v = tgt and 1 or 0; t:SetVertexColor(v, v, v, 1); t:SetShown(tgt or bw > 0) end
end
function P.Apply(unit)
  local plate = plateOf(unit); if not plate then return end
  if not wanted(unit) then release(plate); return end
  local f = frames[plate]
  if not f then f = build(); frames[plate] = f end
  P.Style(f)
  f:ClearAllPoints(); f:SetPoint("CENTER", plate, "CENTER", tonumber(g("ps_x")) or 0, tonumber(g("ps_y")) or 0)
  f:Show(); fadeTheirs(plate)
  P.Paint(plate, unit)
end
function P.Refresh()
  if not active then return end
  for plate, f in pairs(frames) do f.casting = nil end
  local list = _G.C_NamePlate and A.Safe(_G.C_NamePlate.GetNamePlates)
  if type(list) == "table" then for _, p in ipairs(list) do local unit = p.namePlateUnitToken or (p.UnitFrame and p.UnitFrame.unit); if unit then P.Apply(unit) end end end
end
local function onEvent(ev, unit)
  if ev == "NAME_PLATE_UNIT_ADDED" then P.Apply(unit); return end
  if ev == "NAME_PLATE_UNIT_REMOVED" then local p = plateOf(unit); if p then release(p) end return end
  if ev == "RAID_TARGET_UPDATE" or ev == "PLAYER_TARGET_CHANGED" then P.Refresh(); return end
  if ev == "PLAYER_REGEN_DISABLED" then dimWatch(true); return end
  if ev == "PLAYER_REGEN_ENABLED" then dimWatch(false); return end
  if type(unit) ~= "string" or not unit:find("^nameplate") then return end
  local plate = plateOf(unit); if plate and frames[plate] then P.Paint(plate, unit); if hidden[plate] == nil then fadeTheirs(plate) end end
end
local EVENTS = { "NAME_PLATE_UNIT_ADDED", "NAME_PLATE_UNIT_REMOVED", "UNIT_HEALTH", "UNIT_MAXHEALTH", "UNIT_THREAT_LIST_UPDATE", "UNIT_NAME_UPDATE", "RAID_TARGET_UPDATE", "PLAYER_TARGET_CHANGED",
  "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_INTERRUPTED", "UNIT_SPELLCAST_DELAYED", "UNIT_SPELLCAST_CHANNEL_START", "UNIT_SPELLCAST_CHANNEL_STOP",
  "UNIT_SPELLCAST_INTERRUPTIBLE", "UNIT_SPELLCAST_NOT_INTERRUPTIBLE", "UNIT_FLAGS", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED" }
function P.Apply_()   -- listening only while the plate style is on
  local want = ns.Modules.IsOn("nameplates") and g("ps_on") == true
  if want and not active then
    active = true
    for _, e in ipairs(EVENTS) do ns.Ev.On(e, "platestyle", function(ev, unit) onEvent(ev, unit) end) end
    P.Refresh(); dimWatch(A.InCombat())
  elseif not want and active then
    active = false; dimWatch(false)
    for _, e in ipairs(EVENTS) do ns.Ev.Off(e, "platestyle") end
    for plate in pairs(frames) do release(plate) end
    for plate in pairs(hidden) do giveBack(plate) end
  end
end
function P.OnLogin()
  S.OnChange("nameplates", "platestyle", function(key)
    if not tostring(key):find("^ps_") then return end
    if key == "ps_mode" then for plate in pairs(hidden) do giveBack(plate) end end
    P.Apply_(); if active then P.Refresh(); if key == "ps_dim" or key == "ps_dimalpha" then dimWatch(A.InCombat()) end end
    if ns.Preview and ns.Preview.Refresh then ns.Preview.Refresh() end
  end)
  P.Apply_()
end
function P.Status()
  local n, nd = 0, 0; for _, f in pairs(frames) do n = n + 1; if f.dimmed then nd = nd + 1 end end
  local dimLine = ("\ncombat dim: %s | faint level %s | you are %s | plates faint now %d | watching %s"):format(tostring(g("ps_dim") ~= false), tostring(g("ps_dimalpha") or .35), A.InCombat() and "in a fight" or "not in a fight", nd, dimTick and "yes" or "no")
  return ("plate style: %s | mode %s | plates drawn now %d | enemies %s, friendly players %s | colour %s | cast bar %s"):format(active and "listening" or "off", tostring(g("ps_mode") or "beside"), n, tostring(g("ps_enemy") ~= false), tostring(g("ps_friends") == true), tostring(g("ps_color") or "reaction"), tostring(g("ps_cast") ~= false)) .. dimLine
end

-- ---------- the sample in the preview window, drawn from the same settings ----------
function P.Preview()
  ns.Preview.Show("nameplates", "Plate style preview", function(p)
    local w, h = tonumber(g("ps_w")) or 120, tonumber(g("ps_h")) or 10
    local ns_ = tonumber(g("ps_nsize")) or 11
    local col = { colourFor("target") }
    if g("ps_color") == "reaction" or not col[1] then col = { .85, .2, .2 } end
    local x0, y0 = 40, 16 + ns_ + 6
    local base0 = 64 + ns_ + h + (tonumber(g("ps_ch")) or 10)
    local dimOn = g("ps_dim") ~= false
    p:Box(0, 0, w + 80, base0 + (dimOn and (ns_ + h + 16) or 0), .09, .09, .12, .96)
    if g("ps_name") ~= false then p:Text(x0, (g("ps_npos") == "below") and (y0 + h + 2) or (g("ps_npos") == "inside" and (y0 + (h - ns_) / 2) or 8), (g("ps_level") ~= false and "62 " or "") .. "Defias Pillager", 1, 1, 1, w) end
    local bw = (g("ps_border") == "thick") and 2 or ((g("ps_border") == "thin") and 1 or 0)
    if bw > 0 then p:Box(x0 - bw, y0 - bw, w + 2 * bw, h + 2 * bw, 0, 0, 0, 1) end
    p:Box(x0, y0, w, h, 0, 0, 0, .65); p:Box(x0, y0, w * .7, h, col[1], col[2], col[3], 1)
    if (g("ps_hptext") or "none") ~= "none" then p:Text(x0 + w - 40, y0 - 1, "70%", 1, 1, 1, 38, "RIGHT") end
    if g("ps_badge") ~= false then p:Text(x0 + w + 4, y0 - 1, "+", 1, .82, .2, 20) end
    if g("ps_cast") ~= false then
      local ch = tonumber(g("ps_ch")) or 10; local c = g("ps_col_cast") or { 1, .8, .2 }
      local cy = (g("ps_cpos") == "above") and (y0 - ch - 2) or (y0 + h + 2 + ((g("ps_npos") == "below") and ns_ + 2 or 0))
      p:Box(x0, cy, w, ch, 0, 0, 0, .65); p:Box(x0, cy, w * .55, ch, c[1], c[2], c[3], 1)
      if g("ps_ctext") ~= false then p:Text(x0 + 3, cy - 2, "Fireball", 1, 1, 1, w - 6) end
    end
    if g("ps_mark") ~= false then p:Icon(x0 - (tonumber(g("ps_msize")) or 18) - 3, y0 - 4, tonumber(g("ps_msize")) or 18, "Interface\\TargetingFrame\\UI-RaidTargetingIcon_8") end
    if dimOn then      -- the same plate as it looks while you fight and it is not in the fight
      local da = math.min(tonumber(g("ps_alpha")) or 1, tonumber(g("ps_dimalpha")) or .35)
      local dy = base0 + 2
      p:Text(x0, dy, "Not in your fight", .7 * da + .25, .7 * da + .25, .7 * da + .25, w)
      p:Box(x0, dy + ns_ + 4, w, h, 0, 0, 0, .65 * da); p:Box(x0, dy + ns_ + 4, w, h, col[1], col[2], col[3], da)
    end
  end)
end

S.Define("nameplates", {
  { key = "ps_on", default = false, kind = "check", label = "Plate style", tip = "Mentor draws its own nameplate on enemies: health bar, name and level, cast bar, raid mark and an elite badge, all customizable. Off until you turn it on. Mentor draws its own frame and never changes another addon's settings.", tab = "Plate style", preview = true },
  { key = "ps_mode", default = "beside", kind = "choice", label = "Mode", tip = "Beside: keep the plate your plate addon draws (Plater, EllesmereUI, Platynator, the game's own) and add Mentor's next to it. Replace: fade that plate's own parts while Mentor's is shown; they come back when you turn this off.", choices = { { "beside", "Beside" }, { "replace", "Replace" } }, tab = "Plate style", preview = true },
  { key = "ps_enemy", default = true, kind = "check", label = "Enemies", tip = "Draw on enemy plates.", tab = "Plate style", preview = true },
  { key = "ps_friends", default = false, kind = "check", label = "Friendly players", tip = "Also draw on friendly player plates.", tab = "Plate style", preview = true },
  { key = "ps_target", default = true, kind = "check", label = "Target bigger", tip = "Your target's plate is a little larger and has a white edge.", tab = "Plate style", preview = true },
  { key = "ps_x", default = 0, kind = "slider", min = -60, max = 60, step = 1, label = "Move sideways", tip = "Nudge the whole plate left or right.", tab = "Plate style", preview = true },
  { key = "ps_y", default = 0, kind = "slider", min = -40, max = 60, step = 1, label = "Move up or down", tip = "Nudge the whole plate up or down.", tab = "Plate style", preview = true },
  { key = "ps_scale", default = 1, kind = "slider", min = .6, max = 1.6, step = .1, label = "Scale", tip = "Size of the whole plate.", tab = "Plate style", preview = true },
  { key = "ps_alpha", default = 1, kind = "slider", min = .3, max = 1, step = .1, label = "See-through", tip = "1 is solid, lower is fainter.", tab = "Plate style", preview = true },
  { key = "ps_dim", default = true, kind = "check", label = "Combat dim", tip = "While you are in a fight, creatures that are NOT in the fight are drawn faint, so you can see which ones a stray hit would pull. Out of a fight every plate is solid.", tab = "Plate style", preview = true },
  { key = "ps_dimalpha", default = .35, kind = "slider", min = .1, max = .9, step = .05, label = "Dim level", tip = "How faint a creature outside your fight is drawn. Lower is fainter.", tab = "Plate style", preview = true },
  { key = "ps_w", default = 120, kind = "slider", min = 50, max = 240, step = 2, label = "Width", tip = "Width of the health bar.", tab = "Health bar", preview = true },
  { key = "ps_h", default = 10, kind = "slider", min = 3, max = 30, step = 1, label = "Height", tip = "Height of the health bar.", tab = "Health bar", preview = true },
  { key = "ps_tex", default = "flat", kind = "choice", label = "Texture", tip = "The look of the bar fill.", choices = { { "flat", "Flat" }, { "blizzard", "Game" }, { "smooth", "Smooth" } }, tab = "Health bar", preview = true },
  { key = "ps_color", default = "reaction", kind = "choice", label = "Colour", tip = "Reaction: red enemies, yellow neutral, green friendly. Class: players take their class colour. Threat: red when it targets you, orange and yellow when it is close to. Custom: one colour.", choices = { { "reaction", "Reaction" }, { "class", "Class" }, { "threat", "Threat" }, { "custom", "Custom" } }, tab = "Health bar", preview = true },
  { key = "ps_col_custom", default = { .85, .2, .2 }, kind = "color", label = "Custom colour", tip = "Used when Colour is Custom.", tab = "Health bar", preview = true },
  { key = "ps_col_calm", default = { .55, .6, .7 }, kind = "color", label = "Calm colour", tip = "The bar colour in Threat mode when the enemy is not after you.", tab = "Health bar", preview = true },
  { key = "ps_border", default = "thin", kind = "choice", label = "Border", tip = "A dark frame round the bar.", choices = { { "none", "None" }, { "thin", "Thin" }, { "thick", "Thick" } }, tab = "Health bar", preview = true },
  { key = "ps_hptext", default = "percent", kind = "choice", label = "Health text", tip = "Numbers on the bar. In combat the game hides exact health: you may only get the percent.", choices = { { "none", "None" }, { "percent", "Percent" }, { "value", "Value" }, { "both", "Both" } }, tab = "Health bar", preview = true },
  { key = "ps_name", default = true, kind = "check", label = "Name", tip = "Show the creature's name.", tab = "Name and level", preview = true },
  { key = "ps_level", default = true, kind = "check", label = "Level", tip = "Show its level before the name, coloured by how hard it is for you.", tab = "Name and level", preview = true },
  { key = "ps_badge", default = true, kind = "check", label = "Elite badge", tip = "A small + for elites, R for rares, R+ for rare elites and BOSS for world bosses.", tab = "Name and level", preview = true },
  { key = "ps_nsize", default = 11, kind = "slider", min = 7, max = 22, step = 1, label = "Text size", tip = "Size of the name and level.", tab = "Name and level", preview = true },
  { key = "ps_npos", default = "above", kind = "choice", label = "Place", tip = "Where the name sits.", choices = { { "above", "Above", "Interface\\Buttons\\Arrow-Up-Up" }, { "inside", "Inside" }, { "below", "Below", "Interface\\Buttons\\Arrow-Down-Up" } }, tab = "Name and level", preview = true },
  { key = "ps_ncolor", default = "white", kind = "choice", label = "Name colour", tip = "White, the bar's colour, or the class colour for players.", choices = { { "white", "White" }, { "bar", "Bar" }, { "class", "Class" } }, tab = "Name and level", preview = true },
  { key = "ps_outline", default = "outline", kind = "choice", label = "Outline", tip = "An outline round every text on the plate.", choices = { { "none", "None" }, { "outline", "Thin" }, { "thick", "Thick" } }, tab = "Name and level", preview = true },
  { key = "ps_cast", default = true, kind = "check", label = "Cast bar", tip = "A cast bar under the plate for spells and channels.", tab = "Cast bar", preview = true },
  { key = "ps_ch", default = 10, kind = "slider", min = 4, max = 20, step = 1, label = "Height", tip = "Height of the cast bar.", tab = "Cast bar", preview = true },
  { key = "ps_cpos", default = "below", kind = "choice", label = "Place", tip = "Under or over the health bar.", choices = { { "below", "Below", "Interface\\Buttons\\Arrow-Down-Up" }, { "above", "Above", "Interface\\Buttons\\Arrow-Up-Up" } }, tab = "Cast bar", preview = true },
  { key = "ps_ctext", default = true, kind = "check", label = "Spell name", tip = "The spell's name on the bar.", tab = "Cast bar", preview = true },
  { key = "ps_ctime", default = true, kind = "check", label = "Time left", tip = "Seconds left on the cast.", tab = "Cast bar", preview = true },
  { key = "ps_cicon", default = true, kind = "check", label = "Spell icon", tip = "The spell's picture beside the bar.", tab = "Cast bar", preview = true },
  { key = "ps_shield", default = true, kind = "check", label = "Shield", tip = "A shield on casts you cannot interrupt.", tab = "Cast bar", preview = true },
  { key = "ps_col_cast", default = { 1, .8, .2 }, kind = "color", label = "Colour", tip = "Casts you can interrupt.", tab = "Cast bar", preview = true },
  { key = "ps_col_nocast", default = { .6, .6, .65 }, kind = "color", label = "No interrupt", tip = "Colour (no interrupt). Casts you cannot interrupt.", tab = "Cast bar", preview = true },
  { key = "ps_mark", default = true, kind = "check", label = "Raid mark", tip = "The skull, X, star and the other raid marks on the plate.", tab = "Icons", preview = true },
  { key = "ps_msize", default = 18, kind = "slider", min = 10, max = 40, step = 1, label = "Mark size", tip = "How big the raid mark is.", tab = "Icons", preview = true },
  { key = "ps_mpos", default = "left", kind = "choice", label = "Mark place", tip = "Where the raid mark sits.", choices = { { "left", "Left", "Interface\\Buttons\\UI-SpellbookIcon-PrevPage-Up" }, { "above", "Above", "Interface\\Buttons\\Arrow-Up-Up" }, { "right", "Right", "Interface\\Buttons\\UI-SpellbookIcon-NextPage-Up" } }, tab = "Icons", preview = true },
})
ns.Mark("World/PlateStyle")

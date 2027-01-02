-- Plate style: Mentor's own nameplate, drawn on every enemy plate (and friendly players, if you turn that on): health bar, name and level, cast bar, raid mark, elite badge.
-- 5.0.844: grown into full nameplates, so no other plate addon is needed: looks to pick from, your debuffs with timers, smart colours (tapped, threat for your role, class), low health colour,
-- target arrows and glow, other plates fainter, interrupt-ready cast bars, combo points, and a window that switches over from Plater and the others in one click.
-- Everything works with the values the game hides in a fight: those are handed straight to the game's own bars, timers and colour curves, never compared.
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
local secret = function(v) return A.IsSecret and A.IsSecret(v) or false end
local TEX = { flat = "Interface\\Buttons\\WHITE8X8", blizzard = "Interface\\TargetingFrame\\UI-StatusBar", smooth = "Interface\\RaidFrame\\Raid-Bar-Hp-Fill" }
local OUT = { none = "", outline = "OUTLINE", thick = "THICKOUTLINE" }
local RT = "Interface\\TargetingFrame\\UI-RaidTargetingIcons"
local function num(v) local n = A.Num and A.Num(v); if n ~= nil then return n end if type(v) == "number" and not (A.IsSecret and A.IsSecret(v)) then return v end end
local function str(v) if A.Str then return A.Str(v) end if type(v) == "string" and not (A.IsSecret and A.IsSecret(v)) then return v end end

-- ---------- one plate frame ----------
local function edge(f, tex) local t = f:CreateTexture(nil, "BORDER"); t:SetTexture(tex); return t end
local DEBS = 8
local function makeDebuff(f, i)
  local d = CreateFrame("Frame", nil, f); d:SetFrameLevel(f:GetFrameLevel() + 3); d:EnableMouse(false)
  d.bg = d:CreateTexture(nil, "BACKGROUND"); d.bg:SetPoint("TOPLEFT", -1, 1); d.bg:SetPoint("BOTTOMRIGHT", 1, -1); d.bg:SetColorTexture(0, 0, 0, 1)
  d.ic = d:CreateTexture(nil, "ARTWORK"); d.ic:SetAllPoints(); d.ic:SetTexCoord(.08, .92, .16, .84)
  local ok, cd = pcall(CreateFrame, "Cooldown", nil, d, "CooldownFrameTemplate")
  if ok and cd then d.cd = cd; cd:SetAllPoints(); pcall(cd.SetReverse, cd, true); pcall(cd.SetDrawEdge, cd, false); pcall(cd.SetDrawBling, cd, false) end
  d.top = CreateFrame("Frame", nil, d); d.top:SetAllPoints(); d.top:SetFrameLevel(d:GetFrameLevel() + 3)
  d.n = d.top:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall"); d.n:SetPoint("BOTTOMRIGHT", 2, -2)
  d:Hide(); f.deb[i] = d; return d
end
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
  f.am5plate = true; f.deb = {}
  -- a soft light on the bar, the glow and the arrows of your target, the low health line, combo points
  f.gloss = f.hp:CreateTexture(nil, "OVERLAY", nil, 1); f.gloss:SetPoint("TOPLEFT"); f.gloss:SetPoint("TOPRIGHT")
  f.shade = f.hp:CreateTexture(nil, "OVERLAY", nil, 0); f.shade:SetAllPoints()
  f.glow = f:CreateTexture(nil, "BACKGROUND", nil, -4); f.glow2 = f:CreateTexture(nil, "BACKGROUND", nil, -4)
  f.aL = f.text:CreateFontString(nil, "OVERLAY"); f.aR = f.text:CreateFontString(nil, "OVERLAY")
  f.line = f.text:CreateTexture(nil, "ARTWORK"); f.line:SetColorTexture(1, 1, 1, .55); f.line:SetWidth(1)
  f.cp = {}; for i = 1, 5 do local t = f.text:CreateTexture(nil, "OVERLAY"); t:SetTexture("Interface\\AddOns\\AzerothMentor5\\Core\\mark.tga"); t:Hide(); f.cp[i] = t end
  f.kick = f.cast:CreateTexture(nil, "OVERLAY"); f.kick:SetPoint("TOPLEFT"); f.kick:SetPoint("BOTTOMLEFT"); f.kick:SetWidth(3); f.kick:Hide()
  return f
end
local function font(fs, size)
  if g("ps_font") ~= "game" and ns.Fonts and ns.Fonts.Set then fs.am5keep = true; ns.Fonts.Set(fs, "bold", size, OUT[g("ps_outline") or "outline"] or "OUTLINE"); return end
  fs:SetFont(_G.STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", size, OUT[g("ps_outline") or "outline"] or "OUTLINE")
end

-- sizes, fonts, colours and places: everything the settings control, applied to one frame
function P.Style(f)
  local w, h = tonumber(g("ps_w")) or 128, tonumber(g("ps_h")) or 13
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
  local np = g("ps_npos") or "left"
  f.name:SetJustifyH("CENTER")
  if np == "inside" then f.name:SetPoint("CENTER", f, "CENTER", 0, 0); f.name:SetWidth(w - 4)
  elseif np == "below" then f.name:SetPoint("TOP", f, "BOTTOM", 0, -2); f.name:SetWidth(w + 40)
  elseif np == "left" then f.name:SetPoint("BOTTOMLEFT", f, "TOPLEFT", 0, 2); f.name:SetWidth(w + 10); f.name:SetJustifyH("LEFT")
  elseif np == "barleft" then f.name:SetPoint("LEFT", f, "LEFT", 3, 0); f.name:SetWidth(w - 40); f.name:SetJustifyH("LEFT")
  else f.name:SetPoint("BOTTOM", f, "TOP", 0, 2); f.name:SetWidth(w + 40) end
  f.name:SetWordWrap(false)
  f.hpt:SetPoint("RIGHT", f, "RIGHT", -2, 0); f.hpt:SetJustifyH("RIGHT")
  f.badge:SetPoint("LEFT", f, "RIGHT", 3, 0)
  local ms = tonumber(g("ps_msize")) or 18
  f.mark:ClearAllPoints(); f.mark:SetSize(ms, ms)
  local mp = g("ps_mpos") or "left"
  if mp == "above" then f.mark:SetPoint("BOTTOM", f, "TOP", 0, (np == "above" or np == "left") and (ns_ + 4) or 2) elseif mp == "right" then f.mark:SetPoint("LEFT", f, "RIGHT", 4 + ((g("ps_badge") ~= false) and 14 or 0), 0) else f.mark:SetPoint("RIGHT", f, "LEFT", -3, 0) end
  f.cast:ClearAllPoints(); f.cast:SetSize(w, ch); f.cast:SetStatusBarTexture(tex)
  local below = (g("ps_cpos") or "below") == "below"
  if below then f.cast:SetPoint("TOP", f, "BOTTOM", 0, np == "below" and -(ns_ + 4) or -2) else f.cast:SetPoint("BOTTOM", f, "TOP", 0, (np == "above" or np == "left") and (ns_ + 4) or 2) end
  f.cicon:ClearAllPoints(); f.cicon:SetSize(ch + 4, ch + 4); f.cicon:SetPoint("RIGHT", f.cast, "LEFT", -2, 0)
  -- the light on the bar
  local gl = g("ps_gloss") ~= false; f.gloss:SetShown(gl); f.gloss:SetHeight(math.max(1, h * .5)); if gl and ns.Window then ns.Window.Grad(f.gloss, "V", 1, 1, 1, .02, 1, 1, 1, .16); ns.Window.Grad(f.shade, "V", 0, 0, 0, .42, 0, 0, 0, 0) end f.shade:SetShown(gl)
  -- debuffs, arrows, the low health line, combo points
  local ds = tonumber(g("ps_debsize")) or 22
  for _, d in ipairs(f.deb) do d:SetSize(ds, math.floor(ds * .72)); font(d.n, math.max(8, math.floor(ds * .5))) end
  local as = math.max(12, math.floor(h * 1.5)); font(f.aL, as); font(f.aR, as); f.aL:SetText(">"); f.aR:SetText("<")
  f.aL:ClearAllPoints(); f.aL:SetPoint("RIGHT", f, "LEFT", -3, 0); f.aR:ClearAllPoints(); f.aR:SetPoint("LEFT", f, "RIGHT", 3, 0)
  local ex = tonumber(g("ps_exec")) or 0; f.line:SetShown(ex > 0 and g("ps_execline") ~= false); f.line:ClearAllPoints(); f.line:SetPoint("TOP", f, "TOPLEFT", w * ex / 100, 0); f.line:SetPoint("BOTTOM", f, "BOTTOMLEFT", w * ex / 100, 0)
  for i, t in ipairs(f.cp) do t:SetSize(8, 8); t:ClearAllPoints(); t:SetPoint("CENTER", f, "BOTTOM", (i - 3) * 11, 0) end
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
-- are you the one who should hold it? The group says so, or your stance or form does
local function amTank()
  local r = str(A.Safe(_G.UnitGroupRolesAssigned, "player")); if r == "TANK" then return true elseif r == "HEALER" or r == "DAMAGER" then return false end
  local _, c = A.Safe(_G.UnitClass, "player"); local form = num(A.Safe(_G.GetShapeshiftForm))
  return (c == "WARRIOR" and form == 2) or (c == "DRUID" and form == 1) or false
end
local function colourFor(unit)
  local mode = g("ps_color") or "smart"
  if g("ps_tapped") ~= false and A.Yes(_G.UnitIsTapDenied, unit) then return .55, .55, .58 end
  if mode == "smart" then
    if A.Yes(_G.UnitIsPlayer, unit) then
      local _, tok = A.Safe(_G.UnitClass, unit); tok = str(tok); local c = tok and _G.RAID_CLASS_COLORS and _G.RAID_CLASS_COLORS[tok]; if c then return c.r, c.g, c.b end
    elseif A.Yes(_G.IsInGroup) and A.Yes(_G.UnitAffectingCombat, unit) then      -- threat only says something when somebody else could have it
      local st = num(A.Safe(_G.UnitThreatSituation, "player", unit))
      local good, warn, bad = g("ps_col_good") or { .25, .75, .95 }, g("ps_col_warn") or { 1, .6, .1 }, g("ps_col_bad") or { .95, .2, .2 }
      local c
      if st then if amTank() then c = st == 3 and good or st == 2 and warn or bad else c = (st == 3 or st == 2) and bad or st == 1 and warn or good end end
      if c then return c[1], c[2], c[3] end
    end
    return reactionColour(unit)
  end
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
  local ex = tonumber(g("ps_exec")) or 0
  if ex > 0 then      -- below this share of health the bar changes colour: the game picks the colour itself, so it also works when it hides the number
    local c = g("ps_col_exec") or { 1, .35, .95 }
    local h0, m0 = num(cur), num(mx)
    if h0 and m0 and m0 > 0 then if h0 / m0 * 100 < ex then f.hp:SetStatusBarColor(c[1], c[2], c[3]) end
    elseif _G.UnitHealthPercent and _G.C_CurveUtil and _G.C_CurveUtil.CreateColorCurve then
      local key = ("%d %.2f %.2f %.2f %.2f %.2f %.2f"):format(ex, r, gr, b, c[1], c[2], c[3]); P.curves = P.curves or {}; local cv = P.curves[key]
      if not cv then
        pcall(function()
          cv = _G.C_CurveUtil.CreateColorCurve(); if _G.Enum and Enum.LuaCurveType and Enum.LuaCurveType.Step and cv.SetType then cv:SetType(Enum.LuaCurveType.Step) end
          cv:AddPoint(0, _G.CreateColor(c[1], c[2], c[3], 1)); cv:AddPoint(ex / 100, _G.CreateColor(r, gr, b, 1)); P.curves[key] = cv
        end)
      end
      if cv then pcall(function() f.hp:GetStatusBarTexture():SetVertexColor(_G.UnitHealthPercent(unit, true, cv):GetRGB()) end) end
    end
  end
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
-- your interrupt: the first one you know. true = ready, false = not yet, nil = none or the game does not say
local KICKS = { ROGUE = { "Kick" }, WARRIOR = { "Pummel", "Shield Bash" }, MAGE = { "Counterspell" }, SHAMAN = { "Wind Shear", "Earth Shock" }, PRIEST = { "Silence" }, WARLOCK = { "Spell Lock" }, DRUID = { "Skull Bash", "Bash", "Feral Charge" }, PALADIN = { "Rebuke", "Hammer of Justice" }, HUNTER = { "Counter Shot", "Silencing Shot" } }
local function kickReady()
  local _, c = A.Safe(_G.UnitClass, "player")
  for _, s in ipairs(KICKS[c or ""] or {}) do if ns.State.Knows(s) then
    local st, du = A.Safe(A.Old and A.Old.GetSpellCooldown, s); st, du = num(st), num(du); if not (st and du) then return nil end
    return du <= 1.5 or st + du <= A.Now()
  end end
end
local function castDone(f) f.kick:Hide(); f.cast:Hide(); f.cast:SetScript("OnUpdate", nil); f.cicon:Hide(); f.shield:Hide(); f.ctext:SetText(""); f.ctime:SetText(""); f.casting = nil end
local function paintCast(f, unit)
  if g("ps_cast") == false then castDone(f); return end
  local name, _, icon, st, en, _, _, notInt = A.Safe(_G.UnitCastingInfo, unit)
  local channel
  if type(name) == "nil" then name, _, icon, st, en, _, notInt = A.Safe(_G.UnitChannelInfo, unit); channel = type(name) ~= "nil" end
  if type(name) == "nil" then castDone(f); return end
  local s, e = num(st), num(en)
  f.cast:Show(); f.casting = true
  local yes, no = g("ps_col_cast") or { 1, .8, .2 }, g("ps_col_nocast") or { .6, .6, .65 }
  local ready = g("ps_kick") ~= false and kickReady(); if ready then yes = g("ps_col_kick") or { .3, .9, .4 } end
  if secret(notInt) then      -- the game hides whether it can be stopped: it picks the colour and the shield itself
    f.cast:SetStatusBarColor(yes[1], yes[2], yes[3]); f.shield:Show(); f.shield:SetAlpha(0)
    pcall(function() f.cast:GetStatusBarTexture():SetVertexColor(_G.C_CurveUtil.EvaluateColorFromBoolean(notInt, _G.CreateColor(no[1], no[2], no[3], 1), _G.CreateColor(yes[1], yes[2], yes[3], 1)):GetRGB()) end)
    if g("ps_shield") ~= false and f.shield.SetAlphaFromBoolean then pcall(f.shield.SetAlphaFromBoolean, f.shield, notInt, 1, 0) end
  else
    local interruptible = notInt ~= true; local c = interruptible and yes or no
    f.cast:SetStatusBarColor(c[1], c[2], c[3]); f.shield:SetAlpha(1); f.shield:SetShown(not interruptible and g("ps_shield") ~= false)
  end
  if g("ps_ctext") ~= false then pcall(f.ctext.SetText, f.ctext, name) else f.ctext:SetText("") end
  if g("ps_cicon") ~= false and type(icon) ~= "nil" then pcall(f.cicon.SetTexture, f.cicon, icon); f.cicon:Show() else f.cicon:Hide() end
  if s and e and e > s then
    f.cast:SetMinMaxValues(s, e)
    f.cast:SetScript("OnUpdate", function(self)    -- runs only while this plate is casting
      local now = (_G.GetTime and GetTime() or 0) * 1000
      if now >= e + 200 then castDone(f); return end
      self:SetValue(channel and (s + e - now) or now)
      if g("ps_ctime") ~= false then local left = (e - now) / 1000; f.ctime:SetText(left > 0 and ("%.1f"):format(left) or "") end
    end)
  else      -- hidden times: the game runs the bar from its own timer
    local fn = channel and _G.UnitChannelDuration or _G.UnitCastingDuration; local du = fn and A.Safe(fn, unit); local dir = _G.Enum and _G.Enum.StatusBarTimerDirection
    f.cast:SetScript("OnUpdate", nil); f.ctime:SetText("")
    if du and f.cast.SetTimerDuration and pcall(f.cast.SetTimerDuration, f.cast, du, _G.Enum.StatusBarInterpolation and _G.Enum.StatusBarInterpolation.Immediate or 0, dir and (channel and dir.RemainingTime or dir.ElapsedTime) or 0) then
      if g("ps_ctime") ~= false then local t = 0; f.cast:SetScript("OnUpdate", function(_, el) t = t + (el or 0); if t < .1 then return end t = 0; pcall(function() f.ctime:SetText(("%.1f"):format(du:GetRemainingDuration())) end) end) end
    else f.cast:SetMinMaxValues(0, 1); f.cast:SetValue(1) end
  end
end

-- ---------- your debuffs on it ----------
local function paintDebuffs(f, unit)
  local n = 0; local C = _G.C_UnitAuras
  if g("ps_deb") ~= false and C and C.GetAuraDataByIndex then
    local max = math.min(DEBS, tonumber(g("ps_debmax")) or 5)
    for i = 1, max do
      local ok, a = pcall(C.GetAuraDataByIndex, unit, i, "HARMFUL|PLAYER"); if not ok or type(a) ~= "table" then break end
      n = n + 1; local d = f.deb[n]; local fresh = not d; if fresh then d = makeDebuff(f, n); local ds = tonumber(g("ps_debsize")) or 22; d:SetSize(ds, math.floor(ds * .72)); font(d.n, math.max(8, math.floor(ds * .5))) end
      pcall(d.ic.SetTexture, d.ic, a.icon)
      local id = a.auraInstanceID; if secret(id) then id = nil end
      if not (C.GetAuraApplicationDisplayCount and id and pcall(function() d.n:SetText(C.GetAuraApplicationDisplayCount(unit, id, 2, 99)) end)) then local k = num(a.applications); d.n:SetText(k and k > 1 and tostring(k) or "") end
      if d.cd then
        local done = false
        if C.GetAuraDuration and id and d.cd.SetCooldownFromDurationObject then done = pcall(function() d.cd:SetCooldownFromDurationObject(C.GetAuraDuration(unit, id)) end) end
        if not done then local ex, du = num(a.expirationTime), num(a.duration); if ex and du and du > 0 then d.cd:SetCooldown(ex - du, du) else pcall(d.cd.SetCooldown, d.cd, 0, 0) end end
        if d.cd.SetHideCountdownNumbers then d.cd:SetHideCountdownNumbers(g("ps_debtime") == false) end
      end
      d:Show()
    end
  end
  for i = n + 1, #f.deb do f.deb[i]:Hide() end
  f.nDeb = n; P.PlaceDebuffs(f)
end
function P.PlaceDebuffs(f)
  local n = f.nDeb or 0; if n == 0 then return end
  local ds = tonumber(g("ps_debsize")) or 22; local np = g("ps_npos") or "left"; local up = (np == "above" or np == "left") and g("ps_name") ~= false and (tonumber(g("ps_nsize")) or 11) + 6 or 4
  for i = 1, n do local d = f.deb[i]; d:ClearAllPoints(); if np == "left" or np == "barleft" then d:SetPoint("BOTTOMLEFT", f, "TOPLEFT", (i - 1) * (ds + 3), up) else d:SetPoint("BOTTOM", f, "TOP", (i - (n + 1) / 2) * (ds + 3), up) end end
end
local function paintCombo(f, tgt)
  local n = 0
  if tgt and g("ps_combo") ~= false then
    local _, c = A.Safe(_G.UnitClass, "player")
    if c == "ROGUE" or c == "DRUID" then n = num(A.Safe(_G.GetComboPoints, "player", "target")) or num(A.Safe(_G.UnitPower, "player", 4)) or 0 end
  end
  for i, t in ipairs(f.cp) do t:SetShown(n > 0 and i <= n); if i <= n then if n >= 5 then t:SetVertexColor(1, .35, .25) else t:SetVertexColor(1, .82, .25) end end end
end

-- ---------- fading the plate addon's own parts (Replace mode) ----------
local function fadeTheirs(plate)
  if (g("ps_mode") or "replace") ~= "replace" then return end
  local list = hidden[plate] or {}
  local function take(o)
    if type(o) ~= "table" or not o.SetAlpha or o == frames[plate] or o.am5plate then return end
    for _, e in ipairs(list) do if e[1] == o then local ok, a = pcall(o.GetAlpha, o); if ok and num(a) ~= 0 then pcall(o.SetAlpha, o, 0) end return end end
    local ok, a = pcall(o.GetAlpha, o); a = ok and num(a) or 1; list[#list + 1] = { o, a > 0 and a or 1 }; pcall(o.SetAlpha, o, 0)
  end
  pcall(function() take(plate.UnitFrame) end); pcall(function() take(plate.unitFrame) end); pcall(function() local pn = plate:GetName(); take(pn and _G[pn .. "PlaterUnitFrame"]) end)
  pcall(function() for _, ch in ipairs({ plate:GetChildren() }) do if ch.unit ~= nil or ch.nameplate ~= nil then take(ch) end end end)      -- a plate another addon hung on it (not Mentor's own icons)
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
  if not d and not f.isT and A.Yes(_G.UnitExists, "target") then base = base * (tonumber(g("ps_others")) or .8) end      -- you have a target: the others step back a little
  f:SetAlpha(d and math.min(base, tonumber(g("ps_dimalpha")) or .35) or base)
end
local dimTick
local function dimAll() for _, f in pairs(frames) do if f.unit then paintDim(f, f.unit) end end end
local function dimWatch(on)      -- a light check twice a second, only while you are in a fight and the dim is on
  if dimTick then pcall(dimTick.Cancel, dimTick); dimTick = nil end
  if on and g("ps_dim") ~= false and _G.C_Timer and _G.C_Timer.NewTicker then dimTick = _G.C_Timer.NewTicker(.5, dimAll) end
  dimAll()
end
function P.IsTarget(plate) local t = _G.C_NamePlate and A.Yes(_G.UnitExists, "target") and plateOf("target"); return t ~= nil and t == plate end
function P.Paint(plate, unit)
  local f = frames[plate]; if not f then return end
  f.unit = unit; f.isT = P.IsTarget(plate); paintDim(f, unit)
  paintHealth(f, unit); paintName(f, unit); paintBadge(f, unit); paintMark(f, unit); paintCast(f, unit); paintDebuffs(f, unit); P.Target(f)
end
-- the look of the plate you have targeted (and of the others while you have a target)
function P.Target(f)
  local tgt = f.isT == true; local big = tgt and g("ps_target") ~= false
  f:SetScale((tonumber(g("ps_scale")) or 1) * (f.k or 1) * (big and (tonumber(g("ps_tscale")) or 1.15) or 1))
  paintCombo(f, tgt)
  local c = g("ps_col_target"); if type(c) ~= "table" then c = { 1, 1, 1 } end
  local arrows = tgt and g("ps_arrows") ~= false; f.aL:SetShown(arrows); f.aR:SetShown(arrows); f.aL:SetTextColor(c[1], c[2], c[3]); f.aR:SetTextColor(c[1], c[2], c[3])
  local gl = tgt and g("ps_glow") ~= false; f.glow:SetShown(gl); f.glow2:SetShown(gl)
  if gl and ns.Window then
    local w, h = tonumber(g("ps_w")) or 128, tonumber(g("ps_h")) or 13
    f.glow:ClearAllPoints(); f.glow:SetPoint("BOTTOMLEFT", f, "TOPLEFT", -2, 0); f.glow:SetSize(w + 4, 5); ns.Window.Grad(f.glow, "V", c[1], c[2], c[3], .3, c[1], c[2], c[3], 0)
    f.glow2:ClearAllPoints(); f.glow2:SetPoint("TOPLEFT", f, "BOTTOMLEFT", -2, 0); f.glow2:SetSize(w + 4, 8); ns.Window.Grad(f.glow2, "V", c[1], c[2], c[3], 0, c[1], c[2], c[3], .55)
  end
  local bw = (g("ps_border") == "thick") and 2 or ((g("ps_border") == "thin") and 1 or 0)
  for _, t in ipairs(f.bd) do if big then t:SetVertexColor(c[1], c[2], c[3], 1) else t:SetVertexColor(0, 0, 0, 1) end t:SetShown(bw > 0) end
end
function P.Apply(unit)
  local plate = plateOf(unit); if not plate then return end
  if not wanted(unit) then release(plate); return end
  local f = frames[plate]
  if not f then f = build(); frames[plate] = f end
  -- it hangs on the game's plate, so it comes, goes and fades with it; its size follows your interface, not the camera
  if f.SetParent then f:SetParent(plate) end
  if f.SetIgnoreParentScale then f:SetIgnoreParentScale(true); f.k = num(A.Safe(UIParent.GetEffectiveScale, UIParent)) or 1 else f.k = 1 end
  P.Style(f)
  f:ClearAllPoints(); f:SetPoint("CENTER", plate, "CENTER", tonumber(g("ps_x")) or 0, tonumber(g("ps_y")) or 0)
  f:Show(); fadeTheirs(plate)
  P.Paint(plate, unit)
end
-- for Mentor's other marks: the name text and the health bar of our plate, when ours is the one on screen
function P.NameOf(plate) local f = active and frames[plate]; return f and g("ps_name") ~= false and f.name or nil end
function P.BarOf(plate) local f = active and frames[plate]; return f and f.hp or nil end
function P.Refresh()
  if not active then return end
  for plate, f in pairs(frames) do f.casting = nil end
  local list = _G.C_NamePlate and A.Safe(_G.C_NamePlate.GetNamePlates)
  if type(list) == "table" then for _, p in ipairs(list) do local unit = p.namePlateUnitToken or (p.UnitFrame and p.UnitFrame.unit); if unit then P.Apply(unit) end end end
end
local function onEvent(ev, unit)
  if ev == "NAME_PLATE_UNIT_ADDED" then
    P.Apply(unit)      -- the game and other addons build their part of the plate in the same moment, some a little later: look again
    local function again() local p = plateOf(unit); if p and frames[p] then fadeTheirs(p) end end
    if g("ps_mode") ~= "beside" and _G.C_Timer then _G.C_Timer.After(0, again); _G.C_Timer.After(.2, again) end
    return
  end
  if ev == "NAME_PLATE_UNIT_REMOVED" then local p = plateOf(unit); if p then release(p) end return end
  if ev == "RAID_TARGET_UPDATE" then for _, f in pairs(frames) do if f.unit then paintMark(f, f.unit) end end return end
  if ev == "PLAYER_TARGET_CHANGED" then for p, f in pairs(frames) do if f.unit then f.isT = P.IsTarget(p); paintDim(f, f.unit); P.Target(f) end end return end
  if ev == "UNIT_POWER_UPDATE" then if unit == "player" then for _, f in pairs(frames) do if f.isT then paintCombo(f, true) end end end return end
  if ev == "PLAYER_REGEN_DISABLED" then dimWatch(true); return end
  if ev == "PLAYER_REGEN_ENABLED" then dimWatch(false); return end
  if type(unit) ~= "string" or not unit:find("^nameplate") then return end
  if type(unit) ~= "string" or not unit:find("^nameplate") then return end      -- the same creature also reports as "target" and so on: once is enough
  local plate = plateOf(unit); local f = plate and frames[plate]; if not f then return end
  -- only the part that changed is drawn again
  if ev == "UNIT_HEALTH" or ev == "UNIT_MAXHEALTH" or ev == "UNIT_THREAT_LIST_UPDATE" then paintHealth(f, unit)
  elseif ev == "UNIT_AURA" then paintDebuffs(f, unit)
  elseif ev:find("^UNIT_SPELLCAST") then paintCast(f, unit)
  elseif ev == "UNIT_NAME_UPDATE" then paintName(f, unit)
  elseif ev == "UNIT_FACTION" then P.Apply(unit)
  else paintDim(f, unit); paintHealth(f, unit); fadeTheirs(plate) end
end
local EVENTS = { "NAME_PLATE_UNIT_ADDED", "NAME_PLATE_UNIT_REMOVED", "UNIT_HEALTH", "UNIT_MAXHEALTH", "UNIT_THREAT_LIST_UPDATE", "UNIT_NAME_UPDATE", "RAID_TARGET_UPDATE", "PLAYER_TARGET_CHANGED",
  "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_INTERRUPTED", "UNIT_SPELLCAST_DELAYED", "UNIT_SPELLCAST_CHANNEL_START", "UNIT_SPELLCAST_CHANNEL_STOP",
  "UNIT_SPELLCAST_INTERRUPTIBLE", "UNIT_SPELLCAST_NOT_INTERRUPTIBLE", "UNIT_FLAGS", "UNIT_AURA", "UNIT_FACTION", "UNIT_POWER_UPDATE", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED" }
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
    if not tostring(key):find("^ps_") or P.batch then return end
    if key == "ps_look" then local cur = g("ps_look"); for _, l in ipairs(P.LOOKS) do if l[1] == cur and g("ps_w") ~= l[4].ps_w then P.Look(cur) end end end
    if key == "ps_mode" then for plate in pairs(hidden) do giveBack(plate) end end
    P.Apply_(); if active then P.Refresh(); if key == "ps_dim" or key == "ps_dimalpha" then dimWatch(A.InCombat()) end end
    if ns.Preview and ns.Preview.Refresh then ns.Preview.Refresh() end
  end)
  P.Apply_()
end
function P.Status()
  local n, nd = 0, 0; for _, f in pairs(frames) do n = n + 1; if f.dimmed then nd = nd + 1 end end
  local dimLine = ("\ncombat dim: %s | faint level %s | you are %s | plates faint now %d | watching %s"):format(tostring(g("ps_dim") ~= false), tostring(g("ps_dimalpha") or .35), A.InCombat() and "in a fight" or "not in a fight", nd, dimTick and "yes" or "no")
  return ("plate style: %s | mode %s | plates drawn now %d | enemies %s, friendly players %s | colour %s | cast bar %s"):format(active and "listening" or "off", tostring(g("ps_mode") or "replace"), n, tostring(g("ps_enemy") ~= false), tostring(g("ps_friends") == true), tostring(g("ps_color") or "reaction"), tostring(g("ps_cast") ~= false)) .. dimLine
end

-- ---------- samples: real plates with made-up creatures, drawn by the code above ----------
local function sample(host, i, o)
  host.am5plates = host.am5plates or {}; local f = host.am5plates[i]
  if not f then f = build(); f:SetParent(host); host.am5plates[i] = f end
  f.k = 1; P.Style(f); f.isT = o.target; f:SetFrameStrata(host:GetFrameStrata() or "HIGH"); local lv = (tonumber(host:GetFrameLevel()) or 1) + 5
  f:SetFrameLevel(lv); f.hp:SetFrameLevel(lv + 1); f.cast:SetFrameLevel(lv + 1); f.text:SetFrameLevel(lv + 4); for _, d in ipairs(f.deb) do d:SetFrameLevel(lv + 3) end
  f.hp:SetMinMaxValues(0, 100); f.hp:SetValue(o.hp); local ex = tonumber(g("ps_exec")) or 0; local c = o.c; if ex > 0 and o.hp < ex then c = g("ps_col_exec") or { 1, .35, .95 } end
  if g("ps_color") == "custom" and type(g("ps_col_custom")) == "table" then c = g("ps_col_custom") end
  f.hp:SetStatusBarColor(c[1], c[2], c[3]); local m = g("ps_hptext") or "none"; f.hpt:SetText(m == "percent" and o.hp .. "%" or m == "value" and "1.8k" or m == "both" and "1.8k  " .. o.hp .. "%" or ""); f.hpt:Show()
  f.name:SetText((g("ps_level") ~= false and "|cffffd100" .. o.lv .. "|r " or "") .. o.name); f.name:SetTextColor(1, 1, 1); f.name:SetShown(g("ps_name") ~= false)
  f.badge:SetText(g("ps_badge") ~= false and o.badge or ""); f.badge:SetTextColor(1, .82, .2)
  if o.mark and g("ps_mark") ~= false and _G.SetRaidTargetIconTexture then _G.SetRaidTargetIconTexture(f.mark, o.mark); f.mark:Show() else f.mark:Hide() end
  f.nDeb = 0
  for k, tex in ipairs(g("ps_deb") ~= false and o.deb or {}) do if k <= (tonumber(g("ps_debmax")) or 5) then local d = f.deb[k] or makeDebuff(f, k); local ds = tonumber(g("ps_debsize")) or 22; d:SetSize(ds, math.floor(ds * .72)); d.ic:SetTexture("Interface\\Icons\\" .. tex); d.n:SetText(""); d:Show(); f.nDeb = k end end
  for k = f.nDeb + 1, #f.deb do f.deb[k]:Hide() end
  P.PlaceDebuffs(f)
  if o.cast and g("ps_cast") ~= false then
    local y = g("ps_kick") ~= false and (g("ps_col_kick") or { .3, .9, .4 }) or g("ps_col_cast") or { 1, .8, .2 }; f.cast:SetMinMaxValues(0, 1); f.cast:SetValue(.6); f.cast:SetStatusBarColor(y[1], y[2], y[3]); f.cast:Show()
    f.ctext:SetText(g("ps_ctext") ~= false and o.cast or ""); f.ctime:SetText(g("ps_ctime") ~= false and "1.2" or ""); f.cicon:SetTexture("Interface\\Icons\\Spell_Fire_FlameBolt"); f.cicon:SetShown(g("ps_cicon") ~= false); f.shield:Hide()
  else castDone(f) end
  P.Target(f); f:SetAlpha((tonumber(g("ps_alpha")) or 1) * (o.target and 1 or o.calm and g("ps_dim") ~= false and (tonumber(g("ps_dimalpha")) or .35) or tonumber(g("ps_others")) or .8))
  f:Show(); return f
end
local SAMPLES = {
  { name = "Defias Pillager", lv = 41, hp = 72, c = { .95, .25, .22 }, deb = { "Spell_Shadow_AbominationExplosion", "Spell_Shadow_CurseOfSargeras", "Spell_Fire_Immolation" }, cast = "Fireball", target = true, mark = 8 },
  { name = "Murloc Oracle", lv = 42, hp = 16, c = { .95, .25, .22 }, deb = { "Spell_Shadow_AbominationExplosion" }, badge = "+" },
  { name = "Young Goretusk", lv = 40, hp = 100, c = { 1, .85, .25 }, calm = true },
}
function P.Samples(host, x, y, only)      -- -> width, height used
  local w, h = tonumber(g("ps_w")) or 128, tonumber(g("ps_h")) or 13; local sc = tonumber(g("ps_scale")) or 1
  local step = h + (tonumber(g("ps_nsize")) or 11) + (tonumber(g("ps_ch")) or 10) + math.floor((tonumber(g("ps_debsize")) or 22) * .72) + 24
  for i, o in ipairs(SAMPLES) do if not only or i <= only then local f = sample(host, i, o); f:ClearAllPoints(); local k = (tonumber(f:GetScale()) or 1); f:SetPoint("TOP", host, "TOPLEFT", (x + 30 + w * sc / 2) / k, -(y + 44 + (i - 1) * step * sc) / k) end end
  return w * sc + 80, (only or #SAMPLES) * step * sc + 4
end
function P.Preview()
  ns.Preview.Show("nameplates", "Plates preview", function(p)
    local host = p.f.body; local w, h = P.Samples(host, 0, 0)
    p:Box(0, 0, math.max(220, w), h, .13, .15, .13, .96)
  end)
end

-- ---------- the looks, and the window that switches over ----------
P.LOOKS = {
  { "mentor", "Mentor", "Name on top, your debuffs over it, percent on the bar.", { ps_w = 128, ps_h = 13, ps_tex = "flat", ps_gloss = true, ps_border = "thin", ps_npos = "left", ps_nsize = 11, ps_outline = "outline", ps_hptext = "percent", ps_ch = 10, ps_debsize = 22, ps_arrows = true, ps_glow = true, ps_font = "mentor" } },
  { "bar", "Bold", "A tall bar with the name inside it. Easy to read from far.", { ps_w = 150, ps_h = 20, ps_tex = "flat", ps_gloss = true, ps_border = "thin", ps_npos = "barleft", ps_nsize = 11, ps_outline = "outline", ps_hptext = "percent", ps_ch = 13, ps_debsize = 24, ps_arrows = true, ps_glow = true, ps_font = "mentor" } },
  { "slim", "Slim", "A thin line: the most room on your screen.", { ps_w = 110, ps_h = 6, ps_tex = "flat", ps_gloss = false, ps_border = "thin", ps_npos = "above", ps_nsize = 10, ps_outline = "outline", ps_hptext = "none", ps_ch = 6, ps_debsize = 18, ps_arrows = false, ps_glow = true, ps_font = "mentor" } },
  { "classic", "Classic", "Close to the game: its font and its bar.", { ps_w = 120, ps_h = 11, ps_tex = "blizzard", ps_gloss = false, ps_border = "thick", ps_npos = "above", ps_nsize = 11, ps_outline = "outline", ps_hptext = "none", ps_ch = 10, ps_debsize = 20, ps_arrows = false, ps_glow = false, ps_font = "game" } },
}
function P.Look(k) for _, l in ipairs(P.LOOKS) do if l[1] == k then P.batch = true; for s, v in pairs(l[4]) do S.Set("nameplates", s, v) end P.batch = nil; S.Set("nameplates", "ps_look", k) end end end
local RIVALS = { "Plater", "Platynator", "EllesmereUINameplates", "TidyPlates_ThreatPlates", "Kui_Nameplates", "KuiNameplates", "NeatPlates", "BetterBlizzPlates", "TidyPlates", "TurboPlates" }
function P.Rivals() local l = {}; for _, n in ipairs(RIVALS) do if A.AddonLoaded(n) then l[#l + 1] = n end end return l end
local function addonSet(n, on) local C = _G.C_AddOns or {}; local fn = on and (C.EnableAddOn or _G.EnableAddOn) or (C.DisableAddOn or _G.DisableAddOn); return fn and pcall(fn, n) end
local function offList() AzerothMentor5DB.m = AzerothMentor5DB.m or {}; AzerothMentor5DB.m.plateOff = AzerothMentor5DB.m.plateOff or {}; return AzerothMentor5DB.m.plateOff end
local sw
function P.Setup()
  local W = ns.Window
  if not sw then
    sw = W.New({ key = "platesetup", title = "Nameplates", w = 420, h = 430 })
    local b = sw.body; sw.looks = {}
    for i, l in ipairs(P.LOOKS) do
      local x = W.Button(b, l[2], function() P.Look(l[1]); P.Setup() end, 92, 24); x.noIcon = true; x:SetPoint("TOPLEFT", (i - 1) * 97, 0); W.Tip(x, l[2], l[3], "ANCHOR_TOP"); x.key = l[1]; sw.looks[i] = x
    end
    sw.stage = CreateFrame("Frame", nil, b); sw.stage:SetPoint("TOPLEFT", 0, -32); sw.stage:SetPoint("TOPRIGHT", 0, -32); sw.stage:SetHeight(230); sw.stage.bg = sw.stage:CreateTexture(nil, "BACKGROUND"); sw.stage.bg:SetAllPoints(); W.Grad(sw.stage.bg, "V", .10, .13, .10, 1, .19, .23, .22, 1)
    sw.t = W.text(b, "GameFontHighlightSmall", "text"); sw.t:SetJustifyH("LEFT"); sw.t:SetWidth(396); sw.t:SetWordWrap(true)
    sw.on = W.Button(b, "Use", function() local on = g("ps_on") == true; if not on then S.Set("nameplates", "ps_mode", "replace") end S.Set("nameplates", "ps_on", not on); P.Setup() end, 120, 26); sw.on.noIcon = true
    sw.off = W.Button(b, "", function()
      if A.InCombat() then return end
      local l = offList(); local r = P.Rivals()
      if sw.undo then for n in pairs(l) do addonSet(n, true); l[n] = nil end S.Set("nameplates", "ps_on", false)
      else for _, n in ipairs(r) do if addonSet(n, false) then l[n] = true end end S.Set("nameplates", "ps_mode", "replace"); S.Set("nameplates", "ps_on", true) end
      P.Setup()
    end, 180, 26); sw.off.noIcon = true
    sw.more = W.Button(b, "Settings", function() ns.Shell.OpenModule("nameplates") end, 80, 26); sw.more.noIcon = true
  end
  for _, x in ipairs(sw.looks) do x:SetSelected(x.key == (g("ps_look") or "mentor")) end
  local _, h = P.Samples(sw.stage, 90, 0); sw.stage:SetHeight(h)
  local r, l, off = P.Rivals(), offList(), {}; for n in pairs(l) do off[#off + 1] = n end table.sort(off)
  local on = g("ps_on") == true; local pend = {}; for _, n in ipairs(r) do if l[n] then pend[#pend + 1] = n end end
  sw.undo = #off > 0
  sw.t:ClearAllPoints(); sw.t:SetPoint("TOPLEFT", 2, -(h + 42))
  sw.t:SetText(#pend > 0 and (table.concat(pend, ", ") .. " is switched off from your next reload. Until then Mentor's plates cover it.") or #r > 0 and (table.concat(r, ", ") .. " is on. Mentor can draw over it, or switch it off for you.") or on and "Mentor draws your nameplates." or "No other nameplate addon is on.")
  sw.on:SetLabel(on and "On" or "Turn on"); sw.on:SetSelected(on); sw.on:ClearAllPoints(); sw.on:SetPoint("TOPLEFT", 0, -(h + 74))
  sw.off:SetShown(#r > 0 or #off > 0); sw.off:SetLabel(sw.undo and ("Back to " .. off[1]) or ("Switch from " .. tostring(r[1]))); sw.off:ClearAllPoints(); sw.off:SetPoint("LEFT", sw.on, "RIGHT", 6, 0)
  W.Tip(sw.off, sw.undo and "Back" or "Switch", sw.undo and "Turns that addon on again and Mentor's plates off. It is back after a reload." or "Turns Mentor's plates on and the other addon off for this character. Its settings stay. You can go back with the same button.", "ANCHOR_TOP")
  sw.more:ClearAllPoints(); sw.more:SetPoint("LEFT", sw.off:IsShown() and sw.off or sw.on, "RIGHT", 6, 0)
  sw.fullH = h + 74 + 26 + 44; sw:Apply(); sw:Show(); sw:Raise()
end

S.Define("nameplates", {
  { key = "ps_on", default = false, kind = "check", label = "Plates", tip = "Mentor draws the nameplates of enemies: health, name and level, your debuffs, casts, threat, your target. No other nameplate addon is needed. Use the Plates button on this page to pick a look and switch over.", tab = "Plates", preview = true },
  { key = "ps_look", default = "mentor", kind = "choice", label = "Look", tip = "A starting point. Everything below can still be changed.", choices = { { "mentor", "Mentor" }, { "bar", "Bold" }, { "slim", "Slim" }, { "classic", "Classic" } }, tab = "Plates", preview = true },
  { key = "ps_mode", default = "replace", kind = "choice", label = "Mode", tip = "Beside: keep the plate your plate addon draws (Plater, EllesmereUI, Platynator, the game's own) and add Mentor's next to it. Replace: fade that plate's own parts while Mentor's is shown; they come back when you turn this off.", choices = { { "beside", "Beside" }, { "replace", "Replace" } }, tab = "Plates", preview = true },
  { key = "ps_enemy", default = true, kind = "check", label = "Enemies", tip = "Draw on enemy plates.", tab = "Plates", preview = true },
  { key = "ps_friends", default = false, kind = "check", label = "Friendly players", tip = "Also draw on friendly player plates.", tab = "Plates", preview = true },
  { key = "ps_target", default = true, kind = "check", label = "Target bigger", tip = "Your target's plate is larger and has an edge in the target colour.", tab = "Target", preview = true },
  { key = "ps_tscale", default = 1.15, kind = "slider", min = 1, max = 1.6, step = .05, label = "How big", tip = "Size of your target's plate against the others.", tab = "Target", preview = true },
  { key = "ps_arrows", default = true, kind = "check", label = "Arrows", tip = "An arrow on each side of your target's plate.", tab = "Target", preview = true },
  { key = "ps_glow", default = true, kind = "check", label = "Glow", tip = "A soft light over and under your target's bar.", tab = "Target", preview = true },
  { key = "ps_col_target", default = { 1, 1, 1 }, kind = "color", label = "Colour", tip = "The edge, arrows and glow of your target.", tab = "Target", preview = true },
  { key = "ps_others", default = .8, kind = "slider", min = .2, max = 1, step = .05, label = "Others", tip = "How solid the other plates are while you have a target.", tab = "Target", preview = true },
  { key = "ps_combo", default = true, kind = "check", class = { ROGUE = true, DRUID = true }, label = "Combo", tip = "Your combo points under your target's bar.", tab = "Target", preview = true },
  { key = "ps_deb", default = true, kind = "check", label = "Debuffs", tip = "Your own debuffs over the plate, with the time left.", tab = "Debuffs", preview = true },
  { key = "ps_debsize", default = 22, kind = "slider", min = 12, max = 40, step = 1, label = "Size", tip = "How big the debuff pictures are.", tab = "Debuffs", preview = true },
  { key = "ps_debmax", default = 5, kind = "slider", min = 1, max = 8, step = 1, label = "Most", tip = "How many are shown at most.", tab = "Debuffs", preview = true },
  { key = "ps_debtime", default = true, kind = "check", label = "Seconds", tip = "The seconds left as a number on the picture.", tab = "Debuffs", preview = true },
  { key = "ps_x", default = 0, kind = "slider", min = -60, max = 60, step = 1, label = "Move sideways", tip = "Nudge the whole plate left or right.", tab = "Plates", preview = true },
  { key = "ps_y", default = 0, kind = "slider", min = -40, max = 60, step = 1, label = "Move up or down", tip = "Nudge the whole plate up or down.", tab = "Plates", preview = true },
  { key = "ps_scale", default = 1, kind = "slider", min = .6, max = 1.6, step = .1, label = "Scale", tip = "Size of the whole plate.", tab = "Plates", preview = true },
  { key = "ps_alpha", default = 1, kind = "slider", min = .3, max = 1, step = .1, label = "See-through", tip = "1 is solid, lower is fainter.", tab = "Plates", preview = true },
  { key = "ps_dim", default = true, kind = "check", label = "Combat dim", tip = "While you are in a fight, creatures that are NOT in the fight are drawn faint, so you can see which ones a stray hit would pull. Out of a fight every plate is solid.", tab = "Plates", preview = true },
  { key = "ps_dimalpha", default = .35, kind = "slider", min = .1, max = .9, step = .05, label = "Dim level", tip = "How faint a creature outside your fight is drawn. Lower is fainter.", tab = "Plates", preview = true },
  { key = "ps_w", default = 128, kind = "slider", min = 50, max = 240, step = 2, label = "Width", tip = "Width of the health bar.", tab = "Health bar", preview = true },
  { key = "ps_h", default = 13, kind = "slider", min = 3, max = 30, step = 1, label = "Height", tip = "Height of the health bar.", tab = "Health bar", preview = true },
  { key = "ps_tex", default = "flat", kind = "choice", label = "Texture", tip = "The look of the bar fill.", choices = { { "flat", "Flat" }, { "blizzard", "Game" }, { "smooth", "Smooth" } }, tab = "Health bar", preview = true },
  { key = "ps_color", default = "smart", kind = "choice", label = "Colour", tip = "Smart: players in their class colour; in a group a fighting creature shows threat for your role (calm, close, wrong); everything else by reaction. Reaction: red enemies, yellow neutral, green friendly. Class: players take their class colour. Threat: red when it targets you, orange and yellow when it is close to. Custom: one colour.", choices = { { "smart", "Smart" }, { "reaction", "Reaction" }, { "class", "Class" }, { "threat", "Threat" }, { "custom", "Custom" } }, tab = "Health bar", preview = true },
  { key = "ps_col_custom", default = { .85, .2, .2 }, kind = "color", label = "Custom colour", tip = "Used when Colour is Custom.", tab = "Health bar", preview = true },
  { key = "ps_col_calm", default = { .55, .6, .7 }, kind = "color", label = "Calm colour", tip = "The bar colour in Threat mode when the enemy is not after you.", tab = "Health bar", preview = true },
  { key = "ps_col_good", default = { .25, .75, .95 }, kind = "color", label = "Calm", tip = "Smart colour, in a group: as it should be. You are the tank and hold it, or you are not and somebody else does.", tab = "Health bar", preview = true },
  { key = "ps_col_warn", default = { 1, .6, .1 }, kind = "color", label = "Close", tip = "Smart colour, in a group: it is about to change.", tab = "Health bar", preview = true },
  { key = "ps_col_bad", default = { .95, .2, .2 }, kind = "color", label = "Wrong", tip = "Smart colour, in a group: a tank lost it, or it is on you and you are not the tank.", tab = "Health bar", preview = true },
  { key = "ps_tapped", default = true, kind = "check", label = "Tapped", tip = "Gray when somebody else hit it first: no experience or loot for you.", tab = "Health bar", preview = true },
  { key = "ps_exec", default = 0, kind = "slider", min = 0, max = 50, step = 1, label = "Low health", tip = "Below this percent the bar changes colour and a thin line marks the spot (Execute, Drain Soul, Hammer of Wrath...). 0 is off.", tab = "Health bar", preview = true },
  { key = "ps_execline", default = true, kind = "check", label = "Line", tip = "The thin line at that percent.", tab = "Health bar", preview = true },
  { key = "ps_col_exec", default = { 1, .35, .95 }, kind = "color", label = "Low colour", tip = "The bar below that percent.", tab = "Health bar", preview = true },
  { key = "ps_gloss", default = true, kind = "check", label = "Shine", tip = "A soft light on the top half of the bar.", tab = "Health bar", preview = true },
  { key = "ps_border", default = "thin", kind = "choice", label = "Border", tip = "A dark frame round the bar.", choices = { { "none", "None" }, { "thin", "Thin" }, { "thick", "Thick" } }, tab = "Health bar", preview = true },
  { key = "ps_hptext", default = "percent", kind = "choice", label = "Health text", tip = "Numbers on the bar. In combat the game hides exact health: you may only get the percent.", choices = { { "none", "None" }, { "percent", "Percent" }, { "value", "Value" }, { "both", "Both" } }, tab = "Health bar", preview = true },
  { key = "ps_name", default = true, kind = "check", label = "Name", tip = "Show the creature's name.", tab = "Name and level", preview = true },
  { key = "ps_level", default = true, kind = "check", label = "Level", tip = "Show its level before the name, coloured by how hard it is for you.", tab = "Name and level", preview = true },
  { key = "ps_badge", default = true, kind = "check", label = "Elite badge", tip = "A small + for elites, R for rares, R+ for rare elites and BOSS for world bosses.", tab = "Name and level", preview = true },
  { key = "ps_nsize", default = 11, kind = "slider", min = 7, max = 22, step = 1, label = "Text size", tip = "Size of the name and level.", tab = "Name and level", preview = true },
  { key = "ps_npos", default = "left", kind = "choice", label = "Place", tip = "Where the name sits.", choices = { { "left", "Left" }, { "above", "Above", "Interface\\Buttons\\Arrow-Up-Up" }, { "barleft", "On bar" }, { "inside", "Inside" }, { "below", "Below", "Interface\\Buttons\\Arrow-Down-Up" } }, tab = "Name and level", preview = true },
  { key = "ps_font", default = "mentor", kind = "choice", label = "Font", tip = "Mentor's font or the game's.", choices = { { "mentor", "Mentor" }, { "game", "Game" } }, tab = "Name and level", preview = true },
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
  { key = "ps_kick", default = true, kind = "check", label = "Interrupt", tip = "The bar has its own colour while your interrupt is ready.", tab = "Cast bar", preview = true },
  { key = "ps_col_kick", default = { .3, .9, .4 }, kind = "color", label = "Ready colour", tip = "A cast you can stop right now.", tab = "Cast bar", preview = true },
  { key = "ps_col_nocast", default = { .6, .6, .65 }, kind = "color", label = "No interrupt", tip = "Colour (no interrupt). Casts you cannot interrupt.", tab = "Cast bar", preview = true },
  { key = "ps_mark", default = true, kind = "check", label = "Raid mark", tip = "The skull, X, star and the other raid marks on the plate.", tab = "Icons", preview = true },
  { key = "ps_msize", default = 18, kind = "slider", min = 10, max = 40, step = 1, label = "Mark size", tip = "How big the raid mark is.", tab = "Icons", preview = true },
  { key = "ps_mpos", default = "left", kind = "choice", label = "Mark place", tip = "Where the raid mark sits.", choices = { { "left", "Left", "Interface\\Buttons\\UI-SpellbookIcon-PrevPage-Up" }, { "above", "Above", "Interface\\Buttons\\Arrow-Up-Up" }, { "right", "Right", "Interface\\Buttons\\UI-SpellbookIcon-NextPage-Up" } }, tab = "Icons", preview = true },
})
ns.Mark("World/PlateStyle")

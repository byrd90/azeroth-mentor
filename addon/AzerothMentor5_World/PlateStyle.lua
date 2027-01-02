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
-- every setting is read once and kept until one changes: a pack of creatures asks for dozens of them with every hit
local memo, NONE = {}, {}
local function g(k) local v = memo[k]; if v == nil then v = S.Get("nameplates", k); if v == nil then v = NONE end memo[k] = v end if v == NONE then return nil end return v end
S.OnChange("nameplates", "platememo", function() memo = {} end)
local units, gen, queue, bounds = {}, 1, {}, {}      -- unit -> our frame; counts up when a setting changes; plates waiting for their second half; stacking areas
local frames, pool, hidden = {}, {}, {}     -- plate -> our frame; spare frames; plate -> faded parts
local active = false
P.covered = setmetatable({}, { __mode = "k" })
local secret = function(v) return A.IsSecret and A.IsSecret(v) or false end
local TEX = { flat = "Interface\\Buttons\\WHITE8X8", blizzard = "Interface\\TargetingFrame\\UI-StatusBar", smooth = "Interface\\RaidFrame\\Raid-Bar-Hp-Fill", skill = "Interface\\PaperDollInfoFrame\\UI-Character-Skills-Bar" }
local function texOf() local t = g("ps_tex") or "flat"; return TEX[t] or type(t) == "string" and t:find("\\", 1, true) and t or TEX.flat end
local function col(k, r, gr, b) local c = g(k); if type(c) == "table" then return c[1], c[2], c[3] end return r, gr, b end
local OUT = { none = "", outline = "OUTLINE", thick = "THICKOUTLINE" }
local RT = "Interface\\TargetingFrame\\UI-RaidTargetingIcons"
local function num(v) local n = A.Num and A.Num(v); if n ~= nil then return n end if type(v) == "number" and not (A.IsSecret and A.IsSecret(v)) then return v end end
local function str(v) if A.Str then return A.Str(v) end if type(v) == "string" and not (A.IsSecret and A.IsSecret(v)) then return v end end

-- ---------- one plate frame ----------
local function edge(f, tex) local t = f:CreateTexture(nil, "BORDER"); t:SetTexture(tex); return t end
local DEBS = 12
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
  f.sub = f.text:CreateFontString(nil, "OVERLAY"); f.thr = f.text:CreateFontString(nil, "OVERLAY"); f.cls = f.text:CreateTexture(nil, "OVERLAY"); f.cls:Hide()
  f.pow = CreateFrame("StatusBar", nil, f); f.pow:SetFrameLevel(f:GetFrameLevel() + 1); f.pbg = f.pow:CreateTexture(nil, "BACKGROUND"); f.pbg:SetPoint("TOPLEFT", -1, 0); f.pbg:SetPoint("BOTTOMRIGHT", 1, -1); f.pbg:SetColorTexture(0, 0, 0, .85); f.pow:Hide()
  -- a soft light on the bar, the glow and the arrows of your target, the low health line, combo points
  f.gloss = f.hp:CreateTexture(nil, "OVERLAY", nil, 1); f.gloss:SetPoint("TOPLEFT"); f.gloss:SetPoint("TOPRIGHT")
  f.shade = f.hp:CreateTexture(nil, "OVERLAY", nil, 0); f.shade:SetAllPoints()
  f.glow = f:CreateTexture(nil, "BACKGROUND", nil, -4); f.glow2 = f:CreateTexture(nil, "BACKGROUND", nil, -4)
  f.aL = f.text:CreateFontString(nil, "OVERLAY"); f.aR = f.text:CreateFontString(nil, "OVERLAY")
  f.line = f.text:CreateTexture(nil, "ARTWORK"); f.line:SetColorTexture(1, 1, 1, .55); f.line:SetWidth(1)
  f.cp = {}; for i = 1, 5 do local t = f.text:CreateTexture(nil, "OVERLAY"); t:SetTexture("Interface\\AddOns\\AzerothMentor5\\Core\\mark.tga"); t:Hide(); f.cp[i] = t end
  f.kick = f.cast:CreateTexture(nil, "OVERLAY"); f.kick:SetPoint("TOPLEFT", f.cast, "BOTTOMLEFT", 0, 1); f.kick:SetPoint("TOPRIGHT", f.cast, "BOTTOMRIGHT", 0, 1); f.kick:SetHeight(3); f.kick:SetColorTexture(1, .2, .15, 1); f.kick:Hide()      -- the red line: this cast is aimed at you
  return f
end
-- part = the setting with this text's own font; "same" = the one picked for all text
local function font(fs, size, part)
  local v = part and g(part) or "same"; if v == "same" then v = g("ps_font") or "mentor" end
  local out = OUT[g("ps_outline") or "outline"] or "OUTLINE"; fs.am5keep = true
  if v ~= "game" and ns.Fonts and ns.Fonts.Set then ns.Fonts.Set(fs, v == "mentor" and "bold" or v, size, out) else fs:SetFont(_G.STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", size, out) end
  if fs.SetShadowOffset then if g("ps_shadow") == true then fs:SetShadowColor(0, 0, 0, .9); fs:SetShadowOffset(1, -1) else fs:SetShadowOffset(0, 0) end end
end
local function debSize() local ds = tonumber(g("ps_debsize")) or 22; return ds, g("ps_debshape") == "square" and ds or math.floor(ds * .72) end
local function styleDebuff(d)
  local ds, dh = debSize(); d:SetSize(ds, dh); if g("ps_debshape") == "square" then d.ic:SetTexCoord(.08, .92, .08, .92) else d.ic:SetTexCoord(.08, .92, .16, .84) end
  font(d.n, tonumber(g("ps_debstack")) or 11, "ps_hfont")
  local t = d.cd and d.cd.GetCountdownFontString and A.Safe(d.cd.GetCountdownFontString, d.cd); if type(t) == "table" and t.SetFont then pcall(font, t, tonumber(g("ps_debfont")) or 11, "ps_hfont") end
end
-- where the name sits. only = the plate is just a name, without a bar
local function placeName(f)
  local w = tonumber(g("ps_w")) or 128; local np = g("ps_npos") or "left"; local x, y = tonumber(g("ps_nx")) or 0, tonumber(g("ps_ny")) or 0; local full = g("ps_nfit") == "full"
  f.name:ClearAllPoints(); f.name:SetJustifyH("CENTER"); f.name:SetWordWrap(false)
  local function wide(v) f.name:SetWidth(full and 0 or math.max(20, v)) end
  if f.only then f.name:SetPoint("CENTER", f, "CENTER", x, y); f.name:SetWidth(0)
  elseif np == "inside" then f.name:SetPoint("CENTER", f, "CENTER", x, y); wide(w - 4)
  elseif np == "below" then f.name:SetPoint("TOP", f, "BOTTOM", x, y - 2); wide(w + 40)
  elseif np == "left" then f.name:SetPoint("BOTTOMLEFT", f, "TOPLEFT", x, y + 2); wide(w + 10); f.name:SetJustifyH("LEFT")
  elseif np == "barleft" then f.name:SetPoint("LEFT", f, "LEFT", x + 3, y); wide(w - 40); f.name:SetJustifyH("LEFT")
  else f.name:SetPoint("BOTTOM", f, "TOP", x, y + 2); wide(w + 40) end
  local by = f.only and f.name or f
  f.badge:ClearAllPoints(); f.badge:SetPoint("LEFT", by, "RIGHT", 3, 0)
  local mp, ns_ = g("ps_mpos") or "left", tonumber(g("ps_nsize")) or 11
  f.mark:ClearAllPoints()
  if mp == "above" then f.mark:SetPoint("BOTTOM", by, "TOP", 0, not f.only and (np == "above" or np == "left") and (ns_ + 4) or 2) elseif mp == "right" then f.mark:SetPoint("LEFT", by, "RIGHT", 4 + ((g("ps_badge") ~= false) and 14 or 0), 0) else f.mark:SetPoint("RIGHT", by, "LEFT", -3, 0) end
end
-- a plate with its bar, or only a name
function P.Form(f, only)
  only = only and true or false; if f.only == only and f.fgen == gen then return end
  f.only, f.fgen = only, gen; f.bg:SetShown(not only); f.hp:SetShown(not only); local bw = g("ps_border") ~= "none" and g("ps_border") ~= nil
  for _, t in ipairs(f.bd) do t:SetShown(bw and not only) end
  if only then f.hpt:Hide(); f.thr:SetText(""); f.pow:Hide(); f.line:Hide() else f.line:SetShown((tonumber(g("ps_exec")) or 0) > 0 and g("ps_execline") ~= false); f.sub:SetText("") end
  placeName(f)
end

P.ARROWS = { arrow = { ">", "<" }, double = { ">>", "<<" }, bracket = { "[", "]" }, line = { "|", "|" }, out = { "<", ">" } }
-- sizes, fonts, colours and places: everything the settings control, applied to one frame
function P.Style(f)
  local w, h = tonumber(g("ps_w")) or 128, tonumber(g("ps_h")) or 13
  local ns_, ch = tonumber(g("ps_nsize")) or 11, tonumber(g("ps_ch")) or 10
  local tex = texOf()
  f.gen = gen      -- a plate that is used again keeps its looks: nothing to set until a setting changes
  f:SetSize(w, h); f:SetAlpha(tonumber(g("ps_alpha")) or 1); f:SetScale(tonumber(g("ps_scale")) or 1)
  f.bg:ClearAllPoints(); f.bg:SetAllPoints(f); do local r, gr, b = col("ps_col_bg", 0, 0, 0); f.bg:SetVertexColor(r, gr, b, tonumber(g("ps_bga")) or .65); f.cbg:SetVertexColor(r, gr, b, tonumber(g("ps_bga")) or .65) end
  f.hp:ClearAllPoints(); f.hp:SetAllPoints(f); f.hp:SetStatusBarTexture(tex)
  local bw = (g("ps_border") == "thick") and 2 or ((g("ps_border") == "thin") and 1 or 0)
  for i, t in ipairs(f.bd) do t:ClearAllPoints(); t:SetShown(bw > 0 and not f.only); t:SetVertexColor(col("ps_col_border", 0, 0, 0)) end
  if bw > 0 then
    f.bd[1]:SetPoint("TOPLEFT", f, "TOPLEFT", -bw, bw); f.bd[1]:SetPoint("TOPRIGHT", f, "TOPRIGHT", bw, bw); f.bd[1]:SetHeight(bw)
    f.bd[2]:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", -bw, -bw); f.bd[2]:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", bw, -bw); f.bd[2]:SetHeight(bw)
    f.bd[3]:SetPoint("TOPLEFT", f, "TOPLEFT", -bw, 0); f.bd[3]:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", -bw, 0); f.bd[3]:SetWidth(bw)
    f.bd[4]:SetPoint("TOPRIGHT", f, "TOPRIGHT", bw, 0); f.bd[4]:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", bw, 0); f.bd[4]:SetWidth(bw)
  end
  local hs, cs = tonumber(g("ps_hpsize")) or 9, tonumber(g("ps_csize")) or 9
  font(f.name, ns_, "ps_nfont"); font(f.hpt, hs, "ps_hfont"); font(f.badge, ns_, "ps_nfont"); font(f.thr, hs, "ps_hfont"); font(f.sub, tonumber(g("ps_subsize")) or 9, "ps_nfont"); font(f.ctext, cs, "ps_cfont"); font(f.ctime, cs, "ps_cfont")
  local np = g("ps_npos") or "left"; f.fgen = nil; placeName(f)
  f.hpt:ClearAllPoints(); local hp = g("ps_hppos") or "right"; if hp == "left" then f.hpt:SetPoint("LEFT", f, "LEFT", 3, 0); f.hpt:SetJustifyH("LEFT") elseif hp == "center" then f.hpt:SetPoint("CENTER", f, "CENTER"); f.hpt:SetJustifyH("CENTER") else f.hpt:SetPoint("RIGHT", f, "RIGHT", -2, 0); f.hpt:SetJustifyH("RIGHT") end
  f.hpt:SetTextColor(col("ps_col_hp", 1, 1, 1)); f.ctext:SetTextColor(col("ps_col_ctext", 1, 1, 1)); f.ctime:SetTextColor(col("ps_col_ctext", 1, 1, 1))
  f.thr:ClearAllPoints(); f.thr:SetPoint("LEFT", f.badge, "RIGHT", 2, 0); f.sub:ClearAllPoints(); f.sub:SetPoint("TOP", f.name, "BOTTOM", 0, -1); f.sub:SetTextColor(col("ps_col_sub", .75, .78, .85))
  f.cls:SetSize(h + 6, h + 6); f.cls:ClearAllPoints(); f.cls:SetPoint("LEFT", f, "RIGHT", 4, 0)
  local pw = g("ps_power") == true and (tonumber(g("ps_powh")) or 3) or 0
  f.pow:ClearAllPoints(); f.pow:SetPoint("TOPLEFT", f, "BOTTOMLEFT", 0, -1); f.pow:SetPoint("TOPRIGHT", f, "BOTTOMRIGHT", 0, -1); f.pow:SetHeight(math.max(1, pw)); f.pow:SetStatusBarTexture(tex); f.pow:SetStatusBarColor(col("ps_col_pow", .25, .45, 1))
  local ms = tonumber(g("ps_msize")) or 18; f.mark:SetSize(ms, ms)
  f.cast:ClearAllPoints(); local cw = math.max(20, w * (tonumber(g("ps_cw")) or 100) / 100); local cx, cy = tonumber(g("ps_cx")) or 0, tonumber(g("ps_cy")) or 0; f.cast:SetSize(cw, ch); f.cast:SetStatusBarTexture(tex)
  local below = (g("ps_cpos") or "below") == "below"
  if below then f.cast:SetPoint("TOP", f, "BOTTOM", cx, cy + (np == "below" and -(ns_ + 4) or -2) - (pw > 0 and pw + 1 or 0)) else f.cast:SetPoint("BOTTOM", f, "TOP", cx, cy + ((np == "above" or np == "left") and (ns_ + 4) or 2)) end
  local ci = ch + (tonumber(g("ps_ciadd")) or 4); f.cicon:ClearAllPoints(); f.cicon:SetSize(ci, ci); if g("ps_ciside") == "right" then f.cicon:SetPoint("LEFT", f.cast, "RIGHT", 2, 0) else f.cicon:SetPoint("RIGHT", f.cast, "LEFT", -2, 0) end
  -- the light on the bar
  local gl = g("ps_gloss") ~= false; f.gloss:SetShown(gl); f.gloss:SetHeight(math.max(1, h * .5)); if gl and ns.Window then ns.Window.Grad(f.gloss, "V", 1, 1, 1, .02, 1, 1, 1, .16); ns.Window.Grad(f.shade, "V", 0, 0, 0, .42, 0, 0, 0, 0) end f.shade:SetShown(gl)
  -- debuffs, arrows, the low health line, combo points
  for _, d in ipairs(f.deb) do styleDebuff(d) end
  local as = math.max(8, math.floor(math.max(12, h * 1.5) * (tonumber(g("ps_asize")) or 1))); font(f.aL, as); font(f.aR, as); local ar = P.ARROWS[g("ps_arrow") or "arrow"] or P.ARROWS.arrow; f.aL:SetText(ar[1]); f.aR:SetText(ar[2])
  f.aL:ClearAllPoints(); f.aL:SetPoint("RIGHT", f, "LEFT", -3, 0); f.aR:ClearAllPoints(); f.aR:SetPoint("LEFT", f, "RIGHT", 3, 0)
  local ex = tonumber(g("ps_exec")) or 0; f.line:SetShown(ex > 0 and g("ps_execline") ~= false); f.line:ClearAllPoints(); f.line:SetPoint("TOP", f, "TOPLEFT", w * ex / 100, 0); f.line:SetPoint("BOTTOM", f, "BOTTOMLEFT", w * ex / 100, 0)
  for i, t in ipairs(f.cp) do t:SetSize(8, 8); t:ClearAllPoints(); t:SetPoint("CENTER", f, "BOTTOM", (i - 3) * 11, 0) end
  f.shield:ClearAllPoints(); f.shield:SetPoint("CENTER", f.cast, "LEFT", 0, 0)
  f.ctext:ClearAllPoints(); f.ctext:SetPoint("LEFT", f.cast, "LEFT", 3, 0); f.ctext:SetJustifyH("LEFT"); f.ctext:SetWidth(cw - 34)
  f.ctime:ClearAllPoints(); f.ctime:SetPoint("RIGHT", f.cast, "RIGHT", -3, 0); f.ctime:SetJustifyH("RIGHT")
end

-- ---------- colours ----------
local function reactionColour(unit)
  local r = num(A.Safe(_G.UnitReaction, unit, "player"))
  if r and r >= 5 then return col("ps_col_friend", .2, .8, .3) elseif r == 4 then return col("ps_col_neutral", 1, .85, .2) end
  return col("ps_col_hostile", .85, .2, .2)
end
-- ---------- who it is ----------
-- player, pet (anything a player commands), totem, minor (the small ones the game itself draws smaller) or npc
local function kindOf(u)
  if A.Yes(_G.UnitIsPlayer, u) then return "player" end
  if str(A.Safe(_G.UnitCreatureType, u)) == (_G.BATTLE_PET_NAME_TOTEM or "Totem") then return "totem" end
  if A.Yes(_G.UnitPlayerControlled, u) or A.Yes(_G.UnitIsOtherPlayersPet, u) then return "pet" end
  local c = str(A.Safe(_G.UnitClassification, u)); if c == "minus" or c == "trivial" then return "minor" end
  return "npc"
end
-- what you chose for one creature (the Creatures page): { name, as, color, k, hide } by its number
function P.Npcs() local m = AzerothMentor5DB.m or {}; AzerothMentor5DB.m = m; if type(m.plateNpc) ~= "table" then m.plateNpc = {} end return m.plateNpc end
function P.NpcId(u) local id = str(A.Safe(_G.UnitGUID, u)); return id and tonumber((id:match("^[CV]%a+%-%d+%-%d+%-%d+%-%d+%-(%d+)%-"))) end
local function npcOf(u)
  local l = P.Npcs(); if next(l) == nil then return nil end
  local id = P.NpcId(u); if id and l[id] then return l[id] end
  if id then return nil end
  local nm = str(A.Safe(_G.UnitName, u)); if nm then for _, e in pairs(l) do if e.name == nm then return e end end end
end
local function hasMana(u)
  if num((A.Safe(_G.UnitPowerType, u))) ~= 0 then return false end
  local m = A.Safe(_G.UnitPowerMax, u, 0); if secret(m) then return nil end m = num(m); return m ~= nil and m > 0
end
-- are you the one who should hold it? The group says so, or your stance or form does
local tank, shared = nil, nil      -- worked out once, again when your form, role, group, pet or Righteous Fury changes
local function amTank()
  if tank ~= nil then return tank end
  local r = str(A.Safe(_G.UnitGroupRolesAssigned, "player")); tank = r == "TANK"
  if not tank and r ~= "HEALER" and r ~= "DAMAGER" then
    local _, c = A.Safe(_G.UnitClass, "player"); local id, form = num(A.Safe(_G.GetShapeshiftFormID)), num(A.Safe(_G.GetShapeshiftForm))
    if c == "WARRIOR" then tank = id == 18 or form == 2 elseif c == "DRUID" then tank = id == 5 or id == 8 or form == 1
    elseif c == "PALADIN" then
      local U = _G.C_UnitAuras; local a = U and U.GetAuraDataBySpellName and A.Safe(U.GetAuraDataBySpellName, "player", "Righteous Fury", "HELPFUL")
      if type(a) == "table" then P.fury = true elseif not A.InCombat() then P.fury = false end      -- in a fight the game may hide it: the last plain answer stands
      tank = P.fury == true
    end
  end
  return tank
end
local function threatShared() if shared == nil then shared = A.Yes(_G.IsInGroup) or A.Yes(_G.UnitExists, "pet") end return shared end      -- somebody else could have it: your group or your pet
local function threatColours() return g("ps_col_good") or { .25, .75, .95 }, g("ps_col_warn") or { 1, .6, .1 }, g("ps_col_bad") or { .95, .2, .2 } end
-- the threat answer as a colour when the game hides it: a step curve from 0 to 3, which the game reads for us -> r, g, b (only for a setter)
local function hiddenThreat(st)
  if not (_G.C_CurveUtil and _G.C_CurveUtil.CreateColorCurve) then return nil end
  local key = amTank() and "tank" or "other"; P.tc = P.tc or {}
  if P.tcGen ~= gen then P.tc, P.tcGen = {}, gen end
  local cv = P.tc[key]
  if not cv then
    pcall(function()
      local good, warn, bad = threatColours(); local four = amTank() and { bad, bad, warn, good } or { good, warn, bad, bad }
      local c = _G.C_CurveUtil.CreateColorCurve(); if _G.Enum and Enum.LuaCurveType and Enum.LuaCurveType.Step then c:SetType(Enum.LuaCurveType.Step) end
      for i, x in ipairs(four) do c:AddPoint(i - 1, _G.CreateColor(x[1], x[2], x[3], 1)) end
      cv = c; P.tc[key] = c
    end)
  end
  local ok, r, gr, b = pcall(function() return cv:Evaluate(st):GetRGB() end); if ok then return r, gr, b end
end
local questOf
local function special(f, unit)      -- a colour that says what it is: quest target, boss or rare, caster, elite, pet
  if f.kind ~= "npc" and f.kind ~= "minor" then return end
  if g("ps_kq") == true and questOf(unit) then return g("ps_col_kq") or { 1, .7, .2 } end
  local c = (g("ps_kb") == true or g("ps_ke") == true) and str(A.Safe(_G.UnitClassification, unit)) or nil
  if g("ps_kb") == true and (c == "worldboss" or c == "rare" or c == "rareelite") then return g("ps_col_kb") or { .8, .4, 1 } end
  if g("ps_kc") == true and f.mana == true then return g("ps_col_kc") or { .3, .6, 1 } end
  if g("ps_ke") == true and c == "elite" then return g("ps_col_ke") or { 1, .5, .35 } end
end
local function colourFor(unit, f)
  local mode = g("ps_color") or "smart"
  if f and f.npc and type(f.npc.color) == "table" then local c = f.npc.color; return c[1], c[2], c[3] end
  if g("ps_tapped") ~= false and A.Yes(_G.UnitIsTapDenied, unit) then return col("ps_col_tap", .55, .55, .58) end
  if f and g("ps_petc") == true and (f.kind == "pet" or f.kind == "totem") then return col("ps_col_pet", .7, .55, .95) end
  if f and f.isT and g("ps_tbar") == true then return col("ps_col_tbar", .95, .35, .85) end
  if f and f.isF and g("ps_focus") ~= false and g("ps_fbar") == true then return col("ps_col_focus", .2, .85, .85) end
  if mode == "smart" then
    if A.Yes(_G.UnitIsPlayer, unit) then
      local _, tok = A.Safe(_G.UnitClass, unit); tok = str(tok); local c = tok and _G.RAID_CLASS_COLORS and _G.RAID_CLASS_COLORS[tok]; if c then return c.r, c.g, c.b end
    elseif threatShared() and A.Yes(_G.UnitAffectingCombat, unit) then      -- threat only says something when somebody else could have it
      local raw = A.Safe(_G.UnitThreatSituation, "player", unit)
      if secret(raw) then local r, gr, b = hiddenThreat(raw); if type(r) ~= "nil" then return r, gr, b, true end end
      local st = num(raw); local good, warn, bad = threatColours()
      local c
      if st then if amTank() then c = st == 3 and good or st == 2 and warn or bad else c = (st == 3 or st == 2) and bad or st == 1 and warn or good end end
      if c then return c[1], c[2], c[3] end
    end
    local k = f and special(f, unit); if k then return k[1], k[2], k[3] end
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
  local k = f and special(f, unit); if k then return k[1], k[2], k[3] end
  return reactionColour(unit)
end

-- ---------- painting ----------
local function paintHealth(f, unit, only)      -- only = just the amount: the colour stays what it was
  local mx, cur = A.Safe(_G.UnitHealthMax, unit), A.Safe(_G.UnitHealth, unit)
  pcall(f.hp.SetMinMaxValues, f.hp, 0, mx or 1); pcall(f.hp.SetValue, f.hp, cur or 0)
  local r, gr, b, hid
  if only and f.cr then r, gr, b = f.cr, f.cg, f.cb
  elseif not only or not f.chid then
    r, gr, b, hid = colourFor(unit, f); f.chid = hid
    if hid then f.cr = nil; pcall(f.hp.SetStatusBarColor, f.hp, r, gr, b) else f.cr, f.cg, f.cb = r, gr, b; f.hp:SetStatusBarColor(r, gr, b) end
  end
  local ex = tonumber(g("ps_exec")) or 0
  if ex > 0 and f.cr then      -- below this share of health the bar changes colour: the game picks the colour itself, so it also works when it hides the number
    local c = g("ps_col_exec") or { 1, .35, .95 }
    local h0, m0 = num(cur), num(mx)
    if h0 and m0 and m0 > 0 then if h0 / m0 * 100 < ex then f.hp:SetStatusBarColor(c[1], c[2], c[3]) elseif only then f.hp:SetStatusBarColor(r, gr, b) end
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
  f.hpt:SetText(txt or ""); f.hpt:SetShown(txt ~= nil and not f.only)
end
local function paintPower(f, unit)
  local on = g("ps_power") == true and not f.only and f.mana ~= false; f.pow:SetShown(on); if not on then return end
  pcall(f.pow.SetMinMaxValues, f.pow, 0, A.Safe(_G.UnitPowerMax, unit, 0) or 1); pcall(f.pow.SetValue, f.pow, A.Safe(_G.UnitPower, unit, 0) or 0)
end
local function paintThreat(f, unit)
  if g("ps_thr") ~= true or f.only or f.kind == "player" then f.thr:SetText(""); return end
  local _, _, pct = A.Safe(_G.UnitDetailedThreatSituation, "player", unit)
  if type(pct) == "nil" or not pcall(f.thr.SetFormattedText, f.thr, "%d%%", pct) then f.thr:SetText("") end
end
-- a long name made shorter: "D. Pillager", or only its last word
function P.Short(nm)
  local m = g("ps_nfit"); if m ~= "short" and m ~= "last" or not nm:find(" ") then return nm end
  local last = nm:match("(%S+)$"); if m == "last" then return last end
  local out = ""; for w in nm:sub(1, #nm - #last):gmatch("%S+") do out = out .. (w:match("^[%z\1-\127\194-\244][\128-\191]*") or "") .. ". " end return out .. last
end
-- the colour of the name -> r, g, b. react: what the game says it thinks of you (1-8)
local function nameColour(kind, react, tok, bar)
  local m = g("ps_ncolor") or "white"; local cc = kind == "player" and tok and _G.RAID_CLASS_COLORS and _G.RAID_CLASS_COLORS[tok]
  if m == "class" and cc then return cc.r, cc.g, cc.b elseif m == "bar" then return bar() elseif m == "custom" then return col("ps_ncol_own", 1, 1, 1)
  elseif m == "kind" then
    if kind == "player" then if g("ps_nclass") ~= false and cc then return cc.r, cc.g, cc.b end return col("ps_ncol_player", .6, .78, 1) end
    if kind == "pet" or kind == "totem" then return col("ps_ncol_pet", .8, .68, 1) end
    if react and react >= 5 then return col("ps_ncol_friend", .5, 1, .5) elseif react == 4 then return col("ps_ncol_neutral", 1, .9, .4) end return col("ps_ncol_enemy", 1, .45, .4)
  end
  return 1, 1, 1
end
local jobs = {}
local function jobOf(unit, kind)      -- the guild of a player, the job of an NPC: for plates that are only a name
  if kind == "player" then local gn = A.Safe(_G.GetGuildInfo, unit); return str(gn) end
  local id = P.NpcId(unit); if not id then return nil end
  if jobs[id] == nil then
    local T = _G.C_TooltipInfo; local info = T and T.GetUnit and A.Safe(T.GetUnit, unit); local l = type(info) == "table" and type(info.lines) == "table" and info.lines[2]; local t = type(l) == "table" and str(l.leftText) or nil
    jobs[id] = t and t ~= "" and not t:find("%d") and t or false
  end
  return jobs[id] or nil
end
local function paintName(f, unit)
  local e = f.npc; local raw = A.Safe(_G.UnitName, unit); local nm = str(raw) or ""
  local hid = secret(raw); if e and type(e.as) == "string" and e.as ~= "" then nm, hid = e.as, false else nm = P.Short(nm) end
  local out = nm
  if g("ps_level") ~= false then
    local lv = num(A.Safe(_G.UnitLevel, unit))
    local lc = "ffffff"
    if g("ps_lvcolor") == "own" then local r, gr, b = col("ps_col_level", 1, .82, 0); lc = ("%02x%02x%02x"):format(r * 255, gr * 255, b * 255)
    elseif lv and lv > 0 and _G.GetQuestDifficultyColor then local c = _G.GetQuestDifficultyColor(lv); if type(c) == "table" then lc = ("%02x%02x%02x"):format((c.r or 1) * 255, (c.g or 1) * 255, (c.b or 1) * 255) end end
    local lt = ("|cff%s%s|r"):format(lc, (lv and lv > 0) and lv or "??"); local after = g("ps_lvpos") == "after"
    out = after and nm .. " " .. lt or lt .. " " .. nm
    if hid and not pcall(f.name.SetFormattedText, f.name, after and "%s %s" or "%s %s", after and raw or lt, after and lt or raw) then pcall(f.name.SetText, f.name, raw) end
  elseif hid then pcall(f.name.SetText, f.name, raw) end
  if not hid then f.name:SetText(out) end      -- in a dungeon the game can hide a name from addons: then it writes the name itself
  local _, tok = A.Safe(_G.UnitClass, unit)
  pcall(function() f.name:SetTextColor(nameColour(f.kind, num(A.Safe(_G.UnitReaction, unit, "player")), str(tok), function() return colourFor(unit, f) end)) end)
  f.name:SetShown(g("ps_name") ~= false or f.only == true)
  f.sub:SetText(f.only and g("ps_sub") == true and jobOf(unit, f.kind) or "")
  local tc = g("ps_cls") == true and f.kind == "player" and not f.only and str(tok) and _G.CLASS_ICON_TCOORDS and _G.CLASS_ICON_TCOORDS[str(tok)]
  if tc then f.cls:SetTexture("Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES"); f.cls:SetTexCoord(tc[1] + .02, tc[2] - .02, tc[3] + .02, tc[4] - .02); f.cls:Show() else f.cls:Hide() end
end
-- ---------- a creature you still need for a quest ----------
-- The game writes your open goals into every creature's tooltip, with the quest they belong to: that is read once per creature and kept until the quest log changes.
local quests, nQuests = {}, 0
function questOf(unit)
  if g("ps_quest") == false and g("ps_kq") ~= true or A.Yes(_G.UnitIsPlayer, unit) then return nil end
  local T, LT = _G.C_TooltipInfo, _G.Enum and _G.Enum.TooltipDataLineType; if not (T and T.GetUnit and LT and LT.QuestObjective) then return nil end
  local id = str(A.Safe(_G.UnitGUID, unit)); local c = id and quests[id]; if c ~= nil then return c or nil end
  local info, qid, out = A.Safe(T.GetUnit, unit), nil, false
  for _, l in ipairs(type(info) == "table" and type(info.lines) == "table" and info.lines or {}) do
    if secret(l.type) then break end
    if l.type == LT.QuestTitle then qid = num(l.id)
    elseif l.type == LT.QuestObjective and not secret(l.completed) and l.completed == false then
      local on = _G.C_QuestLog and _G.C_QuestLog.IsOnQuest
      if not qid or not on or A.Yes(on, qid) then      -- not the goal of somebody else in your group
        local have, need, t = num(l.numFulfilled), num(l.numRequired), str(l.leftText); local pct = t and t:match("(%d+)%s*%%")
        out = pct and pct .. "%" or have and need and need > 1 and have .. "/" .. need or "!"; break
      end
    end
  end
  if id then if nQuests > 300 then quests, nQuests = {}, 0 end quests[id] = out; nQuests = nQuests + 1 end
  return out or nil
end
local function paintBadge(f, unit)
  local c = g("ps_badge") ~= false and str(A.Safe(_G.UnitClassification, unit)) or nil; local t, col
  if c == "worldboss" then t, col = "BOSS", { 1, .3, .3 } elseif c == "rareelite" then t, col = "R+", { .8, .6, 1 } elseif c == "rare" then t, col = "R", { .7, .8, 1 } elseif c == "elite" then t, col = "+", { 1, .82, .2 } end
  local q = g("ps_quest") ~= false and questOf(unit); if q then t = (t and t .. " " or "") .. "|cffffd24a" .. q .. "|r" end
  f.badge:SetText(t or ""); if col then f.badge:SetTextColor(col[1], col[2], col[3]) end
end
local function paintMark(f, unit)
  local idx = g("ps_mark") ~= false and num(A.Safe(_G.GetRaidTargetIndex, unit))
  if idx and idx >= 1 and idx <= 8 and _G.SetRaidTargetIconTexture then _G.SetRaidTargetIconTexture(f.mark, idx); f.mark:Show() else f.mark:Hide() end
end
-- your interrupt: the first one you know. true = ready, false = not yet, nil = none or the game does not say
local KICKS = { ROGUE = { "Kick" }, WARRIOR = { "Pummel", "Shield Bash" }, MAGE = { "Counterspell" }, SHAMAN = { "Wind Shear", "Earth Shock" }, PRIEST = { "Silence" }, WARLOCK = { "Spell Lock" }, DRUID = { "Skull Bash", "Bash", "Feral Charge" }, PALADIN = { "Rebuke", "Hammer of Justice" }, HUNTER = { "Counter Shot", "Silencing Shot" } }
local function kickReady()      -- -> ready, and the game's own yes or no when it hides the time
  local _, c = A.Safe(_G.UnitClass, "player")
  for _, s in ipairs(KICKS[c or ""] or {}) do if ns.State.Knows(s) then
    local st, du = A.Safe(A.Old and A.Old.GetSpellCooldown, s); st, du = num(st), num(du)
    if not (st and du) then
      local C = _G.C_Spell; local o = C and C.GetSpellCooldownDuration and A.Safe(C.GetSpellCooldownDuration, s); local z
      if type(o) ~= "nil" then local ok, v = pcall(function() return o:IsZero() end); if ok then z = v end end
      return nil, z
    end
    return du <= 1.5 or st + du <= A.Now()
  end end
end
local casting, nCast = {}, 0
local paintCast
local function castWatch(f, on)      -- your interrupt coming back recolours the casts that are running; nothing listens while nobody casts
  if on and not casting[f] then casting[f] = true; nCast = nCast + 1
    if nCast == 1 and active then ns.Ev.On("SPELL_UPDATE_COOLDOWN", "platekick", function() ns.Ev.Coalesce("platekick", .05, function() for x in pairs(casting) do if x.unit then paintCast(x, x.unit, true) end end end) end) end
  elseif not on and casting[f] then casting[f] = nil; nCast = nCast - 1; if nCast <= 0 then nCast = 0; ns.Ev.Off("SPELL_UPDATE_COOLDOWN", "platekick") end end
end
local function castDone(f) castWatch(f, false); f.stop = nil; f.kick:Hide(); f.cast:Hide(); f.cast:SetScript("OnUpdate", nil); f.cicon:Hide(); f.shield:Hide(); f.ctext:SetText(""); f.ctime:SetText(""); f.casting = nil end
function paintCast(f, unit, only)      -- only = just the colour
  if g("ps_cast") == false then castDone(f); return end
  local name, _, icon, st, en, _, _, notInt = A.Safe(_G.UnitCastingInfo, unit)
  local channel
  if type(name) == "nil" then name, _, icon, st, en, _, notInt = A.Safe(_G.UnitChannelInfo, unit); channel = type(name) ~= "nil" end
  if type(name) == "nil" then castDone(f); return end
  local s, e = num(st), num(en)
  f.cast:Show(); f.casting = true; f.stop = nil; if g("ps_kick") ~= false then castWatch(f, true) end
  local yes, no = g("ps_col_cast") or { 1, .8, .2 }, g("ps_col_nocast") or { .6, .6, .65 }
  if channel and g("ps_chan") == true then yes = g("ps_col_chan") or { .45, .75, 1 } end
  local ready, z; if g("ps_kick") ~= false then ready, z = kickReady() end
  local kc = g("ps_col_kick") or { .2, .68, .32 }; if ready then yes = kc end
  if type(z) ~= "nil" then      -- ready or not is hidden: the game mixes both answers into one colour
    f.shield:Show(); f.shield:SetAlpha(0)
    pcall(function()
      local E = _G.C_CurveUtil.EvaluateColorFromBoolean; local c = E(z, _G.CreateColor(kc[1], kc[2], kc[3], 1), _G.CreateColor(yes[1], yes[2], yes[3], 1))
      if type(notInt) ~= "nil" then c = E(notInt, _G.CreateColor(no[1], no[2], no[3], 1), c) end
      f.cast:SetStatusBarColor(1, 1, 1); f.cast:GetStatusBarTexture():SetVertexColor(c:GetRGB())
    end)
    if g("ps_shield") ~= false and type(notInt) ~= "nil" and f.shield.SetAlphaFromBoolean then pcall(f.shield.SetAlphaFromBoolean, f.shield, notInt, 1, 0) end
  elseif secret(notInt) then      -- the game hides whether it can be stopped: it picks the colour and the shield itself
    f.cast:SetStatusBarColor(yes[1], yes[2], yes[3]); f.shield:Show(); f.shield:SetAlpha(0)
    pcall(function() f.cast:GetStatusBarTexture():SetVertexColor(_G.C_CurveUtil.EvaluateColorFromBoolean(notInt, _G.CreateColor(no[1], no[2], no[3], 1), _G.CreateColor(yes[1], yes[2], yes[3], 1)):GetRGB()) end)
    if g("ps_shield") ~= false and f.shield.SetAlphaFromBoolean then pcall(f.shield.SetAlphaFromBoolean, f.shield, notInt, 1, 0) end
  else
    local interruptible = notInt ~= true; local c = interruptible and yes or no
    f.cast:SetStatusBarColor(c[1], c[2], c[3]); f.shield:SetAlpha(1); f.shield:SetShown(not interruptible and g("ps_shield") ~= false)
  end
  if only then return end
  if g("ps_ctext") ~= false then
    local who; if g("ps_cwho") ~= false then who = A.Safe(_G.UnitSpellTargetName, unit) end      -- who it is aimed at; red when that is you
    if not (type(who) ~= "nil" and pcall(f.ctext.SetFormattedText, f.ctext, "%s > %s", name, who)) then pcall(f.ctext.SetText, f.ctext, name) end
    local me; if g("ps_cwho") ~= false then me = A.Safe(_G.PlayerIsSpellTarget, unit) end
    if secret(me) then f.kick:Show(); f.kick:SetAlpha(0); if f.kick.SetAlphaFromBoolean then pcall(f.kick.SetAlphaFromBoolean, f.kick, me, 1, 0) end else f.kick:SetAlpha(1); f.kick:SetShown(me == true) end
  else f.ctext:SetText("") end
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

local function castStopped(f)      -- interrupted: the bar says so for a moment
  if g("ps_cast") == false or not f.cast:IsShown() then castDone(f); return end
  castDone(f); f.cast:Show(); f.cast:SetMinMaxValues(0, 1); f.cast:SetValue(1); f.cast:SetStatusBarColor(col("ps_col_stop", .85, .25, .2)); f.ctext:SetText("Interrupted")
  local mark = {}; f.stop = mark; ns.Sched.After(.6, function() if f.stop == mark then castDone(f) end end)
end

-- ---------- your debuffs on it ----------
local lists = {}
local function listOf(k)      -- "Corruption, Curse of Agony" -> a table of names
  local t = g(k); if type(t) ~= "string" or not t:find("%S") then return nil end
  local c = lists[k]; if not c or c.t ~= t then c = { t = t, l = {} }; for w in t:gmatch("[^,;]+") do w = w:match("^%s*(.-)%s*$"):lower(); if w ~= "" then c.l[w] = true end end lists[k] = c end
  return c.l
end
local function paintDebuffs(f, unit)
  local n = 0; local C = _G.C_UnitAuras
  local max = math.min(DEBS, tonumber(g("ps_debmax")) or 5); local hide, only = listOf("ps_debhide"), listOf("ps_debonly")
  local function row(filter, buff)
    for i = 1, 40 do
      if n >= max then break end
      local ok, a = pcall(C.GetAuraDataByIndex, unit, i, filter); if not ok or type(a) ~= "table" then break end
      local nm = (hide or only) and str(a.name); nm = nm and nm:lower()
      if not (nm and (hide and hide[nm] or only and not buff and not only[nm])) then
        n = n + 1; local d = f.deb[n]; if not d then d = makeDebuff(f, n); styleDebuff(d) end
        pcall(d.ic.SetTexture, d.ic, a.icon)
        local er, eg, eb = 0, 0, 0
        if buff then er, eg, eb = .3, .95, .4 elseif g("ps_debedge") == true then local ty = str(a.dispelName); local c = _G.DebuffTypeColor and _G.DebuffTypeColor[ty or "none"]; if c then er, eg, eb = c.r, c.g, c.b end end
        d.bg:SetColorTexture(er, eg, eb, 1)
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
  end
  if C and C.GetAuraDataByIndex then
    if g("ps_deb") ~= false then row(g("ps_debwho") == "all" and "HARMFUL" or "HARMFUL|PLAYER") end
    if g("ps_buffs") == true and f.foe ~= false then row("HELPFUL", true) end
  end
  for i = n + 1, #f.deb do f.deb[i]:Hide() end
  f.nDeb = n; P.PlaceDebuffs(f)
end
function P.PlaceDebuffs(f)
  local n = f.nDeb or 0; if n == 0 then return end
  local ds, dh = debSize(); local gap, per, dy = tonumber(g("ps_debgap")) or 3, math.max(1, tonumber(g("ps_debrow")) or 6), tonumber(g("ps_deby")) or 0
  local np, pos = g("ps_npos") or "left", g("ps_debpos") or "above"; local low = g("ps_cpos") == "above"
  local off; if pos == "below" then off = (low and 4 or g("ps_cast") ~= false and (tonumber(g("ps_ch")) or 10) + 6 or 4) + (np == "below" and (tonumber(g("ps_nsize")) or 11) + 4 or 0) + (g("ps_power") == true and (tonumber(g("ps_powh")) or 3) + 1 or 0)
  else off = ((np == "above" or np == "left") and g("ps_name") ~= false and (tonumber(g("ps_nsize")) or 11) + 6 or 4) + (low and g("ps_cast") ~= false and (tonumber(g("ps_ch")) or 10) + 3 or 0) end
  local al = g("ps_debalign") or "auto"; if al == "auto" then al = (np == "left" or np == "barleft") and "left" or "center" end
  for i = 1, n do
    local d = f.deb[i]; local r, c = math.floor((i - 1) / per), (i - 1) % per; local inRow = math.min(per, n - r * per); local y = off + r * (dh + gap); d:ClearAllPoints()
    local a, b = pos == "below" and "TOP" or "BOTTOM", pos == "below" and "BOTTOM" or "TOP"; y = (pos == "below" and -y or y) + dy
    if al == "left" then d:SetPoint(a .. "LEFT", f, b .. "LEFT", c * (ds + gap), y) elseif al == "right" then d:SetPoint(a .. "RIGHT", f, b .. "RIGHT", -c * (ds + gap), y) else d:SetPoint(a, f, b, (c - (inRow - 1) / 2) * (ds + gap), y) end
  end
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
-- The game's plate goes on working behind ours: every health, aura and cast event of every creature, drawn for nobody. While ours is up those are switched off on it.
-- The game switches them on again by itself the next time it hands that plate to a creature.
local QUIET = { "UNIT_HEALTH", "UNIT_MAXHEALTH", "UNIT_AURA", "UNIT_THREAT_SITUATION_UPDATE", "UNIT_THREAT_LIST_UPDATE", "UNIT_HEAL_PREDICTION", "UNIT_ABSORB_AMOUNT_CHANGED", "UNIT_HEAL_ABSORB_AMOUNT_CHANGED", "UNIT_NAME_UPDATE", "UNIT_POWER_UPDATE", "UNIT_MAXPOWER", "UNIT_DISPLAYPOWER" }
local nowhere
local function quiet(uf)
  pcall(function()
    if uf.IsForbidden and uf:IsForbidden() then return end
    for _, e in ipairs(QUIET) do uf:UnregisterEvent(e) end
    local cb = uf.castBar or uf.CastBarsContainer and uf.CastBarsContainer.castBar; if cb and cb.UnregisterAllEvents then cb:UnregisterAllEvents() end
  end)
end
local function fadeTheirs(plate)
  if (g("ps_mode") or "replace") ~= "replace" then return end
  local list = hidden[plate] or {}
  local function take(o)
    if type(o) ~= "table" or not o.SetAlpha or o == frames[plate] or o.am5plate then return end
    for _, e in ipairs(list) do if e[1] == o then local ok, a = pcall(o.GetAlpha, o); if ok and num(a) ~= 0 then pcall(o.SetAlpha, o, 0) end return end end
    local ok, a = pcall(o.GetAlpha, o); a = ok and num(a) or 1; list[#list + 1] = { o, a > 0 and a or 1 }; pcall(o.SetAlpha, o, 0)
  end
  local uf = plate.UnitFrame
  if type(uf) == "table" then
    if not list.uf then
      list.uf = uf; quiet(uf)
      pcall(function()      -- its debuff pictures would still catch the mouse, unseen; the loot icon and quest bars stay visible
        if uf.AurasFrame then nowhere = nowhere or CreateFrame("Frame"); nowhere:Hide(); list.auras = uf.AurasFrame; uf.AurasFrame:SetParent(nowhere) end
        for _, k in ipairs({ "SoftTargetFrame", "WidgetContainer" }) do local x = uf[k]; if x and x.SetIgnoreParentAlpha then x:SetIgnoreParentAlpha(true) end end
      end)
    end
    if _G.hooksecurefunc and uf.SetAlpha then      -- the game sets its own brightness again and again: back to unseen while ours is up
      P.hooked = P.hooked or setmetatable({}, { __mode = "k" })
      if not P.hooked[uf] then P.hooked[uf] = true; local busy; pcall(hooksecurefunc, uf, "SetAlpha", function(s) if busy or not P.covered[s] then return end busy = true; s:SetAlpha(0); busy = nil end) end
    end
    P.covered[uf] = true
  end
  pcall(function() take(uf) end); pcall(function() take(plate.unitFrame) end); pcall(function() local pn = plate:GetName(); take(pn and _G[pn .. "PlaterUnitFrame"]) end)
  pcall(function() for _, ch in ipairs({ plate:GetChildren() }) do if ch.unit ~= nil or ch.nameplate ~= nil then take(ch) end end end)      -- a plate another addon hung on it (not Mentor's own icons)
  hidden[plate] = list
end
local function giveBack(plate)
  local l = hidden[plate]; if not l then return end
  if l.uf then
    P.covered[l.uf] = nil
    pcall(function() if l.auras and l.auras:GetParent() == nowhere then l.auras:SetParent(l.uf) end
      for _, k in ipairs({ "SoftTargetFrame", "WidgetContainer" }) do local x = l.uf[k]; if x and x.SetIgnoreParentAlpha then x:SetIgnoreParentAlpha(false) end end end)
  end
  for _, e in ipairs(l) do pcall(e[1].SetAlpha, e[1], e[2]) end
  hidden[plate] = nil
end
local function release(plate)
  local f = frames[plate]; giveBack(plate)
  if f then if units[f.unit or 0] == f then units[f.unit] = nil end queue[f] = nil; f.cr, f.chid, f.far, f.npc, f.isF = nil, nil, nil, nil, nil; if f.hl then f.hl:Hide() end
    castDone(f); f:Hide(); f:ClearAllPoints(); f.unit = nil; f.dimmed = nil; frames[plate] = nil; pool[#pool + 1] = f end
end
local function wanted(unit, k)
  if not A.Yes(_G.UnitExists, unit) then return false end
  local e = npcOf(unit); if e and e.hide then return false end
  k = k or kindOf(unit)
  if A.Yes(_G.UnitCanAttack, "player", unit) then
    if g("ps_enemy") == false or k == "pet" and g("ps_pets") == "none" or k == "totem" and g("ps_tot") == "none" or k == "minor" and g("ps_minor") == "none" then return false end
    return g("ps_ooc") ~= "none" or A.InCombat() or A.Yes(_G.UnitAffectingCombat, unit) or A.Yes(_G.UnitIsUnit, unit, "target")
  end
  if k == "player" then return g("ps_friends") == true end
  if k == "pet" or k == "totem" then if A.Yes(_G.UnitIsUnit, unit, "pet") then return g("ps_mypet") == true end return g("ps_gpet") == true end
  return (g("ps_fnpc") or "none") ~= "none"
end
-- just a name, no bar?
local function nameOnly(f, unit)
  if f.foe then
    if f.isT then return false end
    if f.kind == "pet" and g("ps_pets") == "name" or f.kind == "totem" and g("ps_tot") == "name" or f.kind == "minor" and g("ps_minor") == "name" then return true end
    if g("ps_ooc") == "name" and not A.InCombat() and not A.Yes(_G.UnitAffectingCombat, unit) then return true end
    if g("ps_hurt") == true and not A.Yes(_G.UnitAffectingCombat, unit) then local a, b = num(A.Safe(_G.UnitHealth, unit)), num(A.Safe(_G.UnitHealthMax, unit)); return a ~= nil and a == b end
    return false
  end
  if f.kind == "npc" or f.kind == "minor" then return g("ps_fnpc") ~= "bar" end
  return g("ps_fstyle") == "name"
end
local function sizeOf(f) return (f.kind == "pet" and tonumber(g("ps_petk")) or f.kind == "totem" and tonumber(g("ps_totk")) or f.kind == "minor" and tonumber(g("ps_mink")) or 1) * (f.npc and tonumber(f.npc.k) or 1) end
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
  if f.far and not f.isT then base = math.min(base, tonumber(g("ps_fara")) or .45) end
  f:SetAlpha(d and math.min(base, tonumber(g("ps_dimalpha")) or .35) or base)
end
-- too far for your main attack: that plate steps back. Looked at three times a second, only while you turned it on
local REACH = { WARLOCK = { "Shadow Bolt", "Immolate" }, MAGE = { "Frostbolt", "Fireball" }, PRIEST = { "Smite", "Shadow Word: Pain" }, HUNTER = { "Arcane Shot", "Serpent Sting", "Auto Shot" }, DRUID = { "Wrath", "Moonfire" }, SHAMAN = { "Lightning Bolt", "Earth Shock" }, PALADIN = { "Judgement", "Judgment", "Exorcism" }, ROGUE = { "Sinister Strike" }, WARRIOR = { "Charge", "Heroic Strike", "Rend" } }
local farTick
local function farLook()
  local _, c = A.Safe(_G.UnitClass, "player"); local sp; for _, s in ipairs(REACH[c or ""] or {}) do if ns.State.Knows(s) then sp = s; break end end
  local fn = _G.C_Spell and _G.C_Spell.IsSpellInRange or _G.IsSpellInRange; if not (sp and fn) then return end
  for _, f in pairs(frames) do if f.unit and f.foe then local v = A.Safe(fn, sp, f.unit); local far = false; if not secret(v) and (v == false or v == 0) then far = true end if (f.far or false) ~= far then f.far = far or nil; paintDim(f, f.unit) end end end
end
local function farWatch()
  local on = active and g("ps_far") == true; if farTick and not on then pcall(farTick.Cancel, farTick); farTick = nil; for _, f in pairs(frames) do f.far = nil; if f.unit then paintDim(f, f.unit) end end end
  if on and not farTick and _G.C_Timer and _G.C_Timer.NewTicker then farTick = _G.C_Timer.NewTicker(.35, farLook) end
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
  f.unit = unit; units[unit] = f; f.isT = P.IsTarget(plate); f.isF = g("ps_focus") ~= false and A.Yes(_G.UnitIsUnit, unit, "focus") or nil; f.far = nil
  P.Form(f, nameOnly(f, unit)); paintDim(f, unit)
  paintHealth(f, unit); paintName(f, unit); paintCast(f, unit); P.Target(f)
  -- the rest one frame later: a whole pack coming into view never costs one long frame
  if P.now or not _G.C_Timer then P.Rest(f) else if next(queue) == nil then _G.C_Timer.After(0, P.Later) end queue[f] = plate end
end
function P.Rest(f) local u = f.unit; if not u then return end paintBadge(f, u); paintMark(f, u); paintDebuffs(f, u); paintPower(f, u); paintThreat(f, u) end
function P.Later()
  local n = 0
  for f, plate in pairs(queue) do queue[f] = nil; if frames[plate] == f then fadeTheirs(plate); P.Rest(f); P.Room(plate, f) end n = n + 1; if n >= 6 then break end end
  if next(queue) ~= nil then _G.C_Timer.After(0, P.Later) end
end
-- how much room the game leaves between two plates: the size of ours, not of the one behind it
function P.Room(plate, f)
  if g("ps_room") == false or (g("ps_mode") or "replace") ~= "replace" or not plate.SetStackingBoundsFrame then return end
  local b = bounds[plate]
  if not b then b = CreateFrame("Frame", nil, plate); b.t = b:CreateTexture(nil, "BACKGROUND"); b.t:SetAllPoints(); b.t:SetColorTexture(0, 0, 0, 0); bounds[plate] = b end
  local k = (tonumber(g("ps_scale")) or 1) * (f.k or 1) / (num(A.Safe(plate.GetEffectiveScale, plate)) or 1); local w, h = tonumber(g("ps_w")) or 128, tonumber(g("ps_h")) or 13; local up = (g("ps_npos") or "left") ~= "barleft" and g("ps_npos") ~= "inside" and g("ps_name") ~= false and (tonumber(g("ps_nsize")) or 11) + 3 or 0
  if b.w ~= w * k or b.h ~= (h + up + 4) * k then b.w, b.h = w * k, (h + up + 4) * k; b:SetSize(b.w, b.h); b:ClearAllPoints(); b:SetPoint("BOTTOM", plate, "CENTER", tonumber(g("ps_x")) or 0, (tonumber(g("ps_y")) or 0) - h * k / 2) end
  pcall(plate.SetStackingBoundsFrame, plate, b)
end
-- the plate under your mouse: a light over its bar. The game says when the mouse comes, not when it goes, so the light itself looks, ten times a second, only while it is shown
function P.Hover()
  if g("ps_hover") == false then return end
  local plate = A.Yes(_G.UnitExists, "mouseover") and plateOf("mouseover"); local f = plate and frames[plate]; if P.hov and P.hov ~= f and P.hov.hl then P.hov.hl:Hide() end
  P.hov = f or nil; if not f then return end
  local h = f.hl
  if not h then h = CreateFrame("Frame", nil, f.hp); h:SetAllPoints(); h:EnableMouse(false); h.t = h:CreateTexture(nil, "OVERLAY"); h.t:SetAllPoints(); h.t:SetColorTexture(1, 1, 1, .22); if h.t.SetBlendMode then h.t:SetBlendMode("ADD") end f.hl = h
    h:SetScript("OnUpdate", function(s, el) s.w = (s.w or 0) + (el or 0); if s.w < .1 then return end s.w = 0; if not (A.Yes(_G.UnitExists, "mouseover") and plateOf("mouseover") == s.p) then s:Hide() end end) end
  h.p = plate; h:Show()
end
-- the look of the plate you have targeted (and of the others while you have a target)
function P.Target(f)
  local tgt = f.isT == true; local big = tgt and g("ps_target") ~= false
  f:SetScale((tonumber(g("ps_scale")) or 1) * (f.k or 1) * sizeOf(f) * (big and (tonumber(g("ps_tscale")) or 1.15) or 1))
  paintCombo(f, tgt)
  local c = g("ps_col_target"); if type(c) ~= "table" then c = { 1, 1, 1 } end
  local foc = f.isF and not tgt; if foc then c = { col("ps_col_focus", .2, .85, .85) } end
  local arrows = tgt and g("ps_arrows") ~= false and not f.only; f.aL:SetShown(arrows); f.aR:SetShown(arrows); f.aL:SetTextColor(c[1], c[2], c[3]); f.aR:SetTextColor(c[1], c[2], c[3])
  if not f.only then f.badge:ClearAllPoints(); f.badge:SetPoint("LEFT", f, "RIGHT", arrows and 6 + math.ceil(tonumber(f.aR:GetStringWidth()) or 10) or 3, 0) end      -- beside the arrow, not under it
  local gl = (tgt or foc) and g("ps_glow") ~= false and not f.only; f.glow:SetShown(gl); f.glow2:SetShown(gl)
  if gl and ns.Window then
    local w, h = tonumber(g("ps_w")) or 128, tonumber(g("ps_h")) or 13
    f.glow:ClearAllPoints(); f.glow:SetPoint("BOTTOMLEFT", f, "TOPLEFT", -2, 0); f.glow:SetSize(w + 4, 5); ns.Window.Grad(f.glow, "V", c[1], c[2], c[3], .3, c[1], c[2], c[3], 0)
    f.glow2:ClearAllPoints(); f.glow2:SetPoint("TOPLEFT", f, "BOTTOMLEFT", -2, 0); f.glow2:SetSize(w + 4, 8); ns.Window.Grad(f.glow2, "V", c[1], c[2], c[3], 0, c[1], c[2], c[3], .55)
  end
  local bw = (g("ps_border") == "thick") and 2 or ((g("ps_border") == "thin") and 1 or 0)
  for _, t in ipairs(f.bd) do if big or foc then t:SetVertexColor(c[1], c[2], c[3], 1) else t:SetVertexColor(col("ps_col_border", 0, 0, 0)) end t:SetShown(bw > 0 and not f.only) end
end
function P.Apply(unit)
  local plate = plateOf(unit); if not plate then return end
  local k = kindOf(unit); if not wanted(unit, k) then release(plate); return end
  local f = frames[plate]
  if not f then f = build(); frames[plate] = f end
  f.kind, f.foe, f.npc = k, A.Yes(_G.UnitCanAttack, "player", unit), npcOf(unit); if g("ps_power") == true or g("ps_kc") == true then f.mana = hasMana(unit) else f.mana = nil end
  if f.unit and f.unit ~= unit and units[f.unit] == f then units[f.unit] = nil end
  -- it hangs on the game's plate, so it comes, goes and fades with it; its size follows your interface, not the camera
  if f.SetParent then f:SetParent(plate) end
  if f.SetIgnoreParentScale then f:SetIgnoreParentScale(true); f.k = num(A.Safe(UIParent.GetEffectiveScale, UIParent)) or 1 else f.k = 1 end
  if f.gen ~= gen then P.Style(f) end
  f:ClearAllPoints(); f:SetPoint("CENTER", plate, "CENTER", tonumber(g("ps_x")) or 0, tonumber(g("ps_y")) or 0)
  f:Show(); fadeTheirs(plate)
  P.Paint(plate, unit)
end
-- for Mentor's other marks: the name text and the health bar of our plate, when ours is the one on screen
function P.NameOf(plate) local f = active and frames[plate]; return f and g("ps_name") ~= false and f.name or nil end
function P.BarOf(plate) local f = active and frames[plate]; return f and f.hp or nil end
function P.Refresh()
  memo = {}
  gen = gen + 1; if not active then return end
  P.now = true
  for plate, f in pairs(frames) do f.casting = nil end
  local list = _G.C_NamePlate and A.Safe(_G.C_NamePlate.GetNamePlates)
  if type(list) == "table" then for _, p in ipairs(list) do local unit = p.namePlateUnitToken or (p.UnitFrame and p.UnitFrame.unit); if unit then P.Apply(unit); local f = frames[p]; if f then P.Room(p, f) end end end end
  P.now = nil
end
local function recolour() for _, f in pairs(frames) do if f.unit then paintHealth(f, f.unit) end end end
local function onEvent(ev, unit)
  if ev == "NAME_PLATE_UNIT_ADDED" then
    P.Apply(unit)      -- the game and other addons build their part of the plate in the same moment, some a little later: look again
    local function again() local p = plateOf(unit); if p and frames[p] then fadeTheirs(p) end end
    if g("ps_mode") ~= "beside" and _G.C_Timer and #P.Rivals() > 0 then _G.C_Timer.After(.2, again) end      -- only another plate addon builds later than that
    return
  end
  if ev == "NAME_PLATE_UNIT_REMOVED" then local p = plateOf(unit); if p then release(p) end return end
  if ev == "RAID_TARGET_UPDATE" then for _, f in pairs(frames) do if f.unit then paintMark(f, f.unit) end end return end
  if ev == "PLAYER_FOCUS_CHANGED" then for _, f in pairs(frames) do if f.unit then local was = f.isF; f.isF = g("ps_focus") ~= false and A.Yes(_G.UnitIsUnit, f.unit, "focus") or nil; if was ~= f.isF then P.Target(f); paintHealth(f, f.unit) end end end return end
  if ev == "PLAYER_TARGET_CHANGED" then      -- the plate you leave and the one you take are redrawn, the others only change how solid they are
    local t = A.Yes(_G.UnitExists, "target") and plateOf("target")
    for p, f in pairs(frames) do if f.unit then local was = f.isT; f.isT = p == t; paintDim(f, f.unit); if was ~= f.isT then P.Target(f); P.Again(f); if g("ps_tbar") == true then paintHealth(f, f.unit) end end end end
    if g("ps_ooc") == "none" and not A.InCombat() then P.Refresh() end
    return
  end
  if ev == "UPDATE_MOUSEOVER_UNIT" then P.Hover(); return end
  if ev == "QUEST_LOG_UPDATE" then quests, nQuests = {}, 0; ns.Ev.Coalesce("platequest", .6, function() if next(queue) == nil and next(frames) and _G.C_Timer then _G.C_Timer.After(0, P.Later) end for p, f in pairs(frames) do if f.unit then queue[f] = p end end end); return end
  if ev == "UPDATE_SHAPESHIFT_FORM" or ev == "GROUP_ROSTER_UPDATE" or ev == "PLAYER_ROLES_ASSIGNED" or ev == "UNIT_PET" and unit == "player" then tank, shared = nil, nil; ns.Ev.Coalesce("platetank", .1, recolour); return end
  if ev == "UI_SCALE_CHANGED" then P.Refresh(); return end
  if ev == "UNIT_AURA" and unit == "player" then if P.paladin then local was = tank; tank = nil; if amTank() ~= was then recolour() end end return end
  if ev == "UNIT_POWER_UPDATE" then if unit == "player" then for _, f in pairs(frames) do if f.isT then paintCombo(f, true) end end elseif g("ps_power") == true and units[unit] then paintPower(units[unit], unit) end return end
  if ev == "PLAYER_REGEN_DISABLED" or ev == "PLAYER_REGEN_ENABLED" then dimWatch(ev == "PLAYER_REGEN_DISABLED"); if (g("ps_ooc") or "bar") ~= "bar" then ns.Ev.Coalesce("plateooc", .05, P.Refresh) end return end
  if type(unit) ~= "string" or not unit:find("^nameplate") then return end      -- the same creature also reports as "target" and so on: once is enough
  local f = units[unit]; if not f then if ev == "UNIT_FACTION" then P.Apply(unit) end return end
  -- only the part that changed is drawn again
  if ev == "UNIT_HEALTH" or ev == "UNIT_MAXHEALTH" then if g("ps_hurt") == true then P.Again(f) end paintHealth(f, unit, true)
  elseif ev == "UNIT_THREAT_LIST_UPDATE" then paintHealth(f, unit); paintThreat(f, unit)
  elseif ev == "UNIT_SPELLCAST_INTERRUPTED" then castStopped(f)
  elseif f.stop and (ev == "UNIT_SPELLCAST_STOP" or ev == "UNIT_SPELLCAST_FAILED" or ev == "UNIT_SPELLCAST_CHANNEL_STOP") then return
  elseif ev == "UNIT_AURA" then paintDebuffs(f, unit)
  elseif ev:find("^UNIT_SPELLCAST") then paintCast(f, unit)
  elseif ev == "UNIT_NAME_UPDATE" then paintName(f, unit)
  elseif ev == "UNIT_FACTION" then P.Apply(unit)
  else P.Again(f); paintDim(f, unit); paintHealth(f, unit) end
end
function P.Again(f)      -- bar or only a name: looked at again when something changed
  local o = nameOnly(f, f.unit); if o == f.only then return end P.Form(f, o); paintHealth(f, f.unit); paintName(f, f.unit); P.Target(f); paintPower(f, f.unit)
end
local EVENTS = { "NAME_PLATE_UNIT_ADDED", "NAME_PLATE_UNIT_REMOVED", "UNIT_HEALTH", "UNIT_MAXHEALTH", "UNIT_THREAT_LIST_UPDATE", "UNIT_NAME_UPDATE", "RAID_TARGET_UPDATE", "PLAYER_TARGET_CHANGED", "PLAYER_FOCUS_CHANGED",
  "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_INTERRUPTED", "UNIT_SPELLCAST_DELAYED", "UNIT_SPELLCAST_CHANNEL_START", "UNIT_SPELLCAST_CHANNEL_STOP",
  "UNIT_SPELLCAST_INTERRUPTIBLE", "UNIT_SPELLCAST_NOT_INTERRUPTIBLE", "UNIT_FLAGS", "UNIT_AURA", "UNIT_FACTION", "UNIT_POWER_UPDATE", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED",
  "UPDATE_MOUSEOVER_UNIT", "QUEST_LOG_UPDATE", "UPDATE_SHAPESHIFT_FORM", "GROUP_ROSTER_UPDATE", "PLAYER_ROLES_ASSIGNED", "UNIT_PET", "UI_SCALE_CHANGED" }
function P.Apply_()   -- listening only while the plate style is on
  local want = ns.Modules.IsOn("nameplates") and g("ps_on") == true
  if want and not active then
    active = true; tank, shared = nil, nil; local _, c = A.Safe(_G.UnitClass, "player"); P.paladin = c == "PALADIN"
    for _, e in ipairs(EVENTS) do ns.Ev.On(e, "platestyle", function(ev, unit) onEvent(ev, unit) end) end
    P.Refresh(); dimWatch(A.InCombat()); farWatch()
  elseif not want and active then
    active = false; dimWatch(false); farWatch()
    for _, e in ipairs(EVENTS) do ns.Ev.Off(e, "platestyle") end
    for plate in pairs(frames) do release(plate) end
    for plate in pairs(hidden) do giveBack(plate) end
    -- the game's plates on screen were kept quiet: off and on again once, so they wake up
    local get1, set1 = _G.C_CVar and _G.C_CVar.GetCVar or _G.GetCVar, _G.C_CVar and _G.C_CVar.SetCVar or _G.SetCVar
    if get1 and set1 and not A.InCombat() and A.Safe(get1, "nameplateShowEnemies") == "1" and _G.C_Timer then A.Safe(set1, "nameplateShowEnemies", "0"); _G.C_Timer.After(0, function() A.Safe(set1, "nameplateShowEnemies", "1") end) end
  end
end
function P.OnLogin()
  S.OnChange("nameplates", "platestyle", function(key)
    if key ~= nil and not tostring(key):find("^ps_") or P.batch then return end
    if key == "ps_look" then local cur = g("ps_look"); for _, l in ipairs(P.LOOKS) do if l[1] == cur and g("ps_w") ~= l[4].ps_w then P.Look(cur) end end end
    if key == "ps_mode" then for plate in pairs(hidden) do giveBack(plate) end end
    P.Apply_(); if active then P.Refresh(); if key == "ps_dim" or key == "ps_dimalpha" then dimWatch(A.InCombat()) end farWatch() end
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
  f.k = 1; f.kind, f.foe, f.npc, f.isF, f.mana, f.fgen = o.kind or "npc", not o.fr, o.npc, nil, o.mana, nil; f.isT = o.target; P.Style(f); P.Form(f, o.only and o.only() or false); f:SetFrameStrata(host:GetFrameStrata() or "HIGH"); local lv = (tonumber(host:GetFrameLevel()) or 1) + 5
  f:SetFrameLevel(lv); f.hp:SetFrameLevel(lv + 1); f.cast:SetFrameLevel(lv + 1); f.pow:SetFrameLevel(lv + 1); f.text:SetFrameLevel(lv + 4); for _, d in ipairs(f.deb) do d:SetFrameLevel(lv + 3) end
  f.hp:SetMinMaxValues(0, 100); f.hp:SetValue(o.hp); local ex = tonumber(g("ps_exec")) or 0; local c = o.c; if ex > 0 and o.hp < ex then c = g("ps_col_exec") or { 1, .35, .95 } end
  if g("ps_color") == "custom" and type(g("ps_col_custom")) == "table" then c = g("ps_col_custom") elseif ex <= 0 or o.hp >= ex then
    if o.npc and o.npc.color then c = o.npc.color elseif o.target and g("ps_tbar") == true then c = { col("ps_col_tbar", .95, .35, .85) }
    elseif (o.kind == "pet" or o.kind == "totem") and g("ps_petc") == true then c = { col("ps_col_pet", .7, .55, .95) }
    elseif o.quest and g("ps_kq") == true then c = { col("ps_col_kq", 1, .7, .2) } elseif o.mana and g("ps_kc") == true then c = { col("ps_col_kc", .3, .6, 1) } elseif o.badge == "+" and g("ps_ke") == true then c = { col("ps_col_ke", 1, .5, .35) }
    elseif o.react == 4 then c = { col("ps_col_neutral", 1, .85, .2) } elseif o.react == 5 and not o.tok then c = { col("ps_col_friend", .2, .8, .3) } elseif o.react == 2 and not o.threat then c = { col("ps_col_hostile", .85, .2, .2) } end
  end
  f.hp:SetStatusBarColor(c[1], c[2], c[3]); local m = g("ps_hptext") or "none"; f.hpt:SetText(m == "percent" and o.hp .. "%" or m == "value" and "1.8k" or m == "both" and "1.8k  " .. o.hp .. "%" or ""); f.hpt:SetShown(not f.only)
  do
    local nm = o.npc and type(o.npc.as) == "string" and o.npc.as ~= "" and o.npc.as or P.Short(o.name); local lr, lg, lb = 1, .82, 0; if g("ps_lvcolor") == "own" then lr, lg, lb = col("ps_col_level", 1, .82, 0) end
    local lt = ("|cff%02x%02x%02x%s|r"):format(lr * 255, lg * 255, lb * 255, o.lv)
    f.name:SetText(g("ps_level") == false and nm or g("ps_lvpos") == "after" and nm .. " " .. lt or lt .. " " .. nm); f.name:SetTextColor(nameColour(o.kind or "npc", o.react, o.tok, function() return c[1], c[2], c[3] end)); f.name:SetShown(g("ps_name") ~= false or f.only)
  end
  f.sub:SetText(f.only and g("ps_sub") == true and o.sub and "<" .. o.sub .. ">" or ""); f.thr:SetText(g("ps_thr") == true and o.threat and o.threat .. "%" or "")
  local tc = g("ps_cls") == true and o.tok and not f.only and _G.CLASS_ICON_TCOORDS and _G.CLASS_ICON_TCOORDS[o.tok]; f.cls:SetShown(tc and true or false); if tc then f.cls:SetTexture("Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES"); f.cls:SetTexCoord(tc[1], tc[2], tc[3], tc[4]) end
  local pw = g("ps_power") == true and o.mana and not f.only; f.pow:SetShown(pw and true or false); f.pow:SetMinMaxValues(0, 100); f.pow:SetValue(60)
  f.badge:SetText((g("ps_badge") ~= false and o.badge or "") .. (o.quest and g("ps_quest") ~= false and " |cffffd24a" .. o.quest .. "|r" or "")); f.badge:SetTextColor(1, .82, .2)
  if o.mark and g("ps_mark") ~= false and _G.SetRaidTargetIconTexture then _G.SetRaidTargetIconTexture(f.mark, o.mark); f.mark:Show() else f.mark:Hide() end
  f.nDeb = 0
  for k, tex in ipairs(g("ps_deb") ~= false and o.deb or {}) do if k <= (tonumber(g("ps_debmax")) or 5) then local d = f.deb[k] or makeDebuff(f, k); styleDebuff(d); d.ic:SetTexture("Interface\\Icons\\" .. tex); d.n:SetText(k == 1 and "3" or ""); if g("ps_debedge") == true then d.bg:SetColorTexture(.6, 0, 1, 1) else d.bg:SetColorTexture(0, 0, 0, 1) end d:Show(); f.nDeb = k end end
  if g("ps_buffs") == true and o.deb and o.target then local k = f.nDeb + 1; local d = f.deb[k] or makeDebuff(f, k); styleDebuff(d); d.ic:SetTexture("Interface\\Icons\\Spell_Nature_BloodLust"); d.n:SetText(""); d.bg:SetColorTexture(.3, .95, .4, 1); d:Show(); f.nDeb = k end
  for k = f.nDeb + 1, #f.deb do f.deb[k]:Hide() end
  P.PlaceDebuffs(f)
  if o.cast and g("ps_cast") ~= false then
    local y = g("ps_kick") ~= false and (g("ps_col_kick") or { .2, .68, .32 }) or g("ps_col_cast") or { 1, .8, .2 }; f.cast:SetMinMaxValues(0, 1); f.cast:SetValue(.6); f.cast:SetStatusBarColor(y[1], y[2], y[3]); f.cast:Show()
    f.ctext:SetText(g("ps_ctext") ~= false and o.cast .. (g("ps_cwho") ~= false and " > You" or "") or ""); f.kick:SetShown(g("ps_cwho") ~= false); f.ctime:SetText(g("ps_ctime") ~= false and "1.2" or ""); f.cicon:SetTexture("Interface\\Icons\\Spell_Fire_FlameBolt"); f.cicon:SetShown(g("ps_cicon") ~= false); f.shield:Hide()
  else castDone(f) end
  P.Target(f); f:SetAlpha((tonumber(g("ps_alpha")) or 1) * (o.target and 1 or o.calm and g("ps_dim") ~= false and (tonumber(g("ps_dimalpha")) or .35) or tonumber(g("ps_others")) or .8))
  f:Show(); return f
end
local SAMPLES = {
  { name = "Defias Pillager", lv = 41, hp = 72, c = { .95, .25, .22 }, react = 2, threat = 85, mana = true, deb = { "Spell_Shadow_AbominationExplosion", "Spell_Shadow_CurseOfSargeras", "Spell_Fire_Immolation" }, cast = "Fireball", target = true, mark = 8 },
  { name = "Murloc Oracle", lv = 42, hp = 16, c = { .95, .25, .22 }, react = 2, threat = 20, mana = true, deb = { "Spell_Shadow_AbominationExplosion" }, badge = "+", quest = "3/8" },
  { name = "Young Goretusk", lv = 40, hp = 100, c = { 1, .85, .25 }, react = 4, calm = true },
}
-- the page about pets and people
local function gives(k, v) return function() return g(k) == v end end
local WHO = {
  { name = "Cat", lv = 41, hp = 80, kind = "pet", react = 2, c = { .85, .2, .2 }, k = "ps_petk", only = gives("ps_pets", "name"), off = gives("ps_pets", "none") },
  { name = "Searing Totem", lv = 40, hp = 100, kind = "totem", react = 2, c = { .85, .2, .2 }, only = gives("ps_tot", "name"), off = gives("ps_tot", "none") },
  { name = "Zai", lv = 42, hp = 90, kind = "player", tok = "PRIEST", react = 5, fr = true, sub = "Guild", c = { 1, 1, 1 }, only = gives("ps_fstyle", "name"), off = function() return g("ps_friends") ~= true end },
  { name = "Innkeeper", lv = 30, hp = 100, react = 5, fr = true, sub = "Innkeeper", c = { .2, .8, .3 }, only = function() return g("ps_fnpc") ~= "bar" end, off = function() return (g("ps_fnpc") or "none") == "none" end },
}
function P.Samples(host, x, y, only, colW, list)      -- -> width, height used. colW: your target at the left, the others in a second column
  local w, h = tonumber(g("ps_w")) or 128, tonumber(g("ps_h")) or 13; local sc = tonumber(g("ps_scale")) or 1
  local _, dh = debSize(); local step = h + (tonumber(g("ps_nsize")) or 11) + (tonumber(g("ps_ch")) or 10) + dh + 24 + (g("ps_power") == true and 4 or 0); if list then step = h + (tonumber(g("ps_nsize")) or 11) + 24 end
  local two = list ~= nil
  for i, o in ipairs(list or SAMPLES) do if not only or i <= only then local f = sample(host, i, o); f:ClearAllPoints(); local k = (tonumber(f:GetScale()) or 1); local cx, row = 0, i - 1; if two then cx, row = (i - 1) % 2 * colW, math.floor((i - 1) / 2) elseif colW and i > 1 then cx, row = colW, i - 2 end
    f:SetPoint("TOP", host, "TOPLEFT", (x + cx + 30 + w * sc / 2) / k, -(y + (list and 30 or 44) + row * step * sc) / k); if o.off and o.off() then f:SetAlpha(.16) elseif list then f:SetAlpha(1) end end end
  if colW then return colW + w * sc + 80, 2 * step * sc + 4 end
  return w * sc + 80, (only or #SAMPLES) * step * sc + 4
end
-- ---------- the settings window: what stands where (drawn by SettingsUI.PlanWindow) ----------
local function fake(host, i, name, c, bar)
  host.am5fake = host.am5fake or {}; local f = host.am5fake[i]
  if not f then f = CreateFrame("Frame", nil, host); f:SetSize(128, 12); f.bd = f:CreateTexture(nil, "BACKGROUND"); f.bd:SetPoint("TOPLEFT", -1, 1); f.bd:SetPoint("BOTTOMRIGHT", 1, -1); f.bd:SetColorTexture(0, 0, 0, .9)
    f.bar = f:CreateTexture(nil, "BORDER"); f.bar:SetAllPoints(); f.nm = f:CreateFontString(nil, "OVERLAY"); f.nm:SetFont("Fonts\\FRIZQT__.TTF", 12, "OUTLINE"); f.nm:SetPoint("BOTTOM", f, "TOP", 0, 2); f.unitFrame = { unitName = f.nm }; host.am5fake[i] = f end
  f:SetFrameLevel((tonumber(host:GetFrameLevel()) or 1) + 4); f.nm:SetAlpha(1); f.nm:Show(); f.nm:SetText(name); f.nm:SetTextColor(c[1], c[2], c[3]); f.bd:SetShown(bar); f.bar:SetShown(bar); f.bar:SetColorTexture(c[1] * .85, c[2] * .85, c[3] * .85, 1); f:Show(); return f
end
local PLATEPAGE = { style = true, health = true, name = true, casts = true, debuffs = true, target = true, pets = true, mobs = true, game = true }
function P.Stage(host, page, w, h)      -- draws the live preview of one page; the clickable parts come back as { page, name, first, last }
  for _, x in ipairs(host.am5plates or {}) do x:Hide() end for _, x in ipairs(host.am5fake or {}) do x:Hide(); if x.am5nm then x.am5nm:Hide() end end
  if PLATEPAGE[page] then
    local pw = (tonumber(g("ps_w")) or 128) * (tonumber(g("ps_scale")) or 1); local col = pw + 96; local list = page == "pets" and WHO or nil
    if page == "mobs" then local e = P.cur and P.Npcs()[P.cur] or select(2, next(P.Npcs())); list = { { name = e and e.name or "Any creature", lv = 41, hp = 72, react = 2, c = { .85, .2, .2 }, npc = e, off = function() return e and e.hide end }, { name = "Defias Pillager", lv = 41, hp = 100, react = 2, c = { .85, .2, .2 } } } end
    local uw, uh = P.Samples(host, 0, 0, nil, col, list)
    local k = math.min(1, w / uw, h / uh); host:SetScale(k); host:SetSize(w / k, h / k)
    local ox, oy = math.max(0, (w / k - uw) / 2), math.max(0, (h / k - uh) / 2 - 6); P.Samples(host, ox, oy, nil, col, list); if list then return {} end
    local f = host.am5plates[1]; local f2 = host.am5plates[2]; local hot = { { "health", "Health bar", f.hp, f.hp } }
    if f.name:IsShown() then hot[#hot + 1] = { "name", "Name", f.name, f.name } end
    if f.cast:IsShown() then hot[#hot + 1] = { "casts", "Cast bar", f.cast, f.cast } end
    if (f.nDeb or 0) > 0 then hot[#hot + 1] = { "debuffs", "Debuffs", f.deb[1], f.deb[f.nDeb] } end
    if f.aR:IsShown() then hot[#hot + 1] = { "target", "Target", f.aR, f.aR } end
    if f2 then hot[#hot + 1] = { "name", "Elite and quest", f2.badge, f2.badge } end
    return hot
  end
  host:SetScale(1); host:SetSize(w, h); local a, b
  if page == "npcs" then a = fake(host, 1, "Brimstone", { .35, .9, .35 }, false); b = fake(host, 2, "Edwin VanCleef", { .95, .25, .22 }, true); ns.NpcIcons.Stage(a); ns.NpcIcons.Stage(b, true)
  elseif page == "quests" then a = fake(host, 1, "Morgan Stern", { .35, .9, .35 }, false); b = fake(host, 2, "Brimstone", { .35, .9, .35 }, false); ns.NpcIcons.Stage(b, "none"); ns.QuestMarks.Stage(a, "!", 0); ns.QuestMarks.Stage(b, "?", 0)
  elseif page == "drops" then a = fake(host, 1, "Time-Lost Creature", { .95, .25, .22 }, true); ns.DropMarks.Stage(a)
  else a = fake(host, 1, "Zai", { .35, .6, 1 }, true); b = fake(host, 2, "Guild mate", { .35, .6, 1 }, true); ns.NameMarks.Stage(a, 1, "Zai"); ns.NameMarks.Stage(b, 2, "Your friend") end
  for i, x in ipairs(host.am5fake) do      -- a stand-in is used by every page: only this page's marks stay
    if page ~= "npcs" then for _, y in ipairs(x.am5st or {}) do y:Hide() end end
    if page ~= "drops" then for _, y in ipairs(x.am5dr or {}) do y:Hide() end end
    if page ~= "quests" and x.am5qm then x.am5qm:Hide() end
    if page ~= "friends" and x.am5nm then x.am5nm:Hide() end
  end
  a:ClearAllPoints(); a:SetPoint("CENTER", host, "CENTER", b and -w / 4 or 0, -22); if b then b:ClearAllPoints(); b:SetPoint("CENTER", host, "CENTER", w / 4, -22) end
  return {}
end
local IC = "Interface\\Icons\\"
local function is(k, v) return function() return g(k) == v end end
local function no(k, v) return function() return g(k) ~= v end end
-- ---------- the game's own nameplate options ----------
local function getC(n) local f = _G.C_CVar and _G.C_CVar.GetCVar or _G.GetCVar; return f and A.Safe(f, n) end
local function setC(n, v)
  if A.InCombat() then ns.Say("Change this after the fight, please."); return false end
  local f = _G.C_CVar and _G.C_CVar.SetCVar or _G.SetCVar; return f and pcall(f, n, tostring(v))
end
local function defC(n) local f = _G.C_CVar and _G.C_CVar.GetCVarDefault or _G.GetCVarDefault; return f and A.Safe(f, n) end
-- a row that is not a setting of Mentor but of the game: the first of these names this client knows
local function cv(names, kind, label, tip, lo, hi, step)
  if type(names) == "string" then names = { names } end
  local function nm() for _, n in ipairs(names) do if getC(n) ~= nil then return n end end end
  local function read(v) if kind == "check" then return v == "1" end return math.floor((tonumber(v) or 0) * 100 + .5) / 100 end
  return { spec = { key = names[1], kind = kind, label = label, tip = tip .. " This is an option of the game: it also counts for other nameplate addons.", min = lo, max = hi, step = step, fixed = true,
    have = function() return nm() ~= nil end, get = function() return read(getC(nm())) end,
    set = function(v) if kind == "check" then v = v and "1" or "0" end for _, n in ipairs(names) do if getC(n) ~= nil then setC(n, v) end end end,
    def = function() local d = defC(nm()); if d == nil then return nil end return read(d) end } }
end
local STACK = { spec = { key = "nameplateStackingTypes", kind = "check", label = "Stack, do not overlap", tip = "Plates of a pack move apart. Off: they lie over each other at their creature. This is an option of the game: it also counts for other nameplate addons.",
  have = function() return _G.C_CVar ~= nil and _G.C_CVar.GetCVarBitfield ~= nil and getC("nameplateStackingTypes") ~= nil and _G.Enum ~= nil and _G.Enum.NamePlateStackType ~= nil end,
  get = function() return A.Yes(_G.C_CVar.GetCVarBitfield, "nameplateStackingTypes", _G.Enum.NamePlateStackType.Enemy) end,
  set = function(v) if A.InCombat() then ns.Say("Change this after the fight, please."); return end pcall(_G.C_CVar.SetCVarBitfield, "nameplateStackingTypes", _G.Enum.NamePlateStackType.Enemy, v and true or false) end } }
local EPET, FPET = cv("nameplateShowEnemyPets", "check", "The game shows enemy pets", "Without this the game makes no plate for them, so Mentor has nothing to draw on."), cv({ "nameplateShowFriendlyPlayerPets", "nameplateShowFriendlyPets" }, "check", "The game shows friendly pets", "Without this the game makes no plate for your pet and those of your group.")
local ETOT, FNPC = cv("nameplateShowEnemyTotems", "check", "The game shows enemy totems", "Without this the game makes no plate for them."), cv({ "nameplateShowFriendlyNPCs", "nameplateShowFriendlyNpcs" }, "check", "The game shows friendly NPCs", "Without this the game makes no plate for them.")
local FPLA = cv({ "nameplateShowFriendlyPlayers", "nameplateShowFriends" }, "check", "The game shows friendly players", "Without this the game makes no plate for them.")
-- ---------- single creatures ----------
local function addNpc(u)
  local id, nm = P.NpcId(u), str(A.Safe(_G.UnitName, u))
  if not (id and nm) or A.Yes(_G.UnitIsPlayer, u) or A.Yes(_G.UnitPlayerControlled, u) then ns.Say("Target a creature or an NPC first."); return end
  local l = P.Npcs(); l[id] = l[id] or { name = nm }; P.cur = id; P.Refresh()
end
local function drawNpcs(v, again)
  local l = P.Npcs(); local ids = {}; for id in pairs(l) do ids[#ids + 1] = id end table.sort(ids, function(a, b) return tostring(l[a].name) < tostring(l[b].name) end)
  local function done() P.Refresh(); again() end
  v:Button("Add my target", function() addNpc("target"); again() end, "Adds the creature or NPC you have targeted to this list.")
  if #ids == 0 then v:Text("Target a creature, then press the button.", true); return end
  if not (P.cur and l[P.cur]) then P.cur = ids[1] end
  if #ids > 1 then local ch = {}; for _, id in ipairs(ids) do ch[#ch + 1] = { id, l[id].name } end v:Dropdown("Creature", P.cur, ch, function(x) P.cur = x; again() end, "Which one you are changing.") end
  local e = l[P.cur]
  v:Input("Name for " .. e.name, e.as or "", function(t) t = t:match("^%s*(.-)%s*$"); e.as = t ~= "" and t or nil; done() end, "Your own name for it, on its plate. Empty: its real name.")
  v:Check("Own bar color", type(e.color) == "table", function(x) e.color = x and { 1, .45, .9 } or nil; done() end, "Its bar always has this color, also when threat would change it.")
  if type(e.color) == "table" then v:Color("Color", e.color, function(r, gr, b) e.color = { r, gr, b }; done() end, "The color of its bar.") end
  v:Slider("Size", e.k or 1, .5, 2.5, .05, function(x) e.k = x ~= 1 and x or nil; done() end, "1 is as big as the others.")
  v:Check("Hide its plate", e.hide == true, function(x) e.hide = x or nil; done() end, "Mentor draws no plate for it.")
  v:Button("Remove " .. e.name, function() l[P.cur] = nil; P.cur = nil; done() end, "Takes it off this list: it looks like the others again.")
end
P.Plan = {
  note = function()      -- a line over the plate pages while Mentor's plates are off
    if g("ps_on") == true then return end
    local r = P.Rivals()[1]; return r and (r .. " draws your plates now.") or "Mentor's plates are off.", r and "Switch" or "Turn on", function() if r then P.Setup() else S.Set("nameplates", "ps_mode", "replace"); S.Set("nameplates", "ps_on", true) end end
  end,
  stage = P.Stage,
  groups = {
    { "Enemies", {
      { id = "style", label = "Style", icon = IC .. "INV_Misc_Spyglass_02", plate = true, on = "ps_on", hint = "Pick a look first. The other pages change its parts.", cards = {
        { "Start", { { "ps_on", "Use Mentor's plates" }, { "ps_look", "Look" } } },
        { "When", { { "ps_enemy", "Enemy plates" }, { "ps_hurt", "Full health: only the name" }, { "ps_ooc", "Out of a fight" } } },
        { "Text", { { "ps_font", "Font for all text" }, { "ps_outline", "Outline" }, { "ps_shadow", "Shadow" } } },
        { "Size", { { "ps_scale", "Overall" }, { "ps_w", "Bar width" }, { "ps_h", "Bar height" }, { "ps_alpha", "How solid" } } },
        { "Position", { { "ps_x", "Left or right" }, { "ps_y", "Up or down" }, { "ps_room", "Keep plates apart" }, { "ps_mode", "Other plates" } } } } },
      { id = "health", label = "Health", icon = IC .. "INV_Potion_54", plate = true, hint = "The bar, its color and the numbers on it.", cards = {
        { "Numbers", { { "ps_hptext", "Show" }, { "ps_hppos", "Place", no("ps_hptext", "none") }, { "ps_hfont", "Font", no("ps_hptext", "none") }, { "ps_hpsize", "Text size", no("ps_hptext", "none") }, { "ps_col_hp", "Text color", no("ps_hptext", "none") } } },
        { "Bar", { { "ps_tex", "Texture" }, { "ps_border", "Border" }, { "ps_col_border", "Border color", no("ps_border", "none") }, { "ps_gloss", "Shine" }, { "ps_col_bg", "Behind the bar" }, { "ps_bga", "How solid behind it" } } },
        { "Color", { { "ps_color", "Color by" }, { "ps_col_good", "Threat is fine", is("ps_color", "smart") }, { "ps_col_warn", "Threat is close", is("ps_color", "smart") }, { "ps_col_bad", "Threat is wrong", is("ps_color", "smart") }, { "ps_col_calm", "Not after you", is("ps_color", "threat") }, { "ps_col_custom", "Your color", is("ps_color", "custom") }, { "ps_col_hostile", "Enemies", no("ps_color", "custom") }, { "ps_col_neutral", "Neutral", no("ps_color", "custom") }, { "ps_col_friend", "Friendly", no("ps_color", "custom") }, { "ps_tapped", "Show tapped" }, { "ps_col_tap", "Tapped", "ps_tapped" } } },
        { "Own color for", { { "ps_kq", "Quest targets" }, { "ps_kb", "Bosses and rares" }, { "ps_kc", "Casters" }, { "ps_ke", "Elites" }, { "ps_col_kq", "Quest target color", "ps_kq" }, { "ps_col_kb", "Boss and rare color", "ps_kb" }, { "ps_col_kc", "Caster color", "ps_kc" }, { "ps_col_ke", "Elite color", "ps_ke" } } },
        { "More", { { "ps_thr", "Threat percent" }, { "ps_power", "Mana bar" }, { "ps_powh", "Mana bar height", "ps_power" }, { "ps_col_pow", "Mana bar color", "ps_power" } } },
        { "Low health", { { "ps_exec", "Below percent" }, { "ps_col_exec", "Bar color", function() return (tonumber(g("ps_exec")) or 0) > 0 end }, { "ps_execline", "Mark the spot", function() return (tonumber(g("ps_exec")) or 0) > 0 end } } } } },
      { id = "name", label = "Name", icon = IC .. "INV_Scroll_03", plate = true, hint = "The name and the small marks around it.", cards = {
        { "Name", { { "ps_name", "Show the name" }, { "ps_nfont", "Font", "ps_name" }, { "ps_nsize", "Text size", "ps_name" }, { "ps_npos", "Place", "ps_name" }, { "ps_nx", "Left or right", "ps_name" }, { "ps_ny", "Up or down", "ps_name" }, { "ps_nfit", "Long names", "ps_name" } } },
        { "Name color", need = "ps_name", { { "ps_ncolor", "Color by" }, { "ps_ncol_own", "Your color", is("ps_ncolor", "custom") }, { "ps_nclass", "Players in class color", is("ps_ncolor", "kind") }, { "ps_ncol_enemy", "Enemies", is("ps_ncolor", "kind") }, { "ps_ncol_neutral", "Neutral", is("ps_ncolor", "kind") }, { "ps_ncol_friend", "Friendly NPCs", is("ps_ncolor", "kind") }, { "ps_ncol_player", "Players", function() return g("ps_ncolor") == "kind" and g("ps_nclass") == false end }, { "ps_ncol_pet", "Pets and totems", is("ps_ncolor", "kind") } } },
        { "Level", { { "ps_level", "Show the level" }, { "ps_lvpos", "Place", "ps_level" }, { "ps_lvcolor", "Color", "ps_level" }, { "ps_col_level", "Level color", is("ps_lvcolor", "own") } } },
        { "Beside it", { { "ps_badge", "Elite and rare" }, { "ps_quest", "Quest progress" }, { "ps_cls", "Class picture" }, { "ps_sub", "Guild or job" }, { "ps_subsize", "Guild or job size", "ps_sub" }, { "ps_col_sub", "Guild or job color", "ps_sub" } } },
        { "Raid mark", { { "ps_mark", "Show raid marks" }, { "ps_msize", "Size", "ps_mark" }, { "ps_mpos", "Place", "ps_mark" } } } } },
      { id = "casts", label = "Casts", icon = IC .. "Spell_Fire_FlameBolt", plate = true, on = "ps_cast", hint = "What a creature is casting and whether you can stop it.", cards = {
        { "Cast bar", { { "ps_cast", "Show casts" }, { "ps_ch", "Height", "ps_cast" }, { "ps_cw", "Width in percent", "ps_cast" }, { "ps_cpos", "Place", "ps_cast" }, { "ps_cx", "Left or right", "ps_cast" }, { "ps_cy", "Up or down", "ps_cast" } } },
        { "On the bar", need = "ps_cast", { { "ps_ctext", "Spell name" }, { "ps_cwho", "Who it is aimed at" }, { "ps_ctime", "Time left" }, { "ps_cicon", "Spell picture" }, { "ps_shield", "Shield" }, { "ps_ciside", "Picture side", "ps_cicon" }, { "ps_ciadd", "Picture bigger by", "ps_cicon" } } },
        { "Text", need = "ps_cast", { { "ps_cfont", "Font" }, { "ps_csize", "Text size" }, { "ps_col_ctext", "Text color" } } },
        { "Colors", need = "ps_cast", { { "ps_kick", "Show when you can stop it" }, { "ps_col_kick", "You can stop it", "ps_kick" }, { "ps_col_cast", "Casting" }, { "ps_col_nocast", "Cannot be stopped" }, { "ps_chan", "Own color for channels" }, { "ps_col_chan", "Channels", "ps_chan" }, { "ps_col_stop", "Interrupted" } } } } },
      { id = "debuffs", label = "Debuffs", icon = IC .. "Spell_Shadow_AbominationExplosion", plate = true, on = "ps_deb", hint = "Your own debuffs, over the plate.", cards = {
        { "Debuffs", { { "ps_deb", "Show debuffs" }, { "ps_debwho", "Whose", "ps_deb" }, { "ps_debmax", "How many", "ps_deb" }, { "ps_buffs", "Their buffs too" } } },
        { "Look", { { "ps_debsize", "Size" }, { "ps_debshape", "Shape" }, { "ps_debtime", "Seconds left" }, { "ps_debfont", "Seconds text size", "ps_debtime" }, { "ps_debstack", "Stack text size" }, { "ps_debedge", "Edge color by type" } } },
        { "Place", { { "ps_debpos", "Place" }, { "ps_debalign", "Start" }, { "ps_debrow", "In one row" }, { "ps_debgap", "Space between" }, { "ps_deby", "Up or down" } } },
        { "Pick", need = "ps_deb", { { "ps_debonly", "Only these" }, { "ps_debhide", "Never these" } } } } },
      { id = "target", label = "Target", icon = IC .. "Ability_Hunter_SniperShot", plate = true, hint = "How your target stands out from the rest.", cards = {
        { "Your target", { { "ps_target", "Make it bigger" }, { "ps_arrows", "Arrows" }, { "ps_glow", "Glow" }, { "ps_combo", "Combo points" }, { "ps_tscale", "How much bigger", "ps_target" }, { "ps_col_target", "Edge color" }, { "ps_arrow", "Arrow look", "ps_arrows" }, { "ps_asize", "Arrow size", "ps_arrows" }, { "ps_tbar", "Own bar color" }, { "ps_col_tbar", "Bar color", "ps_tbar" } } },
        { "Your focus", { { "ps_focus", "Mark your focus" }, { "ps_fbar", "Color the bar too", "ps_focus" }, { "ps_col_focus", "Focus color", "ps_focus" } } },
        { "The others", { { "ps_hover", "Light under the mouse" }, { "ps_dim", "Fade those not fighting" }, { "ps_others", "How solid" }, { "ps_dimalpha", "Solid when not fighting", "ps_dim" }, { "ps_far", "Fade those out of reach" }, { "ps_fara", "Solid when out of reach", "ps_far" } } } } },
    } },
    { "Others", {
      { id = "pets", label = "Pets, people", icon = IC .. "Ability_Hunter_BeastTaming", plate = true, hint = "Pets, totems, small creatures, friendly players and NPCs.", cards = {
        { "Enemy pets", { { "ps_pets", "Show" }, { "ps_petk", "Size", no("ps_pets", "none") }, { "ps_petc", "Own color for pets and totems" }, { "ps_col_pet", "Pet color", "ps_petc" }, EPET } },
        { "Your side's pets", { { "ps_mypet", "Your pet" }, { "ps_gpet", "Pets of others" }, FPET } },
        { "Totems", { { "ps_tot", "Show" }, { "ps_totk", "Size", no("ps_tot", "none") }, ETOT } },
        { "Small creatures", { { "ps_minor", "Show" }, { "ps_mink", "Size", no("ps_minor", "none") } } },
        { "Friendly players", { { "ps_friends", "Show" }, { "ps_fstyle", "As", "ps_friends" }, FPLA } },
        { "Friendly NPCs", { { "ps_fnpc", "Show" }, FNPC } } } },
      { id = "mobs", label = "Creatures", icon = IC .. "INV_Misc_Head_Dragon_01", plate = true, words = "npc mob creature rename own name color size hide ignore blacklist", hint = "One creature: its own name, color and size, or no plate.", cards = { { "One creature", {}, draw = drawNpcs } } },
      { id = "game", label = "Game", icon = IC .. "INV_Misc_Gear_01", plate = true, hint = "The game's own options: which plates exist at all, and how far.", cards = {
        { "The game makes plates for", { cv("nameplateShowEnemies", "check", "Enemies", "Enemy plates on or off."), cv("nameplateShowEnemyMinus", "check", "Small enemies", "The weak ones in a pack."), cv("nameplateShowEnemyGuardians", "check", "Enemy guardians", "Summoned helpers."), cv("nameplateShowAll", "check", "Also out of a fight", "Off: plates only for those fighting you and your target.") } },
        { "Distance and space", { STACK, cv("nameplateMaxDistance", "slider", "How far you see them", "In yards. The game may not allow the highest values.", 10, 60, 1), cv("nameplateOverlapV", "slider", "Space up and down", "How close plates may come to each other, one over the other.", .2, 2.5, .05), cv("nameplateOverlapH", "slider", "Space side to side", "How close plates may come to each other, side by side.", .2, 2.5, .05), cv("nameplateOccludedAlphaMult", "slider", "Solid behind a wall", "How solid the plate of a creature is that you cannot see.", 0, 1, .05) } } } },
    } },
    { "Icons", {
      { id = "npcs", label = "NPCs", icon = IC .. "INV_Misc_Coin_01", on = "on", hint = "A picture over NPCs worth finding.", cards = {
        { "NPC icons", { { "on", "Show NPC icons" }, { "npcplates", "Plates on friendly NPCs", "on" }, { "namesonly", "Only their names", "on" }, { "stack", "Every icon they have", "on" }, { "tips", "Explain on hover", "on" } } },
        { "Which", need = "on", { { "repair", "Repair" }, { "vendor", "Vendors" }, { "trainer", "Class trainers" }, { "onlyMine", "Only my class", "trainer" }, { "prof", "Profession trainers" }, { "flight", "Flight masters" }, { "inn", "Innkeepers" }, { "bank", "Bankers" }, { "auction", "Auctioneers" }, { "stable", "Stable masters" }, { "guard", "Guards" }, { "escort", "Escort quests" }, { "transmog", "Transmogrifiers" }, { "quartermaster", "PvP quartermasters" } } },
        { "Look", need = "on", { { "size", "Size" }, { "alpha", "How solid" }, { "pos", "Place" }, { "x", "Left or right" }, { "y", "Up or down" } } },
        { "Boss skull", { { "boss", "Skull beside a boss" }, { "bossPos", "Place", "boss" }, { "bossSize", "Size", "boss" } } } } },
      { id = "quests", label = "Quests", icon = IC .. "INV_Misc_Note_01", on = "q_on", hint = "The ! and ? over quest givers.", cards = {
        { "Quest marks", { { "q_on", "Show quest marks" }, { "q_showA", "Offers a quest  !", "q_on" }, { "q_showT", "Takes a quest  ?", "q_on" }, { "q_scan", "Spot them early", "q_on" } } },
        { "The mark", need = "q_on", { { "q_size", "Size" }, { "q_alpha", "How solid" }, { "q_outline", "Outline" }, { "q_colA", "Color of  !" }, { "q_colT", "Color of  ?" }, { "q_anim", "Movement" }, { "q_speed", "Speed" }, { "q_x", "Left or right" }, { "q_y", "Up or down" } } },
        { "Light behind it", need = "q_on", { { "q_glow", "Show the light" }, { "q_pulse", "Pulse", "q_glow" }, { "q_follow", "Same color as the mark", "q_glow" }, { "q_shape", "Shape", "q_glow" }, { "q_ring", "Size", "q_glow" }, { "q_glowA", "Strength", "q_glow" } } },
        { "The game's own mark", need = "q_on", { { "q_cover", "Cover it" }, { "q_coverY", "Height", "q_cover" } } } } },
      { id = "drops", label = "Drops", icon = IC .. "INV_Box_PetCarrier_01", on = "d_on", hint = "What a creature can drop, over its plate.", cards = {
        { "Drop icons", { { "d_on", "Show drop icons" }, { "d_tips", "Explain on hover", "d_on" } } },
        { "Which", need = "d_on", { { "d_legend", "Legendary" }, { "d_epic", "Epic" }, { "d_rare", "Rare" }, { "d_mount", "Mounts" }, { "d_pet", "Pets" }, { "d_recipe", "Recipes" } } },
        { "Look", need = "d_on", { { "d_max", "How many" }, { "d_size", "Size" }, { "d_alpha", "How solid" }, { "d_pos", "Place" }, { "d_x", "Left or right" }, { "d_y", "Up or down" } } } } },
    } },
    { "Players", {
      { id = "friends", label = "Friend marks", icon = IC .. "Achievement_GuildPerk_EverybodysFriend", on = "m_on", hint = "Make your group, friends and guild easy to spot.", cards = {
        { "Name marks", { { "m_on", "Mark people I know" } } },
        { "Who", need = "m_on", { { "m_party", "Party and raid" }, { "m_friends", "Friends" }, { "m_bnet", "Battle.net friends" }, { "m_guild", "Guild" }, { "m_col_party", "Party color", "m_party" }, { "m_col_friends", "Friends color", "m_friends" }, { "m_col_bnet", "Battle.net color", "m_bnet" }, { "m_col_guild", "Guild color", "m_guild" } } },
        { "Text", need = "m_on", { { "m_showName", "Name" }, { "m_showTag", "Group word" }, { "m_classColorName", "Class color" }, { "m_hideOwn", "Hide the plate's name" }, { "m_size", "Size" }, { "m_pos", "Place" } } },
        { "Look", need = "m_on", { { "m_bar", "Color bar" }, { "m_icon", "Picture" }, { "m_box", "Background" }, { "m_border", "Border" }, { "m_shape", "Border shape", function() return g("m_border") ~= "none" end }, { "m_pulse", "Pulse" } } } } },
    } },
  },
}
function P.Preview()
  ns.Preview.Show("nameplates", "Plates preview", function(p)
    local host = p.f.body; local w, h = P.Samples(host, 0, 0)
    p:Box(0, 0, math.max(220, w), h, .13, .15, .13, .96)
  end)
end

-- ---------- the looks, and the window that switches over ----------
P.LOOKS = {
  { "mentor", "Mentor", "Name on top, your debuffs over it, percent on the bar.", { ps_w = 128, ps_h = 13, ps_tex = "flat", ps_gloss = true, ps_border = "thin", ps_npos = "left", ps_nsize = 11, ps_hpsize = 9, ps_csize = 9, ps_outline = "outline", ps_hptext = "percent", ps_ch = 10, ps_debsize = 22, ps_arrows = true, ps_glow = true, ps_font = "mentor" } },
  { "bar", "Bold", "A tall bar with the name inside it. Easy to read from far.", { ps_w = 150, ps_h = 20, ps_tex = "flat", ps_gloss = true, ps_border = "thin", ps_npos = "barleft", ps_nsize = 11, ps_hpsize = 9, ps_csize = 9, ps_outline = "outline", ps_hptext = "percent", ps_ch = 13, ps_debsize = 24, ps_arrows = true, ps_glow = true, ps_font = "mentor" } },
  { "slim", "Slim", "A thin line: the most room on your screen.", { ps_w = 110, ps_h = 6, ps_tex = "flat", ps_gloss = false, ps_border = "thin", ps_npos = "above", ps_nsize = 10, ps_hpsize = 8, ps_csize = 8, ps_outline = "outline", ps_hptext = "none", ps_ch = 6, ps_debsize = 18, ps_arrows = false, ps_glow = true, ps_font = "mentor" } },
  { "classic", "Classic", "Close to the game: its font and its bar.", { ps_w = 120, ps_h = 11, ps_tex = "blizzard", ps_gloss = false, ps_border = "thick", ps_npos = "above", ps_nsize = 11, ps_hpsize = 9, ps_csize = 9, ps_outline = "outline", ps_hptext = "none", ps_ch = 10, ps_debsize = 20, ps_arrows = false, ps_glow = false, ps_font = "game" } },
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
  { key = "ps_hover", default = true, kind = "check", label = "Mouse", tip = "A light on the plate under your mouse.", tab = "Target" },
  { key = "ps_combo", default = true, kind = "check", class = { ROGUE = true, DRUID = true }, label = "Combo", tip = "Your combo points under your target's bar.", tab = "Target", preview = true },
  { key = "ps_quest", default = true, kind = "check", label = "Quest", tip = "How far you are beside a creature you still need for a quest, like 3/8.", tab = "Name and level", preview = true },
  { key = "ps_room", default = true, kind = "check", label = "Room", tip = "Plates in a pack keep the distance that fits Mentor's size. Off: the game decides.", tab = "Plates" },
  { key = "ps_deb", default = true, kind = "check", label = "Debuffs", tip = "Your own debuffs over the plate, with the time left.", tab = "Debuffs", preview = true },
  { key = "ps_debsize", default = 22, kind = "slider", min = 12, max = 40, step = 1, label = "Size", tip = "How big the debuff pictures are.", tab = "Debuffs", preview = true },
  { key = "ps_debmax", default = 5, kind = "slider", min = 1, max = 12, step = 1, label = "Most", tip = "How many are shown at most.", tab = "Debuffs", preview = true },
  { key = "ps_debtime", default = true, kind = "check", label = "Seconds", tip = "The seconds left as a number on the picture.", tab = "Debuffs", preview = true },
  { key = "ps_x", default = 0, kind = "slider", min = -60, max = 60, step = 1, label = "Move sideways", tip = "Nudge the whole plate left or right.", tab = "Plates", preview = true },
  { key = "ps_y", default = 0, kind = "slider", min = -40, max = 60, step = 1, label = "Move up or down", tip = "Nudge the whole plate up or down.", tab = "Plates", preview = true },
  { key = "ps_scale", default = 1, kind = "slider", min = .6, max = 1.6, step = .1, label = "Scale", tip = "Size of the whole plate.", tab = "Plates", preview = true },
  { key = "ps_alpha", default = 1, kind = "slider", min = .3, max = 1, step = .1, label = "See-through", tip = "1 is solid, lower is fainter.", tab = "Plates", preview = true },
  { key = "ps_dim", default = true, kind = "check", label = "Combat dim", tip = "While you are in a fight, creatures that are NOT in the fight are drawn faint, so you can see which ones a stray hit would pull. Out of a fight every plate is solid.", tab = "Plates", preview = true },
  { key = "ps_dimalpha", default = .35, kind = "slider", min = .1, max = .9, step = .05, label = "Dim level", tip = "How faint a creature outside your fight is drawn. Lower is fainter.", tab = "Plates", preview = true },
  { key = "ps_w", default = 128, kind = "slider", min = 50, max = 240, step = 2, label = "Width", tip = "Width of the health bar.", tab = "Health bar", preview = true },
  { key = "ps_h", default = 13, kind = "slider", min = 3, max = 30, step = 1, label = "Height", tip = "Height of the health bar.", tab = "Health bar", preview = true },
  { key = "ps_tex", default = "flat", kind = "choice", media = "statusbar", dropdown = true, label = "Texture", tip = "The look of the bar fill. Textures other addons bring are listed too.", choices = { { "flat", "Flat" }, { "blizzard", "Game" }, { "smooth", "Smooth" }, { "skill", "Skill bar" } }, tab = "Health bar", preview = true },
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
  { key = "ps_font", default = "mentor", kind = "choice", font = true, dropdown = true, label = "Font", tip = "The font of every text on the plate. Name, numbers and casts can each have their own.", choices = { { "mentor", "Mentor" }, { "game", "Game" } }, tab = "Name and level", preview = true },
  { key = "ps_ncolor", default = "white", kind = "choice", label = "Name colour", tip = "White; the bar's color; class color for players; Kind: a color for enemies, neutral ones, friendly NPCs, players and pets; or one color of your own.", choices = { { "white", "White" }, { "kind", "Kind" }, { "bar", "Bar" }, { "class", "Class" }, { "custom", "Own" } }, tab = "Name and level", preview = true },
  { key = "ps_outline", default = "outline", kind = "choice", label = "Outline", tip = "An outline round every text on the plate.", choices = { { "none", "None" }, { "outline", "Thin" }, { "thick", "Thick" } }, tab = "Name and level", preview = true },
  { key = "ps_cast", default = true, kind = "check", label = "Cast bar", tip = "A cast bar under the plate for spells and channels.", tab = "Cast bar", preview = true },
  { key = "ps_ch", default = 10, kind = "slider", min = 4, max = 20, step = 1, label = "Height", tip = "Height of the cast bar.", tab = "Cast bar", preview = true },
  { key = "ps_cpos", default = "below", kind = "choice", label = "Place", tip = "Under or over the health bar.", choices = { { "below", "Below", "Interface\\Buttons\\Arrow-Down-Up" }, { "above", "Above", "Interface\\Buttons\\Arrow-Up-Up" } }, tab = "Cast bar", preview = true },
  { key = "ps_ctext", default = true, kind = "check", label = "Spell name", tip = "The spell's name on the bar.", tab = "Cast bar", preview = true },
  { key = "ps_ctime", default = true, kind = "check", label = "Time left", tip = "Seconds left on the cast.", tab = "Cast bar", preview = true },
  { key = "ps_cicon", default = true, kind = "check", label = "Spell icon", tip = "The spell's picture beside the bar.", tab = "Cast bar", preview = true },
  { key = "ps_shield", default = true, kind = "check", label = "Shield", tip = "A shield on casts you cannot interrupt.", tab = "Cast bar", preview = true },
  { key = "ps_col_cast", default = { 1, .8, .2 }, kind = "color", label = "Colour", tip = "Casts you can interrupt.", tab = "Cast bar", preview = true },
  { key = "ps_cwho", default = true, kind = "check", label = "Aim", tip = "Who the cast is aimed at, after its name. A red line under the bar: it is you.", tab = "Cast bar", preview = true },
  { key = "ps_kick", default = true, kind = "check", label = "Interrupt", tip = "The bar has its own colour while your interrupt is ready.", tab = "Cast bar", preview = true },
  { key = "ps_col_kick", default = { .2, .68, .32 }, kind = "color", label = "Ready colour", tip = "A cast you can stop right now.", tab = "Cast bar", preview = true },
  { key = "ps_col_nocast", default = { .6, .6, .65 }, kind = "color", label = "No interrupt", tip = "Colour (no interrupt). Casts you cannot interrupt.", tab = "Cast bar", preview = true },
  { key = "ps_mark", default = true, kind = "check", label = "Raid mark", tip = "The skull, X, star and the other raid marks on the plate.", tab = "Icons", preview = true },
  { key = "ps_msize", default = 18, kind = "slider", min = 10, max = 40, step = 1, label = "Mark size", tip = "How big the raid mark is.", tab = "Icons", preview = true },
  { key = "ps_mpos", default = "left", kind = "choice", label = "Mark place", tip = "Where the raid mark sits.", choices = { { "left", "Left", "Interface\\Buttons\\UI-SpellbookIcon-PrevPage-Up" }, { "above", "Above", "Interface\\Buttons\\Arrow-Up-Up" }, { "right", "Right", "Interface\\Buttons\\UI-SpellbookIcon-NextPage-Up" } }, tab = "Icons", preview = true },
  { key = "ps_shadow", default = false, kind = "check", label = "Shadow", tip = "A soft shadow behind every text on the plate.", tab = "Name and level", preview = true },
  { key = "ps_hurt", default = false, kind = "check", label = "Full health", tip = "A creature nobody has hurt yet shows only its name.", tab = "Plates", preview = true },
  { key = "ps_ooc", default = "bar", kind = "choice", label = "Calm", tip = "What plates show while neither you nor the creature is fighting. Your target always has its bar.", choices = { { "bar", "Bar" }, { "name", "Name only" }, { "none", "Nothing" } }, tab = "Plates", preview = true },
  { key = "ps_nfont", default = "same", kind = "choice", font = true, dropdown = true, label = "Name font", tip = "The font of names and levels.", choices = { { "same", "Same as all" }, { "mentor", "Mentor" }, { "game", "Game" } }, tab = "Name and level", preview = true },
  { key = "ps_hfont", default = "same", kind = "choice", font = true, dropdown = true, label = "Number font", tip = "The font of the numbers: health, threat, debuff seconds and stacks.", choices = { { "same", "Same as all" }, { "mentor", "Mentor" }, { "game", "Game" } }, tab = "Health bar", preview = true },
  { key = "ps_cfont", default = "same", kind = "choice", font = true, dropdown = true, label = "Cast font", tip = "The font on the cast bar.", choices = { { "same", "Same as all" }, { "mentor", "Mentor" }, { "game", "Game" } }, tab = "Cast bar", preview = true },
  { key = "ps_nx", default = 0, kind = "slider", min = -80, max = 80, step = 1, label = "Name sideways", tip = "Moves the name left or right.", tab = "Name and level", preview = true },
  { key = "ps_ny", default = 0, kind = "slider", min = -40, max = 40, step = 1, label = "Name up or down", tip = "Moves the name up or down.", tab = "Name and level", preview = true },
  { key = "ps_nfit", default = "cut", kind = "choice", label = "Long names", tip = "Cut: as wide as the plate. Full: never cut. Short: D. Pillager. Last: only the last word.", choices = { { "cut", "Cut" }, { "full", "Full" }, { "short", "Short" }, { "last", "Last" } }, tab = "Name and level", preview = true },
  { key = "ps_ncol_own", default = { 1, 1, 1 }, kind = "color", label = "Own name color", tip = "The color of every name.", tab = "Name and level", preview = true },
  { key = "ps_nclass", default = true, kind = "check", label = "Class names", tip = "Players have their class color.", tab = "Name and level", preview = true },
  { key = "ps_ncol_enemy", default = { 1, .45, .4 }, kind = "color", label = "Enemy names", tip = "Names of those who attack you.", tab = "Name and level", preview = true },
  { key = "ps_ncol_neutral", default = { 1, .9, .4 }, kind = "color", label = "Neutral names", tip = "Names of those who leave you alone until you hit them.", tab = "Name and level", preview = true },
  { key = "ps_ncol_friend", default = { .5, 1, .5 }, kind = "color", label = "Friendly names", tip = "Names of friendly NPCs.", tab = "Name and level", preview = true },
  { key = "ps_ncol_player", default = { .6, .78, 1 }, kind = "color", label = "Player names", tip = "Names of players.", tab = "Name and level", preview = true },
  { key = "ps_ncol_pet", default = { .8, .68, 1 }, kind = "color", label = "Pet names", tip = "Names of pets and totems.", tab = "Name and level", preview = true },
  { key = "ps_lvpos", default = "before", kind = "choice", label = "Level place", tip = "Before or after the name.", choices = { { "before", "Before" }, { "after", "After" } }, tab = "Name and level", preview = true },
  { key = "ps_lvcolor", default = "hard", kind = "choice", label = "Level color", tip = "By how hard it is for you, or one color.", choices = { { "hard", "Difficulty" }, { "own", "Own" } }, tab = "Name and level", preview = true },
  { key = "ps_col_level", default = { 1, .82, 0 }, kind = "color", label = "Level own color", tip = "The color of the level.", tab = "Name and level", preview = true },
  { key = "ps_cls", default = false, kind = "check", label = "Class picture", tip = "The class of a player beside the bar. Good in PvP.", tab = "Name and level", preview = true },
  { key = "ps_sub", default = false, kind = "check", label = "Guild", tip = "The guild of a player or the job of an NPC, under plates that are only a name.", tab = "Name and level", preview = true },
  { key = "ps_subsize", default = 9, kind = "slider", min = 6, max = 18, step = 1, label = "Guild size", tip = "Size of the guild or job.", tab = "Name and level", preview = true },
  { key = "ps_col_sub", default = { .75, .78, .85 }, kind = "color", label = "Guild color", tip = "Color of the guild or job.", tab = "Name and level", preview = true },
  { key = "ps_hppos", default = "right", kind = "choice", label = "Number place", tip = "Where the numbers sit on the bar.", choices = { { "left", "Left" }, { "center", "Center" }, { "right", "Right" } }, tab = "Health bar", preview = true },
  { key = "ps_hpsize", default = 9, kind = "slider", min = 6, max = 20, step = 1, label = "Number size", tip = "Size of the numbers on the bar.", tab = "Health bar", preview = true },
  { key = "ps_col_hp", default = { 1, 1, 1 }, kind = "color", label = "Number color", tip = "Color of the numbers on the bar.", tab = "Health bar", preview = true },
  { key = "ps_col_border", default = { 0, 0, 0 }, kind = "color", label = "Border color", tip = "The frame round the bar.", tab = "Health bar", preview = true },
  { key = "ps_col_bg", default = { 0, 0, 0 }, kind = "color", label = "Back color", tip = "Behind the health and cast bar.", tab = "Health bar", preview = true },
  { key = "ps_bga", default = 0.65, kind = "slider", min = 0, max = 1, step = 0.05, label = "Back solid", tip = "How solid the part behind the bar is.", tab = "Health bar", preview = true },
  { key = "ps_col_hostile", default = { .85, .2, .2 }, kind = "color", label = "Enemy color", tip = "Bar of those who attack you.", tab = "Health bar", preview = true },
  { key = "ps_col_neutral", default = { 1, .85, .2 }, kind = "color", label = "Neutral color", tip = "Bar of those who leave you alone until you hit them.", tab = "Health bar", preview = true },
  { key = "ps_col_friend", default = { .2, .8, .3 }, kind = "color", label = "Friendly color", tip = "Bar of friendly ones.", tab = "Health bar", preview = true },
  { key = "ps_col_tap", default = { .55, .55, .58 }, kind = "color", label = "Tapped color", tip = "Somebody else hit it first.", tab = "Health bar", preview = true },
  { key = "ps_kq", default = false, kind = "check", label = "Quest color", tip = "Creatures you still need for a quest have their own bar color. Threat comes first in a group.", tab = "Health bar", preview = true },
  { key = "ps_col_kq", default = { 1, .7, .2 }, kind = "color", label = "Quest target color", tip = "Bar of a creature you need.", tab = "Health bar", preview = true },
  { key = "ps_kb", default = false, kind = "check", label = "Boss color", tip = "Bosses and rares have their own bar color.", tab = "Health bar", preview = true },
  { key = "ps_col_kb", default = { .8, .4, 1 }, kind = "color", label = "Boss bar color", tip = "Bar of bosses and rares.", tab = "Health bar", preview = true },
  { key = "ps_kc", default = false, kind = "check", label = "Caster color", tip = "Creatures with mana have their own bar color.", tab = "Health bar", preview = true },
  { key = "ps_col_kc", default = { .3, .6, 1 }, kind = "color", label = "Caster bar color", tip = "Bar of casters.", tab = "Health bar", preview = true },
  { key = "ps_ke", default = false, kind = "check", label = "Elite color", tip = "Elites have their own bar color.", tab = "Health bar", preview = true },
  { key = "ps_col_ke", default = { 1, .5, .35 }, kind = "color", label = "Elite bar color", tip = "Bar of elites.", tab = "Health bar", preview = true },
  { key = "ps_thr", default = false, kind = "check", label = "Threat percent", tip = "How close you are to having it on you, beside the bar. 100% is yours.", tab = "Health bar", preview = true },
  { key = "ps_power", default = false, kind = "check", label = "Mana", tip = "A thin mana bar under the health of casters.", tab = "Health bar", preview = true },
  { key = "ps_powh", default = 3, kind = "slider", min = 1, max = 10, step = 1, label = "Mana height", tip = "Height of the mana bar.", tab = "Health bar", preview = true },
  { key = "ps_col_pow", default = { .25, .45, 1 }, kind = "color", label = "Mana color", tip = "Color of the mana bar.", tab = "Health bar", preview = true },
  { key = "ps_cw", default = 100, kind = "slider", min = 40, max = 160, step = 5, label = "Cast wide", tip = "In percent of the health bar.", tab = "Cast bar", preview = true },
  { key = "ps_cx", default = 0, kind = "slider", min = -80, max = 80, step = 1, label = "Cast sideways", tip = "Moves the cast bar left or right.", tab = "Cast bar", preview = true },
  { key = "ps_cy", default = 0, kind = "slider", min = -40, max = 40, step = 1, label = "Cast up or down", tip = "Moves the cast bar up or down.", tab = "Cast bar", preview = true },
  { key = "ps_ciside", default = "left", kind = "choice", label = "Picture side", tip = "Which side of the cast bar the spell picture is on.", choices = { { "left", "Left" }, { "right", "Right" } }, tab = "Cast bar", preview = true },
  { key = "ps_ciadd", default = 4, kind = "slider", min = 0, max = 24, step = 1, label = "Picture bigger", tip = "How much bigger than the bar the spell picture is.", tab = "Cast bar", preview = true },
  { key = "ps_csize", default = 9, kind = "slider", min = 6, max = 20, step = 1, label = "Cast text size", tip = "Size of the text on the cast bar.", tab = "Cast bar", preview = true },
  { key = "ps_col_ctext", default = { 1, 1, 1 }, kind = "color", label = "Cast text color", tip = "Color of the text on the cast bar.", tab = "Cast bar", preview = true },
  { key = "ps_chan", default = false, kind = "check", label = "Channels", tip = "Channeled spells have their own color.", tab = "Cast bar", preview = true },
  { key = "ps_col_chan", default = { .45, .75, 1 }, kind = "color", label = "Channel color", tip = "A channeled spell.", tab = "Cast bar", preview = true },
  { key = "ps_col_stop", default = { .85, .25, .2 }, kind = "color", label = "Interrupted", tip = "The bar for a moment after a cast was stopped.", tab = "Cast bar", preview = true },
  { key = "ps_debwho", default = "mine", kind = "choice", label = "Whose", tip = "Only yours, or everybody's.", choices = { { "mine", "Mine" }, { "all", "All" } }, tab = "Debuffs", preview = true },
  { key = "ps_buffs", default = false, kind = "check", label = "Buffs", tip = "What helps the creature, with a green edge, after the debuffs.", tab = "Debuffs", preview = true },
  { key = "ps_debshape", default = "wide", kind = "choice", label = "Shape", tip = "Wide saves height.", choices = { { "wide", "Wide" }, { "square", "Square" } }, tab = "Debuffs", preview = true },
  { key = "ps_debfont", default = 11, kind = "slider", min = 6, max = 20, step = 1, label = "Seconds size", tip = "Size of the seconds on the picture.", tab = "Debuffs", preview = true },
  { key = "ps_debstack", default = 11, kind = "slider", min = 6, max = 20, step = 1, label = "Stack size", tip = "Size of the number of stacks.", tab = "Debuffs", preview = true },
  { key = "ps_debedge", default = false, kind = "check", label = "Type edge", tip = "The edge shows the type: magic, curse, poison, disease.", tab = "Debuffs", preview = true },
  { key = "ps_debpos", default = "above", kind = "choice", label = "Debuff place", tip = "Over or under the plate.", choices = { { "above", "Above" }, { "below", "Below" } }, tab = "Debuffs", preview = true },
  { key = "ps_debalign", default = "auto", kind = "choice", label = "Start", tip = "Where the row starts. Auto follows the name.", choices = { { "auto", "Auto" }, { "left", "Left" }, { "center", "Center" }, { "right", "Right" } }, tab = "Debuffs", preview = true },
  { key = "ps_debrow", default = 6, kind = "slider", min = 1, max = 12, step = 1, label = "In one row", tip = "The rest goes in a second row.", tab = "Debuffs", preview = true },
  { key = "ps_debgap", default = 3, kind = "slider", min = 0, max = 12, step = 1, label = "Gap", tip = "Space between two pictures.", tab = "Debuffs", preview = true },
  { key = "ps_deby", default = 0, kind = "slider", min = -40, max = 40, step = 1, label = "Debuffs up or down", tip = "Moves the row up or down.", tab = "Debuffs", preview = true },
  { key = "ps_debonly", default = "", kind = "input", label = "Only", tip = "Only these are shown. Names with a comma between them. Empty: all. In dungeons the game can hide the names, then all are shown.", tab = "Debuffs", preview = true },
  { key = "ps_debhide", default = "", kind = "input", label = "Never", tip = "These are never shown. Names with a comma between them.", tab = "Debuffs", preview = true },
  { key = "ps_arrow", default = "arrow", kind = "choice", label = "Arrow look", tip = "The marks beside your target.", choices = { { "arrow", "> <" }, { "double", ">> <<" }, { "out", "< >" }, { "bracket", "[ ]" } }, tab = "Target", preview = true },
  { key = "ps_asize", default = 1, kind = "slider", min = 0.5, max = 2.5, step = 0.1, label = "Arrow size", tip = "How big the marks are.", tab = "Target", preview = true },
  { key = "ps_tbar", default = false, kind = "check", label = "Target bar", tip = "The bar of your target has its own color.", tab = "Target", preview = true },
  { key = "ps_col_tbar", default = { .95, .35, .85 }, kind = "color", label = "Target bar color", tip = "Bar of your target.", tab = "Target", preview = true },
  { key = "ps_focus", default = true, kind = "check", label = "Focus", tip = "The creature you set as focus has an edge and glow in its own color.", tab = "Target", preview = true },
  { key = "ps_fbar", default = false, kind = "check", label = "Focus bar", tip = "Its bar has that color too.", tab = "Target", preview = true },
  { key = "ps_col_focus", default = { .2, .85, .85 }, kind = "color", label = "Focus color", tip = "Edge, glow and bar of your focus.", tab = "Target", preview = true },
  { key = "ps_far", default = false, kind = "check", label = "Reach", tip = "Plates you cannot reach with your main attack step back.", tab = "Target", preview = true },
  { key = "ps_fara", default = 0.45, kind = "slider", min = 0.1, max = 1, step = 0.05, label = "Far", tip = "How solid a plate out of reach is.", tab = "Target", preview = true },
  { key = "ps_pets", default = "bar", kind = "choice", label = "Enemy pets", tip = "Pets of enemy players and creatures.", choices = { { "bar", "Bar" }, { "name", "Name only" }, { "none", "Nothing" } }, tab = "Pets", preview = true },
  { key = "ps_petk", default = 1, kind = "slider", min = 0.4, max = 1.6, step = 0.05, label = "Pet size", tip = "Against the other plates.", tab = "Pets", preview = true },
  { key = "ps_petc", default = false, kind = "check", label = "Pet color", tip = "Pets and totems have their own bar color.", tab = "Pets", preview = true },
  { key = "ps_col_pet", default = { .7, .55, .95 }, kind = "color", label = "Pet bar color", tip = "Bar of pets and totems.", tab = "Pets", preview = true },
  { key = "ps_mypet", default = false, kind = "check", label = "Your pet", tip = "A plate for your own pet.", tab = "Pets", preview = true },
  { key = "ps_gpet", default = false, kind = "check", label = "Group pets", tip = "Plates for friendly pets and totems that are not yours.", tab = "Pets", preview = true },
  { key = "ps_tot", default = "bar", kind = "choice", label = "Totems", tip = "Enemy totems.", choices = { { "bar", "Bar" }, { "name", "Name only" }, { "none", "Nothing" } }, tab = "Pets", preview = true },
  { key = "ps_totk", default = 1, kind = "slider", min = 0.4, max = 1.6, step = 0.05, label = "Totem size", tip = "Against the other plates.", tab = "Pets", preview = true },
  { key = "ps_minor", default = "bar", kind = "choice", label = "Small ones", tip = "The weak creatures of a pack.", choices = { { "bar", "Bar" }, { "name", "Name only" }, { "none", "Nothing" } }, tab = "Pets", preview = true },
  { key = "ps_mink", default = 1, kind = "slider", min = 0.4, max = 1.6, step = 0.05, label = "Small size", tip = "Against the other plates.", tab = "Pets", preview = true },
  { key = "ps_fstyle", default = "bar", kind = "choice", label = "Friends as", tip = "Friendly players with a bar, or only their name.", choices = { { "bar", "Bar" }, { "name", "Name only" } }, tab = "Pets", preview = true },
  { key = "ps_fnpc", default = "none", kind = "choice", label = "Friendly NPCs", tip = "Mentor's plate on friendly NPCs. Nothing: the game's own stays.", choices = { { "none", "Nothing" }, { "name", "Name only" }, { "bar", "Bar" } }, tab = "Pets", preview = true },
})
ns.Mark("World/PlateStyle")

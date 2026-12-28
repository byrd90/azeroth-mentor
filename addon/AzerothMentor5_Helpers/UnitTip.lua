-- Unit tips: what a TipTac-style addon gives a unit tooltip, in Mentor's own way. Class or reaction colour on the name, a class icon, the raid mark,
-- who the unit is targeting, who in your group targets it, health numbers on the bar, a "can you take it" line with the experience it is worth, and a tooltip scale.
-- Every line has its own on/off. Nothing is hooked until the first unit tooltip is shown (Tips loads this body then). Another tooltip addon (TipTac) switches it off (detect).
local ns = AzerothMentor5NS
local U = {}
ns.UnitTip = U
local S, A = ns.Settings, ns.Api
local function get(k) return S.Get("unittip", k) end
local function on(k) return get(k) ~= false end

local function hex(r, g, b) return ("|cff%02x%02x%02x"):format(math.floor((r or 1) * 255 + .5), math.floor((g or 1) * 255 + .5), math.floor((b or 1) * 255 + .5)) end
-- "Label  value" on one line: a quiet blue-grey label, no colon, the value in its own colour (5.0.698: our own look)
local function kv(label, value) return "|cff8f9bb3" .. label .. "|r  " .. value end
local function classRGB(unit)
  local _, key = A.Safe(_G.UnitClass, unit)
  local c = key and _G.RAID_CLASS_COLORS and _G.RAID_CLASS_COLORS[key]
  if c then return c.r, c.g, c.b, key end
end
-- the colour a unit's name gets: players by class, creatures by how they feel about you (red hostile, yellow neutral, green friendly), dead and tapped in grey
function U.NameRGB(unit)
  if A.Yes(_G.UnitIsPlayer, unit) then
    local r, g, b = classRGB(unit); if r then return r, g, b end
  end
  if A.Yes(_G.UnitIsDead, unit) then return .6, .6, .6 end
  if A.Yes(_G.UnitIsTapDenied, unit) then return .6, .6, .6 end
  local rx = tonumber((A.Safe(_G.UnitReaction, unit, "player")))
  if rx then
    if rx <= 2 then return 1, .25, .25 elseif rx == 3 then return 1, .55, .2 elseif rx == 4 then return 1, .9, .3 else return .35, 1, .45 end
  end
  return 1, 1, 1
end
local function classIcon(key, size)
  if key and _G.C_Texture and _G.C_Texture.GetAtlasInfo and A.Safe(_G.C_Texture.GetAtlasInfo, "classicon-" .. key:lower()) then return ("|A:classicon-%s:%d:%d|a "):format(key:lower(), size, size) end
  local t = key and _G.CLASS_ICON_TCOORDS and _G.CLASS_ICON_TCOORDS[key]; if not t then return "" end
  return ("|TInterface\\TargetingFrame\\UI-CHARACTERFRAME-CLASSES:%d:%d:0:0:256:256:%d:%d:%d:%d|t "):format(size, size, t[1] * 256, t[2] * 256, t[3] * 256, t[4] * 256)
end
local function nm(unit)
  local n = A.Safe(_G.UnitName, unit); if not n then return nil end
  local r, g, b = U.NameRGB(unit)
  return hex(r, g, b) .. n .. "|r"
end
local function num(n)
  n = tonumber(n) or 0
  if n >= 1e6 then return ("%.1fm"):format(n / 1e6) elseif n >= 1e4 then return ("%.1fk"):format(n / 1e3) end
  return tostring(math.floor(n))
end
-- health as text: real numbers when the game gives them (players, group, pets), the percentage when it does not (creatures report 0-100)
function U.HealthText(unit)
  local ok, r = pcall(function()
    local hp, mx = A.Safe(_G.UnitHealth, unit), A.Safe(_G.UnitHealthMax, unit)
    local sec = _G.issecretvalue
    if sec and (sec(hp) or sec(mx)) then return nil end      -- the game hides these numbers from addons in some places (secret values): then there is nothing to show
    hp, mx = tonumber(hp), tonumber(mx)
    if not hp or not mx or mx <= 0 then return nil end
    if mx <= 100 and not A.Yes(_G.UnitIsPlayer, unit) then return ("%d%%"):format(math.floor(hp / mx * 100 + .5)) end
    return ("%d / %d  (%d%%)"):format(hp, mx, math.floor(hp / mx * 100 + .5))
  end)
  if ok then return r end
  return nil
end

-- the health bar under the tooltip is our own (the game's one does not show on this client); it carries the health text
local barHooked, mybar, extraRefresh
local function hideDefaultBar(hide)
  local d = _G.GameTooltipStatusBar; if not d then return end
  pcall(d.SetAlpha, d, hide and 0 or 1)
end
local function makeBar()
  if mybar then return mybar end
  local tt = _G.GameTooltip; if not (tt and _G.CreateFrame) then return end
  local ok, bar = pcall(_G.CreateFrame, "StatusBar", nil, tt)
  if not ok or not bar then return end
  bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
  bar:SetFrameLevel((tt:GetFrameLevel() or 1) + 2)
  bar.bg = bar:CreateTexture(nil, "BACKGROUND"); bar.bg:SetAllPoints(); bar.bg:SetColorTexture(0, 0, 0, .55)
  bar.txt = bar:CreateFontString(nil, "OVERLAY")
  bar.txt:SetPoint("CENTER", bar, "CENTER", 0, 0)
  ns.Fonts.Set(bar.txt, "bold", 11, "OUTLINE"); bar.txt.am5tip = true
  bar:Hide(); mybar = bar
  return bar
end
local function barOff()
  if mybar then mybar:Hide() end
  hideDefaultBar(false)
end
local function barPaint(unit)
  local bar = makeBar(); if not bar then return end
  local tt = _G.GameTooltip
  if not unit or not on("bartext") and not on("barcolor") and false then barOff(); return end
  local h = tonumber(get("barheight")) or 14
  bar:ClearAllPoints()
  bar:SetPoint("BOTTOMLEFT", tt, "BOTTOMLEFT", 8, 6); bar:SetPoint("BOTTOMRIGHT", tt, "BOTTOMRIGHT", -8, 6); bar:SetHeight(h)
  hideDefaultBar(true)
  local hp, mx = A.Safe(_G.UnitHealth, unit), A.Safe(_G.UnitHealthMax, unit)
  pcall(bar.SetMinMaxValues, bar, 0, mx or 1); pcall(bar.SetValue, bar, hp or 0)
  local r, g, b = .2, .8, .3
  if on("barcolor") then r, g, b = U.NameRGB(unit) end
  bar:SetStatusBarColor(r or .2, g or .8, b or .3)
  if on("bartext") then
    local t = U.HealthText(unit)
    if t then bar.txt:SetText(t)
    else
      local okF
      local pct = _G.UnitHealthPercent and _G.CurveConstants and _G.CurveConstants.ScaleTo100 and A.Safe(_G.UnitHealthPercent, unit, false, _G.CurveConstants.ScaleTo100)
      if pct ~= nil then okF = pcall(bar.txt.SetFormattedText, bar.txt, "%d / %d  (%d%%)", hp, mx, pct) end
      if not okF then okF = pcall(bar.txt.SetFormattedText, bar.txt, "%d / %d", hp, mx) end
      if not okF then okF = pcall(bar.txt.SetFormattedText, bar.txt, "%s / %s", _G.AbbreviateNumbers and _G.AbbreviateNumbers(hp) or hp, _G.AbbreviateNumbers and _G.AbbreviateNumbers(mx) or mx) end
      if not okF then bar.txt:SetText("") end
    end
  else bar.txt:SetText("") end
  bar:Show()
end
local barUnit
-- other addons add their lines after ours (quest objectives and the like): once they are in, empty lines are squeezed and ONE spacer line the height of the bar is kept at the very end
local function plainFont(fs, i) if _G.GameTooltipText and _G.GameTooltipHeaderText then pcall(fs.SetFontObject, fs, i == 1 and _G.GameTooltipHeaderText or _G.GameTooltipText) end end
local function ensureRoom()
  if ns.TipBusy then return end      -- mid-build: the room goes in once, after the last line (it used to land in the middle)
  local tt = _G.GameTooltip; if not (tt and tt:IsShown() and barUnit) then return end      -- only while a unit tooltip is what is showing (never a settings or item tooltip)
  if not (A.Safe(tt.GetUnit, tt)) then return end
  if (tonumber(tt:GetAlpha()) or 1) < .99 then return end      -- fading out: leave it alone
  if not tt:IsShown() then return end      -- a late timer must never bring back a tooltip the game has hidden or is fading out (it stuck to the cursor)
  if U.ApplyFont then pcall(U.ApplyFont, tt) end      -- the lines Tips.Run adds after the providers (Item Level, Buffs, Targeting ...) get the Text size and font too
  local n = tonumber(tt:NumLines()) or 0
  local want = mybar and mybar:IsShown()
  local changed = false
  local last = _G["GameTooltipTextLeft" .. n]
  for i = 1, 40 do      -- a line that was a spacer on an earlier tooltip is a normal line again
    local fs = _G["GameTooltipTextLeft" .. i]; if not fs then break end
    if fs.am5spacer and not (want and fs == last and fs:GetText() == " ") then fs.am5spacer = nil; plainFont(fs, i) end
    if fs.am5sq then      -- 5.0.480: a row squeezed to size 3 while it was blank can get real text later (another addon fills it, or the game reuses it): give it its normal size back at once
      local tx = fs:GetText()
      if type(tx) == "string" and (tx:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")):match("%S") then fs.am5sq = nil; plainFont(fs, i) end
    end
  end
  if on("compact") then
    for i = 2, n do
      local fs = _G["GameTooltipTextLeft" .. i]; local rs = _G["GameTooltipTextRight" .. i]
      local t = fs and fs:GetText(); local rt = rs and rs:IsShown() and rs:GetText()
      local blank = t == nil or t == "" or t == " " or (type(t) == "string" and (t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")):match("^%s*$") ~= nil)      -- also a row that is only colour codes and spaces (another addon's spacer)
      local rblank = rt == nil or rt == false or rt == "" or (type(rt) == "string" and (rt:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")):match("^%s*$") ~= nil)
      if fs and not fs.am5spacer and blank and rblank then
        local f0, _, fl = fs:GetFont(); pcall(fs.SetFont, fs, f0, 3, fl); fs.am5sq = true; tt.am5font = true; changed = true
      end
    end
  end
  local al = get("align") or "left"
  if al ~= "left" then      -- centre / right: short lines get spaces in front (the game's own layout resets any width or justify we set, spaces stay)
    local widest, list = 0, {}
    for i = 1, n do
      local fs = _G["GameTooltipTextLeft" .. i]; local rs = _G["GameTooltipTextRight" .. i]
      if fs and not fs.am5spacer then
        local t = fs:GetText(); local rt = rs and rs:IsShown() and rs:GetText()
        local sw = tonumber(fs:GetStringWidth()) or 0
        if t == fs.am5padded and fs.am5w then sw = fs.am5w end
        if rt and rt ~= "" and rt ~= " " then widest = math.max(widest, sw + (tonumber(rs:GetStringWidth()) or 0) + 20)
        elseif type(t) == "string" and t ~= "" and t ~= " " then widest = math.max(widest, sw); list[#list + 1] = { fs, t, sw } end
      end
    end
    local ms = U.measure
    if not ms and _G.UIParent then ms = _G.UIParent:CreateFontString(nil, "OVERLAY"); ms:Hide(); U.measure = ms end
    for _, e in ipairs(list) do
      local fs, t, sw = e[1], e[2], e[3]
      if t ~= fs.am5padded and ms then
        local f0, sz, fl = fs:GetFont()
        if f0 and pcall(ms.SetFont, ms, f0, sz or 12, fl) then
          ms:SetText("          "); local spw = (tonumber(ms:GetStringWidth()) or 40) / 10; if spw < 1 then spw = 4 end
          local pad = (al == "center") and (widest - sw) / 2 or (widest - sw)
          local k = math.floor(pad / spw + .5)
          if k >= 1 then local nt = string.rep(" ", k) .. t; fs:SetText(nt); fs.am5padded, fs.am5w = nt, sw; tt.am5align = true; changed = true end
        end
      end
    end
  end
  if want then
    local fs = last
    if not (fs and fs.am5spacer and fs:GetText() == " ") then
      local h = math.max(tonumber(get("barheight")) or 14, 14)      -- 5.0.553: the numbers on the bar are 11 px tall, so a thin bar (6) still needs the room of a normal one, or the numbers sit on the last line
      tt:AddLine(" "); n = n + 1; fs = _G["GameTooltipTextLeft" .. n]
      if fs then local f0, _, fl = fs:GetFont(); pcall(fs.SetFont, fs, f0, h + 6, fl); fs.am5spacer = true; tt.am5font = true; changed = true end
    end
  end
  do   -- a tooltip far wider than its widest line (a width left over from an earlier, wider tooltip: quest lists, items): drop the leftover widths and lay it out again
    local ok, grew = pcall(function()
      local nat = 0
      for i = 1, n do
        local fs, rs = _G["GameTooltipTextLeft" .. i], _G["GameTooltipTextRight" .. i]
        if fs and fs:IsShown() then
          local w = tonumber(fs:GetStringWidth()) or 0
          local rt = rs and rs:IsShown() and rs:GetText()
          if rt and rt ~= "" then w = w + (tonumber(rs:GetStringWidth()) or 0) + 24 end
          if w > nat then nat = w end
        end
      end
      local tw = tonumber(tt:GetWidth()) or 0
      local np = tt.GetNumPoints and tt:GetNumPoints() or 0
      local pts = {}
      for k = 1, np do local pt, rel, rp, x, y = tt:GetPoint(k); pts[#pts + 1] = tostring(pt) .. ">" .. tostring(rel and rel.GetName and rel:GetName() or rel) .. ":" .. tostring(rp) end
      U.lastW = ("tooltip %d, widest line %d, points %d [%s], fixes %d"):format(math.floor(tw + .5), math.floor(nat + .5), np, table.concat(pts, "; "), tt.am5widthFix or 0)
      local nowT = (_G.GetTime and _G.GetTime()) or 0
      -- 5.0.483: no count limit any more (twelve fixes were used up while something kept making it wide again, and the huge tooltip stayed): at most one fix every 0.2 s for as long as it is too wide
      if nat > 0 and tw > nat + 90 and nowT - (tt.am5widthAt or -1) >= 0.2 then
        tt.am5widthFix = (tt.am5widthFix or 0) + 1; tt.am5widthAt = nowT
                for i = 1, n do
          for _, side in ipairs({ "Left", "Right" }) do local f = _G["GameTooltipText" .. side .. i]; if f then pcall(f.SetWidth, f, 0) end end
        end
        if tt.SetMinimumWidth then pcall(tt.SetMinimumWidth, tt, 0) end
        if np > 1 then      -- another addon gave the tooltip two sides to stretch between: keep only the first anchor
          local pt, rel, rp, x, y = tt:GetPoint(1)
          if pt then pcall(tt.ClearAllPoints, tt); pcall(tt.SetPoint, tt, pt, rel, rp, x, y) end
        end
        pcall(tt.SetWidth, tt, nat + 26)      -- and set the width of the text, all in the first pass so the wide frame never shows
        return true
      end
    end)
    if ok and grew then changed = true end
  end
  do   -- a short log of the last passes (shown in Unit tip check) to find what changes the size a second after the first show
    local ok = pcall(function()
      local row = {}
      for i = 1, n do
        local fs = _G["GameTooltipTextLeft" .. i]; local t = fs and fs:GetText() or ""
        local _, sz = fs:GetFont()
        row[#row + 1] = i .. ":" .. (t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", "[i]"):gsub("^%s+", "_"):sub(1, 12)) .. "@" .. tostring(math.floor((tonumber(sz) or 0) + .5)) .. (fs.am5spacer and "S" or "")
      end
      U.passes = U.passes or {}
      U.passes[#U.passes + 1] = ("t=%.2f h=%d %s"):format((_G.GetTime and _G.GetTime() or 0) % 100, math.floor((tonumber(tt:GetHeight()) or 0) + .5), table.concat(row, " | "))
      if #U.passes > 8 then table.remove(U.passes, 1) end
    end)
  end
  if changed and tt:IsShown() and (tonumber(tt:GetAlpha()) or 1) >= .99 and (A.Yes(_G.UnitExists, "mouseover") or (tt.GetOwner and tt:GetOwner() ~= _G.UIParent)) then tt:Show() end      -- never bring back a tooltip that is fading out
end
local function paintBar()
  if not ns.Modules.IsOn("unittip") then barOff(); return end
  local _, unit = A.Safe(_G.GameTooltip.GetUnit, _G.GameTooltip)
  if not unit and A.Yes(_G.UnitExists, "mouseover") then unit = "mouseover" end
  barUnit = unit
  if not unit then barOff(); return end
  local ok, e = pcall(barPaint, unit); if not ok then U.barErr = tostring(e) end
  pcall(ensureRoom)
  -- 5.0.256: lines that wrap (Out of range, long names) are measured a moment after the first show, so the tooltip came out a line short and the bar sat over the last line. Lay it out once more shortly after.
  local tt0 = _G.GameTooltip
  if tt0 and not tt0.am5relay and ns.Sched and ns.Sched.After then
    tt0.am5relay = true
    ns.Sched.After(0.08, function()
      tt0.am5relay = nil
      local t = _G.GameTooltip
      if t and t:IsShown() and barUnit and (tonumber(t:GetAlpha()) or 1) >= .99 and A.Safe(t.GetUnit, t) and not ns.TipBusy then
        pcall(ensureRoom); pcall(t.Show, t)
      end
    end)
  end
end
local function hookBar()
  if barHooked then return end
  local tt = _G.GameTooltip; if not (tt and tt.HookScript) then return end
  barHooked = true
  local acc = 0
  local stale = 0
  tt:HookScript("OnUpdate", function(_, el) acc = acc + (el or 0); if acc < .15 then return end local dt = acc; acc = 0
    do   -- a unit tooltip for "mouseover" while nothing is under the mouse any more is a stuck one: the game normally hides it, so hide it
      local ow = tt.GetOwner and tt:GetOwner()
      if tt.am5unit and (ow == nil or ow == _G.UIParent) and not A.Yes(_G.UnitExists, "mouseover") then stale = stale + dt; if stale > .5 then stale = 0; tt.am5unit = nil; pcall(tt.Hide, tt) end else stale = 0 end
    end
     if barUnit and tt:IsShown() and (tonumber(tt:GetWidth()) or 0) > 520 and not ns.TipBusy then pcall(ensureRoom) end      -- 5.0.483: a unit tooltip this wide is a leftover width: lay it out again (the check inside only acts when it is far wider than its text)
     if barUnit and mybar and mybar:IsShown() then pcall(barPaint, barUnit)
       -- 5.0.316: a line that arrives after the bar room (Targeted by, another addon) leaves the bar over the last row: if the last row is not the spacer, make the room again
       do local n = tonumber(tt:NumLines()) or 0; local lf = _G["GameTooltipTextLeft" .. n]
         local lt = lf and lf:GetText(); local isSp = false; if lf and lf.am5spacer then local okc, eq = pcall(function() return lt == " " end); isSp = okc and eq == true end      -- a secret string cannot be compared
         if n > 0 and lf and not isSp and not ns.TipBusy then pcall(ensureRoom) end end
     end if barUnit and extraRefresh then pcall(extraRefresh, barUnit) end end)
  pcall(tt.HookScript, tt, "OnTooltipCleared", function() tt.am5unit = nil; if tt.am5scaled then tt.am5scaled = nil; pcall(tt.SetScale, tt, 1) end; if U.RestoreLook then pcall(U.RestoreLook, tt) end end)      -- every new tooltip (an item, a talent) starts from the game's own size, fonts and look; a unit tooltip puts its own back in the same moment      -- a tooltip that is not a unit (an object, an item) must never be taken for a stuck one
  if U.FontAllHook then pcall(U.FontAllHook) end
  tt:HookScript("OnHide", function() tt.am5widthFix = nil; tt.am5widthAt = nil; tt.am5placed = nil; tt.am5unit = nil; barUnit = nil; barOff(); if U.RestoreLook then pcall(U.RestoreLook, tt) end end)
end

-- who in your group has this unit targeted (names, class coloured)
function U.TargetedBy(unit)
  local list, raid = {}, A.Yes(_G.IsInRaid)
  local n = raid and (tonumber((A.Safe(_G.GetNumGroupMembers))) or 0) or (tonumber((A.Safe(_G.GetNumSubgroupMembers))) or 0)
  for i = 1, n do
    local u = (raid and "raid" or "party") .. i
    if A.Yes(_G.UnitExists, u) and A.Yes(_G.UnitIsUnit, u .. "target", unit) and not A.Yes(_G.UnitIsUnit, u, "player") then list[#list + 1] = nm(u) end
  end
  if A.Yes(_G.UnitIsUnit, "target", unit) and not A.Yes(_G.UnitIsUnit, "player", unit) then table.insert(list, 1, nm("player")) end
  return list
end

-- can you take it, and what is the experience worth (levels below you: grey = none)
function U.Verdict(unit)
  if not A.Yes(_G.UnitCanAttack, "player", unit) or A.Yes(_G.UnitIsDead, unit) or A.Yes(_G.UnitIsPlayer, unit) then return nil end
  local lv, me = tonumber((A.Safe(_G.UnitLevel, unit))), tonumber((A.Safe(_G.UnitLevel, "player")))
  if not me then return nil end
  local cls = A.Safe(_G.UnitClassification, unit)
  local elite = cls == "elite" or cls == "rareelite" or cls == "worldboss"
  if not lv or lv < 0 then return "Skull: far above you. Do not pull it.", 1, .3, .3 end
  local d = lv - me
  local grey = _G.GetQuestGreenRange and (me - (tonumber((A.Safe(_G.GetQuestGreenRange))) or 5)) or (me - 5)
  local txt, r, g, b
  if lv <= grey then txt, r, g, b = "Grey: no experience", .6, .6, .6
  elseif d <= -3 then txt, r, g, b = "Easy: low experience", .35, .9, .4
  elseif d <= 2 then txt, r, g, b = "Even: full experience", 1, .9, .3
  elseif d <= 4 then txt, r, g, b = "Hard: " .. d .. " levels above you", 1, .55, .2
  else txt, r, g, b = "Dangerous: " .. d .. " levels above you", 1, .3, .3 end
  if elite then txt = txt .. " (elite: about twice as strong)"; if d <= 2 and lv > grey then r, g, b = 1, .6, .25 end end
  return txt, r, g, b
end

-- ---------- spec and item level (inspect) ----------
-- A player under the mouse is inspected (one at a time, slowly, never in combat, never while the game's own inspect window is open); the answer is kept for a few minutes per player,
-- and the tooltip is shown again when it arrives. Yourself needs no inspect.
local cache, pending, lastAsk = {}, nil, 0
local lookN = {}      -- per player: how many "looking..." refreshes were done (each one redraws the tooltip, so only a couple)
local function noSpecs() return (tonumber((A.Safe(_G.GetNumTalentTabs))) or 0) == 0 and (tonumber((A.Safe(_G.GetNumSpecializations))) or 0) <= 1 and not (_G.C_Traits and _G.C_Traits.GetGroupDisplayInfoByTreeID) end      -- this client has no talent trees and no real specs to read
local tries = {}      -- per player: how many inspects went unanswered lately
local SLOTS = { 1, 2, 3, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18 }
-- Forever keeps talents as one trait tree whose groups are the three classic trees (Feral Combat, Balance ...). The points spent per group give "Feral Combat (0/21/0)".
-- Yourself: the active config. Another player: the inspect config (-1) once the game has their talents.
local function traitSpec(unit, inspecting)
  local T, CT = _G.C_Traits, _G.C_ClassTalents
  if not (T and T.GetConfigInfo and T.GetGroupDisplayInfoByTreeID and T.GetTreeNodes and T.GetNodeInfo) then return nil end
  local cid
  if inspecting then
    cid = (_G.Constants and _G.Constants.TraitConsts and _G.Constants.TraitConsts.INSPECT_TRAIT_CONFIG_ID) or -1
    if T.HasValidInspectData and A.Safe(T.HasValidInspectData) == false then U.specWhy = "traits: the game has no inspect talents yet"; return nil end
  else
    cid = CT and CT.GetActiveConfigID and A.Safe(CT.GetActiveConfigID)
  end
  if type(cid) ~= "number" then U.specWhy = "traits: no config"; return nil end
  local cfg = A.Safe(T.GetConfigInfo, cid)
  local treeID = type(cfg) == "table" and cfg.treeIDs and cfg.treeIDs[1] or nil
  if not treeID and inspecting and CT and CT.GetTraitTreeForSpec and _G.GetInspectSpecialization then
    local sid = tonumber((A.Safe(_G.GetInspectSpecialization, unit))); if sid and sid > 0 then treeID = A.Safe(CT.GetTraitTreeForSpec, sid) end
  end
  if type(treeID) ~= "number" then U.specWhy = "traits: no tree for config " .. tostring(cid); return nil end
  local groups = A.Safe(T.GetGroupDisplayInfoByTreeID, treeID)
  if type(groups) ~= "table" or #groups == 0 then U.specWhy = "traits: no groups"; return nil end
  table.sort(groups, function(a, b) return (a.orderIndex or 0) < (b.orderIndex or 0) end)
  local spent, byGroup = {}, {}
  for i, g in ipairs(groups) do byGroup[g.groupID] = i; spent[i] = 0 end
  local nodes = A.Safe(T.GetTreeNodes, treeID)
  if type(nodes) ~= "table" then return nil end
  for _, nodeID in ipairs(nodes) do
    local info = A.Safe(T.GetNodeInfo, cid, nodeID)
    if type(info) == "table" and info.groupIDs then
      local r = tonumber(info.currentRank) or tonumber(info.ranksPurchased) or 0
      if r > 0 then for _, gid in ipairs(info.groupIDs) do local i = byGroup[gid]; if i then spent[i] = spent[i] + r; break end end end
    end
  end
  local best, bp, tot, parts = nil, 0, 0, {}
  for i, g in ipairs(groups) do parts[i] = tostring(spent[i]); tot = tot + spent[i]; if spent[i] > bp then best, bp = g.displayName, spent[i] end end
  U.specWhy = "traits: " .. #groups .. " trees, points " .. tot
  if tot == 0 or not best then return nil end
  return tostring(best) .. " (" .. table.concat(parts, "/") .. ")", nil
end
-- 5.0.563: the three talent trees of each class in game order. For another player the game can answer with the points of THEIR trees but the tab names of YOURS (a Priest shown as "Destruction (0/7/21)"), so the name comes from this list by the player's own class
local TREES = { WARRIOR = { "Arms", "Fury", "Protection" }, PALADIN = { "Holy", "Protection", "Retribution" }, HUNTER = { "Beast Mastery", "Marksmanship", "Survival" },
  ROGUE = { "Assassination", "Combat", "Subtlety" }, PRIEST = { "Discipline", "Holy", "Shadow" }, SHAMAN = { "Elemental", "Enhancement", "Restoration" },
  MAGE = { "Arcane", "Fire", "Frost" }, WARLOCK = { "Affliction", "Demonology", "Destruction" }, DRUID = { "Balance", "Feral Combat", "Restoration" } }
local function readSpec(unit, inspecting)
  -- talent trees first (this client has them: "Feral Combat (0/21/0)"), the spec API only when there are none
  local n = tonumber((A.Safe(_G.GetNumTalentTabs, inspecting))) or 0
  U.specWhy = "talent tabs: " .. n
  if n > 0 and _G.GetTalentTabInfo then
    local best, bp, parts, tot, bico = nil, -1, {}, 0, nil
    local trees; if inspecting and unit then local _, tok = A.Safe(_G.UnitClass, unit); tok = type(tok) == "string" and not A.IsSecret(tok) and tok or nil; trees = tok and TREES[tok] end
    for i = 1, n do
      local nm, ico, pts = A.Safe(_G.GetTalentTabInfo, i, inspecting)
      if type(pts) ~= "number" then pts = select(5, A.Safe(_G.GetTalentTabInfo, i, inspecting)) end
      pts = tonumber(pts) or 0
      parts[#parts + 1] = tostring(pts); tot = tot + pts
      if trees and trees[i] then nm = trees[i]; ico = nil end
      if pts > bp then best, bp, bico = nm, pts, ico end
    end
    U.specWhy = "talent tabs: " .. n .. ", points " .. tot
    if tot > 0 and best then return tostring(best) .. " (" .. table.concat(parts, "/") .. ")", bico end
  end
  local ts, ti = traitSpec(unit, inspecting); if ts then return ts, ti end
  local fb, fi
  if inspecting then
    local id = tonumber((A.Safe(_G.GetInspectSpecialization, unit)))
    if id and id > 0 and _G.GetSpecializationInfoByID then local _, nm, _, ico = A.Safe(_G.GetSpecializationInfoByID, id); if nm then fb, fi = nm, ico end end
  elseif _G.GetSpecialization then
    local i = tonumber((A.Safe(_G.GetSpecialization)))
    if i and _G.GetSpecializationInfo then local _, nm, _, ico = A.Safe(_G.GetSpecializationInfo, i); if nm then fb, fi = nm, ico end end
  end
  if fb then
    local cn = A.Safe(_G.UnitClass, unit)
    if type(cn) == "string" and (fb == cn or fb:find(cn, 1, true)) then U.specWhy = "spec api gave only the class name (" .. tostring(fb) .. ")"; return nil end      -- "Druid" is not a spec
    U.specWhy = "spec api: " .. tostring(fb); return fb, fi
  end
  return nil
end
local function readLevel(unit)
  local sum, cnt, miss = 0, 0, 0
  for _, slot in ipairs(SLOTS) do
    local link = A.Safe(_G.GetInventoryItemLink, unit, slot)
    if link then
      local gi = _G.C_Item and _G.C_Item.GetItemInfo or ns.Api.Old.GetItemInfo
      local il = tonumber((select(4, A.Safe(gi, link))))      -- the extra brackets: an item the game has not loaded gives no values, and tonumber() of nothing is an error
      if (not il or il <= 0) and _G.C_Item and _G.C_Item.GetDetailedItemLevelInfo then il = tonumber((A.Safe(_G.C_Item.GetDetailedItemLevelInfo, link))) end
      if il and il > 0 then sum = sum + il; cnt = cnt + 1 else miss = miss + 1 end
    end
  end
  U.links = cnt + miss
  if cnt == 0 then return nil, miss end
  return math.floor(sum / cnt + .5), miss
end
local pollInspect      -- defined further down; declared here so the inspect request below can call it (it was a missing global: 'attempt to call a nil value')
function U.Inspected(unit)
  local guid = A.Safe(_G.UnitGUID, unit); if not guid then U.why = "no GUID for the unit"; return nil end
  if _G.issecretvalue and _G.issecretvalue(guid) then U.why = "the game hides this player's GUID (secret value)"; return nil end
  if A.Yes(_G.UnitIsUnit, unit, "player") then
    local lv = readLevel("player"); U.myLevel = lv; local sp, si = readSpec("player", false); return { spec = sp, specIcon = si, ilvl = lv, at = _G.GetTime and _G.GetTime() or 0, guid = guid }
  end
  local c = cache[guid]
  local now = _G.GetTime and _G.GetTime() or 0
  if c and now - c.at < ((c.ilvl or c.spec) and 300 or 15) then return c end      -- an empty answer is asked again soon, not kept for five minutes
  -- ask (slowly): one player at a time, not in combat, not while the game's inspect window is up
  if pending then U.why = "waiting for the last inspect"; return c end
  if now - lastAsk < 1 then U.why = "too soon after the last inspect"; return c end
  if A.InCombat() then U.why = "in combat"; return c end
  if _G.InspectFrame and _G.InspectFrame.IsShown and _G.InspectFrame:IsShown() then U.why = "the game's inspect window is open"; return c end
  if not A.Yes(_G.CanInspect, unit) then U.why = "CanInspect says no"; return c end
  if A.Safe(_G.UnitIsConnected, unit) == false then U.why = "player offline"; return c end
  if _G.CheckInteractDistance and A.Safe(_G.CheckInteractDistance, unit, 1) == false then U.why = "too far (inspect range)"; return c end
  local at = tries[guid]; if at and at.n >= 3 and now - at.t < 60 then U.why = "no answer after 3 tries, resting for a minute"; return c end
  if not at or now - at.t >= 60 then at = { n = 0, t = now }; tries[guid] = at end
  at.n = at.n + 1; at.t = now
  pending, lastAsk = { guid = guid, unit = unit }, now
  U.why = "asked"
  local okN, errN = pcall(_G.NotifyInspect, unit); if not okN then U.why = "NotifyInspect failed: " .. tostring(errN); pending = nil end
  if okN then pollInspect(guid, 1) end
  if ns.Sched then
    ns.Sched.After(2.5, function()      -- no answer: ask once more, shown again either way
      if pending and pending.guid == guid then pending = nil; U.why = "no answer in 2.5 s, asking again" end
      local tt = _G.GameTooltip
      if tt and tt:IsShown() and A.Safe(_G.UnitGUID, "mouseover") == guid and not cache[guid] then pcall(tt.SetUnit, tt, "mouseover") end
    end)
  end
  return c
end
local evDone
-- read what the game has for this player now; true when something was found and kept
local function finishInspect(p, fromPoll)
  local unit
  for _, u in ipairs({ "mouseover", "target", "focus" }) do
    local g = A.Safe(_G.UnitGUID, u)
    local ok, eq = pcall(function() return g ~= nil and g == p.guid end)
    if ok and eq then unit = u; break end
  end
  U.unitNote = unit and ("matched " .. unit) or "no unit matched the answer"
  if not unit and p.unit and A.Yes(_G.UnitExists, p.unit) and A.Yes(_G.UnitIsPlayer, p.unit) then unit = p.unit; U.unitNote = "used " .. p.unit .. " without a GUID match" end      -- the GUID compare can fail on this client; the unit we asked about is still the one that was inspected
  if fromPoll and not unit then return false end
  local lv = unit and readLevel(unit) or nil
  local sp, si = readSpec(unit or p.unit or "mouseover", true)
  U.why = (fromPoll and "read without the event: " or "answered: ") .. "spec " .. tostring(sp or "none") .. ", item level " .. tostring(lv or "none")
  if not sp and not lv then
    if not fromPoll then U.why = U.why .. " (empty: asking again later)"; if _G.ClearInspectPlayer then pcall(_G.ClearInspectPlayer) end end
    return false
  end
  if pending and pending.guid == p.guid then pending = nil end
  cache[p.guid] = { spec = sp, specIcon = si, ilvl = lv, at = _G.GetTime and _G.GetTime() or 0, guid = p.guid }
  lookN[p.guid] = nil
  local function refresh()
    local tt = _G.GameTooltip
    local mg = A.Safe(_G.UnitGUID, "mouseover")
    if tt and tt:IsShown() and mg ~= nil and mg == p.guid then pcall(tt.SetUnit, tt, "mouseover") end      -- shown again with the new lines
  end
  refresh()
  if sp or not ns.Sched or noSpecs() then if _G.ClearInspectPlayer then pcall(_G.ClearInspectPlayer) end return true end
  -- no spec yet: the talent answer can come a moment after the item answer, so read it again (the inspect data is kept until then)
  local tries = 0
  local function again()
    tries = tries + 1
    local c = cache[p.guid]; if not c or c.spec then return end
    local u; for _, x in ipairs({ "mouseover", "target", "focus" }) do if A.Safe(_G.UnitGUID, x) == p.guid then u = x; break end end
    if u then
      local s2, i2 = readSpec(u, true)
      if s2 then c.spec, c.specIcon = s2, i2; refresh(); if _G.ClearInspectPlayer then pcall(_G.ClearInspectPlayer) end return end
    end
    if tries < 4 and u then ns.Sched.After(0.8, again) elseif _G.ClearInspectPlayer then pcall(_G.ClearInspectPlayer) end
  end
  ns.Sched.After(0.6, again)
  return true
end
local function onInspectReady(_, guid)
  U.evN = (U.evN or 0) + 1
  local p = pending
  if not p or (guid and guid ~= p.guid) then      -- an answer someone else asked for (another addon) still tells us about the player under the mouse
    local mg = A.Safe(_G.UnitGUID, "mouseover")
    local same = false; if guid and mg then local ok, r = pcall(function() return guid == mg end); same = ok and r end
    if same and not cache[guid] then p = { guid = guid, unit = "mouseover" }; U.why = "took another addon's inspect answer"
    else U.why = p and "inspect answer was for another player" or "inspect answer arrived but nothing was waiting"; U.unitNote = U.why; return end
  else pending = nil end
  finishInspect(p, false)
end
-- the answer event can be missed (another addon eats it, or this client does not send it): look at the game's inspect data a few times anyway
function pollInspect(guid, n)
  if not ns.Sched or cache[guid] then return end
  ns.Sched.After(0.5, function()
    if cache[guid] then return end
    if finishInspect({ guid = guid, unit = "mouseover" }, true) then return end
    if n < 6 then pollInspect(guid, n + 1) end
  end)
end
local function hookInspect() if evDone then return end evDone = true; ns.Ev.On("INSPECT_READY", "unittip", onInspectReady); ns.Ev.On("INSPECT_TALENT_READY", "unittip", function() local c = cache[A.Safe(_G.UnitGUID, "mouseover")]; if c and not c.spec then local sp, si = readSpec("mouseover", true); if sp then c.spec, c.specIcon = sp, si; local tt = _G.GameTooltip; if tt and tt:IsShown() then pcall(tt.SetUnit, tt, "mouseover") end end end end) end

-- ---------- what a creature drops (from what Mentor has collected: your own loots and the shipped seed data) ----------
local Q = { { "dgrey", 0 }, { "dwhite", 1 }, { "dgreen", 2 }, { "dblue", 3 }, { "dpurple", 4 } }      -- 4 and up for the purple one
local dropTry = {}
local function qualityOf(id)
  local q = _G.C_Item and _G.C_Item.GetItemQualityByID and A.Safe(_G.C_Item.GetItemQualityByID, id)
  if q == nil then local gi = _G.C_Item and _G.C_Item.GetItemInfo or ns.Api.Old.GetItemInfo; q = select(3, A.Safe(gi, id)) end
  return tonumber(q)
end
local function petKind(id)      -- 15/2 = companion pet, 15/5 = mount: always worth a line, whatever its colour
  local f = _G.C_Item and _G.C_Item.GetItemInfoInstant or ns.Api.Old.GetItemInfoInstant
  if type(f) ~= "function" then return nil end
  local ok, _, _, _, _, _, cls, sub = pcall(f, id)
  if ok and tonumber(cls) == 15 then sub = tonumber(sub); if sub == 2 then return "pet" elseif sub == 5 then return "mount" end end
end
local function wantQ(q) for _, e in ipairs(Q) do if q == e[2] or (e[2] == 4 and q and q >= 4) then return on(e[1]) end end return false end
-- ForeverDB (fatedfr's shared Forever database), used where Mentor has no loots of its own for a creature: the chance of each drop per 10000 kills
local function fdbLoot(id)
  if not (ns.FDB and on("fdb")) then return nil end
  local list = ns.FDB.Drops(id); if not list or #list == 0 then return nil end
  local items = {}
  for _, e in ipairs(list) do if type(e.item) == "number" and e.item < 250000 then items[e.item] = math.floor(e.chance * 10000 + .5) end end
  return items, 10000
end
local function collectDrops(id)      -- every item Mentor knows this creature drops (seed data, your own loots, ForeverDB), and how many loots that is based on
  local live = _G.AzerothMentor5Data and _G.AzerothMentor5Data.loot and _G.AzerothMentor5Data.loot[id]
  local seed = ns.Seed and ns.Seed.loot and ns.Seed.loot[id]
  local items, loots = {}, 0
  for _, src in ipairs({ seed or {}, live or {} }) do
    loots = math.max(loots, tonumber(src.loots) or 0)
    for iid, n in pairs(src.i or {}) do if type(iid) == "number" and iid < 250000 then items[iid] = math.max(items[iid] or 0, tonumber(n) or 0) end end
  end
  if loots < 3 then local fi, fl = fdbLoot(id); if fi then items, loots = fi, fl end end
  return items, loots
end
-- the notable drops of one creature for the nameplate icons: the best item of each kind (pet, mount, recipe, legendary, epic, rare)
local notable = {}
function U.NotableReset() notable = {} end
function U.Notable(id)
  local c = notable[id]; if c ~= nil then return c or nil end
  local items, loots = collectDrops(id)
  if next(items) == nil then notable[id] = false; return nil end
  local out, miss = {}, 0
  local inst = _G.C_Item and _G.C_Item.GetItemInfoInstant or ns.Api.Old.GetItemInfoInstant
  local gi = _G.C_Item and _G.C_Item.GetItemInfo or ns.Api.Old.GetItemInfo
  for iid, n in pairs(items) do
    local q = qualityOf(iid)
    if q == nil then miss = miss + 1; if _G.C_Item and _G.C_Item.RequestLoadItemDataByID then pcall(_G.C_Item.RequestLoadItemDataByID, iid) end
    else
      local ok, _, _, _, _, icon, cls, sub = pcall(inst, iid)
      cls, sub = ok and tonumber(cls) or nil, ok and tonumber(sub) or nil
      local kind
      if cls == 15 and sub == 2 then kind = "pet" elseif cls == 15 and sub == 5 then kind = "mount" elseif cls == 9 then kind = "recipe"
      elseif q >= 5 then kind = "legend" elseif q == 4 then kind = "epic" elseif q == 3 then kind = "rare" end
      if kind then
        local cur = out[kind]
        if not cur or n > cur.n then out[kind] = { id = iid, q = q, n = n, pc = loots >= 3 and math.min(100, n / loots * 100) or nil, icon = ok and icon or nil, name = A.Safe(gi, iid) or (ns.Seed and ns.Seed.items and ns.Seed.items[iid] and ns.Seed.items[iid].n) } end
      end
    end
  end
  local res = next(out) and out or false
  if miss == 0 then notable[id] = res end
  return res or nil, miss
end
function U.Drops(unit)
  local guid = A.Safe(_G.UnitGUID, unit); if type(guid) ~= "string" or A.IsSecret(guid) or A.Yes(_G.UnitIsPlayer, unit) then return nil end
  local kind, _, _, _, _, id = strsplit("-", guid); id = tonumber(id)
  if kind ~= "Creature" or not id then return nil end
  local items, loots = collectDrops(id)
  if next(items) == nil then return nil end
  local list, miss = {}, 0
  for iid, n in pairs(items) do
    local q = qualityOf(iid)
    if q == nil then miss = miss + 1; if _G.C_Item and _G.C_Item.RequestLoadItemDataByID then pcall(_G.C_Item.RequestLoadItemDataByID, iid) end
    else
      local pk = on("dpet") and petKind(iid) or nil
      if pk or wantQ(q) then
        local gi = _G.C_Item and _G.C_Item.GetItemInfo or ns.Api.Old.GetItemInfo
        local name = A.Safe(gi, iid) or (ns.Seed and ns.Seed.items and ns.Seed.items[iid] and ns.Seed.items[iid].n)
        if name then list[#list + 1] = { id = iid, name = name, q = q, n = n, pet = pk } end
      end
    end
  end
  table.sort(list, function(a, b) if (a.pet ~= nil) ~= (b.pet ~= nil) then return a.pet ~= nil end if a.q ~= b.q then return a.q > b.q end if a.n ~= b.n then return a.n > b.n end return a.name < b.name end)
  return list, loots, miss, guid
end
local function vendorLines(unit, out)   -- 5.0.350: a vendor says so, whether it repairs, and the dearest things it sells (from the shipped vendor list)
  if not (ns.NpcIcons and ns.NpcIcons.KindFor) then return end
  if A.Yes(_G.UnitCanAttack, "player", unit) then return end
  local k, id = ns.NpcIcons.KindFor(unit)
  if not (k and k.v and id) then return end
  local list, total
  if ns.Vendors and ns.Vendors.Sells then list, total = ns.Vendors.Sells(id) end
  local head = "Vendor"; if k.r then head = "Vendor  |cff9a9da8repairs gear|r" end
  ns.Tips.Line(out, head, total and total > 0 and (total .. " items") or nil, .75, .75, .8)
  if not list then return end
  local max = tonumber(get("vendormax")) or 5
  local gi = _G.C_Item and _G.C_Item.GetItemInfo or ns.Api.Old.GetItemInfo
  for i = 1, math.min(#list, max) do
    local e = list[i]
    local q; local ok, _, _, qq = pcall(gi, e.id); if ok then q = tonumber(qq) end
    local c = q and _G.ITEM_QUALITY_COLORS and _G.ITEM_QUALITY_COLORS[q]
    ns.Tips.Line(out, "  " .. tostring(e.name or "?"), e.price > 0 and A.Money(e.price, "icons") or nil, c and c.r or 1, c and c.g or 1, c and c.b or 1)
  end
  if #list > max then ns.Tips.Line(out, ("  and %d more (open the vendor to see all)"):format(#list - max), nil, .55, .55, .6) end
end
local function dropLines(unit, out)
  local list, loots, miss, guid = U.Drops(unit)
  if not list then return end
  if miss > 0 and (dropTry[guid] or 0) < 3 then      -- item names still loading: look again in a moment
    dropTry[guid] = (dropTry[guid] or 0) + 1
    if ns.Sched then ns.Sched.After(.7, function() local tt = _G.GameTooltip; if tt and tt:IsShown() and A.Safe(_G.UnitGUID, "mouseover") == guid then pcall(tt.SetUnit, tt, "mouseover") end end) end
  end
  if #list == 0 then return end
  local max = tonumber(get("dropmax")) or 5
  ns.Tips.Line(out, "Drops", nil, .75, .75, .8)
  for i = 1, math.min(#list, max) do
    local e = list[i]
    local c = _G.ITEM_QUALITY_COLORS and _G.ITEM_QUALITY_COLORS[e.q]
    local r, g, b = c and c.r or 1, c and c.g or 1, c and c.b or 1
    local right
    if on("dropchance") then
      if loots >= 3 then local pc = math.min(100, e.n / loots * 100); right = (pc <= 0) and "seen" or (pc < 1) and ("%.1f%%"):format(pc) or ("%d%%"):format(math.floor(pc + .5)) else right = "seen" end
    end
    ns.Tips.Line(out, "  " .. e.name .. (e.pet and ("  |cff9a9da8(" .. e.pet .. ")|r") or ""), right, r, g, b)
  end
  if #list > max then ns.Tips.Line(out, ("  and %d more"):format(#list - max), nil, .55, .55, .6) end
end


-- ---------- creature stats (MobInfo style): level range, type, where it lives, XP at your level, kills seen and the health Mentor has measured ----------
local function mapName(id)
  local n = _G.C_Map and _G.C_Map.GetMapInfo and A.Safe(_G.C_Map.GetMapInfo, id)
  return type(n) == "table" and type(n.name) == "string" and n.name or nil
end
local function short(n) n = tonumber(n) or 0; if n >= 10000 then return ("%.1fk"):format(n / 1000) end return tostring(math.floor(n + .5)) end
function U.MobStats(unit)
  local guid = A.Safe(_G.UnitGUID, unit); if type(guid) ~= "string" or A.IsSecret(guid) or A.Yes(_G.UnitIsPlayer, unit) then return nil end
  local kind, _, _, _, _, id = strsplit("-", guid); id = tonumber(id)
  if kind ~= "Creature" or not id then return nil end
  local live = _G.AzerothMentor5Data and _G.AzerothMentor5Data.mobs and _G.AzerothMentor5Data.mobs[id]
  local seed = ns.Seed and ns.Seed.mobs and ns.Seed.mobs[id]
  local m = { id = id }
  for _, src in ipairs({ seed or {}, live or {} }) do
    m.lo = math.min(m.lo or 999, tonumber(src.lo) or 999); m.hi = math.max(m.hi or 0, tonumber(src.hi) or 0)
    m.k = math.max(m.k or 0, tonumber(src.k) or 0); m.t = src.t or m.t; m.f = src.f or m.f
    for z, c in pairs(src.z or {}) do m.z = m.z or {}; m.z[z] = math.max(m.z[z] or 0, tonumber(c) or 0) end
    for lv, x in pairs(src.xp or {}) do m.xp = m.xp or {}; m.xp[lv] = tonumber(x) or m.xp[lv] end
  end
  if m.lo == 999 then m.lo = nil end
  if m.hi == 0 then m.hi = nil end
  if not m.lo and ns.FDB and on("fdb") then local _, lo, hi = ns.FDB.Npc(id); if lo and hi then m.lo, m.hi = tonumber(lo), tonumber(hi) end end
  local db = AzerothMentor5DB; db.m = db.m or {}; local hp = db.m.mobHp or {}; db.m.mobHp = hp
  local lv, mx = A.Num(A.Safe(_G.UnitLevel, unit)), A.Num(A.Safe(_G.UnitHealthMax, unit))
  if lv and lv > 0 and mx and mx > 1 and mx ~= 100 then local e = hp[id] or {}; hp[id] = e; e[lv] = mx end      -- measured here: kept per level (a 100 is the percentage some units report)
  local mine = hp[id]
  if mine then for l, v in pairs(mine) do m.hp = m.hp or {}; m.hp[l] = v end end
  return m
end
-- 5.0.517: every stat line can go on the tooltip, in the Stats window, or both (Stats tab: "Show in"). card = a list to fill for the window instead of the tooltip
local function whereOf(k) local w = get("w" .. k); return (w == "window" or w == "both") and w or "tip" end
local function statLines(unit, out, card)
  local m = U.MobStats(unit); if not m then return end
  local function put(k, text)
    local w = whereOf(k)
    if card then if w ~= "tip" then card[#card + 1] = { type = k, text = text } end
    elseif w ~= "window" then ns.Tips.Line(out, text, nil, 1, 1, 1) end
  end
  local parts = {}
  if on("statlevel") then      -- the game's own line already says this one's level and type: only what it does not say (the range it has been seen at, its family)
    local lvs = (m.lo and m.hi and m.lo < m.hi) and ("Levels " .. m.lo .. "-" .. m.hi) or nil
    local what = lvs and (m.f and (lvs .. "  " .. m.f) or lvs) or m.f
    if what then put("statlevel", kv("Seen", "|cffffffff" .. what .. "|r")) end
  end
  if on("statzone") and m.z then
    local list = {}; for z, c in pairs(m.z) do list[#list + 1] = { z, c } end
    table.sort(list, function(a, b) if a[2] ~= b[2] then return a[2] > b[2] end return a[1] < b[1] end)
    local names = {}; for i = 1, math.min(3, #list) do names[#names + 1] = mapName(list[i][1]) end
    if #names > 0 then put("statzone", kv("Found in", "|cffffffff" .. table.concat(names, ", ") .. (#list > 3 and (" +" .. (#list - 3)) or "") .. "|r")) end
  end
  if on("statxp") and m.xp then
    local pl = A.Num(A.Safe(_G.UnitLevel, "player")) or 1
    local best, bl; for l, x in pairs(m.xp) do if not bl or math.abs(l - pl) < math.abs(bl - pl) then bl, best = l, x end end
    if best then put("statxp", kv("Experience", ("|cffffffff%s|r |cff9a9a9a(seen at level %d)|r"):format(short(best), bl))) end
  end
  if on("stathp") and m.hp then
    local lv = A.Num(A.Safe(_G.UnitLevel, unit)); local v = lv and m.hp[lv]
    if not v then for l, x in pairs(m.hp) do v = x; break end end
    if v then put("stathp", kv("Health seen", "|cffffffff" .. short(v) .. "|r")) end
  end
  if on("statkills") and m.k and m.k > 0 then put("statkills", kv("Kills seen", "|cffffffff" .. m.k .. "|r")) end
end

-- the Stats window: a card in the dock (moves, remembers its place, right-click snoozes) that shows the stat lines set to Window or Both for the unit under the mouse, else your target
local cardOn = false
local STATKEYS = { "statlevel", "statzone", "statxp", "stathp", "statkills" }
local function anyWindow() for _, k in ipairs(STATKEYS) do if on(k) and whereOf(k) ~= "tip" then return true end end return false end
function U.StatCard()
  if not (ns.Dock and ns.Dock.Show) then return end
  local unit = A.Yes(_G.UnitExists, "mouseover") and not A.Yes(_G.UnitIsPlayer, "mouseover") and "mouseover" or (A.Yes(_G.UnitExists, "target") and "target") or nil
  local rows = {}
  if unit and not A.Yes(_G.UnitIsPlayer, unit) then pcall(statLines, unit, nil, rows) end
  if #rows == 0 then ns.Dock.Hide("unitstats"); return end
  local name = A.Str(A.Safe(_G.UnitName, unit)) or "Stats"
  ns.Dock.Show("unitstats", { title = name, icon = "Interface\\Icons\\INV_Misc_Book_09", w = 230, fit = true, rows = rows,
    tip = "The stats of the creature you point at or target. Each stat is set to Tooltip, Window or Both on the Stats tab. Drag the card to move it, it stays where you put it. Right-click to snooze.",
    lineTypes = { { key = "statlevel", label = "Level range" }, { key = "statzone", label = "Zones" }, { key = "statxp", label = "Experience" }, { key = "stathp", label = "Health" }, { key = "statkills", label = "Kills" } } })
end
function U.StatApply()
  local want = anyWindow()
  if want and not cardOn then
    cardOn = true
    for _, e in ipairs({ "PLAYER_TARGET_CHANGED", "UPDATE_MOUSEOVER_UNIT" }) do ns.Ev.On(e, "unitstats", function() ns.Ev.Coalesce("unitstats", .15, U.StatCard) end) end
    if _G.GameTooltip and not U.statHook then U.statHook = true; _G.GameTooltip:HookScript("OnHide", function() if cardOn then ns.Ev.Coalesce("unitstats", .3, U.StatCard) end end) end
    U.StatCard()
  elseif not want and cardOn then
    cardOn = false
    for _, e in ipairs({ "PLAYER_TARGET_CHANGED", "UPDATE_MOUSEOVER_UNIT" }) do ns.Ev.Off(e, "unitstats") end
    if ns.Dock then ns.Dock.Hide("unitstats") end
  end
end
-- ---------- what a creature is worth: the average value of one kill, from the known drops (Auction House price when a price addon knows it, else the vendor price) ----------
local function itemValue(id)
  local v
  if on("worthah") then
    local api = _G.Auctionator and _G.Auctionator.API and _G.Auctionator.API.v1
    if api and api.GetAuctionPriceByItemID then local ok, r = pcall(api.GetAuctionPriceByItemID, "AzerothMentor5", id); if ok then v = tonumber(r) end end
    if (not v or v <= 0) and _G.TSM_API and _G.TSM_API.GetCustomPriceValue then local ok, r = pcall(_G.TSM_API.GetCustomPriceValue, "DBMarket", "i:" .. id); if ok then v = tonumber(r) end end
    if (not v or v <= 0) and ns.Prices and ns.Prices.Own then local ok, r = pcall(ns.Prices.Own, id); if ok then v = tonumber(r) end end
    if v and v > 0 then return math.floor(v), true end
  end
  local gi = _G.C_Item and _G.C_Item.GetItemInfo or ns.Api.Old.GetItemInfo
  local sell = select(11, A.Safe(gi, id)); sell = tonumber(sell)
  return (sell and sell > 0) and sell or nil, false
end
local function isSkin(id)
  local gii = _G.C_Item and _G.C_Item.GetItemInfoInstant or ns.Api.Old.GetItemInfoInstant
  if not gii then return false end
  local _, _, _, _, _, cls, sub = A.Safe(gii, id)
  if cls == nil then local r = { A.Safe(gii, id) }; cls, sub = r[6], r[7] end
  return tonumber(cls) == 7 and tonumber(sub) == 6
end
function U.Worth(unit)
  local guid = A.Safe(_G.UnitGUID, unit); if type(guid) ~= "string" or A.IsSecret(guid) or A.Yes(_G.UnitIsPlayer, unit) then return nil end
  local kind, _, _, _, _, id = strsplit("-", guid); id = tonumber(id)
  if kind ~= "Creature" or not id then return nil end
  local live = _G.AzerothMentor5Data and _G.AzerothMentor5Data.loot and _G.AzerothMentor5Data.loot[id]
  local seed = ns.Seed and ns.Seed.loot and ns.Seed.loot[id]
  local items, loots = {}, 0
  for _, src in ipairs({ seed or {}, live or {} }) do
    loots = math.max(loots, tonumber(src.loots) or 0)
    for iid, n in pairs(src.i or {}) do if type(iid) == "number" and iid < 250000 then items[iid] = math.max(items[iid] or 0, tonumber(n) or 0) end end
  end
  if loots < 3 then local fi, fl = fdbLoot(id); if fi then items, loots = fi, fl end end
  local coin = (ns.FDB and on("fdb") and on("worthcoin")) and ns.FDB.Gold(id) or nil
  if loots < 3 and not (coin and coin > 0) then return nil end
  local drop, skin, anyAH = 0, 0, false
  for iid, n in pairs(items) do
    local v, ah = itemValue(iid)
    if v then
      if ah then anyAH = true end
      local x = v * n / loots
      if isSkin(iid) then skin = skin + x else drop = drop + x end
    elseif _G.C_Item and _G.C_Item.RequestLoadItemDataByID then pcall(_G.C_Item.RequestLoadItemDataByID, iid) end
  end
  return math.floor(drop + .5), math.floor(skin + .5), anyAH, coin and math.floor(coin + .5) or 0
end
local function worthLines(unit, out)
  local drop, skin, ah, coin = U.Worth(unit)
  if not drop then return end
  local showSkin = on("worthskin") and skin > 0
  coin = coin or 0
  if drop <= 0 and coin <= 0 and not showSkin then return end
  if drop > 0 then ns.Tips.Line(out, "Worth", "~" .. A.Money(drop, "colour"), 1, .85, .35) end
  if coin > 0 then ns.Tips.Line(out, drop > 0 and "  Coin" or "Coin", "~" .. A.Money(coin, "colour"), .75, .75, .8) end
  if showSkin then ns.Tips.Line(out, "  Skinning", "~" .. A.Money(skin, "colour"), .75, .75, .8) end
end

local function setLine1(tt, unit)
  local fs = _G.GameTooltipTextLeft1; if not fs then return end
  local r, g, b, key = U.NameRGB(unit)
  if on("namecolor") then fs:SetTextColor(r, g, b) end
  local cur = fs:GetText(); if type(cur) ~= "string" or A.IsSecret(cur) then return end
  if cur:find("^|T") or cur:find("^|A") or cur:find("^|cff%x%x%x%x%x%x") then return end                -- already done on this build of the tooltip
  if on("namecolor") then cur = hex(r, g, b) .. cur .. "|r" end      -- also as a colour code: the game sets the colour again after addons on some tooltips
  local pre = ""
  if on("raidmark") then
    local idx = A.Num(A.Safe(_G.GetRaidTargetIndex, unit))      -- a secret value (tainted or in combat) is skipped, comparing it is an error
    if idx and idx > 0 then pre = pre .. ("|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_%d:14|t "):format(idx) end
  end
  if on("classicon") and A.Yes(_G.UnitIsPlayer, unit) then local _, _, _, ck = classRGB(unit); pre = pre .. classIcon(ck, 14) end
  if pre ~= "" then fs:SetText(pre .. cur) end
end

-- buffs and debuffs as a row of their icons (stacks beside the icon), ten to a row
local function keepAura(d, mode)      -- the buff and debuff filters: all, mine (cast by you), timed (has a timer, not permanent), stacked (more than one stack)
  if mode == nil or mode == "all" then return true end
  if mode == "mine" then local su = d.sourceUnit; return not A.IsSecret(su) and (su == "player" or su == "pet" or su == "vehicle") end
  if mode == "timed" then local du = d.duration; return not A.IsSecret(du) and (tonumber(du) or 0) > 0 end
  if mode == "stack" then local ap = d.applications; return not A.IsSecret(ap) and (tonumber(ap) or 0) > 1 end
  return true
end
local function auraRows(unit, filter, max, size, mode, per)
  local get1 = _G.C_UnitAuras and _G.C_UnitAuras.GetAuraDataByIndex
  if not get1 then return nil end
  local rows, cur, n = {}, {}, 0
  for i = 1, 40 do
    if n >= max then break end
    local ok, piece = pcall(function()
      local d = get1(unit, i, filter); if not d then return false end
      if not keepAura(d, mode) then return "" end
      local ico = d.icon; if not ico then return "" end
      local st = tonumber(d.applications) or 0
      return "|T" .. ico .. ":" .. size .. ":" .. size .. ":0:0:64:64:5:59:5:59|t" .. (st > 1 and ("|cffffd100x" .. st .. "|r") or "")
    end)
    if not ok then break end
    if piece == false then break end
    if piece ~= "" then
      n = n + 1; cur[#cur + 1] = piece
      if #cur >= (per or 10) then rows[#rows + 1] = table.concat(cur, "   "); cur = {} end
    end
  end
  if #cur > 0 then rows[#rows + 1] = table.concat(cur, "   ") end
  if #rows == 0 then return nil end
  return rows
end
-- 5.0.275: hold Shift and the icon row becomes a list: icon, name, stacks and time left
local function timeLeft(d)
  local du, ex = d.duration, d.expirationTime
  if A.IsSecret(du) or A.IsSecret(ex) then return nil end
  du, ex = tonumber(du) or 0, tonumber(ex) or 0
  if du <= 0 or ex <= 0 then return nil end
  local t = ex - (_G.GetTime and _G.GetTime() or 0); if t < 0 then return nil end
  if t >= 3600 then return ("%dh %02dm"):format(t / 3600, (t % 3600) / 60) elseif t >= 60 then return ("%dm %02ds"):format(t / 60, t % 60) end
  return ("%ds"):format(t)
end
local function auraDetail(unit, filter, max, size, mode, label, out, debuff)
  local get1 = _G.C_UnitAuras and _G.C_UnitAuras.GetAuraDataByIndex; if not get1 then return false end
  local n = 0
  for i = 1, 40 do
    if n >= max then break end
    local ok, line = pcall(function()
      local d = get1(unit, i, filter); if not d then return false end
      if not keepAura(d, mode) then return "" end
      if A.IsSecret(d.name) or not d.icon then return "" end
      local st = tonumber(d.applications) or 0
      local t = timeLeft(d)
      local nm = ("|T%s:%d:%d:0:0:64:64:5:59:5:59|t %s%s"):format(d.icon, size, size, tostring(d.name), st > 1 and ("  |cffffd100x" .. st .. "|r") or "")
      return nm, t
    end)
    if not ok or line == false then break end
    if line ~= "" then
      local _, t = pcall(function() local d = get1(unit, i, filter); return timeLeft(d) end)
      n = n + 1
      ns.Tips.Line(out, (n == 1 and (label .. "  ") or "   ") .. line, type(t) == "string" and t or nil, debuff and 1 or .9, debuff and .6 or .9, debuff and .6 or .9)
    end
  end
  return n > 0
end
local function auraLines(unit, out)
  local max, size = tonumber(get("auramax")) or 12, tonumber(get("aurasize")) or 16
  local detail = get("auradetail") ~= false
  if detail and _G.IsShiftKeyDown and _G.IsShiftKeyDown() then
    for _, e in ipairs({ { "buffs", "HELPFUL", "Buffs", "bfilter", false }, { "debuffs", "HARMFUL", "Debuffs", "dfilter", true } }) do
      if on(e[1]) then auraDetail(unit, e[2], max, size, get(e[4]), "|cff8f9bb3" .. e[3] .. "|r", out, e[5]) end
    end
    return
  end
  local shown = false
  if get("aurasplit") and on("buffs") and on("debuffs") then      -- buffs on the left of the tooltip, debuffs on the right: one row each side (five icons to a row)
    local b = auraRows(unit, "HELPFUL", max, size, get("bfilter"), 5) or {}
    local d = auraRows(unit, "HARMFUL", max, size, get("dfilter"), 5) or {}
    for i = 1, math.max(#b, #d) do
      local l = b[i] and (i == 1 and kv("Buffs", b[i]) or b[i]) or " "
      local r = d[i] and (i == 1 and (d[i] .. " |cff8f9bb3Debuffs|r") or d[i]) or nil
      ns.Tips.Line(out, l, r, 1, 1, 1)
    end
    if size > 12 and (#b > 0 or #d > 0) then ns.Tips.Small(out, " ", .62, .62, .62) end
    if detail and (#b > 0 or #d > 0) then ns.Tips.Small(out, "Hold Shift for names and time left", .62, .62, .62) end
    return
  end
  for _, e in ipairs({ { "buffs", "HELPFUL", "Buffs", "bfilter" }, { "debuffs", "HARMFUL", "Debuffs", "dfilter" } }) do
    if on(e[1]) then
      local rows = auraRows(unit, e[2], max, size, get(e[4]))
      if rows then shown = true; for i, r in ipairs(rows) do ns.Tips.Line(out, i == 1 and kv(e[3], r) or r, nil, 1, 1, 1) end end
    end
  end
  if shown and size > 12 then ns.Tips.Small(out, " ", .62, .62, .62) end     -- 5.0.324: the icons are taller than a text line; a thin gap keeps them off the line below
  if detail and shown then ns.Tips.Small(out, "Hold Shift for names and time left", .62, .62, .62) end
end

-- ---------- look: background, font, and where the buffs and debuffs go ----------
local FONTS = { friz = "Fonts\\FRIZQT__.TTF", arial = "Fonts\\ARIALN.TTF", morph = "Fonts\\MORPHEUS.TTF", skurri = "Fonts\\SKURRI.TTF" }
local function bgColour(unit)
  local mode = get("bgmode") or "theme"
  if mode == "game" then local c = _G.TOOLTIP_DEFAULT_BACKGROUND_COLOR; if c and c.GetRGB then local ok, r, g, b = pcall(c.GetRGB, c); if ok and r then return r, g, b end end return .09, .09, .12 end
  if mode == "theme" then local ok, r, g, b = pcall(function() return ns.Theme.C("panel") end); if ok and r then return r, g, b end return .12, .12, .14
  elseif mode == "black" then return 0, 0, 0 elseif mode == "grey" then return .12, .12, .14 elseif mode == "blue" then return .04, .07, .16
  elseif mode == "class" then local r, g, b = U.NameRGB(unit); return r * .3, g * .3, b * .3
  elseif mode == "custom" then local c = get("bgcolor"); if type(c) == "table" then return c[1] or .05, c[2] or .05, c[3] or .08 end return .05, .05, .08 end
end
-- our own solid panel just behind the tooltip: nothing (skins, other addons, the game's 70% panel) can leave it see-through, and it carries the rounded outline
local SOLID = "Interface\\Buttons\\WHITE8X8"
local function panel(tt)
  local f = U.panel
  if not f then
    f = CreateFrame("Frame", nil, _G.UIParent, "BackdropTemplate"); U.panel = f
    f:SetFrameStrata("TOOLTIP"); f:EnableMouse(false)
  end
  f:SetFrameStrata(tt:GetFrameStrata() or "TOOLTIP"); f:SetFrameLevel(math.max(0, (tt:GetFrameLevel() or 1) - 1))
  return f
end
local function panelHide() if U.panel then U.panel:Hide() end end
local function layers(f, key, round)
  local L = f[key]
  if L then return L end
  L = {}; f[key] = L
  local W = ns.Window
  local function mk(sub, opts)
    if round and W and W.RTex then local ok, t = pcall(W.RTex, f, "BACKGROUND", sub, "tip", opts); if ok and t then return t end end
    local t = f:CreateTexture(nil, "BACKGROUND", nil, sub); t:SetColorTexture(0, 0, 0, 1); return t
  end
  L.sh = mk(-8, nil); L.ed = mk(-7, { plus = 1 }); L.bg = mk(-6, nil)
  return L
end
-- the outline colour for a choice (also used by the live preview)
local function outlineRGB(o, unit)
  local er, eg, eb, ea = 0, 0, 0, 0
  local FIX = { white = { .85, .85, .9 }, gold = { 1, .82, .2 }, red = { .9, .25, .25 }, green = { .3, .85, .4 }, blue = { .35, .6, 1 }, purple = { .7, .45, 1 } }
  local T = ns.Theme
  if o == "none" then ea = 0
  elseif o == "custom" then local c = get("outcolor"); if type(c) ~= "table" then c = { .6, .6, .9 } end er, eg, eb, ea = c[1] or .6, c[2] or .6, c[3] or .9, 1
  elseif FIX[o] then er, eg, eb, ea = FIX[o][1], FIX[o][2], FIX[o][3], 1
  elseif o == "unit" then er, eg, eb, ea = 1, 1, 1, 1; if unit then er, eg, eb = U.NameRGB(unit) end
  elseif T and T.C then
    local ok, r1, g1, b1 = pcall(function()
      if o == "accent" then return T.C("accent") end
      local d = (AzerothMentor5DB and AzerothMentor5DB.look) or {}
      local m = d.tipB or "line"
      if m == "accent" then return T.C("accent") end
      return T.C((T.Prism and T.Prism()) and "rule" or "line")
    end)
    if ok and r1 then er, eg, eb, ea = r1, g1, b1, 1 else er, eg, eb, ea = .5, .5, .6, 1 end
  else er, eg, eb, ea = .5, .5, .6, 1 end
  return er, eg, eb, ea
end
local function panelPaint(tt, r, g, b, a, unit)
  if not (_G.CreateFrame and tt.GetFrameLevel) then return end
  local f = panel(tt)
  local round = get("rounded") ~= false
  f:ClearAllPoints(); f:SetPoint("TOPLEFT", tt, "TOPLEFT", 0, 0); f:SetPoint("BOTTOMRIGHT", tt, "BOTTOMRIGHT", 0, 0)
  local A, B = layers(f, "rnd", true), layers(f, "sq", false)
  local on, off = round and A or B, round and B or A
  for _, t in pairs(off) do t:Hide() end
  local o = get("outline") or "theme"
  local er, eg, eb, ea = outlineRGB(o, unit)
  local sh = (get("softshadow") == true)
  on.sh:ClearAllPoints(); on.sh:SetPoint("TOPLEFT", -5, 5); on.sh:SetPoint("BOTTOMRIGHT", 5, -7); on.sh:SetColorTexture(0, 0, 0, (sh and on.sh.am5rtex) and .35 or 0)
  local skin = tt.am5e and tt.am5bg and tt.am5e.SetColorTexture and tt.am5bg.SetColorTexture   -- Mentor's own tooltip skin is drawn on the tooltip: colour that one (it is rounded like the cards) and keep ours for the shadow only
  local ins = (o == "none") and 0 or 1.5
  if skin then
    on.ed:Hide(); on.bg:Hide()
    tt.am5e:SetColorTexture(ea > 0 and er or r, ea > 0 and eg or g, ea > 0 and eb or b, 1)
    tt.am5bg:SetColorTexture(r, g, b, a)
    tt.am5e:Show(); tt.am5bg:Show()
  else
    on.ed:ClearAllPoints(); on.ed:SetAllPoints(); on.ed:SetColorTexture(er or 1, eg or 1, eb or 1, ea)
    on.bg:ClearAllPoints(); on.bg:SetPoint("TOPLEFT", ins, -ins); on.bg:SetPoint("BOTTOMRIGHT", -ins, ins); on.bg:SetColorTexture(r, g, b, a)
    on.ed:Show(); on.bg:Show()
  end
  on.sh:Show()
  f:Show()
  local n = tt.NineSlice; if type(n) == "table" and n.SetAlpha then n:SetAlpha(0); tt.am5un = true end
end
function U.RestoreBg(tt)
  panelHide()
  if tt.am5un then tt.am5un = nil; local n = tt.NineSlice; if type(n) == "table" and n.SetAlpha and not tt.am5e then n:SetAlpha(1) end end
  tt.am5ubg = nil
  if tt.am5bg and tt.am5bg.SetColorTexture and ns.Theme and ns.Theme.C then pcall(function() local r, g, b = ns.Theme.C("panel"); local d = AzerothMentor5DB and AzerothMentor5DB.look or {}; tt.am5bg:SetColorTexture(r, g, b, d.tipA or .95) end) end
  local c = _G.TOOLTIP_DEFAULT_BACKGROUND_COLOR
  if tt.NineSlice and tt.NineSlice.SetCenterColor and c and c.GetRGBA then pcall(function() tt.NineSlice:SetCenterColor(c:GetRGBA()) end) elseif tt.SetBackdropColor then pcall(tt.SetBackdropColor, tt, .09, .09, .12, 1) end
end
local function applyBg(tt, unit)
  local r, g, b = bgColour(unit)
  if r then
    local a = (tonumber(get("bgalpha")) or 100) / 100
    if tt.NineSlice and tt.NineSlice.SetCenterColor then pcall(tt.NineSlice.SetCenterColor, tt.NineSlice, r, g, b, a) elseif tt.SetBackdropColor then pcall(tt.SetBackdropColor, tt, r, g, b, a) end
    if tt.am5bg and tt.am5bg.SetColorTexture then pcall(tt.am5bg.SetColorTexture, tt.am5bg, r, g, b, a) end   -- the Window skin paints its own panel (the game's is hidden): colour that one too, or the opacity never shows
    pcall(panelPaint, tt, r, g, b, a, unit)
    tt.am5ubg = true
  elseif tt.am5ubg then U.RestoreBg(tt)
  end
end
local function resetLine(l, i)   -- 5.0.579: put a line back to the game's own font AND size (SetFontObject alone could leave the spacer's size on a reused line)
  local o = (i == 1) and _G.GameTooltipHeaderText or _G.GameTooltipText
  if not (l and o) then return end
  pcall(l.SetFontObject, l, o)
  local f0, s0, fl = A.Safe(o.GetFont, o)
  if type(f0) == "string" and type(s0) == "number" then pcall(l.SetFont, l, f0, s0, fl or "") end
end
local function applyFont(tt)
  local face, size = get("fontface") or "game", tonumber(get("fontsize")) or 0
  if face == "game" and size <= 0 then return end
  local n = tonumber(tt:NumLines()) or 0
  local base = (tt.GetName and tt:GetName() or "GameTooltip") .. "Text"      -- 5.0.620: any tooltip (the compare tooltips too), not only GameTooltip
  local changed = 0
  local small = {}; if type(tt.am5small) == "table" then for _, f in ipairs(tt.am5small) do small[f] = true end end      -- fine print stays fine print
  for i = 1, n do
    for _, side in ipairs({ "Left", "Right" }) do
      local fs = _G[base .. side .. i]
      local tx = fs and fs.GetText and fs:GetText()
      if fs and fs.am5spacer and type(tx) == "string" and tx ~= " " and (tx:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")):match("%S") then fs.am5spacer = nil; fs.am5sq = nil; resetLine(fs, i) end      -- 5.0.579: a reused spacer line that now holds real text (a spell description) gets its normal size back
      if fs and not small[fs] and not fs.am5fine and fs.GetFont and type(tx) == "string" and tx ~= " " and tx ~= "" and not fs.am5spacer and (tx:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")):match("%S") then      -- blank, squeezed and spacer rows keep their small size
        local f0, s0, fl = fs:GetFont()
        local sz = size > 0 and (size + (i == 1 and 2 or 0)) or s0
        -- 5.0.620: a line that already has this look is left alone, so a second pass changes nothing and the tooltip is not laid out again
        -- (it resized three times on every mouseover). am5got = the size the line really ended up with after our last set.
        local key = tostring(face) .. ":" .. tostring(sz)
        if not (fs.am5key == key and fs.am5got and type(s0) == "number" and math.abs(s0 - fs.am5got) < 0.05) then
          if FONTS[face] or face == "game" then pcall(fs.SetFont, fs, FONTS[face] or f0, sz, fl) else fs.am5tip = true; pcall(ns.Fonts.Set, fs, face, sz, fl or "") end
          local _, s1 = fs:GetFont(); fs.am5key = key; fs.am5got = tonumber(s1)
          if not (type(s0) == "number" and type(s1) == "number" and math.abs(s0 - s1) < 0.05 and f0 == select(1, fs:GetFont())) then changed = changed + 1 end
        end
      end
    end
  end
  tt.am5font = true
  return changed
end
U.ApplyFont = applyFont
-- 5.0.611: the Text size also covers item, spell and every other game tooltip, and lines that another add-on adds a moment later.
-- A tester's report: with a UI pack that swaps the tooltip font, one item tooltip had lines at 11 next to lines at 14. The text size was only applied
-- to unit tooltips, once, so late lines and all other tooltips kept whatever size they came with. Now: on show, next frame and a quarter second later.
-- Costs nothing while the Text size is 0 (the game's own) or "All tooltips" is off.
local function fontAll(tt)
  if not (tt and tt.IsShown and tt:IsShown()) then return end
  if not (ns.Modules and ns.Modules.IsOn("unittip")) or get("fontall") == false then return end
  if (tonumber(get("fontsize")) or 0) <= 0 and (get("fontface") or "game") == "game" then return end
  local ok, changed = pcall(applyFont, tt)
  -- lay the frame out again only when a line really changed size (5.0.620: it used to do this on all three passes, so the tooltip visibly resized three times)
  if ok and (tonumber(changed) or 0) > 0 and tt.Show and not tt.am5fontShow then tt.am5fontShow = true; pcall(tt.Show, tt); tt.am5fontShow = nil end
end
function U.FontAllHook()
  if U.fontAllHooked or not (_G.GameTooltip and _G.GameTooltip.HookScript) then return end
  U.fontAllHooked = true
  -- 5.0.620: the compare tooltips (the "Equipped" ones beside an item) get the same Text size and Size, so they match the main tooltip
  for _, nm in ipairs({ "GameTooltip", "ShoppingTooltip1", "ShoppingTooltip2", "ItemRefTooltip" }) do local tt = _G[nm]; if tt and tt.HookScript then
  if nm ~= "GameTooltip" then pcall(tt.HookScript, tt, "OnHide", function(self) if self.am5scaled then self.am5scaled = nil; pcall(self.SetScale, self, 1) end end) end
  pcall(tt.HookScript, tt, "OnShow", function(self)
    if self.am5fontShow then return end
    -- 5.0.613: the Size setting covers every tooltip too (it was unit tooltips only, so at 80% the item tooltips looked too large next to them)
    do local sc = tonumber(get("scale")) or 100
      if sc ~= 100 and get("scaleall") ~= false and not self.am5scaled and self.SetScale and ns.Modules and ns.Modules.IsOn("unittip") then pcall(self.SetScale, self, sc / 100); self.am5scaled = true end
    end
    if (tonumber(get("fontsize")) or 0) <= 0 and (get("fontface") or "game") == "game" then return end
    fontAll(self)
    if _G.C_Timer and _G.C_Timer.After then _G.C_Timer.After(0, function() fontAll(self) end); _G.C_Timer.After(.25, function() fontAll(self) end) end
  end)
  end end
end
function U.RestoreLook(tt)
  panelHide()
  for i = 1, 40 do   -- a spacer or squeezed line never carries its size into the next tooltip
    local l = _G["GameTooltipTextLeft" .. i]; if not l then break end
    if l.am5fine then l.am5fine = nil; resetLine(l, i) end      -- 5.0.630: fine print ends with its tooltip
    if l.am5spacer or l.am5sq then l.am5spacer = nil; l.am5sq = nil; resetLine(l, i) end
  end
  if tt.am5align then
    tt.am5align = nil
    for i = 1, 40 do local l = _G["GameTooltipTextLeft" .. i]; if not l then break end pcall(l.SetJustifyH, l, "LEFT"); pcall(l.SetWidth, l, 0) end
  end
  for i = 1, 40 do   -- 5.0.487: a row squeezed to a sliver in a unit tooltip never carries that size into the next tooltip (a quest card showed its labels tiny)
    local l = _G["GameTooltipTextLeft" .. i]; if not l then break end
    if l.am5sq then l.am5sq = nil; if _G.GameTooltipText and _G.GameTooltipHeaderText then pcall(l.SetFontObject, l, i == 1 and _G.GameTooltipHeaderText or _G.GameTooltipText) end end
  end
  if tt.am5font then
    tt.am5font = nil
    for i = 1, 40 do
      local l, r = _G["GameTooltipTextLeft" .. i], _G["GameTooltipTextRight" .. i]
      if not l then break end; l.am5sq = nil
      -- 5.0.613: put the SIZE back too. SetFontObject alone left Mentor's text size on the reused lines, so the next (item) tooltip had some lines
      -- at Mentor's size and looked too large (A tester's report: lines 18-23 at 14 where their font object says 11).
      resetLine(l, i); if r then resetLine(r, 2) end
    end
  end
  if tt.am5ubg then U.RestoreBg(tt) end
end
-- buffs and debuffs as icon frames beside the tooltip (above, below, right or left of it)
local AF = {}
local function auraFrame(i)
  local f = AF[i]; if f then return f end
  local tt = _G.GameTooltip
  f = CreateFrame("Frame", nil, tt)
  f.bd = f:CreateTexture(nil, "BACKGROUND"); f.bd:SetAllPoints()
  f.ic = f:CreateTexture(nil, "ARTWORK"); f.ic:SetPoint("TOPLEFT", 1, -1); f.ic:SetPoint("BOTTOMRIGHT", -1, 1); f.ic:SetTexCoord(.07, .93, .07, .93)
  f.cnt = f:CreateFontString(nil, "OVERLAY"); f.cnt:SetPoint("BOTTOMRIGHT", 1, 0); ns.Fonts.Set(f.cnt, "bold", 10, "OUTLINE"); f.cnt.am5tip = true
  AF[i] = f; return f
end
local function collectAuras(unit, filter, max, mode)
  local get1 = _G.C_UnitAuras and _G.C_UnitAuras.GetAuraDataByIndex; local l = {}
  if not get1 then return l end
  for i = 1, 40 do
    if #l >= max then break end
    local ok, d = pcall(get1, unit, i, filter); if not ok or not d then break end
    local okk, keep = pcall(keepAura, d, mode)
    if okk and keep then l[#l + 1] = d end
  end
  return l
end
local function placeAuras(unit)
  local tt = _G.GameTooltip; local mode = get("aurapos") or "inside"; local n = 0
  if mode ~= "inside" and unit and tt and tt:IsShown() and (on("buffs") or on("debuffs")) then
    local max, size = tonumber(get("auramax")) or 12, tonumber(get("aurasize")) or 16
    local groups = {}
    if on("buffs") then groups[#groups + 1] = { collectAuras(unit, "HELPFUL", max, get("bfilter")), false } end
    if on("debuffs") then groups[#groups + 1] = { collectAuras(unit, "HARMFUL", max, get("dfilter")), true } end
    local step = size + 2
    local horiz = (mode == "top" or mode == "below")
    local per = horiz and math.max(1, math.floor((tonumber(tt:GetWidth()) or 200) / step)) or math.max(1, math.floor((tonumber(tt:GetHeight()) or 100) / step))
    local line = 0
    local split = get("aurasplit") and #groups == 2      -- buffs on one side of the tooltip, debuffs on the other (both start from the tooltip's own edge)
    for _, g in ipairs(groups) do
      if split then line = 0 end
      for k, d in ipairs(g[1]) do
        n = n + 1
        local f = auraFrame(n); f:SetSize(size, size); f:ClearAllPoints()
        local idx, ln = (k - 1) % per, line + math.floor((k - 1) / per)
        if split and horiz then
          if g[2] then if mode == "top" then f:SetPoint("BOTTOMRIGHT", tt, "TOPRIGHT", -idx * step, 3 + ln * step) else f:SetPoint("TOPRIGHT", tt, "BOTTOMRIGHT", -idx * step, -3 - ln * step) end
          elseif mode == "top" then f:SetPoint("BOTTOMLEFT", tt, "TOPLEFT", idx * step, 3 + ln * step) else f:SetPoint("TOPLEFT", tt, "BOTTOMLEFT", idx * step, -3 - ln * step) end
        elseif split then
          if g[2] then f:SetPoint("TOPRIGHT", tt, "TOPLEFT", -3 - ln * step, -idx * step) else f:SetPoint("TOPLEFT", tt, "TOPRIGHT", 3 + ln * step, -idx * step) end
        elseif mode == "top" then f:SetPoint("BOTTOMLEFT", tt, "TOPLEFT", idx * step, 3 + ln * step)
        elseif mode == "below" then f:SetPoint("TOPLEFT", tt, "BOTTOMLEFT", idx * step, -3 - ln * step)
        elseif mode == "right" then f:SetPoint("TOPLEFT", tt, "TOPRIGHT", 3 + ln * step, -idx * step)
        else f:SetPoint("TOPRIGHT", tt, "TOPLEFT", -3 - ln * step, -idx * step) end
        if g[2] then f.bd:SetColorTexture(.8, .15, .15, 1) else f.bd:SetColorTexture(.05, .05, .07, 1) end
        pcall(function() f.ic:SetTexture(d.icon) end)
        pcall(function() local st = d.applications; if st and st > 1 then f.cnt:SetText(st) else f.cnt:SetText("") end end)
        f:Show()
      end
      line = line + math.ceil(#g[1] / per)
    end
  end
  for i = n + 1, #AF do AF[i]:Hide() end
end
extraRefresh = function(unit)
  local tt = _G.GameTooltip; if not tt then return end
  applyBg(tt, unit)
  placeAuras(unit)
end

-- a unit tooltip over a unit frame (party, raid, target ...) is put next to the mouse like the ones over the world, instead of the game's corner
local function placeAtMouse(tt)
  local mode = get("framepos") or "cursor"
  if mode == "game" or not (tt.GetOwner and tt.SetPoint) then return end
  local owner = tt:GetOwner()
  if not owner or owner == _G.UIParent then return end
  -- put next to the mouse once per hover: the redraws every half second must not slide it along.
  -- 5.0.608: but they must not move it away either. A unit frame sets the tooltip's owner again on every redraw, which sent it back to the frame's own spot
  -- half a second after it appeared (Tam: "starts in one place, then moves over"). The spot chosen at first is now put back on each redraw.
  local cx, cy
  if tt.am5placed == owner and tt.am5px then cx, cy = tt.am5px, tt.am5py
  else
    tt.am5placed = owner
    local sc; cx, cy = _G.GetCursorPosition(); sc = _G.UIParent:GetEffectiveScale()
    if not (cx and cy and sc and sc > 0) then return end
    cx, cy = cx / sc, cy / sc
    tt.am5px, tt.am5py = cx, cy
  end
  tt:ClearAllPoints()
  if mode == "left" then tt:SetPoint("BOTTOMRIGHT", _G.UIParent, "BOTTOMLEFT", cx - 20, cy + 4)
  elseif mode == "right" then tt:SetPoint("BOTTOMLEFT", _G.UIParent, "BOTTOMLEFT", cx + 20, cy + 4)
  else tt:SetPoint("BOTTOMLEFT", _G.UIParent, "BOTTOMLEFT", cx + 12, cy + 12) end
  if tt.SetClampedToScreen then tt:SetClampedToScreen(true) end
end

local function classWord(unit)
  if not A.Yes(_G.UnitIsPlayer, unit) or not on("namecolor") then return end
  local cn, key = A.Safe(_G.UnitClass, unit); if type(cn) ~= "string" or cn == "" then return end
  local r, g, b = classRGB(unit); if not r then return end
  for i = 2, 4 do
    local fs = _G["GameTooltipTextLeft" .. i]; local t = fs and fs:GetText()
    if type(t) == "string" and not t:find("|cff", 1, true) and t:find(cn, 1, true) and #t < 60 and not t:find("^%s*<") and (t:find("%d") or t:gsub("%s+$", "") == cn) then      -- the class line ("Level 60 Human Mage" or just the class), never a guild such as <Mage Guild> or a title with the class word in it
      fs:SetText((t:gsub(cn:gsub("%p", "%%%0"), function() return hex(r, g, b) .. cn .. "|r" end, 1))); return
    end
  end
end

-- the spec goes on the class line ("Feral Druid", with its icon) instead of a row of its own; the class is never said twice
local function specInClass(unit, spec, icon)
  local cn = A.Safe(_G.UnitClass, unit); if type(cn) ~= "string" or cn == "" then return false end
  local r, g, b = classRGB(unit)
  for i = 2, 5 do
    local fs = _G["GameTooltipTextLeft" .. i]; local t = fs and fs:GetText()
    if type(t) == "string" then
      local plain = t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("^%s+", ""):gsub("%s+$", "")
      if plain == cn or plain:find(cn .. "  -  ", 1, true) == 1 then      -- only the class line itself: a guild like "Mages United" is left alone
        local same = (spec == cn or spec:find(cn, 1, true)) and true or false
        local word = same and spec or (cn .. "  -  " .. spec)
        if same then icon = "" end      -- the name line already carries the class icon: never two of the same
        fs:SetText((icon or "") .. hex(r or 1, g or 1, b or 1) .. word .. "|r"); return true
      end
    end
  end
  return false
end

-- while the spec is not known yet the class line reads "Druid  -  looking..." padded with spaces to about the width the real answer takes, so the tooltip does not grow when it arrives
local function lookingOnClass(unit)
  local cn = A.Safe(_G.UnitClass, unit); if type(cn) ~= "string" or cn == "" then return false end
  local ref = _G.GameTooltipTextLeft2; if not (ref and ref.GetFont and _G.UIParent) then return false end
  local ms = U.measure; if not ms then ms = _G.UIParent:CreateFontString(nil, "OVERLAY"); ms:Hide(); U.measure = ms end
  local f0, sz, fl = ref:GetFont(); if not (f0 and pcall(ms.SetFont, ms, f0, sz or 12, fl)) then return false end
  local function wd(t) ms:SetText(t); return tonumber(ms:GetStringWidth()) or 0 end
  local target, cur, spw = wd(cn .. "  -  Restoration (00/00/00)"), wd(cn .. "  -  looking..."), wd("          ") / 10
  if spw < 1 then spw = 4 end
  local k = math.max(0, math.ceil((target - cur) / spw))
  return specInClass(unit, "looking..." .. string.rep(" ", k), "")
end
-- "Alliance" and "PvP" are two lines in the game's tooltip: one line, "Alliance  -  PvP" (the PvP line = that player is flagged for PvP, not the server type or the zone)
local function mergePvp(tt, unit)
  if not on("pvpline") or not A.Yes(_G.UnitIsPlayer, unit) then return end
  local pvs = { ["PvP"] = true, [tostring(_G.PVP or "")] = true, [tostring(_G.PVP_ENABLED or "")] = true }      -- this client words the line "PvP" while the PVP global says "Player vs. Player"
  local pl, fl
  for i = 2, 8 do
    local fs = _G["GameTooltipTextLeft" .. i]; local t = fs and fs:GetText()
    if type(t) == "string" then
      local plain = t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
      if pvs[plain] then pl = fs elseif not fl and (plain:find("  -  PvP", 1, true) == nil) then
        local _, fname = A.Safe(_G.UnitFactionGroup, unit)
        if type(fname) == "string" and plain == fname then fl = fs end
      end
    end
  end
  if pl and fl then
    local ft = fl:GetText():gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    fl:SetText(ft .. "|cffaaaaaa  -  |r|cffff6a4dPvP|r"); pl:SetText(" ")
    return pl
  end
end

local function fromTooltip(tt)
  local _, unit = A.Safe(tt.GetUnit, tt)
  if not unit and A.Yes(_G.UnitExists, "mouseover") then unit = "mouseover" end
  return unit
end

-- the provider: edits the name line and adds its lines under the game's own
ns.Tips.Add("unit", "unittip", function(tt, _, out)
  if not tt then return end
  if not ns.Modules.IsOn("unittip") then return end
  local unit = fromTooltip(tt); if not unit then return end
  hookBar()
  tt.am5unit = true      -- this tooltip is showing a unit (the watchdog hides it if the mouse has left)
  if tt.am5font and tt == _G.GameTooltip and _G.GameTooltipText and _G.GameTooltipHeaderText then      -- rows keep the size they were squeezed or stretched to on an earlier redraw: every redraw starts from the game's own sizes
    tt.am5font = nil
    for i = 1, 40 do
      local l, r = _G["GameTooltipTextLeft" .. i], _G["GameTooltipTextRight" .. i]
      if not l then break end
      l.am5spacer = nil; pcall(l.SetFontObject, l, i == 1 and _G.GameTooltipHeaderText or _G.GameTooltipText); if r then pcall(r.SetFontObject, r, _G.GameTooltipText) end
    end
  end
  local sc = tonumber(get("scale")) or 100
  if tt == _G.GameTooltip and tt.SetScale and (sc ~= 100 or tt.am5scaled) then pcall(tt.SetScale, tt, sc / 100); tt.am5scaled = sc ~= 100 or nil end      -- back to 100 puts the game's size back
  setLine1(tt, unit)
  pcall(classWord, unit)
  do local okm, fr = pcall(mergePvp, tt, unit); out.free = okm and fr or nil end      -- the emptied PvP row is reused for our first line, so there is never a blank row to size and resize
  pcall(placeAtMouse, tt)
  if on("guild") and A.Yes(_G.UnitIsPlayer, unit) then
    local g1 = A.Safe(_G.GetGuildInfo, unit); local g2 = A.Safe(_G.GetGuildInfo, "player")
    local fs = _G.GameTooltipTextLeft2
    if g1 and g2 and g1 == g2 and fs and fs.SetTextColor then fs:SetTextColor(.35, 1, .55) end
  end
  if (on("spec") or on("ilvl")) and A.Yes(_G.UnitIsPlayer, unit) then
    hookInspect()
    local c = U.Inspected(unit)
    U.dbg = ("answer: %s | spec %s | item level %s | another addon shows item level: %s | pending: %s"):format(c and "yes" or "no", tostring(c and c.spec), tostring(c and c.ilvl), tostring(ns.Tips.Shows("item level", tt)), tostring(pending ~= nil))
    if c then
      if on("spec") and not c.spec and not noSpecs() then ns.Tips.Line(out, kv("Specialization", "|cff9a9a9a" .. (A.InCombat() and "In combat" or "No spec found") .. "|r"), nil, 1, 1, 1) end
      if on("ilvl") and not c.ilvl and not ns.Tips.Shows("item level", tt) then ns.Tips.Line(out, kv("Item Level", "|cff9a9a9a" .. (A.InCombat() and "In combat" or "No item data") .. "|r"), nil, 1, 1, 1) end
      if on("spec") and c.spec then
        local r, g, b = classRGB(unit)
        local ico = (c.specIcon and on("specicon")) and ("|T" .. tostring(c.specIcon) .. ":14:14:0:0:64:64:5:59:5:59|t ") or ""
        if not specInClass(unit, c.spec, ico) then ns.Tips.Line(out, kv("Specialization", ico .. hex(r or 1, g or 1, b or 1) .. c.spec .. "|r"), nil, 1, 1, 1) end
      end
      if on("ilvl") and c.ilvl and not ns.Tips.Shows("item level", tt) then
        if not U.myLevel then U.myLevel = readLevel("player") end
        local mine = tonumber(U.myLevel) or c.ilvl
        local col = (c.ilvl >= mine) and hex(.1, 1, .1) or (c.ilvl >= mine * .8 and hex(1, .9, .3) or hex(1, .55, .2))
        ns.Tips.Line(out, kv("Item Level", col .. c.ilvl .. "|r"), nil, 1, 1, 1)
      end
    elseif pending and pending.guid == A.Safe(_G.UnitGUID, unit) then
      if on("spec") and not noSpecs() and not lookingOnClass(unit) then ns.Tips.Line(out, kv("Specialization", "|cff9a9a9alooking...|r"), nil, 1, 1, 1) end
      if on("ilvl") and not ns.Tips.Shows("item level", tt) then ns.Tips.Line(out, kv("Item Level", "|cff9a9a9alooking...|r"), nil, 1, 1, 1) end
    else
      local w = tostring(U.why or "")
      local label = w:find("too far", 1, true) and "Out of range" or w:find("combat", 1, true) and "In combat" or w:find("window", 1, true) and "Inspect window open"
        or w:find("CanInspect", 1, true) and "Cannot inspect" or w:find("offline", 1, true) and "Offline"
        or w:find("empty", 1, true) and "No data from the game" or w:find("no answer", 1, true) and "No answer" or "looking..."
      if label == "looking..." and ns.Sched and (function() local g = A.Safe(_G.UnitGUID, unit); if g == nil then return false end local n = lookN[g] or 0; if n >= 2 then return false end lookN[g] = n + 1; return true end)() then local g0 = A.Safe(_G.UnitGUID, unit); ns.Sched.After(1.2, function() local t2 = _G.GameTooltip; local mg = A.Safe(_G.UnitGUID, "mouseover"); if g0 ~= nil and mg ~= nil and t2 and t2:IsShown() and mg == g0 then pcall(t2.SetUnit, t2, "mouseover") end end) end
      if on("spec") and not noSpecs() and not (label == "looking..." and lookingOnClass(unit)) then ns.Tips.Line(out, kv("Specialization", "|cff9a9a9a" .. label .. "|r"), nil, 1, 1, 1) end
      if on("ilvl") and not ns.Tips.Shows("item level", tt) then ns.Tips.Line(out, kv("Item Level", "|cff9a9a9a" .. label .. "|r"), nil, 1, 1, 1) end
    end
  end
  if on("zone") and A.Yes(_G.UnitIsUnit, unit, "player") then
    local z, sz = A.Safe(_G.GetRealZoneText), A.Safe(_G.GetSubZoneText)
    if z and z ~= "" then ns.Tips.Line(out, kv("Zone", "|cffffffff" .. z .. "|r"), nil, 1, 1, 1) end
    if sz and sz ~= "" and sz ~= z then ns.Tips.Line(out, kv("Subzone", "|cffffffff" .. sz .. "|r"), nil, 1, 1, 1) end
  end
  if on("statlevel") or on("statzone") or on("statxp") or on("stathp") or on("statkills") then pcall(statLines, unit, out) end
  if on("vendor") and not A.Yes(_G.UnitIsPlayer, unit) then pcall(vendorLines, unit, out) end
  if on("drops") and not A.Yes(_G.UnitIsPlayer, unit) then dropLines(unit, out) end
  if on("worth") and not A.Yes(_G.UnitIsPlayer, unit) then pcall(worthLines, unit, out) end
  if (on("buffs") or on("debuffs")) and (get("aurapos") or "inside") == "inside" then U.auraTurn = unit else U.auraTurn = nil end
  if on("health") then local h = U.HealthText(unit); if h then ns.Tips.Line(out, kv("Health", h), nil, 1, 1, 1) end end
  if on("verdict") then local t, r, g, b = U.Verdict(unit); if t then ns.Tips.Line(out, t, nil, r, g, b) end end
  if on("target") and A.Yes(_G.UnitExists, unit .. "target") then
    local who = A.Yes(_G.UnitIsUnit, unit .. "target", "player") and "|cffff5050YOU|r" or nm(unit .. "target")
    if who then ns.Tips.Line(out, kv("Targeting", "|cffffffff[|r" .. who .. "|cffffffff]|r"), nil, 1, 1, 1) end
  end
  if on("targetedby") then
    local l = U.TargetedBy(unit)
    if #l > 0 then
      local shown = {}; for i = 1, math.min(#l, 5) do shown[i] = l[i] end
      ns.Tips.Line(out, kv("Targeted by", table.concat(shown, ", ") .. (#l > 5 and (" +" .. (#l - 5)) or "")), nil, 1, 1, 1)
    end
  end
  do local l = {}; for i = 1, 8 do local fs = _G["GameTooltipTextLeft" .. i]; local t = fs and fs:GetText(); if type(t) == "string" then l[#l + 1] = i .. "=" .. (t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", "[icon]")) end end; U.lines = table.concat(l, " / ") end
  paintBar()
end, 20)
-- 5.0.678: the buff and debuff rows come after every other line. In the middle, a debuff that landed or ran out pushed half the tooltip up and down while you read it.
ns.Tips.Add("unit", "unittip_auras", function(tt, _, out)
  local unit = U.auraTurn; U.auraTurn = nil
  if not unit or not tt or not ns.Modules.IsOn("unittip") or not fromTooltip(tt) then return end
  pcall(auraLines, unit, out)
end, 900)
-- the room for the bar goes last (after every other addon's lines)
ns.Tips.Add("unit", "unittip_bar", function(tt, _, out)
  if not tt or not ns.Modules.IsOn("unittip") or not fromTooltip(tt) then return end
  pcall(applyFont, tt)
  pcall(extraRefresh, fromTooltip(tt))
  paintBar()
  if _G.C_Timer and _G.C_Timer.After then _G.C_Timer.After(0, function() pcall(ensureRoom) end); _G.C_Timer.After(.25, function() pcall(ensureRoom) end) end      -- after the other addons have added theirs
end, 999)

ns.UnitTipPost = function() pcall(ensureRoom) end      -- called by the tooltip core right after every provider line is in, so the bar room is the very last row at once (not a moment later)

local function frameParts()
  local tt = _G.GameTooltip; if not tt then return "" end
  local out = {}
  local ok = pcall(function()
    for i, c in ipairs({ tt:GetChildren() }) do
      local nm = c.GetName and c:GetName() or tostring(c.GetObjectType and c:GetObjectType() or "?")
      out[#out + 1] = nm .. (c.IsShown and c:IsShown() and "" or "(hidden)")
      if #out >= 12 then break end
    end
  end)
  local n = 0; pcall(function() for _, r in ipairs({ tt:GetRegions() }) do if r.IsShown and r:IsShown() and r.GetObjectType and r:GetObjectType() == "Texture" then n = n + 1 end end end)
  return ", tooltip parts: " .. table.concat(out, " ") .. "; shown textures " .. n .. (tt.am5e and ", Mentor skin on" or ", Mentor skin off") .. (_G.EllesmereUI and ", EllesmereUI loaded" or "")
end
-- which talent / specialization functions this client really has, and what they say about you (shown in Unit tip check)
local function talentProbe()
  local l = {}
  local names = { "GetNumTalentTabs", "GetTalentTabInfo", "GetNumTalents", "GetTalentInfo", "GetSpecialization", "GetSpecializationInfo", "GetNumSpecializations", "GetInspectSpecialization", "GetPrimaryTalentTree", "GetActiveTalentGroup", "GetNumTalentGroups", "GetSpecializationInfoForClassID" }
  local have = {}
  for _, n in ipairs(names) do if type(_G[n]) == "function" then have[#have + 1] = n end end
  l[#l + 1] = "talent functions here: " .. (#have > 0 and table.concat(have, ", ") or "none")
  for _, tn in ipairs({ "C_SpecializationInfo", "C_ClassTalents", "C_Traits", "C_Talent", "C_Talents" }) do
    local t = _G[tn]
    if type(t) == "table" then local k = {}; for key, v in pairs(t) do if type(v) == "function" then k[#k + 1] = key end end table.sort(k); l[#l + 1] = tn .. ": " .. table.concat(k, ", ", 1, math.min(#k, 14)) .. (#k > 14 and (" (+" .. (#k - 14) .. " more)") or "") end
  end
  local function try(label, fn, ...) if type(fn) == "function" then local r = { pcall(fn, ...) }; local o = {}; for i = 2, math.min(#r, 6) do o[#o + 1] = tostring(r[i]) end l[#l + 1] = label .. " = " .. (r[1] and table.concat(o, ", ") or ("error " .. tostring(r[2]))) end end
  try("GetNumTalentTabs()", _G.GetNumTalentTabs); try("GetSpecialization()", _G.GetSpecialization); try("GetNumSpecializations()", _G.GetNumSpecializations)
  try("GetPrimaryTalentTree()", _G.GetPrimaryTalentTree); try("GetNumTalentGroups()", _G.GetNumTalentGroups)
  if _G.C_SpecializationInfo then try("C_SpecializationInfo.GetSpecialization()", _G.C_SpecializationInfo.GetSpecialization); try("C_SpecializationInfo.GetNumSpecializations()", _G.C_SpecializationInfo.GetNumSpecializations) end
  return table.concat(l, "\n")
end
function U.Status() return ("last tooltip: %s\nwidth: %s\n%s\nPvP word: %s\n"):format(tostring(U.lines or "none yet"), tostring(U.lastW or "?"), tostring(U.dbg or "no inspect row yet"), tostring(_G.PVP)) .. ("unit tips: hooked bar %s, scale %s%%, last inspect: %s (%s), bar %s%s, inspect answers cached %d%s"):format(barHooked and "yes" or "no", tostring(get("scale") or 100), tostring(U.why or "none yet"), tostring(U.specWhy or "no answer read"), mybar and (mybar:IsShown() and "shown" or "hidden") or "not made", U.barErr and (" ERR " .. U.barErr) or "", (function() local n = 0 for _ in pairs(cache) do n = n + 1 end return n end)(), frameParts()) .. ("\ninspect: answer events seen %d, gear links read last time %s, talent tabs %s, %s"):format(U.evN or 0, tostring(U.links), tostring(tonumber((A.Safe(_G.GetNumTalentTabs, true))) or "none"), tostring(U.unitNote or "no answer handled yet")) .. "\nlast passes (line:text@size, S = bar room):\n" .. table.concat(U.passes or {}, "\n") .. "\n" .. talentProbe() end
function U.Preview()
  ns.Preview.Show("unittip", "Unit tooltip preview", function(P)
   local function body(p, H)
    local hs, ts = ns.Preview.TipSizes(); local STEP = ts + 2      -- real tooltip line height: its font size plus 2
    local function tx(x, y, str, r, g, b, wrap, just, font) return p:Text(x, y, str, r, g, b, wrap, just, font or "GameTooltipText") end
    local br, bg2, bb = bgColour("player"); local ba = (tonumber(get("bgalpha")) or 100) / 100
    p:Box(0, 0, 300, H, br or .02, bg2 or .02, bb or .04, br and ba or .95)
    local al = get("align") or "left"; local J = (al == "center") and "CENTER" or (al == "right") and "RIGHT" or "LEFT"
    local ol = get("outline") or "theme"
    if ol ~= "none" then   -- the outline, in the colour the real tooltip gets
      local orr, og, ob = outlineRGB(ol, nil); if ol == "unit" then orr, og, ob = 1, .55, .15 end
      p:Box(0, 0, 300, 2, orr, og, ob, 1); p:Box(0, H - 2, 300, 2, orr, og, ob, 1); p:Box(0, 0, 2, H, orr, og, ob, 1); p:Box(298, 0, 2, H, orr, og, ob, 1)
    end
    local function row(y, label, value, r, g, b)
      if J ~= "LEFT" then
        local function hx(v) return ("%02x"):format(math.floor((v or 1) * 255 + .5)) end
        tx(8, y, "|cff8f9bb3" .. label .. "|r  |cff" .. hx(r) .. hx(g) .. hx(b) .. value .. "|r", 1, 1, 1, 284, J)
      else
        local _, lw = tx(8, y, label, .56, .61, .70, 120)
        tx(8 + (lw or #label * 6) + 8, y, value, r or 1, g or 1, b or 1, 200)
      end
    end
    local x = 8
    if on("classicon") and J == "LEFT" then
      local _, cl; if _G.UnitClass then _, cl = _G.UnitClass("player") end
      p:Icon(x, 6, hs, "Interface\\Icons\\ClassIcon_" .. ((type(cl) == "string" and cl ~= "") and cl:sub(1, 1) .. cl:sub(2):lower() or "Hunter")); x = 8 + hs + 4
    end
    local r, g, b = 1, .55, .15
    if not on("namecolor") then r, g, b = 1, 1, 1 end
    if J == "LEFT" then tx(x, 8, "Thornbark", r, g, b, 200, nil, "GameTooltipHeaderText") else tx(8, 8, "Thornbark", r, g, b, 284, J, "GameTooltipHeaderText") end
    tx(8, 8 + hs + 2, "24 Orc Hunter", 1, 1, 1, J == "LEFT" and nil or 284, J)
    local BI = { "Interface\\Icons\\Spell_Holy_WordFortitude", "Interface\\Icons\\Spell_Nature_Regeneration", "Interface\\Icons\\Spell_Holy_MagicalSentry", "Interface\\Icons\\Spell_Nature_Lightning" }
    local DI = { "Interface\\Icons\\Spell_Shadow_CurseOfTounges", "Interface\\Icons\\Spell_Nature_Slow" }
    local function icons(x0, y0, list, n) for i = 1, n do p:Icon(x0 + (i - 1) * STEP, y0, STEP - 2, list[i]) end end
    local function T8(y, str, r, g, b) tx(8, y, str, r, g, b, 284, J) end
    local y = 8 + hs + 2 + STEP
    if on("health") then row(y, "Health", "4213 / 5140  (82%)"); y = y + STEP end
    if on("verdict") then T8(y, "Even: full experience", 1, .9, .3); y = y + STEP end
    if on("target") then row(y, "Targeting", "[Wolfhelm]", 1, .3, .3); y = y + STEP end
    if on("targetedby") then row(y, "Targeted by", "Mira, Dax"); y = y + STEP end
    if on("statlevel") then row(y, "Seen", "Levels 5-6  Boar"); y = y + STEP end
    if on("statzone") then row(y, "Found in", "Elwynn Forest"); y = y + STEP end
    if on("statxp") then row(y, "Experience", "42 (seen at level 5)"); y = y + STEP end
    if on("stathp") then row(y, "Health seen", "118"); y = y + STEP end
    if on("statkills") then row(y, "Kills seen", "37"); y = y + STEP end
    if on("drops") then
      T8(y, "Drops", .75, .75, .8); y = y + STEP
      if on("dblue") then T8(y, "  Cape of the Brotherhood" .. (on("dropchance") and "      4%" or ""), .25, .5, 1); y = y + STEP end
      if on("dgreen") then T8(y, "  Lion-Hide Jerkin" .. (on("dropchance") and "      11%" or ""), .1, 1, .1); y = y + STEP end
      if on("dwhite") then T8(y, "  Linen Cloth" .. (on("dropchance") and "      46%" or ""), 1, 1, 1); y = y + STEP end
      if on("dgrey") then T8(y, "  Torn Pelt" .. (on("dropchance") and "      52%" or ""), .6, .6, .6); y = y + STEP end
    end
    if on("vendor") then T8(y, "Vendor  repairs gear", .75, .75, .8); y = y + STEP; row(y, "  Blasting Powder", "4s", 1, 1, 1); y = y + STEP end
    if on("worth") then row(y, "Worth", "~12s 40c", 1, .85, .35); y = y + STEP; if on("worthskin") then row(y, "  Skinning", "~3s 10c", .75, .75, .8); y = y + STEP end if on("worthcoin") and on("fdb") then row(y, "  Coin", "~54c", .75, .75, .8); y = y + STEP end end
    local ap = get("aurapos") or "inside"
    if ap == "inside" then
      if get("aurasplit") and on("buffs") and on("debuffs") then
        if J == "LEFT" then tx(8, y, "Buffs", .56, .61, .70, 60); icons(52, y, BI, 3); icons(190, y, DI, 2); tx(228, y, "Debuffs", .56, .61, .70, 60) else row(y, "Buffs  [#] [#] [#]", "[#] [#]  Debuffs", 1, .75, .55) end; y = y + STEP
      else
        if on("buffs") then if J == "LEFT" then row(y, "Buffs", ""); icons(8 + 52, y, BI, 4) else row(y, "Buffs", "[#] [#] [#] [#]") end; y = y + STEP end
        if on("debuffs") then if J == "LEFT" then row(y, "Debuffs", "", 1, .5, .5); icons(8 + 66, y, DI, 2) else row(y, "Debuffs", "[#] [#]", 1, .5, .5) end; y = y + STEP end
      end
    elseif on("buffs") or on("debuffs") then
      local where = get("aurasplit") and on("buffs") and on("debuffs") and ((ap == "top" or ap == "below") and "buffs from the left edge, debuffs from the right" or "buffs at the right, debuffs at the left") or ({ top = "icons above the tooltip", below = "icons below the tooltip", right = "icons in a column at the right", left = "icons in a column at the left" })[ap]
      T8(y, "(" .. tostring(where) .. ")", .6, .6, .65, 280); y = y + STEP
    end
    if on("spec") then row(y, "Specialization", "Beast Mastery", 1, .6, .2); y = y + STEP end
    if on("ilvl") then row(y, "Item Level", "38", .1, 1, .1); y = y + STEP end
    local h = tonumber(get("barheight")) or 14
    p:Box(8, y + 6, 284, h, r, g, b, 1)       -- the bar goes under the last line, wherever that ends
    if on("bartext") then tx(100, y + 6 + math.max(0, math.floor((h - 12) / 2)), "4213 / 5140  (82%)", 1, 1, 1, 180) end
    return y + 6 + h
   end
   local dry = setmetatable({}, { __index = function() return function() end end })   -- a first pass that draws nothing, to learn how tall the box has to be
   local H = body(dry, 400) + 10
   body(P, H)
  end)
end

S.Define("unittip", {
  { key = "namecolor", default = true, kind = "check", label = "Name colour", tip = "Players in their class colour; creatures red when hostile, yellow when neutral, green when friendly, grey when dead.", tab = "Lines", preview = true },
  { key = "classicon", default = true, kind = "check", label = "Class icon", tip = "A small class icon in front of a player's name.", tab = "Lines", preview = true },
  { key = "raidmark", default = true, kind = "check", label = "Raid mark", tip = "The skull, cross or other mark on the unit in front of its name.", tab = "Lines", preview = true },
  { key = "guild", default = true, kind = "check", label = "Own guild in green", tip = "A player from your own guild gets a green guild line.", tab = "Lines", preview = true },
  { key = "verdict", default = true, kind = "check", label = "Danger line", tip = "For creatures you can attack: grey, easy, even, hard or dangerous for your level, and what the experience is worth.", tab = "Lines", preview = true },
  { key = "health", default = false, kind = "check", label = "Health line", tip = "A Health line with the numbers (creatures show the percentage only, the game does not give their real health).", tab = "Lines", preview = true },
  { key = "target", default = true, kind = "check", label = "Targeting", tip = "Who the unit has targeted. YOU in red when it is you.", tab = "Lines", preview = true },
  { key = "targetedby", default = true, kind = "check", label = "Targeted by", tip = "Which of your group (and you) have this unit targeted.", tab = "Lines", preview = true },
  { key = "barcolor", default = true, kind = "check", label = "Bar colour", tip = "Bar in class / reaction colour. The health bar takes the colour of the name: class colour for players, red / yellow / green for creatures.", tab = "Bar", preview = true },
  { key = "barheight", default = 14, kind = "slider", min = 6, max = 24, step = 1, label = "Bar height", tip = "How tall the health bar under the tooltip is (the game's own is about 6).", tab = "Bar", preview = true },
  { key = "zone", default = false, kind = "check", label = "Zone", tip = "Zone and subzone (yourself). On your own tooltip: Zone and Subzone lines.", tab = "Lines" },
  { key = "specicon", default = true, kind = "check", label = "Spec icon", tip = "The talent tree's icon in front of the spec name.", tab = "Inspect", preview = true },
  { key = "bartext", default = true, kind = "check", label = "Health numbers", tip = "Numbers on the health bar. The health bar under the tooltip shows the numbers or the percentage.", tab = "Bar", preview = true },
  { key = "statlevel", default = true, kind = "check", label = "Level range", tip = "For a creature: the levels it has been seen at, its type and family, from the shipped game data and what you have collected.", tab = "Stats", preview = true },
  { key = "statzone", default = true, kind = "check", label = "Zones", tip = "Where this creature lives: the zones it has been seen in, most common first.", tab = "Stats", preview = true },
  { key = "statxp", default = true, kind = "check", label = "Experience", tip = "The experience one kill gave, at the level closest to yours.", tab = "Stats", preview = true },
  { key = "stathp", default = true, kind = "check", label = "Health", tip = "The most health this creature has been seen with at its level. Mentor measures it every time you point at one.", tab = "Stats", preview = true },
  { key = "statkills", default = false, kind = "check", label = "Kills", tip = "How many kills of this creature the collected data holds.", tab = "Stats", preview = true },
  { key = "wstatlevel", default = "tip", kind = "choice", choices = { { "tip", "Tooltip" }, { "window", "Window" }, { "both", "Both" } }, label = "Range place", tip = "Level range: show in. Where this stat shows: on the unit tooltip, in the Stats window (a card that opens when you point at or target a creature and stays where you put it), or both.", tab = "Stats" },
  { key = "wstatzone", default = "tip", kind = "choice", choices = { { "tip", "Tooltip" }, { "window", "Window" }, { "both", "Both" } }, label = "Zones: show in", tip = "Where this stat shows: on the unit tooltip, in the Stats window (a card that opens when you point at or target a creature and stays where you put it), or both.", tab = "Stats" },
  { key = "wstatxp", default = "tip", kind = "choice", choices = { { "tip", "Tooltip" }, { "window", "Window" }, { "both", "Both" } }, label = "Experience: show in", tip = "Where this stat shows: on the unit tooltip, in the Stats window (a card that opens when you point at or target a creature and stays where you put it), or both.", tab = "Stats" },
  { key = "wstathp", default = "tip", kind = "choice", choices = { { "tip", "Tooltip" }, { "window", "Window" }, { "both", "Both" } }, label = "Health: show in", tip = "Where this stat shows: on the unit tooltip, in the Stats window (a card that opens when you point at or target a creature and stays where you put it), or both.", tab = "Stats" },
  { key = "wstatkills", default = "tip", kind = "choice", choices = { { "tip", "Tooltip" }, { "window", "Window" }, { "both", "Both" } }, label = "Kills: show in", tip = "Where this stat shows: on the unit tooltip, in the Stats window (a card that opens when you point at or target a creature and stays where you put it), or both.", tab = "Stats" },
  { key = "drops", default = true, kind = "check", label = "What it drops", tip = "For a creature: the items it has dropped for you and for the players whose data ships with Mentor, with the chance. Pick which colours to show below.", tab = "Drops", preview = true },
  { key = "dgrey", default = false, kind = "check", label = "Grey items", tip = "Show poor (grey) drops.", tab = "Drops", preview = true },
  { key = "dwhite", default = false, kind = "check", label = "White items", tip = "Show common (white) drops.", tab = "Drops", preview = true },
  { key = "dgreen", default = true, kind = "check", label = "Green items", tip = "Show uncommon (green) drops.", tab = "Drops", preview = true },
  { key = "dblue", default = true, kind = "check", label = "Blue items", tip = "Show rare (blue) drops.", tab = "Drops", preview = true },
  { key = "dpet", default = true, kind = "check", label = "Pets and mounts", tip = "Always list a pet or mount a creature has dropped, whatever its colour (pets are often white).", tab = "Drops", preview = true },
  { key = "dpurple", default = true, kind = "check", label = "Purple and better", tip = "Show epic (purple) and legendary (orange) drops.", tab = "Drops", preview = true },
  { key = "dropchance", default = true, kind = "check", label = "Show the chance", tip = "The share of this creature's loots that had the item. Fewer than three loots seen show 'seen' instead.", tab = "Drops", preview = true },
  { key = "worth", default = true, kind = "check", label = "Worth", tip = "For a creature: what one kill is worth on average, from the drops Mentor has seen (the chance of each item times its price). Uses the Auction House price when Auctionator, TSM or Mentor's scan knows it, otherwise the vendor price. Needs three or more loots seen.", tab = "Drops", preview = true },
  { key = "fdb", default = true, kind = "check", label = "ForeverDB", tip = "Use the ForeverDB addon (the shared Forever database) for creatures Mentor has no data of its own for: drop chances, level range and the coin they carry. It loads only when a creature tooltip needs it. Not installed: nothing changes.", tab = "Drops", preview = true },
  { key = "worthcoin", default = true, kind = "check", label = "Coin", tip = "Add the average coin a kill gives (from ForeverDB) to the worth lines.", tab = "Drops", preview = true },
  { key = "worthskin", default = true, kind = "check", label = "Skinning", tip = "Show the skinning part (leather and hides) on its own line. It counts only when you skin the creature.", tab = "Drops", preview = true },
  { key = "worthah", default = true, kind = "check", label = "Auction", tip = "Price items at the Auction House price when a price addon knows it. Off: vendor prices only.", tab = "Drops", preview = true },
  { key = "vendor", default = true, kind = "check", label = "What a vendor sells", tip = "For a friendly vendor: that it is one, whether it repairs, and the dearest things it sells (from the vendor list that ships with Mentor and what you saw when you opened it).", tab = "Drops", preview = true },
  { key = "vendormax", default = 5, kind = "slider", min = 1, max = 12, step = 1, label = "Vendor lines", tip = "How many of a vendor's items to list.", tab = "Drops", preview = true },
  { key = "dropmax", default = 5, kind = "slider", min = 1, max = 12, step = 1, label = "Most lines", tip = "How many drops to list (the best colour first).", tab = "Drops", preview = true },
  { key = "spec", default = true, kind = "check", label = "Spec", tip = "A player's talent spec and points per tree (Beast Mastery (31/20/0)). Mentor inspects the player under your mouse, one at a time, slowly, never in combat, and keeps the answer for five minutes. Needs the player to be close.", tab = "Inspect", preview = true },
  { key = "ilvl", default = true, kind = "check", label = "Item level", tip = "The average item level of what a player wears, from the same inspect.", tab = "Inspect", preview = true },
  { key = "buffs", default = true, kind = "check", label = "Buffs", tip = "A row of the unit's buffs (icons, with the stack count) on its tooltip. Shown again when you point at it again.", tab = "Auras", preview = true },
  { key = "debuffs", default = true, kind = "check", label = "Debuffs", tip = "A row of the unit's debuffs (icons, with the stack count) on its tooltip.", tab = "Auras", preview = true },
  { key = "auradetail", default = true, kind = "check", label = "Shift for details", tip = "Hold Shift over a unit and the buff and debuff icons become a list with each name, its stacks and the time left.", tab = "Auras", preview = true },
  { key = "auramax", default = 12, kind = "slider", min = 4, max = 30, step = 1, label = "Most icons", tip = "How many buffs and how many debuffs to show at most.", tab = "Auras", preview = true },
  { key = "aurasize", default = 16, kind = "slider", min = 10, max = 28, step = 1, label = "Icon size", tip = "Size of the buff and debuff icons.", tab = "Auras", preview = true },
  { key = "bfilter", default = "all", kind = "choice", choices = { { "all", "All" }, { "mine", "Mine" }, { "timed", "Timed" }, { "stack", "Stacked" } }, label = "Buffs", tip = "Which buffs to show: all of them, only the ones you cast, only the ones with a timer (no permanent auras), or only stacked ones.", tab = "Auras", preview = true },
  { key = "dfilter", default = "all", kind = "choice", choices = { { "all", "All" }, { "mine", "Mine" }, { "timed", "Timed" }, { "stack", "Stacked" } }, label = "Debuffs", tip = "Which debuffs to show: all of them, only the ones you put on it, only the ones with a timer, or only stacked ones.", tab = "Auras", preview = true },
  { key = "aurasplit", default = false, kind = "check", label = "Split", tip = "Buffs on the left, debuffs on the right: in the tooltip as one row each side, or outside it (above and below: buffs from the left edge, debuffs from the right edge; column modes: buffs at the right of the tooltip, debuffs at its left).", tab = "Auras", preview = true },
  { key = "aurapos", default = "inside", kind = "choice", choices = { { "inside", "In the tooltip" }, { "top", "Above it" }, { "below", "Below it" }, { "right", "Column at the right" }, { "left", "Column at the left" } }, label = "Where they show", tip = "In the tooltip as rows of icons, or as icons outside it: a row above, a row below, or a column at its right or left (debuffs get their own row or column, red framed). The outside icons also update while the tooltip stays open.", tab = "Auras", preview = true },
  { key = "bgmode", default = "theme", kind = "choice", choices = { { "theme", "Theme" }, { "game", "Game's own" }, { "black", "Black" }, { "grey", "Dark grey" }, { "blue", "Dark blue" }, { "class", "Unit colour (dark)" }, { "custom", "Custom colour" } }, label = "Background", tip = "The colour behind the tooltip text. Unit colour is a dark shade of the class or reaction colour.", tab = "Look", preview = true },
  { key = "bgcolor", default = { .05, .05, .08 }, kind = "color", label = "Custom colour", tip = "The colour behind the text when the background is set to Custom colour.", tab = "Look", preview = true },
  { key = "bgalpha", default = 100, kind = "slider", min = 20, max = 100, step = 5, label = "Background opacity", tip = "How solid the background is (percent). Only used when the background is not the game's own.", tab = "Look", preview = true },
  { key = "fontface", default = "game", kind = "choice", choices = { { "game", "Game's own" }, { "friz", "Friz Quadrata" }, { "arial", "Arial Narrow" }, { "morph", "Morpheus" }, { "skurri", "Skurri" }, { "body", "Nunito Sans" }, { "semi", "Nunito Sans SemiBold" }, { "bold", "Nunito Sans Bold" }, { "head", "Outfit" } }, label = "Font", tip = "The letter style of the tooltip text.", tab = "Look", preview = true },
  { key = "scaleall", default = true, kind = "check", label = "All sizes", tip = "The Size setting also applies to item, spell and other tooltips. Off = unit tooltips only.", tab = "Look" },
  { key = "fontall", default = true, kind = "check", label = "All tooltips", tip = "The Text size also applies to item, spell and other tooltips, and to lines other add-ons add late. Off = unit tooltips only.", tab = "Look" },
  { key = "fontsize", default = 0, kind = "slider", min = 0, max = 20, step = 1, label = "Text size", tip = "Size of the tooltip text (the name line is 2 larger). 0 = the game's own size.", tab = "Look", preview = true },
  { key = "align", default = "left", kind = "choice", choices = { { "left", "Left" }, { "center", "Centre" }, { "right", "Right" } }, label = "Text alignment", tip = "Where single lines of text sit in the tooltip: left, centre or right. Lines with a value on the right (like drop chances) stay as they are.", tab = "Look", preview = true },
  { key = "framepos", default = "cursor", kind = "choice", choices = { { "cursor", "At the mouse" }, { "right", "Right of the mouse" }, { "left", "Left of the mouse" }, { "game", "Game's own spot (corner)" } }, label = "Over unit frames", tip = "Where the tooltip goes when you point at a party, raid or target frame: next to the mouse (like over the world) or in the game's corner.", tab = "Where" },
  { key = "rounded", default = true, kind = "check", label = "Rounded outline", tip = "Draws the tooltip with soft rounded corners and an outline. Off gives a thin square edge.", tab = "Look", preview = true },
  { key = "softshadow", default = false, kind = "check", label = "Soft shadow", tip = "A soft shadow behind the tooltip.", tab = "Look", preview = true },
  { key = "outline", default = "theme", kind = "choice", choices = { { "theme", "Theme" }, { "accent", "Accent" }, { "unit", "Unit colour" }, { "white", "White" }, { "gold", "Gold" }, { "red", "Red" }, { "green", "Green" }, { "blue", "Blue" }, { "purple", "Purple" }, { "custom", "Custom colour" }, { "none", "No outline" } }, label = "Outline colour", tip = "Colour of the outline. Theme and Accent follow the look of the dock and cards (Prism).", tab = "Look", preview = true },
  { key = "outcolor", default = { .6, .6, .9 }, kind = "color", label = "Outline custom", tip = "The outline colour when Outline colour is set to Custom colour.", tab = "Look", preview = true },
  { key = "pvpline", default = true, kind = "check", label = "Faction", tip = "Faction and PvP on one line. Shows \"Alliance - PvP\" on one line instead of two. PvP means the player is flagged for PvP.", tab = "Lines", preview = true },
  { key = "compact", default = true, kind = "check", label = "Squeeze empty lines", tip = "Empty lines other addons leave in the tooltip (around quest objectives and the like) are squeezed to a thin gap, so the tooltip is shorter.", tab = "Look", preview = true },
  { key = "scale", default = 100, kind = "slider", min = 70, max = 150, step = 5, label = "Tooltip size", tip = "Scale of the game's tooltip (percent). 100 = the game's own size.", tab = "Size", preview = true },
})
S.OnChange("unittip", "unittip", function() pcall(U.StatApply)
   local s = tonumber(get("scale")) or 100; local g = _G.GameTooltip; if g and (s ~= 100 or g.am5scaled) then pcall(g.SetScale, g, s / 100); g.am5scaled = s ~= 100 or nil end end)
if ns.Sched and ns.Sched.After then ns.Sched.After(3, function() pcall(U.StatApply) end) end
-- 5.0.615: the every-tooltip hook was only put on when the first UNIT tooltip showed, so until you pointed at a unit (and on a fresh login) item, quest
-- and talent tooltips kept the game's size (his report: Text size 14, a Questie tooltip at 14/12 = untouched). Now it goes on at login when a Text size,
-- font or Size is set, and the moment one of them is changed.
function U.OnLogin() pcall(U.FontAllHook) end
pcall(U.FontAllHook)
pcall(S.OnChange, "unittip", "unittip.fontall", function() pcall(U.FontAllHook) end)
ns.Mark("Helpers/UnitTip")

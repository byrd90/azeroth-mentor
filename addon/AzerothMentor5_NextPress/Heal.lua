-- NextPress 2.1.0 - Healing helper: for any class that can heal (healers and off-healers), shows who needs a heal
-- (you, your party, a friendly target, your focus) and which heal to press, with its keybind.
-- Tiers in each class heal list: e = emergency (below the first %), b = big heal (below the second %),
-- s = top-off (below the third %). The first READY row of the deepest tier the player qualifies for is shown.
-- Classic Era: group health is readable, so the most hurt players are listed first with their % and range.
-- Retail / Forever: group health is hidden from addons. Each player gets a fixed row whose visibility and tier icon are
-- driven by a game-side health curve (UnitHealthPercent(unit, curve) -> alpha), so the row appears only when that
-- player is below your % and the right heal icon shows; NextPress never reads the number.
-- Display only: it never targets or casts. Target the player (or use a mouseover macro) and press the shown key.
local ns = AzerothMentor5NS
local NP = ns.NP
local HL = {}
NP.Heal = HL
local API, Pr = NP.API, NP.Profiles
local TIERS = { "e", "b", "s" }
-- the heal list's own look settings (Mentor > Heals tab); a missing one means the normal look
local function hcol(key, name) local c = NP.db.heal[key]; if type(c) == "table" then return c[1], c[2], c[3] end return NP.Display.Color(name) end

HL.mode = nil
local frame = CreateFrame("Frame", "NextPressHealFrame", UIParent)
frame:SetSize(180, 40); frame:SetFrameStrata("MEDIUM"); frame:SetClampedToScreen(true); frame:SetMovable(true); frame:Hide()
frame:EnableMouse(true); frame:RegisterForDrag("LeftButton")
frame:SetScript("OnDragStart", function(self) if not NP.db.display.locked then self:StartMoving() end end)
frame:SetScript("OnDragStop", function(self)
  self:StopMovingOrSizing()
  local p, _, rp, x, y = self:GetPoint()
  NP.db.heal.point = { p, "UIParent", rp, math.floor(x + 0.5), math.floor(y + 0.5) }
end)
HL.frame = frame
local title = frame:CreateFontString(nil, "OVERLAY")
title:SetPoint("BOTTOMLEFT", frame, "TOPLEFT", 0, 2)

local rows = {}
local MAXROWS = 7
local function makeRow(i)
  local r = {}
  r.f = CreateFrame("Frame", nil, frame)
  r.tiers = {}
  for t = 1, 3 do r.tiers[t] = NP.Display.MakeSlot(r.f, false) end
  r.name = r.f:CreateFontString(nil, "OVERLAY")
  r.info = r.f:CreateFontString(nil, "OVERLAY")
  rows[i] = r
  return r
end
for i = 1, MAXROWS do makeRow(i) end
HL.rows = rows

function HL.ApplyLayout()
  local c, d = NP.db.heal, NP.db.display
  frame:ClearAllPoints()
  local p = c.point or Pr.DEFAULTS.heal.point
  frame:SetPoint(p[1], UIParent, p[3], p[4], p[5])
  frame:SetScale((d.scale or 1) * (c.scale or 1)); frame:SetAlpha((d.alpha or 1) * (c.alpha or 1))
  frame:EnableMouse(not d.locked)
  local s = c.size
  local W_ = s + 50 + 10 * math.max(c.font, (c.infoFont or math.max(7, c.font - 2)) + 2)      -- the width follows the text size
  frame:SetSize(W_, s + 4)
  NP.Display.SetFont(title, c.font); title:SetTextColor(hcol("cBorder", "healBorder")); title:SetText((d.locked or c.showTitle == false) and "" or "Heals (drag)")
  local showName, showInfo = c.showName ~= false, c.showInfo ~= false
  for i, r in ipairs(rows) do
    r.f:SetSize(W_, s + 4); r.f:ClearAllPoints(); r.f:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -(i - 1) * (s + 6))
    for _, slot in ipairs(r.tiers) do
      slot.f:SetSize(s, s); slot.f:ClearAllPoints(); slot.f:SetPoint("LEFT", r.f, "LEFT", 2, 0)
      NP.Display.SetFont(slot.key, math.max(8, c.font)); slot.key:ClearAllPoints(); slot.key:SetPoint("BOTTOMRIGHT", slot.f, "BOTTOMRIGHT", -1, 1)
      slot.key:SetTextColor(NP.Display.Color("key")); slot.label:Hide()
    end
    local nf, inf = c.font, c.infoFont or math.max(7, c.font - 2)
    NP.Display.SetFont(r.name, nf); r.name:ClearAllPoints(); r.name:SetShown(showName)
    NP.Display.SetFont(r.info, inf); r.info:ClearAllPoints(); r.info:SetShown(showInfo)
    if showName and showInfo then r.name:SetPoint("TOPLEFT", r.f, "TOPLEFT", s + 8, -2); r.info:SetPoint("TOPLEFT", r.name, "BOTTOMLEFT", 0, -1)
    elseif showName then r.name:SetPoint("LEFT", r.f, "LEFT", s + 8, 0)
    else r.info:SetPoint("LEFT", r.f, "LEFT", s + 8, 0) end
    r.info:SetTextColor(hcol("cInfo", "healInfo"))
  end
end

-- ===== picking =====
local function hasHotOn(unit, list)
  if type(list) ~= "table" then list = { list } end
  local unknown = false
  for _, n in ipairs(list) do
    local v = API.MyHot(unit, n)
    if v then return true end
    if v == nil then unknown = true end
  end
  if unknown then return nil end
  return false
end
-- first ready row of a tier; unit-specific checks only where the game shows them
local tierPick = { e = {}, b = {}, s = {} }   -- AM-PERF: one result table per tier, reused (it was a new table per tier per tick; every caller uses the answer at once)
local function pickTier(tier, unit, ctx)
  for _, r in ipairs(Pr.Heals()) do
    if r.tier == tier and not r.off then
      local ok, _, item = NP.Engine.Check(r, ctx)
      if ok and unit then
        if r.hot and API.MyHot(unit, r.hot) == true then ok = false end
        if ok and r.noTargetDebuff and API.UnitDebuff(unit, r.noTargetDebuff) == true then ok = false end
        if ok and r.needHot and hasHotOn(unit, r.needHot) ~= true then ok = false end
      elseif ok and r.needHot then ok = false -- unit unknown: cannot confirm the HoT
      end
      if ok then local t = tierPick[tier]; t.spell, t.item, t.rule, t.tier = r.spell, item, r, tier; return t end
    end
  end
end
function HL.HasHeals()
  for _, r in ipairs(Pr.Heals()) do if r.spell and not r.off and API.Known(r.spell) then return true end end
  return false
end
function HL.Enabled() return NP.db and NP.db.heal.enabled and HL.HasHeals() end
function HL.CoversSelf() return HL.Enabled() and NP.db.heal.self end

local ulOut, ulSeen = {}, {}
local function ulAdd(u)
  if ulSeen[u] then return end
  local e = NP.P(UnitExists, u)
  if e == false then return end
  ulSeen[u] = true; ulOut[#ulOut + 1] = u
end
local PARTY = { "party1", "party2", "party3", "party4" }   -- AM-PERF: no string building per tick
local function unitList()
  local c = NP.db.heal
  wipe(ulOut); wipe(ulSeen)
  local out, seen = ulOut, ulSeen
  local add = ulAdd
  if c.self then add("player") end
  local inGroup = (IsInGroup and NP.P(IsInGroup)) or (GetNumPartyMembers and (NP.P(GetNumPartyMembers) or 0) > 0)
  if c.party and inGroup then for i = 1, 4 do add(PARTY[i]) end end
  if c.target and API.FriendlyTarget() then
    local same = false
    for _, u in ipairs(out) do if NP.P(UnitIsUnit, u, "target") then same = true end end
    if not same then add("target") end
  end
  if c.focus then
    local f = NP.P(UnitExists, "focus")
    if f and NP.P(UnitIsFriend, "player", "focus") then
      local same = false
      for _, u in ipairs(out) do if NP.P(UnitIsUnit, u, "focus") then same = true end end
      if not same then add("focus") end
    end
  end
  return out
end

local function classColor(fs, unit)
  if NP.db.heal.classNames == false then fs:SetTextColor(hcol("cName", "key")); return end
  local ok, _, cls = pcall(UnitClass, unit)
  local c = ok and type(cls) == "string" and not NP.secret(cls) and RAID_CLASS_COLORS and RAID_CLASS_COLORS[cls]
  if c then fs:SetTextColor(c.r, c.g, c.b) else fs:SetTextColor(1, 1, 1) end
end
local function setName(fs, unit)
  local n = UnitName(unit)
  if not pcall(fs.SetText, fs, n) then fs:SetText(unit) end -- SetText accepts hidden names on modern clients
  classColor(fs, unit)
end
local function hint(unit)
  if unit == "player" then return "on you" end
  local t = NP.P(UnitIsUnit, unit, "target")
  if t == true then return "targeted - press" end
  if t == false then return "target them, then press" end
  return "target them, press"
end
local function paintTier(slot, pick)
  slot.icon:SetTexture((pick.item and API.ItemIcon(pick.item)) or API.Icon(pick.spell) or 134400)
  slot.icon:SetDesaturated(false)
  slot.key:SetText((NP.db.display.showKey and NP.db.heal.iconKey ~= false) and ((pick.item and API.ItemKey(pick.item)) or API.Key(pick.spell)) or "")
  local br, bg, bb
  if pick.tier == "e" then br, bg, bb = hcol("cEmerg", "defBorder") else br, bg, bb = hcol("cBorder", "healBorder") end
  slot.border:SetColorTexture(br, bg, bb, NP.db.heal.border == false and 0 or 1)
  if NP.db.display.showSwipe and pick.spell then API.SetSwipe(slot.cd, pick.spell) else pcall(slot.cd.Clear, slot.cd) end
  slot.f:Show()
end
local TNAME = { e = "emergency", b = "big heal", s = "top-off" }
local function keyText(pick)
  local k = (pick.item and API.ItemKey(pick.item)) or API.Key(pick.spell)
  if k == "" then return "|cffaaaaaa(no key bound)|r" end
  return "|cffffffff" .. k .. "|r"
end

-- ----- Classic: readable health -----
local function updateRead(units, ctx)
  local c = NP.db.heal
  local hurt = {}
  for _, u in ipairs(units) do
    local hp = API.HealthPct(u)
    local dead = NP.P(UnitIsDeadOrGhost, u)
    if hp and not dead and hp < c.small then hurt[#hurt + 1] = { unit = u, hp = hp } end
  end
  table.sort(hurt, function(a, b) return a.hp < b.hp end)
  local shown = 0
  for i, r in ipairs(rows) do
    local h = hurt[i]
    local pick
    if h and i <= c.rows then
      local order = (h.hp < c.emergency and { "e", "b", "s" }) or (h.hp < c.big and { "b", "s" }) or { "s" }
      for _, t in ipairs(order) do pick = pickTier(t, h.unit, ctx); if pick then break end end
    end
    if pick then
      shown = shown + 1
      r.f:Show(); r.f:SetAlpha(1)
      paintTier(r.tiers[1], pick); r.tiers[2].f:Hide(); r.tiers[3].f:Hide()
      local range = pick.spell and API.InRangeOf(pick.spell, h.unit)
      r.tiers[1].icon:SetDesaturated(range == false)
      setName(r.name, h.unit)
      r.info:SetText(("%s%s  %s %s"):format(c.showHp and (math.floor(h.hp + 0.5) .. "%  ") or "", range == false and "|cffff5555out of range|r" or hint(h.unit),
        keyText(pick), pick.spell and ("- " .. pick.spell) or ""))
    else r.f:Hide() end
  end
  return shown
end

-- ----- Retail / Forever: hidden health, game-side curves -----
local curves = { key = nil }
local function makeCurve(points)
  local cv = C_CurveUtil.CreateColorCurve()
  if Enum and Enum.LuaCurveType and Enum.LuaCurveType.Step and cv.SetType then cv:SetType(Enum.LuaCurveType.Step) end
  for _, p in ipairs(points) do cv:AddPoint(p[1], CreateColor(1, 1, 1, p[2])) end
  return cv
end
local function band(lo, hi)
  if lo <= 0 then return makeCurve({ { 0, 1 }, { hi / 100, 0 } }) end
  return makeCurve({ { 0, 0 }, { lo / 100, 1 }, { hi / 100, 0 } })
end
local function buildCurves(picks)
  local c = NP.db.heal
  -- AM-PERF: compared as numbers; building a text key (and a small table) on every tick made garbage
  local he, hb, hs = picks.e ~= nil, picks.b ~= nil, picks.s ~= nil
  if curves.key and curves.ke == c.emergency and curves.kb == c.big and curves.ks == c.small and curves.he == he and curves.hb == hb and curves.hs == hs then return true end
  local th = { e = c.emergency, b = c.big, s = c.small }
  local key = true
  local ok, err = pcall(function()
    local lo, top = 0, 0
    for _, t in ipairs(TIERS) do
      if picks[t] then curves[t] = band(lo, th[t]); lo = th[t]; top = th[t] else curves[t] = nil end
    end
    curves.row = top > 0 and band(0, top) or nil
  end)
  if not ok then HL.error = tostring(err); curves.key = nil; return false end
  curves.key = key
  curves.ke, curves.kb, curves.ks, curves.he, curves.hb, curves.hs = c.emergency, c.big, c.small, he, hb, hs
  return true
end
local function alphaFrom(f, unit, cv)
  local color = UnitHealthPercent(unit, true, cv)
  f:SetAlpha(select(4, color:GetRGBA()))
end
local cPicks, cKeys, cText, cA, cB, cC = {}, {}, "", false, false, false
local function updateCurve(units, ctx)
  local picks = cPicks
  for _, t in ipairs(TIERS) do picks[t] = pickTier(t, nil, ctx) end
  -- AM-PERF: the "emergency 3 / big heal 4" text only changes when a pick or its key changes, so it is built then and not for every row on every tick
  do
    local a, b, s3 = picks.e and (picks.e.spell or picks.e.item) or false, picks.b and (picks.b.spell or picks.b.item) or false, picks.s and (picks.s.spell or picks.s.item) or false
    if a ~= cA or b ~= cB or s3 ~= cC or (GetTime() - (HL.keysAt or 0)) > 2 then
      cA, cB, cC, HL.keysAt = a, b, s3, GetTime()
      for i = #cKeys, 1, -1 do cKeys[i] = nil end
      for _, t in ipairs(TIERS) do local pk = picks[t]; if pk then cKeys[#cKeys + 1] = TNAME[t] .. " " .. keyText(pk) end end
      cText = table.concat(cKeys, " / ")
    end
  end
  if not (C_CurveUtil and C_CurveUtil.CreateColorCurve and UnitHealthPercent and CreateColor) or not buildCurves(picks) or not curves.row then
    for _, r in ipairs(rows) do r.f:Hide() end
    return 0
  end
  local c = NP.db.heal
  local shown = 0
  for i, r in ipairs(rows) do
    local u = units[i]
    if u and i <= c.rows then
      r.f:Show()
      if pcall(alphaFrom, r.f, u, curves.row) then
        shown = shown + 1
        for ti, t in ipairs(TIERS) do
          local slot = r.tiers[ti]
          if picks[t] then paintTier(slot, picks[t]); if not pcall(alphaFrom, slot.f, u, curves[t]) then slot.f:Hide() end
          else slot.f:Hide() end
        end
        setName(r.name, u)
        r.info:SetText(hint(u) .. "  " .. cText)
      else r.f:Hide() end
    else r.f:Hide() end
  end
  return shown
end

local function preview()
  local c = NP.db.heal
  for i, r in ipairs(rows) do
    if i <= math.min(2, c.rows) then
      r.f:Show(); r.f:SetAlpha(1)
      local s = r.tiers[1]; s.icon:SetTexture(134400); s.key:SetText(i == 1 and "3" or "4"); local br, bg, bb; if i == 1 then br, bg, bb = hcol("cEmerg", "defBorder") else br, bg, bb = hcol("cBorder", "healBorder") end; s.border:SetColorTexture(br, bg, bb, c.border == false and 0 or 1); s.key:SetText(c.iconKey ~= false and (i == 1 and "3" or "4") or ""); s.f:Show(); s.f:SetAlpha(1)
      r.tiers[2].f:Hide(); r.tiers[3].f:Hide()
      r.name:SetText(i == 1 and "Party member" or "You"); if c.classNames == false then r.name:SetTextColor(hcol("cName", "key")) else r.name:SetTextColor(1, 1, 1) end
      r.info:SetText(((c.showHp ~= false) and (i == 1 and "32%  " or "71%  ") or "") .. (i == 1 and "target them, then press 3" or "on you  4"))
    else r.f:Hide() end
  end
end

local lastHeal = 0
function HL.Update(ctx)
  local c = NP.db.heal
  -- AM-PERF: out of combat the heal rows only need a refresh about 3 times a second
  if not NP.preview and GetTime then   -- in a fight the rows follow health 5 times a second (the game-side curve does the fine part); it was every tick
    local t = GetTime(); if t - lastHeal < (ctx.combat and 0.19 or 0.3) and t >= lastHeal then return end; lastHeal = t
  end
  if NP.preview and c.enabled then frame:Show(); preview(); HL.mode = "preview"; return end
  if not HL.Enabled() or (c.onlyCombat and not ctx.combat) or UnitIsDeadOrGhost("player") then frame:Hide(); HL.mode = "off"; return end
  local units = unitList()
  local readable = true
  for _, u in ipairs(units) do if API.HealthPct(u) == nil then readable = false; break end end
  local n
  if readable then HL.mode = "read"; n = updateRead(units, ctx)
  else HL.mode = "curve"; n = updateCurve(units, ctx) end
  frame:SetShown(n > 0)
end
ns.Mark("NextPress/Heal")

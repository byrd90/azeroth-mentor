-- Mana helper and finisher icons (ported from the 4.6 ManaAlert): a spell icon that appears only while your mana is low (Life Tap, Evocation,
-- Innervate, Mana Tide Totem, the wand...), or while your target is almost dead (Execute, Hammer of Wrath...). Also in combat: the game hides mana and
-- health from addons then, so Mentor hands the game a step curve (UnitPowerPercent / UnitHealthPercent) and the game turns the hidden percent into the icon's
-- opacity. Mentor never reads the number. Two curves stacked (mana low AND health not low) multiply. Display only: it never casts.
local ns = AzerothMentor5NS
local M = {}
ns.ManaAlert = M
local S, A = ns.Settings, ns.Api
-- { spell, manaBelow %, hpAbove % or nil, note, targetHpBelow % (finishers) }
local BY = {
  WARLOCK = { { "Life Tap", 35, 35, "Mana low, health fine" }, { "Shoot", 15, nil, "Wand while you regenerate" },
              { "Shadowburn", nil, nil, "Finisher: target almost dead", 20 }, { "Drain Soul", nil, nil, "Target almost dead: a soul shard if it dies", 25 } },
  PRIEST  = { { "Shoot", 15, nil, "Wand while you regenerate" }, { "Shadow Word: Death", nil, nil, "Finisher: target almost dead", 20 } },
  WARRIOR = { { "Execute", nil, nil, "Finisher: target almost dead", 20 } },
  PALADIN = { { "Hammer of Wrath", nil, nil, "Finisher: target almost dead", 20 } },
  MAGE    = { { "Evocation", 15, nil, "Restores a lot of mana" }, { "Shoot", 15, nil, "Wand while you regenerate" } },
  DRUID   = { { "Innervate", 25, nil, "Regenerates mana fast" } },
  SHAMAN  = { { "Mana Tide Totem", 30, nil, "Gives mana to the group" } },
  HUNTER  = { { "Aspect of the Viper", 20, nil, "Regenerates mana (lower damage)" } },
}
local function get(k) return S.Get("manaalert", k) end
local function db() AzerothMentor5DB.m = AzerothMentor5DB.m or {}; local d = AzerothMentor5DB.m.manaalert or {}; AzerothMentor5DB.m.manaalert = d; return d end
local function classTok() local _, t = A.Safe(_G.UnitClass, "player"); return type(t) == "string" and t or nil end
function M.Applies() return BY[classTok()] ~= nil end
local function known(name)
  local C = _G.C_Spell; local i = C and C.GetSpellInfo and A.Safe(C.GetSpellInfo, name)
  return type(i) == "table" and i.spellID and A.SpellKnown(i.spellID) or false
end
-- the spell's picture, asked several ways (the game version decides which one answers); the question mark only when none does
local function iconOf(name)
  local C = _G.C_Spell
  local info = C and C.GetSpellInfo and A.Safe(C.GetSpellInfo, name)
  local id = type(info) == "table" and info.spellID or nil
  local t = id and C and C.GetSpellTexture and A.Safe(C.GetSpellTexture, id)
  if not t and id and ns.Api.Old.GetSpellTexture then t = A.Safe(ns.Api.Old.GetSpellTexture, id) end
  if not t and ns.Api.Old.GetSpellTexture then t = A.Safe(ns.Api.Old.GetSpellTexture, name) end
  if not t and type(info) == "table" then t = info.iconID or info.originalIconID end
  return t or A.SpellIcon(name) or 134400
end
local frame, slots, curves, modern = nil, {}, {}, false
local function curve(pct, below)
  local cv = C_CurveUtil.CreateColorCurve()
  if Enum and Enum.LuaCurveType and Enum.LuaCurveType.Step and cv.SetType then cv:SetType(Enum.LuaCurveType.Step) end
  if below then cv:AddPoint(0, CreateColor(1, 1, 1, 1)); cv:AddPoint(pct / 100, CreateColor(1, 1, 1, 0))
  else cv:AddPoint(0, CreateColor(1, 1, 1, 0)); cv:AddPoint(pct / 100, CreateColor(1, 1, 1, 1)) end
  return cv
end
local function curveFor(kind, pct) local k = kind .. pct; if not curves[k] then curves[k] = curve(pct, kind == "m") end return curves[k] end
local function manaPct(e) local o = tonumber(get("manaAt")) or 0; return o > 0 and o or e[2] end
local function finishPct(e) local o = tonumber(get("finishAt")) or 0; return o > 0 and o or e[5] end
local function ensure()
  if frame then return end
  frame = CreateFrame("Frame", "AM5ManaAlert", UIParent)
  frame:SetSize(44, 44); frame:SetFrameStrata("MEDIUM"); frame:SetClampedToScreen(true); frame:SetMovable(true); frame:EnableMouse(true); frame:RegisterForDrag("LeftButton")
  frame:SetScript("OnDragStart", function(self) if not get("locked") then self:StartMoving() end end)
  frame:SetScript("OnDragStop", function(self) self:StopMovingOrSizing(); local p, _, rp, x, y = self:GetPoint(); db().point = { p, rp, math.floor(x + .5), math.floor(y + .5) } end)
  frame:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:AddLine("Mentor mana helper", 1, 1, 1)
    GameTooltip:AddLine("Icons appear by themselves when your mana is low (or a target is almost dead), in combat too. Drag to move.", .8, .8, .8, true)
    for _, s in ipairs(slots) do if s.e and s.shown then GameTooltip:AddLine(s.e[1] .. ": " .. s.e[4], .7, 1, .7) end end
    GameTooltip:Show()
  end)
  frame:SetScript("OnLeave", function() GameTooltip:Hide() end)
  M.Place()
end
function M.Place()
  if not frame then return end
  local p = db().point; frame:ClearAllPoints()
  if p then frame:SetPoint(p[1], UIParent, p[2], p[3], p[4]) else frame:SetPoint("CENTER", UIParent, "CENTER", 0, -150) end
end
local function makeSlot()
  local m = CreateFrame("Frame", nil, frame); local h = CreateFrame("Frame", nil, m)   -- m: opacity from mana; h: opacity from health (multiplies)
  local s = { m = m, h = h }
  s.border = h:CreateTexture(nil, "BACKGROUND"); s.border:SetColorTexture(.2, .8, 1, 1)
  s.icon = h:CreateTexture(nil, "ARTWORK"); s.icon:SetTexCoord(.07, .93, .07, .93)
  return s
end
local function alphaFrom(f, fn) local color = fn(); f:SetAlpha(select(4, color:GetRGBA())) end
local function plainPct(unit, power)
  local f, mx = power and _G.UnitPower or _G.UnitHealth, power and _G.UnitPowerMax or _G.UnitHealthMax
  local a, b = A.Num(A.Safe(f, unit, power and 0 or nil)), A.Num(A.Safe(mx, unit, power and 0 or nil))      -- 0 = mana, also for a druid in a form
  if a and b and b > 0 then return a / b * 100 end
end
local function enemyTarget() return A.Yes(_G.UnitExists, "target") and A.Yes(_G.UnitCanAttack, "player", "target") and not A.Yes(_G.UnitIsDead, "target") end
function M.Update()
  if not frame then return end
  if not ns.Modules.IsOn("manaalert") or get("on") ~= true then frame:Hide(); return end
  local foe
  for _, s in ipairs(slots) do
    local e = s.e
    if e and e[5] then
      if foe == nil then foe = enemyTarget() end
      if not foe then s.m:SetAlpha(0); s.shown = false
      elseif modern then s.m:SetAlpha(1); pcall(alphaFrom, s.h, function() return UnitHealthPercent("target", true, curveFor("m", finishPct(e))) end); s.shown = true
      else local hp = plainPct("target", false); local on = hp and hp < finishPct(e); s.m:SetAlpha(on and 1 or 0); s.h:SetAlpha(1); s.shown = on and true or false end
    elseif modern then
      pcall(alphaFrom, s.m, function() return UnitPowerPercent("player", 0, false, curveFor("m", manaPct(e))) end)
      if e[3] then pcall(alphaFrom, s.h, function() return UnitHealthPercent("player", true, curveFor("h", e[3])) end) else s.h:SetAlpha(1) end
      s.shown = true
    else
      local pp, hp = plainPct("player", true), plainPct("player", false)
      local on = pp and pp < manaPct(e) and (not e[3] or (hp or 100) > e[3]); s.m:SetAlpha(on and 1 or 0); s.h:SetAlpha(1); s.shown = on and true or false
    end
  end
  frame:Show()
end
function M.Layout()
  if not frame then return end
  local size = tonumber(get("size")) or 40
  frame:SetSize(math.max(1, #slots) * (size + 6), size + 4)
  for i, s in ipairs(slots) do
    s.m:SetSize(size, size); s.m:ClearAllPoints(); s.m:SetPoint("LEFT", frame, "LEFT", (i - 1) * (size + 6) + 2, 0); s.h:SetAllPoints(s.m)
    s.border:ClearAllPoints(); s.border:SetPoint("TOPLEFT", s.h, "TOPLEFT", -2, 2); s.border:SetPoint("BOTTOMRIGHT", s.h, "BOTTOMRIGHT", 2, -2)
    s.icon:ClearAllPoints(); s.icon:SetAllPoints(s.h)
  end
end
local listening = false
function M.Refresh()
  local list = BY[classTok()]
  if not (ns.Modules.IsOn("manaalert") and get("on") == true and list) then
    if frame then frame:Hide() end
    if listening then
      listening = false
      ns.Ev.Off("UNIT_POWER_UPDATE", "manaalert"); ns.Ev.Off("UNIT_HEALTH", "manaalert"); ns.Ev.Off("UNIT_HEALTH", "manaalert2"); ns.Ev.Off("PLAYER_TARGET_CHANGED", "manaalert"); ns.Ev.Off("SPELLS_CHANGED", "manaalert")
    end
    return
  end
  ensure()
  modern = (_G.C_CurveUtil and C_CurveUtil.CreateColorCurve and _G.UnitPowerPercent and _G.UnitHealthPercent and _G.CreateColor and _G.CurveConstants ~= nil) and true or false
  for _, s in ipairs(slots) do s.m:Hide() end
  local i = 0
  for _, e in ipairs(list) do
    if known(e[1]) then
      i = i + 1; slots[i] = slots[i] or makeSlot()
      local s = slots[i]; s.e = e; s.m:Show(); s.icon:SetTexture(iconOf(e[1]))
    end
  end
  for j = i + 1, #slots do slots[j].e = nil end
  while #slots > i do table.remove(slots) end
  if i == 0 then frame:Hide(); return end
  M.Layout()
  if not listening then
    listening = true
    local upd = function() ns.Ev.Coalesce("manaalert", .05, M.Update) end
    ns.Ev.OnUnit("UNIT_POWER_UPDATE", "player", "manaalert", upd)
    ns.Ev.OnUnit("UNIT_HEALTH", "player", "manaalert", upd); ns.Ev.OnUnit("UNIT_HEALTH", "target", "manaalert2", upd)
    ns.Ev.On("PLAYER_TARGET_CHANGED", "manaalert", upd)
    ns.Ev.On("SPELLS_CHANGED", "manaalert", function() ns.Ev.Coalesce("manaalertR", 1, M.Refresh) end)
  end
  M.Update()
end
function M.OnLogin() M.Refresh() end
function M.Reset() db().point = nil; M.Place() end
function M.Status()
  local n = 0; for _, s in ipairs(slots) do if s.shown then n = n + 1 end end
  return ("mana helper: class %s, listed %s, switched on %s, icons %d (showing %d), curves %s, listening %s"):format(classTok() or "?", tostring(M.Applies()), tostring(get("on") == true), #slots, n, modern and "game" or "plain", tostring(listening))
end
function M.Preview()
  ns.Preview.Show("manaalert", "Mana helper preview", function(p)
    local list = BY[classTok()] or {}; local sz = tonumber(get("size")) or 40
    p:Box(0, 0, math.max(220, 24 + 3 * (sz + 8)), sz + 40, .05, .06, .08, .9)
    for i = 1, math.min(#list, 3) do p:Icon(8 + (i - 1) * (sz + 8), 8, sz, A.SpellIcon(list[i][1]) or 134400) end
    local at = tonumber(get("manaAt")) or 0
    p:Text(8, sz + 16, at > 0 and ("Shows when mana is below " .. at .. "%") or "Shows at each spell's own mana level", .8, .8, .85, 300)
  end)
end
local function pick(list) local t = {}; for _, v in ipairs(list) do t[#t + 1] = { v, v == 0 and "Spell default" or (v .. "%") } end return t end
S.Define("manaalert", {
  { key = "on", default = true, kind = "check", label = "Mana helper", tip = "Show the mana helper. On by default, as in 4.6. An icon that appears by itself when your mana is low, or a finisher is ready (Execute, Hammer of Wrath...). While off nothing is registered.", tab = "Icons", preview = true },
  { key = "locked", default = false, kind = "check", label = "Lock its place", tip = "Stops dragging.", tab = "Icons" },
  { key = "manaAt", default = 0, kind = "choice", choices = pick({ 0, 15, 25, 35, 50 }), label = "Icon below", tip = "Show the mana icon below. Spell default uses each spell's own level.", tab = "Icons", preview = true },
  { key = "finishAt", default = 0, kind = "choice", choices = pick({ 0, 15, 20, 25, 35 }), label = "Finisher at", tip = "Finisher icons when the target is below. Spell default uses each spell's own level.", tab = "Icons", preview = true },
  { key = "size", default = 40, kind = "slider", min = 24, max = 72, step = 4, label = "Icon size", tip = "Pixels.", tab = "Icons", preview = true },
})
S.OnChange("manaalert", "manaalert", function(key) if key == "size" then M.Layout() else M.Refresh() end end)
ns.Mark("Helpers/ManaAlert")

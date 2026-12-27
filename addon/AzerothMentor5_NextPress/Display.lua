-- NextPress 2.0.0 - Display: main icon, next icon, up-next queue, defensive/heal slot, all customizable
-- (sizes, fonts, outline, text sizes, colors, key position, growth direction, spacing, scale, alpha).
local ns = AzerothMentor5NS
local NP = ns.NP
local D = {}
NP.Display = D
local API = NP.API

D.FONTS = {
  { "Friz Quadrata", "Fonts\\FRIZQT__.TTF" }, { "Arial Narrow", "Fonts\\ARIALN.TTF" },
  { "Morpheus", "Fonts\\MORPHEUS.TTF" }, { "Skurri", "Fonts\\SKURRI.TTF" },
}
D.OUTLINES = { { "None", "" }, { "Outline", "OUTLINE" }, { "Thick outline", "THICKOUTLINE" }, { "Monochrome", "MONOCHROME,OUTLINE" } }
D.KEYPOS = { "BOTTOMRIGHT", "BOTTOMLEFT", "TOPRIGHT", "TOPLEFT", "BOTTOM", "TOP", "CENTER" }
D.GROW = { "RIGHT", "LEFT", "DOWN", "UP" }
D.SIDES = { "LEFT", "RIGHT", "TOP", "BOTTOM" }
D.SHOWWHEN = { { "Always", "always" }, { "In combat", "combat" }, { "With an enemy target", "target" } }

-- Font list including LibSharedMedia fonts when another addon provides the library.
function D.FontList()
  local list, seen = {}, {}
  for _, f in ipairs(D.FONTS) do list[#list + 1] = f; seen[f[1]] = true end
  local LSM = LibStub and LibStub("LibSharedMedia-3.0", true)
  if LSM then
    for _, name in ipairs(LSM:List("font")) do if not seen[name] then list[#list + 1] = { name, LSM:Fetch("font", name) }; seen[name] = true end end
  end
  return list
end
local function fontPath(name)
  for _, f in ipairs(D.FontList()) do if f[1] == name then return f[2] end end
  return STANDARD_TEXT_FONT
end
local function setFont(fs, size)
  local d = NP.db.display
  local sz = math.max(6, math.floor(size + 0.5))
  pcall(fs.SetFont, fs, fontPath(d.font), sz, d.outline or "OUTLINE")
  -- SetFont's return value differs between clients; GetFont() is nil when the font file failed to load.
  if not fs:GetFont() then fs:SetFont(STANDARD_TEXT_FONT, sz, "OUTLINE") end
end
-- class colour for the normal borders (option "classBorder", on by default). Borders that carry a meaning keep their
-- own colour: major cooldown, defensive, heal, HOLD and burst.
local CLASS_KEYS = { border = true, nextBorder = true }
local function classColor()
  local _, cls = UnitClass("player")
  local t = (CUSTOM_CLASS_COLORS and CUSTOM_CLASS_COLORS[cls]) or (RAID_CLASS_COLORS and RAID_CLASS_COLORS[cls])
  if t and t.r then return t.r, t.g, t.b end
end
local function color(k)
  local d = NP.db.display
  if CLASS_KEYS[k] and d.classBorder ~= false then local r, g, b = classColor(); if r then return r, g, b end end
  local c = d.colors[k] or { 1, 1, 1 }; return c[1], c[2], c[3]
end

-- ===== Frames =====
local root = CreateFrame("Frame", "NextPressFrame", UIParent)
root:SetSize(60, 60); root:SetFrameStrata("MEDIUM"); root:SetClampedToScreen(true); root:SetMovable(true); root:Hide()
D.root = root

local function makeSlot(parent, isMain)
  local s = {}
  local f = CreateFrame("Frame", nil, parent)
  s.f = f
  s.border = f:CreateTexture(nil, "BACKGROUND"); s.border:SetPoint("TOPLEFT", -2, 2); s.border:SetPoint("BOTTOMRIGHT", 2, -2)
  s.border:SetColorTexture(0, 0, 0, 1)
  s.icon = f:CreateTexture(nil, "ARTWORK"); s.icon:SetAllPoints(); s.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  s.cd = CreateFrame("Cooldown", nil, f, "CooldownFrameTemplate"); s.cd:SetAllPoints()
  if s.cd.SetDrawEdge then s.cd:SetDrawEdge(false) end
  if s.cd.SetHideCountdownNumbers then s.cd:SetHideCountdownNumbers(true) end
  local over = CreateFrame("Frame", nil, f); over:SetAllPoints(); over:SetFrameLevel((tonumber(s.cd:GetFrameLevel()) or 1) + 2)
  s.key = over:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  s.label = over:CreateFontString(nil, "OVERLAY", "GameFontNormal"); s.label:SetPoint("TOP", f, "BOTTOM", 0, -4)
  s.mv = over:CreateTexture(nil, "OVERLAY"); s.mv:SetSize(14, 14); s.mv:SetPoint("TOPRIGHT", f, "TOPRIGHT", 3, 3); s.mv:SetColorTexture(0.05, 0.35, 0.1, 0.95); s.mv:Hide()
  s.mvt = over:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall"); s.mvt:SetPoint("CENTER", s.mv, "CENTER", 0, 0); s.mvt:SetText("|cffffffffM|r"); s.mvt:Hide()
  s.isMain = isMain
  f:Hide()
  return s
end
D.MakeSlot, D.SetFont, D.Color = makeSlot, setFont, color
D.main = makeSlot(root, true)
D.main.f:SetAllPoints(root); D.main.f:Show()
D.queue = {}
for i = 1, 6 do D.queue[i] = makeSlot(root, false) end
D.defE = makeSlot(root, false)
D.defH = makeSlot(root, false)
D.aoeText = D.main.f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
D.aoeText:SetPoint("BOTTOM", D.main.f, "TOP", 0, 3)
-- 2.2.0 (Retail Demonology / Unholy, original 1.4.1 logic): badge row, info line and HOLD text
D.badges = {}
for i = 1, 4 do
  local b = makeSlot(root, false)
  b.text = b.label
  D.badges[i] = b
end
-- 5.0.265: the swap mark inside the main button: an arrow and/or "SWITCH" over the icon while the pick says Switch target
do
  local sw = CreateFrame("Frame", nil, D.main.f); sw:SetAllPoints(); sw:SetFrameLevel((tonumber(D.main.f:GetFrameLevel()) or 1) + 6); sw:Hide()
  D.swap = sw
  sw.bg = sw:CreateTexture(nil, "ARTWORK"); sw.bg:SetColorTexture(0, 0, 0, 0.45); sw.bg:SetAllPoints()
  sw.arrow = sw:CreateTexture(nil, "OVERLAY"); sw.arrow:SetTexture("Interface\\Buttons\\UI-SpellbookIcon-NextPage-Up"); sw.arrow:SetVertexColor(1, 0.85, 0.25)
  sw.txt = sw:CreateFontString(nil, "OVERLAY", "GameFontNormal"); sw.txt:SetTextColor(1, 0.85, 0.25)
end
function D.PaintSwap(pick)
  local sw = D.swap; if not sw then return end
  local mode = NP.db.display.swapMark or "both"
  if not (pick and pick.switch) or mode == "off" then sw:Hide(); return end
  local sz = D.main.f:GetWidth() or 40
  local showA, showT = (mode == "icon" or mode == "both"), (mode == "text" or mode == "both")
  sw.arrow:ClearAllPoints(); sw.arrow:SetSize(sz * 0.5, sz * 0.5); sw.arrow:SetPoint("CENTER", sw, "CENTER", 0, showT and 4 or 0); sw.arrow:SetShown(showA)
  setFont(sw.txt, math.max(8, math.floor(sz * 0.24))); sw.txt:SetText("SWITCH"); sw.txt:ClearAllPoints(); sw.txt:SetPoint(showA and "BOTTOM" or "CENTER", sw, showA and "BOTTOM" or "CENTER", 0, showA and 2 or 0); sw.txt:SetShown(showT)
  sw:Show()
end
D.infoText = D.main.f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
D.holdText = D.main.f:CreateFontString(nil, "OVERLAY", "GameFontNormal"); D.holdText:SetPoint("TOP", D.main.f, "TOP", 0, -3); D.holdText:Hide()

-- dragging (unless locked)
root:EnableMouse(true); root:RegisterForDrag("LeftButton")
root:SetScript("OnDragStart", function(self) if not NP.db.display.locked then self:StartMoving() end end)
root:SetScript("OnDragStop", function(self)
  self:StopMovingOrSizing()
  local p, _, rp, x, y = self:GetPoint()
  NP.db.display.point = { p, "UIParent", rp, math.floor(x + 0.5), math.floor(y + 0.5) }
end)
root:SetScript("OnMouseUp", function(_, btn) if btn == "RightButton" and ns.NextPress then ns.NextPress.Open() end end)

-- ===== Layout =====
function D.ApplyLayout()
  local d = NP.db.display
  root:ClearAllPoints()
  local p = d.point or NP.Profiles.DEFAULTS.display.point
  root:SetPoint(p[1], UIParent, p[3], p[4], p[5])
  root:SetScale(d.scale or 1); root:SetAlpha(d.alpha or 1); D.lastAlpha = nil
  root:SetSize(d.iconSize, d.iconSize)
  root:EnableMouse(not d.locked)
  local sp = d.spacing or 6
  -- key text on every slot
  local function styleSlot(s, size, keySize)
    s.f:SetSize(size, size)
    setFont(s.key, keySize); setFont(s.label, d.labelFont)
    s.key:ClearAllPoints()
    local kp = d.keyPos or "BOTTOMRIGHT"
    local ox = kp:find("LEFT") and 2 or (kp:find("RIGHT") and -2 or 0)
    local oy = kp:find("TOP") and -2 or (kp:find("BOTTOM") and 2 or 0)
    s.key:SetPoint(kp, s.f, kp, ox, oy)
    s.border:SetShown(d.showBorder)
  end
  styleSlot(D.main, d.iconSize, d.keyFont)
  setFont(D.aoeText, math.max(9, d.labelFont))
  local prev = D.main.f
  for i, s in ipairs(D.queue) do
    local size = (i == 1) and d.nextSize or d.queueSize
    styleSlot(s, size, (i == 1) and d.nextKeyFont or math.max(8, d.nextKeyFont - 2))
    s.f:ClearAllPoints()
    local g = d.grow or "RIGHT"
    if g == "RIGHT" then s.f:SetPoint("LEFT", prev, "RIGHT", sp, 0)
    elseif g == "LEFT" then s.f:SetPoint("RIGHT", prev, "LEFT", -sp, 0)
    elseif g == "DOWN" then s.f:SetPoint("TOP", prev, "BOTTOM", 0, -sp - ((i == 1) and (d.showLabel and d.labelFont + 4 or 0) or 0))
    else s.f:SetPoint("BOTTOM", prev, "TOP", 0, sp + ((i == 1) and 12 or 0)) end
    prev = s.f
  end
  for di, s in ipairs({ D.defE, D.defH }) do
    styleSlot(s, d.defSize, d.defFont + 4)
    s.f:ClearAllPoints()
    local side = d.defSide or "LEFT"
    if side == "FREE" then   -- 4.6.82: put the defensive / heal icon anywhere, by offset from the main icon
      s.f:SetPoint("CENTER", D.main.f, "CENTER", (d.defX or 0) + ((di == 2) and (d.defSize + sp) or 0), d.defY or -80)
      side = nil
    end
    if side == nil then
    else
    -- original-logic badges use the left side (as in 1.4.1), so the health icon moves right of the next icon
    if D.legacyMode and side == "LEFT" then side = "RIGHT" end
    if side == "LEFT" then s.f:SetPoint("RIGHT", D.main.f, "LEFT", -sp - 2, 0)
    elseif side == "RIGHT" then s.f:SetPoint("LEFT", D.queue[1].f, "RIGHT", sp + 2, 0)
    elseif side == "TOP" then s.f:SetPoint("BOTTOM", D.main.f, "TOP", 0, sp + 14)
    else s.f:SetPoint("TOP", D.main.f, "BOTTOM", 0, -sp - d.labelFont - 8) end
    end
    setFont(s.label, d.defFont)
  end
  -- original-logic badges: left of the main icon, growing left (as in 1.4.1)
  for i, b in ipairs(D.badges) do
    styleSlot(b, d.badgeSize or d.defSize, (d.badgeFont or d.defFont) + 4); setFont(b.label, d.badgeFont or d.defFont)
    b.f:ClearAllPoints()
    if i == 1 then b.f:SetPoint("RIGHT", D.main.f, "LEFT", -sp - 6, 0) else b.f:SetPoint("RIGHT", D.badges[i - 1].f, "LEFT", -sp - 6, 0) end
  end
  setFont(D.infoText, d.infoFont or math.max(8, d.labelFont - 1)); D.infoText:ClearAllPoints()
  D.infoText:SetWidth(360); D.infoText:SetWordWrap(true); D.infoText:SetNonSpaceWrap(false)      -- 5.0.281: long Teach lines wrap instead of running off the screen
  D.infoText:SetPoint("TOP", D.main.label, "BOTTOM", 0, -2)
  do   -- 5.0.264: the spell name and the Why line can sit beside the main icon instead of under it
    local side = d.textSide
    local ml = D.main.label
    ml:ClearAllPoints()
    if side == "left" then
      ml:SetPoint("BOTTOMRIGHT", D.main.f, "LEFT", -8, 1); ml:SetJustifyH("RIGHT")
      D.infoText:ClearAllPoints(); D.infoText:SetPoint("TOPRIGHT", D.main.f, "LEFT", -8, -1); D.infoText:SetJustifyH("RIGHT")
    elseif side == "right" then
      local q = (d.showNext and D.queue and D.queue[(d.showQueue and d.queueCount or 0) + 1]) or D.main
      ml:SetPoint("BOTTOMLEFT", q.f, "RIGHT", 8, 1); ml:SetJustifyH("LEFT")
      D.infoText:ClearAllPoints(); D.infoText:SetPoint("TOPLEFT", q.f, "RIGHT", 8, -1); D.infoText:SetJustifyH("LEFT")
    else
      ml:SetPoint("TOP", D.main.f, "BOTTOM", 0, -4); ml:SetJustifyH("CENTER"); D.infoText:SetJustifyH("CENTER")
    end
  end
  setFont(D.holdText, d.holdFont or math.max(10, d.keyFont))
  D.ApplyColors()
  if NP.Heal then NP.Heal.ApplyLayout() end
end
function D.ApplyColors()
  D.main.key:SetTextColor(color("key")); D.main.label:SetTextColor(color("label"))
  for _, s in ipairs(D.queue) do s.key:SetTextColor(color("nextKey")); s.label:SetTextColor(color("label")) end
  for _, s in ipairs({ D.defE, D.defH }) do s.key:SetTextColor(color("key")); s.label:SetTextColor(color("defText")) end
  D.aoeText:SetTextColor(color("aoe"))
  for _, b in ipairs(D.badges) do b.key:SetTextColor(color("key")) end
end

-- ===== Painting =====
local function iconFor(pick)
  if not pick then return nil end
  if pick.item then return API.ItemIcon(pick.item) end
  return API.Icon(pick.id or pick.spell)
end
local function keyFor(pick)
  if not pick then return "" end
  if pick.item then return API.ItemKey(pick.item) end
  return API.Key(pick.spell)
end
-- red tint (like the action bars) when the spell is out of range of your target
local function rangeTint(s, oor, oom)
  local d = NP.db.display
  if oor and d.oorTint ~= false then s.icon:SetVertexColor(color("oor"))
  elseif oom and d.oomTint ~= false then s.icon:SetVertexColor(color("oom"))
  else s.icon:SetVertexColor(1, 1, 1) end
end
D.RangeTint = rangeTint
local function paint(s, pick, borderKey, showKey, showLabel)
  s.icon:SetTexture(iconFor(pick) or 134400)
  s.icon:SetDesaturated(false)
  if not pick.oom and not pick.item and pick.spell and API.NoPower then pick.oom = API.NoPower(pick.spell) or nil end   -- greyed out for lack of mana like the action bar button, whichever path chose it
  rangeTint(s, pick.oor, pick.oom)
  -- no target: darker icon at full opacity (no see-through), softer border
  s.icon:SetAlpha(1)
  if pick.noTarget and not pick.oor and not pick.oom then s.icon:SetVertexColor(0.5, 0.5, 0.5) end
  s.key:SetText(showKey and keyFor(pick) or "")
  if showLabel then
    local r = pick.rule
    local txt = (r and r.note) or pick.spell or (pick.item and API.ItemName(pick.item)) or ""
    if pick.src == "blizzard" then txt = pick.spell end
    if pick.oor and NP.db.display.oorText ~= false then txt = "|cffff5050Out of range|r  " .. (txt or "") end
    if pick.oom and NP.db.display.oomText ~= false then
      local w = API.PowerWord()
      local msg = (w == "mana" and "Out of mana") or (w == "rage" and (API.InCombat() and "Building rage" or "Start attacking"))
        or ("Not enough " .. w)
      txt = "|cff8899ff" .. msg .. "|r  " .. (txt or "")
    end
    if pick.switch then txt = "|cffffd060Switch target: " .. tostring(pick.switch) .. "|r" .. (pick.switchInfo and ("  |cffbbbbbb" .. pick.switchInfo .. "|r") or "") end
    if pick.noTarget then txt = "|cffaaaaaaNo target|r  " .. (txt or "") end
    if pick.waiting then txt = "|cffccccccKeep attacking|r" end
    s.label:SetText(txt); s.label:Show()
  else s.label:Hide() end
  -- 5.0.536: instant spells (no cast time) can be cast while moving: green border and a small bolt on the icon
  local inst = false
  if NP.db.display.moveMark ~= false and pick.spell and not pick.item and (borderKey == "border" or borderKey == "nextBorder") then
    local ct = API.CastTime and API.CastTime(pick.spell); inst = (ct == 0) and not (API.NeedsStand and API.NeedsStand(pick.spell))
  end
  if inst then s.border:SetColorTexture(0.35, 1, 0.3) else s.border:SetColorTexture(color(borderKey)) end
  s.border:SetAlpha(pick.noTarget and 0.45 or 1)
  if s.mv then s.mv:SetShown(inst); s.mvt:SetShown(inst) end
  if NP.db.display.showSwipe and pick.spell then API.SetSwipe(s.cd, pick.id or pick.spell) else pcall(s.cd.Clear, s.cd) end
  s.f:Show()
end
-- 4.6.223: the health helper asks for the same slot every tick (10 a second in a fight). When it is the same pick with the same border and the slot is already
-- showing, it is only repainted twice a second (the cooldown swipe and the key text can change) instead of every tick.
function D.ShowSlot(s, pick, borderKey)
  local now = GetTime()
  if s.shownSpell == pick.spell and s.shownItem == pick.item and s.shownBorder == borderKey and s.shownKey == NP.db.display.showKey
    and s.shownAt and now >= s.shownAt and now - s.shownAt < 0.5 and s.f:IsShown() then return end
  s.shownSpell, s.shownItem, s.shownBorder, s.shownKey, s.shownAt = pick.spell, pick.item, borderKey, NP.db.display.showKey, now
  paint(s, pick, borderKey, NP.db.display.showKey, true)
end
function D.NoteTarget()
  local ok, t = pcall(NP.Engine.TargetNotice)
  if ok and t then D.notice = { txt = t, t = GetTime() + 3 } else D.notice = nil end
end
function D.HideSlot(s) s.f:Hide(); s.shownAt = nil end

-- 5.0.261: the one-line reason under the icon: why this spell is first, and the order that follows
function D.Why(pick, picks)
  local r = pick.rule or {}
  local nm = pick.spell or (pick.item and API.ItemName(pick.item)) or "?"
  local why
  if pick.switch then why = "your DoT is on this target, another enemy needs it"
  elseif pick.waiting then why = "wand is cooling down, keep attacking"
  elseif pick.oom then why = "low on mana, cheapest option"
  elseif pick.oor then why = "out of range, press when close"
  elseif r.proc then why = (r.note or "a proc") .. " is up"
  elseif r.debuff then why = r.debuff .. " is missing or about to run out"
  elseif r.exec then why = "target is below " .. r.exec .. "% health"
  elseif r.aoe then why = "area spell for a group"
  elseif r.cd then why = "big cooldown is ready"
  elseif r.cpMin then why = "combo points are full"
  elseif r.manaBelow then why = "mana is low"
  elseif r.hpBelow then why = "health is low"
  elseif r.need then why = "builds on " .. r.need
  else why = "first ready spell in your list" end
  local order = {}
  for i = 2, math.min(#picks, 4) do local p = picks[i]; local n = p.spell or (p.item and API.ItemName(p.item)); if n then order[#order + 1] = n end end
  local t = nm .. ": " .. why
  if #order > 0 then t = t .. "  >  " .. table.concat(order, " > ") end
  return t
end
-- 5.0.279: Teach mode: the reason in plain words with the rule behind it, what was skipped above it and why, then the next presses
local function lesson(pick)
  local r = pick.rule or {}
  local nm = pick.spell or (pick.item and API.ItemName(pick.item)) or "?"
  local function mins(sec) sec = tonumber(sec); if not sec then return nil end if sec >= 120 then return math.floor(sec / 60) .. " min" end return math.floor(sec) .. " s" end
  if pick.switch then return "this target already has your damage-over-time spells, so the best press is on another enemy: tab to it and cast there" end
  if pick.waiting then return "the wand is on its own timer: keep auto-attacking, it costs no mana" end
  if pick.oom then return "you are low on mana: this is the cheapest damage you can still cast" end
  if pick.oor then return "you are out of range: it lights up red so you know what to press once you are close" end
  if r.proc then return (r.note or "a proc") .. " is up: it makes this cast cheaper or faster, so use it right away before it fades" end
  local onT = false
  if r.debuff and API.Aura then local okA, pa, pl = pcall(API.Aura, "target", r.debuff, not r.debuffAny); onT = okA and pa and true or false; if okA and pa == nil then onT = nil end; r.am5left = tonumber(pl) end
  if r.debuff and onT == nil then return r.debuff .. " is missing or about to end (the game hides auras in combat). Recast it one global cooldown before it ends: earlier wastes ticks, later leaves a gap" end
  if r.debuff and onT and (tonumber(r.dur) or 0) >= 12 then return r.debuff .. " is about to end. Recast a damage-over-time one global cooldown before it ends: earlier wastes ticks, later leaves a gap" end
  if r.debuff then return r.debuff .. " is not on the target: it adds damage or a weakness for " .. (mins(r.dur) or "a while") .. ", so it goes up first" end
  if r.buff then return r.buff .. " is not on you. It lasts " .. (mins(r.dur) or "a long time") .. ", so cast it before the fight and it costs no time during it" end
  if r.exec then return "target is below " .. r.exec .. "% health: this finisher is strongest when the target is nearly dead" end
  if r.aoe then return "several enemies are close: an area spell hits them all, so one cast beats single-target casts" end
  if r.cd then return "a big cooldown is ready: use it on a hard fight, it comes back later" end
  if r.cpMin then return "your combo points are full: spend them now, extra points are lost" end
  if r.manaBelow then return "mana is low: this turns something you have plenty of into mana so you keep casting" end
  if r.hpBelow then return "your health is low: heal or drain before it gets dangerous" end
  if r.need then return "it builds on " .. r.need .. ", which is already up" end
  if r.pet or (nm:find("^Summon") and not r.debuff) then return "no pet out: your pet does a large part of your damage and soaks hits" end
  return "nothing above it is due, so this is the best damage per global cooldown: no cooldown should pass without a cast"
end
function D.TeachRows(pick, picks)
  local nm = pick.spell or (pick.item and API.ItemName(pick.item)) or "?"
  local rows = { { type = "why", icon = pick.icon or (pick.spell and API.SpellIcon and API.SpellIcon(pick.spell)) or nil, text = (function() local l = lesson(pick); if l:sub(1, #nm) == nm then return "|cffffd100" .. nm .. "|r" .. l:sub(#nm + 1) end return "|cffffd100" .. nm .. "|r: " .. l end)() } }
  local ok, sk = pcall(NP.Engine.Skipped, pick, nil, 3)
  if ok and type(sk) == "table" and #sk > 0 then
    local t = {}
    for _, e in ipairs(sk) do t[#t + 1] = e.name .. " (" .. e.text .. ")" end
    rows[#rows + 1] = { type = "skip", text = "|cff9d9d9dSkipped: " .. table.concat(t, ", ") .. "|r" }
  end
  local order = {}
  for i = 2, math.min(#picks, 4) do local p = picks[i]; local n = p.spell or (p.item and API.ItemName(p.item)); if n then order[#order + 1] = n end end
  if #order > 0 then rows[#rows + 1] = { type = "next", text = "|cff9d9d9dThen: " .. table.concat(order, " > ") .. "|r" } end
  return rows
end
function D.Teach(pick, picks)
  local t = {}
  for _, r in ipairs(D.TeachRows(pick, picks)) do t[#t + 1] = r.text end
  return table.concat(t, "\n")
end
local tcache = { at = 0 }
function D.TeachCached(pick, picks)      -- the skipped-rules check runs at most twice a second
  local key = (pick.spell or "") .. "|" .. tostring(pick.rule)
  local t = GetTime()
  if tcache.key == key and t - tcache.at < 0.5 and tcache.txt then return tcache.txt end
  tcache.key, tcache.at, tcache.txt = key, t, D.Teach(pick, picks)
  return tcache.txt
end
-- 5.0.282: the lesson in its own dock card (Why detail: Card), so the icon keeps one short line
local ccache = { at = 0 }
function D.LessonCard(pick, picks)
  local Dk = ns.Dock
  if not Dk then return end
  if not pick then if ccache.shown then ccache.shown = nil; pcall(Dk.Hide, "nextpresslesson") end return end
  local t = GetTime()
  local key = (pick.spell or "") .. "|" .. tostring(pick.rule)
  if ccache.key == key and t - ccache.at < 0.5 then return end
  ccache.key, ccache.at, ccache.shown = key, t, true
  pcall(Dk.Show, "nextpresslesson", { title = "Why this press", icon = "Interface\\Icons\\INV_Misc_Book_09", w = 250, rows = D.TeachRows(pick, picks), fit = false,
    tip = "Why this spell is pressed now, what was skipped above it and why, and what comes next. Right-click to snooze.",
    lineTypes = { { key = "why", label = "Why" }, { key = "skip", label = "Skipped" }, { key = "next", label = "Then" } } })
end
-- picks: list from Engine.Decide; preview: show placeholders (options open)
function D.Render(picks, preview)
  local d = NP.db.display
  local main = picks[1]
  D.main.f:SetShown(main ~= nil or preview or d.hideEmpty == false)
  if main then
    paint(D.main, main, (main.rule and main.rule.cd) and "cdBorder" or "border", d.showKey, d.showLabel)
    D.PaintSwap(main)
    NP.Engine.state.shown, NP.Engine.state.shownAt = main.spell, GetTime()
    if D.notice and GetTime() < D.notice.t and d.showTargetNote ~= false and d.showLabel then D.infoText:SetTextColor(1, 1, 1); D.infoText:SetText(D.notice.txt); D.infoText:Show()
    elseif d.showWhy ~= false and d.showLabel then D.infoText:SetTextColor(0.75, 0.75, 0.75); local wm = NP.db.display.whyMode; if wm == "card" or wm == nil then D.infoText:SetText("") else D.infoText:SetText((wm == "teach") and D.TeachCached(main, picks) or D.Why(main, picks)); D.infoText:Show() end else D.infoText:SetText("") end
    D.LessonCard((NP.db.display.whyMode or "card") == "card" and d.showWhy ~= false and main or nil, picks)
  else
    D.LessonCard(nil)
    D.main.icon:SetTexture(preview and 134400 or nil); D.main.icon:SetDesaturated(true); rangeTint(D.main, false)
    D.main.key:SetText(""); D.main.label:SetText(preview and "NextPress" or ""); pcall(D.main.cd.Clear, D.main.cd)
    D.main.border:SetColorTexture(color("border")); D.main.border:SetAlpha(0.4)
    NP.Engine.state.shown = nil
    D.PaintSwap(nil)
  end
  local nq = 0
  if d.showNext then nq = 1 + ((d.showQueue and d.queueCount) or 0) end
  for i, s in ipairs(D.queue) do
    local pk = picks[i + 1]
    if i <= nq and pk then
      paint(s, pk, (pk.rule and pk.rule.cd) and "cdBorder" or "nextBorder", (i == 1) and d.showNextKey or d.showQueueKey, false)
      s.f:SetAlpha(i == 1 and 0.95 or 0.8)
    elseif i <= nq and preview then
      s.icon:SetTexture(134400); s.icon:SetDesaturated(true); s.key:SetText(""); s.label:Hide(); s.f:SetAlpha(0.5); s.f:Show()
    else s.f:Hide() end
  end
  D.aoeText:SetText(NP.char.aoe and "AoE" or "")
end

-- hides the original-logic extras (normal 2.x lists)
function D.HideLegacy()
  if D.legacyMode then D.legacyMode = false; D.ApplyLayout() end
  for _, b in ipairs(D.badges) do b.f:Hide() end
  D.infoText:SetText(""); D.holdText:Hide()
end

function D.SetShown(v) root:SetShown(v) end
-- opacity, with the "out of combat" opacity when not fighting (options preview always full)
function D.SetCombatAlpha(inCombat)
  local d = NP.db.display
  local a = d.alpha or 1
  if not inCombat and not NP.preview then a = a * (d.oocAlpha or 1) end
  if D.lastAlpha ~= a then D.lastAlpha = a; root:SetAlpha(a) end
end
ns.Mark("NextPress/Display")

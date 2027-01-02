-- Quest marks over friendly NPC plates (ported from the 4.6 NpcIcons quest marks, read from the real 4.6 code): a "!" (the NPC offers a quest) or a "?" (the NPC takes a quest you finished) with a soft highlight
-- behind it, in the colours, shape, size and movement you pick. The game gives addons no way to know which NPCs have a quest; the one thing that can is a quest addon that writes a "! [17] Quest name" line into the NPC's
-- tooltip. Mentor reads the NPC's tooltip (built off screen, no mouse needed), ONE NPC at a time, a few per second, and keeps the answer 90 seconds. With no quest addon nothing shows. Pulses and movement are engine
-- animations (no Lua per frame). Mentor only draws its own small frame on the plate; it never touches the plate. Not ported: covering or hiding the game's own "!" (the game draws it as a 3D effect on most versions).
local ns = AzerothMentor5NS
local Q = {}
ns.QuestMarks = Q
local S, A = ns.Settings, ns.Api
local function get(k) return S.Get("nameplates", k) end

Q.COLORS = {
  { "gold", "Gold", { 1, .85, .1 } }, { "yellow", "Yellow", { 1, 1, .3 } }, { "white", "White", { 1, 1, 1 } }, { "green", "Green", { .4, 1, .4 } },
  { "blue", "Blue", { .4, .7, 1 } }, { "red", "Red", { 1, .35, .35 } }, { "purple", "Purple", { .75, .5, 1 } }, { "orange", "Orange", { 1, .6, .15 } },
}
function Q.Color(key) for _, e in ipairs(Q.COLORS) do if e[1] == key then return e[3] end end return Q.COLORS[1][3] end
local function choices(list) local out = {}; for _, e in ipairs(list) do out[#out + 1] = { e[1], e[2] } end return out end

local marks, pool = {}, {}   -- plate -> mark frame
local function npcId(guid) if type(guid) ~= "string" or A.IsSecret(guid) then return nil end local k, _, _, _, _, id = strsplit("-", guid); if k ~= "Creature" then return nil end return tonumber(id) end

-- ---------- the tooltip scan ----------
local function plain(t) return (t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", "")) end
local scanTip
local function tipLines(unit)
  local out = {}
  if _G.C_TooltipInfo and _G.C_TooltipInfo.GetUnit then
    local d = A.Safe(_G.C_TooltipInfo.GetUnit, unit)
    if type(d) == "table" and type(d.lines) == "table" then
      for i = 1, math.min(#d.lines, 16) do local t = d.lines[i] and d.lines[i].leftText; if type(t) == "string" and not A.IsSecret(t) then out[#out + 1] = plain(t) end end
    end
    return out
  end
  if not scanTip then scanTip = CreateFrame("GameTooltip", "AzerothMentor5QuestScan", nil, "GameTooltipTemplate") end
  pcall(function()
    scanTip:SetOwner(UIParent, "ANCHOR_NONE"); scanTip:ClearLines(); scanTip:SetUnit(unit)
    for i = 1, math.min(scanTip:NumLines() or 0, 16) do
      local fs = _G["AzerothMentor5QuestScanTextLeft" .. i]; local t = fs and fs.GetText and fs:GetText()
      if type(t) == "string" and not A.IsSecret(t) then out[#out + 1] = plain(t) end
    end
    scanTip:Hide()
  end)
  return out
end
local tipQ, scanQ, scanOn = {}, {}, false
local function now() return _G.GetTime and _G.GetTime() or 0 end
local function scanStep()
  local job = table.remove(scanQ, 1)
  if not job then scanOn = false; return end
  local unit = job.unit
  if A.Safe(_G.UnitGUID, unit) == job.guid then
    local g = false
    if not A.Yes(_G.UnitIsPlayer, unit) and not A.Yes(_G.UnitCanAttack, "player", unit) then
      for _, t in ipairs(tipLines(unit)) do
        local m = t:match("^%s*([!?])")
        if m == "?" then g = "?"; break elseif m == "!" then g = "!" end
      end
    end
    tipQ[job.id] = { g = g, t = now() }
    if g or job.had then local p = _G.C_NamePlate and A.Safe(_G.C_NamePlate.GetNamePlateForUnit, unit); if p and ns.NpcIcons then pcall(ns.NpcIcons.Apply, unit) end end
  end
  if #scanQ > 0 then ns.Sched.After(.2, scanStep) else scanOn = false end
end
local function glyphOf(unit, id)
  local e = tipQ[id]
  if e and now() - e.t < 90 then return e.g end
  if e and e.q then return e.g end
  local guid = A.Safe(_G.UnitGUID, unit)
  if guid and not A.IsSecret(guid) and #scanQ < 40 then
    tipQ[id] = e or { g = false, t = -1000 }; tipQ[id].q = true
    scanQ[#scanQ + 1] = { unit = unit, guid = guid, id = id, had = e and e.g or false }
    if not scanOn then scanOn = true; ns.Sched.After(.2, scanStep) end
  end
  return e and e.g or false
end

-- ---------- drawing ----------
local function pulse(r, on, speed)
  if not r.CreateAnimationGroup then return end
  if not r.pag then
    local ag = r:CreateAnimationGroup(); ag:SetLooping("BOUNCE")
    local a = ag:CreateAnimation("Alpha"); a:SetFromAlpha(1); a:SetToAlpha(.25); a:SetSmoothing("IN_OUT")
    r.pag, r.pagA = ag, a
  end
  if on then r.pagA:SetDuration(math.max(.2, (tonumber(speed) or 1.4) / 2)); r.pag:Play() else r.pag:Stop() end
end
function Q.Glow(m, px, on, doPulse, ring, alpha, o)
  o = o or {}
  local col, shape, speed, size = o.color or { 1, .8, .1 }, o.shape or "ring", o.speed or 1.4, px * (ring or 2.6)
  alpha = alpha or 1
  if not m.ring then
    m.ring = m:CreateTexture(nil, "BACKGROUND"); m.ring:SetTexture("Interface/Buttons/UI-ActionButton-Border"); m.ring:SetBlendMode("ADD"); m.ring:SetPoint("CENTER")
    m.fill = m:CreateTexture(nil, "BACKGROUND"); m.fill:SetPoint("CENTER")
    m.sq = {}; for k = 1, 4 do m.sq[k] = m:CreateTexture(nil, "BACKGROUND") end
  end
  local regions = { m.ring, m.fill, m.sq[1], m.sq[2], m.sq[3], m.sq[4] }
  for _, r in ipairs(regions) do pulse(r, false); r:Hide(); r:SetAlpha(alpha) end
  if not on then return end
  local shown = {}
  if shape == "ring" then
    m.ring:SetVertexColor(col[1], col[2], col[3]); m.ring:SetSize(size, size); m.ring:Show(); shown[1] = m.ring
  elseif shape == "filled" or shape == "diamond" then
    local d = size * (shape == "diamond" and .62 or .8)
    m.fill:SetColorTexture(col[1], col[2], col[3], .4); m.fill:SetSize(d, d); m.fill:SetRotation(shape == "diamond" and math.rad(45) or 0); m.fill:Show(); shown[1] = m.fill
  else
    local d, t = size * .8, math.max(2, math.floor(px / 9))
    for k, e in ipairs(m.sq) do
      e:ClearAllPoints(); e:SetColorTexture(col[1], col[2], col[3], .95)
      if k == 1 then e:SetPoint("TOP", m, "CENTER", 0, d / 2); e:SetSize(d, t)
      elseif k == 2 then e:SetPoint("BOTTOM", m, "CENTER", 0, -d / 2); e:SetSize(d, t)
      elseif k == 3 then e:SetPoint("LEFT", m, "CENTER", -d / 2, 0); e:SetSize(t, d)
      else e:SetPoint("RIGHT", m, "CENTER", d / 2, 0); e:SetSize(t, d) end
      e:Show(); shown[#shown + 1] = e
    end
  end
  if doPulse then for _, r in ipairs(shown) do pulse(r, true, speed) end end
end
function Q.Anim(m, kind, speed)
  speed = math.max(.2, tonumber(speed) or 1.4)
  for _, k in ipairs({ "agB", "agG", "agF" }) do if m[k] then m[k]:Stop() end end
  m.t:SetAlpha(m.baseA or 1)
  if kind == "bounce" then
    if not m.agB then m.agB = m:CreateAnimationGroup(); m.agB:SetLooping("BOUNCE"); m.agBa = m.agB:CreateAnimation("Translation"); m.agBa:SetOffset(0, 7); m.agBa:SetSmoothing("IN_OUT") end
    m.agBa:SetDuration(speed / 2); m.agB:Play()
  elseif kind == "grow" then
    if not m.agG then
      m.agG = m:CreateAnimationGroup(); m.agG:SetLooping("BOUNCE"); m.agGa = m.agG:CreateAnimation("Scale"); m.agGa:SetSmoothing("IN_OUT")
      if m.agGa.SetScaleTo then m.agGa:SetScaleFrom(1, 1); m.agGa:SetScaleTo(1.3, 1.3) elseif m.agGa.SetScale then m.agGa:SetScale(1.3, 1.3) end
    end
    m.agGa:SetDuration(speed / 2); m.agG:Play()
  elseif kind == "flash" then
    if not m.agF then m.agF = m.t:CreateAnimationGroup(); m.agF:SetLooping("BOUNCE"); m.agFa = m.agF:CreateAnimation("Alpha"); m.agFa:SetFromAlpha(1); m.agFa:SetToAlpha(.15) end
    m.agFa:SetDuration(speed / 2); m.agF:Play()
  end
end
function Q.Clear(plate)
  local old = marks[plate]; if not old then return end
  for _, k in ipairs({ "agB", "agG", "agF" }) do if old[k] then old[k]:Stop() end end
  old:Hide(); old:ClearAllPoints(); old:SetParent(UIParent); marks[plate] = nil; pool[#pool + 1] = old
end
local function style(m, glyph, plate, rows)
  local sc = tonumber(get("q_size")) or 1
  local px = math.floor(22 * sc + .5)
  local gcol = Q.Color(glyph == "!" and get("q_colA") or get("q_colT"))
  local ol = get("q_outline")
  local flags = (ol == "NONE" and "") or (ol == "OUTLINE" and "OUTLINE") or "THICKOUTLINE"
  m.t:SetFont("Fonts\\FRIZQT__.TTF", px, flags); m.t:SetTextColor(gcol[1], gcol[2], gcol[3]); m.t:SetText(glyph)
  m.baseA = math.max(.2, math.min(1, tonumber(get("q_alpha")) or 1)); m.t:SetAlpha(m.baseA)
  local ox, oy = tonumber(get("q_x")) or 0, tonumber(get("q_y")) or 0
  m:ClearAllPoints()
  local uf = plate.unitFrame; local nm = ns.PlateStyle and ns.PlateStyle.NameOf(plate) or type(uf) == "table" and uf.unitName or nil
  if get("q_cover") == true then m:SetPoint("BOTTOM", plate, "TOP", ox, (tonumber(get("q_coverY")) or 10) + oy)   -- over the spot where the game draws its own mark
  elseif nm and nm.GetTop then m:SetPoint("BOTTOM", nm, "TOP", ox, 2 + rows + oy) else m:SetPoint("BOTTOM", plate, "TOP", ox, 2 + rows + oy) end
  local rcol = (get("q_follow") == true and gcol) or nil
  Q.Glow(m, px, get("q_glow") ~= false, get("q_pulse") ~= false, tonumber(get("q_ring")), tonumber(get("q_glowA")), { shape = get("q_shape"), color = rcol, speed = tonumber(get("q_speed")) })
  Q.Anim(m, get("q_anim") or "none", tonumber(get("q_speed")))
end
function Q.Stage(plate, glyph, rows)      -- the settings preview, on a stand-in plate
  local m = plate.am5qm; if not m then m = CreateFrame("Frame", nil, plate); m:SetSize(10, 10); m.t = m:CreateFontString(nil, "OVERLAY"); m.t:SetPoint("CENTER"); plate.am5qm = m end
  if get("q_on") == false or (glyph == "!" and get("q_showA") == false) or (glyph == "?" and get("q_showT") == false) then m:Hide(); return end
  m:SetFrameLevel(math.max(1, (tonumber(plate:GetFrameLevel()) or 2) + 1)); style(m, glyph, plate, tonumber(rows) or 0); m:Show()
end
-- called by NPC icons for every friendly NPC plate it paints; rows = height of the icon row (so the mark sits above it)
function Q.Mark(unit, plate, rows)
  Q.Clear(plate)
  if get("q_on") == false or get("on") == false or not ns.Modules.IsOn("nameplates") then return end
  if ns.NpcIcons and ns.NpcIcons.Older and ns.NpcIcons.Older() then return end
  if A.Yes(_G.UnitIsPlayer, unit) or A.Yes(_G.UnitCanAttack, "player", unit) then return end
  if get("q_scan") == false then return end
  local id = npcId(A.Safe(_G.UnitGUID, unit)); if not id then return end
  local glyph = glyphOf(unit, id); if not glyph then return end
  if (glyph == "!" and get("q_showA") == false) or (glyph == "?" and get("q_showT") == false) then return end
  local m = table.remove(pool)
  if not m then m = CreateFrame("Frame", nil, UIParent); m:SetSize(10, 10); m.t = m:CreateFontString(nil, "OVERLAY"); m.t:SetPoint("CENTER") end
  m:SetParent(plate)
  local okS, strata = pcall(plate.GetFrameStrata, plate); m:SetFrameStrata(okS and strata or "MEDIUM")
  local okL, lvl = pcall(plate.GetFrameLevel, plate); m:SetFrameLevel(math.max(0, (okL and tonumber(lvl) or 2) - 1))   -- behind the plate: the name and bars draw over the mark
  style(m, glyph, plate, tonumber(rows) or 0)
  m:Show(); marks[plate] = m
end
function Q.Count() local n = 0; for _ in pairs(marks) do n = n + 1 end return n end
function Q.Status()
  local n, withQ = 0, 0
  for _, e in pairs(tipQ) do n = n + 1; if e.g then withQ = withQ + 1 end end
  return ("quest marks: %s, marks on plates now %d, NPCs scanned %d (%d with a quest), waiting %d. Needs a quest addon that writes a ! or ? line into the NPC tooltip (Questie, Polestar ...)."):format(get("q_on") == false and "off" or "on", Q.Count(), n, withQ, #scanQ)
end
function Q.Sample(p, x, y)   -- the live preview: both marks the way your settings draw them
  for i, g in ipairs({ "!", "?" }) do
    local c = Q.Color(g == "!" and get("q_colA") or get("q_colT"))
    p:Text(x + (i - 1) * 22, y, g, c[1], c[2], c[3], 20)
    if p.Hover then p:Hover(x + (i - 1) * 22, y, 20, 22, { { g == "!" and "Offers a quest" or "Takes a finished quest", c[1], c[2], c[3] }, { "Azeroth Mentor quest mark.", .7, .7, .7 } }) end
  end
end

S.Define("nameplates", {
  { key = "q_on", default = true, kind = "check", label = "Quest marks", tip = "Quest marks over NPCs. A ! over an NPC who offers a quest and a ? over one who takes a quest you finished, with a highlight behind it. The game does not tell addons this: Mentor reads it from the NPC's tooltip, so you need a quest addon (Questie, Polestar ...) that writes the ! or ? line there. Nothing shows without one.", tab = "Quest marks", preview = true },
  { key = "q_scan", default = true, kind = "check", label = "Spot early", tip = "Spot quests before I talk to the NPC. Mentor builds each NPC's tooltip off screen, one at a time, a few per second, to read the quest line. Off: no marks (there is nothing else to read).", tab = "Quest marks" },
  { key = "q_showA", default = true, kind = "check", label = "Offers !", tip = "Show the ! (offers a quest). Off hides the ! only.", tab = "Quest marks", preview = true },
  { key = "q_showT", default = true, kind = "check", label = "Turn-ins ?", tip = "Show the ? (takes a finished quest). Off hides the ? only.", tab = "Quest marks", preview = true },
  { key = "q_glow", default = true, kind = "check", label = "Highlight", tip = "Highlight behind the mark. A soft ring, square or diamond behind the ! or ? so the NPC stands out.", tab = "Quest marks", preview = true },
  { key = "q_pulse", default = true, kind = "check", label = "Pulse the highlight", tip = "The highlight fades gently. The game does this itself, so it costs nothing per frame.", tab = "Quest marks", preview = true },
  { key = "q_follow", default = false, kind = "check", label = "Match colour", tip = "Highlight takes the colour of the mark. Off: the highlight is gold.", tab = "Quest marks", preview = true },
  { key = "q_colA", default = "gold", kind = "choice", label = "Colour of the !", tip = "The colour of the ! mark.", choices = choices(Q.COLORS), tab = "Quest marks", preview = true },
  { key = "q_colT", default = "gold", kind = "choice", label = "Colour of the ?", tip = "The colour of the ? mark.", choices = choices(Q.COLORS), tab = "Quest marks", preview = true },
  { key = "q_shape", default = "ring", kind = "choice", label = "Highlight shape", tip = "The shape behind the mark.", choices = { { "ring", "Soft ring" }, { "square", "Square outline" }, { "filled", "Filled square" }, { "diamond", "Diamond" } }, tab = "Quest marks", preview = true },
  { key = "q_outline", default = "THICK", kind = "choice", label = "Mark outline", tip = "How heavy the black edge of the ! or ? is.", choices = { { "THICK", "Thick" }, { "OUTLINE", "Thin" }, { "NONE", "None" } }, tab = "Quest marks", preview = true },
  { key = "q_anim", default = "none", kind = "choice", label = "Movement", tip = "The mark itself can move: bounce, grow and shrink, or flash.", choices = { { "none", "Still" }, { "bounce", "Bounce" }, { "grow", "Grow and shrink" }, { "flash", "Flash" } }, tab = "Quest marks", preview = true },
  { key = "q_speed", default = 1.4, kind = "slider", min = .4, max = 4, step = .1, label = "Speed", tip = "Speed (seconds per cycle). How long one pulse or movement takes.", tab = "Quest marks", preview = true },
  { key = "q_size", default = 1, kind = "slider", min = 1, max = 6, step = .1, label = "Mark size", tip = "1 is normal.", tab = "Quest marks", preview = true },
  { key = "q_ring", default = 2.6, kind = "slider", min = 1.4, max = 6, step = .1, label = "Highlight size", tip = "How big the highlight is next to the mark.", tab = "Quest marks", preview = true },
  { key = "q_glowA", default = 1, kind = "slider", min = .3, max = 1, step = .05, label = "Highlight strength", tip = "1 is solid, lower is fainter.", tab = "Quest marks", preview = true },
  { key = "q_alpha", default = 1, kind = "slider", min = .2, max = 1, step = .05, label = "Mark opacity", tip = "1 is solid.", tab = "Quest marks", preview = true },
  { key = "q_cover", default = false, kind = "check", label = "Cover !", tip = "Cover the game's own ! with Mentor's. The game draws its quest mark as a 3D effect above the NPC's head that addons cannot hide. This puts Mentor's mark at that spot so it covers it. Not exact for every NPC height: use the height setting to line it up.", tab = "Quest marks", preview = true },
  { key = "q_coverY", default = 10, kind = "slider", min = -20, max = 60, step = 2, label = "Cover height", tip = "How high above the plate Mentor's mark sits when it covers the game's mark.", tab = "Quest marks", preview = true },
  { key = "q_x", default = 0, kind = "slider", min = -60, max = 60, step = 1, label = "Sideways", tip = "Move the mark sideways. Nudge left or right.", tab = "Quest marks", preview = true },
  { key = "q_y", default = 0, kind = "slider", min = -40, max = 60, step = 1, label = "Up / down", tip = "Move the mark up or down. Nudge up or down.", tab = "Quest marks", preview = true },
})
ns.Mark("World/QuestMarks")

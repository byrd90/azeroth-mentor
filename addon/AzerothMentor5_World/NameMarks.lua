-- Name marks (ported from the 4.6 NameMarks): makes people you care about stand out over their nameplates (party, friends, Battle.net friends, guild).
-- Mentor draws its own small frame above each nameplate. It never changes, hides or restyles the nameplate itself,
-- so it works next to Plater, Platynator, Blizzard plates and anything else. Off until you turn it on; nothing is listening while it is off.
local ns = AzerothMentor5NS
local S, A = ns.Settings, ns.Api
local M = {}
ns.NameMarks = M

local CATS = {
  { key = "party",   label = "Party and raid",   word = "PARTY",  color = { .35, 1, .45 } },
  { key = "friends", label = "Friends",          word = "FRIEND", color = { 1, .82, 0 } },
  { key = "bnet",    label = "Battle.net friends", word = "FRIEND", color = { .45, .75, 1 } },
  { key = "guild",   label = "Guild",            word = "GUILD",  color = { .4, 1, .85 } },
}
M.CATS = CATS
local FONT = "Fonts\\FRIZQT__.TTF"

local DEF = {
  on = false, party = true, friends = true, bnet = true, guild = false,
  showName = true, showTag = false, size = 18, font = nil, outline = "OUTLINE", upper = false, classColorName = false,
  box = "none", boxAlpha = .6, pad = 4, border = "none", borderMode = "cat",
  shape = "line", pulse = "none", pulseSpeed = 1.4, pulseFor = 0, flank = "none",
  bar = true, barH = 4, barPos = "below", barWidth = "plate",
  icon = "none", iconSize = 18, iconSide = "left",
  layout = "row", pos = "above", align = "center", x = 0, y = 6, hideOwn = true,
  maxWidth = 0, overflow = "cut", firstName = false, prefix = "", suffix = "",
}
-- the settings live in Mentor's Nameplates settings (keys m_<name>); anything not offered there keeps the default above. Rebuilt only when a setting changes.
local cache
local function cfg()
  if cache then return cache end
  local c = {}
  for k, v in pairs(DEF) do local x = S.Get("nameplates", "m_" .. k); if x == nil then x = v end c[k] = x end
  local db = AzerothMentor5DB.m; local extra = db and db.nameMarks
  if type(extra) == "table" then for k, v in pairs(extra) do if c[k] == nil or type(v) == "table" then c[k] = v end end end   -- nick, col, cat (kept for the Nicknames and Per group parts)
  local own = type(c.col) == "table" and c.col or {}
  c.col = {}; for k, v in pairs(own) do c.col[k] = v end
  for _, cat in ipairs(CATS) do   -- the colours you pick in the Nameplates settings (they start as the game's own party, friend and guild colours)
    local x = S.Get("nameplates", "m_col_" .. cat.key)
    if c.col[cat.key] == nil and type(x) == "table" and tonumber(x[1]) then c.col[cat.key] = x end
  end
  cache = c
  return c
end
function M.Rebuild() cache = nil end
M.Config = cfg
M.DEFAULTS = DEF
local function secret(v) return A.IsSecret(v) end
-- which category (if any) a unit belongs to. Returns the category row, or nil.
function M.Classify(unit)
  local c = cfg()
  if type(unit) ~= "string" then return nil end
  if A.Yes(UnitIsUnit, unit, "player") then return nil end
  if not A.Yes(UnitIsPlayer, unit) then return nil end
  if c.party and (A.Yes(UnitInParty, unit) or A.Yes(UnitInRaid, unit)) then return CATS[1] end
  local guid = A.Safe(UnitGUID, unit)
  if type(guid) == "string" then
    if c.friends and _G.C_FriendList and C_FriendList.IsFriend and A.Yes(C_FriendList.IsFriend, guid) then return CATS[2] end
    if c.bnet then
      local info
      if _G.C_BattleNet and C_BattleNet.GetAccountInfoByGUID then info = A.Safe(C_BattleNet.GetAccountInfoByGUID, guid) end
      if type(info) == "table" then return CATS[3] end
      if info == nil and _G.BNGetGameAccountInfoByGUID and A.Safe(BNGetGameAccountInfoByGUID, guid) then return CATS[3] end
    end
    if c.guild and (A.Yes(UnitIsInMyGuild, unit) or (_G.IsGuildMember and A.Yes(IsGuildMember, guid))) then return CATS[4] end
  end
  return nil
end

local pool, byPlate = {}, {}
-- every mark frame ever made (shared through ns, so a second copy of this file would still be seen): a mark that is neither on a plate nor in the pool is a leftover and is hidden by sweep()
ns.nmAll = ns.nmAll or {}
ns.nmCopies = (ns.nmCopies or 0) + 1
local function newMark()
  local f = CreateFrame("Frame", nil, UIParent)
  ns.nmAll[#ns.nmAll + 1] = f
  f:SetFrameStrata("BACKGROUND"); f:SetFrameLevel(8); f:SetSize(10, 10)      -- 5.0.623: was HIGH, so the names were drawn over open windows (bags). Nameplates sit under every window; so do these now.
  f.bg = f:CreateTexture(nil, "BACKGROUND")
  f.edge = {}
  for i = 1, 4 do f.edge[i] = f:CreateTexture(nil, "BORDER") end
  f.edge2, f.corner = {}, {}
  for i = 1, 4 do f.edge2[i] = f:CreateTexture(nil, "BORDER") end
  for i = 1, 8 do f.corner[i] = f:CreateTexture(nil, "BORDER") end
  f.glow = f:CreateTexture(nil, "BACKGROUND"); f.glow:SetTexture("Interface\\Buttons\\UI-ActionButton-Border"); f.glow:SetBlendMode("ADD")
  f.bar = f:CreateTexture(nil, "ARTWORK")
  f.icon = f:CreateTexture(nil, "OVERLAY")
  f.txt = f:CreateFontString(nil, "OVERLAY")
  f.tag = f:CreateFontString(nil, "OVERLAY")
  return f
end

M.PRESETS = {
  { key = "green", label = "Green", c = { .35, 1, .45 } }, { key = "gold", label = "Gold", c = { 1, .82, 0 } },
  { key = "blue", label = "Blue", c = { .45, .75, 1 } }, { key = "teal", label = "Teal", c = { .4, 1, .85 } },
  { key = "red", label = "Red", c = { 1, .3, .3 } }, { key = "orange", label = "Orange", c = { 1, .55, .1 } },
  { key = "purple", label = "Purple", c = { .75, .45, 1 } }, { key = "pink", label = "Pink", c = { 1, .5, .8 } },
  { key = "white", label = "White", c = { 1, 1, 1 } },
}
function M.CatColor(cat)
  local col = cfg().col[cat.key]
  if type(col) == "table" and tonumber(col[1]) then return col end
  return cat.color
end
M.ICONS = {
  { key = "none", label = "No icon" }, { key = "class", label = "Class icon" }, { key = "star", label = "Star" }, { key = "circle", label = "Circle" },
  { key = "diamond", label = "Diamond" }, { key = "triangle", label = "Triangle" }, { key = "moon", label = "Moon" }, { key = "square", label = "Square" },
  { key = "cross", label = "Cross" }, { key = "skull", label = "Skull" },
}
local MARKER = { star = 1, circle = 2, diamond = 3, triangle = 4, moon = 5, square = 6, cross = 7, skull = 8 }
local function setIcon(tex, kind, unit)
  if kind == "class" then
    local token = unit and select(2, A.Safe(UnitClass, unit))
    local tc = type(token) == "string" and _G.CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[token]
    if type(tc) == "table" then
      tex:SetTexture("Interface\\TargetingFrame\\UI-CLASSES-CIRCLES"); tex:SetTexCoord(tc[1], tc[2], tc[3], tc[4]); return true
    end
    return false
  end
  local i = MARKER[kind]
  if not i then return false end
  local col, row = (i - 1) % 4, math.floor((i - 1) / 4)
  tex:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcons")
  tex:SetTexCoord(col * .25, col * .25 + .25, row * .25, row * .25 + .25)
  return true
end
local function textWidth(fs, fallback)
  local ok, w = pcall(fs.GetStringWidth, fs)
  if ok and type(w) == "number" and not secret(w) and w > 0 then return w end
  return fallback
end
local function applyFont(fs, size, c)
  local flags = (c.outline == "THICK" and "THICKOUTLINE") or (c.outline == "OUTLINE" and "OUTLINE") or ""
  local ok = pcall(fs.SetFont, fs, (type(c.font) == "string" and c.font) or FONT, size, flags)
  if not ok then pcall(fs.SetFont, fs, FONT, size, flags) end
end

-- The nameplate's own name text, when we can find it (Plater, Blizzard and similar keep it on unitFrame / UnitFrame).
local function isFS(o)
  if type(o) ~= "table" and type(o) ~= "userdata" then return false end
  local ok, t = pcall(function() return o:GetObjectType() end)
  return ok and t == "FontString"
end
local function ownName(plate)
  local mine = ns.PlateStyle and ns.PlateStyle.NameOf(plate); if mine then return mine end      -- 5.0.844: Mentor's own plate
  local ok, fs = pcall(function()
    for _, k in ipairs({ "unitFrame", "UnitFrame" }) do
      local uf = plate[k]
      if type(uf) == "table" or type(uf) == "userdata" then
        for _, n in ipairs({ "unitName", "name", "nameText", "Name" }) do local o = uf[n]; if isFS(o) then return o end end
        local hb = uf.healthBar
        if type(hb) == "table" or type(hb) == "userdata" then for _, n in ipairs({ "unitName", "name" }) do local o = hb[n]; if isFS(o) then return o end end end
      end
    end
  end)
  if ok and fs then return fs end
  -- 4.6.17: Ellesmere's friendly plates are a child frame of the game's plate with the name on `.name`
  -- (also covers other addons that parent their own frame to the plate the same way)
  local ok2, fs2 = pcall(function()
    for _, ch in ipairs({ plate:GetChildren() }) do
      local o = ch.name
      if isFS(o) and (ch.unit ~= nil or ch.nameplate ~= nil) then return o end
    end
  end)
  if ok2 and fs2 then return fs2 end
  return nil
end
local hidden = setmetatable({}, { __mode = "k" })   -- name texts we are keeping invisible
local hooked = setmetatable({}, { __mode = "k" })   -- name texts that already carry our SetAlpha hook (hook once, never again)
local function unhide(f)
  local set = f.hiddenSet
  if set then
    for fs, a in pairs(set) do hidden[fs] = nil; pcall(fs.SetAlpha, fs, a) end
    f.hiddenSet = nil
  end
end
local function hide(f, fs)
  f.hiddenSet = f.hiddenSet or {}
  if f.hiddenSet[fs] then return end
  local okA, a = pcall(fs.GetAlpha, fs)
  f.hiddenSet[fs] = (okA and type(a) == "number" and not secret(a) and a > 0) and a or 1
  hidden[fs] = true
  if not hooked[fs] then
    hooked[fs] = true
    pcall(function()
      if _G.hooksecurefunc then
        local busy = false
        -- 4.6.5: any later alpha change (also a hidden "secret" value the game passes while you heal or are healed) puts the real name back to invisible
        local function again(self) if hidden[self] and not busy then busy = true; pcall(self.SetAlpha, self, 0); busy = false end end
        hooksecurefunc(fs, "SetAlpha", again)
        if fs.SetAlphaFromBoolean then hooksecurefunc(fs, "SetAlphaFromBoolean", again) end
        if fs.Show then hooksecurefunc(fs, "Show", again) end
      end
    end)
  end
  pcall(fs.SetAlpha, fs, 0)
  -- 4.6.107: some addons (Plater) put the name's alpha back by a route our hooks do not see, so it flickered back for a moment; while any name is
  -- hidden, a 5-per-second check keeps it at 0. It cancels itself when nothing is hidden.
  if not M.hideTick then
    M.hideTick = true
    ns.Sched.Every("marks-hide", 0.2, function()
      local any = false
      for h in pairs(hidden) do any = true; pcall(h.SetAlpha, h, 0) end
      if not any then M.hideTick = nil; ns.Sched.Stop("marks-hide") end
    end)
  end
end
-- 4.6.19: every text on the plate that shows this person's name (Plater, Ellesmere, the game's own: whichever draws it), looked for under the plate
local function nameTexts(plate, name, first)
  local out, seen = {}, {}
  if first then out[1] = first; seen[first] = true end
  local key = type(name) == "string" and not secret(name) and name ~= "" and (name:match("^[^-]+") or name) or nil
  if not key then return out end
  local function visit(fr, depth)
    local okR, regions = false, nil
    if type(fr.GetRegions) == "function" then okR, regions = pcall(function() return { fr:GetRegions() } end) end
    if okR then
      for _, r in ipairs(regions) do
        if not seen[r] and isFS(r) then
          local okT, t = pcall(r.GetText, r)
          if okT and type(t) == "string" and not secret(t) and t:find(key, 1, true) then seen[r] = true; out[#out + 1] = r
          elseif okT and (secret(t) or t == nil) then
            -- 4.6.25: a text whose content the game keeps hidden from addons (a name drawn from a protected value) and that is showing: it is the name
            local okS, sh = pcall(r.IsShown, r); local okA, al = pcall(r.GetAlpha, r)
            if okS and not secret(sh) and sh == true and okA and type(al) == "number" and not secret(al) and al > 0 then seen[r] = true; out[#out + 1] = r end
          end
        end
      end
    end
    if depth < 3 and type(fr.GetChildren) == "function" then
      local okC, kids = pcall(function() return { fr:GetChildren() } end)
      if okC then for _, ch in ipairs(kids) do visit(ch, depth + 1) end end
    end
  end
  -- other addons parent their own plate frame to UIParent, not to the plate (Plater: NamePlate1PlaterUnitFrame), so look there too
  local roots = {}
  pcall(function()
    local pn = plate:GetName()
    local pf = (type(plate.unitFrame) == "table" or type(plate.unitFrame) == "userdata") and plate.unitFrame or (pn and _G[pn .. "PlaterUnitFrame"])
    if pf then roots[#roots + 1] = pf end
    if pn and _G[pn .. "PlaterUnitFrame"] and _G[pn .. "PlaterUnitFrame"] ~= pf then roots[#roots + 1] = _G[pn .. "PlaterUnitFrame"] end
    local pu = plate.unitFramePlater   -- Plater keeps a second frame of its own on the plate
    if (type(pu) == "table" or type(pu) == "userdata") and pu ~= pf then roots[#roots + 1] = pu end
  end)
  for _, r in ipairs(roots) do pcall(visit, r, 1) end
  pcall(visit, plate, 0)
  -- 4.6.95: Plater keeps its name text in known fields; take them directly in case the walk above missed them
  for _, r in ipairs(roots) do
    pcall(function()
      local c1 = { r.unitName, type(r.healthBar) == "table" and r.healthBar.unitName or nil, r.ActorNameSpecial, r.ActorTitleSpecial, type(r.healthBar) == "table" and r.healthBar.ActorNameSpecial or nil }
      for k = 1, 5 do
        local o = c1[k]
        if o and not seen[o] and isFS(o) then seen[o] = true; out[#out + 1] = o end
      end
    end)
  end
  return out
end

-- 4.6.103: the name text that is still showing on a plate. Plate texts are "restricted" (GetTop fails), so nothing is measured: the first readable name
-- that is shown and not faded out is anchored to directly.
local function visibleName(plate, name, hideSet)
  local pick
  for _, fs in ipairs(nameTexts(plate, name, nil)) do
    local okA, a = pcall(fs.GetAlpha, fs)
    local okS, sh = pcall(fs.IsShown, fs)
    if okA and okS and not secret(sh) and sh == true and type(a) == "number" and not secret(a) and a > 0.1 then
      local okT, t = pcall(fs.GetText, fs)
      if okT and type(t) == "string" and not secret(t) then return fs end   -- a readable name: the one drawn
      pick = pick or fs
    end
  end
  return pick
end

-- frame shapes drawn around a mark, and how they pulse. Pulses are engine animations (nothing runs per frame in Lua).
M.SHAPES = { { key = "line", label = "Square" }, { key = "double", label = "Double square" }, { key = "corners", label = "Corners" }, { key = "brackets", label = "Brackets [ ]" }, { key = "glow", label = "Soft glow" } }
M.PULSES = { { key = "none", label = "No pulse" }, { key = "frame", label = "Pulse the frame" }, { key = "all", label = "Pulse the whole mark" } }
M.FLANKS = { { key = "none", label = "None", l = "", r = "" }, { key = "sq", label = "[ name ]", l = "[ ", r = " ]" }, { key = "rd", label = "( name )", l = "( ", r = " )" },
  { key = "ang", label = "< name >", l = "< ", r = " >" }, { key = "gu", label = "\194\171 name \194\187", l = "\194\171 ", r = " \194\187" }, { key = "dash", label = "- name -", l = "- ", r = " -" },
  { key = "star", label = "* name *", l = "* ", r = " *" }, { key = "arrow", label = ">> name <<", l = ">> ", r = " <<" } }
local function pulseRegion(r, on, speed)
  if not r.CreateAnimationGroup then return end
  if not r.pag then
    local ag = r:CreateAnimationGroup(); ag:SetLooping("BOUNCE")
    local a = ag:CreateAnimation("Alpha"); a:SetFromAlpha(1); a:SetToAlpha(.2); a:SetSmoothing("IN_OUT")
    r.pag, r.pagA = ag, a
  end
  if on then r.pagA:SetDuration(math.max(.2, (tonumber(speed) or 1.4) / 2)); r.pag:Play() else r.pag:Stop(); r:SetAlpha(1) end
end
local function stopPulses(f)
  pulseRegion(f, false)
  for _, set in ipairs({ f.edge, f.edge2, f.corner }) do for _, e in ipairs(set) do if e.pag then pulseRegion(e, false) end end end
  for _, r in ipairs({ f.glow, f.bar }) do if r.pag then pulseRegion(r, false) end end
end
M.StopPulses = stopPulses
local function setEdges(set, f, bc, t, inset, alpha)
  for i, e in ipairs(set) do
    e:ClearAllPoints(); e:SetColorTexture(bc[1], bc[2], bc[3], alpha or 1)
    if i == 1 then e:SetPoint("TOPLEFT", f, "TOPLEFT", inset, -inset); e:SetPoint("TOPRIGHT", f, "TOPRIGHT", -inset, -inset); e:SetHeight(t)
    elseif i == 2 then e:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", inset, inset); e:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -inset, inset); e:SetHeight(t)
    elseif i == 3 then e:SetPoint("TOPLEFT", f, "TOPLEFT", inset, -inset); e:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", inset, inset); e:SetWidth(t)
    else e:SetPoint("TOPRIGHT", f, "TOPRIGHT", -inset, -inset); e:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -inset, inset); e:SetWidth(t) end
    e:Show()
  end
end
local function setCorners(f, bc, t, armH, armV)
  -- 1/2 top-left (horizontal, vertical), 3/4 top-right, 5/6 bottom-left, 7/8 bottom-right
  local pts = { { "TOPLEFT", 1, -1 }, { "TOPRIGHT", -1, -1 }, { "BOTTOMLEFT", 1, 1 }, { "BOTTOMRIGHT", -1, 1 } }
  for i, pt in ipairs(pts) do
    local h, v = f.corner[i * 2 - 1], f.corner[i * 2]
    h:ClearAllPoints(); v:ClearAllPoints()
    h:SetColorTexture(bc[1], bc[2], bc[3], 1); v:SetColorTexture(bc[1], bc[2], bc[3], 1)
    h:SetPoint(pt[1], f, pt[1], 0, 0); h:SetSize(armH, t)
    v:SetPoint(pt[1], f, pt[1], 0, 0); v:SetSize(t, armV)
    h:Show(); v:Show()
  end
end
local function hideFrames(f)
  for _, set in ipairs({ f.edge, f.edge2, f.corner }) do for _, e in ipairs(set) do e:Hide() end end
  f.glow:Hide()
end

local function style(f, cat, name, plate, unit)
  local c = cfg()
  local ov = type(c.cat) == "table" and type(c.cat[cat.key]) == "table" and c.cat[cat.key] or nil   -- a group's own look (Settings > Name marks > Per group)
  if cat.force or ov then
    local base = c
    c = setmetatable({}, { __index = function(_, k)
      local x = cat.force and cat.force[k]; if x ~= nil then return x end
      if ov then local y = ov[k]; if y ~= nil and y ~= "same" then return y end end
      return base[k]
    end })
  end
  unhide(f); stopPulses(f)
  local col = M.CatColor(cat)
  local ncol = col
  if c.classColorName and unit then
    local token = select(2, A.Safe(UnitClass, unit))
    local rc = type(token) == "string" and _G.RAID_CLASS_COLORS and RAID_CLASS_COLORS[token]
    if rc then ncol = { rc.r, rc.g, rc.b } end
  end
  local size = c.size
  local gap = 4
  local items = {}   -- { frame, w, h } in order
  local hasText = c.showName
  local label = (type(name) == "string" and not secret(name) and name ~= "") and name or cat.word
  do   -- a nickname you set in Settings > Name marks > Custom names replaces the real name
    local nk = type(c.nick) == "table" and type(name) == "string" and not secret(name) and c.nick[name:match("^[^-]+") or name]
    if type(nk) == "string" and nk ~= "" then label = nk end
  end
  if c.upper then label = label:upper() end
  -- name
  if hasText then
    if c.firstName then label = label:match("^(%S+)") or label end
    if c.flank and c.flank ~= "none" then for _, fl in ipairs(M.FLANKS) do if fl.key == c.flank then label = fl.l .. label .. fl.r end end end
    if type(c.prefix) == "string" and c.prefix ~= "" then label = c.prefix .. label end
    if type(c.suffix) == "string" and c.suffix ~= "" then label = label .. c.suffix end
    applyFont(f.txt, size, c); f.txt:SetTextColor(ncol[1], ncol[2], ncol[3]); f.txt:SetText(label); f.txt:Show()
    local mw = tonumber(c.maxWidth) or 0
    if mw >= 20 then
      local w = textWidth(f.txt, #label * size * .55)
      if w > mw then
        if c.overflow == "shrink" then
          local sz = size
          while w > mw and sz > 8 do
            sz = sz - 1; applyFont(f.txt, sz, c); w = textWidth(f.txt, #label * sz * .55)
          end
          size = sz
        else
          local cut = label
          while w > mw and #cut > 1 do
            cut = cut:sub(1, -2)
            while #cut > 1 and cut:byte(#cut) >= 128 and cut:byte(#cut) < 192 do cut = cut:sub(1, -2) end  -- do not split a UTF-8 letter
            f.txt:SetText(cut .. "..."); w = textWidth(f.txt, (#cut + 3) * size * .55)
          end
        end
      end
    end
  else f.txt:Hide() end
  -- tag word (FRIEND / PARTY / GUILD)
  if c.showTag then
    applyFont(f.tag, math.max(8, math.floor(size * .65)), c); f.tag:SetTextColor(col[1], col[2], col[3]); f.tag:SetText(cat.word); f.tag:Show()
  else f.tag:Hide() end
  -- icon
  local haveIcon = c.icon ~= "none" and setIcon(f.icon, c.icon, unit)
  if haveIcon then f.icon:SetSize(c.iconSize, c.iconSize); f.icon:Show() else f.icon:Hide() end
  local tw = hasText and textWidth(f.txt, #label * size * .55) or 0
  local th = hasText and size + 2 or 0
  local gw = c.showTag and textWidth(f.tag, #cat.word * size * .4) or 0
  local gh = c.showTag and math.floor(size * .65) + 2 or 0
  local iw, ih = haveIcon and c.iconSize or 0, haveIcon and c.iconSize or 0
  local W, H
  f.icon:ClearAllPoints(); f.txt:ClearAllPoints(); f.tag:ClearAllPoints()
  local pad = c.pad
  local barH = c.bar and c.barH or 0
  if c.layout == "column" then
    -- grows top-down: icon, name, tag
    local parts = {}
    if haveIcon then parts[#parts + 1] = { f.icon, iw, ih } end
    if hasText then parts[#parts + 1] = { f.txt, tw, th } end
    if c.showTag then parts[#parts + 1] = { f.tag, gw, gh } end
    W = 0; H = 0
    for _, p in ipairs(parts) do W = math.max(W, p[2]); H = H + p[3] end
    if #parts > 1 then H = H + gap * (#parts - 1) end
    local y = pad
    for _, p in ipairs(parts) do
      p[1]:SetPoint("TOP", f, "TOP", 0, -y); y = y + p[3] + gap
    end
  else
    -- grows to the right: icon, name, tag (icon can sit on either side)
    local parts = {}
    if haveIcon and c.iconSide == "left" then parts[#parts + 1] = { f.icon, iw, ih } end
    if hasText then parts[#parts + 1] = { f.txt, tw, th } end
    if c.showTag then parts[#parts + 1] = { f.tag, gw, gh } end
    if haveIcon and c.iconSide ~= "left" then parts[#parts + 1] = { f.icon, iw, ih } end
    W = 0; H = 0
    for _, p in ipairs(parts) do W = W + p[2]; H = math.max(H, p[3]) end
    if #parts > 1 then W = W + gap * (#parts - 1) end
    local x = pad
    for _, p in ipairs(parts) do
      p[1]:SetPoint("LEFT", f, "LEFT", x, 0); x = x + p[2] + gap
    end
  end
  if W == nil or W < 1 then W = 20 end
  if H == nil or H < 1 then H = 6 end
  -- bar
  local plateW = 120
  local okw, pw = pcall(function() return plate:GetWidth() end)
  if okw and type(pw) == "number" and not secret(pw) and pw > 20 then plateW = pw end
  local contentW = W + pad * 2
  local totalW = contentW
  if c.bar and c.barWidth == "plate" then totalW = math.max(contentW, plateW) end
  local totalH = H + pad * 2 + (c.bar and (barH + 2) or 0)
  -- re-center the content block inside a possibly wider frame
  if totalW > contentW then
    local shift = (totalW - contentW) / 2
    for _, el in ipairs({ f.icon, f.txt, f.tag }) do
      local ok, p, rel, rp, x, y = pcall(el.GetPoint, el, 1)
      if ok and p then el:ClearAllPoints(); el:SetPoint(p, rel, rp, (x or 0) + shift, y or 0) end
    end
  end
  f:SetSize(totalW, totalH)
  -- vertical placement of the content when a bar is present
  if c.bar then
    local off
    if c.layout == "column" then off = (c.barPos == "above") and -(barH + 2) or 0
    else off = (c.barPos == "above") and -(barH + 2) / 2 or (barH + 2) / 2 end
    for _, el in ipairs({ f.icon, f.txt, f.tag }) do
      local ok, p, rel, rp, x, y = pcall(el.GetPoint, el, 1)
      if ok and p then el:ClearAllPoints(); el:SetPoint(p, rel, rp, x or 0, (y or 0) + off) end
    end
  end
  f.bar:ClearAllPoints()
  if c.bar then
    f.bar:SetColorTexture(col[1], col[2], col[3], .95)
    if c.barPos == "above" then f.bar:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0); f.bar:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 0)
    else f.bar:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0); f.bar:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0) end
    f.bar:SetHeight(barH); f.bar:Show()
  else f.bar:Hide() end
  -- box, frame shape and pulse
  if c.box == "solid" then f.bg:ClearAllPoints(); f.bg:SetAllPoints(f); f.bg:SetColorTexture(.02, .02, .03, c.boxAlpha); f.bg:Show()
  elseif c.box == "tint" then f.bg:ClearAllPoints(); f.bg:SetAllPoints(f); f.bg:SetColorTexture(col[1] * .5, col[2] * .5, col[3] * .5, c.boxAlpha); f.bg:Show()
  else f.bg:Hide() end
  hideFrames(f)
  local t = (c.border == "thick" and 3) or (c.border == "thin" and 1) or 0
  local shape = c.shape or "line"
  if t > 0 then
    local bc = (c.borderMode == "white" and { 1, 1, 1 }) or (c.borderMode == "black" and { 0, 0, 0 }) or col
    if shape == "line" then setEdges(f.edge, f, bc, t, 0)
    elseif shape == "double" then setEdges(f.edge, f, bc, t, 0); setEdges(f.edge2, f, bc, math.max(1, t - 1), t + 2)
    elseif shape == "corners" then setCorners(f, bc, t, math.max(6, math.floor(totalW / 4)), math.max(6, math.floor(totalH / 2.5)))
    elseif shape == "brackets" then setCorners(f, bc, t, 6, math.max(6, totalH))
    elseif shape == "glow" then
      f.glow:ClearAllPoints(); f.glow:SetPoint("CENTER", f, "CENTER", 0, 0); f.glow:SetSize(totalW + 34, totalH + 26)
      f.glow:SetVertexColor(bc[1], bc[2], bc[3]); f.glow:SetAlpha(t >= 3 and 1 or .6); f.glow:Show()
    end
  end
  do   -- pulse: the whole mark, or just the frame and bar (engine animation; stops on its own when "pulse for N seconds" is up)
    local pm = c.pulse or "none"
    f.pulseGen = (f.pulseGen or 0) + 1
    local gen = f.pulseGen
    local function run(on)
      if pm == "all" then pulseRegion(f, on, c.pulseSpeed)
      elseif pm == "frame" then
        for _, set in ipairs({ f.edge, f.edge2, f.corner }) do for _, e in ipairs(set) do if e:IsShown() or not on then pulseRegion(e, on, c.pulseSpeed) end end end
        if f.glow:IsShown() or not on then pulseRegion(f.glow, on, c.pulseSpeed) end
        if f.bar:IsShown() or not on then pulseRegion(f.bar, on, c.pulseSpeed) end
      end
    end
    if pm ~= "none" then
      run(true)
      local secs = tonumber(c.pulseFor) or 0
      if secs > 0 and _G.C_Timer then C_Timer.After(secs, function() if f.pulseGen == gen then run(false) end end) end
    end
  end
  -- where it sits on the nameplate
  local sfx = (c.align == "left" and "LEFT") or (c.align == "right" and "RIGHT") or ""
  f:ClearAllPoints()
  local own, texts
  if c.pos == "name" then
    own = ownName(plate)
    texts = nameTexts(plate, name, own)
    own = own or texts[1]
  end
  -- "Hide the plate's own name" also applies when the mark sits above, below or in the middle: the mark already shows the name, so the plate's own copy would be a second one
  if c.pos ~= "name" and c.hideOwn and c.showName ~= false then
    for _, fs in ipairs(nameTexts(plate, name, ownName(plate))) do pcall(hide, f, fs) end
  end
  -- Plater and others build their name text after our plate event fires, so it may not be there yet; look again shortly (twice at most)
  if (c.pos == "name" or c.pos == "above") and unit and _G.C_Timer and C_Timer.After and (f.tries or 0) < 2 then
    f.tries = (f.tries or 0) + 1
    C_Timer.After(f.tries == 1 and 0.1 or 0.6, function()
      if byPlate[plate] == f then pcall(M.Apply, unit) end
    end)
  end
  if own then
    f:SetPoint("CENTER", own, "CENTER", c.x, c.y)
    -- 4.6.92/95/100: some nameplates (Plater) put their name's alpha back after we hide it, so the mark landed on top of it.
    -- Hide any extra name now; then, a moment later (after the other addon has had a chance to redraw), if a name is still showing, sit above it.
    if c.hideOwn and _G.C_Timer and C_Timer.After then
      local function settle(final)
        if byPlate[plate] ~= f or not f:IsShown() then return end
        if not final then for _, fs in ipairs(nameTexts(plate, name, nil)) do if not (f.hiddenSet and f.hiddenSet[fs]) then pcall(hide, f, fs) end end end
        local best = visibleName(plate, name)
        if best then f:ClearAllPoints(); f:SetPoint("BOTTOM", best, "TOP", c.x, math.max(c.y, 0) + 2) end
      end
      C_Timer.After(0.03, function() settle(false) end)
      C_Timer.After(0.2, function() settle(false) end)
      C_Timer.After(0.5, function() settle(false) end)
      C_Timer.After(1.5, function() settle(true) end)
      C_Timer.After(4, function() settle(true) end)
    end
    if c.hideOwn then for _, fs in ipairs(texts) do hide(f, fs) end end
  elseif c.pos == "below" then f:SetPoint("TOP" .. sfx, plate, "BOTTOM" .. sfx, c.x, -c.y)
  elseif c.pos == "center" then f:SetPoint((sfx == "" and "CENTER" or sfx), plate, (sfx == "" and "CENTER" or sfx), c.x, c.y)
  else
    -- 4.6.94: "Above" must clear the name the plate itself draws (Ellesmere/Plater put it right over the bar): sit above the highest visible name text
    local top
    if c.pos ~= "below" and c.pos ~= "center" then top = visibleName(plate, name) end
    if top then f:SetPoint("BOTTOM", top, "TOP", c.x, math.max(c.y, 0) - 2)
    else f:SetPoint("BOTTOM" .. sfx, plate, "TOP" .. sfx, c.x, c.y) end
  end
  f:Show()
end

local function release(plate)
  local f = byPlate[plate]
  if f then unhide(f); stopPulses(f); f.tries = nil; f:Hide(); f:ClearAllPoints(); byPlate[plate] = nil; pool[#pool + 1] = f end
end

-- Azeroth Mentor 4.6 draws its own name marks (they cannot be retired by id: other 4.6 files call them). While 4.6 has them on, 5.0 stays out so a person is not marked twice.
function M.Old46()
  local d = _G.MentorNextDB
  if not (type(d) == "table" and type(d.marks) == "table" and d.marks.on == true) then return false end
  return _G.SLASH_MENTORNEXT1 ~= nil      -- set by 4.6's own Lua; the AzerothMentor folder alone (the stub) does not count
end
-- Hands the name marks over from 4.6: turns 4.6's own name marks off (its saved setting) and hides the mark frames it already drew, so each person is marked once, by 5.0.
function M.TurnOff46()
  local d = _G.MentorNextDB
  local was = type(d) == "table" and type(d.marks) == "table" and d.marks.on == true
  if was then d.marks.on = false end
  local hid = 0
  local own = {}
  for _, f in ipairs(ns.nmAll) do own[f] = true end
  local fr = EnumerateFrames and EnumerateFrames()
  local guard = 0
  while fr and guard < 60000 do
    guard = guard + 1
    local ok = pcall(function()
      if not own[fr] and fr:GetParent() == UIParent and rawget(fr, "edge") ~= nil and rawget(fr, "tag") ~= nil and rawget(fr, "hiddenSet") ~= nil then fr:Hide(); hid = hid + 1 end
    end)
    fr = EnumerateFrames(fr)
  end
  M.Refresh()
  return was and ("4.6's name marks are off now; hid %d of its mark frames. 5.0 draws the marks."):format(hid) or ("4.6's name marks were already off; hid %d leftover frames."):format(hid)
end
function M.Apply(unit)
  if not (_G.C_NamePlate and C_NamePlate.GetNamePlateForUnit) then return end
  local plate = A.Safe(C_NamePlate.GetNamePlateForUnit, unit)
  if type(plate) ~= "table" and type(plate) ~= "userdata" then return end
  local c = cfg()
  local cat = c.on and M.Classify(unit) or nil
  if not cat then release(plate); return end
  local f = byPlate[plate]
  if not f then f = table.remove(pool) or newMark(); byPlate[plate] = f end
  style(f, cat, A.Safe(UnitName, unit), plate, unit)
end

-- hide any mark frame that no plate owns (it would otherwise stay on screen as a second name)
function M.Sweep()
  local own, n = {}, 0
  for _, f in pairs(byPlate) do own[f] = true end
  for _, f in ipairs(ns.nmAll) do
    if not own[f] and f ~= M.demoMark and f:IsShown() then pcall(function() unhide(f); stopPulses(f); f:Hide(); f:ClearAllPoints() end); n = n + 1 end
  end
  return n
end

function M.Refresh()
  for plate in pairs(byPlate) do release(plate) end
  M.swept = M.Sweep()
  if not cfg().on then return end
  if not (_G.C_NamePlate and C_NamePlate.GetNamePlates) then return end
  local list = A.Safe(C_NamePlate.GetNamePlates)
  if type(list) ~= "table" then return end
  for _, p in ipairs(list) do
    local unit = p.namePlateUnitToken or (p.UnitFrame and p.UnitFrame.unit)
    if type(unit) == "string" then M.Apply(unit) end
  end
end

-- many events ask for a redraw in the same second at login (friends, group, world): redraw once, half a second later
function M.RefreshSoon()
  if M.soon then return end
  if not (_G.C_Timer and C_Timer.After) then pcall(M.Refresh); return end
  M.soon = true
  C_Timer.After(0.5, function() M.soon = nil; pcall(M.Refresh) end)
end

function M.Stage(plate, i, name)      -- the settings preview, on a stand-in plate; i: which group (1 party, 2 friends, 3 Battle.net, 4 guild)
  local f = plate.am5nm; if not f then f = newMark(); plate.am5nm = f end
  local cat = CATS[i]; if not cfg().on or not cat or cfg()[cat.key] == false then unhide(f); stopPulses(f); f:Hide(); return end
  f:SetParent(plate:GetParent()); style(f, cat, name, plate, "player")      -- beside the plate, not in it: a mark hides the name texts it finds in there
 ; f:SetFrameStrata(plate:GetFrameStrata() or "HIGH"); f:SetFrameLevel((tonumber(plate:GetFrameLevel()) or 1) + 4)
end
-- a fixed sample on screen so you can see the style without finding a friend
local demo
function M.Preview(show)
  if not demo then
    if not _G.CreateFrame then return end
    demo = CreateFrame("Frame", nil, UIParent); demo:SetSize(140, 40); demo:SetPoint("CENTER", 0, 120)
    demo.plate = CreateFrame("Frame", nil, demo); demo.plate:SetSize(120, 12); demo.plate:SetPoint("CENTER", demo, "CENTER", 0, -10)
    demo.bg = demo.plate:CreateTexture(nil, "BACKGROUND"); demo.bg:SetAllPoints(); demo.bg:SetColorTexture(.6, .1, .1, .9)
    demo.nameFS = demo.plate:CreateFontString(nil, "OVERLAY"); demo.nameFS:SetFont(FONT, 12, "OUTLINE"); demo.nameFS:SetPoint("BOTTOM", demo.plate, "TOP", 0, 2); demo.nameFS:SetText("Friend Name")
    demo.plate.unitFrame = { unitName = demo.nameFS }
    demo.mark = newMark(); M.demoMark = demo.mark
  end
  if show == false then demo:Hide(); demo.mark:Hide(); return end
  demo:Show()
  local pc = M.previewCat and CATS[M.previewCat]
  style(demo.mark, pc or CATS[cfg().friends and 2 or 1], pc and (pc.label .. " sample") or "Friend Name", demo.plate, "player")
end

-- show the sample as one group (the Per group tab calls this)

-- 4.6.22: a copyable list of every text under each marked plate (what it says, if it is shown, its alpha, whether Mentor hid it), to find a name that will not hide
function M.Dump()
  local L = { "Name marks: texts under each marked nameplate", "pos=" .. tostring(cfg().pos) .. " hideOwn=" .. tostring(cfg().hideOwn), ("copies of this file loaded=%d  mark frames made=%d  leftovers hidden by the last redraw=%s"):format(ns.nmCopies or 0, #ns.nmAll, tostring(M.swept)), "" }
  local n = 0
  for plate, f in pairs(byPlate) do
    n = n + 1
    local okU, unit = pcall(function() return plate.namePlateUnitToken or (plate.UnitFrame and plate.UnitFrame.unit) end)
    L[#L + 1] = "PLATE " .. n .. " unit=" .. tostring(okU and unit or "?") .. " name=" .. tostring(type(unit) == "string" and A.Safe(UnitName, unit) or "?") .. " tries=" .. tostring(f.tries)
    local function name(o) local ok, nm = pcall(o.GetName, o); return ok and nm or nil end
    local function visit(fr, path, depth)
      local okR, regions = pcall(function() return { fr:GetRegions() } end)
      if okR then
        for _, r in ipairs(regions) do
          if isFS(r) then
            local _, t = pcall(r.GetText, r); local _, sh = pcall(r.IsShown, r); local _, al = pcall(r.GetAlpha, r)
            local mine = f.hiddenSet and f.hiddenSet[r] ~= nil
            L[#L + 1] = ("  %s  text=%q shown=%s alpha=%s%s"):format(path, secret(t) and "(secret)" or tostring(t), tostring(sh), secret(al) and "(secret)" or tostring(al), mine and "  [HIDDEN BY MENTOR]" or "")
          end
        end
      end
      if depth < 4 then
        local okC, kids = pcall(function() return { fr:GetChildren() } end)
        if okC then for i, ch in ipairs(kids) do visit(ch, path .. "/" .. (name(ch) or ("child" .. i)), depth + 1) end end
      end
    end
    pcall(visit, plate, "plate", 0)
    -- 4.6.103: what the hiding code itself finds (so a name it misses is visible here)
    pcall(function()
      local okU, unit = pcall(function() return plate.namePlateUnitToken or (plate.UnitFrame and plate.UnitFrame.unit) end)
      local nm0 = okU and type(unit) == "string" and select(1, A.Safe(UnitName, unit))
      local pn = select(2, pcall(plate.GetName, plate))
      local pfg = type(pn) == "string" and _G[pn .. "PlaterUnitFrame"]
      L[#L + 1] = ("  NAME SEARCH: plateName=%s unitFrame=%s platerFrame=%s unitName=%s"):format(tostring(pn), type(plate.unitFrame), type(pfg), secret(nm0) and "(secret)" or tostring(nm0))
      for i, fs in ipairs(nameTexts(plate, nm0, nil)) do
        local _, sh = pcall(fs.IsShown, fs); local _, al = pcall(fs.GetAlpha, fs); local tp = "(not measured)"
        local mine = f.hiddenSet and f.hiddenSet[fs] ~= nil
        L[#L + 1] = ("    found #%d shown=%s alpha=%s top=%s%s"):format(i, secret(sh) and "(secret)" or tostring(sh), secret(al) and "(secret)" or tostring(al), secret(tp) and "(secret)" or tostring(tp), mine and "  [HIDDEN BY MENTOR]" or "")
      end
    end)
    -- frames that are NOT under the plate but hang off it (another addon's own name frame anchored to the plate)
    if _G.EnumerateFrames then
      pcall(function()
        local fr = EnumerateFrames(); local guard = 0
        while fr and guard < 60000 do
          guard = guard + 1
          local okP, n = pcall(fr.GetNumPoints, fr)
          if okP and type(n) == "number" then
            for i = 1, n do
              local okG, _, rel = pcall(fr.GetPoint, fr, i)
              if okG and rel == plate then
                local okS, shown = pcall(fr.IsShown, fr)
                local okPar, par = pcall(fr.GetParent, fr)
                L[#L + 1] = ("  ANCHORED frame %s type=%s shown=%s parent=%s"):format(tostring(name(fr) or "(no name)"), tostring(select(2, pcall(fr.GetObjectType, fr))), tostring(okS and shown), tostring(okPar and par and name(par) or (par == plate and "the plate" or "?")))
                visit(fr, "  anchored", 2)
                break
              end
            end
          end
          fr = EnumerateFrames(fr)
        end
      end)
    end
    L[#L + 1] = ""
  end
  -- every text anywhere on screen that says a marked person's name, with who owns it (finds a name drawn outside the plate)
  do
    local keys = {}
    for plate in pairs(byPlate) do
      local okU, unit = pcall(function() return plate.namePlateUnitToken or (plate.UnitFrame and plate.UnitFrame.unit) end)
      local nm = okU and type(unit) == "string" and A.Safe(UnitName, unit)
      if type(nm) == "string" and not secret(nm) and nm ~= "" then keys[#keys + 1] = nm end
    end
    if #keys > 0 and _G.EnumerateFrames then
      L[#L + 1] = "ALL TEXTS ON SCREEN that contain " .. table.concat(keys, ", ") .. ":"
      pcall(function()
        local fr = EnumerateFrames(); local guard = 0
        local function chain(o)
          local out, cur = {}, o
          for _ = 1, 6 do
            local okP, par = pcall(cur.GetParent, cur)
            if not (okP and par) then break end
            local okN, nm2 = pcall(par.GetName, par)
            out[#out + 1] = (okN and nm2) or "?"
            cur = par
          end
          return table.concat(out, " < ")
        end
        while fr and guard < 60000 do
          guard = guard + 1
          local okR, regions = pcall(function() return { fr:GetRegions() } end)
          if okR then
            for _, r in ipairs(regions) do
              if isFS(r) then
                local okT, t = pcall(r.GetText, r)
                if okT and type(t) == "string" and not secret(t) then
                  for _, k in ipairs(keys) do
                    if t:find(k, 1, true) then
                      local _, sh = pcall(r.IsShown, r); local _, ea = pcall(r.GetAlpha, r)
                      local mine = ""
                      for pl, mf in pairs(byPlate) do if mf == fr then mine = "  [MENTOR MARK, live]" end end
                      if mine == "" and M.demoMark == fr then mine = "  [MENTOR PREVIEW MARK]" end
                      if mine == "" then for _, mf in ipairs(pool) do if mf == fr then mine = "  [MENTOR MARK, pooled]" end end end
                      if mine == "" and fr:GetParent() == UIParent then
                        local okP, p1, rel, p2, px, py = pcall(fr.GetPoint, fr, 1)
                        local okS, strata = pcall(fr.GetFrameStrata, fr)
                        local okW, w, h = pcall(function() return fr:GetWidth(), fr:GetHeight() end)
                        local rn = "?"; if okP and rel then local okr, nm = pcall(rel.GetName, rel); rn = (okr and nm) or tostring(rel) end
                        local others = {}
                        for _, r2 in ipairs({ fr:GetRegions() }) do if isFS(r2) then local ok2, t2 = pcall(r2.GetText, r2); if ok2 and type(t2) == "string" and not secret(t2) then others[#others + 1] = t2 end end end
                        mine = ("  [NOT MINE: strata=%s size=%sx%s anchor=%s>%s regions=%s fn=%s visible=%s markLike=%s hasHiddenSet=%s]"):format(tostring(strata), okW and tostring(w) or "?", okW and tostring(h) or "?", tostring(p1), rn, table.concat(others, "/"), tostring(fr:GetFrameLevel()), tostring(select(2, pcall(fr.IsVisible, fr))), tostring(rawget(fr, "edge") ~= nil and rawget(fr, "tag") ~= nil), tostring(rawget(fr, "hiddenSet") ~= nil))
                      end
                      L[#L + 1] = ("  text=%q shown=%s effAlpha=%s  frame=%s  parents: %s%s"):format(t, tostring(sh), secret(ea) and "(secret)" or tostring(ea), tostring(select(2, pcall(fr.GetName, fr)) or "(no name)"), chain(fr), mine)
                      break
                    end
                  end
                end
              end
            end
          end
          fr = EnumerateFrames(fr)
        end
      end)
      L[#L + 1] = ""
    end
  end
  if n == 0 then L[#L + 1] = "No marked plate on screen. Stand near a party member so their nameplate shows, then try again." end
  ns.TestWin.Copy(table.concat(L, "\n"))
end
function M.Set() M.Rebuild(); M.Refresh() end

local function onEvent(e, unit)
  if not cfg().on then return end
  if e == "NAME_PLATE_UNIT_ADDED" then pcall(M.Apply, unit)
  elseif e == "NAME_PLATE_UNIT_REMOVED" then
    local plate = _G.C_NamePlate and A.Safe(C_NamePlate.GetNamePlateForUnit, unit)
    if plate then release(plate) end
  else M.RefreshSoon() end   -- login fires several of these at once: one redraw, not one per event
end
local EVENTS = { "NAME_PLATE_UNIT_ADDED", "NAME_PLATE_UNIT_REMOVED", "GROUP_ROSTER_UPDATE", "FRIENDLIST_UPDATE", "BN_FRIEND_LIST_SIZE_CHANGED", "BN_FRIEND_INFO_CHANGED", "PLAYER_ENTERING_WORLD", "PLAYER_GUILD_UPDATE" }
-- listening only while name marks are on
function M.Apply_()
  local want = ns.Modules.IsOn("nameplates") and S.Get("nameplates", "m_on") == true
  if want and not M.started then
    M.started = true
    for _, e in ipairs(EVENTS) do ns.Ev.On(e, "namemarks", function(ev, unit) onEvent(ev, unit) end) end
    pcall(M.Refresh)
  elseif not want and M.started then
    M.started = false
    for _, e in ipairs(EVENTS) do ns.Ev.Off(e, "namemarks") end
    M.Refresh()
  end
end
function M.OnLogin()
  S.OnChange("nameplates", "namemarks", function(key) if tostring(key):find("^m_") then M.Rebuild(); M.Apply_(); if M.started then M.Refresh() end end end)
  M.Apply_()
end
function M.Status()
  local n = 0; for _ in pairs(byPlate) do n = n + 1 end
  local c = cfg()
  if false then return "name marks: Azeroth Mentor 4.6 has its own name marks switched on, so 5.0 draws none (a person would be marked twice). Turn 4.6's name marks off to see the 5.0 ones." end
  return ("name marks: %s | groups: party %s, friends %s, Battle.net %s, guild %s | marked plates on screen %d | place %s, icon %s"):format(c.on and "on" or "off", tostring(c.party), tostring(c.friends), tostring(c.bnet), tostring(c.guild), n, tostring(c.pos), tostring(c.icon))
end
ns.Mark("World/NameMarks")

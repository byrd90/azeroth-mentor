-- View: the layout layer. A page asks for rows ("heading, check, slider, choice, button, icon, input, colour") and the View places them in columns, reuses its widgets
-- (nothing is created twice), and tells the page how tall it came out. Pages stop laying out by hand.
--   local v = ns.View.New(parentFrame, width)        -- once per page frame; the same object is reused
--   v:Begin()                                         -- hide everything, start at the top
--   v:Heading("Bags"); v:Check("Show arrow", on, function(x) ... end, "tooltip text")
--   v:Slider("Arrow size", 20, 12, 44, 2, function(x) ... end, "tip"); v:Choice("Colour", cur, { {"green","Green"}, ... }, fn)
--   v:Button("Open", fn, "tip"); v:Icon(texture, 20, "Text"); v:Input("Name", "x", fn); v:Color("Accent", {r,g,b}, fn); v:Divider(); v:Text("note")
--   local height = v:End()
local ns = AzerothMentor5NS
local V = {}
ns.View = V
V.__index = V
local W = ns.Window
local GREEN = { .16, .38, .2 }
local PX = 0   -- left offset inside a card (a card pads its rows)

function V.New(parent, w)
  return setmetatable({ parent = parent, w = w or 400, pool = {}, used = {}, y = 0, col = 0 }, V)
end
-- a label that is too long for its room gets a smaller font (down to 9) before it is cut off; the full text is in the tooltip
local function fit(fs, w)
  if not fs.f0 then local a, b, c = fs:GetFont(); fs.f0 = { a, b, c } end
  local face, size, flags = fs.f0[1], fs.f0[2], fs.f0[3]
  if not face or type(size) ~= "number" or type(w) ~= "number" then return end
  fs:SetFont(face, size, flags)
  local s, sw = size, fs:GetStringWidth()
  while type(sw) == "number" and sw > w and s > 9 do s = s - 1; fs:SetFont(face, s, flags); sw = fs:GetStringWidth() end
end
ns.FitText = fit
local function meas(self, text)   -- the width a label takes, measured with a hidden label of the same font
  local m = self.meas; if not m then m = self.parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); m:Hide(); self.meas = m end
  m:SetText(text); local w = tonumber(m:GetStringWidth()); return w or (#tostring(text) * 6.2)
end
local function take(self, kind, make)
  local list = self.pool[kind]; if not list then list = {}; self.pool[kind] = list end
  self.used[kind] = (self.used[kind] or 0) + 1
  local o = list[self.used[kind]]
  if not o then o = make(); list[self.used[kind]] = o end
  self.last = o
  return o
end
function V:Begin(w)
  if w then self.w = w end
  for _, list in pairs(self.pool) do for _, o in ipairs(list) do for _, fr in ipairs(o.parts) do fr:Hide() end if o.ln and o.ln.Hide then o.ln:Hide() end end end
  self.used, self.y, self.col, self.rn = {}, 0, 0, 0
  PX, self.cardO, self.nostripe, self.outerW = 0, nil, nil, self.w
  self.colN, self.colY, self.cardX = 1, nil, 0
  self.cols = self.w >= 420 and 2 or 1
  self.cw = self.cols == 2 and math.floor((self.w - 8) / 2) or self.w
  return self
end
local function RS() local c = W.cfg("shell"); return c.compact and 18 or 22 end   -- one row; Compact spacing (Settings > Look) tightens it on every page
function V:End() if self.cardO then self:EndCard() end if self.colY then for _, y in ipairs(self.colY) do if y > self.y then self.y = y end end self.colN, self.colY = 1, nil end if self.col ~= 0 then self.y = self.y + RS(); self.col = 0 end return self.y end
-- V:OnReset(fn): a right-click on the row just drawn runs fn (a setting back to its default); fn = nil clears it. The tooltip says so.
function V:OnReset(fn)
  local o = self.last; if not o then return end
  local row = o.b or o.f; if row and row.ln and row.fs then row.fs:SetTextColor(ns.Theme.C(fn and "accent" or "text")) end      -- 5.0.698: the name of a setting you changed is in the accent colour
  for _, fr in ipairs(o.parts) do
    if type(fr) == "table" and fr.HookScript and fr.GetObjectType and fr:GetObjectType() ~= "Texture" and fr:GetObjectType() ~= "FontString" then
      fr.am5reset = fn
      if not fr.am5rh then
        fr.am5rh = true
        fr:HookScript("OnMouseUp", function(s, btn) if btn == "RightButton" and s.am5reset then s.am5reset() end end)
        fr:HookScript("OnEnter", function(s) if s.am5reset and GameTooltip and GameTooltip:IsShown() then GameTooltip:AddLine("Right-click: back to the default", .6, .75, 1); GameTooltip:Show() end end)
      end
    end
  end
end
-- full-width rows break out of the column flow first
local function newRow(self) if self.col ~= 0 then self.col = 0; self.y = self.y + RS() end end
-- a cell in the column flow: returns x, y (y is positive downwards)
local function stripe(self, y)   -- every other row gets a faint tint so long lists are easier to scan (Look window > Row stripes)
  if self.nostripe then return end
  local lk = AzerothMentor5DB and AzerothMentor5DB.look
  self.rn = (self.rn or 0) + 1; if self.rn % 2 == 1 or (lk and lk.nostripe) then return end
  local o = take(self, "stripe", function() local t = self.parent:CreateTexture(nil, "BACKGROUND"); return { t = t, parts = { t } } end)
  o.t:ClearAllPoints(); o.t:SetPoint("TOPLEFT", self.parent, "TOPLEFT", -2, -y); o.t:SetSize(self.w + 4, RS()); o.t:SetColorTexture(ns.Theme.C("text")); o.t:SetAlpha(.04); o.t:Show()
end
local function cell(self)
  local x = self.col * (self.cw + 8); local y = self.y; if self.col == 0 then stripe(self, y) end
  self.col = self.col + 1; if self.col >= self.cols then self.col = 0; self.y = self.y + RS() end
  return x, y
end
local function at(fr, x, y) fr:ClearAllPoints(); fr:SetPoint("TOPLEFT", x + PX, -y) end

function V:Heading(text)
  newRow(self); self.y = self.y + 6
  local o = take(self, "heading", function() local fs = W.text(self.parent, "GameFontNormal", "text"); local ln = W.fill(self.parent, "ARTWORK", "rule"); return { fs = fs, ln = ln, parts = { fs, ln } } end)
  at(o.fs, 0, self.y); o.fs:SetText(tostring(text):upper()); o.fs:SetTextColor(ns.Theme.C("accent")); o.fs:Show()      -- the section name in the accent colour
  local tw = tonumber(o.fs:GetStringWidth()) or (#tostring(text) * 7)
  o.ln:ClearAllPoints(); o.ln:SetPoint("LEFT", o.fs, "RIGHT", 8, 0); o.ln:SetSize(math.max(10, self.w - tw - 8), 3); o.ln:Show()
  do local ar, ag, ab = ns.Theme.C("accent"); W.Grad(o.ln, "H", ar, ag, ab, .85, ar, ag, ab, 0) end      -- 5.0.773: the rule starts in the accent colour and fades out   -- the section name, then a 2px rule to the edge
  self.y = self.y + RS()
end
function V:Divider() newRow(self); local o = take(self, "divider", function() local ln = W.fill(self.parent, "ARTWORK", "line"); return { ln = ln, parts = { ln } } end); o.ln:ClearAllPoints(); o.ln:SetPoint("TOPLEFT", 0, -(self.y + 3)); o.ln:SetSize(self.w, 1); o.ln:Show(); self.y = self.y + 8 end
function V:Text(text, dim)
  newRow(self)
  local o = take(self, "text", function() local fs = W.text(self.parent, "GameFontHighlightSmall", "dim"); fs:SetJustifyH("LEFT"); return { fs = fs, parts = { fs } } end)
  at(o.fs, 0, self.y); o.fs:SetWidth(self.w); o.fs:SetText((ns.Tidy and text and (#text > 110 or text:find("\n", 1, true)) and ns.Tidy.Page(text)) or text or ""); o.fs:SetTextColor(dim == false and 1 or .7, dim == false and 1 or .7, dim == false and 1 or .75); o.fs:Show()
  local h = o.fs:GetStringHeight(); self.y = self.y + ((type(h) == "number" and h or 14) + 6)
end
-- a toggle row (Grok mock-up): the label on the left, a small switch on the right (accent track and the knob at the right when on, grey with the knob at the left when off)
-- 5.0.688, the settings look: flat rows, the name on the left and the control on the right, a thin line between rows
local function rowParts(b)
  b.ln = b:CreateTexture(nil, "BACKGROUND"); b.ln:SetPoint("BOTTOMLEFT"); b.ln:SetPoint("BOTTOMRIGHT"); b.ln:SetHeight(1); ns.Theme.Fill(b.ln, "line", .55)
end
-- 5.0.775: a round halo in the accent colour behind a knob (a colour texture cut round with a mask; made once per control)
local function halo(owner, size)
  local t = owner:CreateTexture(nil, "ARTWORK", nil, 3); t:SetSize(size, size); t:SetBlendMode("ADD")
  if owner.CreateMaskTexture and t.AddMaskTexture then
    local ok, m = pcall(owner.CreateMaskTexture, owner)
    if ok and m then pcall(m.SetTexture, m, "Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE"); m:SetAllPoints(t); pcall(t.AddMaskTexture, t, m) end
  end
  return t
end
local function paintSwitch(s)
  if s.on and not s.halo then s.halo = halo(s, 18) end
  if s.halo then
    local ar, ag, ab = ns.Theme.C("accent"); s.halo:SetColorTexture(ar, ag, ab, .38); s.halo:ClearAllPoints(); s.halo:SetPoint("CENTER", s.box, "CENTER", 7, 0); s.halo:SetShown(s.on and true or false)
  end
  if s.on then s.box:SetColorTexture(ns.Theme.C("accent")); s.hole:SetColorTexture(1, 1, 1, 1) else s.box:SetColorTexture(.27, .29, .34, 1); s.hole:SetColorTexture(.70, .72, .78, 1) end
  s.hole:ClearAllPoints(); s.hole:SetPoint("CENTER", s.box, "CENTER", s.on and 7 or -7, 0)
end
function V:Check(label, value, onChange, tip)
  local sq = false
  local full = self.cols == 2 and meas(self, label) * .95 > self.cw - 48   -- too long for half the row even in a smaller font: it takes the whole row
  if full then newRow(self) end
  local x, y = cell(self)
  local cw = self.cw
  if full then cw = self.w; self.col = 0; self.y = y + RS() end
  local o = take(self, "check", function()
    local b = CreateFrame("Button", nil, self.parent); b:SetHeight(24); rowParts(b)
    b.hl = b:CreateTexture(nil, "BACKGROUND"); b.hl:SetAllPoints(); b.hl:Hide()      -- a faint highlight under the mouse
    b.box = W.RTex(b, "ARTWORK", nil, "track"); b.box:SetSize(26, 12); b.box:SetPoint("RIGHT", -4, 0)
    b.hole = W.RTex(b, "OVERLAY", nil, "knob"); b.hole:SetSize(9, 9)
    b.fs = W.text(b, "GameFontHighlightSmall", "text"); b.fs:SetPoint("LEFT", 6, 0); b.fs:SetJustifyH("LEFT"); b.fs:SetWordWrap(false)
    ns.Theme.Watch(b, paintSwitch)
    return { b = b, parts = { b } }
  end)
  local b = o.b; b:SetWidth(cw); at(b, x, y); b.fs:SetText(label)
  b.fs:ClearAllPoints(); b.fs:SetPoint("LEFT", 9, 0)
  local tw = cw - 48
  b.fs:SetWidth(tw); b.fs:SetWordWrap(false); b:SetHeight(RS())
  fit(b.fs, tw - 2)
  if (self.cols == 1 or full) and (tonumber(b.fs:GetStringWidth()) or 0) > tw - 2 then   -- still too long: two lines at the normal size instead of a cut-off word
    local f0 = b.fs.f0; if f0 and f0[1] then b.fs:SetFont(f0[1], f0[2], f0[3]) end
    b.fs:SetWordWrap(true); b:SetHeight(32); self.y = self.y + 12
  end
  b.on = value and true or false
  if b.on then b.fs:SetTextColor(ns.Theme.C("text")) else b.fs:SetTextColor(ns.Theme.C("dim")) end    -- on: bright label, off: dimmed
  b.hl:SetColorTexture(ns.Theme.C("btn")); b.hl:SetAlpha(.6)
  paintSwitch(b)
  b:SetScript("OnClick", function() onChange(not value) end)
  b:SetScript("OnEnter", function(s) s.hl:Show(); if GameTooltip then GameTooltip:SetOwner(s, "ANCHOR_RIGHT"); GameTooltip:SetText(label); if tip then GameTooltip:AddLine(tip, 1, 1, 1, true) end GameTooltip:Show() end end)
  b:SetScript("OnLeave", function(s) s.hl:Hide(); if GameTooltip then GameTooltip:Hide() end end)
  b:Show()
end
function V:Slider(label, value, lo, hi, step, onChange, tip)
  newRow(self)
  local o = take(self, "slider", function()
    local f = CreateFrame("Button", nil, self.parent); rowParts(f)
    f.l = W.text(f, "GameFontHighlightSmall", "text"); f.l:SetJustifyH("LEFT"); f.l:SetWordWrap(false)
    f.vb = W.RTex(f, "BACKGROUND", 1, "small"); f.vb:SetSize(40, 16); f.vb:SetPoint("RIGHT", -4, 0)
    f.v = W.text(f, "GameFontHighlightSmall", "text"); f.v:SetPoint("CENTER", f.vb, "CENTER"); ns.Theme.Fill(f.vb, "inset", 1)
    f.track = W.fill(f, "ARTWORK", "btn"); f.track:SetHeight(3)
    f.fill = f:CreateTexture(nil, "OVERLAY"); f.fill:SetHeight(3); f.fill:SetPoint("LEFT", f.track, "LEFT")
    f.knob = W.RTex(f, "OVERLAY", 2, "knob"); f.knob:SetSize(10, 10)
    f:EnableMouseWheel(true)
    return { f = f, parts = { f } }
  end)
  local f = o.f; value = tonumber(value) or lo
  local one = self.w >= 210; local H = one and RS() or 38      -- wide enough: name, track and value on one line; else the track goes under the name
  f:SetWidth(self.w); f:SetHeight(H); at(f, 0, self.y); f.l:SetText(label); f.l:ClearAllPoints(); f.track:ClearAllPoints(); f.vb:ClearAllPoints()
  local tx, tw
  if one then
    local lw = math.min(math.max(80, meas(self, label) + 14), math.floor(self.w * .5)); tx = lw + 12; tw = self.w - tx - 58
    f.l:SetPoint("LEFT", 9, 0); f.l:SetWidth(lw); f.vb:SetPoint("RIGHT", -4, 0); f.track:SetPoint("LEFT", tx, 0)
    if ns.FitText then ns.FitText(f.l, lw) end
  else tx, tw = 9, self.w - 18; f.l:SetPoint("TOPLEFT", 9, -5); f.l:SetWidth(math.max(40, self.w - 64)); f.vb:SetPoint("TOPRIGHT", -4, -2); f.track:SetPoint("BOTTOMLEFT", 9, 10); if ns.FitText then ns.FitText(f.l, math.max(40, self.w - 64)) end end
  f.track:SetWidth(tw)
  local function show(v)
    local k = (hi > lo) and math.max(0, math.min(1, (v - lo) / (hi - lo))) or 0
    f.v:SetText(tostring(v)); do local ar, ag, ab = ns.Theme.C("accent"); W.Grad(f.fill, "H", ar * .45, ag * .45, ab * .45, 1, ar, ag, ab, 1) end; f.fill:SetWidth(math.max(1, tw * k))      -- 5.0.775: the filled part brightens toward the knob
    if not f.halo then f.halo = halo(f, 20) end
    do local ar, ag, ab = ns.Theme.C("accent"); f.halo:SetColorTexture(ar, ag, ab, .34); f.halo:ClearAllPoints(); f.halo:SetPoint("CENTER", f.track, "LEFT", tw * k, 0) end
    f.knob:ClearAllPoints(); f.knob:SetPoint("CENTER", f.track, "LEFT", tw * k, 0); f.knob:SetColorTexture(1, 1, 1, 1)
  end
  show(value)
  local function pick()
    local cx = tonumber((GetCursorPosition())) or 0; local sc = tonumber(f:GetEffectiveScale()) or 1; local left = tonumber(f:GetLeft()) or 0
    local k = math.max(0, math.min(1, (cx / sc - left - tx) / math.max(1, tw)))
    local v = lo + math.floor((k * (hi - lo)) / step + .5) * step
    return math.max(lo, math.min(hi, tonumber(("%.4f"):format(v))))
  end
  f:SetScript("OnMouseDown", function(s) s.drag = true; s:SetScript("OnUpdate", function() show(pick()) end) end)   -- the OnUpdate exists only while the knob is held
  f:SetScript("OnMouseUp", function(s) if s.drag then s.drag = nil; s:SetScript("OnUpdate", nil); onChange(pick()) end end)
  f:SetScript("OnMouseWheel", function(s, d)
    if _G.IsShiftKeyDown and IsShiftKeyDown() then onChange(math.max(lo, math.min(hi, value + (d > 0 and step or -step)))); return end      -- Shift + wheel steps the value; a plain wheel scrolls the page (it used to change the value and jump the page to the top)
    local p = s:GetParent(); while p do local h = p.GetScript and p:GetScript("OnMouseWheel"); if h then h(p, d); return end p = p:GetParent() end
  end)
  f:SetScript("OnEnter", function(s) if GameTooltip then GameTooltip:SetOwner(s, "ANCHOR_RIGHT"); GameTooltip:SetText(label); if tip then GameTooltip:AddLine(tip, 1, 1, 1, true) end GameTooltip:AddLine("Drag or click. Shift + scroll steps it.", .7, .7, .7); GameTooltip:Show() end end)
  f:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
  f:Show()
  self.y = self.y + H
end
-- flat choice: the label, then one button per choice (no dropdown)
function V:Choice(label, value, choices, onChange, tip)
  newRow(self)
  local o = take(self, "choice", function()
    local t = W.text(self.parent, "GameFontHighlightSmall", "text"); local ln = self.parent:CreateTexture(nil, "BACKGROUND", nil, 1); ns.Theme.Fill(ln, "line", .55)
    return { t = t, ln = ln, parts = { t } }
  end)
  local n = #choices
  while #o.parts < n + 1 do o.parts[#o.parts + 1] = W.Button(self.parent, "", nil, 80, 20) end      -- one button per choice, however many there are
  o.t:SetText(label); o.t:Show()
  local avail = self.w - 4
  local need = 0; for _, ch in ipairs(choices) do need = math.max(need, meas(self, tostring(ch[2] or ch[1])) + (ch[3] and 18 or 0) + 16) end
  -- as many per line as fit with the full name (never a cut-off name); a short list that fits stays on one line
  local per = math.max(1, math.min(n, math.floor((avail + 1) / (need + 1))))
  local cw = math.min(110, math.floor((avail - (per - 1)) / per))
  if per < n then cw = math.floor((avail - (per - 1)) / per) end
  local rows = math.ceil(n / per)
  -- 5.0.688: short lists sit on the same line as their name, at the right
  local sum, ws = 0, {}; for i, ch in ipairs(choices) do ws[i] = math.max(40, math.ceil(meas(self, tostring(ch[2] or ch[1])) + (ch[3] and 18 or 0) + 18)); sum = sum + ws[i] + 2 end
  local lw = meas(self, label) + 22; local one = sum + lw <= avail
  at(o.t, 9, self.y + (one and math.floor((RS() - 12) / 2) or 3))
  for i = 1, #o.parts - 1 do
    local b, ch = o.parts[i + 1], choices[i]
    if ch then
      if one then local x = avail - sum + 2; for q = 1, i - 1 do x = x + ws[q] + 2 end; b:SetWidth(ws[i]); b:SetHeight(18); at(b, x, self.y + 2)
      else b:SetHeight(20); b:SetWidth(cw); at(b, 4 + ((i - 1) % per) * (cw + 1), self.y + 19 + math.floor((i - 1) / per) * 22) end
      b:SetLabel((ch[3] and ("|T" .. ch[3] .. ":14|t ") or "") .. (ch[2] or ch[1])); b:SetSelected(value == ch[1])
      b:SetScript("OnClick", function() onChange(ch[1]) end); if tip then W.Tip(b, label, tip) end b:Show()
    else b:Hide() end
  end
  local h = one and RS() or (24 + rows * 22)
  o.ln:ClearAllPoints(); o.ln:SetPoint("TOPLEFT", self.parent, "TOPLEFT", PX, -(self.y + h - 1)); o.ln:SetSize(self.w, 1); o.ln:Show(); if not o.lnIn then o.lnIn = true end
  self.y = self.y + h
end
-- dropdown: for a LONG list (backgrounds, fonts). One button showing the current pick; it opens a list under it (or over it when there is no room), kept on screen
local DD
local function ddClose() if DD then DD.catch:Hide(); DD.pop:Hide() end end
local function ddOpen(anchor, label, value, choices, onChange)
  if not DD then
    local catch = CreateFrame("Button", nil, UIParent); catch:SetAllPoints(UIParent); catch:SetFrameStrata("FULLSCREEN"); catch:RegisterForClicks("AnyUp"); catch:SetScript("OnClick", ddClose)
    local pop = CreateFrame("Frame", nil, UIParent); pop:SetFrameStrata("FULLSCREEN_DIALOG"); pop:EnableMouse(true); pop:SetClampedToScreen(true)
    pop.edge = W.fill(pop, "BACKGROUND", "line"); pop.edge:SetPoint("TOPLEFT", -1, 1); pop.edge:SetPoint("BOTTOMRIGHT", 1, -1)
    pop.bg = W.fill(pop, "BACKGROUND", "inset"); pop.bg:SetAllPoints(); pop.bg:SetDrawLayer("BACKGROUND", 1)
    pop.btn = {}; catch:Hide(); pop:Hide()
    DD = { catch = catch, pop = pop }
  end
  local pop, n = DD.pop, #choices
  local w = math.max(120, math.floor(anchor:GetWidth() or 120)); local bh = 22
  for i = 1, n do
    local b = pop.btn[i]; if not b then b = W.Button(pop, "", nil, w, 20); pop.btn[i] = b end
    local ch = choices[i]
    b:SetWidth(w - 4); b:ClearAllPoints(); b:SetPoint("TOPLEFT", pop, "TOPLEFT", 2, -2 - (i - 1) * bh)
    b:SetLabel((ch[3] and ("|T" .. ch[3] .. ":14|t ") or "") .. tostring(ch[2] or ch[1])); b:SetSelected(value == ch[1])
    b:SetScript("OnClick", function() ddClose(); onChange(ch[1]) end); b:Show()
  end
  for i = n + 1, #pop.btn do pop.btn[i]:Hide() end
  pop:SetSize(w, n * bh + 4)
  pop:ClearAllPoints()
  local top, bottom = tonumber(anchor:GetTop()) or 0, tonumber(anchor:GetBottom()) or 0
  local room = bottom - 4      -- space under the button
  if pop:GetHeight() <= room then pop:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -2)
  elseif pop:GetHeight() <= (tonumber(UIParent:GetHeight()) or 768) - top - 4 then pop:SetPoint("BOTTOMLEFT", anchor, "TOPLEFT", 0, 2)
  else pop:SetPoint("LEFT", anchor, "RIGHT", 4, 0) end      -- a long list that fits neither side: beside the button, kept on screen by clamping
  DD.catch:Show(); pop:Show(); pop:Raise()
end
function V:Dropdown(label, value, choices, onChange, tip)
  newRow(self)
  local o = take(self, "dropdown", function()
    local t = W.text(self.parent, "GameFontHighlightSmall", "dim")
    local b = W.Button(self.parent, "", nil, 100, 20)
    return { t = t, b = b, parts = { t, b } }
  end)
  -- 5.0.751: name at the left, the picked one at the right, on one line like every other setting (under each other only when it is narrow)
  local one = self.w >= 210; local bw = one and math.min(190, math.floor(self.w * .55)) or (self.w - 4)
  at(o.t, 6, self.y + (one and 5 or 0)); o.t:SetText(label); o.t:SetTextColor(ns.Theme.C(one and "text" or "dim")); o.t:Show()
  local cur = tostring(value); for _, ch in ipairs(choices) do if ch[1] == value then cur = tostring(ch[2] or ch[1]); if ch[3] then cur = "|T" .. ch[3] .. ":14|t " .. cur end end end
  o.b:SetWidth(bw); at(o.b, one and (self.w - bw - 4) or 0, self.y + (one and 1 or 16)); o.b:SetLabel(cur .. "  |cff9a9ab0v|r")
  o.b:SetScript("OnClick", function(s) if DD and DD.pop:IsShown() then ddClose() else ddOpen(s, label, value, choices, onChange) end end)
  if tip then W.Tip(o.b, label, tip) end
  o.b:Show()
  self.y = self.y + (one and RS() + 2 or 42)
end
function V:Button(label, fn, tip, w)
  local x, y = cell(self)
  local o = take(self, "button", function() local b = W.Button(self.parent, "", nil, self.cw, 20); return { b = b, parts = { b } } end)
  o.b:SetWidth(w or self.cw); at(o.b, x, y); o.b.noIcon = self.plain; o.b:SetLabel(label); o.b:SetScript("OnClick", fn)
  o.b:SetScript("OnEnter", function(s) s.hot = true; s.paint(s, true); if tip and GameTooltip then GameTooltip:SetOwner(s, "ANCHOR_RIGHT"); GameTooltip:SetText(label); GameTooltip:AddLine(tip, 1, 1, 1, true); GameTooltip:Show() end end)
  o.b:SetScript("OnLeave", function(s) s.hot = nil; s.paint(s, false); if GameTooltip then GameTooltip:Hide() end end)
  o.b:Show()
end
-- an icon with text beside it (names beside icons, in columns)
function V:Icon(texture, size, text, tip)
  local x, y = cell(self)
  local o = take(self, "icon", function()
    local f = CreateFrame("Frame", nil, self.parent); f:EnableMouse(true)
    f.tex = f:CreateTexture(nil, "ARTWORK"); f.fs = W.text(f, "GameFontHighlightSmall", "text"); f.fs:SetJustifyH("LEFT")
    return { f = f, parts = { f } }
  end)
  local f = o.f; size = size or 20; f:SetSize(self.cw, size + 2); at(f, x, y)
  f.tex:ClearAllPoints(); f.tex:SetPoint("LEFT", 0, 0); f.tex:SetSize(size, size); f.tex:SetTexture(texture)
  f.fs:ClearAllPoints(); f.fs:SetPoint("LEFT", size + 6, 0); f.fs:SetWidth(self.cw - size - 8); f.fs:SetText(text or "")
  f:SetScript("OnEnter", function(s) if tip and GameTooltip then GameTooltip:SetOwner(s, "ANCHOR_RIGHT"); GameTooltip:SetText(text or ""); GameTooltip:AddLine(tip, 1, 1, 1, true); GameTooltip:Show() end end)
  f:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
  f:Show()
end
-- a text box: Enter or leaving the box saves, Escape puts the old text back
function V:Input(label, value, onChange, tip)
  newRow(self)      -- the label sits on its own line above the box (a long label used to wrap over the row below), the box takes the full width
  local o = take(self, "input", function()
    local t = W.text(self.parent, "GameFontHighlightSmall", "dim"); t:SetWordWrap(false); t:SetJustifyH("LEFT")
    local e = CreateFrame("EditBox", nil, self.parent); e:SetAutoFocus(false); e:SetFontObject("GameFontHighlightSmall"); e:SetTextInsets(4, 4, 0, 0); e:SetHeight(20)
    e.edge = W.fill(e, "BACKGROUND", "line"); e.edge:SetPoint("TOPLEFT", -1, 1); e.edge:SetPoint("BOTTOMRIGHT", 1, -1)      -- a 1px outline so the box reads as a field
    e.bg = W.fill(e, "BACKGROUND", "inset"); e.bg:SetAllPoints(); e.bg:SetDrawLayer("BACKGROUND", 1)
    return { t = t, e = e, parts = { t, e } }
  end)
  local e, y = o.e, self.y
  o.t:ClearAllPoints(); o.t:SetPoint("TOPLEFT", 2 + PX, -(y + 2)); o.t:SetWidth(self.cw - 4); o.t:SetText(label); o.t:Show()
  e:SetWidth(self.cw - 4); at(e, 2, y + 16); e:SetText(tostring(value or "")); e.old = tostring(value or "")
  if not e.focusSet then e.focusSet = true; e:HookScript("OnEditFocusGained", function(s) s.edge:SetColorTexture(ns.Theme.C("accent")) end); e:HookScript("OnEditFocusLost", function(s) s.edge:SetColorTexture(ns.Theme.C("line")) end) end
  e:SetScript("OnEnterPressed", function(s) s:ClearFocus(); onChange(s:GetText()) end)
  e:SetScript("OnEditFocusLost", function(s) local t = s:GetText(); if t ~= s.old then s.old = t; onChange(t) end end)
  e:SetScript("OnEscapePressed", function(s) s:SetText(s.old); s:ClearFocus() end)
  if tip then W.Tip(e, label, tip) end
  e:Show(); o.t:Show()
  self.y = self.y + 40
end
-- a colour swatch that opens the game's colour picker; onChange(r, g, b)
function V:Color(label, rgb, onChange, tip)
  local x, y = cell(self)
  local o = take(self, "color", function()
    local b = W.Button(self.parent, "", nil, self.cw, 20)
    b.sw = b:CreateTexture(nil, "OVERLAY"); b.sw:SetSize(24, 12); b.sw:SetPoint("RIGHT", -6, 0)
    return { b = b, parts = { b } }
  end)
  rgb = type(rgb) == "table" and rgb or { 1, 1, 1 }
  o.b:SetWidth(self.cw); at(o.b, x, y); o.b.noIcon = true; o.b:SetLabel(label); o.b.sw:SetColorTexture(rgb[1] or 1, rgb[2] or 1, rgb[3] or 1, 1)
  o.b:SetScript("OnClick", function()
    local CP = _G.ColorPickerFrame; if not CP then return end
    local function pick() local r, g, b = CP:GetColorRGB(); if type(r) == "number" then onChange(r, g, b) end end
    if CP.SetupColorPickerAndShow then CP:SetupColorPickerAndShow({ r = rgb[1] or 1, g = rgb[2] or 1, b = rgb[3] or 1, hasOpacity = false, swatchFunc = pick, cancelFunc = function() onChange(rgb[1] or 1, rgb[2] or 1, rgb[3] or 1) end })
    elseif CP.SetColorRGB then CP.func = pick; CP.cancelFunc = function() onChange(rgb[1] or 1, rgb[2] or 1, rgb[3] or 1) end; CP:SetColorRGB(rgb[1] or 1, rgb[2] or 1, rgb[3] or 1); CP:Show() end
  end)
  if tip then W.Tip(o.b, label, tip) end
  o.b:Show()
end
-- a card (Prism mock-up): a panel with a hairline edge, a small coloured chip and a title, a rule under them, and the rows inside. Rows placed until EndCard sit inside it.
-- v:Columns(3): the cards that follow are laid out in that many columns (each goes under the shortest)
function V:Columns(n, gap)
  newRow(self); n = math.max(1, math.floor(n or 1))
  if self.cardO then self:EndCard() end
  if self.colY then for _, y in ipairs(self.colY) do if y > self.y then self.y = y end end end      -- leaving columns: continue under the tallest one (Reset buttons sat on top of the cards)
  if n <= 1 then self.colY, self.colN = nil, 1; return end
  self.colN, self.gap, self.colY = n, gap or 10, {}
  for i = 1, n do self.colY[i] = self.y end
end
function V:Card(title)
  newRow(self)
  if self.cardO then self:EndCard() end
  local cx, colW = 0, self.outerW or self.w
  if self.colY then   -- several columns: the card goes under the shortest one (a masonry flow, like the mock-up's side by side panels)
    local n, gap = self.colN, self.gap or 10
    local c = 1; for i = 2, n do if self.colY[i] < self.colY[c] then c = i end end
    colW = math.floor(((self.outerW or self.w) - (n - 1) * gap) / n); cx = (c - 1) * (colW + gap); self.cardCol = c
    self.y = self.colY[c]
  end
  self.y = self.y + 4
  local o = take(self, "card", function()
    local edge = W.RTex(self.parent, "BACKGROUND", -3, "card", { plus = 1 }); local fill = W.RTex(self.parent, "BACKGROUND", -2, "card")      -- 5.0.751: rounded, like every other card
    local chip = self.parent:CreateTexture(nil, "ARTWORK"); local ln = self.parent:CreateTexture(nil, "ARTWORK")
    local fs = W.text(self.parent, "GameFontNormal", "text")
    local wash = self.parent:CreateTexture(nil, "BACKGROUND", nil, -1)      -- 5.0.773: light in the accent colour behind the card's title
    return { edge = edge, fill = fill, chip = chip, ln = ln, fs = fs, wash = wash, parts = { edge, fill, chip, ln, fs, wash } }
  end)
  local ar, ag, ab = ns.Theme.C("accent")
  self.cardO, self.cardY, self.cardW, self.cardX = o, self.y, colW, cx
  o.chip:ClearAllPoints(); o.chip:SetPoint("TOPLEFT", self.parent, "TOPLEFT", cx + 10, -(self.y + 9)); o.chip:SetSize(3, 12); o.chip:SetColorTexture(ar, ag, ab, 1); o.chip:Show()
  o.fs:ClearAllPoints(); o.fs:SetPoint("TOPLEFT", self.parent, "TOPLEFT", cx + 20, -(self.y + 8)); o.fs:SetText(tostring(title or "")); o.fs:SetTextColor(ar, ag, ab); o.fs:Show()
  o.ln:ClearAllPoints(); o.ln:SetPoint("TOPLEFT", self.parent, "TOPLEFT", cx + 10, -(self.y + 28)); o.ln:SetSize(self.cardW - 20, 2); W.Grad(o.ln, "H", ar, ag, ab, .8, ar, ag, ab, 0); o.ln:Show()
  if o.wash then o.wash:ClearAllPoints(); o.wash:SetPoint("TOPLEFT", self.parent, "TOPLEFT", cx + 4, -(self.y + 3)); o.wash:SetSize(self.cardW - 8, 25); W.Grad(o.wash, "H", ar, ag, ab, .20, ar, ag, ab, 0); o.wash:Show() end
  self.y = self.y + 32
  PX, self.nostripe = cx + 10, true
  self.w = self.cardW - 20
  self.cols = self.w >= 340 and 2 or 1
  self.cw = self.cols == 2 and math.floor((self.w - 8) / 2) or self.w
end
function V:EndCard()
  local o = self.cardO; if not o then return end
  newRow(self)
  local h = self.y + 6 - self.cardY
  local lr, lg, lb = ns.Theme.C("line"); local pr, pg, pb = ns.Theme.C("panel")
  o.edge:ClearAllPoints(); o.edge:SetPoint("TOPLEFT", self.parent, "TOPLEFT", self.cardX, -self.cardY); o.edge:SetSize(self.cardW, h); o.edge:SetColorTexture(lr, lg, lb, .7); o.edge:Show()
  o.fill:ClearAllPoints(); o.fill:SetPoint("TOPLEFT", self.parent, "TOPLEFT", self.cardX + 1, -(self.cardY + 1)); o.fill:SetSize(self.cardW - 2, h - 2); o.fill:SetColorTexture(pr, pg, pb, 1); o.fill:Show()
  self.y = self.y + 6 + 8
  PX, self.nostripe, self.cardO = 0, nil, nil
  if self.colY then self.colY[self.cardCol] = self.y end
  self.w = self.outerW or self.cardW
  self.cols = self.w >= 420 and 2 or 1
  self.cw = self.cols == 2 and math.floor((self.w - 8) / 2) or self.w
end
ns.Mark("UI/View")

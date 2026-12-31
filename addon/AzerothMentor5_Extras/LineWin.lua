-- LineWin: one small list window for the ported pages (Statistics, Coach, Improve, Dungeon journal). Tabs along the top, rows of "label ... value" below, the mouse wheel scrolls,
-- hovering a row shows its details. Headings are rows without a value. Built on ns.Window, so it has Move, options, collapse and never leaves the screen.
local ns = AzerothMentor5NS
local LW = {}
ns.LineWin = LW
local W = ns.Window

-- opt: key, title, w, rows (visible rows), tabs = { { key, label } }, onTab(key), aw (label width), empty (text when there is nothing), foot = { { label, fn } }
function LW.New(opt)
  local ROWS, RH = opt.rows or 16, opt.rh or 22
  local FH, BH = opt.compact and 22 or 28, opt.compact and 18 or 22      -- 5.0.528: opt.compact: a thinner button row at the bottom with smaller buttons
  -- 5.0.607: tabs that do not fit on one line go on a second line at full width (they used to be squeezed until the labels ran into each other)
  local tabH, tabPos = 0, {}
  if opt.tabs then
    local room, x, y = (opt.w or 520) - 30, 0, 0
    for i, t in ipairs(opt.tabs) do
      local tw = math.max(64, #t[2] * 7 + 18) + (t[3] and 22 or 0)
      if x > 0 and x + tw > room then x = 0; y = y + 24 end
      tabPos[i] = { x, y, tw }; x = x + tw + 4
    end
    tabH = y + 28
  end
  local SH = opt.search and 26 or 0; tabH = tabH + SH      -- opt.search = { hint, fn(text), tip }: a search box under the tabs; fn runs on every letter
  if type(opt.banner) == "table" and not opt.headH then opt.headH = 100 end      -- 5.0.783: opt.banner = { icon, noun, tint = {r,g,b}, b = "sub line" }: the window draws its own banner (how many lines, in how many groups)
  local headTop = tabH; tabH = tabH + (opt.headH or 0)      -- 5.0.758: opt.headH: room for a panel of your own between the tabs and the rows (f.headTop says where it starts)
  local f = W.New({ key = opt.key, title = opt.title, w = opt.w or 520, h = (opt.over or 60) + ROWS * RH + (opt.foot and FH or 0) + tabH, resize = opt.resize ~= false })   -- the corner grip makes the list taller: more rows at once
  f.rowsN, f.rowH, f.off, f.list = ROWS, RH, 0, {}
  f.grow = opt.grow   -- opt.grow = fewest rows: the window is as tall as its rows (never fewer than this, never more than opt.rows)
  local top = 0
  if opt.tabs then
    f.tabs = {}
    local x = 0
    local want, widths = 0, {}
    for i, t in ipairs(opt.tabs) do widths[i] = math.max(64, #t[2] * 7 + 18) + (t[3] and 22 or 0); want = want + widths[i] + 4 end      -- t[3]: an icon on the tab
    local room = (opt.w or 520) - 30
    for i, t in ipairs(opt.tabs) do
      local tw = tabPos[i][3]
      local b = W.Button(f.body, t[2], function() f.tab = t[1]; f.off = 0; if opt.onTab then opt.onTab(t[1], f) end end, tw, 20)
      b.key = t[1]; b:SetPoint("TOPLEFT", tabPos[i][1], -tabPos[i][2]); f.tabs[i] = b
      if t[3] then      -- this tab's own picture: the button's automatic icon is switched off (two icons sat on top of each other) and the label starts after the picture
        b.noIcon = true; b.alignLeft = 24
        b.ic = b:CreateTexture(nil, "OVERLAY"); b.ic:SetSize(14, 14); b.ic:SetPoint("LEFT", 6, 0); b.ic:SetTexture(t[3]); b.ic:SetTexCoord(.08, .92, .08, .92)
        if b.place then pcall(b.place, b) end
      end
    end
    f.tab = opt.tabs[1][1]; top = tabH
  end
  if opt.search then
    local e = CreateFrame("EditBox", nil, f.body); f.search = e; e:SetHeight(20); e:SetPoint("TOPLEFT", 2, -(tabH - SH) - 1); e:SetPoint("TOPRIGHT", -4, -(tabH - SH) - 1)
    e:SetAutoFocus(false); e:SetFontObject("ChatFontSmall"); e:SetTextInsets(8, 22, 0, 0); e:SetMaxLetters(40)
    e.edge = W.fill(e, "BACKGROUND", "line"); e.edge:SetPoint("TOPLEFT", -1, 1); e.edge:SetPoint("BOTTOMRIGHT", 1, -1); e.bg = W.fill(e, "BORDER", "inset"); e.bg:SetAllPoints()
    e.hint = e:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); e.hint:SetPoint("LEFT", 8, 0); e.hint:SetText(opt.search[1] or "Search")
    e.x = CreateFrame("Button", nil, e); e.x:SetSize(18, 18); e.x:SetPoint("RIGHT", -2, 0); e.x.t = e.x:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); e.x.t:SetPoint("CENTER"); e.x.t:SetText("x"); e.x:Hide()
    e.x:SetScript("OnClick", function() e:SetText(""); e:ClearFocus() end); W.Tip(e.x, "Clear", "Empties the search box and shows everything again.")
    e:SetScript("OnTextChanged", function(s)
      local t = (s:GetText() or ""):gsub("^%s+", ""):gsub("%s+$", ""); s.hint:SetShown((s:GetText() or "") == ""); s.x:SetShown(t ~= "")
      if t == (f.query or "") then return end
      f.query = t; f.hold = t ~= ""; f.off = 0; opt.search[2](t, f)      -- hold: the window keeps its size while you type, so the box does not move under your hands
    end)
    e:SetScript("OnEscapePressed", function(s) if (s:GetText() or "") ~= "" then s:SetText("") else s:ClearFocus() end end); e:SetScript("OnEnterPressed", e.ClearFocus)
    if opt.search[3] then W.Tip(e, opt.search[1] or "Search", opt.search[3]) end
    top = tabH
  end
  f.headTop = headTop
  if (opt.headH or 0) > 0 and top < tabH then top = tabH end      -- 5.0.772: a window without tabs keeps the room for its panel too
  f.rows = {}
  local aw = opt.aw or 190
  local function makeRow(i)
    local r = CreateFrame("Frame", nil, f.body); r:SetHeight(RH); r:EnableMouse(true)
    r:SetPoint("TOPLEFT", 0, -top - (i - 1) * RH); r:SetPoint("RIGHT", f.body, "RIGHT", -2, 0)
    r.bg = W.fill(r, "BACKGROUND", "btn", 0); r.bg:SetAllPoints()
    r.sel = r:CreateTexture(nil, "BACKGROUND", nil, 2); r.sel:SetAllPoints(); r.sel:Hide()                       -- e.sel (picked) and e.btn (an action row): an accent tint
    r.bar = r:CreateTexture(nil, "ARTWORK"); r.bar:SetPoint("TOPLEFT", 0, 0); r.bar:SetPoint("BOTTOMLEFT", 0, 0); r.bar:SetWidth(3); r.bar:Hide()   -- the picked row's accent edge
    r.hl = r:CreateTexture(nil, "BACKGROUND", nil, 3); r.hl:SetAllPoints(); do local ar, ag, ab = ns.Theme.C("accent"); W.Grad(r.hl, "H", ar, ag, ab, .26, ar, ag, ab, .03) end; r.hl:Hide()      -- 5.0.778: the row under the mouse is washed in the accent colour   -- hover, on rows you can click
    r.icon = r:CreateTexture(nil, "ARTWORK"); r.icon:SetSize(RH > 22 and RH - 6 or 16, RH > 22 and RH - 6 or 16); r.icon:SetPoint("LEFT", 4, 0)
    r.a = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); r.a:SetJustifyH("LEFT"); r.a:SetWordWrap(false)
    r.b = r:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); r.b:SetJustifyH("LEFT"); r.b:SetWordWrap(false)
    r.c = r:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); r.c:SetJustifyH("LEFT"); r.c:SetWordWrap(false)      -- e.c: an optional third column (a comparison: label | yours | theirs)
    -- row dressing (any entry can use it): e.accent = {r,g,b} a coloured edge; e.tint = {r,g,b,a} a wash; e.range = {lo, hi, now, max, {r,g,b}} a level strip with a tick where you are;
    -- e.frac = {0-1, {r,g,b}} a thin fill bar; e.chip = {text, {r,g,b}} a coloured pill on the right
    r.acc = r:CreateTexture(nil, "ARTWORK", nil, 1); r.acc:SetPoint("TOPLEFT", 0, -1); r.acc:SetPoint("BOTTOMLEFT", 0, 1); r.acc:SetWidth(3); r.acc:Hide()
    r.tint = r:CreateTexture(nil, "BACKGROUND", nil, 1); r.tint:SetAllPoints(); r.tint:Hide()
    r.rtrack = r:CreateTexture(nil, "ARTWORK", nil, 1); r.rtrack:SetHeight(4); r.rtrack:Hide()
    r.rfill = r:CreateTexture(nil, "ARTWORK", nil, 2); r.rfill:SetHeight(4); r.rfill:Hide()
    r.rtick = r:CreateTexture(nil, "OVERLAY"); r.rtick:SetSize(2, 10); r.rtick:Hide()
    r.chipbg = r:CreateTexture(nil, "ARTWORK", nil, 3); r.chipbg:SetHeight(16); r.chipbg:Hide()
    r.chip = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); r.chip:Hide()
    r:SetScript("OnEnter", function(s)
      local e = s.e; if e and e.click and s.hl then s.hl:Show() end
      if not (e and GameTooltip) then return end
      GameTooltip:SetOwner(s, "ANCHOR_RIGHT")
      -- 5.0.789: a row for an item shows the game's own item tooltip first, then Mentor's lines under it (it used to need Shift on short rows)
      local shown = false
      if e.link then pcall(GameTooltip.SetHyperlink, GameTooltip, e.link); local n = GameTooltip.NumLines and GameTooltip:NumLines(); shown = type(n) == "number" and n > 0 end
      if not shown then GameTooltip:SetText(tostring((e.tip and e.tip[1]) or e.a or ""), 1, 1, 1) end
      if e.tip then
        local from = (shown and not e.short) and 1 or 2      -- on short rows and plain rows the first line is the name, already the title
        if shown and #e.tip >= from then GameTooltip:AddLine(" ") end
        for j = from, #e.tip do GameTooltip:AddLine(e.tip[j], .8, .85, .95, true) end
      end
      GameTooltip:Show()
    end)
    r:SetScript("OnLeave", function(s) if s.hl then s.hl:Hide() end if GameTooltip then GameTooltip:Hide() end end)
    r:SetScript("OnMouseUp", function(s, btn) local e = s.e; if e and e.click and btn == "LeftButton" then e.click(e) elseif e and e.rclick and btn == "RightButton" then e.rclick(e) end end)
    f.rows[i] = r
    return r
  end
  for i = 1, ROWS do makeRow(i) end
  f.empty = f.body:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); f.empty:SetPoint("TOPLEFT", 8, -top - 8); f.empty:SetWidth((opt.w or 520) - 40); f.empty:SetJustifyH("LEFT"); f.empty:SetText(opt.empty or "Nothing to show yet.")
  f.count = f.body:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); f.count:SetPoint("BOTTOMRIGHT", -4, opt.foot and (FH + 2) or 6)
  if opt.foot then
    local x = 0
    for _, b in ipairs(opt.foot) do local bt = W.Button(f.body, b[1], function() b[2](f) end, opt.compact and math.max(56, #b[1] * 6 + 24) or math.max(80, #b[1] * 7 + 18), BH); bt:SetPoint("BOTTOMLEFT", x, 0); x = x + (opt.compact and math.max(56, #b[1] * 6 + 24) or math.max(80, #b[1] * 7 + 18)) + 4; f.footBtns = f.footBtns or {}; f.footBtns[#f.footBtns + 1] = bt end
  end
  f:EnableMouseWheel(true); f:SetScript("OnMouseWheel", function(s, d) s.off = math.max(0, math.min(s.off - d * 3, math.max(0, #s.list - s.rowsN))); s:Paint() end)
  function f:Set(list, off) self.list = list or {}; if off ~= nil then self.off = off end self:Paint() end
  if type(opt.banner) == "table" then
    local set0 = f.Set
    function f:Set(list, off)
      set0(self, list, off)
      local n, g = 0, 0; for _, e in ipairs(self.list) do if e.head then g = g + 1 elseif not e.empty then n = n + 1 end end
      local bn = opt.banner; local noun = bn.noun or "line"
      local chips = {}; if g > 0 then chips[1] = { "Groups", tostring(g), { .45, .8, 1 }, { "Groups", "How many groups this list is split into." } } end
      pcall(ns.LineWin.Banner, self, { icon = bn.icon, a = n .. " " .. noun .. (n == 1 and "" or (noun:sub(-1) == "y" and "" or "s")), b = type(bn.b) == "function" and bn.b(self) or bn.b or "", chips = chips, tint = bn.tint })
      if noun:sub(-1) == "y" and n ~= 1 and self.lwSpec then self.lwSpec.a = n .. " " .. noun:sub(1, -2) .. "ies"; pcall(ns.LineWin.Banner, self, self.lwSpec) end
    end
  end
  function f:Paint()
    local list = self.list
    local extra = math.floor((ns.Window.cfg(opt.key).extraH or 0) / RH)      -- rows the corner grip added
    if self.grow then
      local vis = math.max(self.grow, math.min(ROWS, #list)); self.rowsN = vis + extra
      local nh = (opt.over or 60) + vis * RH + (opt.foot and FH or 0) + tabH
      if self.hold and self.fullH and self.fullH > nh then nh = self.fullH; self.rowsN = math.floor((nh - (opt.over or 60) - (opt.foot and FH or 0) - tabH) / RH) + extra end
      if self.fullH ~= nh then self.fullH = nh; if self.Apply then self:Apply() end end
    else self.rowsN = ROWS + extra end
    if opt.fit then      -- opt.fit: the label column and the window are as wide as their text (no big gaps); the ... options' Auto-fit switch still turns the window part off
      if not self.meas then
        self.meas = self.body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); self.meas:Hide(); self.measB = self.body:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); self.measB:Hide()
        self.fitW = function(s) return s.fitWidth end
      end
      local mA, mB, mH = 60, 0, 0
      for _, e in ipairs(list) do
        local x = (e.icon and (RH > 22 and RH + 2 or 24)) or 6
        if e.head then self.meas:SetText(e.a or ""); mH = math.max(mH, x + (tonumber(self.meas:GetStringWidth()) or 0) + 8)
        else
          self.meas:SetText(e.a or ""); mA = math.max(mA, x + (tonumber(self.meas:GetStringWidth()) or 0) + 12)
          if e.b then self.measB:SetText(e.b); mB = math.max(mB, tonumber(self.measB:GetStringWidth()) or 0) end
        end
      end
      if self.hold and self.aw then mA = math.max(mA, self.aw) end
      self.aw = math.ceil(mA)
      local total = math.max(self.aw + 8 + math.ceil(mB) + 8, mH, opt.minW or 260) + 36
      if self.hold and self.fitWidth then total = math.max(total, self.fitWidth) end
      if self.fitWidth ~= total then self.fitWidth = total; if self.Apply and not self.fitBusy then self.fitBusy = true; pcall(self.Apply, self); self.fitBusy = nil end end
    end
    for i = #self.rows + 1, self.rowsN do makeRow(i) end
    self.off = math.max(0, math.min(self.off, math.max(0, #list - self.rowsN)))
    if self.tabs then for _, b in ipairs(self.tabs) do b:SetSelected(b.key == self.tab) end end
    for i = 1, self.rowsN do
      local r, e = self.rows[i], list[self.off + i]
      r.e = e
      if r.ics then for _, ib in ipairs(r.ics) do ib:Hide() end end
      if e and e.icons and #e.icons > 0 then      -- 5.0.607: e.icons = { { tex, link }, ... }: small item pictures after the row's text, as many as the row has room for; hover one for its tooltip
        r.ics = r.ics or {}
        local sz = RH > 22 and RH - 10 or 14
        local bl = e.b and #(tostring(e.b):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", "  ")) or 0      -- 5.0.616: colour codes are not width (a row of class-coloured names lost its icons)
        local left = (self.aw or aw) + 8 + (e.b and (bl * 6 + 14) or 0)
        local room = (tonumber(r:GetWidth()) or 300) - left - 6 - (e.chip and 96 or 0)
        local n = math.max(0, math.min(#e.icons, 24, math.floor(room / (sz + 2))))
        for k = 1, n do
          local ib = r.ics[k]
          if not ib then
            ib = CreateFrame("Button", nil, r); r.ics[k] = ib
            ib.t = ib:CreateTexture(nil, "ARTWORK"); ib.t:SetAllPoints(); ib.t:SetTexCoord(.07, .93, .07, .93)
            ib:SetScript("OnEnter", function(s2) if GameTooltip and s2.link then GameTooltip:SetOwner(s2, "ANCHOR_RIGHT"); pcall(GameTooltip.SetHyperlink, GameTooltip, s2.link); GameTooltip:Show() end end)
            ib:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
            ib:SetScript("OnClick", function(s2) local re = s2:GetParent().e; if re and re.click then re.click() end end)
          end
          ib:SetSize(sz, sz); ib:ClearAllPoints(); ib:SetPoint("LEFT", left + (k - 1) * (sz + 2), 0)
          ib.t:SetTexture(e.icons[k][1] or "Interface\\Icons\\INV_Misc_QuestionMark"); ib.link = e.icons[k][2]; ib:Show()
        end
      end
      if e then
        r:Show()
        r.icon:SetShown(e.icon ~= nil); if e.icon then r.icon:SetTexture(e.icon) end
        -- e.npc: the game draws that creature's head over the icon (the icon stays as the fallback)
        local shown = false
        if e.npc and not e.head and _G.CreateFrame then
          local m = r.model
          if not m then local ok, mm = pcall(CreateFrame, "PlayerModel", nil, r); if ok and type(mm) == "table" and mm.SetCreature then m = mm; m:EnableMouse(false); r.model = m end end
          if m then m:ClearAllPoints(); m:SetPoint("LEFT", 4, 0); m:SetSize(RH - 6, RH - 6); shown = pcall(m.SetCreature, m, e.npc); if shown and m.SetPortraitZoom then pcall(m.SetPortraitZoom, m, 1) end end
        end
        if r.model then r.model:SetShown(shown) end
        local x = (e.icon and (RH > 22 and RH + 2 or 24)) or (e.head and 9 or 6)
        r.a:ClearAllPoints(); r.a:SetPoint("LEFT", x, 0)
        -- 5.0.761 row dressing: e.right = the value sits on the right edge; e.meter = { 0-1, {r,g,b} } a soft bar behind the row, as long as its share
        r.b:SetJustifyH((e.right and not e.head) and "RIGHT" or "LEFT")
        if e.meter and not e.head then
          if not r.meter then r.meter = r:CreateTexture(nil, "BACKGROUND", nil, 1); r.meter:SetPoint("TOPLEFT", 0, -1); r.meter:SetPoint("BOTTOMLEFT", 0, 1) end
          local mc = e.meter[2] or { 1, .82, .3 }
          r.meter:SetWidth(math.max(2, (tonumber(r:GetWidth()) or 400) * math.max(0, math.min(1, tonumber(e.meter[1]) or 0)))); W.Grad(r.meter, "H", mc[1], mc[2], mc[3], .04, mc[1], mc[2], mc[3], .30); r.meter:Show()
        elseif r.meter then r.meter:Hide() end
        -- 5.0.766: a heading in any list window sits on a rule in the accent colour that fades out to the right
        if e.head then
          if not r.hrule then r.hrule = r:CreateTexture(nil, "BORDER"); r.hrule:SetHeight(2); r.hrule:SetPoint("BOTTOMLEFT", 2, 0); r.hrule:SetPoint("BOTTOMRIGHT", -2, 0) end
          local hr, hg, hb = ns.Theme.C("accent")
          -- 5.0.798 look: the heading is a band in its own colour (a red "Inventory full", an orange "Left behind", the accent otherwise): a solid bar on the left, a wash that fades right, a thin rule under it
          local cr, cg, cb = tostring(e.a or ""):match("^|cff(%x%x)(%x%x)(%x%x)")
          if cr then hr, hg, hb = tonumber(cr, 16) / 255, tonumber(cg, 16) / 255, tonumber(cb, 16) / 255 end
          r.hrule:SetHeight(1); W.Grad(r.hrule, "H", hr, hg, hb, .7, hr, hg, hb, 0); r.hrule:Show()
          if not r.hband then
            r.hband = r:CreateTexture(nil, "BACKGROUND", nil, 2); r.hband:SetPoint("TOPLEFT", 0, -1); r.hband:SetPoint("BOTTOMRIGHT", 0, 1)
            r.hbar = r:CreateTexture(nil, "BORDER", nil, 1); r.hbar:SetPoint("TOPLEFT", 0, -1); r.hbar:SetPoint("BOTTOMLEFT", 0, 1); r.hbar:SetWidth(3)
          end
          W.Grad(r.hband, "H", hr, hg, hb, .26, hr, hg, hb, 0); r.hband:Show(); r.hbar:SetColorTexture(hr, hg, hb, .95); r.hbar:Show()
        else
          if r.hrule then r.hrule:Hide() end
          if r.hband then r.hband:Hide(); r.hbar:Hide() end
        end
        if e.head then
          r.a:SetWidth((e.c or e.b) and ((self.aw or aw) - x + 6) or ((tonumber(r:GetWidth()) or 300) - x - 4)); r.a:SetText("|cffffd24d" .. (e.a or "") .. "|r"); r.bg:SetAlpha(.12)
          if e.c then
            local bw = e.bw or 130
            r.b:ClearAllPoints(); r.b:SetPoint("LEFT", (self.aw or aw) + 8, 0); r.b:SetWidth(bw); r.b:SetText(e.b or "")
            r.c:ClearAllPoints(); r.c:SetPoint("LEFT", (self.aw or aw) + 16 + bw, 0); r.c:SetPoint("RIGHT", -4, 0); r.c:SetText(e.c)
          elseif e.b then r.b:ClearAllPoints(); r.b:SetPoint("LEFT", (self.aw or aw) + 8, 0); r.b:SetPoint("RIGHT", -4, 0); r.b:SetText(e.b); r.c:SetText("")      -- a heading with one value (the Planner's total) showed the heading alone
          else r.b:SetText(""); r.c:SetText("") end
        else
          r.a:SetWidth(e.b and ((self.aw or aw) - x + 6) or ((tonumber(r:GetWidth()) or 300) - x - 4)); r.a:SetText(e.btn and ("|cffe6d089" .. (e.a or "") .. "|r") or (e.a or ""))
          r.b:ClearAllPoints(); r.b:SetPoint("LEFT", (self.aw or aw) + 8, 0)
          if e.c then
            local bw = e.bw or 130
            r.b:SetWidth(bw); r.c:ClearAllPoints(); r.c:SetPoint("LEFT", (self.aw or aw) + 16 + bw, 0); r.c:SetPoint("RIGHT", -4, 0); r.c:SetText(e.c)
          else r.b:SetPoint("RIGHT", -4, 0); r.c:SetText("") end
          r.b:SetText(e.b or "")
          r.bg:SetAlpha((i % 2 == 0) and .05 or 0)
        end
        do      -- row dressing
          local rw = tonumber(r:GetWidth()) or 300
          if e.accent then r.acc:SetColorTexture(e.accent[1], e.accent[2], e.accent[3], 1); r.acc:Show() else r.acc:Hide() end
          if e.tint then r.tint:SetColorTexture(e.tint[1], e.tint[2], e.tint[3], e.tint[4] or .12); r.tint:Show() else r.tint:Hide() end
          local lineY = 0
          if e.range or e.frac then lineY = 3; r.a:ClearAllPoints(); r.a:SetPoint("LEFT", x, 3); r.b:ClearAllPoints(); r.b:SetPoint("LEFT", (self.aw or aw) + 8, 3) end
          if e.range then
            local lo, hi, now, mx, col = e.range[1], e.range[2], e.range[3], e.range[4] or 60, e.range[5] or { .25, .85, .35 }
            local x0, w = x, math.max(40, rw - x - 10)
            r.rtrack:ClearAllPoints(); r.rtrack:SetPoint("BOTTOMLEFT", x0, 4); r.rtrack:SetWidth(w); r.rtrack:SetColorTexture(1, 1, 1, .10); r.rtrack:Show()
            local fl, fr = (math.max(1, lo) - 1) / (mx - 1) * w, (math.min(mx, hi) - 1) / (mx - 1) * w
            r.rfill:ClearAllPoints(); r.rfill:SetPoint("BOTTOMLEFT", x0 + fl, 4); r.rfill:SetWidth(math.max(3, fr - fl)); r.rfill:SetColorTexture(col[1], col[2], col[3], .9); r.rfill:Show()
            r.rtick:ClearAllPoints(); r.rtick:SetPoint("BOTTOMLEFT", x0 + (math.min(mx, math.max(1, now)) - 1) / (mx - 1) * w - 1, 1); r.rtick:SetColorTexture(1, 1, 1, 1); r.rtick:Show()
          elseif e.frac then
            local fr, col = math.max(0, math.min(1, e.frac[1] or 0)), e.frac[2] or { .25, .85, .35 }
            local x0, w = x, math.max(40, rw - x - 10)
            r.rtrack:ClearAllPoints(); r.rtrack:SetPoint("BOTTOMLEFT", x0, 4); r.rtrack:SetWidth(w); r.rtrack:SetColorTexture(1, 1, 1, .10); r.rtrack:Show()
            r.rfill:ClearAllPoints(); r.rfill:SetPoint("BOTTOMLEFT", x0, 4); r.rfill:SetWidth(math.max(2, w * fr)); r.rfill:SetColorTexture(col[1], col[2], col[3], .9); r.rfill:Show(); r.rtick:Hide()
          else r.rtrack:Hide(); r.rfill:Hide(); r.rtick:Hide() end
          if e.chip then
            local col = e.chip[2] or { .3, .8, .4 }
            r.chip:ClearAllPoints(); r.chip:SetText(e.chip[1]); r.chip:SetTextColor(1, 1, 1); r.chip:Show()
            local cw = (tonumber(r.chip:GetStringWidth()) or 40) + 14
            r.chipbg:ClearAllPoints(); r.chipbg:SetPoint("RIGHT", -6, lineY); r.chipbg:SetWidth(cw); r.chipbg:SetColorTexture(col[1] * .55, col[2] * .55, col[3] * .55, .95); r.chipbg:Show()
            r.chip:SetPoint("CENTER", r.chipbg, "CENTER", 0, 0)
            if not e.c then r.b:ClearAllPoints(); r.b:SetPoint("LEFT", (self.aw or aw) + 8, lineY); r.b:SetPoint("RIGHT", -(cw + 14), 0) end
          else r.chip:Hide(); r.chipbg:Hide() end
        end
        do
          local ar, ag, ab = 1, .8, .3; if ns.Theme and ns.Theme.C then local a1, a2, a3 = ns.Theme.C("accent"); if a1 then ar, ag, ab = a1, a2, a3 end end
          if e.sel then r.sel:SetColorTexture(ar, ag, ab, .22); r.sel:Show(); r.bar:SetColorTexture(ar, ag, ab, 1); r.bar:Show()
          elseif e.btn then r.sel:SetColorTexture(ar, ag, ab, .12); r.sel:Show(); r.bar:Hide()
          else r.sel:Hide(); r.bar:Hide() end
          if r.hl then r.hl:Hide() end
        end
      else r:Hide() end
    end
    for i = self.rowsN + 1, #self.rows do local r = self.rows[i]; r.e = nil; r:Hide() end   -- rows past the visible count used to stay up from an earlier, longer list and covered the foot buttons
    self.empty:SetShown(#list == 0)
    self.count:SetText(#list > self.rowsN and ("%d-%d of %d"):format(self.off + 1, math.min(#list, self.off + self.rowsN), #list) or "")
  end
  f.OnResize = function(s) s:Paint() end
  return f
end
-- 5.0.780: a banner on top of a list window (the window was made with headH = 100): one call from its paint function.
-- spec = { icon, a, b, chips = { { label, value, {r,g,b}, { tipTitle, tipText } } }, bar, barl, barr, tint }
function ns.LineWin.Banner(win, spec)
  if not (win and win.body and type(spec) == "table") then return end
  if not ns.PageList and ns.Load then pcall(ns.Load, "ui") end
  local PLs = ns.PageList; if not (PLs and PLs.Hero) then return end
  local hh = win.lwHero; if not hh then hh = CreateFrame("Frame", nil, win.body); win.lwHero = hh
    win:HookScript("OnSizeChanged", function(s2) if s2.lwSpec and not s2.lwBusy then s2.lwBusy = true; pcall(ns.LineWin.Banner, s2, s2.lwSpec); s2.lwBusy = nil end end) end      -- a window that fits itself to its lines takes its banner along
  win.lwSpec = spec
  local w = math.max(300, (tonumber(win:GetWidth()) or 500) - 16)
  hh:ClearAllPoints(); hh:SetPoint("TOPLEFT", 4, -(win.headTop or 0) - 2); hh:SetSize(w, 94); hh:Show()
  pcall(PLs.Hero, hh, spec, w, spec.tint)
end
-- 5.0.782: how many lines and groups a list holds (for a banner)
function ns.LineWin.Count(list)
  local n, g = 0, 0
  for _, e in ipairs(list or {}) do if e.head then g = g + 1 elseif not e.empty and e.b ~= nil then n = n + 1 end end
  return n, g
end
ns.Mark("Extras/LineWin")

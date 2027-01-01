-- Core/Look: the Look window. Pick a theme (flat choices with their colours, names beside them, in columns) and an accent colour,
-- and see the result at once in the preview below and in every open window. Saved in AzerothMentor5DB.look.
local ns = AzerothMentor5NS   -- shared with the core add-on (a companion gets its own private table otherwise)
local L = {}
ns.Look = L
local tg, cur      -- helpers defined below; the window code above them uses them, so they are declared first

function L.Show()
  local f = L.win
  local W, T = ns.Window, ns.Theme
  if not f then
    f = W.New({ key = "look", title = "Azeroth Mentor 5 - Look", w = 600, h = 624, y = 20 })
    local body = f.body
    f.h1 = W.text(body, "GameFontNormal", "accent"); f.h1:SetPoint("TOPLEFT", 0, 0); f.h1:SetText("Theme")
    f.cards = {}
    local cols, cw, ch = 4, 144, 52
    for i, th in ipairs(T.themes) do
      local b = CreateFrame("Button", nil, body); b:SetSize(cw, ch)
      b:SetPoint("TOPLEFT", ((i - 1) % cols) * (cw + 4), -20 - math.floor((i - 1) / cols) * (ch + 4))
      b.sel = b:CreateTexture(nil, "BACKGROUND"); b.sel:SetPoint("TOPLEFT", -2, 2); b.sel:SetPoint("BOTTOMRIGHT", 2, -2)
      T.Watch(b.sel, function(t) local r, g, bl = T.C("accent"); t:SetColorTexture(r, g, bl, 1) end)
      b.bg = b:CreateTexture(nil, "BORDER"); b.bg:SetAllPoints(); b.bg:SetColorTexture(T.C("bg", th.key))
      -- the theme's own colours as a strip: panel, button, line, accent
      local keys = { "panel", "btn", "line", "head" }
      for j, k in ipairs(keys) do
        local sw = b:CreateTexture(nil, "ARTWORK"); sw:SetSize(16, 16); sw:SetPoint("TOPLEFT", 6 + (j - 1) * 19, -6)
        T.Watch(sw, function(t) t:SetColorTexture(T.C(k, th.key)) end)
      end
      b.name = b:CreateFontString(nil, "OVERLAY", "GameFontNormal"); b.name:SetPoint("BOTTOMLEFT", 6, 6); b.name:SetText(th.label)
      b.name:SetTextColor(T.C("text", th.key))
      b:SetScript("OnClick", function() T.SetTheme(th.key); L.Paint() end)
      b:SetScript("OnEnter", function(s) if GameTooltip then GameTooltip:SetOwner(s, "ANCHOR_RIGHT"); GameTooltip:SetText(th.label); GameTooltip:AddLine(th.note or "", 1, 1, 1, true); GameTooltip:Show() end end)
      b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
      b.key = th.key; f.cards[i] = b
    end
    local ay = -20 - math.ceil(#T.themes / cols) * (ch + 4) - 10
    f.h2 = W.text(body, "GameFontNormal", "accent"); f.h2:SetPoint("TOPLEFT", 0, ay); f.h2:SetText("Accent colour")
    f.acc = {}
    for i, a in ipairs(T.accents) do
      local step = math.min(56, math.floor(584 / math.max(1, #T.accents)))      -- every colour fits on one row (beta455 added "Theme")
      local b = CreateFrame("Button", nil, body); b:SetSize(step - 4, 26); b:SetPoint("TOPLEFT", (i - 1) * step, ay - 20)
      b.sel = b:CreateTexture(nil, "BACKGROUND"); b.sel:SetPoint("TOPLEFT", -2, 2); b.sel:SetPoint("BOTTOMRIGHT", 2, -2); b.sel:SetColorTexture(1, 1, 1, 1)
      b.sw = b:CreateTexture(nil, "ARTWORK"); b.sw:SetAllPoints()
      T.Watch(b.sw, function(t) local c = T.AccentRGB(a.key); t:SetColorTexture(c[1], c[2], c[3], 1) end)
      b.t = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); b.t:SetPoint("CENTER"); b.t:SetText(a.key == "class" and "Class" or (a.key == "theme" and "Theme" or ""))
      b.t:SetTextColor(0, 0, 0)
      b:SetScript("OnClick", function() T.SetAccent(a.key); L.Paint() end)
      b:SetScript("OnEnter", function(s) if GameTooltip then GameTooltip:SetOwner(s, "ANCHOR_RIGHT"); GameTooltip:SetText(a.label); GameTooltip:Show() end end)
      b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
      b.key = a.key; f.acc[i] = b
    end
    -- live preview: a small window drawn with the real theme colours
    local py = ay - 66
    f.h3 = W.text(body, "GameFontNormal", "accent"); f.h3:SetPoint("TOPLEFT", 0, py); f.h3:SetText("Preview")
    local pv = CreateFrame("Frame", nil, body); pv:SetSize(584, 120); pv:SetPoint("TOPLEFT", 0, py - 20)
    pv.bg = W.fill(pv, "BACKGROUND", "bg"); pv.bg:SetAllPoints()
    pv.head = CreateFrame("Frame", nil, pv); pv.head:SetPoint("TOPLEFT"); pv.head:SetPoint("TOPRIGHT"); pv.head:SetHeight(22)
    pv.hbg = W.fill(pv.head, "BACKGROUND", "head"); pv.hbg:SetAllPoints()
    pv.ht = W.text(pv.head, "GameFontNormal", "text"); pv.ht:SetPoint("LEFT", 8, 0); pv.ht:SetText("Azeroth Mentor")
    pv.panel = CreateFrame("Frame", nil, pv); pv.panel:SetPoint("TOPLEFT", 8, -30); pv.panel:SetSize(300, 82)
    pv.pbg = W.fill(pv.panel, "BACKGROUND", "panel"); pv.pbg:SetAllPoints()
    pv.t1 = W.text(pv.panel, "GameFontNormal", "accent"); pv.t1:SetPoint("TOPLEFT", 8, -8); pv.t1:SetText("Next steps")
    pv.t2 = W.text(pv.panel, "GameFontHighlightSmall", "text"); pv.t2:SetPoint("TOPLEFT", 8, -28); pv.t2:SetText("A class quest and a zone for your level.")
    pv.t3 = W.text(pv.panel, "GameFontHighlightSmall", "dim"); pv.t3:SetPoint("TOPLEFT", 8, -46); pv.t3:SetText("Smaller, dimmer information.")
    pv.b1 = W.Button(pv, "Button", nil, 90, 22); pv.b1:SetPoint("TOPLEFT", 320, -34)
    pv.b2 = W.Button(pv, "Selected", nil, 90, 22); pv.b2:SetPoint("TOPLEFT", 320, -62); pv.b2:SetSelected(true)
    pv.b3 = W.Button(pv, "Works", nil, 90, 22); pv.b3:SetPoint("TOPLEFT", 320, -90); pv.b3:SetColor({ .25, .6, .3 })
    -- a sample Mentor tooltip: follows the Panel, Edge and Opacity choices below
    pv.tf = CreateFrame("Frame", nil, pv); pv.tf:SetSize(146, 84); pv.tf:SetPoint("TOPLEFT", 430, -30)
    pv.te = pv.tf:CreateTexture(nil, "BACKGROUND"); pv.te:SetAllPoints(); pv.tb = pv.tf:CreateTexture(nil, "BORDER"); pv.tb:SetPoint("TOPLEFT", 1, -1); pv.tb:SetPoint("BOTTOMRIGHT", -1, 1)
    pv.t1x = pv.tf:CreateFontString(nil, "OVERLAY", "GameFontNormal"); pv.t1x:SetPoint("TOPLEFT", 8, -8); pv.t1x:SetText("Boar Matron")
    pv.t2x = pv.tf:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); pv.t2x:SetPoint("TOPLEFT", 8, -28); pv.t2x:SetText("Level 12 Beast")
    pv.t3x = pv.tf:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); pv.t3x:SetPoint("TOPLEFT", 8, -46); pv.t3x:SetText("Worth 12s 40c a kill")
    f.pv = pv
    f.hint = W.text(body, "GameFontDisableSmall", "dim"); f.hint:SetPoint("BOTTOMLEFT", 0, 0)
    f.hint:SetText("Every open window changes as you click. Your choice is saved.")
    f.ihd = W.text(body, "GameFontNormal", "accent"); f.ihd:SetPoint("BOTTOMLEFT", 0, 22); f.ihd:SetText("Icons")
    f.ib = {}
    for i, o in ipairs({ { "line", "Line icons" }, { "game", "Game icons" } }) do
      local b = W.Button(body, o[2], function() L.SetIconStyle(o[1]) end, 110, 22); b.key = o[1]; f.ib[i] = b
      b:SetPoint("BOTTOMLEFT", 76 + (i - 1) * 116, 18)
      W.Tip(b, o[2], o[1] == "line" and "Thin line-art icons in your accent colours." or "The game's own icons.", "ANCHOR_TOP")
    end
    -- the lower rows are laid out from their real label widths (Prism fonts are wider): a label on the left, buttons as wide as their text,
    -- never past the right edge (a row that would not fit wraps). Every row is one word and flat choices; a lit button is on.
    local BW = 584
    local function row(list, x0, y, gapAfter)
      local x = x0
      for i, b in ipairs(list) do
        local w = W.FitButton(b, b.minW or 48, 18) or b:GetWidth()
        if x > x0 and x + w > BW then x = x0; y = y + 26 end
        b:ClearAllPoints(); b:SetPoint("BOTTOMLEFT", x, y); if b.place then pcall(b.place, b) end; x = x + w + ((gapAfter and gapAfter[i]) and 14 or 4)
      end
      return x, y
    end
    local function mk(label, tipTitle, tipText, fn, minW)
      local b = W.Button(body, label, fn, 64, 22); b.noIcon = true; b.minW = minW or 48
      W.Tip(b, tipTitle or label, tipText or "", "ANCHOR_TOP"); return b
    end
    local y = 50
    f.thd = W.text(body, "GameFontNormal", "accent"); f.thd:SetPoint("BOTTOMLEFT", 0, y + 4); f.thd:SetText("Tooltips")
    f.tb = {}
    for i, o in ipairs({
      { "tip", "toggle", "Panel", "Mentor tooltips use your theme: a flat panel colour and a thin edge. Off keeps the game's own look." },
      { "tipI", "toggle", "Item", "Item tooltips (bags, bank, vendors) use your theme too: a solid flat panel instead of the game's see-through one. Off keeps the game's own look." },
      { "tipU", "toggle", "Mob", "Creature, spell and object tooltips (mobs, nodes, chests, fishing pools) use your theme too. Off keeps the game's own look." },
      { "tipB", "accent", "Accent", "The thin edge around Mentor tooltips follows your accent colour." },
      { "tipB", "line", "Line", "The thin edge uses the theme's line colour." },
      { "tipB", "off", "None", "No edge around Mentor tooltips." },
      { "tipA", -1, "-", "Less see-through is more; this makes Mentor tooltips more see-through (down to 50%)." },
      { "tipA", 1, "+", "Make Mentor tooltips less see-through (up to 100%)." } }) do
      local b = mk(o[3], o[3], o[4], function() if o[2] == "toggle" then L.SetTip(o[1], (tg(o[1], "theme") == "theme") and "game" or "theme") else L.SetTip(o[1], o[2]) end end, o[1] == "tipA" and 26 or 52)
      b.k, b.v = o[1], o[2]; f.tb[i] = b
    end
    local tx, ty = row(f.tb, 76, y, { [3] = true, [6] = true })
    f.tpct = W.text(body, "GameFontHighlightSmall", "dim"); f.tpct:SetPoint("BOTTOMLEFT", tx + 4, ty + 4)
    y = ty + 30
    f.ehd = W.text(body, "GameFontNormal", "accent"); f.ehd:SetPoint("BOTTOMLEFT", 0, y + 4); f.ehd:SetText("Effects")
    f.sb = {}
    for i, o in ipairs({
      { "fade", "Fade", "A short fade when a window opens. Run by the game's own animation, nothing runs while idle." },
      { "nostripe", "Stripes", "A faint tint on every other row of long lists, so they are easier to scan." },
      { "plain", "Tidy", "Tidy text: long text is laid out as a page (headings, steps, label and value, short lines) and Mentor tooltips are cleaned up the same way. Off shows the text exactly as written." } }) do
      local b = mk(o[2], o[2], o[3], function() L.SetOpt(o[1], cur(o[1]) == true and "" or true) end, 56); b.k = o[1]; f.sb[i] = b
    end
    local _, ey = row(f.sb, 76, y)
    y = ey + 30
    f.zhd = W.text(body, "GameFontNormal", "accent"); f.zhd:SetPoint("BOTTOMLEFT", 0, y + 4); f.zhd:SetText("Size")
    f.zb = {}
    for v = 70, 150, 10 do
      local b = mk(tostring(v), "Text size", "Make Mentor's text " .. v .. "% of its normal size. Every open window changes at once.", function() L.SetSize(v - (tonumber(tg("tsize", 100)) or 100)) end, 34); b.v = v; f.zb[#f.zb + 1] = b
    end
    local _, zy = row(f.zb, 76, y)
    y = zy + 30
    f.shd = W.text(body, "GameFontNormal", "accent"); f.shd:SetPoint("BOTTOMLEFT", 0, y + 4); f.shd:SetText("Font")
    f.fontBtns = {}
    for _, o in ipairs({ { "", "Game" }, { "Fonts\\ARIALN.TTF", "Narrow" }, { "Fonts\\2002.TTF", "Clean" }, { "Fonts\\MORPHEUS.TTF", "Serif" }, { "Fonts\\SKURRI.TTF", "Skurri" }, { "Interface\\AddOns\\AzerothMentor5\\Media\\Fonts\\NunitoSans-Regular.ttf", "Nunito" }, { "Interface\\AddOns\\AzerothMentor5\\Media\\Fonts\\Outfit-SemiBold.ttf", "Outfit" } }) do
      local b = mk(o[2], "Font", "The font Mentor text uses (" .. o[2] .. "). New text picks it up at once.", function() L.SetOpt("font", o[1]) end, 54); b.v = o[1]; f.fontBtns[#f.fontBtns + 1] = b
      if o[1] ~= "" then pcall(b.text.SetFont, b.text, o[1], 11, "") end
    end
    do local lsm = _G.LibStub and _G.LibStub.GetLibrary and _G.LibStub:GetLibrary("LibSharedMedia-3.0", true)
      if lsm then local m = mk("More", "More fonts", "Every font from LibSharedMedia that another addon brings.", function(s) L.Drop(s, L.FontItems(), cur("font"), function(v) L.SetOpt("font", v) end) end, 54); m.more = true; f.fontBtns[#f.fontBtns + 1] = m end end
    local _, fy = row(f.fontBtns, 76, y)
    local lift = fy - 110 - 30      -- the layout above is four rows from y = 50; every extra row of buttons that wrapped makes the window taller by as much
    lift = math.max(0, fy - 140)
    if lift > 0 and f.fullH then f.fullH = f.fullH + lift; if f.Apply then f:Apply() end end
    f.rst = W.Button(body, "Reset", function() L.Reset() end, 70, 22); f.rst:SetPoint("BOTTOMRIGHT", 0, 0)
    W.Tip(f.rst, "Reset", "Back to the Obsidian theme with your class colour, and every Look choice below cleared.", "ANCHOR_TOP")
    L.win = f
  end
  f:Show(); f:Raise(); L.Paint()
end

function L.IconStyle() local d = AzerothMentor5DB; return (d and d.look and d.look.iconStyle) or "line" end
function L.SetIconStyle(k)
  AzerothMentor5DB = AzerothMentor5DB or {}; AzerothMentor5DB.look = AzerothMentor5DB.look or {}; AzerothMentor5DB.look.iconStyle = k
  L.Paint(); if ns.Shell and ns.Shell.Layout and ns.Shell.win and ns.Shell.win:IsShown() then ns.Shell.Layout() end   -- every open window repaints at once
end
-- Mentor tooltips: themed flat panel + thin edge, or the game's own look (tip = theme/game), edge = accent/line/off, opacity 50-100
function tg(k, d) local v = AzerothMentor5DB and AzerothMentor5DB.look and AzerothMentor5DB.look[k]; if v == nil then return d end return v end
function cur(k) local x = tg(k, nil); if x == nil or x == false then return "" end return x end
function L.SetOpt(k, v)
  AzerothMentor5DB = AzerothMentor5DB or {}; local d = AzerothMentor5DB.look or {}; AzerothMentor5DB.look = d
  if v == "" then d[k] = nil else d[k] = v end
  ns.Theme.Refresh(); L.Paint()
end
function L.FontItems()
  local t = { { label = "Game font", value = "" }, { label = "Narrow", value = "Fonts\\ARIALN.TTF" }, { label = "Clean", value = "Fonts\\2002.TTF" }, { label = "Serif", value = "Fonts\\MORPHEUS.TTF" }, { label = "Skurri", value = "Fonts\\SKURRI.TTF" },
    { label = "Nunito", value = "Interface\\AddOns\\AzerothMentor5\\Media\\Fonts\\NunitoSans-Regular.ttf" }, { label = "Outfit", value = "Interface\\AddOns\\AzerothMentor5\\Media\\Fonts\\Outfit-SemiBold.ttf" } }
  local LS = _G.LibStub; local lsm = LS and LS.GetLibrary and LS:GetLibrary("LibSharedMedia-3.0", true)
  if lsm and lsm.List then
    local seen = {}; for _, x in ipairs(t) do seen[x.label] = true end
    for _, n in ipairs(lsm:List("font") or {}) do
      if not seen[n] then local ok, path = pcall(lsm.Fetch, lsm, "font", n); if ok and type(path) == "string" then t[#t + 1] = { label = n, value = path }; seen[n] = true end end
    end
  end
  for _, x in ipairs(t) do x.font = x.value ~= "" and x.value or nil end
  return t
end
-- a small pick list under a button: rows (label, value, optional font), the current one lit, mouse wheel scrolls a long list, a click anywhere else closes it
function L.Drop(anchor, items, curv, onPick)
  local P = L.pop
  if not P then
    P = CreateFrame("Frame", nil, UIParent); P:SetFrameStrata("TOOLTIP"); P:SetClampedToScreen(true); P:EnableMouse(true); P:EnableMouseWheel(true); P:Hide()
    P.bg = ns.Window.fill(P, "BACKGROUND", "bg", 1); P.bg:SetAllPoints(); P.bg:SetDrawLayer("BACKGROUND", 1)      -- the window colour, drawn over the edge
    P.edge = ns.Window.fill(P, "BACKGROUND", "line", 1); P.edge:SetPoint("TOPLEFT", -1, 1); P.edge:SetPoint("BOTTOMRIGHT", 1, -1); P.edge:SetDrawLayer("BACKGROUND", -2)
    P.catch = CreateFrame("Button", nil, UIParent); P.catch:SetFrameStrata("FULLSCREEN_DIALOG"); P.catch:SetAllPoints(UIParent); P.catch:Hide()
    P.catch:SetScript("OnClick", function() P:Hide() end)
    P:SetScript("OnHide", function() P.catch:Hide() end)
    P.rows = {}
    for i = 1, 12 do
      local r = CreateFrame("Button", nil, P); r:SetHeight(20); r:SetPoint("TOPLEFT", 4, -4 - (i - 1) * 20); r:SetPoint("TOPRIGHT", -4, -4 - (i - 1) * 20)
      r.hl = r:CreateTexture(nil, "BACKGROUND"); r.hl:SetAllPoints(); r.hl:SetColorTexture(1, 1, 1, .12); r.hl:Hide()
      r.sel = r:CreateTexture(nil, "BACKGROUND"); r.sel:SetAllPoints(); r.sel:SetColorTexture(.9, .55, .1, .3); r.sel:Hide()
      r.t = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight"); r.t:SetPoint("LEFT", 6, 0); r.t:SetPoint("RIGHT", -6, 0); r.t:SetJustifyH("LEFT"); r.t:SetWordWrap(false)
      r:SetScript("OnEnter", function(s) s.hl:Show() end); r:SetScript("OnLeave", function(s) s.hl:Hide() end)
      r:SetScript("OnClick", function(s) local it = s.it; P:Hide(); if it and P.pick then P.pick(it.value) end end)
      P.rows[i] = r
    end
    P:SetScript("OnMouseWheel", function(s, d) s.off = math.max(0, math.min(math.max(0, #s.items - 12), (s.off or 0) - d * 3)); L.DropPaint() end)
    L.pop = P
  end
  if P:IsShown() and P.anchor == anchor then P:Hide(); return end
  P.items, P.cur, P.pick, P.anchor, P.off = items, curv, onPick, anchor, 0
  for i, it in ipairs(items) do if it.value == curv or (curv == nil and it.value == "") then P.off = math.max(0, math.min(math.max(0, #items - 12), i - 6)) break end end
  local n = math.min(12, #items)
  P:SetSize(math.max(anchor:GetWidth(), 150), n * 20 + 8)
  P:ClearAllPoints(); P:SetPoint("BOTTOMLEFT", anchor, "TOPLEFT", 0, 2)
  P.catch:Show(); P:Show(); P:Raise(); L.DropPaint()
end
function L.DropPaint()
  local P = L.pop; if not P then return end
  for i, r in ipairs(P.rows) do
    local it = P.items[(P.off or 0) + i]
    if it and i <= math.min(12, #P.items) then
      r.it = it; r.t:SetText(it.label); r.sel:SetShown(it.value == P.cur or (P.cur == nil and it.value == ""))
      local fp, sz, fl = r.t:GetFont(); if it.font then pcall(r.t.SetFont, r.t, it.font, sz or 13, fl) elseif fp then pcall(r.t.SetFont, r.t, _G.STANDARD_TEXT_FONT or fp, sz or 13, fl) end
      r:Show()
    else r.it = nil; r:Hide() end
  end
end
function L.SetSize(d)
  AzerothMentor5DB = AzerothMentor5DB or {}; local t = AzerothMentor5DB.look or {}; AzerothMentor5DB.look = t
  if d == 0 then t.tsize = nil else t.tsize = math.max(70, math.min(150, (tonumber(t.tsize) or 100) + d)) end
  ns.Theme.Refresh(); L.Paint()
end
function L.SetTip(k, v)
  AzerothMentor5DB = AzerothMentor5DB or {}; local d = AzerothMentor5DB.look or {}; AzerothMentor5DB.look = d
  if k == "tipA" then d.tipA = math.max(.5, math.min(1, math.floor((tg("tipA", .95) + v * .05) * 100 + .5) / 100)) else d[k] = v end
  ns.Theme.Refresh(); L.Paint()
end
function L.Reset()
  AzerothMentor5DB = AzerothMentor5DB or {}; AzerothMentor5DB.look = {}
  ns.Theme.Refresh(); L.Paint(); if ns.Shell and ns.Shell.Layout and ns.Shell.win and ns.Shell.win:IsShown() then ns.Shell.Layout() end
end
function L.Paint()
  local f = L.win; if not f then return end
  local T = ns.Theme
  if f.sb then for _, b in ipairs(f.sb) do b:SetSelected(b.k == "fade" and cur("fade") == true or (b.k ~= "fade" and cur(b.k) ~= true)) end end
  if f.zb then local z = tonumber(tg("tsize", 100)) or 100; for _, b in ipairs(f.zb) do b:SetSelected(b.v == z) end end
  if f.fontBtns then local cf = cur("font"); local known; for _, b in ipairs(f.fontBtns) do if not b.more and b.v == cf then known = true end end; for _, b in ipairs(f.fontBtns) do b:SetSelected(b.more and not known or (not b.more and b.v == cf)) end end
  if f.tb then
    for _, b in ipairs(f.tb) do
      if b.v == "toggle" then b:SetSelected(tg(b.k, "theme") == "theme") elseif b.k ~= "tipA" then b:SetSelected(tg(b.k, "line") == b.v) end
    end
    f.tpct:SetText(math.floor(tg("tipA", .95) * 100 + .5) .. "%")
  end
  if f.ib then local k = L.IconStyle(); for _, b in ipairs(f.ib) do b:SetSelected(b.key == k) end end
  local tk, ak = T.ThemeKey(), T.AccentKey()
  for _, b in ipairs(f.cards) do b.sel:SetShown(b.key == tk) end
  for _, b in ipairs(f.acc) do b.sel:SetShown(b.key == ak) end
  -- the sample tooltip
  local pv = f.pv
  if pv and pv.tf then
    local themed = tg("tip", "theme") == "theme"; local a = tonumber(tg("tipA", .95)) or .95
    local pr, pg, pb = T.C("panel")
    if themed then
      local eb = tg("tipB", "line"); local er, eg, eb2
      if eb == "accent" then er, eg, eb2 = T.C("accent") elseif eb == "off" then er, eg, eb2 = pr, pg, pb else er, eg, eb2 = T.C("line") end
      pv.te:SetColorTexture(er, eg, eb2, a); pv.tb:SetColorTexture(pr, pg, pb, a)
      pv.t1x:SetTextColor(T.C("accent")); pv.t2x:SetTextColor(T.C("dim")); pv.t3x:SetTextColor(T.C("text"))
    else
      pv.te:SetColorTexture(.55, .55, .55, .9); pv.tb:SetColorTexture(.06, .06, .1, .9)
      pv.t1x:SetTextColor(1, .82, 0); pv.t2x:SetTextColor(.8, .8, .8); pv.t3x:SetTextColor(1, 1, 1)
    end
  end
end
ns.Mark("Core/Look")

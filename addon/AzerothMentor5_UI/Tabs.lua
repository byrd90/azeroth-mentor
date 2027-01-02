-- UI/Tabs: windows as tabs of the main window, like a web browser. My class, Learn guides and the other reading windows open as a tab;
-- "Out" (or dragging the tab off the window) gives it a window of its own, "Tab" (or dropping it on the main window's title bar) puts it back.
-- Each window remembers which way you like it (tabout). The window itself is moved in whole, so its feature needs no change. Nothing runs on a timer.
local ns = AzerothMentor5NS
local W, S, A = ns.Window, ns.Shell, ns.Api
local T = { list = {}, active = nil }
ns.Tabs = T
local H = 26      -- the strip's height with its gap
local ICON = { classguide = "INV_Misc_Book_09", guides = "INV_Misc_Book_11", lessonlist = "INV_Misc_Note_01", reminders = "INV_Misc_PocketWatch_01" }
local function indexOf(win) for i, w in ipairs(T.list) do if w == win then return i end end end
local function inAll(win, on)      -- a tab is part of the main window: the tools that arrange, move and snap windows must not see it
  for i = #W.all, 1, -1 do if W.all[i] == win then table.remove(W.all, i) end end
  if on then W.all[#W.all + 1] = win end
end
local function noEsc(win) for i = #UISpecialFrames, 1, -1 do if UISpecialFrames[i] == win:GetName() then table.remove(UISpecialFrames, i) end end end      -- Esc closes the main window, not a tab in it
function T.Has(key) for _, w in ipairs(T.list) do if w.key == key then return true end end return false end

local function host() return S.win and S.win.tabhost end
-- lay a docked window over the page area: no frame of its own, made a little smaller only when it was drawn wider than the page
local function fit(win)
  local h = host(); if not h then return end
  local hw = tonumber(h:GetWidth()) or 0; if hw < 50 then hw = (tonumber(S.win.fullW) or 674) - 24 end
  local k = win.TabPaint and 1 or math.max(.85, math.min(1, hw / math.max(1, (win.tabW or 480) - 16)))      -- a window that lays itself out again (TabPaint) keeps its full text size
  win:SetScale(k); win:SetAlpha(1)
  win.bg:Hide(); win.edge:Hide(); win.head:Hide(); if win.cog2 then win.cog2:Hide() end
  win:ClearAllPoints(); win:SetPoint("TOPLEFT", h, "TOPLEFT", 0, 0); win:SetPoint("BOTTOMRIGHT", h, "BOTTOMRIGHT", 0, 0)
  win.body:ClearAllPoints(); win.body:SetPoint("TOPLEFT", 0, 0); win.body:SetPoint("BOTTOMRIGHT", 0, 0); win.body:Show()
end
local function dockIn(win)
  if win.am5tab then return end
  win.am5tab = true; win.dragging = nil
  win:SetParent(host()); win:SetFrameStrata("HIGH"); win:SetClampedToScreen(false); win:SetToplevel(false); win:SetFrameLevel((tonumber(host():GetFrameLevel()) or 1) + 1)
  inAll(win, false); noEsc(win)
end
local function dockOut(win)
  if not win.am5tab then return end
  win.am5tab = nil
  win:SetParent(UIParent); win:SetFrameStrata(W.forceTop or "HIGH"); win:SetClampedToScreen(true); win:SetToplevel(true)
  win.head:Show(); inAll(win, true); W.EscSync(win)
end

-- ---- open, pick, close, take out, put back ----
function T.Pick(win)
  if not indexOf(win) then return end
  T.active = win; S.Layout()
end
function T.Close(win)
  local i = indexOf(win); if not i then return end
  table.remove(T.list, i); win.am5hide(win)
  if T.active == win then T.active = nil end
  if S.win then S.Layout() end
end
function T.Open(win)
  if not (S.win and S.win:IsShown()) then S.Show() end
  T.Strip()
  if not indexOf(win) then T.list[#T.list + 1] = win end
  dockIn(win); T.active = win; S.Layout()
end
function T.Out(win, x, y)      -- x, y: where the tab was let go (screen units), else beside the main window or where it last was
  local i = indexOf(win); if i then table.remove(T.list, i) end
  if T.active == win then T.active = nil end
  win.am5hide(win); dockOut(win)
  local c = W.cfg(win.key); c.tabout = true
  if x and y then local k = tonumber(c.scale) or 1; c.point, c.rel, c.x, c.y = "TOPLEFT", "BOTTOMLEFT", x / k, y / k end
  win.am5apply(win); win.am5show(win)
  if win.TabPaint then pcall(win.TabPaint) end      -- its real size first, then a place for it
  if not c.point or (not x and W.Covers(win, S.win)) then W.PlaceFree(win); local p, _, rp, px, py = win:GetPoint(); c.point, c.rel, c.x, c.y = p, rp, px, py end      -- beside the main window, never on top of it; a free spot you gave it stays
  if win.PlaceFb then win.PlaceFb() end
  local function again() if not win.am5tab and win:IsShown() and win.TabPaint then pcall(win.TabPaint) end end      -- its own width again; once more after the game has laid it out
  again(); if S.win then S.Layout() end
  T.Front(win); ns.Sched.After(.05, function() again(); if not win.am5tab and win:IsShown() then T.Front(win) end end)      -- in front of the main window, also after the click that opened it has raised that one
end
function T.Front(win)
  local m = S.win; local a, b = m and tonumber(m:GetFrameLevel()) or 0, tonumber(win:GetFrameLevel()) or 0
  if b < a + 100 and a < 5000 then win:SetFrameLevel(a + 100) end      -- above everything inside the main window (its buttons sit up to 60 levels over it)
  win.am5raise(win)
end
function T.In(win) W.cfg(win.key).tabout = nil; win.am5hide(win); T.Open(win) end
function T.Leave() T.active = nil end

-- a window that may be a tab hands over its Show, Hide, Apply and Raise; out of the main window they do what they always did
function T.Adopt(win, o)
  win.tabW, win.tabTitle = o.w or 480, o.title or o.key
  win.am5show, win.am5hide, win.am5apply, win.am5raise = win.Show, win.Hide, win.Apply, win.Raise
  win.Show = function(s) if W.cfg(s.key).tabout then return s.am5show(s) end T.Open(s) end
  win.Hide = function(s) if s.am5tab then return T.Close(s) end return s.am5hide(s) end
  win.Apply = function(s) if s.am5tab then return fit(s) end return s.am5apply(s) end
  win.Raise = function(s) if s.am5tab then if S.win then S.win:Raise() end return end return s.am5raise(s) end
  win:SetScript("OnMouseDown", function(s) s:Raise() end)
  if not rawget(win, "plainBtn") then
    win.plainBtn = W.Button(win.head, "Tab", function() T.In(win) end, 34, 18); win.plainBtn.flat = true; win.plainBtn.noIcon = true
    W.Tip(win.plainBtn, "Tab", "Puts this back into the main window as a tab. Dropping the window on the main window's title bar does the same.", "ANCHOR_BOTTOM")
    if win.PlaceFb then win.PlaceFb() end
  end
  win.head:HookScript("OnDragStop", function()      -- let go over the main window's title bar or tab strip: back in as a tab
    local f = S.win; if win.am5tab or not (f and f:IsShown()) then return end
    if A.Over(f, 14, (tonumber(f:GetHeight()) or 540) - 70) then T.In(win) end      -- anywhere along its top: title bar, search or tab strip
  end)
end

-- ---- the strip ----
local function tabBtn(st, i)
  local b = st.tabs[i]; if b then return b end
  b = CreateFrame("Button", nil, st); b:SetHeight(22); st.tabs[i] = b
  b.bg = W.RTex(b, "BACKGROUND", nil, "btn"); b.bg:SetAllPoints()
  b.ln = b:CreateTexture(nil, "OVERLAY"); b.ln:SetHeight(2); b.ln:SetPoint("BOTTOMLEFT", 4, 0); b.ln:SetPoint("BOTTOMRIGHT", -4, 0)
  b.ico = b:CreateTexture(nil, "ARTWORK"); b.ico:SetSize(14, 14); b.ico:SetPoint("LEFT", 6, 0); b.ico:SetTexCoord(.08, .92, .08, .92)
  b.t = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); b.t:SetPoint("LEFT", b.ico, "RIGHT", 5, 0); b.t:SetJustifyH("LEFT"); b.t:SetWordWrap(false)
  b.x = W.Button(b, "x", function() if b.win then T.Close(b.win) end end, 16, 16); b.x.flat = true; b.x.noIcon = true; b.x:SetPoint("RIGHT", -3, 0)
  b.out = W.Button(b, "Out", function() if b.win then T.Out(b.win) end end, 34, 16); b.out.flat = true; b.out.noIcon = true; b.out:SetPoint("RIGHT", b.x, "LEFT", -2, 0)
  W.Tip(b.x, "Close", "Closes this tab.", "ANCHOR_BOTTOM"); W.Tip(b.out, "Out", "Gives this tab a window of its own. It opens that way from now on, until you put it back with Tab.", "ANCHOR_BOTTOM")
  b:RegisterForClicks("AnyUp"); b:RegisterForDrag("LeftButton")
  b:SetScript("OnClick", function(s, btn)
    if not s.win then T.active = nil; S.Layout(); return end
    if btn == "MiddleButton" then T.Close(s.win) elseif btn == "RightButton" then T.Out(s.win) else T.Pick(s.win) end
  end)
  b:SetScript("OnDragStart", function(s) s.moved = s.win and true or nil; if s.win then s:SetAlpha(.5) end end)
  b:SetScript("OnDragStop", function(s)
    s:SetAlpha(1); local win = s.win; if not (s.moved and win) then return end
    s.moved = nil
    for _, t in ipairs(st.tabs) do if t:IsShown() and A.Over(t, 10, -16) then return end end      -- let go on the tabs: nothing happens
    if S.win and A.Over(S.win) then T.Out(win) return end      -- let go inside the main window: out, beside it
    local cx, cy = GetCursorPosition(); local us = tonumber(UIParent:GetEffectiveScale()) or 1
    T.Out(win, cx / us - 60, cy / us + 12)
  end)
  b:SetScript("OnEnter", function(s)
    if not GameTooltip then return end
    S.TipAt(s); GameTooltip:SetText(s.name or "")
    GameTooltip:AddLine(s.win and "Click: show it. Drag it off the window, or right-click: its own window. Middle-click: close." or "Back to the page you were on.", 1, 1, 1, true); GameTooltip:Show()
  end)
  b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
  return b
end
function T.Strip()      -- the two frames, made once with the first tab
  local f = S.win; if not f or f.tabstrip then return end
  f.tabstrip = CreateFrame("Frame", nil, f.body); f.tabstrip:SetHeight(22); f.tabstrip.tabs = {}; f.tabstrip:Hide()
  f.tabhost = CreateFrame("Frame", nil, f.body); f.tabhost:Hide()
end
-- called by the main window's layout: how much room the strip takes
function T.Room() return #T.list > 0 and H or 0 end
-- called at the end of the layout: the strip, and the picked tab over the page
function T.Paint(pageName, pageIcon)
  local f = S.win; local st = f and f.tabstrip; if not st then return end
  local n = #T.list
  local act = T.active
  f.psc:SetShown(not act); if f.psc.am5bar and act then f.psc.am5bar:Hide() end
  f.tabhost:SetShown(act and true or false)
  if n == 0 then st:Hide(); return end
  st:ClearAllPoints(); st:SetPoint("BOTTOMLEFT", f.psc, "TOPLEFT", 0, 4); st:SetPoint("BOTTOMRIGHT", f.psc, "TOPRIGHT", 0, 4); st:Show()
  f.tabhost:ClearAllPoints(); f.tabhost:SetPoint("TOPLEFT", f.psc, "TOPLEFT", 0, 0); f.tabhost:SetPoint("BOTTOMRIGHT", f.psc, "BOTTOMRIGHT", 0, 0)
  local total = tonumber(f.page:GetWidth()) or 400
  local extra = act and 46 or 0                       -- the picked tab is wider: it holds Out and x
  local each = math.max(30, math.min(150, math.floor((total - extra - n * 4) / (n + 1))))
  local x = 0
  local r, g, b2 = ns.Theme.C("btn"); local ar, ag, ab = ns.Theme.C("accent")
  for i = 0, n do
    local b, win = tabBtn(st, i + 1), T.list[i]
    local on = (win == act)      -- the first tab (no window) is the page itself
    local w = each + ((on and win) and extra or 0)
    b.win = win; b.name = win and win.tabTitle or pageName
    b:ClearAllPoints(); b:SetPoint("TOPLEFT", st, "TOPLEFT", x, 0); b:SetWidth(w); b:SetAlpha(1); x = x + w + 4
    b.ico:SetTexture(win and ("Interface\\Icons\\" .. (ICON[win.key] or "INV_Misc_Book_09")) or pageIcon or "Interface\\Icons\\INV_Misc_Gear_01")
    b.t:SetText(b.name); b.t:SetWidth(math.max(1, w - 28 - ((on and win) and 56 or 2))); b.t:SetShown(w > 44)
    b.bg:SetColorTexture(r, g, b2, on and 1 or .45)
    b.ln:SetColorTexture(ar, ag, ab, 1); b.ln:SetShown(on)
    if on then b.t:SetTextColor(ns.Theme.C("text")) else b.t:SetTextColor(ns.Theme.C("dim")) end
    b.x:SetShown(on and win and true or false); b.out:SetShown(on and win and true or false)
    b:Show()
  end
  for i = n + 2, #st.tabs do st.tabs[i]:Hide(); st.tabs[i].win = nil end
  for _, w in ipairs(T.list) do if w ~= act then w.am5hide(w) end end
  if act then
    fit(act)
    local fresh = not act:IsShown() or act.tabAt ~= total; act.tabAt = total
    act.am5show(act)
    if fresh and act.TabPaint then pcall(act.TabPaint) end      -- a new width: the feature lays its text out again
    if ns.Fonts and ns.Theme.Prism() then ns.Fonts.SkinTree(act) end
  end
end
function T.Report()
  local o = {}; for _, w in ipairs(T.list) do o[#o + 1] = w.key .. (w == T.active and " (open)" or "") end
  local out = {}; for k in pairs(W.tabKeys or {}) do if W.cfg(k).tabout then out[#out + 1] = k end end; table.sort(out)
  return ("Tabs check\ntabs (%d): %s\nown window: %s"):format(#T.list, #o > 0 and table.concat(o, ", ") or "none", #out > 0 and table.concat(out, ", ") or "none")
end
ns.Mark("UI/Tabs")

-- ====================================================================================================================================================
-- 5.0.752: the main window's own pieces and pages (the "1. Final" design): section headings, sub-page buttons, compact rows, Home, the area pages and Settings.
-- Everything is drawn into one frame per page from pools, only while that page is open.
-- ====================================================================================================================================================
local U = {}
S.U = U
local C = function(k) return ns.Theme.C(k) end
local function RT(p, layer, sub, kind, opts) return W.RTex(p, layer, sub, kind, opts) end
local function mix(r, g, b, r2, g2, b2, k) return r + (r2 - r) * k, g + (g2 - g) * k, b + (b2 - b) * k end
local function onBg(r, g, b, k) local br, bg, bb = C("bg"); return mix(br, bg, bb, r, g, b, k) end
local function cfg() return W.cfg("shell") end
local function ink(r, g, b) if ns.Theme.Theme().light then return r * .45, g * .45, b * .45 end return r, g, b end      -- on paper a colour has to be dark to be read
local function tipOn(o, title, text) o.tt, o.tx = title, text end
local function tipSetup(o)
  o:HookScript("OnEnter", function(s) if GameTooltip and s.tt then S.TipAt(s); GameTooltip:SetText(s.tt); if s.tx and s.tx ~= "" then GameTooltip:AddLine(s.tx, 1, 1, 1, true) end GameTooltip:Show() end end)
  o:HookScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
end
local function fs(p, obj, role) local t = p:CreateFontString(nil, "OVERLAY", obj or "GameFontHighlightSmall"); t:SetJustifyH("LEFT"); t:SetWordWrap(false); t.am5role = role; return t end
local function txt(t, s, w) t:SetText(s or ""); if ns.Fonts and ns.Fonts.Skin then pcall(ns.Fonts.Skin, t) end if w then t:SetWidth(math.max(4, w)) end end
-- a page frame: its pools are used again from the start each time it is drawn, and what was not used is hidden
function U.Begin(f, key, parent)
  f.up = f.up or {}; local p = f.up[key]
  if not p then p = CreateFrame("Frame", nil, parent or f.page); p.pool, p.used = {}, {}; p.am5noskin = true; f.up[key] = p end      -- every text here gets its font when it is written, so the walk over the whole window can skip it (it was nine tenths of the work)
  for k in pairs(p.used) do p.used[k] = 0 end
  p:ClearAllPoints(); p:SetPoint("TOPLEFT", 0, 0); p:Show(); return p
end
function U.End(p, h) for k, l in pairs(p.pool) do for i = (p.used[k] or 0) + 1, #l do l[i]:Hide() end end p:SetHeight(math.max(1, h or 1)) end
local function take(p, kind, make) local l = p.pool[kind]; if not l then l = {}; p.pool[kind] = l end local n = (p.used[kind] or 0) + 1; p.used[kind] = n; local o = l[n]; if not o then o = make(p); l[n] = o end o:Show(); return o end
function U.HideAll(f) for _, p in pairs(f.up or {}) do p:Hide() end end

-- a section heading: its name in capitals and a line that fades out
function U.Sec(p, text, x, y, w)
  local o = take(p, "sec", function() local o = CreateFrame("Frame", nil, p); o:SetHeight(16); o.t = fs(o, "GameFontNormalSmall", "small"); o.t:SetPoint("LEFT", 0, 0); o.ln = o:CreateTexture(nil, "ARTWORK"); o.ln:SetHeight(2); return o end)
  o:ClearAllPoints(); o:SetPoint("TOPLEFT", x, -y); o:SetWidth(w); txt(o.t, tostring(text):upper()); local r, g, b = C("accent"); o.t:SetTextColor(r, g, b)
  o.ln:ClearAllPoints(); o.ln:SetPoint("LEFT", o.t, "RIGHT", 8, 0); o.ln:SetPoint("RIGHT", 0, 0); W.Grad(o.ln, "H", r, g, b, .5, r, g, b, 0)
  return y + 20
end
-- sub-page buttons. full: all as wide as each other over the whole width, with gaps; else as wide as their names
function U.Subs(p, list, cur, fn, y, w, full)
  local gap, n = full and 10 or 6, #list; if full and w < 560 then gap = 5 end
  local fw = math.floor((w - gap * (n - 1)) / n); local x = 0
  for _, e in ipairs(list) do
    local b = take(p, "sub", function()
      local b = CreateFrame("Button", nil, p); b.edge = RT(b, "BACKGROUND", -2, "btn"); b.edge:SetAllPoints(); b.bg = RT(b, "BACKGROUND", -1, "small"); b.bg:SetPoint("TOPLEFT", 1, -1); b.bg:SetPoint("BOTTOMRIGHT", -1, 1)
      b.ln = b:CreateTexture(nil, "ARTWORK"); b.ln:SetHeight(3); b.ln:SetPoint("BOTTOMLEFT", 7, 0); b.ln:SetPoint("BOTTOMRIGHT", -7, 0)
      b.ico = b:CreateTexture(nil, "OVERLAY"); b.ico:SetSize(15, 15); b.t = fs(b, "GameFontNormalSmall", "btn"); tipSetup(b)
      b:HookScript("OnEnter", function(s) if not s.on then s.t:SetTextColor(C("text")) end end); b:HookScript("OnLeave", function(s) if not s.on then s.t:SetTextColor(C("dim")) end end)
      return b
    end)
    local on = e[1] == cur; b.on = on; local h = full and 32 or 28; b:SetHeight(h)
    txt(b.t, e[2]); b.t:SetWidth(0); local tw = math.ceil(tonumber(b.t:GetStringWidth()) or 50); local bare = full and fw < tw + 34
    local bw = full and fw or tw + 44; b:SetWidth(bw); b:ClearAllPoints(); b:SetPoint("TOPLEFT", x, -y); x = x + bw + gap
    local sx = math.floor((bw - tw - (bare and 0 or 21)) / 2); b.ico:ClearAllPoints(); b.ico:SetPoint("LEFT", math.max(4, sx), 0); b.ico:SetShown(not bare)
    b.t:ClearAllPoints(); b.t:SetPoint("LEFT", math.max(4, sx) + (bare and 0 or 21), 0); if bare and tw > bw - 8 and ns.FitText then ns.FitText(b.t, bw - 8) end
    local r, g, bl = C("accent"); local lr, lg, lb = C("line")
    if on then b.edge:SetColorTexture(r, g, bl, 1); b.bg:SetColorTexture(onBg(r, g, bl, .27)); b.t:SetTextColor(C("text")) else b.edge:SetColorTexture(lr, lg, lb, 1); b.bg:SetColorTexture(C("panel")); b.t:SetTextColor(C("dim")) end
    b.ln:SetColorTexture(r, g, bl, 1); b.ln:SetShown(on and full and true or false)
    local ir, ig, ib = C(on and "text" or "dim"); S.SetIcon(b.ico, nil, e[3] or "grid", ir, ig, ib)
    tipOn(b, e[4] and e[2], e[4]); b:SetScript("OnClick", function() fn(e[1]) end)
  end
  return y + (full and 32 or 28) + 10, x - gap
end
local function track(b, on)
  if on then b.box:SetColorTexture(C("accent")); b.knob:SetColorTexture(1, 1, 1, 1) else b.box:SetColorTexture(.30, .32, .37, 1); b.knob:SetColorTexture(.62, .64, .71, 1) end
  b.knob:ClearAllPoints(); b.knob:SetPoint("CENTER", b.box, "CENTER", on and 7 or -7, 0)
end
-- one row card: icon, name, and at the right a value, - and +, a cogwheel (its settings) and a switch: whichever it was given
-- o = { t, s, icon, glyph, area, c, v, vc, step, cog, tog, onTog, click, tip, dim, new, h }
function S.ItemPic(t, tex, gray) t:SetTexture(tex); if gray then t:SetTexCoord(0, 1, 0, 1) else t:SetTexCoord(.07, .93, .07, .93) end t:SetVertexColor(1, 1, 1, gray and .6 or 1) end
function U.Row(p, o, x, y, w)
  local b = take(p, "row", function()
    local b = CreateFrame("Button", nil, p); b.edge = RT(b, "BACKGROUND", -2, "tile"); b.edge:SetAllPoints(); b.bg = RT(b, "BACKGROUND", -1, "tile"); b.bg:SetPoint("TOPLEFT", 1, -1); b.bg:SetPoint("BOTTOMRIGHT", -1, 1)
    b.chip = RT(b, "ARTWORK", nil, "chip"); b.ico = b:CreateTexture(nil, "OVERLAY"); b.t = fs(b, "GameFontHighlightSmall", "value"); b.s = fs(b, "GameFontDisableSmall", "sub"); b.v = fs(b, "GameFontNormalSmall", "value"); b.v:SetJustifyH("RIGHT")
    b.sw = CreateFrame("Button", nil, b); b.sw:SetSize(40, 26); b.sw.box = RT(b.sw, "ARTWORK", nil, "small"); b.sw.box:SetSize(32, 18); b.sw.box:SetPoint("CENTER"); b.sw.knob = RT(b.sw, "OVERLAY", nil, "knob"); b.sw.knob:SetSize(13, 13); tipSetup(b.sw)
    b.cog = CreateFrame("Button", nil, b); b.cog:SetSize(24, 24); b.cog.i = b.cog:CreateTexture(nil, "OVERLAY"); b.cog.i:SetSize(14, 14); b.cog.i:SetPoint("CENTER"); tipSetup(b.cog)
    b.cog:HookScript("OnEnter", function(s) local r, g, bl = C("accent"); S.SetIcon(s.i, nil, "sun", r, g, bl) end); b.cog:HookScript("OnLeave", function(s) local r, g, bl = C("dim"); S.SetIcon(s.i, nil, "sun", r, g, bl) end)
    b.pin = CreateFrame("Button", nil, b); b.pin:SetSize(24, 24); b.pin.i = b.pin:CreateTexture(nil, "OVERLAY"); b.pin.i:SetSize(14, 14); b.pin.i:SetPoint("CENTER"); tipSetup(b.pin)
    b.dn = W.Button(b, "-", nil, 20, 20); b.up = W.Button(b, "+", nil, 20, 20); tipSetup(b)
    b:HookScript("OnEnter", function(s) if s.can then s.bg:SetColorTexture(C("btnHot")) end end); b:HookScript("OnLeave", function(s) s.bg:SetColorTexture(C(s.fill or "panel")) end)
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp"); return b
  end)
  local h = o.h or 38; b:SetSize(w, h); b:ClearAllPoints(); b:SetPoint("TOPLEFT", x, -y); b.can = o.click and true or false; b.fill = "panel"
  local lr, lg, lb = C("line"); b.edge:SetColorTexture(lr, lg, lb, 1); b.bg:SetColorTexture(C("panel"))
  local r, g, bl; if o.c then r, g, bl = o.c[1], o.c[2], o.c[3] elseif o.area then r, g, bl = S.Chip(o.area) else r, g, bl = C("accent") end; r, g, bl = ink(r, g, bl)
  -- 5.0.768: every feature row has a wash of its page's colour fading out to the right and a soft glow behind its picture
  if not b.wash then
    b.wash = b:CreateTexture(nil, "ARTWORK", nil, -8); b.wash:SetPoint("TOPLEFT", 2, -2); b.wash:SetPoint("BOTTOMLEFT", 2, 2)
    b.glow = b:CreateTexture(nil, "ARTWORK", nil, -7); b.glow:SetTexture("Interface\\Buttons\\UI-ActionButton-Border"); if b.glow.SetBlendMode then b.glow:SetBlendMode("ADD") end b.glow:SetSize(54, 54); b.glow:SetPoint("CENTER", b.chip, "CENTER")
  end
  b.wash:SetWidth(math.max(40, math.min(280, w * .6))); W.Grad(b.wash, "H", r, g, bl, .17, r, g, bl, 0); b.wash:Show()
  b.glow:SetShown((o.icon or o.glyph) and true or false); if b.glow.SetVertexColor then b.glow:SetVertexColor(r, g, bl, .7) end
  local left = 11
  if o.icon or o.glyph then
    local cs = math.min(26, h - 8); b.chip:SetSize(cs, cs); b.chip:ClearAllPoints(); b.chip:SetPoint("LEFT", 7, 0); local pr, pg, pb = C("panel"); b.chip:SetColorTexture(mix(pr, pg, pb, r, g, bl, .2)); b.chip:Show()
    b.ico:SetSize(cs - 10, cs - 10); b.ico:ClearAllPoints(); b.ico:SetPoint("CENTER", b.chip); S.SetIcon(b.ico, o.icon, o.glyph, r, g, bl); b.ico:Show(); left = 7 + cs + 9
  else b.chip:Hide(); b.ico:Hide() end
  if o.pic then      -- 5.0.846: the item itself, in its quality colour, whatever the icon style is
    local cs = math.max(20, h - 10); local q = o.tc or { r, g, bl }; b.chip:SetSize(cs, cs); b.chip:ClearAllPoints(); b.chip:SetPoint("LEFT", 5, 0); b.chip:SetColorTexture(q[1], q[2], q[3], o.dimPic and .35 or .95); b.chip:Show()
    b.ico:SetSize(cs - 3, cs - 3); b.ico:ClearAllPoints(); b.ico:SetPoint("CENTER", b.chip); S.ItemPic(b.ico, o.pic, o.dimPic); b.ico:Show(); b.glow:Hide(); left = 5 + cs + 8
  end
  local right = 8
  if o.pic2 then      -- a second item at the right end: what would replace it
    if not b.p2 then b.p2q = RT(b, "ARTWORK", nil, "chip"); b.p2 = b:CreateTexture(nil, "OVERLAY") end
    local cs = math.max(18, h - 14); local q = o.q2 or { 1, 1, 1 }; b.p2q:SetSize(cs, cs); b.p2q:ClearAllPoints(); b.p2q:SetPoint("RIGHT", -7, 0); b.p2q:SetColorTexture(q[1], q[2], q[3], .95); b.p2:SetSize(cs - 3, cs - 3); b.p2:ClearAllPoints(); b.p2:SetPoint("CENTER", b.p2q); S.ItemPic(b.p2, o.pic2); b.p2q:Show(); b.p2:Show(); right = cs + 14
  elseif b.p2 then b.p2q:Hide(); b.p2:Hide() end
  if o.tog ~= nil then b.sw:ClearAllPoints(); b.sw:SetPoint("RIGHT", -4, 0); track(b.sw, o.tog); b.sw:SetScript("OnClick", function() o.onTog(not o.tog) end); tipOn(b.sw, (o.name or o.t) .. (o.tog and ": On" or ": Off"), o.togTip or ("Click to switch it " .. (o.tog and "off." or "on."))); b.sw:Show(); right = 48 else b.sw:Hide() end
  if o.cog then b.cog:ClearAllPoints(); b.cog:SetPoint("RIGHT", -right + 2, 0); local dr, dg, db = C("dim"); S.SetIcon(b.cog.i, nil, "sun", dr, dg, db); b.cog:SetScript("OnClick", o.cog); tipOn(b.cog, "Settings", "Opens the settings of " .. (o.name or o.t) .. "."); b.cog:Show(); right = right + 24 else b.cog:Hide() end
  if o.pin then b.pin:ClearAllPoints(); b.pin:SetPoint("RIGHT", -right + 2, 0); local ar, ag, ab = C("accent"); S.SetIcon(b.pin.i, nil, "pinned", ar, ag, ab); b.pin:SetScript("OnClick", o.pin); tipOn(b.pin, "Unpin", "Takes " .. (o.name or o.t) .. " off this page."); b.pin:Show(); right = right + 24 else b.pin:Hide() end
  if o.step then b.up:ClearAllPoints(); b.up:SetPoint("RIGHT", -8, 0); b.up:SetScript("OnClick", function() o.step(1) end); b.dn:SetScript("OnClick", function() o.step(-1) end); b.up:Show(); b.dn:Show(); right = 32 else b.up:Hide(); b.dn:Hide() end
  if o.v then
    b.v:SetWidth(0); txt(b.v, o.v); if o.vc then b.v:SetTextColor(ink(o.vc[1], o.vc[2], o.vc[3])) else b.v:SetTextColor(C(o.step and "text" or "muted")) end
    local vw = math.min(math.ceil(tonumber(b.v:GetStringWidth()) or 30) + 2, math.floor(w * .5)); if o.step then vw = 44 end; b.v:SetWidth(vw); b.v:SetJustifyH(o.step and "CENTER" or "RIGHT"); b.v:ClearAllPoints(); b.v:SetPoint("RIGHT", -right - (o.step and 2 or 2), 0); b.v:Show(); right = right + vw + 6
    if o.step then b.dn:ClearAllPoints(); b.dn:SetPoint("RIGHT", -right + 2, 0); right = right + 22 end
  else b.v:Hide() end
  local room = w - left - right - 2
  b.t:ClearAllPoints(); b.s:ClearAllPoints(); local two = o.s and h >= 34
  b.t:SetPoint("LEFT", left, two and 7 or 0); b.t:SetWidth(0); txt(b.t, o.t); if o.tc then local m = o.tc[2] < .6 and .3 or 0; b.t:SetTextColor(ink(o.tc[1] + (1 - o.tc[1]) * m, o.tc[2] + (1 - o.tc[2]) * m, o.tc[3] + (1 - o.tc[3]) * m)) else b.t:SetTextColor(C(o.dim and "dim" or "text")) end
  if ns.FitText and (tonumber(b.t:GetStringWidth()) or 0) > room then ns.FitText(b.t, room) end; b.t:SetWidth(math.max(10, room))
  b.s:SetShown(two and true or false); if two then b.s:SetPoint("LEFT", left, -8); txt(b.s, o.s, room); local a = o.dim and .55 or 1; b.s:SetTextColor(r, g, bl); b.s:SetAlpha(a) end
  if S.NewTag then b.chip2 = b.chip; S.NewTag(b, o.new and true or false) end
  tipOn(b, o.tip and (o.name or o.t), o.tip); b:SetScript("OnClick", o.click); return b
end
-- rows in columns; returns the y under them
function U.Grid(p, items, y, w, h, gap, cols)
  gap = gap or 7; h = h or 38; cols = cols or (w >= 430 and 2 or 1); local cw = math.floor((w - gap * (cols - 1)) / cols)
  for i, o in ipairs(items) do o.h = h; U.Row(p, o, ((i - 1) % cols) * (cw + gap), y + math.floor((i - 1) / cols) * (h + gap), cw) end
  return y + math.ceil(#items / cols) * (h + gap) + 4
end
-- a short answer to a click, shown on the thing you clicked for a few seconds (never only in chat)
local note
function S.noteFor(id) if note and note[1] == id and (tonumber(_G.GetTime and GetTime()) or 0) - note[3] < 5 then return note[2] end end
function S.Note(id, text)
  note = { id, text, tonumber(_G.GetTime and GetTime()) or 0 }; local mine = note; S.Layout()
  ns.Sched.After(5.1, function() if note == mine then note = nil; if S.win and S.win:IsShown() then S.Layout() end end end)
end
-- a feature as a row: click opens it, the cogwheel its settings, the switch turns it on or off
function U.Feature(key)
  local M = ns.Modules; local d = M.Get(key); local st, en = M.Status(key), M.Enabled(key); local tg = S.Tags[key] or {}
  local a = S.AreaOf(({ items = "gear", qol = "tools", party = "tools" })[d.area] or d.area)
  local other = st == "other"; local off = st ~= "soon" and not en; local page = not S.Thin(key)
  local tog; if st ~= "soon" then tog = en and true or false end      -- 5.0.810: "x and false or nil" gave nil, so a feature that was off had no switch to turn it on again
  return { t = tg[1] or d.label, name = d.label or key, s = S.noteFor("mod:" .. key) or other and "Another addon does this" or st == "soon" and "Soon" or off and "Off" or tg[2], v = page and not off and st ~= "soon" and ">" or nil, icon = d.icon or a.ic, area = a, dim = not en or st ~= "on", new = ns.News and ns.News.Module(key),
    tip = (d.features and #d.features > 0 and table.concat(d.features, ". ", 1, math.min(6, #d.features)) or M.StatusText(key)) .. "\n|cff9aa0b5" .. (off and "Switched off: use its switch first." or page and "Click: opens its page here (>)." or "Click: opens its own window.") .. " Cogwheel: settings.|r",
    tog = tog, onTog = function(v) M.SetEnabled(key, v); S.Layout() end,
    cog = st ~= "soon" and function() M.Load(key, true); S.SettingsWindow(key, d.label or key) end or nil,
    click = function(_, btn) if st == "soon" then return end if off and btn ~= "RightButton" and not (_G.IsShiftKeyDown and IsShiftKeyDown()) then S.Note("mod:" .. key, "Switch it on first") return end if btn == "RightButton" or (_G.IsShiftKeyDown and IsShiftKeyDown()) then M.Load(key, true); S.SettingsWindow(key, d.label or key) else local from = cfg().page; S.OpenModule(key); if from == "features" and page then S.backTo = { page = "features" } end end end }
end
local function features(keys, only) local l = {}; for _, k in ipairs(keys) do local d = ns.Modules.Get(k); if d and ns.Modules.Status(k) ~= "notrelevant" and (not only or only[k]) then l[#l + 1] = U.Feature(k) end end return l end

-- ---------- Home ----------
local function money(c) c = tonumber(c) or 0; local g, s, k = math.floor(c / 10000), math.floor(c / 100) % 100, c % 100; if g > 0 then return ("%dg %ds"):format(g, s) end return ("%ds %dc"):format(s, k) end
local function big(n) n = tonumber(n); if not n then return "-" end n = math.floor(n + .5); local s = tostring(n); while true do local x, c = s:gsub("^(-?%d+)(%d%d%d)", "%1,%2"); s = x; if c == 0 then break end end return s end
local function G(fn, ...) local f = _G[fn]; if not f then return nil end return A.Safe(f, ...) end
local function N(v) if v == nil or A.IsSecret(v) then return nil end return tonumber(v) end
local function heroStats(which, pl)
  local o = {}; local function add(l, v) if v and #o < 5 then o[#o + 1] = { l, v } end end
  if which == "combat" then
    local s; if ns.Modules.Load("stats") and ns.Stats and ns.Stats.Raw then s = ns.Stats.Raw() end; s = s or {}
    add("Best DPS", s.bestDps and ("%.1f"):format(s.bestDps.v or 0) or "-"); add("Kills", big(s.kills or 0)); add("Deaths", big(s.deaths or 0)); add("Best streak", big(s.bestStreak or 0)); add("Crits", big(s.crits or 0))
  elseif which == "char" then
    local hp, pt = N(G("UnitHealthMax", "player")), N((G("UnitPowerType", "player"))) or 0; add("Health", hp and big(hp))
    local pm = N(G("UnitPowerMax", "player", pt)); if pm and pm > 0 then add(pt == 0 and "Mana" or pt == 1 and "Rage" or pt == 3 and "Energy" or "Power", big(pm)) end
    local _, ar = G("UnitArmor", "player"); ar = N(ar); add("Armor", ar and big(ar))
    local st = {}; for i, n in ipairs({ "Strength", "Agility", "Stamina", "Intellect", "Spirit" }) do local _, e = G("UnitStat", "player", i); e = N(e); if e and i ~= 3 then st[#st + 1] = { n, e } end end
    table.sort(st, function(x, y) return x[2] > y[2] end); for i = 1, 2 do if st[i] then add(st[i][1], big(st[i][2])) end end
  else
    local xp, xm = N(G("UnitXP", "player")), N(G("UnitXPMax", "player")); if xp and xm and xm > 0 then add("To level " .. ((pl.level or 0) + 1), big(xm - xp) .. " XP") end
    local rest = N(G("GetXPExhaustion")); if xm and xm > 0 then add("Rested", rest and rest > 0 and (big(rest) .. " XP") or "None") end
    add("Money", money(N(G("GetMoney")))); local bu, bt = ns.State.Bags(); add("Bags", bt and bt > 0 and (bu .. " / " .. bt) or "-")
    local ov, eq = G("GetAverageItemLevel"); eq = N(eq) or N(ov); add("Gear level", eq and eq > 0 and tostring(math.floor(eq + .5)) or "-")
  end
  return o
end
local function classRGB(tok) local c = tok and _G.RAID_CLASS_COLORS and RAID_CLASS_COLORS[tok]; if c then return { c.r, c.g, c.b } end return { .75, .78, .85 } end
-- your other characters, the one you played last first
function U.Alts()
  local l, me = {}, G("UnitGUID", "player")
  for g, r in pairs(AzerothMentor5DB and AzerothMentor5DB.altsv or {}) do if type(r) == "table" and r.name and g ~= me then l[#l + 1] = { g = g, r = r } end end
  table.sort(l, function(x, y) local a, b = tonumber(x.r.seen) or 0, tonumber(y.r.seen) or 0; if a ~= b then return a > b end return tostring(x.g) < tostring(y.g) end)
  return l
end
local function altNote(r)
  if r.newMail then return "New mail" end; if (tonumber(r.mail) or 0) > 0 then return "Mail " .. r.mail end
  if r.bagTotal and r.bagFree and r.bagFree <= 2 then return ("Bags %d/%d"):format(r.bagTotal - r.bagFree, r.bagTotal) end
  local p = r.profs and r.profs[1]; return p and (p.n .. " " .. p.r) or nil
end
local function altName(r, l) local n = 0; local mine = (ns.State.Player() or {}).name; if r.name == mine then n = 1 end; for _, e in ipairs(l) do if e.r.name == r.name then n = n + 1 end end; if n > 1 then return r.class or (r.classKey and r.classKey:sub(1, 1) .. r.classKey:sub(2):lower()) or r.name end return r.name end
local RINGN = 100
local function ring(p)
  local o = CreateFrame("Frame", nil, p); o:SetSize(74, 74)
  o.out = W.RTex(o, "BACKGROUND", 1, "round", { always = 37 }); o.out:SetAllPoints(); o.inn = W.RTex(o, "OVERLAY", 1, "round", { always = 30 }); o.inn:SetPoint("TOPLEFT", 7, -7); o.inn:SetPoint("BOTTOMRIGHT", -7, 7)
  o.dots = {}; o.top = CreateFrame("Frame", nil, o); o.top:SetAllPoints(); o.n = fs(o.top, "GameFontNormalHuge", "ringNum"); o.n:SetPoint("CENTER", 0, 5); o.p = fs(o.top, "GameFontDisableSmall", "small"); o.p:SetPoint("CENTER", 0, -13)
  return o
end
local function paintRing(o, level, pct)
  local r, g, b = C("accent"); local r2, g2, b2 = ns.Theme.Second(); local pr, pg, pb = C("panel"); o.out:SetColorTexture(mix(pr, pg, pb, 1, 1, 1, .13)); o.inn:SetColorTexture(onBg(0, 0, 0, .15))
  local n = pct and math.floor(RINGN * pct + .5) or 0
  for i = 1, math.max(n, #o.dots) do
    local d = o.dots[i]
    if i <= n then
      if not d then
        -- 5.0.787: each step of the ring is a short bar turned to point at the centre, so the band has smooth edges (it was a row of upright squares, which looked jagged on the curve)
        d = o:CreateTexture(nil, "ARTWORK"); o.dots[i] = d; local a = 2 * math.pi * (i - .5) / RINGN
        d:SetPoint("CENTER", o, "CENTER", math.sin(a) * 33.5, math.cos(a) * 33.5)
        if d.SetRotation and pcall(d.SetRotation, d, -a) then d:SetSize(3, 7); if d.SetSnapToPixelGrid then pcall(d.SetSnapToPixelGrid, d, false); pcall(d.SetTexelSnappingBias, d, 0) end else d:SetSize(5, 5) end
      end
      d:SetColorTexture(mix(r2, g2, b2, r, g, b, math.min(1, i / math.max(1, RINGN * .7)))); d:Show()
    elseif d then d:Hide() end
  end
  txt(o.n, tostring(level)); o.n:SetTextColor(C("text")); txt(o.p, pct and ("%d%%"):format(math.floor(pct * 100)) or "Max"); o.p:SetTextColor(C("dim"))
end
-- a coloured tile (alts and guides): a faint wash of its colour from the left, a hairline in the same colour
local function tile(p, x, y, w, h, c)
  local b = take(p, "tile", function()
    local b = CreateFrame("Button", nil, p); b.edge = RT(b, "BACKGROUND", -3, "tile"); b.edge:SetAllPoints(); b.bg = RT(b, "BACKGROUND", -2, "tile"); b.bg:SetPoint("TOPLEFT", 1, -1); b.bg:SetPoint("BOTTOMRIGHT", -1, 1); b.wash = b:CreateTexture(nil, "BACKGROUND", nil, -1)
    b.chip = RT(b, "ARTWORK", nil, "chip"); b.chip:SetSize(28, 28); b.chip:SetPoint("LEFT", 8, 0); b.ico = b:CreateTexture(nil, "OVERLAY"); b.ico:SetSize(17, 17); b.ico:SetPoint("CENTER", b.chip); b.num = fs(b, "GameFontNormalSmall", "value"); b.num:SetPoint("CENTER", b.chip)
    b.t = fs(b, "GameFontHighlightSmall", "value"); b.s = fs(b, "GameFontDisableSmall", "sub"); b.v = fs(b, "GameFontHighlightSmall", "small"); tipSetup(b); b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b:HookScript("OnEnter", function(s) local r, g, bl = s.c[1], s.c[2], s.c[3]; s.edge:SetColorTexture(onBg(r, g, bl, .75)) end); b:HookScript("OnLeave", function(s) local r, g, bl = s.c[1], s.c[2], s.c[3]; s.edge:SetColorTexture(onBg(r, g, bl, .36)) end)
    return b
  end)
  c = { ink(c[1], c[2], c[3]) }; b.c = c; b:SetSize(w, h); b:ClearAllPoints(); b:SetPoint("TOPLEFT", x, -y); b.edge:SetColorTexture(onBg(c[1], c[2], c[3], .36)); b.bg:SetColorTexture(onBg(c[1], c[2], c[3], .07)); b.wash:ClearAllPoints(); b.wash:SetPoint("TOPLEFT", 5, -1); b.wash:SetPoint("BOTTOMRIGHT", -math.floor(w * .3), 1); W.Grad(b.wash, "H", c[1], c[2], c[3], .16, c[1], c[2], c[3], 0)
  b.chip:SetColorTexture(onBg(c[1], c[2], c[3], .26)); return b
end
local function tileText(b, w, t, s, v, tc)
  b.v:SetWidth(0); txt(b.v, v or ""); b.v:SetTextColor(C("muted")); b.v:ClearAllPoints(); b.v:SetPoint("RIGHT", -8, 0); local vw = v and math.ceil(tonumber(b.v:GetStringWidth()) or 0) + 6 or 0
  if vw > w * .45 then vw = 0; b.v:SetText("") end; b.v:SetJustifyH("RIGHT"); b.v:SetWidth(math.max(1, vw))
  b.t:ClearAllPoints(); b.t:SetPoint("LEFT", 44, 8); b.t:SetWidth(0); txt(b.t, t); if tc then b.t:SetTextColor(tc[1], tc[2], tc[3]) else b.t:SetTextColor(C("text")) end; local room = w - 50 - vw; if ns.FitText and (tonumber(b.t:GetStringWidth()) or 0) > room then ns.FitText(b.t, room) end; b.t:SetWidth(room)
  b.s:ClearAllPoints(); b.s:SetPoint("LEFT", 44, -8); txt(b.s, s or "", room)
end
local TIPS = { "Right-click a card or dock icon to snooze it.", "The cogwheel on a window sets its size and look.", "Move, in the title bar, places every window.", "Hover anything for what it does.", "A feature you turn off uses no power at all.", "The search in the title bar finds every setting." }
-- the Pinned page's rows: a feature has its switch, cogwheel and > like everywhere else; every row has a pin button that takes it off
function S.PinRows(f, keys, extra, w, y)
  local p = U.Begin(f, "pins"); p:SetWidth(w); local l = {}
  for _, k in ipairs(keys) do local o = U.Feature(k); o.pin = function() cfg().pins[k] = nil; if cfg().xpins then cfg().xpins["mod:" .. k] = nil end; S.Layout() end; l[#l + 1] = o end
  for _, e in ipairs(extra) do
    local mk = e[1]:match("^mod:(.+)$"); local o = mk and U.Feature(mk) or { t = e[2], s = e[3], icon = e[4] or (e[5] and e[5].ic), area = e[5] or S.AreaOf("pinned"), v = e[1]:find("^go:") and ">" or nil, tip = "Click: open it.", click = function() e[6]() end }
    o.pin = function() S.TogglePin(e[1]) end; l[#l + 1] = o
  end
  U.End(p, U.Grid(p, l, y, w, 42))
end
function S.PageHome(f, w)
  local p = U.Begin(f, "home"); p:SetWidth(w); local pl = ns.State.Player(); local M = ns.Modules
  -- who you are: the level ring, name and place, and five numbers of your choice
  if not p.hero then
    local h = CreateFrame("Frame", nil, p); p.hero = h; h.edge = RT(h, "BACKGROUND", -3, "big"); h.edge:SetAllPoints(); h.bg = RT(h, "BACKGROUND", -2, "big"); h.bg:SetPoint("TOPLEFT", 1, -1); h.bg:SetPoint("BOTTOMRIGHT", -1, 1)
    h.ring = ring(h); h.name = fs(h, "GameFontNormalHuge", "heroName"); h.l1 = fs(h, "GameFontDisableSmall", "sub"); h.l2 = fs(h, "GameFontDisableSmall", "sub"); h.st = {}
    h.who = CreateFrame("Button", nil, h); tipSetup(h.who); tipOn(h.who, "Me", "Opens your character's page."); h.who:SetScript("OnClick", function() S.Go("me") end)
  end
  local h = p.hero; local slim = w < 470; local HH = slim and 172 or 140; h:ClearAllPoints(); h:SetPoint("TOPLEFT", 0, 0); h:SetSize(w, HH); local lr, lg, lb = C("line"); h.edge:SetColorTexture(lr, lg, lb, 1); h.bg:SetColorTexture(C("panel"))
  h.ring:ClearAllPoints(); h.ring:SetPoint("TOPLEFT", 12, -10); local xp, xm = N(G("UnitXP", "player")), N(G("UnitXPMax", "player")); paintRing(h.ring, pl.level or 0, xp and xm and xm > 0 and math.min(1, xp / xm) or nil)
  local race = G("UnitRace", "player"); race = type(race) == "string" and not A.IsSecret(race) and race or nil; local rest = G("IsResting") == true
  h.name:ClearAllPoints(); h.name:SetPoint("TOPLEFT", 98, -13); txt(h.name, pl.name); h.name:SetTextColor(C("text")); h.l1:ClearAllPoints(); h.l1:SetPoint("TOPLEFT", 98, -42); txt(h.l1, (pl.class or "") .. (race and ("  \194\183  " .. race) or "")); h.l1:SetTextColor(C("dim"))
  h.l2:ClearAllPoints(); h.l2:SetPoint("TOPLEFT", 98, -58); txt(h.l2, (pl.zone or "") .. (rest and "  \194\183  Resting" or "")); h.l2:SetTextColor(C("dim")); h.who:ClearAllPoints(); h.who:SetPoint("TOPLEFT", 8, -8); h.who:SetSize(slim and w - 16 or 240, 78)
  local cur = cfg().hstat or "progress"
  if not h.pf then h.pf = CreateFrame("Frame", nil, h); h.pf.pool, h.pf.used = {}, {}; h.pf:SetHeight(28) end; h.pf.used = {}
  local _, px = U.Subs(h.pf, { { "progress", "Progress", "star", "Experience, money, bags and gear." }, { "combat", "Combat", "combat", "Your records from every fight." }, { "char", "Character", "person", "Health, power, armor and your two best stats." } }, cur, function(k) cfg().hstat = k; S.Layout() end, 0, w)
  h.pf:SetWidth(px); h.pf:ClearAllPoints(); h.pf:SetPoint("TOPRIGHT", -12, slim and -88 or -32)
  local st = heroStats(cur, pl); local gap = 6; local sw = math.floor((w - 24 - gap * (math.max(1, #st) - 1)) / math.max(1, #st)); local r, g, b3 = C("accent")
  for i = 1, math.max(#st, #h.st) do
    local c = h.st[i]
    if st[i] then
      if not c then c = CreateFrame("Frame", nil, h); c:SetHeight(42); c.bg = RT(c, "BACKGROUND", 0, "small"); c.bg:SetAllPoints(); c.bar = c:CreateTexture(nil, "ARTWORK"); c.bar:SetWidth(3); c.bar:SetPoint("TOPLEFT", 0, -3); c.bar:SetPoint("BOTTOMLEFT", 0, 3); c.l = fs(c, "GameFontDisableSmall", "statL"); c.l:SetPoint("TOPLEFT", 10, -5); c.v = fs(c, "GameFontNormal", "statV"); c.v:SetPoint("BOTTOMLEFT", 10, 6); h.st[i] = c end
      c:ClearAllPoints(); c:SetPoint("BOTTOMLEFT", 12 + (i - 1) * (sw + gap), 10); c:SetWidth(sw); local ir, ig, ib = C("panel"); c.bg:SetColorTexture(mix(ir, ig, ib, 0, 0, 0, ns.Theme.Theme().light and .08 or .32)); c.bar:SetColorTexture(r, g, b3, 1)
      txt(c.l, st[i][1], sw - 12); c.l:SetTextColor(C("dim")); c.v:SetWidth(0); txt(c.v, st[i][2]); c.v:SetTextColor(C("text")); if ns.FitText and (tonumber(c.v:GetStringWidth()) or 0) > sw - 13 then ns.FitText(c.v, sw - 13) end; c:Show()
    elseif c then c:Hide() end
  end
  local y = HH + 10
  -- your other characters
  local alts = M.IsOn("altview") and U.Alts() or {}
  if #alts > 0 then
    y = U.Sec(p, "Alts", 0, y, w); local AW = 64; local n = math.min(3, #alts, math.max(1, math.floor((w - AW) / 150))); local tw = math.floor((w - AW - 7 * n) / n); local ax = 0
    local function open(g) S.OpenModule("altview"); if g and ns.AltsView then ns.AltsView.sel = g; S.Layout() end end
    for i = 1, n do
      local e = alts[i]; local c = classRGB(e.r.classKey); local b = tile(p, ax, y, tw, 46, c); ax = ax + tw + 7; b.ico:Hide(); b.num:Show(); txt(b.num, tostring(e.r.level or "?")); c = b.c; b.num:SetTextColor(c[1], c[2], c[3])
      tileText(b, tw, altName(e.r, alts), e.r.zone or "", altNote(e.r), c); b.s:SetTextColor(C("dim")); tipOn(b, e.r.name, ("Level %s %s. Click for this character's page."):format(tostring(e.r.level or "?"), e.r.class or "")); b:SetScript("OnClick", function() open(e.g) end)
    end
    if not p.all then local b = CreateFrame("Button", nil, p); p.all = b; b.edge = RT(b, "BACKGROUND", -3, "tile"); b.edge:SetAllPoints(); b.bg = RT(b, "BACKGROUND", -2, "tile"); b.bg:SetPoint("TOPLEFT", 1, -1); b.bg:SetPoint("BOTTOMRIGHT", -1, 1); b.t = fs(b, "GameFontHighlightSmall", "value"); b.t:SetPoint("CENTER", 0, 7); b.s = fs(b, "GameFontDisableSmall", "small"); b.s:SetPoint("CENTER", 0, -8); tipSetup(b); tipOn(b, "Alts", "All your characters on one page.") end
    local b = p.all; b:SetSize(AW, 46); b:ClearAllPoints(); b:SetPoint("TOPLEFT", w - AW, -y); b.edge:SetColorTexture(r, g, b3, 1); b.bg:SetColorTexture(onBg(r, g, b3, .2)); txt(b.t, "All"); b.t:SetTextColor(C("text")); txt(b.s, (#alts + 1) .. " chars"); b.s:SetTextColor(C("dim")); b:SetScript("OnClick", function() open() end); b:Show()
    y = y + 46 + 10
  elseif p.all then p.all:Hide() end
  -- Next at the left, Guides at the right (under each other in a narrow window)
  local stack = w < 470; local cw = stack and w or math.floor((w - 12) / 2); local steps, dgName = S.HomeSteps(pl); local L = {}
  for _, s in ipairs(steps) do L[#L + 1] = s end
  local function fact(t, v, area, fn, ic) L[#L + 1] = { t = t, v = v, area = area, fn = fn, ic = ic } end
  local bu, bt = ns.State.Bags(); if bt and bt > 0 and bt - bu > 4 then fact("Bags", bu .. " / " .. bt, "gear", function() S.SubGo("gear", "bags") end, "bag") end
  local rs = N(G("GetXPExhaustion")); if rs and rs > 0 and xm and xm > 0 then fact("Rested", big(rs) .. " XP", "me", function() S.Go("me") end, "target") end
  for _, e in ipairs(alts) do if e.r.newMail or (tonumber(e.r.mail) or 0) > 0 then fact(altName(e.r, alts) .. " mail", e.r.newMail and "New" or tostring(e.r.mail), "tools", function() S.OpenModule("altview") end, "scroll"); break end end
  local bp, br; for nm, pr in pairs(ns.State.Professions()) do if ns.AltsProf and ns.AltsProf[nm] or S.PROFSET[nm] then if pr.max and pr.max > 0 and pr.rank < pr.max and (not br or pr.rank > br.rank or (pr.rank == br.rank and nm < bp)) then bp, br = nm, pr end end end
  if bp then fact(bp, br.rank .. " / " .. br.max, "profs", function() S.Go("profs") end, "hammer") end
  local total = #L; local max = S.stepsAll and 12 or 6; if total > max then for i = total, max, -1 do L[i] = nil end; L[max] = { t = ("+%d more"):format(total - max + 1), v = "", area = "home", fn = function() S.stepsAll = true; S.Layout() end, ic = "list" } elseif S.stepsAll and total > 6 then L[#L + 1] = { t = "Show less", v = "", area = "home", fn = function() S.stepsAll = nil; S.Layout() end, ic = "list" } end
  local y1 = U.Sec(p, "Next", 0, y, cw)
  if not p.next then local n = CreateFrame("Frame", nil, p); p.next = n; n.edge = RT(n, "BACKGROUND", -3, "tile"); n.edge:SetAllPoints(); n.bg = RT(n, "BACKGROUND", -2, "tile"); n.bg:SetPoint("TOPLEFT", 1, -1); n.bg:SetPoint("BOTTOMRIGHT", -1, 1); n.rows = {} end
  local nx = p.next; nx:ClearAllPoints(); nx:SetPoint("TOPLEFT", 0, -y1); nx:SetSize(cw, math.max(1, #L) * 34 + 4); nx.edge:SetColorTexture(lr, lg, lb, 1); nx.bg:SetColorTexture(C("panel"))
  for i = 1, math.max(#L, #nx.rows) do
    local e, b = L[i], nx.rows[i]
    if e then
      if not b then
        b = CreateFrame("Button", nil, nx); b:SetHeight(34); nx.rows[i] = b; b.hl = b:CreateTexture(nil, "BORDER"); b.hl:SetPoint("TOPLEFT", 4, -1); b.hl:SetPoint("BOTTOMRIGHT", -4, 1); b.hl:SetColorTexture(1, 1, 1, .06); b.hl:Hide(); b.ln = b:CreateTexture(nil, "ARTWORK"); b.ln:SetHeight(1); b.ln:SetPoint("BOTTOMLEFT", 6, 0); b.ln:SetPoint("BOTTOMRIGHT", -6, 0); b.ln:SetColorTexture(1, 1, 1, .06)
        b.chip = RT(b, "ARTWORK", nil, "small"); b.chip:SetSize(24, 24); b.chip:SetPoint("LEFT", 8, 0); b.ico = b:CreateTexture(nil, "OVERLAY"); b.ico:SetSize(15, 15); b.ico:SetPoint("CENTER", b.chip); b.t = fs(b, "GameFontHighlightSmall", "label"); b.v = fs(b, "GameFontDisableSmall", "sub"); b.v:SetPoint("RIGHT", -10, 0); tipSetup(b)
        b:HookScript("OnEnter", function(s) s.hl:Show() end); b:HookScript("OnLeave", function(s) s.hl:Hide() end)
      end
      b:ClearAllPoints(); b:SetPoint("TOPLEFT", 0, -2 - (i - 1) * 34); b:SetWidth(cw); b.ln:SetShown(i < #L); local a = S.AreaOf(e.area); local styled = ns.Theme.Style(); local cr, cg, cb = S.Chip(a); if styled then cr, cg, cb = r, g, b3 end; cr, cg, cb = ink(cr, cg, cb)
      b.chip:SetColorTexture(onBg(cr, cg, cb, .24)); S.SetIcon(b.ico, a.ic, e.ic or S.GLYPHOF[e.area], cr, cg, cb); b.v:SetWidth(0); txt(b.v, e.v or ""); b.v:SetTextColor(C("muted")); local vw = math.ceil(tonumber(b.v:GetStringWidth()) or 0) + 1; b.v:SetJustifyH("RIGHT"); b.v:SetWidth(vw)
      b.t:ClearAllPoints(); b.t:SetPoint("LEFT", 41, 0); b.t:SetWidth(0); txt(b.t, e.t); b.t:SetTextColor(C("text")); local room = cw - 41 - vw - 18; if ns.FitText and (tonumber(b.t:GetStringWidth()) or 0) > room then ns.FitText(b.t, room) end; b.t:SetWidth(room)
      tipOn(b, e.t, e.tip or (e.v ~= "" and e.v or nil)); b:SetScript("OnClick", S.PopT("step:" .. e.t, e.fn)); b:Show()
    elseif b then b:Hide() end
  end
  if #L == 0 then nx:Hide() else nx:Show() end
  local yn = y1 + math.max(1, #L) * 34 + 14
  local gx, gy = stack and 0 or cw + 12, stack and yn or y; local y2 = U.Sec(p, "Guides", gx, gy, cw); local tw = math.floor((cw - 7) / 2)
  local unspent = N(G("GetUnspentTalentPoints")) or 0; local top; for nm in pairs(S.PROFSET) do local pr = ns.State.Professions()[nm]; if pr and (not top or pr.rank > top[2]) then top = { nm, pr.rank } end end
  local T2 = { { "combat", "Rotation", "Helper", "combat", mod = "nextpress" }, { "me", "Talents", unspent > 0 and (unspent .. " to spend") or "Build", "talents", mod = "talents" }, { "gear", "Upgrades", "Bags", "shield", sub = { "gear", "up" }, mod = "gear" }, { "world", "Quests", pl.zone ~= "" and pl.zone or "Where to go", "mappin", mod = "places" },
    { "world", "Dungeons", dgName or "Loot", "door", mod = "journal", c = { .204, .776, .91 } }, { "profs", "Professions", top and (top[1] .. " " .. top[2]) or "Crafts", "hammer", go = "profs" }, { "tools", "Keybinds", "Spells", "keyboard", mod = "keys" }, { "gear", "Shopping", "Vendor", "coin", sub = { "gear", "shop" }, mod = "vendor", c = { 1, .81, .29 } } }
  local i = 0
  for _, e in ipairs(T2) do
    if e.go or M.Get(e.mod) then
      local a = S.AreaOf(e[1]); local c = e.c or { S.Chip(a) }; local b = tile(p, gx + (i % 2) * (tw + 7), y2 + math.floor(i / 2) * 53, tw, 46, c); i = i + 1
      b.num:Hide(); b.ico:Show(); c = b.c; S.SetIcon(b.ico, a.ic, e[4], c[1], c[2], c[3]); tileText(b, tw, e[2], e[3]); b.s:SetTextColor(c[1], c[2], c[3]); local d = e.mod and M.Get(e.mod); tipOn(b, d and d.label or e[2], (d and d.features and d.features[1] or a.hint or "") .. "\n|cff9aa0b5Shift-click: pin.|r")
      b:SetScript("OnClick", function() if _G.IsShiftKeyDown and IsShiftKeyDown() then S.TogglePin(e.go and ("go:" .. e.go) or ("mod:" .. e.mod)) elseif e.go then S.Go(e.go) elseif e.sub then S.SubGo(e.sub[1], e.sub[2]) else S.OpenModule(e.mod) end end)
      if S.NewTag then S.NewTag(b, e.mod and ns.News and ns.News.Module(e.mod)) end
    end
  end
  local yb = math.max(yn, y2 + math.ceil(i / 2) * 53 + 4)
  -- 5.0.770: a Gold strip under the lists: what you carry, toward your goal, with what you hold and what your alts hold. Click opens the Gold guide.
  do
    local G, PLs = ns.Gold, ns.PageList
    local okG, su = false, nil
    if G and G.Summary and PLs and PLs.Hero and M.IsOn and M.IsOn("gold") then okG, su = pcall(G.Summary) end
    if okG and type(su) == "table" then
      local hh = p.goldH
      if not hh then hh = CreateFrame("Button", nil, p); p.goldH = hh; hh.hl = hh:CreateTexture(nil, "HIGHLIGHT"); hh.hl:SetAllPoints(); hh.hl:SetColorTexture(1, .82, .3, .05)
        hh:SetScript("OnClick", function() if ns.Gold and ns.Gold.Open then ns.Gold.Open() end end); tipOn(hh, "Gold", "Your gold plan: what to sell, craft and gather toward your goal. Click to open it."); tipSetup(hh) end
      hh:ClearAllPoints(); hh:SetPoint("TOPLEFT", 0, -yb); hh:SetSize(w, 96); hh:Show()
      local p1 = su.goal > 0 and math.min(1, su.have / su.goal) or 0; local p2 = su.goal > 0 and math.min(1, (su.have + su.hold + su.alts) / su.goal) or 0
      PLs.Hero(hh, { icon = "Interface\\Icons\\INV_Misc_Coin_17", tint = { 1, .82, .3 }, a = su.haveText, b = "of " .. su.goalText .. " goal",
        chips = { { "Hold", "|cff60d96a+" .. su.holdText .. "|r", { .38, .85, .42 } }, { "Alts", "|cff73b8ff+" .. su.altsText .. "|r", { .45, .72, 1 } }, { "Left", su.left > 0 and su.leftText or "|cff60d96acovered|r", su.left > 0 and { 1, .47, .4 } or { .38, .85, .42 } } },
        bar = p1, barl = math.floor(p1 * 100) .. "% now", barr = math.floor(p2 * 100) .. "% after selling" }, w, { 1, .82, .3 })
      yb = yb + 104
    elseif p.goldH then p.goldH:Hide() end
  end
  -- a tip, one line
  if not p.tip then local t = CreateFrame("Frame", nil, p); p.tip = t; t:SetHeight(28); t.ico = t:CreateTexture(nil, "OVERLAY"); t.ico:SetSize(15, 15); t.ico:SetPoint("LEFT", 4, 0); t.t = fs(t, "GameFontDisableSmall", "sub"); t.t:SetPoint("LEFT", 26, 0); t.nx = W.Button(t, ">", nil, 22, 18); t.nx:SetPoint("RIGHT", 0, 0); t.pv = W.Button(t, "<", nil, 22, 18); t.pv:SetPoint("RIGHT", t.nx, "LEFT", -4, 0) end
  local t = p.tip; f.tipN = f.tipN or ((tonumber(date and date("%j")) or 1) % #TIPS + 1); t:ClearAllPoints(); t:SetPoint("TOPLEFT", 0, -yb); t:SetWidth(w); S.SetIcon(t.ico, nil, "bulb", r, g, b3); txt(t.t, TIPS[f.tipN], w - 80); t.t:SetTextColor(C("dim"))
  t.nx:SetScript("OnClick", function() f.tipN = f.tipN % #TIPS + 1; S.Layout() end); t.pv:SetScript("OnClick", function() f.tipN = (f.tipN - 2) % #TIPS + 1; S.Layout() end)
  U.End(p, yb + 30)
end

-- ---------- the area pages: a few sub-pages, each with its features as rows ----------
local SUB = {
  profs = { { "mine", "Yours", "hammer", {} }, { "help", "Helpers", "grid", { "professions", "profplan", "crafts", "profit", "disenchant", "fishing", "sparkle", "tracking" } } },
  combat = { { "fight", "Fight", "combat", { "nextpress", "lab", "dothint", "coach", "combattext" } }, { "review", "Review", "list", { "combat", "stats", "improve" } }, { "alerts", "Alerts", "bell", { "alerts", "manaalert", "checks", "gearstatus", "dungeonbar" } }, { "use", "Supplies", "bag", { "heal", "manaitems", "food", "boosts" } }, { "class", "Class", "person", { "pet", "druid", "stones" } } },
  world = { { "map", "Map", "mappin", { "places", "adventure", "journal", "mapicons", "travel", "pvpzone", "sleepbag" } }, { "units", "Creatures", "target", { "nameplates", "world", "mobwhy", "worth" } }, { "party", "Party", "person", { "partybuffs", "revive" } }, { "alerts", "Alerts", "bell", { "smartalerts", "toasts" } } },
  gear = { { "up", "Upgrades", "shield", { "gear", "gearfind", "upgrades", "rollwin", "dropup" } }, { "bags", "Bags", "bag", { "items", "bags", "bankmove", "account", "wanted", "loot" } }, { "shop", "Shopping", "coin", { "gold", "vendor", "prices", "auction", "ahadvisor", "sellwhere", "bestfor", "ledger" } }, { "sets", "Sets", "grid", { "style", "track", "rarecard" } } },
  me = { { "char", "Character", "person", {} }, { "class", "Class", "talents", { "talents", "trainer", "classguide", "tames", "levelup" } }, { "alts", "Alts", "list", { "altview", "custom" } } },
  learn = { { "guides", "Guides", "book", { "guides", "glossary", "gems", "legacy" } }, { "start", "Start", "star", { "setup", "tour", "showcase", "thanks" } } },
  tools = { { "help", "Helpers", "check", { "qol", "smallhelp", "keys", "autoask", "macroranks", "manadrink", "manacoach", "reagents", "eatbar" } }, { "party", "Party", "person", { "party", "chat", "groupwins", "rolltrack", "castwatch", "gatherturn" } }, { "screen", "Screen", "target", { "itemtip", "unittip", "tipcursor", "frames", "gamemenu", "launcher", "mood" } }, { "mail", "Manage", "scroll", { "mail", "mailmove", "remind", "addons", "profiles", "history", "errorlog" } } },
}
S.SUB = SUB
function S.SubGo(area, key) cfg().sub = cfg().sub or {}; cfg().sub[area] = key; S.Go(area) end
local INV = { INVTYPE_HEAD = { 1 }, INVTYPE_NECK = { 2 }, INVTYPE_SHOULDER = { 3 }, INVTYPE_CHEST = { 5 }, INVTYPE_ROBE = { 5 }, INVTYPE_WAIST = { 6 }, INVTYPE_LEGS = { 7 }, INVTYPE_FEET = { 8 }, INVTYPE_WRIST = { 9 }, INVTYPE_HAND = { 10 }, INVTYPE_FINGER = { 11, 12 }, INVTYPE_TRINKET = { 13, 14 }, INVTYPE_CLOAK = { 15 },
  INVTYPE_WEAPON = { 16, 17 }, INVTYPE_WEAPONMAINHAND = { 16 }, INVTYPE_2HWEAPON = { 16 }, INVTYPE_WEAPONOFFHAND = { 17 }, INVTYPE_SHIELD = { 17 }, INVTYPE_HOLDABLE = { 17 }, INVTYPE_RANGED = { 18 }, INVTYPE_RANGEDRIGHT = { 18 }, INVTYPE_THROWN = { 18 }, INVTYPE_RELIC = { 18 } }
local SLOTS = { { 1, "Head" }, { 5, "Chest" }, { 7, "Legs" }, { 16, "Weapon" }, { 10, "Hands" }, { 8, "Feet" }, { 3, "Shoulders" }, { 15, "Cloak" }, { 9, "Wrists" }, { 6, "Waist" }, { 17, "Off hand" }, { 18, "Ranged" }, { 2, "Neck" }, { 11, "Ring" }, { 12, "Ring 2" }, { 13, "Trinket" }, { 14, "Trinket 2" } }
local BARE = { [1] = "Head", [2] = "Neck", [3] = "Shoulder", [5] = "Chest", [6] = "Waist", [7] = "Legs", [8] = "Feet", [9] = "Wrists", [10] = "Hands", [11] = "Finger", [12] = "Finger", [13] = "Trinket", [14] = "Trinket", [15] = "Chest", [16] = "MainHand", [17] = "SecondaryHand", [18] = "Ranged" }
local function itemOf(link) -- name, quality colour, item level, picture
  if type(link) ~= "string" then return nil end
  local nm, _, q, lv = nil, nil, nil, nil; if ns.Api.Old.GetItemInfo then nm, _, q, lv = A.Safe(ns.Api.Old.GetItemInfo, link) end
  local hex = link:match("|cff(%x%x%x%x%x%x)"); local c = q and _G.ITEM_QUALITY_COLORS and _G.ITEM_QUALITY_COLORS[q]
  c = c and { c.r, c.g, c.b } or hex and { tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255 } or nil
  return nm or link:match("%[(.-)%]"), c, tonumber(lv), select(5, A.ItemFast(link))
end
local function slotRows()
  local up, GR = {}, ns.Modules.IsOn("gear") and ns.Modules.Load("gear") and ns.Gear
  if GR and GR.Upgrades then
    pcall(GR.Rebuild)
    for _, c in ipairs(GR.Upgrades()) do local loc = c.link and ns.Api.Old.GetItemInfo and select(9, A.Safe(ns.Api.Old.GetItemInfo, c.link)); for _, s in ipairs(INV[loc or ""] or {}) do if not up[s] then up[s] = c; break end end end
  end
  local out, two = {}, false; local ml = G("GetInventoryItemLink", "player", 16); if type(ml) == "string" and ns.Api.Old.GetItemInfo then two = select(9, A.Safe(ns.Api.Old.GetItemInfo, ml)) == "INVTYPE_2HWEAPON" end
  for _, s in ipairs(SLOTS) do
    local link = G("GetInventoryItemLink", "player", s[1]); link = type(link) == "string" and link or nil; local u = up[s[1]]; local kind = u and "Upgrade" or link and "Keep" or "Empty"
    if not (s[1] == 17 and two and not link and not u) then
      local r, g, b = C(kind == "Upgrade" and "warn" or kind == "Keep" and "good" or "bad"); local tex = link and G("GetInventoryItemTexture", "player", s[1])
      local nm, qc, lv, ptx = itemOf(link); local unm, uqc, _, utx = itemOf(u and u.link); local sub = s[2] .. (lv and lv > 1 and "  " .. lv or "")
      if unm then local k = uqc or { 1, 1, 1 }; if k[2] < .6 then k = { k[1] + (1 - k[1]) * .3, k[2] + (1 - k[2]) * .3, k[3] + (1 - k[3]) * .3 } end sub = s[2] .. "  >  " .. ("|cff%02x%02x%02x%s|r"):format(math.floor(k[1] * 255), math.floor(k[2] * 255), math.floor(k[3] * 255), unm) end
      out[#out + 1] = { t = nm or "Empty", s = sub, tc = qc, pic = tex or ptx or "Interface\\PaperDoll\\UI-PaperDoll-Slot-" .. (BARE[s[1]] or "Chest"), dimPic = not link, pic2 = utx, q2 = uqc, name = s[2], v = not utx and (link and kind or u and kind) or nil, vc = { r, g, b }, c = { r, g, b }, icon = S.IconStyle() == "game" and tex or nil, glyph = (s[1] == 16 or s[1] == 17 or s[1] == 18) and "combat" or (s[1] == 2 or s[1] > 10 and s[1] < 15) and "target" or "shield", link = link, up = u,
        click = function() if u and ns.Modules.Get("gear") then local act = S.OpenAction("gear") or (ns.Modules.Get("gear").actions or {})[1]; if act then pcall(act[2]); return end end S.OpenModule("gearfind") end }
    end
  end
  return out
end
-- Me > Class and Me > Alts: what is waiting for this character above the features (they were a few rows over an empty page)
function S.MeMore(p, sel, y, w)
  if sel[1] == "alts" then
    local alts = U.Alts(); if #alts == 0 then return y end
    local l = {}
    for i, e in ipairs(alts) do
      if i > 12 then break end
      local r = e.r; l[i] = { t = altName(r, alts) .. "  " .. tostring(r.level or "?"), s = (r.zone and r.zone ~= "" and r.zone) or r.class or "", v = altNote(r), c = classRGB(r.classKey), glyph = "person", pic = ns.Window.ClassIcon and ns.Window.ClassIcon(r.classKey) or nil, tip = ("Level %s %s. Click for this character's page."):format(tostring(r.level or "?"), r.class or ""),
        click = function() S.OpenModule("altview"); if ns.AltsView then ns.AltsView.sel = e.g; S.Layout() end end }
    end
    y = U.Sec(p, "Alts  " .. #alts, 0, y, w); return U.Grid(p, l, y, w, 42)
  end
  local l = {}; local un = N(G("GetUnspentTalentPoints")) or 0
  if un > 0 then l[1] = { t = un .. (un == 1 and " talent point" or " talent points"), s = "To spend", glyph = "talents", area = S.AreaOf("me"), click = function() S.OpenModule("talents") end } end
  if ns.Modules.IsOn("trainer") and ns.Modules.Load("trainer") and ns.PageRows and ns.PageRows.trainer then
    local ok, rows = pcall(ns.PageRows.trainer)
    for _, e in ipairs(ok and type(rows) == "table" and rows or {}) do if not e.head and #l < 10 then l[#l + 1] = { t = e.a, s = e.b, v = e.tag, icon = e.icon, pic = e.icon, area = S.AreaOf("me"), tip = "At your trainer. Click for the whole list.", click = function() S.OpenModule("trainer") end } end end
  end
  if #l == 0 then return y end
  y = U.Sec(p, "Waiting for you", 0, y, w); return U.Grid(p, l, y, w, 42)
end
function S.PageArea(f, a, w, h)
  local p = U.Begin(f, "area"); p:SetWidth(w); local mods = {}; for _, k in ipairs(S.ModulesOf(a.key)) do if ns.Modules.Status(k) ~= "notrelevant" then mods[#mods + 1] = k end end
  local have, seen, subs = {}, {}, {}; for _, k in ipairs(mods) do have[k] = true end
  for _, s in ipairs(SUB[a.key] or {}) do local keys = {}; for _, k in ipairs(s[4]) do if have[k] then keys[#keys + 1] = k; seen[k] = true end end; if #keys > 0 or s[1] == "char" or s[1] == "mine" then subs[#subs + 1] = { s[1], s[2], s[3], nil, keys = keys } end end
  local rest = {}; for _, k in ipairs(mods) do if not seen[k] then rest[#rest + 1] = k end end; if #rest > 0 then subs[#subs + 1] = { "more", "More", "grid", nil, keys = rest } end
  cfg().sub = cfg().sub or {}; local cur = cfg().sub[a.key]; local sel; for _, s in ipairs(subs) do if s[1] == cur then sel = s end end; sel = sel or subs[1]
  for _, s in ipairs(subs) do local n = {}; for _, k in ipairs(s.keys) do local d = ns.Modules.Get(k); n[#n + 1] = (S.Tags[k] or {})[1] or d.label end; s[4] = #n > 0 and table.concat(n, ", ") or s[1] == "mine" and "Your professions, what to do next and what you can learn." or "Your numbers and your gear."; for _, k in ipairs(s.keys) do if ns.News and ns.News.Module(k) then s.new = true end end end
  local y = 0
  if not sel then U.End(p, 1); S.EmptyCard(f, a, w, "Nothing here for your character", "Features that fit your class and game appear on this page.", 8); return end
  if f.empty then f.empty:Hide() end
  if #subs > 1 then y = U.Subs(p, subs, sel[1], function(k) cfg().sub[a.key] = k; S.Layout() end, 2, w) end
  if a.key == "profs" and sel[1] == "mine" then if p.areaH then p.areaH:Hide() end; U.End(p, y); S.PageProfs(f, a, w, y); return end
  -- 5.0.776: a banner under the tabs of a feature page: the page's picture and colour, how many of its features are on, and what this tab holds
  if p.areaH then p.areaH:Hide() end
  do
    local PLs = ns.PageList
    if PLs and PLs.Hero and not (a.key == "me" and sel[1] == "char") and not (a.key == "gear" and sel[1] == "up") and #sel.keys > 0 then
      local on, off, tot = 0, 0, 0
      for _, k in ipairs(mods) do tot = tot + 1; if ns.Modules.Enabled(k) then on = on + 1 else off = off + 1 end end
      local hh = p.areaH; if not hh then hh = CreateFrame("Frame", nil, p); p.areaH = hh end
      hh:ClearAllPoints(); hh:SetPoint("TOPLEFT", 0, -(y + 2)); hh:SetSize(w, 96); hh:Show()
      local c = a.c or { .6, .7, 1 }
      PLs.Hero(hh, { icon = a.ic, tint = c, a = a.label, b = a.hint or "",
        chips = { { "On", tostring(on), { .38, .85, .42 }, { "On", "Features of this page that are switched on." } },
          { "Off", tostring(off), { .62, .66, .74 }, { "Off", "Features of this page that are switched off. Each row has its own switch." } },
          a.key == "me" and sel[1] == "alts" and { "Alts", tostring(#U.Alts()), c, { "Alts", "Your other characters, the ones listed below." } } or { sel[2] or "Here", tostring(#sel.keys), c, { sel[2] or "Here", "Features on this tab." } } },
        bar = tot > 0 and on / tot or 0, barl = on .. " of " .. tot .. " on", barr = "" }, w, c)
      y = y + 104
    end
  end
  if a.key == "gear" and sel[1] == "up" then
    local rows = slotRows(); y = U.Sec(p, "Slots", 0, y, w); local n = 0; for _, o in ipairs(rows) do if o.up then n = n + 1 end end
    y = U.Grid(p, rows, y, w, 40, 6, w >= 760 and 3 or nil)
    for i, o in ipairs(rows) do local b = p.pool.row[p.used.row - #rows + i]; b.link, b.upc = o.link, o.up; if not b.slotTip then b.slotTip = true; b:HookScript("OnEnter", function(s) if not (GameTooltip and (s.link or s.upc)) or s.tt then return end S.TipAt(s); pcall(GameTooltip.SetHyperlink, GameTooltip, s.upc and s.upc.link or s.link); if s.upc then GameTooltip:AddLine("In your bags. Click for the list.", .4, 1, .4) end GameTooltip:Show() end) end end
  end
  if a.key == "me" and sel[1] ~= "char" and #sel.keys > 0 then y = S.MeMore(p, sel, y, w) end
  if a.key == "me" and sel[1] == "char" then U.End(p, y); local nb = S.CharInfo(f, a, w, y + 2); S.CharDoll(f, a, w, (nb or y) + 8); return end
  local l = features(sel.keys); if #l > 0 then if y > 60 or #subs < 2 then y = U.Sec(p, #subs < 2 and a.label or "Features", 0, y, w) end; y = U.Grid(p, l, y, w, 42) end
  if a.key ~= "me" then S.HiddenNote(f, a, S.ModulesOf(a.key)) end
  U.End(p, y)
end

-- ---------- Settings: Look, Windows, Screen, Alerts, Detect, All ----------
-- cfg().sec stays the one thing that says where you are (links from elsewhere use it): every section belongs to one of the six buttons
local TOP = { { "general", "Look", "star", "Theme, colour, text and sizes." }, { "cards", "Windows", "grid", "The dock, the cards and where messages go." }, { "tips", "Screen", "target", "Tooltips, nameplates, combat text and what is drawn over the game." }, { "alerts", "Alerts", "bell", "Everything that warns you, and what Mentor does by itself." }, { "detect", "Detect", "shield", "Step aside when another addon does the same." } }
local OF = { looks = "general", plates = "tips", ctext = "tips", profs = "tips", auto = "tips" }
local ALERTS = { "alerts", "smartalerts", "manaalert", "checks", "partybuffs", "revive", "gearstatus", "rarecard", "levelup", "upgrades", "groupwins", "rolltrack", "castwatch", "pvpzone", "remind", "custom", "errorlog", "toasts" }
local AUTO = { "autoask", "qol", "smallhelp", "manadrink", "macroranks", "mailmove", "gatherturn", "sleepbag" }
local function shellSet(k, v) cfg()[k] = v; if S.win and S.win.Apply then S.win:Apply() end; S.Layout() end
local function pct(label, get, set, lo, hi, st, tip) local v = math.floor(get() * 100 + .5); return { t = label, v = v .. "%", tip = tip .. " Right-click: 100%.", step = function(d) set(math.max(lo, math.min(hi, v + d * st)) / 100) end, click = function(_, b) if b == "RightButton" then set(1) end end } end
local function lookPage(f, p, w, y)
  local T, lk = ns.Theme, AzerothMentor5DB.look or {}; AzerothMentor5DB.look = lk
  y = U.Sec(p, "Theme", 0, y, w); local n = #T.themes; local cols = math.max(3, math.min(7, math.floor((w + 6) / 98))); local cw = math.floor((w - 6 * (cols - 1)) / cols); local cur = T.ThemeKey()
  for i, th in ipairs(T.themes) do
    local b = take(p, "theme", function() local b = CreateFrame("Button", nil, p); b.edge = RT(b, "BACKGROUND", -3, "btn"); b.edge:SetAllPoints(); b.bg = RT(b, "BACKGROUND", -2, "small"); b.bg:SetPoint("TOPLEFT", 1, -1); b.bg:SetPoint("BOTTOMRIGHT", -1, 1); b.w1 = b:CreateTexture(nil, "BACKGROUND", nil, -1); b.w2 = b:CreateTexture(nil, "ARTWORK"); b.t = fs(b, "GameFontHighlightSmall", "btn"); b.t:SetPoint("LEFT", 12, 0); tipSetup(b); return b end)
    b:SetSize(cw, 34); b:ClearAllPoints(); b:SetPoint("TOPLEFT", ((i - 1) % cols) * (cw + 6), -(y + math.floor((i - 1) / cols) * 40)); local on = th.key == cur; local ar, ag, ab = C("accent"); if on then b.edge:SetColorTexture(ar, ag, ab, 1) else b.edge:SetColorTexture(T.C("line", th.key)) end
    local br, bg, bb = T.C("bg", th.key); b.bg:SetColorTexture(br, bg, bb, 1); b.w1:Hide(); b.w2:Hide(); local cr, cg, cb = T.C("accent", th.key)
    b.w1:ClearAllPoints(); b.w1:SetPoint("TOPLEFT", 4, -1); b.w1:SetPoint("BOTTOMRIGHT", -4, 1); b.w2:ClearAllPoints()
    if th.style == "aurora" then W.Grad(b.w1, "H", cr, cg, cb, 0, cr, cg, cb, .5); b.w1:Show() elseif th.style == "banner" then W.Grad(b.w1, "V", cr, cg, cb, 0, cr, cg, cb, .75); b.w1:Show() elseif th.style == "edge" then b.w2:SetPoint("TOPLEFT", 1, -5); b.w2:SetPoint("BOTTOMLEFT", 1, 5); b.w2:SetWidth(4); b.w2:SetColorTexture(cr, cg, cb, 1); b.w2:Show()
    else b.w2:SetPoint("TOPRIGHT", -8, -10); b.w2:SetSize(14, 14); b.w2:SetColorTexture(T.C("btnHot", th.key)); b.w2:Show() end
    txt(b.t, th.label, cw - (th.style and 16 or 34)); b.t:SetTextColor(T.C("text", th.key)); if ns.FitText then ns.FitText(b.t, cw - (th.style and 16 or 34)) end; tipOn(b, th.label, th.note); b:SetScript("OnClick", function() T.SetTheme(th.key); S.Layout() end)
  end
  y = y + math.ceil(n / cols) * 40 + 4
  y = U.Sec(p, "Color", 0, y, w); local m = #T.accents; local aw = math.floor((w - 6 * (m - 1)) / m); local ck = T.AccentKey()
  for i, a in ipairs(T.accents) do
    local b = take(p, "acc", function() local b = CreateFrame("Button", nil, p); b.edge = RT(b, "BACKGROUND", -3, "btn"); b.edge:SetAllPoints(); b.sw = RT(b, "BACKGROUND", -2, "small"); b.sw:SetPoint("TOPLEFT", 2, -2); b.sw:SetPoint("BOTTOMRIGHT", -2, 2); b.t = fs(b, "GameFontNormalSmall", "small"); b.t:SetPoint("CENTER"); tipSetup(b); return b end)
    b:SetSize(aw, 28); b:ClearAllPoints(); b:SetPoint("TOPLEFT", (i - 1) * (aw + 6), -y); local c = T.AccentRGB(a.key); b.sw:SetColorTexture(c[1], c[2], c[3], 1); if a.key == ck then b.edge:SetColorTexture(C("text")) else b.edge:SetColorTexture(C("bg")) end
    txt(b.t, a.key == "class" and "Class" or a.key == "theme" and "Theme" or ""); b.t:SetTextColor(.04, .04, .06); tipOn(b, a.key == "class" and "Class" or a.key == "theme" and "Theme" or a.label, a.key == "class" and "Your class colour." or a.key == "theme" and "The theme's own colour." or nil); b:SetScript("OnClick", function() T.SetAccent(a.key); S.Layout() end)
  end
  y = y + 38; y = U.Sec(p, "Look", 0, y, w)
  local L = ns.Look; local g = {}
  g[#g + 1] = pct("Text", function() return (tonumber(lk.tsize) or 100) / 100 end, function(v) v = math.floor(v * 100 + .5); lk.tsize = v ~= 100 and v or nil; T.Refresh(); S.Layout() end, 70, 150, 5, "The size of Mentor's text.")
  g[#g + 1] = pct("Scale", function() return tonumber(cfg().scale) or 1 end, function(v) shellSet("scale", v) end, 50, 200, 5, "How big this window is.")
  g[#g + 1] = pct("Opacity", function() return tonumber(cfg().alpha) or 1 end, function(v) shellSet("alpha", v) end, 30, 100, 5, "How solid this window is.")
  local function sw(t, on, fn, tip) g[#g + 1] = { t = t, tog = on and true or false, onTog = fn, tip = tip, click = function() fn(not on) end } end
  sw("Line icons", S.IconStyle() == "line", function(v) if L and L.SetIconStyle then L.SetIconStyle(v and "line" or "game") end S.Layout() end, "Thin line icons. Off: the game's own icons.")
  sw("Tooltips", lk.tip ~= "game", function(v) if L and L.SetTip then L.SetTip("tip", v and "theme" or "game") else lk.tip = v and "theme" or "game" end S.Layout() end, "Tooltips take the theme too.")
  sw("Compact", cfg().compact, function(v) cfg().compact = v or nil; S.Layout() end, "Rows sit closer together.")
  sw("Icon tabs", cfg().icons, function(v) cfg().icons = v or nil; S.Layout() end, "Only icons on the tabs at the top, no names.")
  sw("Fade", lk.fade, function(v) if L and L.SetOpt then L.SetOpt("fade", v and true or "") else lk.fade = v or nil end S.Layout() end, "A short fade when a window opens.")
  y = U.Grid(p, g, y, w, 36); y = U.Sec(p, "More", 0, y, w)
  local function go(t, glyph, tip, fn) return { t = t, glyph = glyph, tip = tip, v = "Open", click = S.PopT("set:" .. t, fn) } end
  return U.Grid(p, { go("Fonts and tooltips", "star", "The font, the tooltip edge and the rest of the looks.", function() ns.Look.Show() end), go("Setup", "check", "The guided setup, step by step.", function() if ns.Load("tools") and ns.Setup then ns.Setup.Open() end end), go("What's new", "bulb", "What changed in each version.", function() ns.Dev.Notes() end), go("Profiles", "person", "Save your settings, or use them on another character.", function() S.OpenModule("profiles") end),
    go("Move over from 4.6", "book", "Takes your settings over from the old Mentor.", function() if ns.Load("tools") and ns.Migrate then ns.Migrate.Show() end end), go("Reset", "list", "What you changed from its default, each with a way back.", function() if S.win then S.win.flt = "changed" end S.Go("features") end) }, y, w, 36)
end
local function windowsPage(p, w, y)
  local D = W.cfg("dock"); local K = ns.Dock; y = U.Sec(p, "Dock", 0, y, w); local tm = ns.Settings.Get("toasts", "mentor") or "card"; local names = { card = "Card", chat = "Chat", off = "Off" }; local nxt = { card = "chat", chat = "off", off = "card" }
  y = U.Grid(p, {
    { t = "Dock", tog = not D.hidden, onTog = function(v) D.hidden = (not v) or nil; K.Layout(); S.Layout() end, tip = "Shows the dock." }, pct("Dock size", function() return tonumber(D.scale) or 1 end, function(v) D.scale = v; K.Layout(); S.Layout() end, 50, 200, 5, "How big the dock is."),
    { t = "Dock options", glyph = "sun", v = "Open", tip = "Everything the dock can do.", click = function() local dk = _G.AM5Dock; if dk and W.Options then W.Options(dk) end end }, { t = "Minimap list", tog = ns.Settings.Get("gamemenu", "btn") ~= false, onTog = function(v) ns.Modules.Load("gamemenu"); ns.Settings.Set("gamemenu", "btn", v); S.Layout() end, tip = "Mentor in the Esc menu and in the addon list at the minimap." },
    { t = "Messages", v = names[tm] or "Card", tip = "Where Mentor's own short lines go. Click: Card, Chat, Off.", click = function() ns.Settings.Set("toasts", "mentor", nxt[tm] or "card"); S.Layout() end }, { t = "Move windows", glyph = "mappin", v = "Move", tip = "Drag every window to its place.", click = function() if ns.Load("tools") and ns.Layout then ns.Layout.Move(true) end end } }, y, w, 36)
  y = U.Sec(p, "Docks", 0, y, w); local split = ns.Settings.Get("dock", "split") == true
  y = U.Grid(p, {
    { t = "Split", tog = split, onTog = function(v) ns.Settings.Set("dock", "split", v and true or false); K.Layout(); S.Layout() end, tip = "Off: one dock holds every card, except the ones you move yourself. On: cards are sorted over Combat, Bags, World and the Mentor dock." },
    { t = "Add", glyph = "grid", v = "New", tip = "Makes a new, empty dock. It shows once a card is moved to it: Shift+right-click a dock icon, or Shift+click a card below. Name it in its own cog options.", click = function() K.AddDock(); K.Layout(); S.Layout() end },
    { t = "Reset", glyph = "star", v = "Default", tip = "Back to one dock: every card returns to the Mentor dock.", click = function() K.ResetDocks(); S.Layout() end },
    { t = "Check", glyph = "list", v = "Report", tip = "Which card sits on which dock, in a window you can copy.", click = function() if ns.Load("tools") and ns.TestWin then ns.TestWin.Copy(K.DockReport()) end end } }, y, w, 36)
  -- every card: a switch, its size (- and +), a click wakes or snoozes it
  local l = {}; for _, ck in ipairs(K.Cards()) do if ck ~= "labsession" or ns.DevMode() then local title, icon, win = K.Info(ck); local cc = W.cfg("card_" .. ck); local snz = K.IsSnoozed(ck)
    l[#l + 1] = { t = title or ck, s = (snz and "Snoozed" or ("Size %d%%"):format(math.floor((cc.scale or 1) * 100 + .5))) .. "  |cff8890a0" .. K.DockName(K.DockOf(ck)) .. "|r", icon = icon or "Interface\\Icons\\INV_Misc_Note_01", dim = K.IsOff(ck), tog = not K.IsOff(ck), onTog = function() K.SetOff(ck, not K.IsOff(ck)); S.Layout() end, tip = (snz and "Click: wake it." or "Click: snooze it.") .. " Right-click: show it now. Shift+click: move it to the next dock. Cogwheel: size, opacity and look.",
      cog = function() local _, _, wn = K.Info(ck); if wn and W.Options then W.Options(wn) else ns.WinMgr.Show() end end, click = function(_, b) if _G.IsShiftKeyDown and _G.IsShiftKeyDown() then K.CycleCard(ck) elseif b == "RightButton" then K.Reopen(ck) elseif snz then K.Unsnooze(ck); if K.Reopen then K.Reopen(ck) end else K.Snooze(ck) end S.Layout() end } end end
  y = U.Sec(p, "Cards", 0, y, w); if #l == 0 then l[1] = { t = "No cards yet", s = "They appear when a feature has something to show.", glyph = "bulb" } end
  return U.Grid(p, l, y, w, 40)
end
local function detectPage(p, w, y)
  local l = {}; local M = ns.Modules
  for _, k in ipairs(M.Keys()) do local d = M.Get(k); if d and d.detect and not d.hidden and M.Status(k) ~= "notrelevant" and M.Status(k) ~= "soon" and not (d.devOnly and not ns.DevMode()) then
    local other = M.Other(k); local a = S.AreaOf(({ items = "gear", qol = "tools", party = "tools" })[d.area] or d.area)
    l[#l + 1] = { t = (S.Tags[k] or {})[1] or d.label, name = d.label, s = other and (tostring(other) .. " is on") or table.concat(d.detect, ", "), icon = d.icon or a.ic, area = a, tog = M.DetectOn(k) and true or false, onTog = function(v) M.SetDetect(k, v); S.Layout() end, first = other and true or false,
      tip = "Looks for: " .. table.concat(d.detect, ", ") .. (other and ("\n" .. tostring(other) .. " is loaded, so Mentor leaves this to it.") or ""), togTip = "On: Mentor steps aside when one of these is loaded. Off: Mentor does it anyway.", click = function() S.OpenModule(k) end }
  end end
  table.sort(l, function(x, y2) if x.first ~= y2.first then return x.first end return x.t < y2.t end)
  y = U.Sec(p, "Step aside for other addons", 0, y, w); return U.Grid(p, l, y, w, 42)
end
-- ---------- Features: the one list of everything, with its switches (5.0.810: Settings > All was the same list a second time; its switches and filters live here now) ----------
local FEATAREAS = { "combat", "world", "gear", "profs", "me", "learn", "tools" }
function S.PageFeatures(f, a, w, h)
  local M = ns.Modules; local flt = f.flt or "all"; if f.empty then f.empty:Hide() end
  S.Head(f, a, w, "Features", "Open one, switch it on or off, or see what you changed.")
  local p = U.Begin(f, "feat"); p:SetWidth(w)
  local groups, nAll, nOff, nNew = {}, 0, 0, 0
  for _, ak in ipairs(FEATAREAS) do
    local keys = {}
    for _, k in ipairs(S.ModulesOf(ak)) do
      if M.Status(k) ~= "notrelevant" then
        local off = M.Status(k) ~= "soon" and not M.Enabled(k); local nw = ns.News and ns.News.Module(k)
        nAll = nAll + 1; if off then nOff = nOff + 1 end; if nw then nNew = nNew + 1 end
        if flt == "all" or (flt == "off" and off) or (flt == "new" and nw) then keys[#keys + 1] = k end
      end
    end
    groups[#groups + 1] = { ak, keys }
  end
  local y = U.Subs(p, { { "all", "All " .. nAll, "list", "Every feature for your character." }, { "off", "Off " .. nOff, "code", "Features that are switched off." }, { "new", "New " .. nNew, "star", "The newest features you have not opened yet." }, { "changed", "Changed", "check", "Every setting you changed from its default, each with a way back." } }, flt, function(k) f.flt = k; f.featSeen = nil; S.Layout() end, 48, w)
  if flt == "changed" then if f.fsc then f.fsc:Hide(); if f.fsc.am5bar then f.fsc.am5bar:Hide() end end; U.End(p, y); S.SettingsBody(f, a, w, h, y); return end
  if f.sarea then f.sarea:Hide() end
  if not f.fsc then
    f.fsc = CreateFrame("ScrollFrame", nil, f.page); f.fsc:EnableMouseWheel(true); f.fch = CreateFrame("Frame", nil, f.fsc); f.fch.pool, f.fch.used = {}, {}; f.fsc:SetScrollChild(f.fch)
    f.fwheel = function(_, dl) S.Wheel(f.fsc, f.fch, dl, 50) end; f.fsc:SetScript("OnMouseWheel", f.fwheel)
  end
  local b = f.fch; for k in pairs(b.used) do b.used[k] = 0 end; local bw = w - 14
  f.fsc:ClearAllPoints(); f.fsc:SetPoint("TOPLEFT", f.page, "TOPLEFT", 0, -y); f.fsc:SetSize(w - 4, math.max(60, h - y)); b:SetWidth(bw); f.fsc:Show()
  local fold = f.ffold or {}; f.ffold = fold      -- 5.0.810: what you fold stays folded until you log out, not for ever (one group came back closed while the rest were open)
  local y2, any = 0, false
  for _, g in ipairs(groups) do
    local l = features(g[2]); table.sort(l, function(x, z) return x.t < z.t end)
    if #l > 0 then
      any = true; local shut = fold[g[1]] == true and flt == "all"
      local hb = take(b, "fold", function() local o = CreateFrame("Button", nil, b); o:SetHeight(18); tipSetup(o); tipOn(o, "Fold", "Click to fold or unfold this group."); return o end)
      hb:ClearAllPoints(); hb:SetPoint("TOPLEFT", 0, -y2); hb:SetWidth(bw); hb:SetScript("OnClick", function() fold[g[1]] = (not fold[g[1]]) or nil; S.Layout() end)
      y2 = U.Sec(b, (shut and "+  " or "-  ") .. S.AreaOf(g[1]).label .. "  " .. #l, 0, y2, bw)
      if not shut then y2 = U.Grid(b, l, y2, bw, 40, 6, bw >= 740 and 3 or nil) end
    end
  end
  if not any then S.EmptyCard(f, a, w, flt == "off" and "Nothing is switched off" or "Nothing new", flt == "off" and "Every feature for your character is on." or "You have opened every new feature.", y + 4) end
  U.End(b, y2 + 6); U.End(p, y)
  for _, pl in pairs(b.pool) do for _, o in ipairs(pl) do for _, x in ipairs({ o, o.sw or o, o.cog or o }) do if not x.am5wh and x.EnableMouseWheel and x.EnableMouse then x.am5wh = true; x:EnableMouseWheel(true); x:SetScript("OnMouseWheel", f.fwheel) end end end end      -- the wheel works over the rows, their switches and cogwheels too
  local mx = math.max(0, y2 + 6 - (h - y)); f.fsc:SetVerticalScroll(f.featSeen and math.min(tonumber(f.fsc:GetVerticalScroll()) or 0, mx) or 0); f.featSeen = true; S.ScrollBar(f.fsc, b)
end
function S.PageSettings(f, a, w, h)
  local sec = cfg().sec or "general"; f.flt = "all"; if sec == "more" or sec == "looks" then sec = "general"; cfg().sec = sec end; local cur = OF[sec] or sec      -- the All tab moved to Features
  local p = U.Begin(f, "set"); p:SetWidth(w); local top = {}; for i, t in ipairs(TOP) do top[i] = t end
  local y = U.Subs(p, top, cur, function(k) f.flt = "all"; cfg().sec = k; S.Layout() end, 2, w, true)
  if cur == "tips" then      -- these have their own body: each feature's settings laid out open, or the list of what you changed
    y = U.Subs(p, { { "tips", "Tooltips", "bulb" }, { "plates", "Nameplates", "target" }, { "ctext", "Combat text", "combat" }, { "profs", "Professions", "hammer" }, { "auto", "Helpers", "code" } }, sec, function(k) cfg().sec = k; S.Layout() end, y, w)
    if p.sc then p.sc:Hide(); if p.sc.am5bar then p.sc.am5bar:Hide() end end; U.End(p, y); S.SettingsBody(f, a, w, h, y); return
  end
  if f.sarea then f.sarea:Hide() end
  -- one scrolling body for the rest
  if not p.sc then p.sc = CreateFrame("ScrollFrame", nil, p); p.sc:EnableMouseWheel(true); p.sb = CreateFrame("Frame", nil, p.sc); p.sb.pool, p.sb.used = {}, {}; p.sc:SetScrollChild(p.sb); p.sc:SetScript("OnMouseWheel", function(sc, dl) S.Wheel(sc, p.sb, dl, 44) end) end
  local b = p.sb; for k in pairs(b.used) do b.used[k] = 0 end; local bw = w - 14; p.sc:ClearAllPoints(); p.sc:SetPoint("TOPLEFT", 0, -y); p.sc:SetSize(w - 4, math.max(60, h - y)); b:SetWidth(bw); p.sc:Show()
  local y2 = 0
  if cur == "cards" then y2 = windowsPage(b, bw, 0) elseif cur == "detect" then y2 = detectPage(b, bw, 0)
  elseif cur == "alerts" then y2 = U.Sec(b, "Alerts", 0, 0, bw); y2 = U.Grid(b, features(ALERTS), y2, bw, 42); y2 = U.Sec(b, "Does it for you", 0, y2, bw); y2 = U.Grid(b, features(AUTO), y2, bw, 42)
  else y2 = lookPage(f, b, bw, 0) end
  U.End(b, y2 + 6); U.End(p, h); local mx = math.max(0, y2 + 6 - (h - y)); if p.was ~= cur then p.was = cur; p.sc:SetVerticalScroll(0) elseif (tonumber(p.sc:GetVerticalScroll()) or 0) > mx then p.sc:SetVerticalScroll(mx) end; S.ScrollBar(p.sc, b)
end

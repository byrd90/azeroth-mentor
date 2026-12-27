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
  local hw = tonumber(h:GetWidth()) or 0; if hw < 50 then hw = tonumber(S.win.fullW) or 560; hw = hw - 160 end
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

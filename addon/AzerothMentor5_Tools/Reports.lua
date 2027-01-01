-- Report a bug or an idea (ported from the 4.6 BugReport, read from the real 4.6 code). Drag a box around the problem, type what happened, and Mentor hides its windows, takes a game
-- screenshot and saves the report (with the debug text) into AzerothMentor5DB (written to disk on /reload or logout). Nothing is ever sent anywhere. The box overlay only watches the
-- mouse while you drag; nothing runs while no report is being made. Reports: Debug > Report with screenshot, /am5 menu > Reports, or the module actions.
local ns = AzerothMentor5NS
local R = {}
ns.Reports = R
local W = ns.Window
local S = ns.Settings
R.TYPES = { { "bug", "Bug fix" }, { "feature", "New feature" }, { "improve", "Improvement" }, { "question", "Question" } }
R.MAX = 30
R.kind = "bug"
local function say(m) if ns.Say then ns.Say(m) end end

S.Define("reports", {
  { key = "debug", default = true, kind = "check", label = "Debug text", tip = "Attach the debug text to a report. Adds the version, errors, dev report and test marks to every saved report, so you do not have to copy them yourself.", tab = "Reports" },
  { key = "icon", default = false, kind = "check", label = "Screen icon", tip = "Bug icon and reload button on screen. A small movable note icon (left-click: report with screenshot, right-click: Debug tools) with a reload button beside it. For testing; off by default.", tab = "Reports" },
  { key = "shot", default = true, kind = "check", label = "Screenshot", tip = "Take a screenshot when saving. Hides the Mentor windows for a moment and takes a normal game screenshot (saved in your WoW Screenshots folder).", tab = "Reports" },
})
local function db() AzerothMentor5DB = AzerothMentor5DB or {}; AzerothMentor5DB.m = AzerothMentor5DB.m or {}; AzerothMentor5DB.m.reports = AzerothMentor5DB.m.reports or {}; return AzerothMentor5DB.m.reports end
function R.List() local d = db(); d.list = d.list or {}; return d.list end

local function scale() local s = _G.UIParent and UIParent.GetEffectiveScale and tonumber(UIParent:GetEffectiveScale()) or 1; return (s and s > 0) and s or 1 end
local function cursor() if not _G.GetCursorPosition then return 0, 0 end local x, y = GetCursorPosition(); local s = scale(); return (tonumber(x) or 0) / s, (tonumber(y) or 0) / s end
-- the box in UI units, in screen pixels and as a fraction of the screen
function R.Rect(x1, y1, x2, y2, uiW, uiH, sc)
  local l, r = math.min(x1, x2), math.max(x1, x2)
  local b, t = math.min(y1, y2), math.max(y1, y2)
  l, r = math.max(0, l), math.min(uiW, r); b, t = math.max(0, b), math.min(uiH, t)
  return { left = l, right = r, bottom = b, top = t, w = r - l, h = t - b,
    px = { left = math.floor(l * sc + .5), top = math.floor((uiH - t) * sc + .5), w = math.floor((r - l) * sc + .5), h = math.floor((t - b) * sc + .5) },
    frac = { x = l / uiW, y = (uiH - t) / uiH, w = (r - l) / uiW, h = (t - b) / uiH } }
end

-- ---------- step 1: snip a box ----------
local function edges(b)
  if b.edges then return end
  b.edges = {}
  for i = 1, 4 do local e = b:CreateTexture(nil, "OVERLAY"); e:SetColorTexture(1, .85, .1, 1); b.edges[i] = e end
  b.edges[1]:SetPoint("TOPLEFT"); b.edges[1]:SetPoint("TOPRIGHT"); b.edges[1]:SetHeight(2)
  b.edges[2]:SetPoint("BOTTOMLEFT"); b.edges[2]:SetPoint("BOTTOMRIGHT"); b.edges[2]:SetHeight(2)
  b.edges[3]:SetPoint("TOPLEFT"); b.edges[3]:SetPoint("BOTTOMLEFT"); b.edges[3]:SetWidth(2)
  b.edges[4]:SetPoint("TOPRIGHT"); b.edges[4]:SetPoint("BOTTOMRIGHT"); b.edges[4]:SetWidth(2)
end
function R.Update()
  local o = R.overlay; if not o then return end
  R.x2, R.y2 = cursor()
  local w, h = tonumber(UIParent:GetWidth()) or 1, tonumber(UIParent:GetHeight()) or 1
  local r = R.Rect(R.x1 or 0, R.y1 or 0, R.x2, R.y2, w, h, scale())
  local b = o.box
  b:ClearAllPoints(); b:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", r.left, r.bottom); b:SetSize(math.max(1, r.w), math.max(1, r.h)); b:Show(); edges(b)
  return r
end
function R.Cancel() R.dragging = false; R.rect = nil; ns.Sched.Stop("snip"); if R.overlay then R.overlay:Hide() end end
function R.Confirm() if not R.rect then return end R.overlay:Hide(); R.Explain() end
function R.Snip()
  if _G.InCombatLockdown and InCombatLockdown() then say("Report after the fight, please."); return end
  local o = R.overlay
  if not o then
    o = CreateFrame("Frame", "AM5SnipOverlay", UIParent); o:SetAllPoints(UIParent); o:SetFrameStrata("FULLSCREEN_DIALOG"); o:EnableMouse(true)
    o.dim = o:CreateTexture(nil, "BACKGROUND"); o.dim:SetAllPoints(); o.dim:SetColorTexture(0, 0, 0, .45)
    o.hint = o:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge"); o.hint:SetPoint("TOP", 0, -40); o.hint:SetText("Drag a box around the problem. Enter = use it, Esc = cancel.")
    o.box = CreateFrame("Frame", nil, o); o.box:Hide()
    o.box.fill = o.box:CreateTexture(nil, "OVERLAY"); o.box.fill:SetAllPoints(); o.box.fill:SetColorTexture(1, .85, .1, .18)
    o.use = W.Button(o, "Use this area", function() R.Confirm() end, 140, 24); o.use:SetPoint("TOP", o.hint, "BOTTOM", -76, -10)
    o.cancel = W.Button(o, "Cancel", function() R.Cancel() end, 140, 24); o.cancel:SetPoint("LEFT", o.use, "RIGHT", 12, 0)
    o.skip = W.Button(o, "No box, just comment", function() R.Cancel(); R.rect = nil; R.Explain() end, 170, 24); o.skip:SetPoint("LEFT", o.cancel, "RIGHT", 12, 0)
    o:SetScript("OnMouseDown", function() R.dragging = true; R.x1, R.y1 = cursor(); R.x2, R.y2 = R.x1, R.y1; ns.Sched.Every("snip", .05, function() if R.dragging then R.Update() end end) end)   -- only watches the mouse while you drag
    o:SetScript("OnMouseUp", function()
      if not R.dragging then return end
      R.dragging = false; ns.Sched.Stop("snip")
      local r = R.Update(); if r and r.w >= 4 and r.h >= 4 then R.rect = r end
    end)
    o:EnableKeyboard(true)
    o:SetScript("OnKeyDown", function(s, key)
      if key == "ESCAPE" then R.Cancel() elseif key == "ENTER" and R.rect then R.Confirm() end
      if s.SetPropagateKeyboardInput and not (_G.InCombatLockdown and InCombatLockdown()) then pcall(s.SetPropagateKeyboardInput, s, key ~= "ESCAPE" and key ~= "ENTER") end
    end)
    R.overlay = o
  end
  R.rect = nil; o.box:Hide(); o:Show()
end

-- ---------- step 2: say what happened ----------
local function editBox(parent, h, w)
  local box = CreateFrame("Frame", nil, parent); box:SetSize(w, h)
  box.bg = W.fill and W.fill(box, "BACKGROUND", "head") or box:CreateTexture(nil, "BACKGROUND"); box.bg:SetAllPoints()
  local e = CreateFrame("EditBox", nil, box); e:SetMultiLine(true); e:SetAutoFocus(false); e:SetFontObject("ChatFontNormal"); e:SetPoint("TOPLEFT", 6, -6); e:SetPoint("BOTTOMRIGHT", -6, 6); e:SetMaxLetters(2000)
  e:SetScript("OnEscapePressed", function(s) s:ClearFocus() end)
  box:EnableMouse(true); box:SetScript("OnMouseDown", function() e:SetFocus() end)
  box.edit = e
  return box, e
end
function R.Paint()
  local f = R.win; if not f then return end
  for _, b in ipairs(f.types) do if b.SetLabel then b:SetLabel((b.kind == R.kind and "> " or "") .. b.name) end end
end
function R.Explain()
  local f = R.win
  if not f then
    f = W.New({ key = "reports", title = "Report a bug or an idea", w = 430, h = 360 }); R.win = f
    local b = f.body
    f.types = {}
    for i, t in ipairs(R.TYPES) do
      local bt = W.Button(b, t[2], function(s) R.kind = s.kind; R.Paint() end, 98, 22); bt:SetPoint("TOPLEFT", (i - 1) * 102, 0); bt.kind, bt.name = t[1], t[2]; f.types[i] = bt
    end
    f.l1 = W.text(b, "GameFontHighlightSmall", "text"); f.l1:SetPoint("TOPLEFT", 0, -30); f.l1:SetText("What happened / what do you want?")
    f.s1, f.what = editBox(b, 100, 406); f.s1:SetPoint("TOPLEFT", 0, -46)
    f.l2 = W.text(b, "GameFontHighlightSmall", "text"); f.l2:SetPoint("TOPLEFT", 0, -152); f.l2:SetText("What did you expect? (optional)")
    f.s2, f.expect = editBox(b, 60, 406); f.s2:SetPoint("TOPLEFT", 0, -168)
    f.note = W.text(b, "GameFontDisableSmall", "dim"); f.note:SetPoint("TOPLEFT", 0, -236); f.note:SetWidth(406); f.note:SetJustifyH("LEFT")
    f.note:SetText("A screenshot is taken when you save, and the report is written to your saved data on /reload or logout. Nothing is sent anywhere.")
    f.send = W.Button(b, "Save report + screenshot", function() R.Submit() end, 190, 24); f.send:SetPoint("BOTTOMRIGHT", 0, 0)
    f.redo = W.Button(b, "Draw again", function() f:Hide(); R.Snip() end, 100, 24); f.redo:SetPoint("BOTTOMLEFT", 0, 0)
    f.lst = W.Button(b, "Saved reports", function() R.Open() end, 110, 24); f.lst:SetPoint("LEFT", f.redo, "RIGHT", 8, 0)
  end
  f.what:SetText(""); f.expect:SetText(""); R.Paint(); f:Show(); f:Raise(); f.what:SetFocus()
end

-- ---------- step 3: save ----------
function R.Text(r)
  local L = { ("Report #%d  %s  [%s]"):format(r.id or 0, r.date or "", r.kind or "bug"), "Version: " .. tostring(r.version) .. "   Game: " .. tostring(r.game) }
  if r.rect then L[#L + 1] = ("Box (screen pixels): left %d top %d, %d x %d  (screen %s x %s)"):format(r.rect.px.left, r.rect.px.top, r.rect.px.w, r.rect.px.h, tostring(r.screen and r.screen.w), tostring(r.screen and r.screen.h)) end
  L[#L + 1] = "Screenshot: " .. tostring(r.screenshot) .. (r.shotDate and (" (" .. r.shotDate .. ")") or "")
  L[#L + 1] = ""; L[#L + 1] = "What happened:"; L[#L + 1] = r.text ~= "" and r.text or "(nothing typed)"
  if r.expect and r.expect ~= "" then L[#L + 1] = ""; L[#L + 1] = "What I expected:"; L[#L + 1] = r.expect end
  if r.debug then L[#L + 1] = ""; L[#L + 1] = r.debug end
  return table.concat(L, "\n")
end
local function debugText()
  local ok, t = pcall(function()
    local P = { ns.Debug.Header(), ns.Dev.Report(), "== Test marks ==", ns.TestWin.Export() }
    return table.concat(P, "\n")
  end)
  return ok and t or ("debug text failed: " .. tostring(t))
end
function R.Save(kind, what, expect, withShot)
  local d = R.List()
  local m = db(); m.id = (m.id or 0) + 1
  local pw, ph = 0, 0; if _G.GetPhysicalScreenSize then pw, ph = _G.GetPhysicalScreenSize() end
  local r = { id = m.id, kind = kind or R.kind, text = what or "", expect = expect or "", rect = R.rect and { px = R.rect.px, frac = R.rect.frac } or nil,
    screen = { w = pw, h = ph }, game = ns.Game and ns.Game.label, version = ns.version, time = _G.time and time() or 0, date = _G.date and date("%Y-%m-%d %H:%M:%S") or "" }
  if S.Get("reports", "debug") ~= false then r.debug = debugText() end
  d[#d + 1] = r
  while #d > R.MAX do table.remove(d, 1) end
  r.screenshot = "off"
  if withShot and _G.Screenshot then
    local hidden = {}
    for _, fr in ipairs(W.all) do if fr:IsShown() then fr:Hide(); hidden[#hidden + 1] = fr end end
    local function shoot()
      r.screenshot = pcall(_G.Screenshot) and "taken" or "press PrintScreen"
      r.shotDate = _G.date and date("%m%d%y_%H%M%S") or ""
      for _, fr in ipairs(hidden) do if fr ~= R.win then fr:Show() end end
      say("Report #" .. r.id .. " saved with a screenshot. It is written to your saved data on /reload or logout.")
    end
    if _G.C_Timer and C_Timer.After then C_Timer.After(.15, shoot) else shoot() end
  else
    say("Report #" .. r.id .. " saved (no screenshot). It is written to your saved data on /reload or logout.")
  end
  return r
end
function R.Submit()
  local f = R.win; if not f then return end
  R.Save(R.kind, f.what:GetText(), f.expect:GetText(), S.Get("reports", "shot") ~= false)
  f:Hide()
end
function R.Delete(id)
  local d = R.List(); id = tonumber(id)
  for i, r in ipairs(d) do if r.id == id then table.remove(d, i); say("Report #" .. id .. " deleted."); if R.lw then R.Paintlist() end return true end end
end

-- ---------- the list ----------
local ROWS = 10
function R.Paintlist()
  local f = R.lw; if not f then return end
  local d = R.List(); local n = #d
  f.empty:SetShown(n == 0)
  for i = 1, ROWS do
    local row, r = f.rows[i], d[n - i + 1]
    if r then
      local k = tostring(r.kind or ""):lower(); local idea = k:find("idea", 1, true) ~= nil
      row.id = r.id; row.t:SetText(("|cffb9c0cc#%d|r  %s"):format(r.id, ((r.text or ""):gsub("%s+", " ")))); row.d:SetText((r.date or ""):sub(6, 16)); row.ico:SetTexture(idea and "Interface\\Icons\\INV_Misc_Lantern_01" or "Interface\\Icons\\INV_Misc_Note_01")
      W.Dress(row, { i = i, edge = idea and { .45, .8, 1 } or { 1, .5, .4 } })
      row:Show()
    else row:Hide() end
  end
end
function R.Open()
  local f = R.lw
  if not f then
    f = W.New({ key = "reports_list", title = "Saved reports", w = 470, h = 40 + ROWS * 26 }); R.lw = f
    f.empty = W.text(f.body, "GameFontDisableSmall", "dim"); f.empty:SetPoint("TOPLEFT", 0, 0); f.empty:SetText("No saved reports. Make one from Debug > Report with screenshot.")
    f.rows = {}
    for i = 1, ROWS do
      local row = CreateFrame("Frame", nil, f.body); row:SetSize(450, 24); row:SetPoint("TOPLEFT", 0, -(i - 1) * 26)
      row.t = W.text(row, "GameFontHighlightSmall", "text"); row.ico = row:CreateTexture(nil, "ARTWORK"); row.ico:SetSize(18, 18); row.ico:SetPoint("LEFT", 7, 0); row.ico:SetTexCoord(.07, .93, .07, .93)
      row.t:SetPoint("LEFT", 31, 0); row.t:SetWidth(226); row.t:SetJustifyH("LEFT"); row.t:SetWordWrap(false); row.d = W.text(row, "GameFontDisableSmall", "dim"); row.d:SetPoint("LEFT", 262, 0)
      row.copy = W.Button(row, "Copy", function() for _, r in ipairs(R.List()) do if r.id == row.id then ns.TestWin.Copy(R.Text(r)) end end end, 54, 20); row.copy:SetPoint("RIGHT", -62, 0)
      row.del = W.Button(row, "Delete", function() R.Delete(row.id) end, 56, 20); row.del:SetPoint("RIGHT", 0, 0)
      f.rows[i] = row
    end
  end
  R.Paintlist(); f:Show(); f:Raise()
end
function R.Report()
  local d = R.List(); local L = { "Saved bug reports: " .. #d .. " (keeps the newest " .. R.MAX .. ")" }
  for _, r in ipairs(d) do L[#L + 1] = ("#%d %s %s screenshot %s: %s"):format(r.id, r.date or "", r.kind or "", tostring(r.screenshot), ((r.text or ""):gsub("%s+", " ")):sub(1, 60)) end
  return table.concat(L, "\n")
end
function R.Preview() R.Open() end

-- the bug icon and reload button (ported from the 4.6 BugReport icon); shown only while the setting is on
function R.Icon()
  local on = S.Get("reports", "icon") == true
  local f = R.iconF
  if not on then if f then f:Hide() end return end
  if not f then
    f = CreateFrame("Button", "AzerothMentor5BugIcon", UIParent); R.iconF = f
    f:SetSize(30, 30); f:SetFrameStrata("HIGH"); f:SetClampedToScreen(true); f:SetMovable(true); f:EnableMouse(true)
    f:RegisterForDrag("LeftButton"); f:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    f.bg = f:CreateTexture(nil, "BACKGROUND"); f.bg:SetAllPoints(); f.bg:SetColorTexture(.08, .09, .11, .9)
    f.icon = f:CreateTexture(nil, "ARTWORK"); f.icon:SetPoint("TOPLEFT", 3, -3); f.icon:SetPoint("BOTTOMRIGHT", -3, 3); f.icon:SetTexture("Interface\\Icons\\INV_Misc_Note_01")
    local pt = db().iconAt
    f:ClearAllPoints()
    if pt then f:SetPoint(pt[1], UIParent, pt[2], pt[3], pt[4]) else f:SetPoint("CENTER", UIParent, "CENTER", 0, -200) end
    f:SetScript("OnDragStart", function(s) if not (_G.InCombatLockdown and _G.InCombatLockdown()) then s.moving = true; s:StartMoving() end end)
    f:SetScript("OnDragStop", function(s) s:StopMovingOrSizing(); s.moving = nil; local p, _, rp, x, y = s:GetPoint(); db().iconAt = { p, rp, x, y } end)
    f:SetScript("OnClick", function(s, btn)
      if s.moving then return end
      if btn == "RightButton" then if ns.Debug and ns.Debug.Show then ns.Debug.Show() end else R.Snip() end
    end)
    f:SetScript("OnEnter", function(s)
      if _G.IsShiftKeyDown and _G.IsShiftKeyDown() and ns.Launcher and ns.Launcher.OpenDebug then ns.Launcher.OpenDebug(s) end
      if not _G.GameTooltip then return end
      _G.GameTooltip:SetOwner(s, "ANCHOR_LEFT"); _G.GameTooltip:SetText("Mentor: bug report")
      _G.GameTooltip:AddLine("Left-click: draw a box, add a comment, save a screenshot.", 1, 1, 1, true)
      _G.GameTooltip:AddLine("Right-click: open the Debug tools.", 1, 1, 1, true)
      _G.GameTooltip:AddLine("Hold Shift while hovering: a ring of debug switches (log, event probe, hitch recorder, troubleshoot).", .6, 1, .7, true)
      _G.GameTooltip:AddLine("Drag to move. Hide it in Settings > Bug reports.", .7, .7, .7, true)
      _G.GameTooltip:Show()
    end)
    f:SetScript("OnLeave", function() if _G.GameTooltip then _G.GameTooltip:Hide() end end)
    local r = CreateFrame("Button", nil, f); r:SetSize(30, 30); r:SetPoint("LEFT", f, "RIGHT", 2, 0); r:RegisterForClicks("LeftButtonUp")
    r.bg = r:CreateTexture(nil, "BACKGROUND"); r.bg:SetAllPoints(); r.bg:SetColorTexture(.08, .09, .11, .9)
    r.icon = r:CreateTexture(nil, "ARTWORK"); r.icon:SetPoint("TOPLEFT", 4, -4); r.icon:SetPoint("BOTTOMRIGHT", -4, 4); r.icon:SetTexture("Interface\\Buttons\\UI-RefreshButton")
    r:SetScript("OnClick", function() if _G.ReloadUI then _G.ReloadUI() end end)
    r:SetScript("OnEnter", function(s) if _G.IsShiftKeyDown and _G.IsShiftKeyDown() and ns.Launcher and ns.Launcher.OpenDebug then ns.Launcher.OpenDebug(s) end if _G.GameTooltip then _G.GameTooltip:SetOwner(s, "ANCHOR_RIGHT"); _G.GameTooltip:SetText("Reload the interface"); _G.GameTooltip:AddLine("Writes the saved reports and debug data to disk.", 1, 1, 1, true); _G.GameTooltip:Show() end end)
    r:SetScript("OnLeave", function() if _G.GameTooltip then _G.GameTooltip:Hide() end end)
  end
  f:Show()
end
function R.OnLogin() S.OnChange("reports", "icon", R.Icon); R.Icon() end

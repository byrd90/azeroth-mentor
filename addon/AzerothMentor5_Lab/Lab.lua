-- Lab (5.0): the Rotation Lab window and the module hooks. The lab itself (DamageLab, Sim, Optimize, Verify, Versions, Session, Facts) is the 4.6 code;
-- this file only starts it at login, gives it a window, and keeps it quiet when the module is off. Every report opens in text you can copy.
local ns = AzerothMentor5NS
local R = ns
local L4 = R.L4
local W, S = R.Window, R.Settings
local Lab = {}
R.Lab = Lab

local function DL() return L4.DamageLab end
local function text(x) if type(x) == "table" then return table.concat(x, "\n") end return tostring(x or "") end
local function try(fn, ...) local ok, a = pcall(fn, ...); if ok then return a end return "(this part failed: " .. tostring(a) .. ")" end

local TABS = {
  { "charts", "Charts", nil, true },
  { "session", "Session", function()
      local b = L4.LabSession and L4.LabSession.Build and L4.LabSession.Build() or { state = "off", steps = {} }
      local out = {}
      if b.state == "off" then out[1] = "The lab is off or not available here. Turn it on in the Options tab."
      elseif b.state == "none" then out[1] = "Nothing needs data right now. Play normally; a new session starts by itself when your level, talents or gear change, or you learn a spell."
      else
        out[1] = "Do this, in order, for the fastest and cleanest result: " .. (b.summary or "")
        for i, st in ipairs(b.steps) do out[#out + 1] = ("%d.  %s%s"):format(i, st.text, st.tag and ("   [" .. st.tag .. "]") or "") end
        local tt = L4.LabSession.TargetCheck and L4.LabSession.TargetCheck(); if tt then out[#out + 1] = ""; out[#out + 1] = tt end
      end
      out[#out + 1] = ""; for _, l in ipairs(DL().StatusLines()) do out[#out + 1] = l end
      return out
  end },
  { "how", "How", function() return L4.LabExplain and L4.LabExplain.Explain() or { "Not loaded." } end },
  { "cover", "Coverage", function() return L4.LabExplain and L4.LabExplain.Coverage() or { "Not loaded." } end },
  { "audit", "Audit", function() return L4.LabTimeline and L4.LabTimeline.AuditLines() or { "Not loaded." } end },
  { "press", "Press now", function() return L4.LabSmart and L4.LabSmart.Lines() or { "Not loaded." } end },
  { "theory", "Theory", function() return L4.LabTheory and L4.LabTheory.Lines() or { "Not loaded." } end },   -- 5.0: a rotation worked out from tooltips, talents and stats (drawn by Lab/TheoryUI.lua)
  { "ref", "Reference", function() return L4.LabRef and L4.LabRef.Lines() or { "Not loaded." } end },   -- 5.0: the lists against a hand-written reference order (report only)
  { "cal", "Calibrate", function() return L4.LabCal and L4.LabCal.Lines() or { "Not loaded." } end },   -- 5.0: guided run on a training dummy; the page is its report
  { "status", "Status", function() return DL().Dashboard() end },
  { "rules", "Learned", function() return DL().LearnedRules() end },
  { "spells", "Spells", function() local o = DL().Section(); if not DL().Opt("book") then o[#o + 1] = ""; for _, l in ipairs(DL().BookLines()) do o[#o + 1] = l end end return o end },
  { "mana", "Mana", function() return DL().ManaLines() end },
  { "gear", "Gear", function() return DL().GearLines() end },
  { "data", "Data", function() local o = DL().BuildLines(); local sk = DL().StuckLine(); if sk then o[#o + 1] = sk end return o end },
  { "rec", "Recording", function()
      local N = L4.NPRec; if not N then return "The recorder is not loaded." end
      local o = { "Recording is " .. (N.On() and "ON: fight with your usual rotation, then read this page." or "OFF: press Record fights, then fight something.") }
      o[#o + 1] = ""; o[#o + 1] = "--- problems found (self-check) ---"
      for _, l in ipairs(N.Findings()) do o[#o + 1] = "  " .. l end
      local c = L4.db and L4.db.npRec; local fights = c and c.fights or {}
      o[#o + 1] = ""; o[#o + 1] = ("--- fights recorded: %d (newest first) ---"):format(#fights)
      for i = 1, math.min(8, #fights) do for _, l in ipairs(N.SummaryLines(fights[i])) do o[#o + 1] = i .. ". " .. l end end
      return o
  end },
  { "now", "Rules now", function() return L4.NPRec and L4.NPRec.NowLines() or { "The recorder is not loaded." } end },
  { "options", "Options", nil },
}

-- short names so two options fit side by side (the full name and what it does are in the tooltip)
local SHORT = { enabled = "Rotation lab on", try = "Try unused spells", hideBliz = "Hide game meter", rotate = "Rotate spells", fair = "Fair fights only", book = "Whole spellbook", noise = "Measure the noise", order = "Test DoT order", auto = "Accept proven finds", player = "Learn from play", model = "Search by simulation", verify = "Prove simulated lists", autolist = "Use proven lists", session = "Session card", gear = "Trinkets and gear", smart = "Skip undecidable tests" }
local function hex(r, g, b) return ("|cff%02x%02x%02x"):format(math.floor(r * 255 + .5), math.floor(g * 255 + .5), math.floor(b * 255 + .5)) end
-- text pages that read like a page, not a wall (the copy button still copies the plain text):
--   a heading (the first line, a short line ending in a colon, an ALL-CAPS line) in the accent colour, with a blank line above it
--   a numbered step: its number in the accent colour, a [tag] at its end in a calm blue-green
--   "Label: value": the label dim, the value bright; a "- item" becomes a bullet with a dim dot
--   a blank line stays a gap; the long sentences keep the window's width
local function colour(txt)
  local c = ns.Theme.AccentRGB(); local ac = hex(c[1], c[2], c[3])
  local dr, dg, db = ns.Theme.C("dim"); local dim = hex(dr, dg, db)
  local tag = "|cff6fd0c8"
  local out, prevBlank, n = {}, true, 0
  for line in (txt .. "\n"):gmatch("(.-)\n") do
    n = n + 1
    local plain = line:gsub("^%s+", "")
    local lead, rest = line:match("^(%u[%u%d ]+%u)(.*)$")
    local fsp, flead, frest = line:match("^(%s+)(%u[%u%d%- ]*%u):(.*)$")   -- a finding: "  PING-PONG: text" (the code in a warm colour, the text bright)
    if line:match("^%-%-%-") then line = dim .. line .. "|r"
    elseif fsp and #flead >= 4 and #flead <= 22 then line = fsp .. "|cffe6b34d" .. flead .. "|r" .. dim .. ":|r" .. frest
    elseif lead and #lead >= 6 then line = ac .. lead .. "|r" .. rest
    elseif line:match("^%u[%u%d %p]+$") and #line >= 5 then line = ac .. line .. "|r"
    elseif line:match("^%s*%d+%.%s") then
      local sp, num, body = line:match("^(%s*)(%d+%.)%s+(.*)$")
      local main, tg = body:match("^(.-)%s+(%[[^%]]+%])%s*$")
      if main then body = main .. "  " .. tag .. tg .. "|r" end
      line = sp .. ac .. num .. "|r  " .. body
    elseif plain:match("^%- ") then line = line:gsub("^(%s*)%- ", "%1" .. dim .. "\194\183|r ", 1)
    elseif #plain > 0 and #plain <= 60 and (plain:sub(-1) == ":" or (n == 1 and not plain:find("[%.,]"))) then
      line = ((prevBlank or n == 1) and "" or "\n") .. ac .. plain .. "|r"
    else
      local k, v = line:match("^(%s*[%a][^:%.]-):%s+(.+)$")
      if k and #k <= 30 then line = dim .. k .. ":|r " .. v end
    end
    prevBlank = plain == ""
    out[#out + 1] = line
  end
  return table.concat(out, "\n")
end
local TABICON = { charts = "INV_Misc_Map_01", session = "INV_Misc_PocketWatch_01", how = "INV_Misc_Book_09", cover = "INV_Misc_Spyglass_02", audit = "INV_Misc_Note_05",
  press = "INV_Misc_Gear_01", theory = "INV_Misc_Book_11", ref = "INV_Scroll_03", cal = "INV_Misc_Spyglass_03", status = "INV_Misc_Note_01", rules = "INV_Scroll_05",
  spells = "INV_Misc_Book_01", mana = "INV_Potion_51", gear = "INV_Chest_Cloth_17", data = "INV_Misc_Bag_10", rec = "INV_Misc_Eye_01", now = "INV_Misc_Note_06", options = "INV_Misc_Gear_08" }
local function layout(f)   -- tabs flow to the window width; a status line under them; the text area fills the rest
  local w = tonumber(f.body:GetWidth()) or 470; if w < 200 then w = 470 end
  -- the tabs sit in a grid of equal buttons (a flowing row left a ragged right edge and one button alone on the last line)
  local n = #f.tabBtns
  local cols = math.max(3, math.min(6, math.floor((w + 4) / 84)))
  local tw = math.floor((w - (cols - 1) * 4) / cols)
  for i, b in ipairs(f.tabBtns) do local c, r = (i - 1) % cols, math.floor((i - 1) / cols); b:SetWidth(tw); b:ClearAllPoints(); b:SetPoint("TOPLEFT", c * (tw + 4), -r * 24) end
  local y = -(math.ceil(n / cols) - 1) * 24 - 20
  local d, N = DL(), L4.NPRec
  local lab = d and d.On and d.On() and "|cff80e680running|r" or "|cff9a9da8stopped|r"
  local rec = N and N.On and N.On() and "|cffe6b34dON|r" or "|cff9a9da8off|r"
  f.stat:ClearAllPoints(); f.stat:SetPoint("TOPLEFT", 2, y - 22); f.stat:SetText("Lab " .. lab .. "     Recording " .. rec); f.stat:Show()
  f.top = y - 40
end
local function render(f)
  if f.detBtn then f.detBtn:Hide() end
  local tab = f.tab
  layout(f)
  for _, b in ipairs(f.tabBtns) do b:SetSelected(b.key == tab) end
  local opts = tab == "options"
  local charts = tab == "charts"
  if f.chartHost then f.chartHost:SetShown(charts); if not charts then R.LabCharts.Hide(f.chartHost) end end
  f.scroll:Show(); f.copy:SetShown(not opts and not charts); f.fresh:SetShown(opts and true or false); f.undo:SetShown(opts and DL().CanUndo() and true or false); f.scroll:ClearAllPoints(); f.scroll:SetPoint("TOPLEFT", 0, f.top - (opts and 16 or 0)); f.scroll:SetPoint("BOTTOMRIGHT", f.plain and -10 or -24, 28); f.head:ClearAllPoints(); f.head:SetPoint("TOPLEFT", 0, f.top - 2); f.txt:SetShown(not opts and not charts); f.clr:SetShown(tab == "rec"); if f.calBtn then f.calBtn:SetShown(tab == "cal") end
  for _, b in ipairs(f.optBtns) do b:SetShown(false) end
  for _, r in ipairs(f.optRows or {}) do r:SetShown(false) end
  if opts or charts then f.detail:Hide(); f.txt:SetText("") end   -- the Details heading and text of the page before must not show through the option buttons or the charts
  if opts then
    if f.theoryHost then f.theoryHost:Hide(); f.theoryTabSeen = nil; if R.LabTheoryUI then R.LabTheoryUI.Leave() end end
    local w = (tonumber(f.scroll:GetWidth()) or 450) - 8; if w < 200 then w = 440 end
    f.optRows = f.optRows or {}
    local RH = 44
    for i, o in ipairs(DL().OPTIONS) do
      local r = f.optRows[i]
      if not r then
        r = CreateFrame("Button", nil, f.content); r:SetHeight(RH - 4)
        r.edge = r:CreateTexture(nil, "BACKGROUND"); r.edge:SetAllPoints()
        r.bg = r:CreateTexture(nil, "BORDER"); r.bg:SetPoint("TOPLEFT", 1, -1); r.bg:SetPoint("BOTTOMRIGHT", -1, 1)
        r.t = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight"); r.t:SetPoint("TOPLEFT", 10, -6); r.t:SetJustifyH("LEFT"); r.t:SetWordWrap(false)
        r.d = r:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); r.d:SetPoint("TOPLEFT", 10, -22); r.d:SetJustifyH("LEFT"); r.d:SetWordWrap(false)
        r.box = r:CreateTexture(nil, "ARTWORK"); r.box:SetSize(30, 14); r.box:SetPoint("RIGHT", -10, 0)
        r.knob = r:CreateTexture(nil, "OVERLAY"); r.knob:SetSize(10, 10)
        r:SetScript("OnClick", function(s) local on = not DL().OptOn(s.opt[1]); DL().SetOpt(s.opt[1], on); render(f) end)
        r:SetScript("OnEnter", function(s) s.bg:SetColorTexture(ns.Theme.C("btnHot")); if GameTooltip then GameTooltip:SetOwner(s, "ANCHOR_RIGHT"); GameTooltip:SetText(s.opt[2], 1, 1, 1); GameTooltip:AddLine(s.opt[3], .8, .8, .8, true); GameTooltip:Show() end end)
        r:SetScript("OnLeave", function(s) s.bg:SetColorTexture(ns.Theme.C("btn")); if GameTooltip then GameTooltip:Hide() end end)
        f.optRows[i] = r
      end
      r.opt = o; r:ClearAllPoints(); r:SetPoint("TOPLEFT", 4, -4 - (i - 1) * RH); r:SetWidth(w - 8)
      local er, eg, eb = ns.Theme.C("line"); r.edge:SetColorTexture(er, eg, eb, .6); r.bg:SetColorTexture(ns.Theme.C("btn"))
      local on = DL().OptOn(o[1])
      r.t:SetText(o[2]); r.t:SetWidth(w - 70)
      local first = tostring(o[3]):match("^(.-%.)%s") or tostring(o[3]); if #first > 110 then first = first:sub(1, 107) .. "..." end
      r.d:SetText(first); r.d:SetWidth(w - 70)
      if on then r.box:SetColorTexture(ns.Theme.C("accent")); r.knob:SetColorTexture(.08, .07, .07, 1) else r.box:SetColorTexture(.353, .373, .412, 1); r.knob:SetColorTexture(.86, .87, .9, 1) end
      W.Dress(r, { i = 1, edge = on and { .4, .9, .5 } or { .42, .44, .5 }, glow = on and { .4, .9, .5 } or nil }); r.am5dr.wash:SetDrawLayer("BORDER", 2); r.am5dr.wash:SetAlpha(on and .45 or 1)
      r.knob:ClearAllPoints(); r.knob:SetPoint("CENTER", r.box, "CENTER", on and 7 or -7, 0); r:Show()
    end
    f.head:SetText("Switch an option on or off. Hover a row to read all of what it does.")
    f.content:SetWidth(w + 4); f.content:SetHeight(#DL().OPTIONS * RH + 8); f.scroll:SetVerticalScroll(0); if f.bar then f.bar.update() end
    return
  end
  f.head:SetText("")
  -- the Theory tab draws its own page (buttons, hover lines with tooltips); its text is what Copy this page copies
  local theory = tab == "theory" and R.LabTheoryUI
  if f.theoryHost and not theory then f.theoryHost:Hide(); if R.LabTheoryUI then R.LabTheoryUI.Leave() end end
  if theory then
    if f.chartHost then f.chartHost:Hide() end
    if f.detBtn then f.detBtn:Hide() end
    f.detail:Hide(); f.txt:SetText("")
    if not f.theoryHost then f.theoryHost = CreateFrame("Frame", nil, f.content); f.theoryHost:SetPoint("TOPLEFT", 0, 0) end
    local cw = (tonumber(f.scroll:GetWidth()) or 450) - 8; if cw < 200 then cw = 440 end
    f.theoryHost:SetWidth(cw); f.theoryHost:Show()
    local ok, used = pcall(R.LabTheoryUI.Draw, f.theoryHost, cw, function() if Lab.win and Lab.win:IsShown() and Lab.win.tab == "theory" then render(Lab.win) end end)
    if not ok then f.txt:ClearAllPoints(); f.txt:SetPoint("TOPLEFT", 6, -4); f.txt:SetText("The Theory page failed: " .. tostring(used)); f.theoryHost:Hide(); used = 60 end
    f.theoryHost:SetHeight(used); f.content:SetWidth(cw + 4); f.content:SetHeight(math.max(20, used))
    f.cur = text(try(function() return L4.LabTheory.Lines() end))
    if f.theoryTabSeen ~= true then f.scroll:SetVerticalScroll(0) end   -- a repaint while building keeps your place on the page
    f.theoryTabSeen = true
    if f.bar then f.bar.update() end
    return
  end
  f.theoryTabSeen = nil
  -- every tab draws its pictures first (stat tiles, bars, steps, a fight chart); the text it always had sits under them as Details
  local vis = R.LabCharts and R.LabCharts.HasTab(tab)
  if vis then
    if not f.chartHost then f.chartHost = CreateFrame("Frame", nil, f.content); f.chartHost:SetPoint("TOPLEFT", 0, 0) end
    local cw = (tonumber(f.scroll:GetWidth()) or 450) - 8; if cw < 200 then cw = 440 end
    f.chartHost:SetWidth(cw); f.chartHost:Show()
    local ok, used = pcall(R.LabCharts.Draw, f.chartHost, cw, tab)   -- a chart problem never keeps the window from opening
    if not ok then f.chartErr = tostring(used); used = 40; if ns.Say then ns.Say("Lab charts: " .. f.chartErr) end end
    f.chartHost:SetHeight(used); f.content:SetWidth(cw + 4)
    if charts then
      f.content:SetHeight(math.max(20, used)); f.cur = "Charts: see the other tabs for the numbers as text."; f.scroll:SetVerticalScroll(0)
      if f.bar then f.bar.update() end
      return
    end
    f.vis = used
  else f.vis = nil; if f.chartHost then f.chartHost:Hide() end end
  local def; for _, t in ipairs(TABS) do if t[1] == tab then def = t end end
  local body = def and def[3] and try(def[3]) or ""
  f.txt:ClearAllPoints()
  if f.vis and (tab == "how" or tab == "cover" or tab == "audit" or tab == "press") then   -- these two are drawn complete as cards: the text is only what Copy this page copies
    f.cur = text(body); f.txt:SetText(""); f.detail:Hide(); f.content:SetHeight(math.max(20, f.vis)); f.scroll:SetVerticalScroll(0)
    if f.bar then f.bar.update() end
    return
  end
  f.cur = text(body)
  if f.vis then
    -- the pictures say it; the long text under them (what Copy this page copies) is one button away, closed by default
    if not f.detBtn then f.detBtn = W.Button(f.content, "", function() f.showDet = not f.showDet; render(f) end, 150, 20) end
    f.detBtn:ClearAllPoints(); f.detBtn:SetPoint("TOPLEFT", 6, -(f.vis + 4)); f.detBtn:SetLabel(f.showDet and "Hide details" or "Show details"); f.detBtn:Show()
    f.detail:Hide()
    if f.showDet then f.txt:SetPoint("TOPLEFT", 6, -(f.vis + 32)); f.txt:SetText(colour(text(body))) else f.txt:SetText("") end
  else f.txt:SetPoint("TOPLEFT", 6, -4); f.detail:Hide(); if f.detBtn then f.detBtn:Hide() end; f.txt:SetText(colour(text(body))) end
  local h = (f.showDet or not f.vis) and f.txt:GetStringHeight() or 0
  f.content:SetHeight(math.max(20, (tonumber(h) or 0) + 10 + (f.vis and (f.vis + 34) or 0))); f.scroll:SetVerticalScroll(0)
  if f.bar then f.bar.update() end
end

function Lab.Open()
  R.Load("lab")
  local f = Lab.win
  if not f then
    f = W.New({ key = "lab", title = "Rotation Lab", w = 500, h = 490, resize = true }); f.noLook = true; f.OnResize = function(s) if s.bar and s.bar.update then s.bar.update() end end; f:Apply()      -- the window was first applied before it said so: clear a Title bar / Background switch saved earlier
    f.tabBtns, f.optBtns, f.tab = {}, {}, "charts"
    for i, t in ipairs(TABS) do
      local b = W.Button(f.body, t[2], nil, 80, 20); b.key = t[1]
      local ip = TABICON[t[1]]
      if ip then   -- every tab has its own icon, the label starts after it (the automatic word icons gave only some tabs one)
        b.noIcon = true; b.alignLeft = 24
        b.tic = b:CreateTexture(nil, "OVERLAY"); b.tic:SetSize(14, 14); b.tic:SetPoint("LEFT", 6, 0); b.tic:SetTexture("Interface\\Icons\\" .. ip); b.tic:SetTexCoord(.08, .92, .08, .92)
        pcall(b.place, b)
      end
      b:SetScript("OnClick", function() f.tab = t[1]; render(f) end)
      f.tabBtns[i] = b
    end
    f.head = W.text(f.body, "GameFontHighlightSmall", "dim"); f.head:SetPoint("TOPLEFT", 0, -72); f.head:SetWidth(470); f.head:SetJustifyH("LEFT")
    f.stat = W.text(f.body, "GameFontHighlightSmall", "text"); f.stat:SetJustifyH("LEFT")
    local SB = ns.Shell and ns.Shell.ScrollBar
    if SB then f.plain = true; f.scroll = CreateFrame("ScrollFrame", nil, f.body); f.scroll:EnableMouseWheel(true)   -- the thin themed bar, like Settings
    else f.scroll = CreateFrame("ScrollFrame", "AM5Scroll_lab", f.body, "UIPanelScrollFrameTemplate") end
    f.scroll:SetPoint("TOPLEFT", 0, -72); f.scroll:SetPoint("BOTTOMRIGHT", f.plain and -10 or -24, 28)
    f.inset = W.fill(f.scroll, "BACKGROUND", "inset"); f.inset:SetAllPoints()
    f.content = CreateFrame("Frame", nil, f.scroll); f.content:SetSize(450, 10); f.scroll:SetScrollChild(f.content)
    if f.plain then
      f.scroll:SetScript("OnMouseWheel", function(sc, dl) local max = math.max(0, (f.content:GetHeight() or 0) - (sc:GetHeight() or 0)); sc:SetVerticalScroll(math.max(0, math.min(max, (sc:GetVerticalScroll() or 0) - dl * 40))) end)
      SB(f.scroll, f.content); f.bar = f.scroll.am5bar
    end
    f.detail = W.text(f.content, "GameFontNormal", "accent"); f.detail:Hide()
    f.txt = W.text(f.content, "GameFontHighlightSmall", "text"); f.txt:SetPoint("TOPLEFT", 6, -4); f.txt:SetWidth(440); f.txt:SetJustifyH("LEFT")
    f.copy = W.Button(f.body, "Copy page", function() R.TestWin.Copy(f.cur or "") end, 96, 20); f.copy:SetPoint("BOTTOMLEFT", 0, 2)
    f.toggle = W.Button(f.body, "", function() if DL().On() then DL().Stop() else DL().Start(nil, "alternate") end render(f); f.paintToggle() end, 112, 20); f.toggle:SetPoint("LEFT", f.copy, "RIGHT", 6, 0)
    f.rec = W.Button(f.body, "", function() local N = L4.NPRec; N.Set(not N.On()); f.paintToggle(); render(f) end, 118, 20); f.rec:SetPoint("LEFT", f.toggle, "RIGHT", 6, 0)
    f.clr = W.Button(f.body, "Clear", function() L4.NPRec.Clear(); render(f) end, 76, 20); f.clr:SetPoint("LEFT", f.rec, "RIGHT", 6, 0)
    f.calBtn = W.Button(f.body, "Calibrate", function() if L4.LabCal then L4.LabCal.Open() end end, 110, 20); f.calBtn:SetPoint("LEFT", f.rec, "RIGHT", 6, 0); f.calBtn:Hide(); W.Tip(f.clr, "Clear recordings", "Deletes the fights the recorder saved (the rules the lab learned stay).")
    W.Tip(f.calBtn, "Calibrate", "Opens the small calibration window: a guided run on a training dummy. It names one ability at a time and watches what you cast. It never casts for you. This page is its report.")
    f.fresh = W.Button(f.body, "Start fresh", function(b)   -- two presses: the first asks, the second wipes what the lab learned (one backup is kept for Undo)
      if not f.freshAsk then f.freshAsk = true; b:SetLabel("Sure?"); b:SetColor({ .6, .2, .2 }); ns.Sched.After(5, function() f.freshAsk = nil; b:SetLabel("Start fresh"); b:SetColor(nil) end); return end
      f.freshAsk = nil; b:SetLabel("Start fresh"); b:SetColor(nil)
      local n = DL().StartFresh(); if ns.Say then ns.Say(("Rotation Lab: started fresh (%d kinds of data moved to the backup)."):format(n)) end
      f.paintToggle(); render(f)
    end, 96, 20); f.fresh:SetPoint("BOTTOMLEFT", 0, 2)      -- 5.0.831: as wide as Copy page, whose place it takes; it covered the start of "Start the lab"
    f.undo = W.Button(f.body, "Undo", function() if DL().UndoFresh() then f.paintToggle(); render(f) end end, 70, 20); f.undo:SetPoint("LEFT", f.stat, "RIGHT", 24, 0)
    f.paintToggle = function() f.toggle:SetLabel(DL().On() and "Stop the lab" or "Start the lab"); f.rec:SetLabel(L4.NPRec.On() and "Stop recording" or "Record fights"); f.rec:SetColor(L4.NPRec.On() and { .6, .2, .2 } or nil) end
    f.fullH = 490
    Lab.win = f
  end
  f.paintToggle(); render(f); f:Show(); f:Raise()
end

-- the module hooks (Core/Modules.lua): login start, the spell-book events, and the reports
function Lab.OnLogin()
  if not R.NP or not R.NP.db then if R.NextPress then R.NextPress.Start() end end
  L4.NPRec.OnLogin(); DL().OnLogin(); if L4.RuleAudit then L4.RuleAudit.OnLogin() end
  if L4.LabSession and L4.LabSession.After then L4.LabSession.After() end
  -- theory: listen for talent and gear changes only when a suggested list exists; one look, a while after login, whether this spec has no usable guide list
  local Th = L4.LabTheory
  if Th then
    local s = L4.db and L4.db.theory and L4.db.theory.sug
    local _, cls = L4.Pcall(_G.UnitClass, "player")
    if s and cls and type(s[cls]) == "table" and next(s[cls]) then pcall(Th.Listen) end
    if ns.Sched and ns.Sched.After then ns.Sched.After(15, function() pcall(Th.AutoFallback) end) end
  end
end
-- the dock tile asks these: is a test or recording running, open the window, start / stop the test
function Lab.Recording() if not ns.Modules.IsOn("lab") then return false end local d = DL(); local r = L4.NPRec; return (d and d.On and d.On() == true) or (r and r.On and r.On() == true) or false end
function Lab.Toggle()
  local d = DL(); if not d then return end
  if d.On and d.On() then d.Stop() else d.Start() end
  if ns.Dock and ns.Dock.Layout then ns.Dock.Layout() end
end
function Lab.OnEvent(ev) if L4.SpellWatch and L4.SpellWatch.OnEvent then L4.SpellWatch.OnEvent(ev) end if L4.LabTheory and L4.LabTheory.OnEvent then L4.LabTheory.OnEvent(ev) end end
-- the "Theory report" action: the full theory report as text (builds once, all at once, when nothing was built yet). arg: what-if points, e.g. "sp=50 crit=2"
-- (keys: sp, ap, crit, hit, haste, int, spi): the report then also shows the simulated damage with those points added.
-- "Reference report": the live, proven and theory lists against the hand-written reference order. "Calibrate": the guided dummy run. "Calibration report": its result.
function Lab.Reference() local Rf = L4.LabRef; if not Rf then return "The reference file is not loaded." end return try(Rf.Report) end
function Lab.Calibrate() if L4.LabCal then L4.LabCal.Open() end end
function Lab.Calibration() local C = L4.LabCal; if not C then return "The calibration file is not loaded." end return try(C.Report) end
function Lab.Theory(arg)
  local Th = L4.LabTheory; if not Th then return "The theory files are not loaded." end
  local what
  for k, v in tostring(arg or ""):gmatch("(%a+)%s*=%s*(%-?[%d%.]+)") do
    k = k:lower()
    for _, d in ipairs(Th.DELTAS) do if d[1] == k then what = what or {}; what[k] = tonumber(v) end end
  end
  return try(Th.Report, what)
end
function Lab.Status() return text(DL().Section()) .. "\n\n" .. text(DL().Dashboard()) end
-- the dock tile's tooltip: what is being tested right now, in plain words
function Lab.Tip()
  local d = DL(); local l = L4.db and L4.db.dmgLab; local out = {}
  if d and d.On and d.On() and l and l.spell then
    local sp = l.spell; local label = sp
    if sp == d.PLACEBO then label = "Noise check (nothing is hidden)" else local ox, oy = d.OrderParse(sp); if ox then label = ("Order: %s before %s"):format(ox, oy) end end
    out[1] = "Testing: " .. tostring(label)
    local cur = d.now and d.now.spell == sp
    out[2] = cur and (d.now.skip and "This fight: do NOT use it (Mentor hides it)." or "This fight: use it as normal.") or ((d.NextSkip and d.NextSkip()) and "Next fight: it is hidden. Leave it alone." or "Next fight: use it as normal.")
    local _, on, off = d.State(); out[3] = ("Fights so far: %d with it, %d without (8 of each finishes the test)."):format(on or 0, off or 0)
  elseif d and d.On and d.On() then out[1] = "The lab is running. It picks the next spell to test by itself."
  else out[1] = "The lab is stopped. Opens the Rotation Lab: tests, recordings, rules learned." end
  local N = L4.NPRec
  out[#out + 1] = (N and N.On and N.On()) and "Recording fights: ON." or "Recording fights: off."
  return out
end
function Lab.Preview() Lab.Open() end
function Lab.Command(arg)
  arg = arg or ""
  if arg == "rec" or arg == "record" or arg:match("^rec ") then
    local N = L4.NPRec; local sub = arg:match("^%S+%s*(.-)$") or ""
    if sub ~= "" then N.Command(sub) else Lab.Open(); Lab.win.tab = "rec"; render(Lab.win) end
  elseif arg == "reference" or arg == "ref" then R.TestWin.Copy(Lab.Reference())
  elseif arg == "calibrate" or arg == "cal" then Lab.Calibrate()
  elseif arg == "calibration" then R.TestWin.Copy(Lab.Calibration())
  elseif arg == "theory" or arg:match("^theory ") then R.TestWin.Copy(Lab.Theory(arg:match("^theory%s*(.*)$")))   -- /am5 lab theory [sp=50 crit=2]: the report in the copy window
  elseif DL().Command then DL().Command(arg) end
end

-- reports for the Dev tools window: every tab as text in one report, and the raw data as a compact export (both open in the copy window)
function Lab.Report(which)
  local o = { "Rotation Lab report  " .. tostring(R.version) .. "  " .. tostring(R.Game and R.Game.label or ""), "" }
  local bl = try(function() return DL().BuildLines() end); if type(bl) == "table" then for _, l in ipairs(bl) do o[#o + 1] = tostring(l) end end
  for _, d in ipairs(TABS) do
    local key, label, fn = d[1], d[2], d[3]
    if fn and (not which or which == key or (which == "audit" and (key == "audit" or key == "press"))) then
      o[#o + 1] = ""; o[#o + 1] = "=== " .. label .. " ==="
      o[#o + 1] = text(try(fn))
    end
  end
  return table.concat(o, "\n")
end
local function scalars(r, skip)
  local k = {}; for key, v in pairs(r) do local t = type(v); if (t == "number" or t == "string" or t == "boolean") and not (skip and skip[key]) then k[#k + 1] = key end end
  table.sort(k)
  local o = {}
  for _, key in ipairs(k) do local v = r[key]; o[#o + 1] = key .. "=" .. (type(v) == "number" and (("%.4g"):format(v)) or tostring(v)) end
  return table.concat(o, " ")
end
function Lab.Export()
  local d = DL(); local l = d and d.Store and d.Store()
  if not l then return "The lab has no saved data yet." end
  local o = { "Rotation Lab data export  " .. tostring(R.version), "Note: the lab's saved data reaches the file on reload or logout; this export reads what is in memory now.", "" }
  local n = 0; for _ in pairs(l.tally or {}) do n = n + 1 end
  o[#o + 1] = ("fights logged %d, observations %d, spells tallied %d, tests done %d, rules %d, timelines %d"):format(#(l.log or {}), #(l.obs or {}), n, (function() local c = 0 for _ in pairs(l.done or {}) do c = c + 1 end return c end)(), (function() local c = 0 for _ in pairs(l.rules or {}) do c = c + 1 end return c end)(), #(l.tl or {}))
  o[#o + 1] = ""; o[#o + 1] = "--- spell tally (lifetime) ---"
  local names = {}; for nm in pairs(l.tally or {}) do names[#names + 1] = nm end; table.sort(names)
  for _, nm in ipairs(names) do o[#o + 1] = nm .. "  " .. scalars(l.tally[nm]) end
  o[#o + 1] = ""; o[#o + 1] = "--- damage per cast by build (n, mean, sd) ---"
  local bks = {}; for bk in pairs(l.facts or {}) do bks[#bks + 1] = bk end; table.sort(bks)
  for _, bk in ipairs(bks) do
    o[#o + 1] = bk
    local sp = {}; for nm in pairs(l.facts[bk]) do sp[#sp + 1] = nm end; table.sort(sp)
    for _, nm in ipairs(sp) do local f = l.facts[bk][nm]; if type(f) == "table" and (f.n or 0) > 0 then local m = f.sx / f.n; local sd = math.sqrt(math.max(0, f.sxx / f.n - m * m)); o[#o + 1] = ("  %s  n=%d mean=%.1f sd=%.1f"):format(nm, f.n, m, sd) end end
  end
  o[#o + 1] = ""; o[#o + 1] = "--- rules ---"
  for k, v in pairs(l.rules or {}) do o[#o + 1] = tostring(k) .. "  " .. (type(v) == "table" and scalars(v) or tostring(v)) end
  o[#o + 1] = ""; o[#o + 1] = "--- finished tests ---"
  for k, v in pairs(l.done or {}) do o[#o + 1] = tostring(k) .. "  " .. (type(v) == "table" and scalars(v) or tostring(v)) end
  o[#o + 1] = ""; o[#o + 1] = "--- newest fights (up to 40) ---"
  local log = l.log or {}
  for i = math.max(1, #log - 39), #log do local r = log[i]; if type(r) == "table" then o[#o + 1] = scalars(r) end end
  o[#o + 1] = ""; o[#o + 1] = "--- newest timelines (up to 12): names, then ds idx kind[x] events ---"
  local tl = l.tl or {}
  for i = math.max(1, #tl - 11), #tl do local r = tl[i]; if type(r) == "table" then o[#o + 1] = scalars(r, { n = true, e = true }); o[#o + 1] = "  names: " .. (type(r.n) == "table" and table.concat(r.n, ", ") or tostring(r.n)); o[#o + 1] = "  events: " .. tostring(r.e) end end
  return table.concat(o, "\n")
end

R.Mark("Lab/Lab")

-- Core/Dev: the developer tools that exist from the first beta, so every change can be measured.
--  * load cost: time and memory for each file (from the marks written at the end of each file)
--  * event cost: how many times each event fired and (when profiling is on) how long our handlers took
--  * memory: this addon's memory now; CPU only when the game has script profiling on
--  * errors: everything we caught, plus Lua errors that mention this addon
--  * baseline: save the numbers, add a feature, and the report shows the difference
-- Nothing here runs by itself: no OnUpdate, no timers. Numbers are read when the window is opened or refreshed.
local ns = AzerothMentor5NS   -- shared with the core add-on (a companion gets its own private table otherwise)
local D = {}
ns.Dev = D

local function db() AzerothMentor5DB = AzerothMentor5DB or {}; AzerothMentor5DB.dev = AzerothMentor5DB.dev or {}; return AzerothMentor5DB.dev end

local function addonMem()
  if type(_G.UpdateAddOnMemoryUsage) == "function" then pcall(UpdateAddOnMemoryUsage) end
  local m = ns.Api.Safe(_G.GetAddOnMemoryUsage, "AzerothMentor5")
  return tonumber(m) or 0
end
local function addonCpu()
  if type(_G.GetCVar) == "function" and GetCVar("scriptProfile") == "1" and type(_G.UpdateAddOnCPUUsage) == "function" then
    pcall(UpdateAddOnCPUUsage); return tonumber(ns.Api.Safe(_G.GetAddOnCPUUsage, "AzerothMentor5"))
  end
end

-- a snapshot of every number the report and the baseline use
function D.Snapshot()
  local s = { mem = addonMem(), files = #ns.MarkCosts(), errors = ns.errCount or 0, regs = ns.Ev.Registrations(), subs = ns.Ev.Count(), fps = tonumber(ns.Api.Safe(_G.GetFramerate)) }
  local first, last = ns.marks[1], ns.marks[#ns.marks]
  s.loadMs = 0; for _, c in ipairs(ns.MarkCosts()) do s.loadMs = s.loadMs + c.ms end          -- the sum of the files' own time, not the wait for other addons
  s.luaKB = collectgarbage("count")
  s.cpu = addonCpu()
  return s
end

local function fmt(n, d) if n == nil then return "n/a" end return (("%." .. (d or 1) .. "f"):format(n)) end
local function delta(now, base, unit, d)
  if base == nil or now == nil then return "" end
  local x = now - base
  return ("  (%s%s%s vs baseline)"):format(x >= 0 and "+" or "", fmt(x, d), unit or "")
end

function D.Report()
  local s, b = D.Snapshot(), db().baseline
  local L = {}
  L[#L + 1] = ("Azeroth Mentor 5 Dev report  version %s  game %s (build %s)"):format(tostring(ns.version), ns.Game.label, tostring(ns.Game.build))
  L[#L + 1] = (b and ("Baseline saved " .. tostring(b.date)) or "No baseline saved yet (press Save baseline when the core is how you want to compare from).")
  L[#L + 1] = ""
  L[#L + 1] = "== Features =="
  L[#L + 1] = ns.FeatureReport()
  L[#L + 1] = ""
  L[#L + 1] = "== Cost right now =="
  L[#L + 1] = ("Memory (this addon): %s KB%s"):format(fmt(s.mem), delta(s.mem, b and b.mem, " KB"))
  L[#L + 1] = ("Load time (all files): %s ms%s"):format(fmt(s.loadMs, 2), delta(s.loadMs, b and b.loadMs, " ms", 2))
  L[#L + 1] = ("Files loaded: %d    Events registered: %d    Handlers: %d%s"):format(s.files, s.regs, s.subs, b and ("  (baseline " .. b.regs .. " / " .. b.subs .. ")") or "")
  local mins = ns.loginT and _G.GetTime and (GetTime() - ns.loginT) / 60 or nil
  L[#L + 1] = ("Since login: %s"):format(mins and ("%.0f min"):format(mins) or "n/a")
  L[#L + 1] = ("CPU: %s"):format(s.cpu and (fmt(s.cpu, 1) .. " ms total" .. ((mins and mins >= 1) and ("  (about %s ms per minute)"):format(fmt(s.cpu / mins, 1)) or "")) or "n/a (turn on script profiling: /console scriptProfile 1, then /reload)")
  L[#L + 1] = ("Frame rate now: %s fps"):format(fmt(s.fps, 0))
  L[#L + 1] = "Timers running: " .. (ns.Sched.JobNames and ns.Sched.JobNames() or "?")
  L[#L + 1] = ("Errors caught: %d%s"):format(s.errors, delta(s.errors, b and b.errors, "", 0))
  L[#L + 1] = ("Event profiling: %s"):format(ns.Ev.profile and "ON (handler time is being measured)" or "off (press Profile on to measure handler time)")
  L[#L + 1] = ""
  -- load cost: at login (what every start pays) and loaded later (a window or feature was opened or used). The biggest ten of each; sizes can dip below zero when the game cleaned up memory, so a size is only shown when it is real
  local early, late = {}, {}
  for _, c in ipairs(ns.MarkCosts()) do local g = c.late and late or early; g[#g + 1] = c end
  local function section(title, g)
    local ms, kb = 0, 0; for _, c in ipairs(g) do ms = ms + c.ms; if c.kb > 0 then kb = kb + c.kb end end
    L[#L + 1] = ("== %s: %d files, %s ms, about %s KB =="):format(title, #g, fmt(ms, 1), fmt(kb, 0))
    local top = {}; for _, c in ipairs(g) do top[#top + 1] = c end
    table.sort(top, function(a, c) return a.ms > c.ms end)
    for i = 1, math.min(10, #top) do local c = top[i]; L[#L + 1] = ("%-26s %7s ms  %s"):format(c.name, fmt(c.ms, 2), c.kb > 0 and (fmt(c.kb, 0) .. " KB") or "") end
    if #top > 10 then L[#L + 1] = ("(+%d smaller files)"):format(#top - 10) end
    L[#L + 1] = ""
  end
  section("Load cost at login", early)
  section("Loaded later (opened or used since login)", late)
  L[#L + 1] = "== Events (calls" .. (ns.Ev.profile and " and handler ms" or "") .. ") =="
  local rows = {}
  for ev, st in pairs(ns.Ev.stats) do rows[#rows + 1] = { ev, st.n, st.t } end
  table.sort(rows, function(a, c) if ns.Ev.profile and a[3] ~= c[3] then return a[3] > c[3] end return a[2] > c[2] end)
  if #rows == 0 then L[#L + 1] = "(no events fired yet)" end
  for i = 1, math.min(15, #rows) do L[#L + 1] = ("%-32s %7d calls%s"):format(rows[i][1], rows[i][2], ns.Ev.profile and ("  %8s ms"):format(fmt(rows[i][3], 2)) or "") end
  L[#L + 1] = ""
  L[#L + 1] = "== Errors (newest last) =="
  if #ns.errors == 0 then L[#L + 1] = "(none)" else for _, e in ipairs(ns.errors) do L[#L + 1] = e end end
  return table.concat(L, "\n")
end

function D.SaveBaseline()
  local s = D.Snapshot(); s.date = (_G.date and date("%Y-%m-%d %H:%M")) or "?"
  db().baseline = s
  return s
end

-- also catch Lua errors from this addon that did not go through ns.Try (a plain error in a script handler)
do
  local get, set = _G.geterrorhandler, _G.seterrorhandler
  if type(get) == "function" and type(set) == "function" then
    local old = get()
    set(function(e)
      local msg = tostring(e)
      if msg:find("AzerothMentor5", 1, true) then ns.Err("lua", msg:sub(1, 400)) end
      if old then return old(e) end
    end)
  end
end

function D.Show()
  local f = D.win
  if not f then
    f = ns.Window.TextWindow("dev", "Azeroth Mentor 5 - Dev tools", 640, 520)
    local W = ns.Window
    local function refresh() f:SetText(D.Report()) end
    f.refresh = refresh
    local btns = {}
    local function add(label, w, fn) local b = W.Button(f.bar, label, fn, w, 20); btns[#btns + 1] = b; return b end
    local function lay()
      local bottom = W.Flow(btns, 0, 0, (function() local bw = tonumber((f.bar:GetWidth())) or 0; if bw <= 100 then bw = (tonumber((f:GetWidth())) or 560) - 16 end return bw end)(), 4, 20, 50)      -- the buttons wrap inside the window, never past its right edge
      local h = -bottom + 2
      f.bar:SetHeight(h); f.scroll:ClearAllPoints(); f.scroll:SetPoint("TOPLEFT", 0, -(h + 4)); f.scroll:SetPoint("BOTTOMRIGHT", -24, 0)
    end
    f:HookScript("OnShow", lay)
    add("Refresh", 70, refresh)
    add("Select all", 80, function() f:Select() end)
    add("Save baseline", 100, function() D.SaveBaseline(); refresh() end)
    f.profBtn = add("Profile: off", 90, function()
      ns.Ev.profile = not ns.Ev.profile
      f.profBtn:SetLabel(ns.Ev.profile and "Profile: ON" or "Profile: off"); refresh()
    end)
    add("Debug", 56, function() if ns.FeatureOn("debug") then ns.Debug.Show() end end)
    add("Reload", 60, function() ReloadUI() end)
    add("What's new", 90, function() ns.Dev.Notes() end)
    f.modeBtn = add("", 100, function() if not ns.DevMode() then ns.SetDebugMode(not ns.DebugMode()) end refresh() end)
    local oldRefresh = refresh
    f.refresh = function() f.modeBtn:SetLabel(ns.DevMode() and "Dev mode: ON" or ns.DebugMode() and "Debug mode: ON" or "Debug mode: off"); lay(); oldRefresh() end
    D.win = f
  end
  f:Show(); f:Raise(); f.refresh()
end

-- ---------- What's new: coloured, divided, with view options (range, by version / one list, type filters, copy, show on updates) ----------
local COL = { v = "|cffffd100", n = "|cff80e680", c = "|cff66ccff", f = "|cffff9966", dim = "|cff9a9a9a", off = "|r" }
local TITLE = { n = "New features", c = "Changes", f = "Bug fixes" }
local TONE = { n = { .16, .38, .2 }, c = { .16, .3, .45 }, f = { .45, .27, .16 } }
local function root() AzerothMentor5DB = AzerothMentor5DB or {}; return AzerothMentor5DB end
local function view()
  local r = root(); r.notesView = r.notesView or {}
  local v = r.notesView
  if v.range == nil then v.range = "since" end
  if v.mode == nil or not v.chosen then v.mode = "list" end
  for _, k in ipairs({ "n", "c", "f" }) do if v[k] == nil then v[k] = true end end
  return v
end
function D.NotesAuto() return root().notesAuto ~= false end

-- the versions to show: since the version the player had, the last ten, or all
local function picked(range, had)
  local out = {}
  for i, e in ipairs(ns.Notes) do
    if range == "all" then out[#out + 1] = e
    elseif range == "ten" then if i <= 10 then out[#out + 1] = e end
    else
      if had and e.v == had then break end
      out[#out + 1] = e
    end
  end
  return out
end

-- a player sees what changed, not how to test it: the "Test: ..." steps and the fake-game note are for testers (Debug mode)
local function vis(t) if ns.DebugMode() then return t end return (t:gsub("%s*Only passes the fake%-game test so far%.", ""):gsub("%s*Test:.*$", "")) end
-- one change = one short line: a note of several sentences becomes a line each, and what is only for testers (Dev tools, Debug, Test marks) is left out for players
local function parts(t)
  local out = {}
  for s in (vis(t):gsub("([%.%!])%s+(%u)", "%1\n%2") .. "\n"):gmatch("(.-)\n") do
    if s ~= "" and (ns.DebugMode() or not (s:find("^Dev ") or s:find("Dev tools", 1, true) or s:find("Dev mode", 1, true) or s:find("Debug", 1, true) or s:find("est marks", 1, true) or s:find("Test windows", 1, true) or s:find("Rotation Lab", 1, true) or s:find("harness", 1, true))) then out[#out + 1] = (s:gsub("%.$", "")) end
  end
  return out
end
-- which list a line belongs to: its own first word decides (notes are written as one text), so a new feature is not listed under Bug fixes
local function sorted(e)
  local o = { n = {}, c = {}, f = {} }
  for _, l in ipairs(e.lines) do
    for _, s in ipairs(parts(l[2])) do
      local k, low = l[1], s:lower()
      if low:find("^new[%s:]") or low:find("^added[%s:]") then k = "n"
      elseif low:find("^fixed[%s:]") or low:find("no longer", 1, true) or low:find("^bug") then k = "f"
      elseif k == "f" or low:find("^changed[%s:]") then k = "c" end
      s = s:gsub("^New: ", ""):gsub("^Added: ", ""):gsub("^Fixed: ", ""):gsub("^Changed: ", "")
      local t = o[k] or o.c; t[#t + 1] = s:sub(1, 1):upper() .. s:sub(2)
    end
  end
  return o
end
local function drawNotes(f)
  local v = view()
  f.fsN, f.texN = 0, 0
  for _, s in ipairs(f.fs) do s:Hide() end
  for _, t in ipairs(f.tex) do t:Hide() end
  local y, W0 = 0, f.cw
  local function nextFS()
    f.fsN = f.fsN + 1
    local s = f.fs[f.fsN]
    if not s then s = ns.Window.text(f.content, "GameFontHighlightSmall", "text"); s:SetJustifyH("LEFT"); s:SetJustifyV("TOP"); f.fs[f.fsN] = s end
    s:Show(); return s
  end
  local function put(txt, indent, tmpl)
    local s = nextFS(); s:ClearAllPoints(); s:SetPoint("TOPLEFT", indent, -y); s:SetWidth(W0 - indent)
    if tmpl and s.SetFontObject then s:SetFontObject(tmpl) end
    s:SetText(txt)
    local h = s:GetStringHeight(); if type(h) ~= "number" then h = 14 * math.max(1, math.ceil(#txt / 78)) end
    y = y + h + 3
  end
  f.bars = f.bars or {}
  for _, t in ipairs(f.bars) do t:Hide() end
  for _, t in ipairs(f.edges or {}) do t:Hide() end
  local nb = 0
  local function heading(k, indent)   -- a coloured bar so New features, Changes and Bug fixes are clearly separate blocks
    nb = nb + 1
    local t = f.bars[nb]; if not t then t = f.content:CreateTexture(nil, "BACKGROUND"); f.bars[nb] = t end
    local c = TONE[k]
    t:ClearAllPoints(); t:SetPoint("TOPLEFT", indent, -y); t:SetSize(W0 - indent, 20); ns.Window.Grad(t, "H", c[1], c[2], c[3], .75, c[1], c[2], c[3], .04); t:Show()      -- 5.0.777: the bar fades out to the right, behind a bright edge
    f.edges = f.edges or {}; local ed = f.edges[nb]; if not ed then ed = f.content:CreateTexture(nil, "ARTWORK"); f.edges[nb] = ed end
    ed:ClearAllPoints(); ed:SetPoint("TOPLEFT", indent, -y); ed:SetSize(3, 20); ed:SetColorTexture(math.min(1, c[1] + .35), math.min(1, c[2] + .35), math.min(1, c[3] + .35), 1); ed:Show()
    local s = nextFS(); s:ClearAllPoints(); s:SetPoint("TOPLEFT", indent + 6, -(y + 3)); s:SetWidth(W0 - indent - 12)
    if s.SetFontObject then s:SetFontObject("GameFontNormal") end
    s:SetText(COL[k] .. TITLE[k] .. COL.off); y = y + 26
  end
  local function rule()
    f.texN = f.texN + 1
    local t = f.tex[f.texN]
    if not t then t = ns.Window.fill(f.content, "ARTWORK", "line"); f.tex[f.texN] = t end
    t:ClearAllPoints(); t:SetPoint("TOPLEFT", 0, -(y + 4)); t:SetSize(W0, 1); do local ar, ag, ab = ns.Theme.C("accent"); ns.Window.Grad(t, "H", ar, ag, ab, .7, ar, ag, ab, 0) end; t:Show(); y = y + 12
  end
  local list = picked(v.range, f.had); f.fell = v.range == "since" and #list == 0; if f.fell then list = picked("ten") end      -- nothing new since your version: the last ten instead of an empty window
  local shown = 0
  if v.mode == "ver" then
    for _, e in ipairs(list) do
      local o = sorted(e)
      if (v.n and #o.n > 0) or (v.c and #o.c > 0) or (v.f and #o.f > 0) then
        shown = shown + 1
        put(COL.v .. e.v .. COL.off, 0, "GameFontNormalLarge"); y = y + 2
        for _, k in ipairs({ "n", "c", "f" }) do
          if v[k] and #o[k] > 0 then
            heading(k, 4)
            for _, s in ipairs(o[k]) do put(COL[k] .. "\226\128\162|r  " .. s, 14); y = y + 2 end
          end
        end
        y = y + 6; rule(); y = y + 4
      end
    end
  else
    local by = {}; for i, e in ipairs(list) do by[i] = sorted(e) end
    for _, k in ipairs({ "n", "c", "f" }) do
      if v[k] then
        local head = false
        for i, e in ipairs(list) do
          for _, s in ipairs(by[i][k]) do
            if not head then heading(k, 0); head = true end
            put(COL[k] .. "\226\128\162|r  " .. s .. "  " .. COL.dim .. e.v .. COL.off, 10); y = y + 2; shown = shown + 1
          end
        end
        if head then rule() end
      end
    end
  end
  if shown == 0 then put(COL.dim .. (v.range == "since" and ("Nothing new since " .. tostring(f.had) .. ".") or "Nothing matches these filters.") .. COL.off, 0) end
  f.content:SetHeight(y + 6)
  local had = f.had
  f.info:SetText(f.fell and ("Nothing new since " .. tostring(ns.version) .. ". The last 10 updates:") or v.range == "since" and (had and ("You had " .. had .. ", you now have " .. tostring(ns.version) .. ".") or ("You now have " .. tostring(ns.version) .. ".")) or ("Version " .. tostring(ns.version)))
  f.bRange.since:SetSelected(v.range == "since"); f.bRange.ten:SetSelected(v.range == "ten"); f.bRange.all:SetSelected(v.range == "all")
  f.bMode.ver:SetSelected(v.mode == "ver"); f.bMode.list:SetSelected(v.mode == "list")
  for _, k in ipairs({ "n", "c", "f" }) do f.bType[k]:SetColor(v[k] and TONE[k] or nil) end
  f.bAuto:SetLabel(D.NotesAuto() and "Updates: ON" or "Updates: off")
end

function D.Notes()
  local f = D.notes
  local W = ns.Window
  if not f then
    f = W.New({ key = "notes", title = "Azeroth Mentor 5 - What's new", w = 600, h = 470 })
    f.cw = 540
    f.fs, f.tex, f.bRange, f.bMode, f.bType = {}, {}, {}, {}, {}
    local function rerender() drawNotes(f) end
    local function btn(label, w, x, y, fn) local b = W.Button(f.body, label, fn, w, 20); b:SetPoint("TOPLEFT", x, y); return b end
    f.bRange.since = btn("Since my version", 110, 0, 0, function() view().range = "since"; rerender() end)
    f.bRange.ten = btn("Last 10", 70, 114, 0, function() view().range = "ten"; rerender() end)
    f.bRange.all = btn("Everything", 80, 188, 0, function() view().range = "all"; rerender() end)
    f.bMode.ver = btn("By version", 80, 300, 0, function() view().mode = "ver"; view().chosen = true; rerender() end)
    f.bMode.list = btn("One list", 70, 384, 0, function() view().mode = "list"; view().chosen = true; rerender() end)
    for i, k in ipairs({ "n", "c", "f" }) do
      f.bType[k] = btn(TITLE[k], 92, (i - 1) * 96, -24, function() local v = view(); v[k] = not v[k]; rerender() end)
    end
    f.bCopy = btn("Copy text", 80, 300, -24, function() ns.TestWin.Copy(ns.NotesText()) end)
    f.bAuto = btn("", 130, 384, -24, function() root().notesAuto = not D.NotesAuto(); rerender() end)
    ns.Window.Tip(f.bAuto, "Show on updates", "Open this window by itself after each update. Click to switch it on or off.")
    f.info = W.text(f.body, "GameFontHighlightSmall", "dim"); f.info:SetPoint("TOPLEFT", 0, -50)
    f.scroll = CreateFrame("ScrollFrame", "AM5Scroll_notes", f.body, "UIPanelScrollFrameTemplate"); ns.Window.SkinScroll(f.scroll)
    f.scroll:SetPoint("TOPLEFT", 0, -68); f.scroll:SetPoint("BOTTOMRIGHT", -24, 0)
    f.inset = W.fill(f.scroll, "BACKGROUND", "inset"); f.inset:SetAllPoints()
    f.content = CreateFrame("Frame", nil, f.scroll); f.content:SetSize(f.cw, 10); f.scroll:SetScrollChild(f.content)
    f:HookScript("OnHide", function() root().notesSeen = tostring(ns.version) end)
    D.notes = f
  end
  f.had = root().notesSeen
  f:Show(); f:Raise(); drawNotes(f)
end

ns.Mark("Core/Dev")

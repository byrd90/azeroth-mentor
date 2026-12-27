-- Core/Debug: the testing and info tools, all in one window. Every tool prints into the copy window (click, Ctrl+A, Ctrl+C), never into chat.
-- Dev-only feature: shows in Settings and the Dev window only while Dev mode is on. /am5 debug opens it.
local ns = AzerothMentor5NS   -- shared with the core add-on (a companion gets its own private table otherwise)
local B = {}
ns.Debug = B
local W = ns.Window

local cap
local function db() AzerothMentor5DB = AzerothMentor5DB or {}; return AzerothMentor5DB end
local out   -- defined after the header helpers below
local function now() return (_G.debugprofilestop and debugprofilestop() or 0) end
local function N(x) return type(x) == "number" and x or 0 end
local function f1(n) return ("%.1f"):format(n or 0) end

-- what every report starts with, so nothing has to be looked up by hand (the Report guide card switches the blocks on and off)
function B.Opts()
  local g = db().guide or {}; db().guide = g
  g.opts = g.opts or {}
  for _, k in ipairs({ "basic", "errs", "wins", "running" }) do if g.opts[k] == nil then g.opts[k] = true end end
  return g.opts
end
local probe = { buf = {}, on = false }
local rec = { buf = {}, on = false }
B.probe, B.rec = probe, rec
function B.state() return { probe = probe.on, rec = rec.on, log = ns.logOn and true or false, ts = db().troubleshoot and true or false } end
function B.Header()
  local o, L = B.Opts(), {}
  if o.basic then
    local P = ns.State.Player()
    L[#L + 1] = ("Azeroth Mentor 5 %s   game %s (build %s)"):format(tostring(ns.version), tostring(ns.Game.label), tostring(ns.Game.build))
    L[#L + 1] = ("Character: %s, level %s %s, %s"):format(tostring(P.name), tostring(P.level), tostring(P.class), tostring(P.zone))
    local mem = ns.Api.Safe(_G.GetAddOnMemoryUsage, "AzerothMentor5")
    local fps = ns.Api.Safe(_G.GetFramerate)
    L[#L + 1] = ("Memory: %s KB (core)   Lua total: %.0f KB   Frame rate: %s   Since login: %s min"):format(type(mem) == "number" and ("%.0f"):format(mem) or "n/a", collectgarbage("count"), type(fps) == "number" and ("%.0f"):format(fps) or "n/a", (ns.loginT and type(_G.GetTime) == "function") and tostring(math.floor(((tonumber(GetTime()) or 0) - ns.loginT) / 60)) or "n/a")
    do local on = {}; for _, k in ipairs(ns.Modules.Keys()) do if ns.Modules.IsOn(k) then on[#on + 1] = k end end; L[#L + 1] = ("Group: %s   Features on (%d): %s"):format(ns.Api.Safe(_G.IsInGroup) == true and "in a group" or "solo", #on, table.concat(on, ", ")) end
    L[#L + 1] = ("Dev mode: %s   Folders loaded: UI %s, Tools %s"):format(ns.DevMode() and "ON" or "off", ns.Loaded.ui and "yes" or "no", ns.Loaded.tools and "yes" or "no")
  end
  if o.errs then
    L[#L + 1] = ("Errors caught: %d%s"):format(tonumber(ns.errCount) or #ns.errors, #ns.errors > 0 and ("   last: " .. tostring(ns.errors[#ns.errors])) or "")
    local b = ns.logBuf or {}
    if #b > 0 then L[#L + 1] = "Log tail:"; for i = math.max(1, #b - 11), #b do L[#L + 1] = "  " .. tostring(b[i]) end end
  end
  if o.wins then
    local w = {}
    for _, f in ipairs(W.all) do if f:IsShown() then w[#w + 1] = f.key end end
    L[#L + 1] = "Windows shown: " .. (#w > 0 and table.concat(w, ", ") or "none")
  end
  if o.running then
    local r = {}
    if ns.logOn then r[#r + 1] = "debug log" end
    if probe.on then r[#r + 1] = "event probe" end
    if rec.on then r[#r + 1] = "hitch recorder" end
    if db().troubleshoot then r[#r + 1] = "troubleshoot" end
    if ns.Ev.profile then r[#r + 1] = "event profiling" end
    L[#L + 1] = "Running: " .. (#r > 0 and table.concat(r, ", ") or "nothing extra")
  end
  if B.context then L[#L + 1] = "Report guide: " .. B.context end
  if #L == 0 then return "" end
  return table.concat(L, "\n") .. "\n\n"
end
function out(title, lines)
  local txt = "== " .. title .. " ==\n" .. table.concat(lines, "\n")
  if cap then cap[#cap + 1] = txt else ns.TestWin.Copy(B.Header() .. txt) end
end

local TOOLS = {}
ns.DebugTools = TOOLS
B.list = TOOLS
local function tool(label, tip, fn) TOOLS[#TOOLS + 1] = { label = label, tip = tip, fn = fn } end
local function LAB(t) return type(t.label) == "function" and t.label() or t.label end
B.Label = LAB

tool("Bug report", "Version, errors, dev report and test marks in one text.", function() ns.Dock.BugReport() end)
tool("Report with screenshot", "Draw a box around the problem, type what happened, save it with a screenshot. Saved reports: Debug > Saved reports.", function() ns.Reports.Snip() end)
tool("Saved reports", "Your saved bug reports: copy or delete.", function() ns.Reports.Open() end)
tool("Supplies report", "What the supply check counted in your bags (food, drink, bandages, ammo), the lines it would show, and how many wrong-stats lines there are.", function() ns.Load("helpers"); if ns.Supply then ns.TestWin.Copy(ns.Supply.Report()) end end)
tool("Reset lessons", "Make every lesson show again: forgets which ones were shown, which you know and which are done. Does not change how often they pop up.", function() ns.Load("extras"); if ns.Lessons then ns.Lessons.Reset() end end)
tool("Trainer check", "What the trainer helper sees: services, notebook, rows matched, the What's training window, the Demon notebook. Run it with the class trainer (or the demon trainer) open.", function() ns.Load("helpers"); if ns.Trainer then ns.TestWin.Copy(ns.Trainer.Check()) end end)
tool("Gear check", "Why an item has no upgrade line: whether Arrows is on (or left to Pawn), the class values, and what Mentor read from the last item you hovered. Hover the item first, then run this.", function() ns.Load("items"); if ns.Gear then ns.TestWin.Copy(ns.Gear.Check()) end end)
tool("New marks", "Which features and settings carry a New mark for you, and which you have already opened. Shift-click the report again after 'New marks reset' to see them all come back.", function() ns.TestWin.Copy(ns.News and ns.News.Report() or "New marks are not loaded.") end)
tool("New marks reset", "Brings every New mark back, as if you had not opened anything yet (for testing the marks).", function() if ns.News then ns.News.Reset(); ns.TestWin.Copy("All New marks are back.\n\n" .. ns.News.Report()) end end)
tool("Tooltip probe", "Opens the Tooltip Probe report (the separate AM5TipProbe addon): text sizes, who changed the UI scale, other add-ons touching tooltips, history. Hover the tooltip first, then use the button on the screen or this.", function() if _G.AM5TipProbe and _G.AM5TipProbe.Toggle then _G.AM5TipProbe.Toggle() else ns.TestWin.Copy("The Tooltip Probe addon (AM5TipProbe) is not installed or not enabled. Put the AM5TipProbe folder in the AddOns folder and turn it on.") end end)
tool("Party line check", "Why the party chat upgrade line did or did not post for the last roll: setting, group, channel, send result and which Mentor user speaks.", function() ns.Load("items"); if ns.Rolls then ns.TestWin.Copy(ns.Rolls.Report()) end end)
tool("Test requests", "What the developer needs you to do: play a while, run a report, go AFK with the probe. Each request has steps and buttons; finished ones leave the list.", function() ns.Requests.Open() end)
tool("Ask a group member for a report", "Another Mentor user in your group can be asked for their Mentor report. They get a prompt first and can say no.", function() ns.Party.PullOpen() end)
tool("Migration report", "Which 4.6 settings were copied into 5.0 and which are still waiting for their module.", function() out("Migration", { ns.Migrate.Report() }) end)
tool("Windows", "Every AM5 window: shown, scale, size, layer, saved position.", function()
  local L = {}
  for _, f in ipairs(W.all) do
    local c = (AzerothMentor5DB.ui or {})[f.key] or {}
    L[#L + 1] = ("%-10s %-6s scale %s alpha %s %dx%d level %s strata %s %s%s"):format(f.key, f:IsShown() and "SHOWN" or "hidden", f1(c.scale or 1), f1(c.alpha or 1), N(f:GetWidth()), N(f:GetHeight()), tostring(f:GetFrameLevel()), tostring(f:GetFrameStrata()), c.point and ("saved " .. c.point .. " " .. math.floor(N(c.x)) .. "," .. math.floor(N(c.y))) or "default spot", c.mini and " MINIMAL" or "")
  end
  local sp = (AzerothMentor5DB.ui or {}).spot
  L[#L + 1] = ""; L[#L + 1] = sp and ("Default spot: " .. math.floor(sp.x) .. "," .. math.floor(sp.y)) or "Default spot: centre"
  out("Windows", L)
end)
tool("Under mouse", "Name, parent chain, layer and size of the frame under the cursor (hover, then press the button's hotkey: it reads 2 seconds after the click).", function()
  local function read()
    local fr = (_G.GetMouseFoci and GetMouseFoci()[1]) or (_G.GetMouseFocus and GetMouseFocus())
    local L = {}
    local n = 0
    while fr and n < 12 do
      n = n + 1
      local nm = fr.GetName and fr:GetName() or "(unnamed)"
      local w, h = N(fr.GetWidth and fr:GetWidth()), N(fr.GetHeight and fr:GetHeight())
      L[#L + 1] = ("%s%s  %dx%d  level %s  strata %s  %s"):format(("  "):rep(n - 1), nm, w, h, tostring(fr.GetFrameLevel and fr:GetFrameLevel()), tostring(fr.GetFrameStrata and fr:GetFrameStrata()), (fr.IsShown and fr:IsShown()) and "shown" or "hidden")
      fr = fr.GetParent and fr:GetParent()
      if fr == _G.UIParent then L[#L + 1] = "UIParent"; break end
    end
    out("Frame under the mouse (2s after click)", L)
  end
  if _G.C_Timer and C_Timer.After then C_Timer.After(2, read) else read() end
end)
tool("Memory", "Where Mentor's memory is: every Mentor folder before and after a clean-up (what was only waste), and the biggest things it keeps (saved data and live tables). Copy it to the developer.", function()
  -- 5.0.619: a real breakdown. A probe showed the core at 17-24 MB and one folder jumping by 19 MB; this says whether that is waste the game had not
  -- cleaned yet (drops after the clean-up) or something kept (still there after), and names the biggest kept things.
  local FOLDERS = { "AzerothMentor5", "AzerothMentor5_UI", "AzerothMentor5_Helpers", "AzerothMentor5_Tools", "AzerothMentor5_World", "AzerothMentor5_Class", "AzerothMentor5_ClassData", "AzerothMentor5_Extras", "AzerothMentor5_Items",
    "AzerothMentor5_Lab", "AzerothMentor5_NextPress", "AzerothMentor5_Windows", "AzerothMentor5_Professions", "AzerothMentor5_SeedData", "AzerothMentor5_PlacesData", "AzerothMentor5_ZoneData", "AzerothMentor5_VendorData", "AzerothMentor5_DungeonData",
    "AzerothMentor5_Keys", "AzerothMentor5_Combat", "AzerothMentor5_Bags", "AzerothMentor5_Vendor", "AzerothMentor5_More", "AzerothMentor5_Stack", "AzerothMentor5_Errors" }
  local function read()
    local t = {}
    if _G.UpdateAddOnMemoryUsage then pcall(UpdateAddOnMemoryUsage) end
    for _, n in ipairs(FOLDERS) do t[n] = tonumber(ns.Api.Safe(_G.GetAddOnMemoryUsage, n)) or 0 end
    return t
  end
  local a = collectgarbage("count"); local m0 = read()
  collectgarbage("collect"); collectgarbage("collect")
  local b = collectgarbage("count"); local m1 = read()
  local L = { ("All add-ons together: %s KB, after the clean-up %s KB (%s KB was waste)"):format(f1(a), f1(b), f1(a - b)), "", "Mentor folders (KB): now -> after the clean-up" }
  local rows, tot0, tot1 = {}, 0, 0
  for _, n in ipairs(FOLDERS) do if (m0[n] or 0) > 0 then rows[#rows + 1] = n; tot0 = tot0 + m0[n]; tot1 = tot1 + m1[n] end end
  table.sort(rows, function(x, y) return m1[x] > m1[y] end)
  for _, n in ipairs(rows) do L[#L + 1] = ("  %-28s %8s -> %8s"):format(n:gsub("^AzerothMentor5_?", "") == "" and "core" or n:gsub("^AzerothMentor5_?", ""), f1(m0[n]), f1(m1[n])) end
  L[#L + 1] = ("  %-28s %8s -> %8s"):format("ALL OF MENTOR", f1(tot0), f1(tot1))
  -- rough size of a table: counted, not exact (strings by length, a fixed cost per entry); stops at a budget so the report itself stays cheap
  local budget
  local function size(v, seen)
    local tv = type(v)
    if tv == "string" then return #v + 24 elseif tv ~= "table" then return 16 end
    if seen[v] or budget <= 0 then return 0 end
    seen[v] = true
    local n = 40
    for k, x in pairs(v) do budget = budget - 1; if budget <= 0 then break end; n = n + size(k, seen) + size(x, seen) + 16 end
    return n
  end
  local function top(title, t, depthName)
    if type(t) ~= "table" then return end
    local list = {}
    for k, v in pairs(t) do
      if type(v) == "table" then budget = 300000; local ok, sz = pcall(size, v, {}); list[#list + 1] = { tostring(k), ok and sz or 0, budget <= 0 } end
    end
    table.sort(list, function(x, y) return x[2] > y[2] end)
    L[#L + 1] = ""; L[#L + 1] = title
    for i = 1, math.min(#list, 12) do if list[i][2] > 20000 then L[#L + 1] = ("  %-28s about %s KB%s"):format((depthName or "") .. list[i][1], f1(list[i][2] / 1024), list[i][3] and " or more (stopped counting)" or "") end end
  end
  local D = _G.AzerothMentor5DB
  top("Biggest saved data (kept between sessions, loaded at every login)", D)
  top("Biggest saved feature data", type(D) == "table" and D.m or nil, "m.")
  top("Biggest live tables (built this session)", ns, "ns.")
  if type(ns.Data) == "table" then top("Biggest loaded data sets", ns.Data, "Data.") end
  L[#L + 1] = ""; L[#L + 1] = "Sizes of tables are estimates. Folders are the game's own numbers."
  out("Memory", L)
end)
tool("Idle OnUpdate", "Counts shown frames running an OnUpdate script. AM5 should show 0.", function()
  local L, mine, total = {}, 0, 0
  if _G.EnumerateFrames then
    local fr = EnumerateFrames()
    while fr do
      -- 5.0.634: some frames answer with a hidden ("secret") value in a fight or on a protected frame; testing one stopped this report for a tester. Read safely.
      if fr.GetScript and fr.IsShown and ns.Api.Yes(fr.IsShown, fr) then
        local ok, h = pcall(fr.GetScript, fr, "OnUpdate")
        if ok and h and not ns.Api.IsSecret(h) then
          total = total + 1
          local nm = ns.Api.Str(fr.GetName and ns.Api.Safe(fr.GetName, fr)) or ""
          if nm:find("^AM5") then mine = mine + 1; L[#L + 1] = "AM5 frame with OnUpdate: " .. nm end
        end
      end
      fr = EnumerateFrames(fr)
    end
  end
  table.insert(L, 1, ("AM5 frames running OnUpdate: %d   (all addons together: %d)"):format(mine, total))
  out("Idle OnUpdate", L)
end)
tool("Game info", "Build, interface, locale, character, UI scale, latency, addon count.", function()
  local v, b, d, iface = "?", "?", "?", "?"
  if _G.GetBuildInfo then v, b, d, iface = GetBuildInfo() end
  local _, _, lat = 0, 0, 0
  if _G.GetNetStats then local _, _, h, w = GetNetStats(); lat = ("home %s ms  world %s ms"):format(tostring(h), tostring(w)) end
  out("Game info", {
    ("Game: %s  version %s build %s (%s) interface %s"):format(ns.Game.label, tostring(v), tostring(b), tostring(d), tostring(iface)),
    ("Locale: %s"):format(tostring(_G.GetLocale and GetLocale())),
    ("Character: %s  %s  level %s"):format(tostring(_G.UnitName and UnitName("player")), tostring(_G.UnitClass and select(1, UnitClass("player"))), tostring(_G.UnitLevel and UnitLevel("player"))),
    ("UI scale %s   screen %sx%s   fps %s"):format(f1(N(UIParent:GetEffectiveScale())), tostring(math.floor(N(GetScreenWidth and GetScreenWidth()))), tostring(math.floor(N(GetScreenHeight and GetScreenHeight()))), f1(N(_G.GetFramerate and GetFramerate()))),
    ("Latency: %s"):format(tostring(lat)),
    ("Addons loaded: %s"):format(tostring((_G.C_AddOns and _G.C_AddOns.GetNumAddOns and ns.Api.Safe(_G.C_AddOns.GetNumAddOns)) or (_G.GetNumAddOns and ns.Api.Safe(_G.GetNumAddOns)) or "?")),
    ("AM5 version %s   dev mode %s"):format(tostring(ns.version), ns.DevMode() and "on" or "off"),
  })
end)
tool("State", "What the game state cache holds (bags, player) and how many real scans happened.", function()
  local u, t, fr = ns.State.Bags(); local p = ns.State.Player()
  out("State", { ("Bags: %d used of %d (%d free)"):format(u, t, fr), ("Real bag scans since login: %d (events only mark it dirty)"):format(ns.State.scans), ("Player: %s, level %s %s, %s"):format(p.name, tostring(p.level), p.class, p.zone) })
end)
tool("Tabs", "Which windows are tabs of the main window, and which you pulled out.", function() out("Tabs", { ns.Tabs and ns.Tabs.Report() or "not loaded" }) end)
tool("Wheel", "The last mouse wheel turns over Mentor's pages: what the game reported and where the page went.", function() out("Wheel", { ns.Shell.WheelReport() }) end)
tool("Errors", "Every error Mentor caught, with time and place.", function() out("Errors", #ns.errors > 0 and ns.errors or { "(none)" }) end)
tool("Event log", "Last 200 events AM5 handled (turn on, play a moment, press again).", function()
  if not ns.Ev.log then ns.Ev.log = {}; ns.Ev.logOn = true; out("Event log", { "Logging started. Do something in game, then press Event log again." }); return end
  local L = {}
  for i = 1, #ns.Ev.log do L[i] = ns.Ev.log[i] end
  ns.Ev.logOn = nil; local keep = ns.Ev.log; ns.Ev.log = nil
  out("Event log (logging now off)", #L > 0 and L or { "(no events handled)" })
end)
tool("Saved data", "What is stored in AzerothMentor5DB (sizes and keys).", function()
  local L = {}
  local function walk(t, pre, depth)
    local keys = {}
    for k in pairs(t) do keys[#keys + 1] = tostring(k) end
    table.sort(keys)
    for _, k in ipairs(keys) do
      local v = t[k]; if v == nil then v = t[tonumber(k)] end
      if type(v) == "table" then
        local n = 0 for _ in pairs(v) do n = n + 1 end
        L[#L + 1] = ("%s%s  {%d}"):format(pre, k, n)
        if depth < 2 then walk(v, pre .. "  ", depth + 1) end
      else L[#L + 1] = ("%s%s = %s"):format(pre, k, tostring(v)) end
    end
  end
  walk(AzerothMentor5DB or {}, "", 0)
  out("Saved data", L)
end)
tool("Reset positions", "Clears every saved window position, size and option (the default spot is kept). Then reload.", function()
  local ui = AzerothMentor5DB.ui or {}
  for k, c in pairs(ui) do if k ~= "spot" and type(c) == "table" then for kk in pairs(c) do c[kk] = nil end end end
  for _, f in ipairs(W.all) do f:Apply() end
  out("Reset positions", { "All window positions and options cleared. Default spot kept." })
end)
tool("Defaults", "Defaults and reset-on-update (also under Dev tools).", function() ns.Defaults.Show() end)
tool("Move windows", "Grid, snap, turn windows on or off (/am5 layout).", function() ns.Layout.Move(true) end)
tool("Default spot", "Show the card to set where new windows appear (/am5 spot).", function() ns.Layout.Spot(true) end)
tool("Dev report", "The cost report (memory, load time, events).", function() ns.Dev.Show() end)
tool("Test marks", "Export what you marked Works / Broken in the test windows.", function() ns.TestWin.Copy(ns.TestWin.Export()) end)

-- ---------- ported from 4.6: logging, event probe, slow-frame recorder, profiler, login report, troubleshoot mode, copy everything ----------
local function setLog(on) ns.logOn = on and true or nil; db().debugOn = on and true or nil end

-- event probe: every game event with a timestamp, auto-off after 30 minutes (it costs real CPU while on)

local function probeStop() if probe.f then probe.f:UnregisterAllEvents(); probe.f:SetScript("OnEvent", nil) end probe.on = false end
local function probeStart()
  if probe.on then return end
  probe.f = probe.f or CreateFrame("Frame"); probe.t0 = now(); probe.on = true
  probe.f:SetScript("OnEvent", function(_, ev, a1)
    local b = probe.buf
    local ok, s = pcall(tostring, a1)
    b[#b + 1] = ("%7.2fs %s %s"):format((now() - probe.t0) / 1000, ev, ok and s or "?")
    if #b > 600 then table.remove(b, 1) end
  end)
  probe.f:RegisterAllEvents()
  if _G.C_Timer and C_Timer.After then C_Timer.After(1800, probeStop) end
end

-- slow-frame recorder: only exists while recording (an OnUpdate runs only then), stops itself after 5 minutes

local function recStop() if rec.f then rec.f:SetScript("OnUpdate", nil) end rec.on = false end
local function recStart()
  if rec.on then return end
  rec.f = rec.f or CreateFrame("Frame"); rec.on = true; rec.t0 = now(); rec.sum = 0
  rec.f:SetScript("OnUpdate", function(_, el)
    if type(el) ~= "number" then return end
    rec.sum = rec.sum + el
    if el >= 0.1 then
      local b = rec.buf
      b[#b + 1] = ("%7.1fs  frame took %d ms"):format(rec.sum, math.floor(el * 1000))
      if #b > 200 then table.remove(b, 1) end
    end
    if rec.sum > 300 then recStop() end
  end)
end

-- login timeline stamps live in the core (ns.login); the troubleshoot / debug-log switches are re-applied at login by the core when they were on
local login = ns.login
function B.OnLogin()
  if db().troubleshoot then ns.logOn = true; ns.Ev.profile = true; recStart() elseif db().debugOn then ns.logOn = true end
end

local function troubleshoot(on)
  db().troubleshoot = on and true or nil
  setLog(on); ns.Ev.profile = on and true or false
  if on then recStart() else recStop() end
end

-- the debug ring (4.6 Launcher debug ring): switches the Launcher shows around the bug icon when you hold Shift and hover it. { label, icon, get, set }
local IC = "Interface\\Icons\\"
function B.Switches()
  return {
    { "Debug log", IC .. "INV_Misc_Note_02", function() return ns.logOn == true end, function(on) setLog(on) end },
    { "Event probe (30 min)", IC .. "INV_Misc_PocketWatch_02", function() return probe.on == true end, function(on) if on then probeStart() else probeStop() end end },
    { "Hitch recorder", IC .. "INV_Misc_PocketWatch_01", function() return rec.on == true end, function(on) if on then recStart() else recStop() end end },
    { "Troubleshoot mode", IC .. "INV_Misc_Wrench_01", function() return db().troubleshoot == true end, function(on) troubleshoot(on) end },
  }
end
tool(function() return ns.logOn and "Debug log: ON" or "Debug log: off" end, "Keeps a log of what AM5 does (last 400 lines, errors included). Press: turns it on/off. Hold Shift: show the log.", function()
  if IsShiftKeyDown and IsShiftKeyDown() then out("Debug log", #ns.logBuf > 0 and ns.logBuf or { "(empty: turn logging on first)" }); return end
  setLog(not ns.logOn)
end)
tool("Show log", "Open the debug log in the copy window.", function() out("Debug log", #ns.logBuf > 0 and ns.logBuf or { "(empty: turn Debug log on first)" }) end)
tool(function() return probe.on and "Event probe: ON" or "Event probe: off" end, "Listens to EVERY game event and writes a timeline. Costs CPU, switches itself off after 30 minutes. Press again to stop.", function() if probe.on then probeStop() else probeStart() end end)
tool("Show probe", "Open the event timeline (last 600 events) in the copy window.", function() out("Event probe", #probe.buf > 0 and probe.buf or { "(empty: turn Event probe on, play a moment, then press this)" }) end)
tool(function() return rec.on and "Hitch recorder: ON" or "Hitch recorder: off" end, "Writes down every frame of 100 ms or more, for 5 minutes. An OnUpdate runs only while it records.", function() if rec.on then recStop() else recStart() end end)
tool("Settings check", "Lists each Settings section, the features in it (on/off, status, whether they have settings) and every card (on/off, snoozed, size, opacity). Open Settings once first so the sections are known.", function()
  local L, M, S = {}, ns.Modules, ns.Shell
  if not (S and S.Secs) then out("Settings check", { "(open the Settings page once first)" }); return end
  for _, sec in ipairs(S.Secs) do
    L[#L + 1] = ("== %s =="):format(sec[2])
    for _, key in ipairs(sec[3] or {}) do
      local d = M.Get(key)
      if not d then L[#L + 1] = ("  %s: NOT REGISTERED"):format(key)
      else
        local n = 0; for _ in ipairs(ns.Settings.List(key) or {}) do n = n + 1 end
        L[#L + 1] = ("  %s (%s): status %s, %s, %d settings%s"):format(d.label or key, key, tostring(M.Status(key)), M.Enabled(key) and "on" or "off", n, d.detect and (", detect " .. (M.DetectOn(key) and "on" or "off")) or "")
      end
    end
  end
  L[#L + 1] = "== Cards =="
  local K = ns.Dock
  for _, key in ipairs(K.Cards()) do
    local c = ns.Window.cfg("card_" .. key)
    L[#L + 1] = ("  %s: %s%s, size %d%%, opacity %d%%"):format(key, K.IsOff(key) and "off" or "on", K.IsSnoozed(key) and ", snoozed" or "", math.floor((c.scale or 1) * 100 + .5), math.floor((c.alpha or 1) * 100 + .5))
  end
  if #K.Cards() == 0 then L[#L + 1] = "  (no card has shown yet)" end
  out("Settings check", L)
end)
tool("Bag check", "Whether the bag arrows, coins and the disenchant tint are on, how many bag add-on windows Mentor found, and the bag buttons it can see right now.", function()
  if ns.Load then ns.Load("items") end
  local I = ns.Items
  out("Bag check", { I and I.OverlayStatus and I.OverlayStatus() or "(the items part is not loaded)", "Open your bags, hover one item, then press this again: a bag add-on window should show as known." })
end)
tool("Show hitches", "Open the slow-frame list in the copy window.", function() out("Slow frames (100 ms or more)", #rec.buf > 0 and rec.buf or { rec.on and "(none yet)" or "(none recorded: turn the Hitch recorder on)" }) end)
tool("Login report", "Time per file at load, and when login and entering the world happened (ms since the first file).", function()
  local L = {}
  for _, c in ipairs(ns.MarkCosts()) do L[#L + 1] = ("%-22s +%6.2f ms  (at %.1f)"):format(c.name, c.ms, c.at) end
  L[#L + 1] = ""
  L[#L + 1] = ("PLAYER_LOGIN at %s ms"):format(login.login and ("%.0f"):format(login.login) or "?")
  L[#L + 1] = ("PLAYER_ENTERING_WORLD at %s ms"):format(login.world and ("%.0f"):format(login.world) or "?")
  L[#L + 1] = ("Hitches so far: %d (see Show hitches)"):format(#rec.buf)
  out("Login report", L)
end)
tool("Profiler", "Memory and CPU of the heaviest addons, and AM5's share. CPU needs /console scriptProfile 1 and a reload.", function()
  local L = {}
  local n = _G.GetNumAddOns and GetNumAddOns() or 0
  if _G.UpdateAddOnMemoryUsage then pcall(UpdateAddOnMemoryUsage) end
  local cpuOn = _G.GetCVar and GetCVar("scriptProfile") == "1"
  if cpuOn and _G.UpdateAddOnCPUUsage then pcall(UpdateAddOnCPUUsage) end
  local rows = {}
  for i = 1, n do
    local nm = select(1, GetAddOnInfo(i))
    local mem = _G.GetAddOnMemoryUsage and GetAddOnMemoryUsage(i) or 0
    local cpu = cpuOn and _G.GetAddOnCPUUsage and GetAddOnCPUUsage(i) or 0
    if type(mem) == "number" and mem > 0 then rows[#rows + 1] = { tostring(nm), mem, type(cpu) == "number" and cpu or 0 } end
  end
  table.sort(rows, function(a, b) return a[2] > b[2] end)
  L[#L + 1] = "Top addons by memory (KB)" .. (cpuOn and " and CPU (ms total since reload)" or " (CPU is off: /console scriptProfile 1, then reload)")
  for i = 1, math.min(#rows, 15) do L[#L + 1] = ("%-30s %9.0f KB  %8.1f ms"):format(rows[i][1], rows[i][2], rows[i][3]) end
  local am = ns.Api.Safe(_G.GetAddOnMemoryUsage, "AzerothMentor5")
  L[#L + 1] = ""; L[#L + 1] = ("AzerothMentor5: %s KB"):format(am and ("%.0f"):format(am) or "n/a")
  L[#L + 1] = ("Event handler time (profile %s):"):format(ns.Ev.profile and "ON" or "off")
  local ev = {}
  for e, st in pairs(ns.Ev.stats) do ev[#ev + 1] = { e, st.n, st.t } end
  table.sort(ev, function(a, b) return a[3] > b[3] end)
  for _, r in ipairs(ev) do L[#L + 1] = ("  %-30s %5d calls  %7.2f ms"):format(r[1], r[2], r[3]) end
  out("Profiler", L)
end)
tool("Data report", "Who loaded ForeverDB (about 100 MB): Mentor, or another addon, and the stack that did it.", function() ns.TestWin.Copy(ns.FDB.Report()) end)
tool("Mana check", "Forever mana plan, step 1: watches which of your mana spells turn 'no mana' (readable even in combat) and logs the moment each flips. Press it to start or stop, fight until you are low on mana, then Mana report.", function()
  local ok, why = ns.ManaCheck.Toggle(); ns.TestWin.Copy(ok and (ns.ManaCheck.On() and "Mana check is ON. Fight until your mana is low, then press Mana report." or "Mana check is off.") or ("Mana check: " .. tostring(why)))
end)
tool("Mana report", "The cost ladder, where your mana sits on it, and every no-mana flip so far.", function() ns.TestWin.Copy(ns.ManaCheck.Report()) end)
tool("Graphics monitor", "Live frame-rate graph, the one-at-a-time graphics test that finds the setting that costs you most, profiles Looks / Mix / Performance / FPS.", function() ns.Gfx.Open() end)
tool("Graphics", "Frame rate and the graphics settings in a copyable list.", function()
  local L = { ("fps now %.0f"):format(N(_G.GetFramerate and GetFramerate())) }
  for _, c in ipairs({ "graphicsQuality", "vsync", "MSAAQuality", "ffxGlow", "shadowMode", "particleDensity", "renderScale", "RAIDsettingsEnabled", "maxFPS", "maxFPSBk", "useUiScale", "uiScale" }) do
    local v = _G.GetCVar and GetCVar(c); if v ~= nil then L[#L + 1] = ("%-22s %s"):format(c, tostring(v)) end
  end
  out("Graphics", L)
end)
tool(function() return db().troubleshoot and "Troubleshoot: ON" or "Troubleshoot: off" end, "ONE switch: starts the debug log, the event timing and the hitch recorder (also after a reload). Play, then Copy EVERYTHING.", function() troubleshoot(not db().troubleshoot) end)
-- ---------- progress popup: gathering or sending a report shows a small window with the step, a bar and the result (also used by Share my data) ----------
local prog
local BARW = 266
local function progWin()
  if prog then return prog end
  local W = ns.Window
  prog = W.New({ key = "reportprog", title = "Report", w = 300, h = 112 })
  local b = prog.body
  prog.line = W.text(b, "GameFontHighlight", "text"); prog.line:SetPoint("TOPLEFT", 0, -4); prog.line:SetWidth(BARW); prog.line:SetJustifyH("LEFT")
  prog.barBg = W.fill(b, "BACKGROUND", "btn"); prog.barBg:SetPoint("TOPLEFT", 0, -34); prog.barBg:SetSize(BARW, 10)
  prog.bar = W.fill(b, "ARTWORK", "accent"); prog.bar:SetPoint("TOPLEFT", 0, -34); prog.bar:SetSize(1, 10)
  prog.res = W.text(b, "GameFontNormalSmall", "dim"); prog.res:SetPoint("TOPLEFT", 0, -52); prog.res:SetWidth(BARW); prog.res:SetJustifyH("LEFT"); prog.res:SetWordWrap(true)
  prog.ok = W.Button(b, "Close", function() prog:Hide() end, 64, 20); prog.ok:SetPoint("BOTTOMRIGHT", 0, 0)
  return prog
end
function B.Progress(title)
  local P = progWin()
  if P.title and P.title.SetText then P.title:SetText(title or "Report") end
  P.n = 0; P.line:SetText("Starting ..."); P.res:SetText(""); P.bar:SetSize(1, 10); P.bar:SetColorTexture(ns.Theme.C("accent")); P.ok:Hide(); P:Show(); P:Raise()
end
function B.ProgressSet(frac, text) local P = progWin(); P.bar:SetWidth(math.max(1, BARW * math.min(1, frac))); P.line:SetText(text or "") end
function B.ProgressMsg(text) local P = progWin(); P.n = (P.n or 0) + 1; B.ProgressSet(1 - .85 ^ P.n, text) end   -- no known number of steps: the bar creeps toward the end
function B.ProgressDone(text, bad)
  local P = progWin()
  P.bar:SetWidth(BARW); P.bar:SetColorTexture(ns.Theme.C(bad and "bad" or "good"))
  P.line:SetText(bad and "Finished, with problems" or "Done"); P.res:SetText(text or ""); P.ok:Show()
end
-- run a list of steps { label, fn } one at a time (a short pause between, so the popup can draw), each under pcall so one broken step never stops the report.
-- A failed step is listed in the popup and in the report with its error. build(parts, failed) makes the text; it is then opened in the copy window.
function B.RunReport(title, steps, build)
  local token = (B.jobTok or 0) + 1; B.jobTok = token
  local n, failed, i = #steps, {}, 0
  cap = {}
  B.Progress(title)
  local function nxt()
    if B.jobTok ~= token then return end
    if i > 0 then
      local st = steps[i]; local ok, e = pcall(st[2])
      if not ok then failed[#failed + 1] = { st[1], tostring(e) }; if cap then cap[#cap + 1] = "== " .. st[1] .. " ==\n(this part failed: " .. tostring(e) .. ")" end end
    end
    i = i + 1
    if i <= n then B.ProgressSet((i - 1) / n, ("Step %d of %d: %s"):format(i, n, steps[i][1])); ns.Sched.After(.05, nxt); return end
    local parts = cap; cap = nil
    local ok, text = pcall(build, parts, failed)
    if not ok then failed[#failed + 1] = { "put together", tostring(text) }; text = "The report could not be put together: " .. tostring(text) .. "\n\n" .. table.concat(parts, "\n\n") end
    ns.TestWin.Copy(text)
    if #failed == 0 then B.ProgressDone(("All %d steps worked. The copy window is open: click the box, Ctrl+A, Ctrl+C, and paste it to the developer."):format(n))
    else
      local l = {}; for _, f in ipairs(failed) do l[#l + 1] = f[1] .. ": " .. f[2]:sub(1, 90) end
      B.ProgressDone(("%d of %d steps failed (the rest is in the copy window, the errors are in its first lines):\n%s"):format(#failed, n, table.concat(l, "\n")), true)
      if ns.Err then for _, f in ipairs(failed) do pcall(ns.Err, "report " .. f[1], f[2]) end end
    end
  end
  nxt()
end
local function toolStep(label) return { label, function() for _, t in ipairs(TOOLS) do if t.label == label then t.fn() end end end } end
local function problems(L, failed)
  if #failed == 0 then return end
  L[#L + 1] = "== Report problems (" .. #failed .. " step(s) failed) =="
  for _, f in ipairs(failed) do L[#L + 1] = f[1] .. ": " .. f[2] end
  L[#L + 1] = ""
end
-- the one big report as text (also what a group member sends when asked for "everything")
local function everythingJob()
  local head = {}
  local steps = { { "Dev report", function() head[1] = ns.Dev.Report() end }, { "Test marks", function() head[2] = ns.TestWin.Export() end } }
  for _, w in ipairs({ "Windows", "Game info", "Memory", "State", "Profiler", "Login report", "Errors", "Saved data", "Idle OnUpdate" }) do steps[#steps + 1] = toolStep(w) end
  steps[#steps + 1] = { "Debug log", function() out("Debug log", #ns.logBuf > 0 and ns.logBuf or { "(logging off)" }) end }
  steps[#steps + 1] = { "Event probe", function() out("Event probe", #probe.buf > 0 and probe.buf or { "(probe off)" }) end }
  steps[#steps + 1] = { "Slow frames", function() out("Slow frames", #rec.buf > 0 and rec.buf or { "(none or recorder off)" }) end }
  local function build(parts, failed)
    local L = { "Azeroth Mentor 5 FULL report  " .. tostring(ns.version) .. "  " .. ns.Game.label, "" }
    problems(L, failed)
    L[#L + 1] = head[1] or "(Dev report is missing: see the problems above)"; L[#L + 1] = ""; L[#L + 1] = "== Test marks =="; L[#L + 1] = head[2] or "(missing)"; L[#L + 1] = ""
    for _, p in ipairs(parts) do L[#L + 1] = p; L[#L + 1] = "" end
    return table.concat(L, "\n")
  end
  return steps, build
end
function B.Everything()
  cap = {}
  local steps, build = everythingJob(); local failed = {}
  for _, st in ipairs(steps) do local ok, e = pcall(st[2]); if not ok then failed[#failed + 1] = { st[1], tostring(e) } end end
  local parts = cap; cap = nil
  return build(parts, failed)
end
tool("Share my data", "Packs what the collector gathered (mobs, loot, vendors, trainers, quests ...) and your settings into one block of text to copy and send, instead of the saved file. Same as /am5 share.", function() ns.Share.Open() end)
-- Health report: the second thing a data player sends (the first is Share my data). Errors, slow frames, idle cost, memory, the busiest addons and load times in one short text.
-- No waiting and nothing to start: it reads what is already known. Slow frames are listed only if the Debug hitch recorder happens to be on.
local function healthJob()
  local steps = {}
  for _, w in ipairs({ "Game info", "Errors", "Idle OnUpdate", "Memory", "Login report", "Profiler" }) do steps[#steps + 1] = toolStep(w) end
  steps[#steps + 1] = { "Spells with no rotation rule", function()
    local lab = AzerothMentor5DB and AzerothMentor5DB.m and AzerothMentor5DB.m.lab   -- spells the Rotation Lab found that no rule uses (it fills while you play)
    -- 5.0.635: this character's class only (the list is shared by all characters; a Shaman's report listed Druid and Paladin spells)
    local nr, other = {}, 0
    local cls; if _G.UnitClass then local _, c = UnitClass("player"); cls = c end
    local by = type(lab) == "table" and type(lab.unmodeledClass) == "table" and lab.unmodeledClass or {}
    if type(lab) == "table" and type(lab.unmodeled) == "table" then
      for nm, lv in pairs(lab.unmodeled) do
        if by[nm] == cls then nr[#nr + 1] = ("%s (learned at level %s)"):format(nm, tostring(lv)) else other = other + 1 end
      end
    end
    table.sort(nr)
    if other > 0 then nr[#nr + 1] = ("(%d more belong to other classes or are not sorted yet: they sort themselves when that character logs in)"):format(other) end
    out("Spells with no rotation rule", #nr > 0 and nr or { "(none found yet. The list fills while you play and level up)" })
  end }
  steps[#steps + 1] = { "Slow frames", function() out("Slow frames (100 ms or more)", #rec.buf > 0 and rec.buf or { "(none recorded: the slow-frame recorder is off. Switch it on under Debug only when asked)" }) end }
  local function build(parts, failed)
    local L = { "Azeroth Mentor 5 HEALTH report  " .. tostring(ns.version) .. "  " .. ns.Game.label, "Errors caught: " .. #ns.errors .. "   Slow frames: " .. #rec.buf, "" }
    problems(L, failed)
    for _, p in ipairs(parts) do L[#L + 1] = p; L[#L + 1] = "" end
    return table.concat(L, "\n")
  end
  return steps, build
end
function B.Health()
  cap = {}
  local steps, build = healthJob(); local failed = {}
  for _, st in ipairs(steps) do local ok, e = pcall(st[2]); if not ok then failed[#failed + 1] = { st[1], tostring(e) } end end
  local parts = cap; cap = nil
  return build(parts, failed)
end
tool("Health report", "Errors, slow frames, idle cost, memory, the busiest addons and load times in one text to send. Shows a progress popup while it gathers. Same as /am5 health. Also included in Share my data.", function() local st, bd = healthJob(); B.RunReport("Health report", st, bd) end)
tool("Copy EVERYTHING", "One report: bug report, windows, game info, memory, profiler, login, log, hitches, event probe, errors, saved data, idle OnUpdate. Shows a progress popup with each step; a step that fails is listed and the rest still comes.", function() local st, bd = everythingJob(); B.RunReport("Copy EVERYTHING", st, bd) end)
-- tools that belong to modules not ported yet: present now, filled when the module arrives (coming soon)
local function soon(label, mod) tool(label, "Coming soon: arrives with the " .. mod .. " module.", function() out(label, { "Coming soon. This tool arrives with the " .. mod .. " module (it needs that module's data)." }) end) end
-- Duplicates check: for every 5.0 module that has a 4.6 twin, says whether 4.6 stands down (file retired, or a 4.6 job guard hands the job over) or whether both still show.
-- The "what doubles" column is what the two versions are known to draw from reading their code; it has not been compared in game.
local TWINS = {
  { "smallhelp", { "Extras.lua" }, "" }, { "custom", { "Custom.lua" }, "" }, { "legacy", { "Legacy.lua" }, "" }, { "account", { "Inventory.lua" }, "" }, { "dropup", { "UpgradeSrc.lua" }, "" },
  { "coach", { "Coach.lua" }, "" }, { "mobwhy", { "MobWhy.lua" }, "" }, { "boosts", { "Boosts.lua" }, "" }, { "prices", { "Prices.lua" }, "" }, { "track", { "Track.lua" }, "" }, { "rolltrack", { "RollTrack.lua" }, "" },
  { "gems", { "Gems.lua" }, "a Did-you-know card from each version" }, { "autoask", { "AutoAsk.lua" }, "the automatic-actions offer from each version" },
  { "setup", { "Guide.lua" }, "a setup offer from each version" }, { "tour", { "Guide.lua" }, "a tour from each version" },
  { "bestfor", { "BestFor.lua" }, "'your alt could use this' on item tooltips, and two Best-for windows" }, { "stats", { "Stats.lua" }, "two statistics windows" },
  { "improve", { "Improve.lua" }, "a post-fight score card from each version" }, { "journal", { "Journal.lua" }, "two dungeon journals" },
  { "disenchant", { "Disenchant.lua" }, "disenchant advice twice on item tooltips and at vendors" }, { "crafts", { "Crafts.lua" }, "two 'what can I craft' windows" },
  { "classguide", { "ClassGuides.lua" }, "class guide lines on tooltips" }, { "tipcursor", { "TipCursor.lua" }, "tooltip follows the cursor (harmless, same result)" },
  { "history", { "History.lua" }, "both record kills and loot (double writes, no visible twin)" }, { "macroranks", { "MacroRanks.lua" }, "both rewrite spell ranks in macros (same result)" },
  { "manadrink", { "ManaDrink.lua" }, "both rewrite the Mentor Mana macro (same result)" }, { "combattext", { "CombatText.lua" }, "game text restyle (off by default)" },
  { "pvpzone", { "PvPZone.lua" }, "a PvP zone icon from each version" }, { "dungeonbar", { "DungeonBar.lua" }, "a dungeon bar from each version" },
  { "pet", { "PetWatch.lua", "HunterPets.lua" }, "a pet card and pet tooltip lines from each version" }, { "party", { "Party.lua", "PartySync.lua" }, "two party windows; hello on two addon channels (AMNT and AMNT5, so they cannot confuse each other)" },
  { "keys", { "KeyPlan.lua", "KeyRoles.lua", "KeyLayout.lua" }, "two key planners" }, { "combat", { "Recap.lua", "Nemesis.lua" }, "a death recap from each version" },
  { "nameplates", { "NpcIcons.lua", "NameMarks.lua" }, "two sets of icons and name marks on nameplates" }, { "talents", { "TalentAuto.lua", "TalentOverlay.lua" }, "talent auto-learn and talent overlay twice" },
  { "checks", { "Reminders.lua" }, "a before-you-go card and a reminders card" }, { "places", { "Places.lua" }, "two nearest-place lists and arrows" }, { "professions", { "ProfGuide.lua" }, "two profession guides" },
  { "trainer", { "Trainer.lua", "TrainerBook.lua" }, "trainer badges from each version (a 4.6 job guard hands this over)" }, { "vendor", { "Vendors.lua", "QuestBuy.lua" }, "shopping card from each version (a 4.6 job guard hands this over)" },
  { "loot", { "Loot.lua", "LootRoll.lua", "LootWin.lua" }, "a loot card from each version (a 4.6 job guard hands this over)" }, { "fishing", { "Fishing.lua", "FishLog.lua", "FishExtras.lua" }, "a fishing button from each version (a 4.6 job guard hands this over)" },
  { "alerts", { "EnemyAlert.lua" }, "" }, { "mail", { "Mail.lua", "MailPanel.lua" }, "a mail card and panel from each version (a 4.6 job guard hands this over)" },
}
tool("Duplicates check", "For every 5.0 module with a 4.6 twin: does 4.6 stand down, or do both show? Only looks at what is installed and on right now.", function()
  local Bg, M, L = ns.Bridge, ns.Modules, {}
  local old = _G.SLASH_MENTORNEXT1 ~= nil      -- 4.6's own Lua; the AzerothMentor folder can also be the stub that only keeps its saved data
  L[#L + 1] = "Duplicates check. Azeroth Mentor 4.6 loaded: " .. tostring(old)
  if not old then L[#L + 1] = "4.6 is not loaded, so nothing can double."; out("Duplicates check", L); return end
  local retired, handed, both = {}, {}, {}
  for _, t in ipairs(TWINS) do
    local mod, files, what = t[1], t[2], t[3]
    if M.Get(mod) and M.IsOn(mod) then
      local all = true; for _, f in ipairs(files) do if not Bg.Retires(f) then all = false end end
      if all then retired[#retired + 1] = mod .. " (" .. table.concat(files, ", ") .. ")"
      elseif what:find("job guard") then handed[#handed + 1] = mod .. ": " .. what
      else both[#both + 1] = mod .. " <-> " .. table.concat(files, ", ") .. ": " .. (what ~= "" and what or "4.6 file not retired yet") end
    end
  end
  L[#L + 1] = ""; L[#L + 1] = ("4.6 file skipped, nothing doubles (%d):"):format(#retired); for _, x in ipairs(retired) do L[#L + 1] = "  " .. x end
  L[#L + 1] = ""; L[#L + 1] = ("4.6 job guard hands the job to 5.0 when 4.6's own switch agrees (%d):"):format(#handed); for _, x in ipairs(handed) do L[#L + 1] = "  " .. x end
  L[#L + 1] = ""; L[#L + 1] = ("STILL LOADED TWICE (%d): turn one side off, or tell me which to retire"):format(#both); for _, x in ipairs(both) do L[#L + 1] = "  " .. x end
  out("Duplicates check", L)
end)
local function labTool(label, tip, fn) tool(label, tip, function() ns.Load("lab"); local Lb = ns.Lab; if Lb and Lb[fn] then local ok, t = pcall(Lb[fn], fn == "Report" and label:find("audit") and "audit" or nil); ns.TestWin.Copy(ok and t or ("This report failed: " .. tostring(t))) else ns.TestWin.Copy("The Rotation Lab is not loaded here.") end end) end
labTool("Lab report", "Every Rotation Lab tab as text in one report: build, session, status, rules, spells, mana, audit, press now, coverage. Opens in the copy window.", "Report")
labTool("Lab audit and press now", "Only the Audit (where damage is lost) and the Press now policy, as text.", "Report")
labTool("Lab theory report", "The rotation worked out from your spell and talent tooltips and your stats: every spell's numbers, the suggested list with reasons, lists compared in the simulator, stat weights, readable and unreadable stats, tooltip mismatches and the coming soon lines. Builds once if nothing was built yet (out of combat).", "Theory")
labTool("Lab reference report", "The list the rotation helper runs, the list your fights proved and the theory list, each against a hand-written reference order for your spec: order agreement, spells more than two places apart, upkeep spells missing, and resource gates one side has and the other lacks. Reports only; no list is changed.", "Reference")
labTool("Lab calibration report", "The result of the guided training-dummy run (Lab action Calibrate): per spell the measured damage per cast, cast time and cost against what the Theory tab expects, with anything more than 25% apart marked.", "Calibration")
labTool("Lab data export", "The Lab's raw data as compact text: spell tally, damage per cast by build, rules, finished tests, the newest 40 fights and 12 timelines. For sending or checking the numbers.", "Export")
soon("Nameplate inspector", "nameplates"); soon("Mailbox report", "mail"); soon("Key planner log", "keys"); soon("Bar checks", "checks")

-- ---------- Aura trace (5.0.661): why does a buff keep coming and going? ----------
-- 30 seconds of every buff and debuff that lands on or leaves you and your pet, the game's own floating "<Buff>" / "<Buff> fades" lines, and what else the
-- game reported in the moment before. Listens only while it runs, then opens the report in the copy window.
do
  local A = ns.Api
  local tr = { secs = 30 }
  B.AuraTrace = tr
  local NEAR = { "UNIT_STATS", "UNIT_ATTACK_POWER", "UNIT_MAXHEALTH", "UNIT_MAXPOWER", "UNIT_PET", "UNIT_INVENTORY_CHANGED", "PLAYER_EQUIPMENT_CHANGED", "SPELL_POWER_CHANGED", "UNIT_SPELLCAST_SUCCEEDED", "PLAYER_TARGET_CHANGED", "UNIT_LEVEL", "SPELLS_CHANGED", "PLAYER_TALENT_UPDATE", "PET_BAR_UPDATE", "GROUP_ROSTER_UPDATE", "ZONE_CHANGED" }
  local function clean(v) if v == nil or A.IsSecret(v) then return nil end return v end
  local function now() return (_G.GetTime and GetTime()) or 0 end
  local function note(s) if #tr.log < 400 then tr.log[#tr.log + 1] = ("%6.2f  %s"):format(now() - tr.t0, s) end end
  local function rec(name) local r = tr.by[name]; if not r then r = { name = name, add = {}, rem = {}, near = {} }; tr.by[name] = r; tr.order[#tr.order + 1] = r end return r end
  local function hit(kind, unit, a)
    local nm = clean(a.name) or "(hidden by the game)"
    local r = rec(unit .. ": " .. tostring(nm)); r.id = r.id or clean(a.spellId); r.dur = clean(a.duration) or r.dur; r.src = clean(a.sourceUnit) or r.src
    local l = kind == "+" and r.add or r.rem; l[#l + 1] = now()
    for e, t in pairs(tr.last) do if now() - t <= .25 then r.near[e] = (r.near[e] or 0) + 1 end end
    note(("%s %s %s (spell %s%s)"):format(kind == "+" and "ON  " or "OFF ", unit, tostring(nm), tostring(clean(a.spellId) or "?"), kind == "+" and clean(a.duration) and (", lasts " .. ((a.duration == 0) and "until removed" or (tostring(a.duration) .. " s"))) or ""))
  end
  local function scan(unit)      -- everything on the unit now: { [instance] = aura }
    local t, U = {}, _G.C_UnitAuras; if not (U and U.GetAuraDataByIndex) then return t end
    for _, f in ipairs({ "HELPFUL", "HARMFUL" }) do for i = 1, 60 do local a = A.Safe(U.GetAuraDataByIndex, unit, i, f); if type(a) ~= "table" then break end local id = clean(a.auraInstanceID); if id then t[id] = a end end end
    return t
  end
  local function onAura(unit, info)
    if unit ~= "player" and unit ~= "pet" then return end
    local have = tr.have[unit] or {}
    if type(info) == "table" and not clean(info.isFullUpdate) and (info.addedAuras or info.removedAuraInstanceIDs or info.updatedAuraInstanceIDs) then
      for _, id in ipairs(info.removedAuraInstanceIDs or {}) do local a = clean(id) and have[id]; if a then hit("-", unit, a); have[id] = nil end end
      for _, a in ipairs(info.addedAuras or {}) do local id = clean(a.auraInstanceID); if id then have[id] = a; hit("+", unit, a) end end
      tr.upd = tr.upd + #(info.updatedAuraInstanceIDs or {})
    else
      tr.full = tr.full + 1
      local new = scan(unit)
      for id, a in pairs(have) do if not new[id] then hit("-", unit, a) end end
      for id, a in pairs(new) do if not have[id] then hit("+", unit, a) end end
      have = new
    end
    tr.have[unit] = have
  end
  local function cv(n) local f = (_G.C_CVar and _G.C_CVar.GetCVar) or _G.GetCVar; return f and tostring(clean(A.Safe(f, n))) or "?" end
  function tr.Text()
    local L = { "Aura trace  " .. tostring(ns.version) .. "  " .. tostring(ns.Game.label) .. "  (" .. ("%.0f"):format((tr.t1 or now()) - (tr.t0 or 0)) .. " seconds)", "", "== What keeps coming and going ==" }
    local rows = {}
    for _, r in ipairs(tr.order or {}) do if #r.add + #r.rem >= 3 then rows[#rows + 1] = r end end
    table.sort(rows, function(a, b) return #a.add + #a.rem > #b.add + #b.rem end)
    for _, r in ipairs(rows) do
      local function moments(l) local m = {}; for _, x in ipairs(l) do if not m[1] or x - m[#m] > .15 then m[#m + 1] = x end end return m end      -- things in the same instant are one moment
      local ma, gap = moments(r.add); if #ma >= 2 then gap = (ma[#ma] - ma[1]) / (#ma - 1) end
      local same = 0; for _, x in ipairs(r.rem) do for _, y in ipairs(r.add) do if math.abs(x - y) <= .15 then same = same + 1; break end end end
      L[#L + 1] = ("%s (spell %s): on %d times, off %d times%s"):format(r.name, tostring(r.id or "?"), #r.add, #r.rem, (#ma < #r.add and (", in %d moments of about %d at once"):format(#ma, math.floor(#r.add / math.max(1, #ma) + .5)) or "") .. (gap and (", about every %.1f seconds"):format(gap) or ""))
      L[#L + 1] = ("    lasts: %s   put on by: %s"):format(r.dur == 0 and "until removed" or (r.dur and (tostring(r.dur) .. " s") or "?"), tostring(r.src or "?"))
      if #r.rem > 0 and same >= #r.rem * .7 then L[#L + 1] = "    -> taken off and put straight back in the same moment: the game is renewing it. You do not really lose it."
      elseif #r.rem > 0 then L[#L + 1] = "    -> it is really gone for a while between the two: something ends it and something else starts it again." end
      local nr = {}; for e, c in pairs(r.near) do nr[#nr + 1] = { e, c } end; table.sort(nr, function(a, b) return a[2] > b[2] end)
      local t = {}; for i = 1, math.min(5, #nr) do t[i] = ("%s %d of %d times"):format(nr[i][1], nr[i][2], #r.add + #r.rem) end
      L[#L + 1] = "    just before it (within 0.25 s): " .. (#t > 0 and table.concat(t, ", ") or "nothing else the game reported")
    end
    if #rows == 0 then L[#L + 1] = "(nothing came and went three times or more while this ran)" end
    L[#L + 1] = ""; L[#L + 1] = "== Who writes the text on your screen =="
    L[#L + 1] = ("The game sent %d \"buff on\" and %d \"buff fades\" lines to its own floating combat text."):format(tr.ctOn or 0, tr.ctOff or 0)
    L[#L + 1] = "Game setting for those lines (floatingCombatTextAuras_v2): " .. cv("floatingCombatTextAuras_v2") .. "   floating text itself: " .. cv("enableFloatingCombatText")
    local S = ns.Settings
    L[#L + 1] = "Mentor's Combat text: Restyle " .. tostring(S.Get("combattext", "gOn")) .. ", Auras " .. tostring(S.Get("combattext", "gAuras")) .. (S.Get("combattext", "gOn") and S.Get("combattext", "gAuras") and (S.Get("combattext", "gQuiet") ~= false and ", Skip repeats on: Mentor writes the buff lines and leaves renewals out" or "  <- the game's buff lines are on, repeats included. Turn on Skip repeats (or turn Auras off)") or "")
    L[#L + 1] = ("Aura updates: %d changed in place, %d full lists"):format(tr.upd or 0, tr.full or 0)
    L[#L + 1] = ""; L[#L + 1] = "== Timeline (seconds from the start) =="
    for _, x in ipairs(tr.log or {}) do L[#L + 1] = x end
    return table.concat(L, "\n")
  end
  function tr.Stop()
    if not tr.on then return end
    tr.on = nil; tr.t1 = now(); if tr.f then tr.f:UnregisterAllEvents() end
    ns.TestWin.Copy(tr.Text())
  end
  function tr.Start()
    tr.on, tr.t0, tr.t1, tr.by, tr.order, tr.log, tr.last, tr.have, tr.upd, tr.full, tr.ctOn, tr.ctOff = true, now(), nil, {}, {}, {}, {}, {}, 0, 0, 0, 0
    tr.run = (tr.run or 0) + 1; local run = tr.run
    if not tr.f then
      tr.f = CreateFrame("Frame")
      tr.f:SetScript("OnEvent", function(_, e, a, b)
        if not tr.on then return end
        if e == "UNIT_AURA" then local ok, er = pcall(onAura, clean(a), b); if not ok then note("(could not read: " .. tostring(er) .. ")") end
        elseif e == "COMBAT_TEXT_UPDATE" then
          local k = clean(a); if type(k) ~= "string" or not k:find("AURA", 1, true) then return end
          local nm = _G.C_CombatText and _G.C_CombatText.GetCurrentEventInfo and clean((A.Safe(_G.C_CombatText.GetCurrentEventInfo))) or clean(b)
          if k:find("END", 1, true) then tr.ctOff = tr.ctOff + 1 else tr.ctOn = tr.ctOn + 1 end
          note("TEXT " .. k .. " " .. tostring(nm or "?"))
        else local u = clean(a); if type(u) ~= "string" or u == "player" or u == "pet" or not e:find("^UNIT_") then tr.last[e .. ((e:find("^UNIT_") and type(u) == "string") and (" " .. u) or "")] = now() end end
      end)
    end
    tr.have.player, tr.have.pet = scan("player"), scan("pet")
    pcall(tr.f.RegisterEvent, tr.f, "UNIT_AURA"); pcall(tr.f.RegisterEvent, tr.f, "COMBAT_TEXT_UPDATE")
    for _, e in ipairs(NEAR) do pcall(tr.f.RegisterEvent, tr.f, e) end
    if ns.Say then ns.Say("Aura trace: recording for " .. tr.secs .. " seconds. The report opens by itself.") end
    ns.Sched.After(tr.secs, function() if tr.on and tr.run == run then tr.Stop() end end)
  end
  tool(function() return tr.on and "Aura trace: ON" or "Aura trace" end, "Why does a buff keep coming and going? Records 30 seconds of every buff on you and your pet, the game's floating buff text, and what happened just before. The report opens by itself. Press again to stop early.", function() if tr.on then tr.Stop() else tr.Start() end end)
end

-- groups: the Dev tools tab shows a few group buttons; each opens one popup window with its tools
B.groups = {
  { key = "win", label = "Windows and layout", tip = "Default spot, windows list, frame under the mouse, reset positions." },
  { key = "perf", label = "Performance", tip = "Memory, idle OnUpdate, profiler, graphics, login report, hitch recorder, event probe." },
  { key = "logs", label = "Logs and state", tip = "Game info, state, errors, event log, saved data, debug log, troubleshoot switch." },
  { key = "lab", label = "Rotation Lab", tip = "Lab report (every tab as text), audit and press now, and the raw data export." },
  { key = "checks", label = "Module checks", tip = "Aura trace, Trainer check, Supplies report, Bag check: what a module sees right now. Open the window it belongs to first." },
  { key = "items", label = "Item checks", tip = "Gear check: why an item has no upgrade line. Hover the item first, then run it. Tooltip probe: opens the Tooltip Probe report." },
  { key = "soon", label = "Module tools (soon)", tip = "Tools that arrive with their module: nameplate inspector, mailbox report, key planner log, bar checks." },
}
local CORE = { ["Bug report"] = true, ["Move windows"] = true, ["Defaults"] = true, ["Dev report"] = true, ["Test marks"] = true, ["Copy EVERYTHING"] = true }
local RULES = {
  { "Default spot", "win" }, { "Windows", "win" }, { "Under mouse", "win" }, { "Reset positions", "win" },
  { "Memory", "perf" }, { "Idle OnUpdate", "perf" }, { "Profiler", "perf" }, { "Graphics monitor", "perf" }, { "Graphics", "perf" }, { "Login report", "perf" }, { "Hitch recorder", "perf" }, { "Show hitches", "perf" }, { "Event probe", "perf" }, { "Show probe", "perf" },
  { "Aura trace", "checks" }, { "New marks", "checks" }, { "Mana ", "checks" }, { "Trainer check", "checks" }, { "Supplies report", "checks" }, { "Bag check", "checks" }, { "Gear check", "items" }, { "Tooltip probe", "items" }, { "Party line check", "items" }, { "Lab ", "lab" }, { "Nameplate inspector", "soon" }, { "Mailbox report", "soon" }, { "Key planner log", "soon" }, { "Bar checks", "soon" }, 
}
local function groupOf(t)
  local lab = LAB(t)
  if CORE[lab] then return "core" end
  for _, r in ipairs(RULES) do if lab:sub(1, #r[1]) == r[1] then return r[2] end end
  return "logs"
end
function B.Tools(group) local L = {}; for _, t in ipairs(TOOLS) do if groupOf(t) == group then L[#L + 1] = t end end return L end

function B.Group(key)
  B.wins = B.wins or {}
  local g; for _, x in ipairs(B.groups) do if x.key == key then g = x end end
  if not g then return end
  local f = B.wins[key]
  if not f then
    local list = B.Tools(key)
    f = W.New({ key = "debug_" .. key, title = "Debug: " .. g.label, w = 440, h = 50 + math.ceil(#list / 3) * 26 })
    for i, t in ipairs(list) do
      local b = W.Button(f.body, LAB(t), nil, 136, 22); b:SetScript("OnClick", function() t.fn(); b:SetLabel(LAB(t)) end)
      b:SetPoint("TOPLEFT", ((i - 1) % 3) * 140, -math.floor((i - 1) / 3) * 26)
      b:HookScript("OnEnter", function(s) if GameTooltip then GameTooltip:SetOwner(s, "ANCHOR_BOTTOM"); GameTooltip:SetText(LAB(t)); GameTooltip:AddLine(t.tip, 1, 1, 1, true); GameTooltip:Show() end end)
      b:HookScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    end
    B.wins[key] = f
  end
  f:Show(); f:Raise()
end
function B.Show() ns.Shell.Show("dev") end
ns.Mark("Core/Debug")

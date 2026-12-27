-- Report guide: one card that says which report you need, shows its options, and lists the steps to run it (reload, run, play, run ...).
-- Pick a report on the left. Steps tick by themselves: after a Reload step the card reopens at the next step. Every report also gets a header
-- (version, game, character, memory, errors, what is running) so nothing has to be looked up by hand. /am5 guide, or Dev tools > Report guide.
local ns = AzerothMentor5NS
local G = {}
ns.Guide = G
local W = ns.Window

local function root() AzerothMentor5DB = AzerothMentor5DB or {}; local r = AzerothMentor5DB; r.guide = r.guide or {}; return r.guide end
local function doneOf(key) local g = root(); g.done = g.done or {}; g.done[key] = g.done[key] or {}; return g.done[key] end

-- step kinds: reload | run (a Debug tool, by the start of its label) | do (you do it, press Done)
local GUIDES = {
  { key = "load", label = "Load cost check", why = "Run after every update: memory and load time at login, and what each file cost.", steps = {
    { k = "reload" },
    { k = "run", tool = "Dev report", btn = "Open", text = "Open the Dev report. Memory and load time are at the top and should not rise from the last release." },
    { k = "run", tool = "Login report", btn = "Run", text = "Run the Login report: time per file and when login and the world finished." },
    { k = "do", text = "Open the window you changed (main window, tools), then run the Dev report again. Memory should rise only by that folder." } } },
  { key = "login", label = "Login report", why = "Slow login or a hitch at login.", steps = {
    { k = "reload" },
    { k = "run", tool = "Login report", btn = "Run", text = "Run the Login report." } } },
  { key = "bug", label = "Bug report", why = "Something looks wrong. One text with version, errors, settings and test marks.", steps = {
    { k = "do", text = "Make the problem happen (open the window, click the button)." },
    { k = "run", tool = "Bug report", btn = "Run", text = "Run the Bug report. In the box, type what you did at the top, then copy it all." } } },
  { key = "probe", label = "Event probe", why = "Which game events fire, and when. Costs CPU, so it is stopped at the end.", steps = {
    { k = "run", tool = "Event probe", ensure = "probe", want = true, btn = "Start", text = "Start the event probe." },
    { k = "do", text = "Do the thing you want checked in game (about 30 seconds)." },
    { k = "run", tool = "Show probe", btn = "Show", text = "Show the timeline (copy box)." },
    { k = "run", tool = "Event probe", ensure = "probe", want = false, btn = "Stop", text = "Stop the probe." } } },
  { key = "hitch", label = "Hitch recorder", why = "A stutter or freeze. Writes down every frame of 100 ms or more, for 5 minutes.", steps = {
    { k = "run", tool = "Hitch recorder", ensure = "rec", want = true, btn = "Start", text = "Start the recorder." },
    { k = "do", text = "Play until the stutter happens." },
    { k = "run", tool = "Show hitches", btn = "Show", text = "Show the slow frames (copy box)." },
    { k = "run", tool = "Hitch recorder", ensure = "rec", want = false, btn = "Stop", text = "Stop the recorder." } } },
  { key = "trouble", label = "Troubleshoot (all on)", why = "A problem you cannot pin down. Log, event timing and the hitch recorder run from login.", steps = {
    { k = "run", tool = "Troubleshoot", ensure = "ts", want = true, btn = "Turn on", text = "Turn Troubleshoot on." },
    { k = "reload" },
    { k = "do", text = "Play until the problem happens." },
    { k = "run", tool = "Copy EVERYTHING", btn = "Run", text = "Run Copy EVERYTHING and copy the whole box." },
    { k = "run", tool = "Troubleshoot", ensure = "ts", want = false, btn = "Turn off", text = "Turn Troubleshoot off." } } },
  { key = "log", label = "Debug log", why = "What the addon did, step by step (last 400 lines, errors included).", steps = {
    { k = "run", tool = "Debug log", ensure = "log", want = true, btn = "Turn on", text = "Turn the debug log on." },
    { k = "do", text = "Make the problem happen." },
    { k = "run", tool = "Show log", btn = "Show", text = "Show the log (copy box)." },
    { k = "run", tool = "Debug log", ensure = "log", want = false, btn = "Turn off", text = "Turn the debug log off." } } },
  { key = "mem", label = "Memory leak check", why = "Does memory keep growing while you play?", steps = {
    { k = "run", tool = "Memory", btn = "Run", text = "Run Memory (this is the starting point)." },
    { k = "do", text = "Play 5 minutes: open and close the windows you use." },
    { k = "run", tool = "Memory", btn = "Run", text = "Run Memory again. After garbage collection it should be close to the first number." } } },
  { key = "cpu", label = "CPU use (Profiler)", why = "Which addons cost the most, and AM5's share.", steps = {
    { k = "do", text = "Type /console scriptProfile 1 in chat." },
    { k = "reload" },
    { k = "do", text = "Play about 2 minutes." },
    { k = "run", tool = "Profiler", btn = "Run", text = "Run the Profiler (copy box)." },
    { k = "do", text = "Type /console scriptProfile 0 and reload when finished (profiling costs frames)." } } },
  { key = "win", label = "Window problem", why = "A window overlaps, is off screen or will not move.", steps = {
    { k = "do", text = "Open the windows involved." },
    { k = "run", tool = "Windows", btn = "Run", text = "Run the Windows report: shown, size, layer, saved position of every window." },
    { k = "do", text = "Hover the frame in question, then run Under mouse." },
    { k = "run", tool = "Under mouse", btn = "Run", text = "Run Under mouse (it reads two seconds after the click)." } } },
  { key = "idle", label = "Idle OnUpdate", why = "Nothing should run while idle. AM5 should show 0.", steps = {
    { k = "run", tool = "Idle OnUpdate", btn = "Run", text = "Run Idle OnUpdate." } } },
  { key = "marks", label = "Test marks", why = "Send what you marked in the test windows.", steps = {
    { k = "do", text = "Mark rows Works / Broken / Do not need / Change it in the Test windows." },
    { k = "reload" },
    { k = "run", tool = "Test marks", btn = "Copy", text = "Copy the marks (or just tell me you reloaded; I read them from your saved data)." } } },
  { key = "all", label = "Copy EVERYTHING", why = "When you are not sure which report. One text with all of them.", steps = {
    { k = "run", tool = "Copy EVERYTHING", btn = "Run", text = "Run Copy EVERYTHING and copy the whole box." } } },
}
G.guides = GUIDES

local function find(key) for _, g in ipairs(GUIDES) do if g.key == key then return g end end return GUIDES[1] end
local function findTool(prefix)
  for _, t in ipairs(ns.Debug.list or {}) do local l = ns.Debug.Label(t); if l:sub(1, #prefix) == prefix then return t end end
end

-- do step i of guide key: reload (waits for the reload), run (a Debug tool), do (toggle the tick)
function G.Do(key, i)
  local g = find(key); local s = g.steps[i]; if not s then return end
  local d = doneOf(g.key)
  if s.k == "reload" then
    root().wait = { key = g.key, step = i }
    if _G.ReloadUI then ReloadUI() end
    return
  elseif s.k == "do" then
    d[i] = not d[i] or nil
  else
    local t = findTool(s.tool)
    if t then
      ns.Debug.context = g.label .. ", step " .. i
      if s.ensure then if ns.Debug.state()[s.ensure] ~= s.want then pcall(t.fn) end else pcall(t.fn) end
      d[i] = true
    end
  end
  if G.win and G.win:IsShown() then G.Draw() end
end

-- after a reload: tick the Reload step and bring the card back
function G.OnLogin()
  local g = root(); local w = g.wait; if not w then return end
  g.wait = nil
  doneOf(w.key)[w.step] = true; g.sel = w.key
  if _G.C_Timer then C_Timer.After(3, function() pcall(G.Show) end) else G.Show() end
end

local OPTS = { { "basic", "Header and memory" }, { "errs", "Errors and log tail" }, { "wins", "Windows list" }, { "running", "What is running" } }
local TONE = { .16, .38, .2 }

function G.Draw()
  local f = G.win; if not f then return end
  local g = find(root().sel)
  local devOn = ns.FeatureOn("debug")
  for i, x in ipairs(GUIDES) do f.list[i]:SetSelected(x.key == g.key) end
  f.title:SetText("|cffffd100" .. g.label .. "|r")
  f.why:SetText(g.why)
  local o = ns.Debug.Opts()
  for i, od in ipairs(OPTS) do f.opts[i]:SetLabel((o[od[1]] and "[x] " or "[ ] ") .. od[2]); f.opts[i]:SetColor(o[od[1]] and TONE or nil) end
  f.dev:SetShown(not devOn)
  f.devmsg:SetShown(not devOn)
  local d, cur = doneOf(g.key), nil
  for i, s in ipairs(g.steps) do if not d[i] and not cur then cur = i end end
  for i = 1, 5 do
    local r, s = f.rows[i], g.steps[i]
    if s then
      local tick = d[i] and "|cff80e680[x]|r" or (i == cur and "|cffffd100[>]|r" or "|cff9a9a9a[ ]|r")
      r.tick:SetText(tick .. " " .. i)
      r.txt:SetText(s.k == "reload" and "Reload the game. This card comes back by itself at the next step." or s.text)
      r.btn:SetLabel(s.k == "reload" and "Reload" or (s.k == "do" and (d[i] and "Undo" or "Done") or (s.btn or "Run")))
      r.btn:SetScript("OnClick", function() G.Do(g.key, i) end)
      for _, w in ipairs({ r.tick, r.txt, r.btn }) do w:Show() end
    else
      for _, w in ipairs({ r.tick, r.txt, r.btn }) do w:Hide() end
    end
  end
  local all = (cur == nil)
  f.result:SetText(all and "All steps done. The result is in the copy box (click it, Ctrl+A, Ctrl+C)." or "Next: step " .. tostring(cur) .. ".")
end

function G.Show()
  local f = G.win
  if not f then
    f = W.New({ key = "guide", title = "Report guide", w = 660, h = 450 })
    f.list, f.opts, f.rows = {}, {}, {}
    for i, g in ipairs(GUIDES) do
      local b = W.Button(f.body, g.label, function() root().sel = g.key; G.Draw() end, 148, 20)
      b:SetPoint("TOPLEFT", 0, -(i - 1) * 22); f.list[i] = b
    end
    f.title = W.text(f.body, "GameFontNormal", "text"); f.title:SetPoint("TOPLEFT", 164, 0)
    f.why = W.text(f.body, "GameFontHighlightSmall", "text"); f.why:SetPoint("TOPLEFT", 164, -20); f.why:SetWidth(470); f.why:SetJustifyH("LEFT"); f.why:SetJustifyV("TOP"); f.why:SetHeight(30)
    f.optHead = W.text(f.body, "GameFontHighlightSmall", "dim"); f.optHead:SetPoint("TOPLEFT", 164, -56); f.optHead:SetText("Added to every report:")
    for i, od in ipairs(OPTS) do
      local b = W.Button(f.body, "", function() local o = ns.Debug.Opts(); o[od[1]] = not o[od[1]]; G.Draw() end, 172, 20)
      b:SetPoint("TOPLEFT", 164 + ((i - 1) % 2) * 178, -74 - math.floor((i - 1) / 2) * 22); f.opts[i] = b
    end
    f.stepHead = W.text(f.body, "GameFontHighlightSmall", "dim"); f.stepHead:SetPoint("TOPLEFT", 164, -124); f.stepHead:SetText("Steps")
    for i = 1, 5 do
      local y = -142 - (i - 1) * 42
      local r = {}
      r.tick = W.text(f.body, "GameFontHighlightSmall", "text"); r.tick:SetPoint("TOPLEFT", 164, y)
      r.txt = W.text(f.body, "GameFontHighlightSmall", "text"); r.txt:SetPoint("TOPLEFT", 198, y); r.txt:SetWidth(330); r.txt:SetJustifyH("LEFT"); r.txt:SetJustifyV("TOP"); r.txt:SetHeight(36)
      r.btn = W.Button(f.body, "Run", nil, 84, 20); r.btn:SetPoint("TOPLEFT", 540, y)
      f.rows[i] = r
    end
    f.result = W.text(f.body, "GameFontHighlightSmall", "dim"); f.result:SetPoint("BOTTOMLEFT", 164, 28); f.result:SetWidth(470); f.result:SetJustifyH("LEFT")
    f.reset = W.Button(f.body, "Reset steps", function() local g = find(root().sel); root().done = root().done or {}; root().done[g.key] = {}; G.Draw() end, 96, 20); f.reset:SetPoint("BOTTOMLEFT", 164, 4)
    f.dev = W.Button(f.body, "Turn Debug mode on", function() ns.SetDebugMode(true); G.Draw() end, 130, 20); f.dev:SetPoint("BOTTOMLEFT", 260, 4)
    f.devmsg = W.text(f.body, "GameFontHighlightSmall", "dim"); f.devmsg:SetPoint("LEFT", f.dev, "RIGHT", 6, 0); f.devmsg:SetText("The reports need Debug mode.")
    G.win = f
  end
  f:Show(); f:Raise(); G.Draw()
end
ns.Mark("Core/Guide")

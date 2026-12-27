-- Test requests (ported from the 4.6 Requests): a second checklist. The update checklist lists WHAT CHANGED; this one lists WHAT THE DEVELOPER NEEDS YOU TO DO (play a while,
-- run a report, go AFK while the probe runs, send the saved files). Each request has plain steps, buttons that start the task, and a status that follows from the game where it can.
-- Opens from Debug tools > Test requests. The list ships inside the addon, so each update can add requests. Nothing runs while the window is closed; while it is open a 1-second
-- refresh runs only when a timed task (troubleshoot, probe) is on. Not ported: the on-screen icon beside the bug icon.
local ns = AzerothMentor5NS
local R = {}
ns.Requests = R
local W = ns.Window
local ICON = "Interface\\Icons\\"
local function db() AzerothMentor5DB = AzerothMentor5DB or {}; AzerothMentor5DB.m = AzerothMentor5DB.m or {}; local d = AzerothMentor5DB.m.requests or {}; AzerothMentor5DB.m.requests = d; d.st = d.st or {}; d.t = d.t or {}; return d end
local function dataCount(key) local d = rawget(_G, "AzerothMentor5Data") or rawget(_G, "AzerothMentorData"); local t = d and d[key]; local n = 0; if type(t) == "table" then for _ in pairs(t) do n = n + 1 end end return n end
local function clock(sec) sec = math.max(0, math.floor(sec)); return ("%d:%02d"):format(math.floor(sec / 60), sec % 60) end
local function started(id, on) db().t[id] = on and (_G.time and _G.time() or 0) or nil end
local function sw(i) ns.Load("tools"); local l = ns.Debug.Switches(); return l[i] end
local function isOn(i) local s = sw(i); return s and s[3]() or false end
-- "Running 4:10 of about 10:00" while the timed task is on
local function timer(id, mins, on)
  local t0 = db().t[id]
  if not (on and t0) then return nil end
  local el = (_G.time and _G.time() or 0) - t0
  return ("Running %s of about %d:00. %s"):format(clock(el), mins, el >= mins * 60 and "Long enough: you can stop and send the report." or "Keep going.")
end
local function setSwitch(i, on, id) return function() local s = sw(i); if s then s[4](on); started(id, on); R.Refresh() end end end
local function tool(label) return function() ns.Load("tools"); for _, t in ipairs(ns.Debug.Tools("perf")) do if ns.Debug.Label(t) == label then pcall(t.fn); return end end end end
-- id, title, mins, how, during, steps, actions { {label, fn, tip} }, live() -> text, doneBool
R.LIST = {
  { id = "perf", icon = ICON .. "INV_Misc_Gear_01", title = "Measure how heavy Mentor is", mins = 10, how = "Run Troubleshoot mode for 10 minutes (15 is better).",
    during = { "Fight at least 5 creatures and loot them", "Open your bags and visit a vendor", "Open the world map and walk into another zone", "Open a few Mentor pages (/am5)" },
    steps = { "1. Press Start troubleshoot.", "2. Play as described below until the timer says long enough.", "3. Press Profiler, then Copy EVERYTHING in Debug tools, and send it to me." },
    actions = { { "Start troubleshoot", setSwitch(4, true, "perf"), "Starts the debug log, event timing and hitch recorder. It stays on after /reload until you stop it." }, { "Profiler", tool("Profiler"), "Memory and CPU of the heaviest addons. Press it after the timer says long enough." }, { "Stop troubleshoot", setSwitch(4, false, "perf"), "Stops measuring. It costs a little CPU, so leave it off when you are not testing." } },
    live = function() return timer("perf", 10, isOn(4)) end },
  { id = "savedfiles", icon = ICON .. "INV_Misc_Note_01", title = "Send me your saved data", mins = 20, how = "Play for at least 20 minutes first (an hour is better), with Dev mode on so the collector writes.",
    during = { "Kill creatures of different kinds and loot them", "Open vendors and your class trainer", "Take and hand in a few quests", "Fly or ride to a new zone if you can" },
    steps = { "1. Play as described below.", "2. Press Reload now so the game writes the files.", "3. Send AzerothMentor5.lua (it holds AzerothMentor5Data) from WTF\\\\Account\\\\<your account>\\\\SavedVariables." },
    actions = { { "Reload now", function() if _G.ReloadUI then _G.ReloadUI() end end, "Reloads the screen so the game writes your saved files to disk." } },
    live = function() return ("Collected so far: %d creatures, %d vendors, %d quests."):format(dataCount("mobs"), dataCount("vendors"), dataCount("quests")) end },
  { id = "probe_afk", icon = ICON .. "Spell_Nature_Sleep", title = "Probe while you are AFK", mins = 5, how = "Run the event probe for 5 minutes while you are AFK.",
    during = { "Stand somewhere quiet (a city or an inn) and type /afk", "Do not touch the keyboard or mouse", "Close every Mentor window first" },
    steps = { "1. Press Start probe.", "2. Go AFK as described below for 5 minutes.", "3. Come back, press Stop probe, open Debug tools, press Show probe, and copy it." },
    actions = { { "Start probe", setSwitch(2, true, "probe_afk"), "Writes a timeline of casts, windows, buffs and game events. It stops by itself after 30 minutes." }, { "Stop probe", setSwitch(2, false, "probe_afk"), "Stops the probe. Then use Show probe in Debug tools." }, { "Open Debug", function() ns.Debug.Show() end, "Opens Debug tools: the switches and one copy button for each report." } },
    live = function() return timer("probe_afk", 5, isOn(2)) end },
  { id = "checklist", icon = ICON .. "INV_Misc_Note_06", title = "Go through the test marks", how = "About 10 minutes, whenever you like.",
    during = {},
    steps = { "Open the test windows and mark each line Works, Broken, Change or Remove, or write what looks wrong." },
    actions = { { "Open test marks", function() ns.TestWin.Show() end, "Opens the test windows: one line for each feature, so you can mark it works or broken." } } },
}
local function st(id) return db().st[id] end
function R.Status(r)
  local s = st(r.id); if s and s.st then return s.st end
  if r.live then local ok, _, done = pcall(r.live); if ok and done then return "done" end end
  return "open"
end
function R.Set(id, state) db().st[id] = state and { st = state, t = _G.time and _G.time() or 0 } or nil; R.Refresh() end
function R.List() local out = {}; for _, r in ipairs(R.LIST) do out[#out + 1] = { r = r, st = R.Status(r) } end return out end
function R.Report()
  local L = { "Mentor test requests" }
  for _, e in ipairs(R.List()) do L[#L + 1] = ("  [%s] %s"):format(e.st, e.r.title) end
  return table.concat(L, "\n")
end
-- ---------- window ----------
local win, rows = nil, {}
local COL = { open = { .55, .55, .6 }, done = { .4, .85, .45 }, skip = { .35, .35, .4 } }
local function rowFrame(i)
  local r = rows[i]; if r then return r end
  r = CreateFrame("Frame", nil, win.body); r:SetSize(430, 80)
  r.bg = r:CreateTexture(nil, "BACKGROUND"); r.bg:SetAllPoints(); r.bg:SetColorTexture(.1, .11, .14, .8)
  r.mark = r:CreateTexture(nil, "ARTWORK"); r.mark:SetWidth(3); r.mark:SetPoint("TOPLEFT"); r.mark:SetPoint("BOTTOMLEFT")
  r.ico = r:CreateTexture(nil, "ARTWORK"); r.ico:SetSize(26, 26); r.ico:SetPoint("TOPLEFT", 10, -8)
  r.head = r:CreateFontString(nil, "OVERLAY", "GameFontNormal"); r.head:SetPoint("TOPLEFT", 44, -8); r.head:SetWidth(376); r.head:SetJustifyH("LEFT")
  r.txt = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); r.txt:SetWidth(376); r.txt:SetJustifyH("LEFT"); r.txt:SetWordWrap(true)
  r.live = r:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall"); r.live:SetWidth(376); r.live:SetJustifyH("LEFT"); r.live:SetWordWrap(true)
  r.btn = {}
  for b = 1, 5 do r.btn[b] = W.Button(r, "", function() end, 100, 22) end
  rows[i] = r; return r
end
local function timed() for _, id in ipairs({ "perf", "probe_afk" }) do if db().t[id] then return true end end return false end
function R.Paint()
  if not win then return end
  local open, y = 0, 0
  local list = {}
  for _, e in ipairs(R.List()) do if e.st == "open" then open = open + 1; list[#list + 1] = e end end   -- finished and skipped requests leave the window
  win.sub:SetText(open == 0 and "Nothing to test right now. Finished requests leave this list; the test marks are the other list." or ("%d to do. These are things the developer needs from you; the test marks are the other list."):format(open))
  for i, e in ipairs(list) do
    local r, row = e.r, rowFrame(i)
    row:Show(); row:ClearAllPoints(); row:SetPoint("TOPLEFT", win.body, "TOPLEFT", 0, -34 - y)
    local c = COL[e.st] or COL.open; row.mark:SetColorTexture(c[1], c[2], c[3], 1)
    row.ico:SetTexture(r.icon); row.head:SetText(r.title)
    local lines = {}
    if r.how then lines[#lines + 1] = "|cffffd100" .. r.how .. "|r" end
    for _, x in ipairs(r.steps) do lines[#lines + 1] = x end
    if #r.during > 0 then lines[#lines + 1] = "While it runs:"; for _, x in ipairs(r.during) do lines[#lines + 1] = "  - " .. x end end
    row.txt:SetText(table.concat(lines, "\n")); row.txt:ClearAllPoints(); row.txt:SetPoint("TOPLEFT", row.head, "BOTTOMLEFT", 0, -4)
    local extra; if r.live then local ok, t = pcall(r.live); if ok then extra = t end end
    row.live:ClearAllPoints(); row.live:SetPoint("TOPLEFT", row.txt, "BOTTOMLEFT", 0, -4); row.live:SetText(extra or ""); row.live:SetShown(extra ~= nil)
    local by = 8 + (tonumber(row.head:GetStringHeight()) or 14) + 4 + (tonumber(row.txt:GetStringHeight()) or 40) + 4 + (extra and ((tonumber(row.live:GetStringHeight()) or 12) + 4) or 0) + 4
    local slot = 1
    local function place(label, fn, tip, x, right)
      local bt = row.btn[slot]; slot = slot + 1
      bt:SetSize(right and 70 or 112, 22); bt:SetLabel(label); bt:SetScript("OnClick", fn); bt.tipText = tip
      bt:SetScript("OnEnter", function(s) if s.tipText and _G.GameTooltip then _G.GameTooltip:SetOwner(s, "ANCHOR_TOP"); _G.GameTooltip:SetText(label); _G.GameTooltip:AddLine(s.tipText, 1, 1, 1, true); _G.GameTooltip:Show() end end)
      bt:SetScript("OnLeave", function() if _G.GameTooltip then _G.GameTooltip:Hide() end end)
      bt:ClearAllPoints()
      if right then bt:SetPoint("TOPRIGHT", row, "TOPRIGHT", -8 - x, -(by + 26)) else bt:SetPoint("TOPLEFT", row, "TOPLEFT", 44 + x, -by) end
      bt:Show()
    end
    for k, a in ipairs(r.actions) do place(a[1], a[2], a[3], (k - 1) * 116, false) end
    place("Done", function() R.Set(r.id, "done") end, "Mark this request finished. Some requests tick themselves when the game shows it is done.", 0, true)
    place("Skip", function() R.Set(r.id, "skip") end, "Not now. It leaves the list as skipped.", 76, true)
    for k = slot, 5 do row.btn[k]:Hide() end
    local h = by + 26 + 22 + 8; row:SetHeight(h); y = y + h + 8
  end
  for i = #list + 1, #rows do rows[i]:Hide() end
  win.fullH = math.max(140, 80 + y); win:Apply()
  if timed() then ns.Sched.Every("requests", 1, function() if win:IsShown() then R.Paint() else ns.Sched.Stop("requests") end end) else ns.Sched.Stop("requests") end
end
function R.Refresh() if win and win:IsShown() then R.Paint() end end
function R.Open()
  if not win then
    win = W.New({ key = "requests", title = "Test requests", w = 470, h = 300 })
    win.sub = win.body:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); win.sub:SetPoint("TOPLEFT", 0, 0); win.sub:SetWidth(440); win.sub:SetJustifyH("LEFT"); win.sub:SetWordWrap(true)
    win.copy = W.Button(win.body, "Copy list", function() ns.TestWin.Copy(R.Report()) end, 80, 20); win.copy:SetPoint("TOPRIGHT", 0, 0)
    win:HookScript("OnHide", function() ns.Sched.Stop("requests") end)
  end
  win:Show(); win:Raise(); R.Paint()
end

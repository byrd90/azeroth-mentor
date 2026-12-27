-- Window shots (5.0.688, Dev mode): Mentor opens its own windows one after another, takes a normal game screenshot of each and closes it again, so Claude can compare the real thing with the test
-- pictures. You press one button; it only opens and closes Mentor's windows. It does not move, target, cast or touch anything in the world, and it stops when a fight starts or you press Esc.
-- The list of what each screenshot shows is kept in AzerothMentor5DB.m.shots (written to disk at the next reload or logout).
local ns = AzerothMentor5NS
local Q = {}
ns.Shots = Q
local S, A, W = ns.Settings, ns.Api, ns.Window
local bar, job
local function wkey(w) return tostring(w.am5key or w.key or w.cfgKey or "") end
local function hideNew() for _, w in ipairs(W.all or {}) do if w.IsShown and w:IsShown() == true and not (job and job.keep[w]) and not wkey(w):find("^card_") and wkey(w) ~= "dock" then pcall(w.Hide, w) end end end
local function hide(f) if type(f) == "table" and f.Hide then pcall(f.Hide, f) end end
local function set(key) return function() ns.Shell.OpenModule(key) end, function() if ns.Preview and ns.Preview.win then hide(ns.Preview.win) end end end
local function jr(tab, slug) return function() ns.Load("extras"); ns.Modules.Load("journal"); ns.Journal.Open(slug); if ns.Journal.win then ns.Journal.sel.dungeon = slug; ns.Journal.sel.boss, ns.Journal.sel.quest = nil, nil; ns.Journal.win.tab = tab; ns.Journal.Paint() end end, function() hide(ns.Journal and ns.Journal.win) end end
local function prev(key) return function() ns.Modules.Load(key); ns.Modules.Get(key).preview() end, function() hide(ns.Preview and ns.Preview.win) end end
local function steps()
  local L = {}
  local function add(label, open, close, wait) L[#L + 1] = { label = label, open = open, close = close, wait = wait or 1.6 } end
  local function page(k, l) add(l, function() ns.Shell.Show(k) end, function() hide(ns.Shell.win) end) end
  page("home", "Menu: Home"); page("combat", "Menu: Combat"); page("gear", "Menu: Gear"); page("profs", "Menu: Professions"); page("tools", "Menu: Tools"); page("settings", "Menu: Settings")
  add("Settings rows: DoTs", (set("dothint"))); L[#L].close = hideNew
  add("Settings rows: Item tips", (set("itemtip"))); L[#L].close = hideNew
  local o, c = jr("dungeons"); add("Journal: tiles", o, c, 2.5); o, c = jr("bosses", "the-deadmines"); add("Journal: Deadmines bosses", o, c, 2.5); o, c = jr("quests", "the-deadmines"); add("Journal: Deadmines quests", o, c); o, c = jr("map", "the-deadmines"); add("Journal: Deadmines map", o, c, 2)
  o, c = jr("bosses", "hall-of-thanes"); add("Journal: a new dungeon", o, c, 2.5); o, c = jr("pickup"); add("Journal: Pickup", o, c)
  add("Gear window", function() ns.GearFind.Open("now") end, function() hide(ns.GearWin and ns.GearWin.win) end, 5)
  add("Food menu", function() local b = ns.FoodItems and ns.FoodItems.Button(); if b then ns.UseMenu.Open(ns.FoodItems, b) end end, function() hide(_G.AM5UseMenu) end, .4)
  add("Item tooltip: your chest", function() GameTooltip:SetOwner(_G.UIParent, "ANCHOR_NONE"); GameTooltip:ClearAllPoints(); GameTooltip:SetPoint("CENTER"); GameTooltip:SetInventoryItem("player", 5); GameTooltip:Show() end, function() GameTooltip:Hide() end)
  add("Item tooltip: your weapon", function() GameTooltip:SetOwner(_G.UIParent, "ANCHOR_NONE"); GameTooltip:ClearAllPoints(); GameTooltip:SetPoint("CENTER"); GameTooltip:SetInventoryItem("player", 16); GameTooltip:Show() end, function() GameTooltip:Hide() end)
  o, c = prev("sparkle"); add("Beacon preview", o, c); add("Frames: Unlock", function() ns.Frames.Unlock() end, function() ns.Frames.Lock() end)
  return L
end
function Q.Stop(why)
  if not job then return end
  local j = job; job = nil; if j.cur and j.cur.close then pcall(j.cur.close) end
  ns.Ev.Off("PLAYER_REGEN_DISABLED", "shots"); if bar then bar:Hide() end; for _, w in ipairs(j.was) do pcall(w.Show, w) end
  if ns.Say then ns.Say(("Window shots: %d taken%s. They are in the game's Screenshots folder. Tell Claude \"shots done\"."):format(j.n, why and (", stopped: " .. why) or "")) end
end
local function nextStep()
  local j = job; if not j then return end
  if j.cur and j.cur.close then pcall(j.cur.close) end
  j.i = j.i + 1; local s = j.list[j.i]; j.cur = s; if not s then Q.Stop(); return end
  bar.t:SetText(("Mentor %s   %d of %d   %s"):format(tostring(ns.version), j.i, #j.list, s.label)); bar:Show()
  local ok, err = pcall(s.open); local e = { s.label, ok = ok, err = not ok and tostring(err):sub(1, 200) or nil }; j.log[#j.log + 1] = e
  if not ok then bar.t:SetText(bar.t:GetText() .. "   DID NOT OPEN") end
  ns.Sched.After(s.wait, function()
    if job ~= j then return end
    if A.InCombat() then Q.Stop("a fight started") return end
    e.at = _G.date and date("%m%d%y_%H%M%S") or nil; pcall(_G.Screenshot); j.n = j.n + 1
    ns.Sched.After(.7, function() if job == j then nextStep() end end)
  end)
end
function Q.Start()
  if job then Q.Stop("by you") return end
  if A.InCombat() then if ns.Say then ns.Say("Not in combat.") end return end
  for _, k in ipairs({ "helpers", "items", "extras" }) do pcall(ns.Load, k) end; for _, k in ipairs({ "itemtip", "gearfind", "journal", "sparkle", "frames", "food", "dothint" }) do pcall(ns.Modules.Load, k) end
  if not bar then
    bar = CreateFrame("Frame", "AM5ShotsBar", _G.UIParent); bar:SetFrameStrata("TOOLTIP"); bar:SetSize(560, 24); bar:SetPoint("TOP", 0, -4); bar.bg = bar:CreateTexture(nil, "BACKGROUND"); bar.bg:SetAllPoints(); bar.bg:SetColorTexture(0, 0, 0, .85)
    bar.t = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlight"); bar.t:SetPoint("CENTER"); if _G.UISpecialFrames then table.insert(_G.UISpecialFrames, "AM5ShotsBar") end
    bar:SetScript("OnHide", function() if job then Q.Stop("by you") end end)
  end
  local was = {}; for _, w in ipairs(W.all or {}) do if w.IsShown and w:IsShown() == true and not wkey(w):find("^card_") and wkey(w) ~= "dock" then was[#was + 1] = w; hide(w) end end      -- your open windows come back at the end
  AzerothMentor5DB.m = AzerothMentor5DB.m or {}; local log = { v = ns.version, at = _G.date and date("%Y-%m-%d %H:%M") or nil }; AzerothMentor5DB.m.shots = log
  job = { list = steps(), i = 0, n = 0, log = log, was = was, keep = {} }; ns.Ev.On("PLAYER_REGEN_DISABLED", "shots", function() Q.Stop("a fight started") end)
  nextStep()
end
ns.Mark("Tools/Shots")

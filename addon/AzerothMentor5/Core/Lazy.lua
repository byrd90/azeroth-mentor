-- Core/Lazy: load on first use. The heavy parts live in two LoadOnDemand companion folders, so they cost nothing until opened:
--   AzerothMentor5_UI    the main window (Shell) and the Look window
--   AzerothMentor5_Tools What's new, Dev report, Debug tools, Defaults, Move/Layout, test windows, report guide, 4.6 settings migration
--   AzerothMentor5_Items  the items and gear modules (bag review, sell coin, upgrade lines); loaded by Modules.Load the first time they are needed
--   AzerothMentor5_Bags   compact bags (one tile per kind of item, secure bag slots); loaded the first time the window opens or at login when the bag key opens it
-- Each name below is a stub table: the first time anything reads from it, the folder loads and the real table takes its place.
-- WoW gives every folder its own private table, so the companions read the core's table from the global AzerothMentor5NS.
local _, ns = ...
ns.Loaded = ns.Loaded or {}
ns.login = ns.login or {}            -- login timeline (ms since the first file), read by the Debug login report

local GROUP = { ui = "AzerothMentor5_UI", tools = "AzerothMentor5_Tools", items = "AzerothMentor5_Items", vendor = "AzerothMentor5_Vendor", vendordata = "AzerothMentor5_VendorData", dj = "AzerothMentor5_DungeonData", zd = "AzerothMentor5_ZoneData", pd = "AzerothMentor5_PlacesData", seed = "AzerothMentor5_SeedData", profs = "AzerothMentor5_Professions", class = "AzerothMentor5_Class", cdata = "AzerothMentor5_ClassData", extras = "AzerothMentor5_Extras", more = "AzerothMentor5_More", win = "AzerothMentor5_Windows", combat = "AzerothMentor5_Combat", keys = "AzerothMentor5_Keys", world = "AzerothMentor5_World", helpers = "AzerothMentor5_Helpers", np = "AzerothMentor5_NextPress", lab = "AzerothMentor5_Lab", errors = "AzerothMentor5_Errors", stack = "AzerothMentor5_Stack", bags = "AzerothMentor5_Bags" }
local OWNER = { Seed = "seed", PartyArrow = "world", Reports = "tools", Collector = "tools", Share = "tools", Gfx = "tools", Launcher = "more", ErrorLog = "errors", Sender = "errors", Problems = "errors", RollWin = "items", LootWin = "vendor", Boosts = "extras", DropUp = "more", RollTrack = "extras", Stats = "extras", Ledger = "extras", Gems = "extras", Showcase = "extras", Gloss = "extras", Guides = "extras", Lessons = "extras", SmallHelp = "extras", Custom = "more", Profiles = "more", Inv = "extras", Legacy = "tools", Tames = "class", AutoAsk = "extras", Setup = "tools", Tour = "tools", BestFor = "extras", Improve = "extras", Coach = "extras", MobWhy = "extras", Worth = "extras", Journal = "extras", Disenchant = "extras", Crafts = "extras", DeSeed = "extras", LineWin = "extras", Prices = "extras", Auction = "extras", Track = "extras", View = "ui", Alts = "items", Collect = "items", Verdict = "items", NextPress = "np", Lab = "lab", Rolls = "items", QuestPick = "items", StackBuy = "vendor", BuyPlan = "vendor", Vendors = "vendor", Professions = "profs", ProfPlan = "profs", QuestBuy = "vendor", LootCard = "vendor", QuestGlow = "world", Places = "world", EnemyAlert = "helpers", Mail = "helpers", Trainer = "helpers", Demon = "helpers", TrainerWin = "helpers", Supply = "helpers", FishLog = "helpers", FishButton = "helpers", MailSend = "helpers", MailItems = "helpers", MailSaved = "helpers", MailInbox = "win", AddonMgr = "win", Chat = "win", Upgrades = "helpers", GroupWins = "helpers", Qol = "helpers", Party = "helpers", FishPanel = "helpers", FishGuide = "helpers", FishExtras = "helpers", Combat = "combat", CombatText = "combat", Keys = "keys", KeyRoles = "keys", NpcIcons = "world", Talents = "class", ClassGuide = "class", ClassData = "cdata", ClassGuideData = "cdata", TameData = "cdata", Checks = "helpers", PvPZone = "world", NameMarks = "world", DropMarks = "world", PlateStyle = "world", PetWatch = "helpers", TipCursor = "helpers", ManaAlert = "helpers", ManaDrink = "helpers", DotHint = "helpers", CastWatch = "helpers", SleepBag = "helpers", PartyBuffs = "helpers", SmartAlerts = "helpers", GatherTurn = "helpers", ManaCoach = "helpers", Reagents = "helpers", EatBar = "helpers", MailMove = "helpers", Toasts = "helpers", History = "helpers", GameMenu = "helpers", MacroRanks = "helpers", DungeonBar = "helpers", Roadmap = "tools", Shell = "ui", Look = "ui", Dev = "tools", Debug = "tools", Defaults = "tools", LookDef = "tools", Layout = "tools", TestWin = "tools", TestData = "tools", Guide = "tools", Preview = "ui", SettingsUI = "ui", Migrate = "tools", Items = "items", GearFind = "items", Gear = "items", Bags = "bags" }
local failed = {}

-- ---------- a newer version was installed while you play (5.0.725) ----------
-- An add-on cannot look at files or websites. But a folder that loads on demand is read from the disk the moment it loads, and the first file of each one says which version
-- it belongs to (ns.disk). If that is newer than the running core, the files were updated since the last reload: one card asks for a reload.
-- To notice it without waiting for you to open something, every 45 minutes out of combat one small folder that is not loaded yet is loaded. After the last one it stops.
local Dk, PEEK = {}, { "stack", "errors", "more", "keys", "win", "pd", "dj", "seed" }      -- the last three are small data tables
ns.Disk = Dk
local function vn(v) local x, y, z = tostring(v or ""):match("^(%d+)%.(%d+)%.(%d+)$"); return x and x * 1e6 + y * 1e3 + z or 0 end
function Dk.New() if vn(ns.disk) > vn(Dk.v) then Dk.v = ns.disk end return vn(Dk.v) > vn(ns.version) and Dk.v or nil end      -- the newest seen; a folder that did not change may carry an older number
function Dk.Card(v)
  ns.Dock.Show("newmentor", { title = "Update", icon = "Interface\\Icons\\INV_Misc_Note_01", w = 280, nobadge = true,
    rows = { { type = "line", text = ("%s is installed. Reload to use it."):format(v) } }, lineTypes = { { key = "line", label = "Lines" } },
    tip = "The files on your PC are newer than the version that is running (" .. tostring(ns.version) .. "). Until you reload, parts of both can be mixed. Right-click to snooze. Off: Party > Updates.",
    buttons = { { "Reload", function() if not ns.Api.InCombat() and _G.ReloadUI then _G.ReloadUI() end end } } })
end
function Dk.Seen()
  local v = Dk.New(); if not v or Dk.told == v or ns.Settings.Get("party", "updates") == false then return end
  if Dk.wait then return end
  Dk.wait = true
  local function show()
    if ns.Api.InCombat() then ns.Sched.After(20, show); return end
    Dk.wait = nil; v = Dk.New(); if v then Dk.told = v; Dk.Card(v) end
  end
  ns.Sched.After(2, show)
end
-- true when the files on the disk are newer. Loads one small folder to find out.
function Dk.Look()
  if Dk.New() then Dk.Seen(); return true end
  for _, g in ipairs(PEEK) do if not ns.Loaded[g] then ns.Load(g); return Dk.New() ~= nil end end
  Dk.done = true; return false
end
local function peek()
  if Dk.done or Dk.New() or ns.Settings.Get("party", "updates") == false then return end
  if ns.Api.InCombat() then ns.Sched.After(60, peek); return end
  Dk.Look(); if not Dk.done then ns.Sched.After(2700, peek) end
end

function ns.Load(g)
  if ns.Loaded[g] then return true end
  ns.Loaded[g] = true                 -- set first: the files call back into ns while they load
  local fn = (_G.C_AddOns and _G.C_AddOns.LoadAddOn) or _G.LoadAddOn
  local ok, loaded, why = false, nil, "no LoadAddOn"
  ns.MarkBase()
  if fn then ok, loaded, why = pcall(fn, GROUP[g]) end
  if ok and loaded then if ns.disk ~= ns.version then ns.Disk.Seen() end return true end
  ns.Loaded[g] = nil
  if not failed[g] then
    failed[g] = true
    ns.Err("load " .. tostring(GROUP[g]), tostring(ok and why or loaded))
    if _G.DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("|cffff9ad0Azeroth Mentor 5|r could not load " .. tostring(GROUP[g]) .. " (" .. tostring(ok and why or loaded) .. "). Is the folder in AddOns?") end
  end
  return false
end

local function noop() end
for name, g in pairs(OWNER) do
  local stub
  stub = setmetatable({}, { __index = function(_, k)
    if ns.Load(g) then
      local real = rawget(ns, name)
      if real and real ~= stub then return real[k] end
    end
    return noop
  end })
  ns[name] = stub
end

-- What's new text is a plain function used by the Dev window; the real one arrives with the Tools folder
local function notesStub(...)
  if ns.Load("tools") and ns.NotesText ~= notesStub then return ns.NotesText(...) end
  return ""
end
ns.NotesText = notesStub

-- login: stamp the timeline, restore the grid snap, and load the Tools folder only when something at login needs it
local function ms() return ((_G.debugprofilestop and debugprofilestop()) or 0) - (ns.t0 or 0) end
ns.Ev.On("PLAYER_ENTERING_WORLD", "lazyworld", function() ns.login.world = ns.login.world or ms(); ns.Log("entered world") end)
ns.Ev.On("PLAYER_LOGIN", "lazy", function()
  ns.login.login = ms(); ns.Sched.After(2700, peek)
  AzerothMentor5DB = AzerothMentor5DB or {}
  local r = AzerothMentor5DB
  local sn = r.ui and r.ui.snap; if type(sn) == "number" then ns.Window.snap = sn end
  -- defaults: only load the code that applies them when there is something to apply (new install with shipped defaults, a flagged reset, a reset card to show)
  local S, F = ns.ShippedDefaults or {}, ns.ShippedForce or {}
  local need = false
  if r.installed == nil then need = (next(S) ~= nil or next(F) ~= nil)
  else for k, rev in pairs(F) do if (r.forceApplied or {})[k] ~= rev then need = true end end end
  if type(r.resetLog) == "table" and #r.resetLog > 0 and not r.resetLater then need = true end
  if need then if ns.Load("tools") then pcall(ns.Defaults.OnLogin) end else r.installed = tostring(ns.version) end
  -- the Report guide was waiting for a reload: tick that step and bring the card back
  if type(r.guide) == "table" and r.guide.wait then if ns.Load("tools") then pcall(ns.Guide.OnLogin) end end
  -- 4.6 settings (MentorNextDB) are read once, after the first login of 5.0
  if ns.Settings.NeedsMigration() then if ns.Load("tools") then pcall(ns.Migrate.Run) end end
  -- debug switches that were left on
  if r.troubleshoot or r.debugOn then if ns.Load("tools") then pcall(ns.Debug.OnLogin) end end
end)

-- key bindings (Key Bindings > AddOns > Azeroth Mentor 5): the group loads on the first press
BINDING_HEADER_AM5 = "Azeroth Mentor 5"
BINDING_NAME_AM5_NP_AOE = "NextPress: toggle AoE mode"
BINDING_NAME_AM5_NP_CDS = "NextPress: toggle major cooldowns"
BINDING_NAME_AM5_NP_EDIT = "NextPress: rotation editor"
BINDING_NAME_AM5_RING = "Open the Mentor ring (windows at the mouse)"
BINDING_NAME_AM5_BAGS = "Compact bags: open or close"
BINDING_NAME_AM5_LOCK = "Lock the bag item under the mouse"
function AM5_Lock() if ns.Modules.IsOn("items") and ns.Load("items") then ns.Items.LockUnderMouse() end end
function AM5_Ring() if ns.Modules.IsOn("launcher") then ns.Launcher.Toggle() end end
function AM5_Bags() if ns.Modules.IsOn("bags") and (ns.Loaded.bags or ns.Modules.Load("bags")) then ns.Bags.Toggle() end end   -- once loaded it also opens in combat (the window itself is not secure)
function AM5_NP(what)
  if not ns.Modules.IsOn("nextpress") or not ns.Load("np") then return end
  if what == "edit" then ns.NextPress.Editor() else
    local t = ns.NextPress.Toggle(what); if t and UIErrorsFrame then UIErrorsFrame:AddMessage(t, 1, 1, 1) end
  end
end
ns.Mark("Core/Lazy")

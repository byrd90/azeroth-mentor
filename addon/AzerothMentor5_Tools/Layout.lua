-- Core/Layout: (1) Move windows: a grid over the screen, drag any window, it snaps to the grid, turn windows on or off. /am5 layout
-- (2) Default spot card: drag the card where new windows should appear, press Save. Windows you have not moved yourself open there. /am5 spot
local ns = AzerothMentor5NS   -- shared with the core add-on (a companion gets its own private table otherwise)
local L = {}
ns.Layout = L
local W = ns.Window
local function ui() return AzerothMentor5DB.ui end
local GRIDS = { 0, 10, 20, 40 }          -- 0 = snap off

-- ---------- Move windows ----------
local function drawGrid()
  local g = L.grid; if not g then return end
  local step = W.snap or 40
  local sw, sh = UIParent:GetWidth(), UIParent:GetHeight()
  if type(sw) ~= "number" or type(sh) ~= "number" then return end
  g.lines = g.lines or {}
  local n = 0
  local function line(vertical, pos)
    n = n + 1
    local t = g.lines[n]; if not t then t = g:CreateTexture(nil, "BACKGROUND"); g.lines[n] = t end
    t:ClearAllPoints(); t:SetColorTexture(1, 1, 1, .08)
    if vertical then t:SetPoint("TOPLEFT", g, "TOPLEFT", pos, 0); t:SetSize(1, sh) else t:SetPoint("TOPLEFT", g, "TOPLEFT", 0, -pos); t:SetSize(sw, 1) end
    t:Show()
  end
  local major = step * (step < 40 and 4 or 1)
  for x = 0, sw, major do if n < 400 then line(true, x) end end
  for y = 0, sh, major do if n < 400 then line(false, y) end end
  for i = n + 1, #g.lines do g.lines[i]:Hide() end
end

-- Every Mentor window is listed, even one that has not been opened yet this session (its opener builds it); each has an on / off button.
local KNOWN = {
  { "shell", "Main window", function() ns.Shell.Show() end }, { "party", "Party", function() ns.Party.Open() end },
  { "addons", "Addon manager", function() ns.AddonMgr.Open() end }, { "chat", "Chat", function() ns.Chat.Open() end }, { "mailbox", "Mentor Mail", function() ns.MailInbox.Open() end },
  { "fishpanel", "Fishing", function() ns.FishPanel.Preview() end }, { "fishguide", "Fishing guide", function() ns.FishGuide.Open() end },
  { "keys", "Keys", function() ns.Keys.Open() end }, { "places", "Places", function() ns.Places.Window(true) end },
  { "lab", "Rotation Lab", function() ns.Lab.Open() end }, { "combat", "Combat", function() ns.Combat.Open() end },
  { "talents", "Talents", function() ns.Talents.Open() end }, { "classguide", "My class", function() ns.ClassGuide.Open() end },
  { "professions", "Professions", function() ns.Professions.Open() end }, { "dungeonbar", "Dungeon", function() ns.DungeonBar.Test(true) end },
  { "notes", "What's new", function() ns.Dev.Notes() end }, { "roadmap", "Coming soon", function() ns.Roadmap.Show() end },
  { "look", "Look", function() ns.Look.Show() end }, { "dev", "Dev tools", function() ns.Dev.Show() end },
  { "history", "History", function() ns.History.Open() end }, { "tests", "Test windows", function() ns.TestWin.Show() end },
  { "defaults", "Defaults", function() ns.Defaults.Show() end }, { "guide", "Report guide", function() ns.Guide.Show() end },
  { "keyboard", "Key picture", function() ns.Keys.Board.Open() end }, { "readybar", "Before you go", function() ns.Checks.Bar(true) end },
  { "mailpanel", "Mail panel", function() ns.Mail.Panel(true) end }, { "fishkey", "Fishing key", function() ns.FishGuide.KeyWindow() end },
  { "legacy", "Camping and Legacy", function() ns.Legacy.Open() end, "legacy" }, { "custom", "My reminders", function() ns.Custom.Open() end, "custom" },
  { "profiles", "Profiles", function() ns.Profiles.Open() end, "profiles" }, { "account", "Account items", function() ns.Inv.Open() end, "account" },
  { "stats", "Statistics", function() ns.Stats.Open() end, "stats" }, { "journal", "Dungeon journal", function() ns.Journal.Open() end, "journal" },
  { "coach", "Coach", function() ns.Coach.Open() end, "coach" }, { "improve", "Improve", function() ns.Improve.Open() end, "improve" },
  { "bestfor", "Supplies", function() ns.BestFor.Open() end, "bestfor" }, { "track", "Track materials", function() ns.Track.Open() end, "track" },
  { "rolltrack", "Roll tracker", function() ns.RollTrack.Open() end, "rolltrack" }, { "dropup", "Drops that would upgrade", function() ns.DropUp.Open() end, "dropup" },
  { "autoask", "Things Mentor does by itself", function() ns.AutoAsk.Open() end, "autoask" }, { "setup", "Setup", function() ns.Setup.Open() end },
  { "tames", "Beast notebook", function() ns.Tames.Open() end, "tames" },
  { "partyarrows", "Party arrows", function() ns.PartyArrow.Show() end, "places" }, { "trainerwin", "Trainer notebook", function() ns.TrainerWin.Open() end, "trainer" },
  { "gfx", "Graphics monitor", function() ns.Gfx.Open() end },
  { "debug", "Debug tools", function() if ns.FeatureOn("debug") then ns.Debug.Show() end end }, { "copy", "Copy window", function() ns.TestWin.Copy("") end },
}
local function byKey(k) for _, f in ipairs(W.all) do if f.key == k then return f end end end
-- the windows are in groups; one button per group opens or closes the whole group. Nothing opens by itself when Move starts.
local GROUPS = { { "core", "Core" }, { "combat", "Combat" }, { "gear", "Gear and items" }, { "profs", "Professions" }, { "helpers", "Helpers" }, { "cards", "Cards" }, { "dev", "Dev tools" } }
local GROUPOF = {
  shell = "core", party = "core", addons = "core", mailbox = "core", mailpanel = "core", look = "core", notes = "core", roadmap = "core", setup = "core", history = "core",
  lab = "combat", combat = "combat", talents = "combat", classguide = "combat", coach = "combat", improve = "combat", readybar = "combat", tames = "combat",
  account = "gear", bestfor = "gear", dropup = "gear", track = "gear", rolltrack = "gear", profiles = "gear", stats = "gear",
  professions = "profs", fishpanel = "profs", fishguide = "profs", fishkey = "profs", journal = "profs",
  dev = "dev", tests = "dev", defaults = "dev", guide = "dev", debug = "dev", gfx = "dev", copy = "dev",
}
local function members(g)
  local out = {}
  if g == "cards" then
    if ns.Dock and ns.Dock.Cards then for _, ck in ipairs(ns.Dock.Cards()) do local t = ns.Dock.Info(ck); if not (ns.Dock.IsOff and ns.Dock.IsOff(ck)) then out[#out + 1] = { key = "card_" .. ck, ck = ck, title = t or ck } end end end
    return out
  end
  for _, k in ipairs(KNOWN) do
    if (GROUPOF[k[1]] or "helpers") == g and (not k[4] or ns.Modules.IsOn(k[4])) then out[#out + 1] = { key = k[1], title = k[2], open = k[3] } end
  end
  return out
end
local function shownM(m)
  if m.ck then local _, _, cw = ns.Dock.Info(m.ck); return cw ~= nil and cw:IsShown() end
  local f = byKey(m.key); return f ~= nil and f:IsShown()
end
local function openM(m)
  if m.ck then pcall(ns.Dock.Reopen, m.ck); return end
  local g = byKey(m.key)
  if m.key == "dungeonbar" then pcall(m.open); g = byKey(m.key)
  elseif g then g:Show(); g:Raise()
  elseif m.open then pcall(m.open); g = byKey(m.key) end
  if g then g:Raise(); if not (ui()[m.key] and ui()[m.key].point) and not (L.was and L.was[m.key]) then pcall(W.PlaceFree, g) end end
end
local function hideM(m)
  if m.ck then local _, _, cw = ns.Dock.Info(m.ck); if cw then cw:Hide() end return end
  if m.key == "dungeonbar" and ns.DungeonBar and ns.DungeonBar.EndTest then pcall(ns.DungeonBar.EndTest) end
  local g = byKey(m.key); if g then g:Hide() end
end

function L.Move(on)
  if on == nil then on = not (L.bar and L.bar:IsShown()) end
  if not L.bar then
    local g = CreateFrame("Frame", "AM5Grid", UIParent); g:SetAllPoints(UIParent); g:SetFrameStrata("BACKGROUND"); L.grid = g
    local b = W.New({ key = "layout", title = "Move windows", w = 420, h = 120 })
    b.help = W.text(b.body, "GameFontHighlightSmall", "dim"); b.help:SetPoint("TOPLEFT", 0, 0); b.help:SetWidth(400); b.help:SetJustifyH("LEFT")
    b.help:SetText("Drag any open window by its title; it snaps to the grid. A button below opens or closes a whole group so you can place what is not open. Done puts back what you had open.")
    b.snap = W.Button(b.body, "", function()
      local cur = W.snap or 0; local nxt = GRIDS[1]
      for i, v in ipairs(GRIDS) do if v == cur then nxt = GRIDS[i + 1] or GRIDS[1] end end
      W.snap = nxt > 0 and nxt or nil; ui().snap = W.snap; L.Refresh()
    end, 110, 20); b.snap:SetPoint("BOTTOMLEFT", 0, 0)
    b.done = W.Button(b.body, "Done", function() L.Move(false) end, 70, 20); b.done:SetPoint("LEFT", b.snap, "RIGHT", 6, 0)
    b.spot = W.Button(b.body, "Default spot", function() L.Spot(true) end, 100, 20); b.spot:SetPoint("LEFT", b.done, "RIGHT", 6, 0)
    b.arr = W.Button(b.body, "Arrange all", function() L.Arrange() end, 90, 20); b.arr:SetPoint("LEFT", b.spot, "RIGHT", 6, 0)
    b.btns = {}
    b:SetScript("OnHide", function() g:Hide(); if L.was then L.Move(false) end end)   -- the x does what Done does
    L.bar = b
  end
  local b = L.bar
  -- while moving, every Mentor window sits above every other addon's windows (nothing gets lost behind another addon)
  W.forceTop = on and "FULLSCREEN_DIALOG" or nil
  for _, f in ipairs(W.all) do f:SetFrameStrata(on and (f == b and "TOOLTIP" or "FULLSCREEN_DIALOG") or "HIGH") end
  if on then
    if not L.was then   -- remember what was open (windows) and each card's saved state (closed with the x, snoozed): Done puts exactly that back
      L.was, L.cardWas = {}, {}
      for _, f in ipairs(W.all) do L.was[f.key] = f:IsShown() and true or false end
      if ns.Dock and ns.Dock.Cards then
        local sn = (W.cfg("dock").snooze or {})
        for _, ck in ipairs(ns.Dock.Cards()) do local _, _, cw = ns.Dock.Info(ck); L.cardWas[ck] = { shown = cw ~= nil and cw:IsShown() == true, sig = W.cfg("card_" .. ck).closedSig, snz = sn[ck] } end
      end
    end
    b:Show(); b:Raise(); L.grid:Show(); L.Refresh()
  else
    if ns.DungeonBar and ns.DungeonBar.EndTest then pcall(ns.DungeonBar.EndTest) end
    if L.was then
      for _, f in ipairs(W.all) do
        if f ~= b and not tostring(f.key):find("^card_") then
          if L.was[f.key] == true and not f:IsShown() then f:Show() elseif not L.was[f.key] and f:IsShown() then f:Hide() end
        end
      end
      for ck, snap in pairs(L.cardWas or {}) do
        local _, _, cw = ns.Dock.Info(ck)
        if snap.shown then if cw and not cw:IsShown() then pcall(ns.Dock.Reopen, ck) end
        else
          if cw then cw:Hide() end
          W.cfg("card_" .. ck).closedSig = snap.sig                                    -- Reopen had cleared "closed with the x" and the snooze; put them back
          local d = W.cfg("dock"); d.snooze = d.snooze or {}; d.snooze[ck] = snap.snz
        end
      end
      L.was, L.cardWas = nil, nil
      if ns.Dock and ns.Dock.Layout then pcall(ns.Dock.Layout) end
    end
    b:Hide(); L.grid:Hide(); L.DevPaint()
  end
end

-- Arrange all: every shown window goes into rows from the top left, tallest row decides the next row's top; nothing leaves the screen.
function L.Arrange()
  local sw, sh = tonumber(UIParent:GetWidth()) or 0, tonumber(UIParent:GetHeight()) or 0
  if sw <= 0 or sh <= 0 then return end
  local x, y, rowH = 8, 8, 0
  for _, f in ipairs(W.all) do
    if f ~= L.bar and f.key ~= "layout" and f:IsShown() then
      local k = tonumber(f:GetScale()) or 1
      local w, h = (tonumber(f:GetWidth()) or 200) * k, (tonumber(f:GetHeight()) or 100) * k
      if x + w > sw - 8 then x = 8; y = y + rowH + 8; rowH = 0 end
      if y + h > sh - 8 then y = 8 end
      f:ClearAllPoints(); f:SetPoint("TOPLEFT", UIParent, "TOPLEFT", x / k, -y / k)
      local pt, _, rp, ox, oy = f:GetPoint(1)
      local c = W.cfg(f.key); c.point, c.rel, c.x, c.y = pt, rp, ox, oy
      x = x + w + 8; rowH = math.max(rowH, h)
    end
  end
end

-- open every window of a group, or close them all when they are all open (the group buttons call this)
function L.Toggle(gk)
  local ms = members(gk); local open = 0
  for _, m in ipairs(ms) do if shownM(m) then open = open + 1 end end
  for _, m in ipairs(ms) do if open == #ms then hideM(m) elseif not shownM(m) then openM(m) end end
  if L.bar then ns.Sched.After(.1, function() L.Refresh() end) end
end
function L.Refresh()
  local b = L.bar; if not b then return end
  b.snap:SetLabel(W.snap and ("Snap: " .. W.snap) or "Snap: off")
  local n = 0
  for _, gd in ipairs(GROUPS) do
    local ms = members(gd[1])
    if #ms > 0 and (gd[1] ~= "dev" or ns.DebugMode()) then
      n = n + 1
      local btn = b.btns[n]
      if not btn then btn = W.Button(b.body, "", nil, 126, 22); b.btns[n] = btn end
      local open = 0; for _, m in ipairs(ms) do if shownM(m) then open = open + 1 end end
      btn:ClearAllPoints(); btn:SetPoint("TOPLEFT", ((n - 1) % 3) * 130, -38 - math.floor((n - 1) / 3) * 26)
      btn:SetLabel(("%s %d/%d"):format(gd[2], open, #ms)); btn:SetSelected(open == #ms); btn:Show()
      btn:SetScript("OnClick", function() L.Toggle(gd[1]) end)
      btn:SetScript("OnEnter", function(s) if GameTooltip then GameTooltip:SetOwner(s, "ANCHOR_BOTTOM"); GameTooltip:SetText(gd[2]); for _, m in ipairs(ms) do local on = shownM(m); GameTooltip:AddLine((on and "[open] " or "[closed] ") .. m.title, on and .5 or .7, on and 1 or .7, on and .5 or .7) end GameTooltip:AddLine("Click: open all, or close all when they are all open.", 1, 1, 1, true); GameTooltip:Show() end end)
      btn:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    end
  end
  for i = n + 1, #b.btns do b.btns[i]:Hide() end
  b.fullH = 32 + 38 + math.ceil(n / 3) * 26 + 10 + 20 + 10; b:Apply()
  b.snap:ClearAllPoints(); b.snap:SetPoint("BOTTOMLEFT", 0, 0)
  drawGrid()
  L.DevPaint()
end

-- ---------- Dev mode: default positions ----------
local POSF = { "point", "rel", "x", "y" }
local function posItems()
  local out = {}
  if not (ns.Load and ns.Load("tools") and ns.Defaults) then return out end
  for _, it in ipairs(ns.Defaults.Items()) do
    if it.win and it.win ~= "layout" then out[#out + 1] = it end
  end
  return out
end
local function posPaths(it)   -- the dock sits by its corner, every other window by its anchor
  local t = {}
  if it.win == "dock" then t = { "ui.dock.cx", "ui.dock.cy" }
  else for _, f in ipairs(POSF) do t[#t + 1] = "ui." .. it.win .. "." .. f end end
  return t
end
local function itemOf(key) for _, it in ipairs(posItems()) do if it.win == key then return it end end end
-- one window: save = store its position in its default (its other saved default values stay) and flag it to reset on update; else flip the flag
function L.SaveOne(key, save)
  if not (ns.DevMode and ns.DevMode()) then return end
  local it = itemOf(key); if not it then return end
  local dd = AzerothMentor5DB.devDefaults or {}; AzerothMentor5DB.devDefaults = dd
  local fc = ns.Defaults.Forced()
  if save then
    local paths = posPaths(it)
    local keep = {}; for _, p in ipairs(paths) do keep[p] = true end
    local skip = {}; for _, p in ipairs(it.paths) do if not keep[p] then skip[p] = true end end
    local snap = ns.Defaults.Snapshot(it, skip)
    local old = dd[it.key]
    if old then
      old._paths = old._paths or {}; old._skip = old._skip or {}
      for _, p in ipairs(paths) do old[p] = snap[p]; old._paths[p] = true; old._skip[p] = nil end
    else dd[it.key] = snap end
    fc[it.key] = tostring(ns.version)
  else fc[it.key] = (not fc[it.key]) and tostring(ns.version) or nil end
  L.DevPaint()
end
-- while Move is on and Dev mode is on, every window gets a small violet strip under it: Set default / Resets
function L.DevPaint()
  local dev = L.bar and L.bar:IsShown() and ns.DevMode and ns.DevMode()
  for _, f in ipairs(W.all) do
    local o = f.amDev
    if dev and f ~= L.bar and f.key ~= "layout" and f:IsShown() and itemOf(f.key) then
      if not o then
        o = CreateFrame("Frame", nil, f); o:SetSize(170, 20); o:SetFrameLevel(f:GetFrameLevel() + 30)
        o.set = W.Button(o, "Set default", function() L.SaveOne(f.key, true) end, 80, 20); o.set:SetPoint("LEFT", 0, 0); o.set:SetColor({ .30, .12, .44 })
        o.flag = W.Button(o, "", function() L.SaveOne(f.key, false) end, 86, 20); o.flag:SetPoint("LEFT", o.set, "RIGHT", 4, 0); o.flag:SetColor({ .30, .12, .44 })
        f.amDev = o
      end
      local it = itemOf(f.key)
      o:ClearAllPoints(); o:SetPoint("TOPLEFT", f, "BOTTOMLEFT", 0, -2)
      o.flag:SetLabel(ns.Defaults.Forced()[it.key] and "Resets: ON" or "Resets: off")
      o:Show()
    elseif o then o:Hide() end
  end
end

-- ---------- Default spot card ----------
function L.Spot(on)
  if on == nil then on = not (L.card and L.card:IsShown()) end
  if not L.card then
    local c = CreateFrame("Frame", "AM5SpotCard", UIParent); c:SetSize(250, 104); c:SetFrameStrata("FULLSCREEN_DIALOG"); c:SetClampedToScreen(true); c:SetMovable(true); c:EnableMouse(true)
    c.bg = W.fill(c, "BACKGROUND", "panel"); c.bg:SetAllPoints()
    c.edge = c:CreateTexture(nil, "BORDER"); c.edge:SetPoint("TOPLEFT"); c.edge:SetPoint("TOPRIGHT"); c.edge:SetHeight(3); ns.Theme.Watch(c.edge, function(t) t:SetColorTexture(ns.Theme.C("accent")) end)
    c.t = W.text(c, "GameFontNormal", "accent"); c.t:SetPoint("TOPLEFT", 8, -10); c.t:SetText("New windows open here")
    c.s = W.text(c, "GameFontDisableSmall", "dim"); c.s:SetPoint("TOPLEFT", 8, -28); c.s:SetText("Drag this card. The window's top-left corner lands on the card's top-left.")
    c.s:SetWidth(234); c.s:SetJustifyH("LEFT")
    c:RegisterForDrag("LeftButton"); c:SetScript("OnDragStart", function(s) s:StartMoving() end)
    c:SetScript("OnDragStop", function(s) s:StopMovingOrSizing(); W.Snap(s) end)
    c.save = W.Button(c, "Save spot", function()
      local l, t = c:GetLeft(), c:GetTop(); local sc = c:GetScale(); sc = type(sc) == "number" and sc or 1
      if type(l) == "number" and type(t) == "number" then ui().spot = { x = l * sc, y = t * sc } end
      for _, f in ipairs(W.all) do if not (ui()[f.key] and ui()[f.key].point) then f:Apply() end end
      L.Spot(false)
    end, 72, 20); c.save:SetPoint("BOTTOMLEFT", 8, 6)
    c.reset = W.Button(c, "Centre", function() ui().spot = nil; for _, f in ipairs(W.all) do if not (ui()[f.key] and ui()[f.key].point) then f:Apply() end end; L.Spot(false) end, 60, 20); c.reset:SetPoint("LEFT", c.save, "RIGHT", 4, 0)
    c.close = W.Button(c, "Cancel", function() L.Spot(false) end, 60, 20); c.close:SetPoint("LEFT", c.reset, "RIGHT", 4, 0)
    L.card = c
  end
  local c = L.card
  if on then
    local sp = ui().spot; c:ClearAllPoints()
    if sp and type(sp.x) == "number" then c:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", sp.x, sp.y) else c:SetPoint("CENTER", UIParent, "CENTER", 0, 0) end
    c:Show(); c:Raise()
  else c:Hide() end
end

ns.Mark("Core/Layout")

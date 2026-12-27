-- Core/Defaults: set the default for any area (a window's position and options, the look, the new-window spot, snap), flag it "reset on next update",
-- and copy everything as text for Core/ShippedDefaults.lua. New installs get the shipped defaults; players who update get flagged areas put back once,
-- and a window tells them what changed (with Keep my old settings). Ported from 4.6 (Developer defaults), smaller: no settings registry needed yet.
-- Where: Dev tools tab > Defaults, or Dev mode on and the ... options of any window > Set default.
local ns = AzerothMentor5NS   -- shared with the core add-on (a companion gets its own private table otherwise)
local D = {}
ns.Defaults = D
local W = ns.Window

local WFIELDS = { "scale", "alpha", "mini", "icons", "locked", "collapsed", "autofit", "noesc", "notitle", "noborder", "nobg", "point", "rel", "x", "y" }
-- plain names for the window values in the picker
local WLAB = { font = "Font", tsize = "Text size", scale = "Size", alpha = "Opacity", mini = "Minimal", icons = "Icons / titles only", locked = "Lock", noesc = "Esc does not close", collapsed = "Collapsed", autofit = "Auto-fit width", notitle = "Title bar hidden", noborder = "Border hidden", nobg = "Background hidden",
  point = "Position: anchor", rel = "Position: screen anchor", x = "Position: across", y = "Position: up", dir = "Dock opens", iconSz = "Icon size", gap = "Spacing", short = "Short tooltips", badges = "Badges", cx = "Corner: across", cy = "Corner: up", off = "Cards switched off", nostack = "Stacked cards off", stackFold = "Stack folded" }

local DOCKX = { "dir", "iconSz", "gap", "short", "badges", "cx", "cy", "off", "nostack", "stackFold" }   -- the dock also keeps its stacked-cards switches in its settings
local DOCKOWN = { point = true, rel = true, x = true, y = true }   -- the dock sits by its corner (cx, cy), not by these
local function winPaths(key) local t = {}; for _, fld in ipairs(WFIELDS) do if not (key == "dock" and DOCKOWN[fld]) then t[#t + 1] = "ui." .. key .. "." .. fld end end if key == "dock" then for _, fld in ipairs(DOCKX) do t[#t + 1] = "ui.dock." .. fld end end return t end
local function root() AzerothMentor5DB = AzerothMentor5DB or {}; return AzerothMentor5DB end
local function split(path) local t = {}; for p in path:gmatch("[^%.]+") do t[#t + 1] = p end return t end
local function get(path)
  local t = root()
  for _, k in ipairs(split(path)) do if type(t) ~= "table" then return nil end t = t[k] end
  return t
end
local function set(path, v)
  local t, ks = root(), split(path)
  for i = 1, #ks - 1 do if type(t[ks[i]]) ~= "table" then t[ks[i]] = {} end t = t[ks[i]] end
  t[ks[#ks]] = v
end

-- items: the areas that can have a default
function D.Items()
  local items = {}
  local seen = {}
  for _, f in ipairs(W.all) do
    if not seen[f.key] then
      seen[f.key] = true
      local paths = winPaths(f.key)
      local it = { key = "win_" .. f.key, label = "Window: " .. (function() local t = f.title and f.title:GetText(); return type(t) == "string" and t or f.key end)(), paths = paths, win = f.key }
      -- a card has its own lines (text, source, ...), each with its own on/off: they belong to that card's defaults
      local ck = tostring(f.key):match("^card_(.+)$")
      local lt = ck and ns.Dock and ns.Dock.Lines and ns.Dock.Lines(ck)
      if lt then
        it.labs, it.wspecs = {}, {}
        for _, l in ipairs(lt) do
          if l.key then
            local pth = "ui." .. f.key .. ".hide." .. l.key
            paths[#paths + 1] = pth; it.labs[pth] = "Line: " .. tostring(l.label or l.key)
            it.wspecs[pth] = { kind = "check", label = "Show line: " .. tostring(l.label or l.key), get = function(v) return not v end, set = function(x) return (not x) or nil end }
          end
        end
      end
      items[#items + 1] = it
    end
  end
  -- module settings (the Settings registry saves them under m.<module>.<key>; only values that differ from the registry default exist)
  for _, m in ipairs(ns.Settings.Modules()) do
    local paths = {}
    local labs, defs, specs = {}, {}, {}
    for _, sp in ipairs(ns.Settings.List(m)) do if ns.Settings.Applies(sp) then local p = "m." .. m .. "." .. sp.key; paths[#paths + 1] = p; labs[p] = sp.label or sp.key; defs[p] = sp.default; specs[p] = sp end end
    local d = ns.Modules.Get and ns.Modules.Get(m)
    if #paths > 0 then items[#items + 1] = { key = "mod_" .. m, label = "Settings: " .. ((d and d.label) or m), paths = paths, mod = m, labs = labs, defs = defs, specs = specs } end
  end
  if not seen.dock then items[#items + 1] = { key = "win_dock", label = "Window: Dock", paths = winPaths("dock"), win = "dock" } end
  items[#items + 1] = { key = "stackpos", label = "Stacked cards: position", paths = { "ui.card_stack.point", "ui.card_stack.rel", "ui.card_stack.x", "ui.card_stack.y" } }
  do local l, labs = {}, {}; for _, k in ipairs(ns.Modules.Keys()) do local d = ns.Modules.Get(k); l[#l + 1] = "mod." .. k; labs["mod." .. k] = (d and d.label) or k end; items[#items + 1] = { key = "onoff", label = "Features: on or off", paths = l, labs = labs } end      -- 5.0.741: which features a new install starts with (Default tour)
  items[#items + 1] = { key = "look", label = "Look: theme, accent, page colours, icon changes, font and text size", paths = { "look.theme", "look.accent", "look.col", "look.iconOv", "look.font", "look.tsize" } }
  items[#items + 1] = { key = "spot", label = "Spot where new windows open", paths = { "ui.spot" } }
  items[#items + 1] = { key = "snap", label = "Move windows: snap size", paths = { "ui.snap" } }
  return items
end
local function find(key) for _, it in ipairs(D.Items()) do if it.key == key then return it end end end

local function copy(v) if type(v) ~= "table" then return v end local c = {}; for k, x in pairs(v) do c[k] = copy(x) end return c end
local function ser(v)
  if type(v) == "table" then
    local keys = {}; for k in pairs(v) do keys[#keys + 1] = k end
    table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
    local out = {}
    for _, k in ipairs(keys) do out[#out + 1] = ("[%q]=%s"):format(tostring(k), ser(v[k])) end
    return "{" .. table.concat(out, ",") .. "}"
  elseif type(v) == "string" then return ("%q"):format(v) end
  return tostring(v)
end

-- which values of an area go into its default: everything, except what you un-ticked in Pick (stored per area as the skipped paths)
local function skips(key) local r = root(); r.devPick = r.devPick or {}; return r.devPick[key] or {} end
-- the dock's corner position is stored as a share of the screen (so it lands in the same place on another screen size), everything else as it is
local RATIO = { ["ui.dock.cx"] = "w", ["ui.dock.cy"] = "h" }
local function screen(a) local P = _G.UIParent; local v = P and tonumber((a == "w" and P:GetWidth() or P:GetHeight())); return (v and v > 0) and v or nil end
function D.Snapshot(item, skip)
  skip = skip or skips(item.key)
  local s, sk, has = {}, nil, {}
  for _, p in ipairs(item.paths) do
    if skip[p] then sk = sk or {}; sk[p] = true
    else
      has[p] = true
      local v = get(p); local rk = RATIO[p]
      if v ~= nil and rk and type(v) == "number" then local d = screen(rk); v = d and tonumber(("%.4f"):format(v / d)) or nil end
      if v ~= nil then s[p] = copy(v) end
    end
  end
  s._skip = sk; s._paths = has
  return s
end
local function applySnap(snap, item)
  for _, p in ipairs(item.paths) do
    if not (snap._skip and snap._skip[p]) then
      -- only what the default actually covers: a value the default does not mention is left alone (a window), or goes back to its registry default (a feature's settings)
      local covered = (snap._paths and snap._paths[p]) or snap[p] ~= nil or (not snap._paths and not item.win)
      if covered then
        local v = copy(snap[p]); local rk = RATIO[p]
        if type(v) == "number" and rk then local d = screen(rk); v = d and (v * d) or nil end
        if not (rk and v == nil and snap[p] ~= nil) then set(p, v) end
      end
    end
  end
  if item.key == "onoff" and ns.OnFeatureChange then pcall(ns.OnFeatureChange) end
  if item.key == "win_dock" and ns.Dock and ns.Dock.frame and ns.Dock.frame.Apply then pcall(ns.Dock.frame.Apply, ns.Dock.frame) end
  if item.mod then ns.Settings.Notify(item.mod) end      -- tell the module its settings changed (repaint overlays, redraw previews)
end
local function same(a, b) return ser(a) == ser(b) end
-- the player now matches the shipped default on everything it covers (their own list of covered paths can differ from the developer's)
local function covers(S, cur) for k, v in pairs(S) do if k ~= "_skip" and k ~= "_paths" and not (RATIO[k] and not screen(RATIO[k])) and ser(v) ~= ser(cur[k]) then return false end end return true end

local function dd() local r = root(); r.devDefaults = r.devDefaults or {}; return r.devDefaults end
local function force() local r = root(); r.devForce = r.devForce or {}; return r.devForce end
D.Forced = force

-- repaint everything that reads saved settings
function D.Refresh()
  local ui = root().ui or {}
  W.snap = type(ui.snap) == "number" and ui.snap or nil
  for _, f in ipairs(W.all) do f:Apply() end
  if ns.Theme then ns.Theme.Refresh() end
  if ns.Loaded.ui and ns.Shell.win and ns.Shell.win:IsShown() then ns.Shell.Layout() end
  if D.win and D.win:IsShown() then D.Draw() end
end

-- a flag holds the version it was set in: players are reset ONCE per flag. A new default on a flagged area re-flags it with the current version (they get the new default once).
function D.SetDefault(item) dd()[item.key] = D.Snapshot(item); if force()[item.key] then force()[item.key] = tostring(ns.version) end D.Draw() end
-- Apply: puts the saved default on, and says exactly what changed (or why nothing did)
function D.ApplyDefault(item)
  local s = dd()[item.key]
  local function note(t, ok) D.note = { text = t, ok = ok, key = item.key }; if ns.Say then ns.Say(t) end D.Draw() end
  if not s then note("No default saved for " .. item.label .. " yet. Set the values you want, then press Save default.", false); return end
  local before = {}; for _, p in ipairs(item.paths) do before[p] = ser(get(p)) end
  applySnap(s, item); D.Refresh()
  local ch = {}
  for _, p in ipairs(item.paths) do if before[p] ~= ser(get(p)) then local o = (item.labs and item.labs[p]) or WLAB[p:match("([%w_]+)$")] or p:match("([%w_]+)$"); ch[#ch + 1] = o .. ": " .. (before[p] == "nil" and "default" or before[p]) .. " -> " .. (ser(get(p)) == "nil" and "default" or ser(get(p))) end end
  if #ch == 0 then note("Applied. Nothing changed: " .. item.label .. " already matches its default.", true)
  else note("Applied " .. #ch .. " value" .. (#ch == 1 and "" or "s") .. ": " .. table.concat(ch, "; "), true) end
end
function D.ClearDefault(item) dd()[item.key] = nil; force()[item.key] = nil; D.Draw() end
function D.ToggleForce(item) force()[item.key] = (not force()[item.key]) and tostring(ns.version) or nil; D.Draw() end
-- the Resets button text: off / ON and not in a build yet / shipped (the flag's version is in the installed ShippedForce, so this updates itself once a build with the copied defaults is out)
function D.ForceText(key)
  local f = force()[key]; if not f then return "Resets: off", nil end
  local sh = ns.ShippedForce and ns.ShippedForce[key]
  if sh and sh == tostring(f == true and ns.version or f) then return "Resets: shipped " .. tostring(sh):gsub("^5%.0%.0%-", ""), { .15, .4, .2 } end
  if sh then return "Resets: PENDING (last shipped " .. tostring(sh):gsub("^5%.0%.0%-", "") .. ")", { .8, .45, .1 } end
  return "Resets: PENDING (never shipped)", { .8, .45, .1 }
end
function D.Status(item)
  local s = dd()[item.key]
  if not s then return "no default" end
  return same(s, D.Snapshot(item)) and "set, same as now" or "set, differs now"
end

-- text for Core/ShippedDefaults.lua
function D.CopyAll()
  local body, fr, n = {}, {}, 0
  for _, it in ipairs(D.Items()) do
    local s = dd()[it.key]
    if s and (next(s)) then n = n + 1; body[#body + 1] = ("  [%q] = %s,"):format(it.key, ser(s)); if force()[it.key] then fr[#fr + 1] = ("  [%q] = %q,"):format(it.key, tostring(force()[it.key] == true and ns.version or force()[it.key])) end end
  end
  local text = "-- Azeroth Mentor 5 shipped defaults: paste this over the contents of Core/ShippedDefaults.lua\n-- captured on " .. tostring(ns.version) .. "\nlocal _, ns = ...\nns.ShippedDefaults = {\n" .. table.concat(body, "\n") .. "\n}\nns.ShippedForce = {\n" .. table.concat(fr, "\n") .. "\n}\nns.Mark(\"Core/ShippedDefaults\")\n"
  ns.TestWin.Copy(text)
end

-- the defaults window: pick an area in the grid (tabs: Windows / Features / Other), then tick which of its values go into the default.
-- Every value is drawn with the same control the game's own options use (switch, slider, flat choice, colour), so you can also change it right here and see it live.
local WSPEC
local function plabel(it, p) if it.labs and it.labs[p] then return it.labs[p] end local k = p:gsub("^ui%.[%w_]+%.", ""):gsub("^m%.[%w_]+%.", ""); local w = WSPEC and WSPEC[k]; return (w and w.label) or WLAB[k] or k end
local TABS = { { "win", "Windows" }, { "mod", "Features" }, { "oth", "Other" } }
local function tabOf(it) return (it.key:find("^mod_") and "mod") or ((it.key:find("^win_") or it.key == "stackpos") and "win") or "oth" end
local AC, AR = 3, 5      -- area grid: 3 columns x 5 rows
local PH = 300           -- height of the values area; two columns side by side, then the next page
local DIRS = { { "right", "Right" }, { "left", "Left" }, { "down", "Down" }, { "up", "Up" } }
local ISZ = { { 26, "Small" }, { 32, "Medium" }, { 40, "Large" } }
WSPEC = {   -- how each window value is drawn: kind, range, and how it maps to what is saved (get/set wrap the stored value)
  scale = { kind = "slider", min = .3, max = 4, step = .05, label = "Size (1 = 100%)", def = 1 },
  alpha = { kind = "slider", min = .2, max = 1, step = .05, label = "Opacity (1 = solid)", def = 1 },
  gap = { kind = "slider", min = 0, max = 60, step = 1, label = "Spacing between icons", def = 5 },
  mini = { kind = "check", label = "Minimal (icons and titles only)" }, icons = { kind = "check", label = "Icons / titles only" }, locked = { kind = "check", label = "Locked in place" },
  collapsed = { kind = "check", label = "Collapsed to its title" }, autofit = { kind = "check", label = "Fit width to its information" }, noesc = { kind = "check", label = "Esc does not close it" },
  notitle = { kind = "check", label = "Hide the title bar" }, noborder = { kind = "check", label = "Hide the border" }, nobg = { kind = "check", label = "Hide the background" },
  short = { kind = "check", label = "Short tooltips" },
  badges = { kind = "check", label = "Show badges", get = function(v) return v ~= false end, set = function(x) if x then return nil end return false end },
  nostack = { kind = "check", label = "Stack cards", get = function(v) return not v end, set = function(x) return (not x) or nil end },
  stackFold = { kind = "check", label = "Stack folded to its first card" },
  dir = { kind = "choice", label = "Dock opens to the", choices = DIRS, def = "right" }, iconSz = { kind = "choice", label = "Icon size", choices = ISZ, def = 32 },
  off = { kind = "text", label = "Cards switched off" },
  point = { kind = "text" }, rel = { kind = "text" }, x = { kind = "text" }, y = { kind = "text" }, cx = { kind = "text" }, cy = { kind = "text" },
}
local function wspec(p) local k = p:match("([%w_]+)$"); local w = WSPEC[k]; if w then return w end return { kind = "text" } end
local ROWH = { check = 24, slider = 38, choice = 44, input = 24, color = 24, text = 20 }
local function specOf(it, p)
  if it.specs and it.specs[p] then return it.specs[p] end
  if it.wspecs and it.wspecs[p] then return it.wspecs[p] end
  return wspec(p)
end
-- what the window really has right now (its saved value is empty while it is at its default, which made every window's tab look the same)
local function liveOf(it, p)
  if not it.win then return nil end
  local f = _G["AM5Win_" .. it.win]; if not (f and f.GetScale) then return nil end
  local fld = p:match("([%w_]+)$")
  if fld == "scale" then return tonumber((f:GetScale()))
  elseif fld == "alpha" then return tonumber((f:GetAlpha()))
  elseif fld == "point" or fld == "rel" or fld == "x" or fld == "y" then
    local pt, _, rp, x, y = f:GetPoint()
    if fld == "point" then return pt elseif fld == "rel" then return rp elseif fld == "x" then return x and math.floor(x + .5) else return y and math.floor(y + .5) end
  end
end
local function valueOf(it, p, sp)
  local v = get(p)
  if v == nil then local lv = liveOf(it, p); if lv ~= nil and (sp.kind == "slider") then return lv end end
  if it.specs and it.specs[p] then return ns.Settings.Get(it.mod, sp.key) end
  if v == nil and sp.def ~= nil then v = sp.def end
  if sp.get then return sp.get(get(p)) end
  return v
end
local function setValue(it, p, sp, x)
  if it.specs and it.specs[p] then ns.Settings.Set(it.mod, sp.key, x)
  else
    if sp.set then x = sp.set(x) elseif sp.kind == "check" then x = x or nil end
    set(p, x); D.Refresh(); if ns.Dock and ns.Dock.Layout then pcall(ns.Dock.Layout) end
  end
  D.Draw()
end
-- a feature's settings exist only once its folder has loaded: the picker loads them all (Dev tool, once), and a shipped default loads just the one it needs
local function ensure(key) if key:find("^mod_") and ns.Modules and ns.Modules.Load then pcall(ns.Modules.Load, key:sub(5), true) end end
function D.Show()
  if not D.loadedAll and ns.Modules and ns.Modules.list then D.loadedAll = true; for _, k in ipairs(ns.Modules.list) do pcall(ns.Modules.Load, k, true) end end
  ns.Load("ui")
  if not D.win then
    local f = W.New({ key = "defaults", title = "Defaults", w = 660, h = 540 })
    f.tabs = {}
    for i, t in ipairs(TABS) do
      local b = W.Button(f.body, t[2], function() D.tab, D.apage, D.sel = t[1], 0, nil; D.Draw() end, 90, 20); b:SetPoint("TOPLEFT", (i - 1) * 94, 0); b.key = t[1]; f.tabs[i] = b
    end
    local e = CreateFrame("EditBox", nil, f.body); e:SetAutoFocus(false); e:SetFontObject("GameFontHighlightSmall"); e:SetTextInsets(6, 6, 0, 0); e:SetSize(170, 20); e:SetPoint("TOPLEFT", 3 * 94 + 6, 0)
    e.edge = W.fill(e, "BACKGROUND", "line"); e.edge:SetPoint("TOPLEFT", -1, 1); e.edge:SetPoint("BOTTOMRIGHT", 1, -1)
    e.bg = W.fill(e, "BACKGROUND", "inset"); e.bg:SetAllPoints(); e.bg:SetDrawLayer("BACKGROUND", 1)
    e.hint = W.text(e, "GameFontDisableSmall", "dim"); e.hint:SetPoint("LEFT", 8, 0); e.hint:SetText("Search areas and values...")
    e:SetScript("OnTextChanged", function(s2) local t = (s2:GetText() or ""):lower(); s2.hint:SetShown(t == ""); if t ~= (D.q or "") then D.q = t; D.apage = 0; D.Draw() end end)
    e:SetScript("OnEscapePressed", function(s2) s2:SetText(""); s2:ClearFocus() end); e:SetScript("OnEnterPressed", function(s2) s2:ClearFocus() end)
    f.search = e
    f.ap = W.Button(f.body, "<", function() D.apage = math.max(0, (D.apage or 0) - 1); D.Draw() end, 24, 20); f.ap:SetPoint("TOPLEFT", 570, 0)
    f.an = W.Button(f.body, ">", function() D.apage = (D.apage or 0) + 1; D.Draw() end, 24, 20); f.an:SetPoint("LEFT", f.ap, "RIGHT", 3, 0)
    f.pg = W.text(f.body, "GameFontDisableSmall", "dim"); f.pg:SetPoint("RIGHT", f.ap, "LEFT", -6, 0)
    f.cells = {}
    local top = 30 + AR * 22 + 8
    f.lower = CreateFrame("Frame", nil, f.body); f.lower:SetPoint("TOPLEFT", 0, -top); f.lower:SetSize(640, 400)      -- everything under the area list moves up when the list is short
    f.top0 = top
    f.hd = W.text(f.lower, "GameFontHighlight", "text"); f.hd:SetPoint("TOPLEFT", 0, 0)
    f.st = W.text(f.lower, "GameFontDisableSmall", "dim"); f.st:SetPoint("TOPLEFT", f.hd, "BOTTOMLEFT", 0, -2); f.st:SetWidth(620); f.st:SetJustifyH("LEFT"); if f.st.SetMaxLines then f.st:SetMaxLines(2) end
    local y = -48
    local function btn(label, w, fn) return W.Button(f.lower, label, fn, w, 20) end
    f.bSave = btn("Save default", 92, function() if D.cur then D.SetDefault(D.cur); if ns.Say then ns.Say("Default saved: " .. D.cur.label) end end end)
    f.bApply = btn("Apply", 54, function() if D.cur then D.ApplyDefault(D.cur) end end)
    f.bRes = btn("", 190, function() if D.cur then D.ToggleForce(D.cur) end end)
    f.bClr = btn("Clear", 50, function() if D.cur then D.ClearDefault(D.cur) end end)
    f.bAll = btn("Tick all", 60, function() if D.cur then local r = root(); r.devPick = r.devPick or {}; r.devPick[D.cur.key] = nil; D.Draw() end end)
    f.bNone = btn("Tick none", 66, function() if D.cur then local r = root(); r.devPick = r.devPick or {}; local t = {}; for _, p in ipairs(D.cur.paths) do t[p] = true end r.devPick[D.cur.key] = t; D.Draw() end end)
    local x = 0
    for i, b in ipairs({ f.bSave, f.bApply, f.bRes, f.bClr, f.bAll, f.bNone }) do b:SetPoint("TOPLEFT", x, y); x = x + ({ 92, 54, 190, 50, 60, 66 })[i] + 4 end
    f.pp = W.Button(f.lower, "<", function() D.ppage = math.max(0, (D.ppage or 0) - 1); D.Draw() end, 24, 20); f.pp:SetPoint("TOPLEFT", 570, y)
    f.pn = W.Button(f.body, ">", function() D.ppage = (D.ppage or 0) + 1; D.Draw() end, 24, 20); f.pn:SetPoint("LEFT", f.pp, "RIGHT", 3, 0)
    f.pgl = W.text(f.lower, "GameFontDisableSmall", "dim"); f.pgl:SetPoint("TOPRIGHT", f.lower, "TOPLEFT", 618, -2); f.pgl:SetJustifyH("RIGHT")
    -- the values: two columns side by side; each has a tick column and a View for the controls
    f.cols = {}
    for c = 1, 2 do
      local cf = CreateFrame("Frame", nil, f.lower); cf:SetSize(312, PH); cf:SetPoint("TOPLEFT", (c - 1) * 322, y - 46)
      local vf = CreateFrame("Frame", nil, cf); vf:SetSize(280, PH); vf:SetPoint("TOPLEFT", 30, 0)
      f.cols[c] = { f = cf, vf = vf, view = ns.View.New(vf, 280), ticks = {} }
    end
    f.tickHint = W.text(f.lower, "GameFontDisableSmall", "dim"); f.tickHint:SetPoint("TOPLEFT", 0, y - 26); f.tickHint:SetText("x on the left = include in default (click to leave out)")
    local by = y - 46 - PH - 12
    f.copy = btn("Copy all defaults", 130, function() D.CopyAll() end); f.copy:SetPoint("TOPLEFT", 0, by)
    f.apply = btn("Apply all", 80, function() for _, it in ipairs(D.Items()) do if dd()[it.key] then applySnap(dd()[it.key], it) end end D.Refresh() end); f.apply:SetPoint("LEFT", f.copy, "RIGHT", 4, 0)
    f.clear = btn("Clear all", 80, function() root().devDefaults = {}; root().devForce = {}; root().devPick = {}; D.Draw() end); f.clear:SetPoint("LEFT", f.apply, "RIGHT", 4, 0)
    f.fullH = f.top0 + (-by) + 20 + 34
    D.win = f
  end
  D.win:Show(); D.win:Raise(); D.Draw(); D.win:Apply()
end
function D.Pick(it) D.tab = tabOf(it); D.sel = it.key; D.Show(); D.Draw() end

-- one value: its tick, then its control
local function drawRow(f, col, it, p, sk)
  local c = f.cols[col]; local v = c.view; local sp = specOf(it, p); local kind = sp.kind
  local label = plabel(it, p)
  local ty = v.y + ((kind == "slider" or kind == "choice") and 12 or 2)
  c.nt = (c.nt or 0) + 1
  local t = c.ticks[c.nt]; if not t then t = W.Button(c.f, "", nil, 22, 18); c.ticks[c.nt] = t end
  local on = not sk[p]
  -- green = you changed this one: it is not what the code ships as its normal value (so green shows what is yours, plain shows the original)
  local col = nil
  do
    local cur, orig
    if it.specs and it.specs[p] then cur, orig = ns.Settings.Get(it.mod, sp.key), sp.default
    else
      cur, orig = get(p), sp.def
      if sp.get then cur = sp.get(cur); orig = sp.get(nil) elseif sp.kind == "check" then cur = cur and true or false; orig = false end
      if sp.kind == "text" then orig = nil end
    end
    if ser(cur) ~= ser(orig) then col = { .15, .5, .25 } end
  end
  t:ClearAllPoints(); t:SetPoint("TOPLEFT", 2, -ty); t:SetLabel(on and "x" or ""); t:SetSelected(on); t:SetColor(col)
  t:SetScript("OnClick", function() local r = root(); r.devPick = r.devPick or {}; local m = r.devPick[it.key] or {}; m[p] = (not m[p]) or nil; r.devPick[it.key] = next(m) and m or nil; D.Draw() end); t:Show()
  t.tipText = "Ticked: this value is saved in the default and shipped. Un-ticked: players keep their own.\n" .. (col and "Green: you changed this from the normal value." or "Plain: still the normal value.")
  if not t.tipHooked then t.tipHooked = true
    t:HookScript("OnEnter", function(s) if GameTooltip then GameTooltip:SetOwner(s, "ANCHOR_RIGHT"); GameTooltip:SetText("Include in the default"); GameTooltip:AddLine(s.tipText or "", 1, 1, 1, true); GameTooltip:Show() end end)
    t:HookScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
  end
  local val = valueOf(it, p, sp)
  local tip = sp.tip
  if kind == "check" then v:Check(label, val, function(x) setValue(it, p, sp, x) end, tip)
  elseif kind == "slider" then local lo, hi = sp.min or 0, sp.max or 100; if it.specs and it.specs[p] then lo, hi = ns.SettingsUI.Range(sp) end v:Slider(label, val, lo, hi, sp.step or 1, function(x) setValue(it, p, sp, x) end, tip)
  elseif kind == "choice" then v:Choice(label, val, sp.choices or {}, function(x) setValue(it, p, sp, x) end, tip)
  elseif kind == "input" then v:Input(label, val, function(x) setValue(it, p, sp, x) end, tip)
  elseif kind == "color" then v:Color(label, val, function(r, g, b) setValue(it, p, sp, { r, g, b }) end, tip)
  else
    local raw = get(p); local lv0 = raw == nil and liveOf(it, p); local txt = raw == nil and (lv0 and ("(default)  now: " .. tostring(type(lv0) == "number" and (math.floor(lv0 * 100 + .5) / 100) or lv0)) or "(default)") or (type(raw) == "table" and ("%d set"):format((function() local n = 0 for _ in pairs(raw) do n = n + 1 end return n end)()) or tostring(raw)); if type(raw) == "number" then txt = ("%.1f"):format(raw) end
    v:Text(label .. ":  " .. txt); v.y = v.y + 4
  end
end

function D.Draw()
  local f = D.win; if not f then return end
  D.tab = D.tab or "win"
  local q = D.q or ""
  for _, b in ipairs(f.tabs) do b:SetSelected(q == "" and b.key == D.tab) end
  local items = {}   -- a search looks at every tab: the area's name and the names of its values
  for _, it in ipairs(D.Items()) do
    local ok
    if q == "" then ok = tabOf(it) == D.tab
    else
      ok = it.label:lower():find(q, 1, true) ~= nil
      if not ok then for _, p in ipairs(it.paths) do if plabel(it, p):lower():find(q, 1, true) then ok = true; break end end end
    end
    if ok then items[#items + 1] = it end
  end
  local per = AC * AR
  local pages = math.max(1, math.ceil(#items / per)); D.apage = math.max(0, math.min(D.apage or 0, pages - 1))
  f.pg:SetText(pages > 1 and ("page " .. (D.apage + 1) .. " of " .. pages) or ""); f.ap:SetShown(pages > 1); f.an:SetShown(pages > 1)
  D.cur = nil
  local shown = math.min(per, math.max(0, #items - D.apage * per))
  local rowsUsed = math.max(1, math.ceil(shown / AC))
  f.lower:ClearAllPoints(); f.lower:SetPoint("TOPLEFT", 0, -(30 + rowsUsed * 22 + 10))
  for i = 1, per do
    local it = items[D.apage * per + i]
    local c = f.cells[i]
    if not c then c = W.Button(f.body, "", nil, 212, 20); f.cells[i] = c end
    c:ClearAllPoints(); c:SetPoint("TOPLEFT", ((i - 1) % AC) * 216, -30 - math.floor((i - 1) / AC) * 22)
    if it then
      local st = D.Status(it); local has = dd()[it.key] ~= nil
      local dot = (not has and "|cff666666o|r") or (st == "set, same as now" and "|cff55ee66*|r") or "|cffffcc33*|r"
      local fl = force()[it.key] and " |cffe0a040R|r" or ""
      c:SetLabel(dot .. " " .. (it.label:gsub("^Window: ", ""):gsub("^Settings: ", "")) .. fl); c:SetSelected(D.sel == it.key)
      c:SetScript("OnClick", function() D.sel = it.key; D.ppage = 0; D.note = nil; D.Draw() end); c:Show()
      if D.sel == it.key then D.cur = it end
    else c:Hide() end
  end
  local it = D.cur
  f.hd:SetText(it and it.label or "Pick an area above")
  if D.note and D.cur and D.note.key == D.cur.key then f.st:SetText(D.note.text); if D.note.ok then f.st:SetTextColor(.4, 1, .5) else f.st:SetTextColor(1, .75, .3) end
  else f.st:SetText(it and (D.Status(it) .. "   |cff55ee66*|r saved, same as now   |cffffcc33*|r saved, differs   |cff666666o|r not set   |cffe0a040R|r resets on update") or "A yellow dot means the saved default differs from how it is now."); f.st:SetTextColor(.6, .6, .65) end
  for _, b in ipairs({ f.bSave, f.bApply, f.bRes, f.bClr, f.bAll, f.bNone }) do b:SetShown(it ~= nil) end
  for _, c in ipairs(f.cols) do c.view:Begin(280); c.nt = 0; for _, t in ipairs(c.ticks) do t:Hide() end end
  if not it then f.pp:Hide(); f.pn:Hide(); f.pgl:SetText(""); return end
  local ft, fc = D.ForceText(it.key); f.bRes:SetLabel(ft); f.bRes:SetColor(fc)
  local sk = skips(it.key)
  -- split the values into pages: fill the left column to the page height, then the right, then the next page
  local pgs, cur, col, y = {}, { {}, {} }, 1, 0
  for _, p in ipairs(it.paths) do
    local h = (ROWH[specOf(it, p).kind] or 24) + 2
    if y + h > PH then if col == 1 then col, y = 2, 0 else pgs[#pgs + 1] = cur; cur, col, y = { {}, {} }, 1, 0 end end
    cur[col][#cur[col] + 1] = p; y = y + h
  end
  pgs[#pgs + 1] = cur
  D.ppage = math.max(0, math.min(D.ppage or 0, #pgs - 1))
  f.pp:SetShown(#pgs > 1); f.pn:SetShown(#pgs > 1); f.pgl:SetText(#pgs > 1 and ("page " .. (D.ppage + 1) .. " of " .. #pgs) or "")
  for c = 1, 2 do for _, p in ipairs(pgs[D.ppage + 1][c]) do drawRow(f, c, it, p, sk) end; f.cols[c].view:End() end
end

-- called from a window's ... options while Dev mode is on
-- the two buttons in a window's ... options show their state
function D.Paint(o)
  local it = find("win_" .. o.key); local st = it and D.Status(it)
  if not o.dfx then   -- once: left-click saves again (and says so), right-click clears the saved default, tooltips say what each button does and what carries to other installs
    o.dfx = true; o.defset:RegisterForClicks("LeftButtonUp", "RightButtonUp"); o.defrst:RegisterForClicks("LeftButtonUp")
    o.defset:SetScript("OnClick", function(_, b)
      local i = find("win_" .. o.key); if not i then return end
      if b == "RightButton" then D.ClearDefault(i); if ns.Say then ns.Say("Default cleared: " .. i.label) end
      else D.FromOptions(o.key); o.defset:SetLabel("Saved!"); if _G.C_Timer then C_Timer.After(1, function() D.Paint(o) end) end return end
      D.Paint(o)
    end)
    local function tip(b, h, ...) local ls = { ... }; b:SetScript("OnEnter", function(s) if GameTooltip then GameTooltip:SetOwner(o, "ANCHOR_NONE"); GameTooltip:ClearAllPoints(); local cx = tonumber((o:GetCenter())) or 0; local sw = tonumber((_G.UIParent:GetWidth())) or 1024; if cx > sw / 2 then GameTooltip:SetPoint("TOPRIGHT", o, "TOPLEFT", -4, 0) else GameTooltip:SetPoint("TOPLEFT", o, "TOPRIGHT", 4, 0) end GameTooltip:SetText(h); for _, l in ipairs(ls) do GameTooltip:AddLine(l, 1, 1, 1, true) end GameTooltip:Show(); GameTooltip:SetFrameStrata("TOOLTIP"); GameTooltip:SetFrameLevel((o:GetFrameLevel() or 0) + 30) end end); b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end) end
    tip(o.defset, "Default", "Left-click: save this window as it is now (click again any time to save it again).", "Right-click: clear the saved default.", "Saved only on this PC until you Copy all defaults (Dev tools > Defaults) and it goes into the next build.")
    tip(o.defrst, "Resets on update", "ON: players who update get this window put back to the shipped default, once (not on every update).", "It only counts once a new build with the copied defaults is out. Saving the default again re-flags it, so they get the new one once.")
  end
  local ft, fc = D.ForceText(o.key and it and it.key or ""); o.defrst:SetLabel(ft); o.defrst:SetColor(fc)
  o.defset:SetLabel(st == "set, same as now" and "Default: saved" or st == "set, differs now" and "Default: changed" or "Set default"); o.defset:SetSelected(st == "set, same as now")
end
-- the Set default / Resets buttons in a window's ... options: saves the window as it is now (or flips 'resets on update'), and says so
function D.FromOptions(key, force)
  local it = find("win_" .. key)
  local function say(t) if ns.Say then ns.Say(t) end end
  if not it then say("No default can be saved for this window."); return end
  if force then D.ToggleForce(it); say("Resets on update: " .. (D.Forced()[it.key] and "ON" or "off") .. " for " .. it.label)
  else D.SetDefault(it); say("Default saved: " .. it.label .. ". Copy all defaults from Dev tools > Defaults.") end
end
function D.ForModule(key) return find("mod_" .. key) end

-- ---------- first run, new install and updates ----------
local function labelOf(path) return path:gsub("^ui%.", ""):gsub("^look%.", "look "):gsub("%.", " ") end

-- a window that is not created yet (most are made when first opened) still has a shipped default: build its item from the shipped paths, so a new install gets the spot too
local function itemFor(key, snap)
  local it = find(key); if it then return it end
  local wk = key:match("^win_(.+)$"); if not wk or type(snap) ~= "table" then return nil end
  local paths, seen = winPaths(wk), {}
  for _, p in ipairs(paths) do seen[p] = true end
  local extra = {}; for p in pairs(snap._paths or {}) do if not seen[p] then extra[#extra + 1] = p end end
  table.sort(extra); for _, p in ipairs(extra) do paths[#paths + 1] = p end
  return { key = key, label = "Window: " .. wk, paths = paths, win = wk }
end
function D.OnLogin()
  local r = root()
  local S, F = ns.ShippedDefaults or {}, ns.ShippedForce or {}
  r.forceApplied = r.forceApplied or {}
  for k in pairs(S) do ensure(k) end; for k in pairs(F) do ensure(k) end
  local fresh = r.installed == nil
  if fresh then
    local done = {}
    for _, it in ipairs(D.Items()) do local s = S[it.key]; if type(s) == "table" then applySnap(s, it); done[it.key] = true end end
    for k, s in pairs(S) do if not done[k] then local it = itemFor(k, s); if it then applySnap(s, it) end end end      -- windows not created yet
    for k, rev in pairs(F) do r.forceApplied[k] = rev end
  else
    for key, rev in pairs(F) do
      local it = itemFor(key, S[key])
      if it and type(S[key]) == "table" and r.forceApplied[key] ~= rev then
        local before = D.Snapshot(it, S[key]._skip or {})
        applySnap(S[key], it)
        if covers(S[key], D.Snapshot(it, S[key]._skip or {})) then
          r.forceApplied[key] = rev
          local ch = {}
          for _, p in ipairs(it.paths) do if not (S[key]._skip and S[key]._skip[p]) and ser(before[p]) ~= ser(S[key][p]) then ch[#ch + 1] = { path = p, label = labelOf(p), old = copy(before[p]), new = copy(S[key][p]) } end end
          if #ch > 0 then r.resetLog = r.resetLog or {}; r.resetLog[#r.resetLog + 1] = { v = tostring(ns.version), area = it.label, changes = ch }; r.resetLater = nil end      -- a new reset is shown again even after Remind me later
        end
      end
    end
  end
  r.installed = tostring(ns.version)
  D.Refresh()
  if r.resetLog and #r.resetLog > 0 and not r.resetLater and _G.C_Timer then C_Timer.After(4, function() pcall(D.ShowResetCard) end) end
end

local function dropRem() local l = root().remind; if type(l) == "table" then for i = #l, 1, -1 do if l[i].id == "resetcard" then table.remove(l, i) end end end if ns.Remind then pcall(ns.Remind.Refresh) end end
local function brief(v) if v == nil then return "not set" end local t = ser(v); if #t > 28 then t = t:sub(1, 25) .. "..." end return t end
function D.ShowResetCard()
  local log = root().resetLog; if type(log) ~= "table" or #log == 0 then return end
  local f = D.card
  if not f then
    f = W.New({ key = "resetcard", title = "An update reset some settings", w = 440, h = 240 })
    f.msg = W.text(f.body, "GameFontHighlightSmall", "text"); f.msg:SetPoint("TOPLEFT", 0, 0); f.msg:SetWidth(420); f.msg:SetJustifyH("LEFT"); f.msg:SetJustifyV("TOP"); f.msg:SetHeight(150)
    f.keep = W.Button(f.body, "Keep my old settings", function()
      local lg = root().resetLog or {}
      for i = #lg, 1, -1 do for _, c in ipairs(lg[i].changes) do set(c.path, copy(c.old)) end end      -- newest first, so the OLDEST value is the one that stays
      root().resetLog = nil; root().resetLater = nil; dropRem(); D.Refresh(); f:Hide()
    end, 150, 22); f.keep:SetPoint("BOTTOMLEFT", 0, 0)
    f.ok = W.Button(f.body, "Got it", function() root().resetLog = nil; root().resetLater = nil; dropRem(); f:Hide() end, 80, 22); f.ok:SetPoint("LEFT", f.keep, "RIGHT", 6, 0)
    f.later = W.Button(f.body, "Remind me later", function()      -- the card goes away but is kept in Reminders (and on the menu) until you press one of the two buttons above
      root().resetLater = true
      if ns.Load("helpers") and ns.Remind then ns.Remind.Add("resetcard", "An update reset some settings", tostring(f.count or 0) .. " setting(s) were put back to the new default. Open it to keep your old ones, or press Got it.", "resetcard") end
      f:Hide()
    end, 120, 22); f.later:SetPoint("LEFT", f.ok, "RIGHT", 6, 0)
    W.Tip(f.later, "Remind me later", "Hides this card and puts it in Reminders. It reminds you at login until you press Keep my old settings or Got it.", "ANCHOR_TOP")
    if f.close then f.close:Hide() end; if f.opt then f.opt:Hide() end      -- no x: one of the two buttons has to be pressed, so the card cannot come back at every reload
    D.card = f
  end
  -- one line per setting: the oldest value to the newest one (updates since the last time a button was pressed add up; a setting that ended where it started is not listed)
  local net, order = {}, {}
  for _, e in ipairs(log) do for _, c in ipairs(e.changes) do
    local x = net[c.path]; if not x then x = { label = c.label, old = c.old }; net[c.path] = x; order[#order + 1] = c.path end
    x.new = c.new; x.v = tostring(e.v or "?"):gsub("^5%.0%.0%-", "")
  end end
  local L, n = {}, 0
  for _, pth in ipairs(order) do local c = net[pth]; if ser(c.old) ~= ser(c.new) then n = n + 1; if #L < 9 then L[#L + 1] = ("%s: was %s, now %s  (%s)"):format(c.label, brief(c.old), brief(c.new), c.v) end end end
  f.count = n
  if n == 0 then root().resetLog = nil; root().resetLater = nil; dropRem(); f:Hide(); return end
  if n > #L then L[#L + 1] = "... and " .. (n - #L) .. " more." end
  f.msg:SetText(n .. " setting" .. (n == 1 and "" or "s") .. " put back to the new default:\n" .. table.concat(L, "\n"))
  f:Show(); f:Raise()
end

-- D.OnLogin is called by the core (Lazy.lua) at login, only when something needs doing
-- ---------- Default tour (5.0.741, Dev mode): every option of Mentor one at a time, to decide what a new install gets ----------
-- The switch on the card is the REAL setting, so you see it work in the game. "Use mine" makes the value you have now the default, "Keep built-in" leaves what it was. It remembers where you are.
-- Decisions go to the same place as Set default (devDefaults), so they travel with the next build in the same way.
do
  local T = {}; D.Tour = T
  local function tr() local r = root(); r.devTour = r.devTour or { done = {}, show = "open" }; r.devTour.done = r.devTour.done or {}; return r.devTour end
  local f, list, at
  local function loadAll() for _, k in ipairs(ns.Modules.Keys()) do local d = ns.Modules.Get(k); if d and d.group then pcall(ns.Load, d.group) end end end
  local function id(e) return e.mod .. "." .. (e.sp and e.sp.key or "*") end
  local function eq(a, b) return ser(a) == ser(b) end
  local function mine(e) if e.sp then return ns.Settings.Get(e.mod, e.sp.key) end return ns.Modules.Enabled(e.mod) end
  local function builtin(e) if e.sp then return e.sp.default end local d = ns.Modules.Get(e.mod); if type(ns.Modules.Default) == "function" then return ns.Modules.Default(e.mod) end return not (d and d.off) end
  local function word(e, v)
    if v == true then return "On" elseif v == false then return "Off" elseif v == nil then return "Not set" end
    if type(v) == "table" then return ("|cff%02x%02x%02xThis colour|r"):format((v[1] or 1) * 255, (v[2] or 1) * 255, (v[3] or 1) * 255) end
    if e.sp and type(e.sp.choices) == "table" then for _, c in ipairs(e.sp.choices) do if type(c) == "table" and c[1] == v then return tostring(c[2] or c[1]) end end end
    if type(v) == "number" then v = tostring(math.floor(v * 100 + .5) / 100) end
    v = tostring(v); return #v > 18 and v:sub(1, 16) .. ".." or (v == "" and "Empty" or v)
  end
  T.Word = word
  -- every option in menu order: first the feature's own on/off, then its settings
  function T.All()
    local out = {}
    for _, k in ipairs(ns.Modules.Keys()) do
      local d = ns.Modules.Get(k)
      if d and d.status == "on" then
        out[#out + 1] = { mod = k, name = d.label or k, icon = d.icon }
        for _, sp in ipairs(ns.Settings.List(k)) do out[#out + 1] = { mod = k, name = d.label or k, icon = d.icon, sp = sp } end
      end
    end
    return out
  end
  function T.List()
    local t, out = tr(), {}
    for _, e in ipairs(T.All()) do local dn = t.done[id(e)]; if t.show == "all" or (t.show == "open" and not dn) or (t.show == "diff" and not eq(mine(e), builtin(e)) and not dn) then out[#out + 1] = e end end
    return out
  end
  -- write one decision into the saved default of its area, leaving the others in it alone
  function T.Decide(e, useMine)
    local t = tr()
    local key, p = e.sp and "mod_" .. e.mod or "onoff", e.sp and ("m." .. e.mod .. "." .. e.sp.key) or ("mod." .. e.mod)
    local s = dd()[key]
    if useMine and not eq(mine(e), builtin(e)) then s = s or { _paths = {} }; s._paths = s._paths or {}; s[p] = copy(mine(e)); s._paths[p] = true; if s._skip then s._skip[p] = nil end; dd()[key] = s
    elseif s then s[p] = nil; if s._paths then s._paths[p] = nil; if next(s._paths) == nil then dd()[key] = nil end end end
    t.done[id(e)] = { useMine and "mine" or "kept", tostring(ns.version) }
  end
  function T.Counts() local all, dn, mn, t = 0, 0, 0, tr(); for _, e in ipairs(T.All()) do all = all + 1; local x = t.done[id(e)]; if x then dn = dn + 1; if x[1] == "mine" then mn = mn + 1 end end end return all, dn, mn end
  local function go(n) at = math.max(1, math.min(#list, n)); T.Paint() end
  local function redo(e) local want = e and id(e); list = T.List(); at = math.min(at or 1, math.max(1, #list)); if want then for i, x in ipairs(list) do if id(x) == want then at = i end end end end
  local function step(e, useMine)
    T.Decide(e, useMine); T.last = e
    if tr().show == "all" then at = math.min(#list, at + 1) else redo() end
    T.Paint()
  end
  function T.Paint()
    if not f then return end
    local t = tr(); local all, dn, mn = T.Counts()
    f.prog:SetText(("%d of %d decided, %d with your value"):format(dn, all, mn)); f.bar:SetWidth(math.max(1, 456 * dn / math.max(1, all)))
    for k, b in pairs(f.show) do b:SetSelected(t.show == k) end
    local e = list[at]
    for _, x in ipairs({ f.use, f.keep, f.skip, f.feat, f.prev, f.pv }) do x:SetShown(e ~= nil) end
    f.back:SetShown(T.last ~= nil); f.host:SetShown(e ~= nil); f.now:SetShown(e ~= nil)
    if not e then f.head:SetText("Nothing left here"); f.sub:SetText(t.show == "open" and "Every option is decided." or "No option in this list."); f.tip:SetText(""); f.ic:Hide(); return end
    f.ic:SetTexture(e.icon or "Interface\\Icons\\INV_Misc_Gear_01"); f.ic:Show()
    local n, i = 0, 0; for _, x in ipairs(list) do if x.mod == e.mod then n = n + 1; if x == e then i = n end end end
    f.head:SetText(e.name); f.sub:SetText(("%s   option %d of %d here,  %d of %d in the list"):format(e.sp and (e.sp.tab or "General") or "The feature itself", i, n, at, #list))
    local v = f.host.v; if not v then v = ns.View.New(f.host, 456); f.host.v = v end
    v:Begin(456); v:Columns(1)
    local sp, val = e.sp, mine(e)
    local set = function(x) if sp then ns.Settings.Set(e.mod, sp.key, x); if ns.Preview and ns.Preview.win then ns.Preview.Refresh() end else ns.Modules.SetEnabled(e.mod, x) end T.Paint() end
    local lab = sp and (sp.label or sp.key) or (e.name .. " on")
    if not sp or sp.kind == "check" then v:Check(lab, val, set, sp and sp.tip)
    elseif sp.kind == "slider" then local lo, hi = ns.SettingsUI.Range(sp); v:Slider(lab, val, lo, hi, sp.step or 1, set, sp.tip)
    elseif sp.kind == "choice" then if sp.dropdown then v:Dropdown(lab, val, sp.choices or {}, set, sp.tip) else v:Choice(lab, val, sp.choices or {}, set, sp.tip) end
    elseif sp.kind == "input" then v:Input(lab, val, set, sp.tip)
    elseif sp.kind == "color" then v:Color(lab, val, function(r, g, b) set({ r, g, b }) end, sp.tip) end
    f.host:SetHeight(math.max(24, tonumber(v:End()) or 24))
    local d = ns.Modules.Get(e.mod)
    f.tip:SetText(sp and (sp.tip or "") or (type(ns.FeatureText) == "table" and type(ns.FeatureText[e.mod]) == "table" and table.concat(ns.FeatureText[e.mod], ". ") .. "." or "Switches the whole feature on or off."))
    local bi, same = builtin(e), eq(val, builtin(e)); local dec = t.done[id(e)]
    f.now:SetText(("Yours |cffffffff%s|r     Built-in |cffffffff%s|r%s"):format(word(e, val), word(e, bi), dec and ("     |cff8fd18f" .. (dec[1] == "mine" and "yours chosen" or "built-in chosen") .. "|r") or ""))
    f.use:SetLabel(same and "Keep: " .. word(e, bi):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "") or "Use mine: " .. word(e, val):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")); f.use.primary = true; f.use.paint(f.use, f.use.hot)
    f.use:SetScript("OnClick", function() step(e, true) end)
    f.keep:SetShown(not same); f.keep:SetLabel("Built-in: " .. word(e, bi):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")); f.keep:SetScript("OnClick", function() step(e, false) end)
    f.skip:SetScript("OnClick", function() if at < #list then go(at + 1) else go(1) end end); f.prev:SetScript("OnClick", function() go(at > 1 and at - 1 or #list) end)
    f.feat:SetLabel("Rest of " .. (#e.name > 16 and e.name:sub(1, 15) .. ".." or e.name)); f.feat:SetScript("OnClick", function()
      if T.sure ~= e.mod then T.sure = e.mod; f.feat:SetLabel("Sure? Yours for all"); ns.Sched.After(4, function() if T.sure then T.sure = nil; T.Paint() end end); return end
      T.sure = nil; for _, x in ipairs(T.All()) do if x.mod == e.mod and not tr().done[id(x)] then T.Decide(x, true) end end
      local nx; for i2 = at, #list do if list[i2].mod ~= e.mod then nx = list[i2]; break end end
      redo(nx); T.Paint()
    end)
    f.pv:SetShown(d and d.preview ~= nil); f.pv:SetScript("OnClick", function() pcall(ns.Modules.Load, e.mod, true); local ok, er = pcall(d.preview); if not ok then ns.Err("preview " .. e.mod, er) end end)
    if f.pvAuto and e.mod ~= f.pvMod and d and d.preview then f.pvMod = e.mod; pcall(ns.Modules.Load, e.mod, true); pcall(d.preview) end
  end
  function T.Open()
    if not (ns.DevMode and ns.DevMode()) then return end
    ns.Load("ui"); loadAll()
    if not f then
      f = W.New({ key = "deftour", title = "Default tour", w = 476, h = 330 }); local b = f.body; T.win = f
      f.prog = W.text(b, "GameFontHighlightSmall", "text"); f.prog:SetPoint("TOPLEFT", 0, 0)
      f.track = W.fill(b, "BACKGROUND", "inset"); f.track:SetPoint("TOPLEFT", 0, -16); f.track:SetSize(456, 5); f.bar = b:CreateTexture(nil, "ARTWORK"); f.bar:SetPoint("TOPLEFT", f.track, "TOPLEFT"); f.bar:SetHeight(5); f.bar:SetColorTexture(ns.Theme.C("accent"))
      f.show = {}
      for i, c in ipairs({ { "open", "Undecided", "Options you have not decided yet." }, { "diff", "Changed", "Only undecided options where your value is not the built-in one. The quick way through." }, { "all", "All", "Every option, decided or not. Decide again to change your mind." } }) do
        local x = W.Button(b, c[2], function() tr().show = c[1]; at = 1; redo(); T.Paint() end, 84, 20); x:SetPoint("TOPLEFT", (i - 1) * 88, -28); W.Tip(x, c[2], c[3], "ANCHOR_TOP"); f.show[c[1]] = x
      end
      f.pv = W.Button(b, "Preview", nil, 70, 20); f.pv:SetPoint("TOPRIGHT", 0, -28); W.Tip(f.pv, "Preview", "Shows this feature's live preview beside the tour.", "ANCHOR_TOP")
      f.ic = b:CreateTexture(nil, "ARTWORK"); f.ic:SetSize(30, 30); f.ic:SetPoint("TOPLEFT", 0, -58); f.ic:SetTexCoord(.08, .92, .08, .92)
      f.head = W.text(b, "GameFontNormalLarge", "accent"); f.head:SetPoint("TOPLEFT", 38, -58); f.sub = W.text(b, "GameFontHighlightSmall", "dim"); f.sub:SetPoint("TOPLEFT", 38, -76)
      f.host = CreateFrame("Frame", nil, b); f.host:SetPoint("TOPLEFT", 0, -100); f.host:SetSize(456, 30)
      f.tip = W.text(b, "GameFontHighlightSmall", "text"); f.tip:SetPoint("TOPLEFT", f.host, "BOTTOMLEFT", 2, -8); f.tip:SetWidth(452); f.tip:SetJustifyH("LEFT"); f.tip:SetJustifyV("TOP"); f.tip:SetHeight(58)
      f.now = W.text(b, "GameFontHighlightSmall", "dim"); f.now:SetPoint("BOTTOMLEFT", 2, 58)
      f.use = W.Button(b, "Use mine", nil, 180, 24); f.use:SetPoint("BOTTOMLEFT", 0, 28); W.Tip(f.use, "Use mine", "The value you have now becomes the default for new installs.", "ANCHOR_TOP")
      f.keep = W.Button(b, "Built-in", nil, 180, 24); f.keep:SetPoint("LEFT", f.use, "RIGHT", 6, 0); W.Tip(f.keep, "Built-in", "New installs keep the built-in value. Your own setting is not touched.", "ANCHOR_TOP")
      f.prev = W.Button(b, "Previous", nil, 80, 20); f.prev:SetPoint("BOTTOMLEFT", 0, 0); f.skip = W.Button(b, "Skip", nil, 70, 20); f.skip:SetPoint("LEFT", f.prev, "RIGHT", 6, 0)
      f.back = W.Button(b, "Undo", function() local e = T.last; if not e then return end T.last = nil; tr().done[id(e)] = nil; T.Decide(e, false); tr().done[id(e)] = nil; redo(e); T.Paint() end, 70, 20); f.back:SetPoint("LEFT", f.skip, "RIGHT", 6, 0); W.Tip(f.back, "Undo", "Takes your last decision back.", "ANCHOR_TOP")
      f.feat = W.Button(b, "Rest", nil, 170, 20); f.feat:SetPoint("BOTTOMRIGHT", 0, 0); W.Tip(f.feat, "Rest", "Uses your value for every undecided option of this feature, and goes to the next one. Click twice.", "ANCHOR_TOP")
    end
    at = at or 1; redo(); f:Show(); f:Raise(); T.Paint()
  end
end
ns.Mark("Core/Defaults")

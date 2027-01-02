-- AddonMgr: the Addon manager, one window. Turn addons on and off for this character (the ones an addon needs come with it), save sets and apply them, see what needs a reload,
-- and measure memory when you press the button. Nothing changes until you press something; never in combat; a reload is offered, never done for you.
-- The game's enable-state call differs between versions (argument order, and what "character" means), so every combination is read once and compared with what the
-- game says about each addon; the one that agrees is used for reading AND switching, and each switch is read back.
local ns = AzerothMentor5NS
local M = {}
ns.AddonMgr = M
local S, A, W = ns.Settings, ns.Api, ns.Window
local function ca() return _G.C_AddOns end
local function call(newName, oldName, ...)
  local f = (ca() and ca()[newName]) or _G[oldName]
  if type(f) ~= "function" then return false end
  return pcall(f, ...)
end
local function say(t) if ns.Say then ns.Say(t) end end
local function strip(s) return (tostring(s or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
local function sets() AzerothMentor5DB.m = AzerothMentor5DB.m or {}; local d = AzerothMentor5DB.m.addonSets or {}; AzerothMentor5DB.m.addonSets = d; return d end
local MINE = "AzerothMentor5"
-- ---------- reading ----------
local function guid() local g = A.Safe(_G.UnitGUID, "player"); return type(g) == "string" and g or nil end
local function me() return A.Str(A.Safe(_G.UnitName, "player")) end
local KINDS = { "guid", "nil", "name" }
local function charArg(kind) if kind == "guid" then return guid() elseif kind == "name" then return me() end return nil end
local sig
local function rawState(order, n, kind)
  local f = (order == "new" and ca() and ca().GetAddOnEnableState) or (order == "old" and _G.GetAddOnEnableState)
  if type(f) ~= "function" then return nil end
  local arg = charArg(kind); if kind == "guid" and not arg then return nil end
  local ok, v
  if order == "new" then ok, v = pcall(f, n, arg) else ok, v = pcall(f, arg, n) end
  if ok and type(v) == "number" then return v end
end
local function calibrate(list)
  local best, bestScore = false, -1
  for _, order in ipairs({ "new", "old" }) do
    for _, kind in ipairs(KINDS) do
      local agree, total = 0, 0
      for _, e in ipairs(list) do
        if not e.blizz then
          local s = rawState(order, e.name, kind)
          if s == nil then total = -1; break end
          total = total + 1
          if (s ~= 0) == (e.loaded or e.reason ~= "DISABLED") then agree = agree + 1 end
        end
      end
      if total > 0 and agree / total > .9 and agree > bestScore then best, bestScore = { order = order, kind = kind }, agree end
    end
  end
  sig = best; M.sigText = sig and (sig.order .. "/" .. sig.kind) or "reason only"
end
-- account-wide view (no character): 0 off for all, 1 on for some, 2 on for everyone
local function accountState(n)
  local f = ca() and ca().GetAddOnEnableState
  if type(f) == "function" then local ok, v = pcall(f, n, nil); if ok and type(v) == "number" then return v end end
  local g = _G.GetAddOnEnableState
  if type(g) == "function" then local ok, v = pcall(g, nil, n); if ok and type(v) == "number" then return v end end
end
local function scopeAll() return AzerothMentor5DB.m and AzerothMentor5DB.m.addonView and AzerothMentor5DB.m.addonView.scope == "all" end
function M.Scope() return scopeAll() and "all" or "char" end
M.pend = {}   -- what you switched this session: shown until the game itself reports it, so a re-read can never flip a switch back
local function stateOf(e)
  if M.pend[e.name] ~= nil and not scopeAll() then local p = M.pend[e.name]; if not sig then return p and 2 or 0 end local s = rawState(sig.order, e.name, sig.kind); if s == nil or (s ~= 0) ~= p then return p and 2 or 0 end M.pend[e.name] = nil end
  if scopeAll() then local a = accountState(e.name); if a then return a end end
  if sig then local s = rawState(sig.order, e.name, sig.kind); if s then return s end end
  return e.reason == "DISABLED" and 0 or 2
end
local function depsOf(i)
  local r = { call("GetAddOnDependencies", "GetAddOnDependencies", i) }
  local out = {}
  if not r[1] then return out end
  if type(r[2]) == "table" then for _, n in ipairs(r[2]) do out[#out + 1] = n end else for k = 2, #r do if type(r[k]) == "string" then out[#out + 1] = r[k] end end end
  return out
end
-- every addon: { name, title, on, loaded, lod, reason, blizz, deps = {names}, usedBy = {names}, mem }
function M.Read()
  local ok, n = call("GetNumAddOns", "GetNumAddOns"); n = ok and tonumber(n) or 0
  local list, by = {}, {}
  for i = 1, n do
    local ok2, a, b, c, d, e = call("GetAddOnInfo", "GetAddOnInfo", i)
    local an = type(a) == "table" and a.name or a; if type(an) == "string" and an:find("^AM5ChatSlot%d") then ok2 = false end      -- the chat's empty reply slots are not add-ons to manage
    local name, title, reason
    if ok2 and type(a) == "table" then name, title, reason = a.name, a.title, a.reason elseif ok2 and type(a) == "string" then name, title, reason = a, b, e end
    if name then
      local lok, lv = call("IsAddOnLoaded", "IsAddOnLoaded", name)
      local dok, dv = call("IsAddOnLoadOnDemand", "IsAddOnLoadOnDemand", name)
      local ex = ca() and ca().GetAddOnMetadata or _G.GetAddOnMetadata
      local function md(k) if type(ex) ~= "function" then return nil end local okm, v = pcall(ex, name, k); if okm and type(v) == "string" and v ~= "" then return strip(v) end end
      local en = { name = name, author = md("Author"), version = md("Version"), notes = md("Notes"), icon = md("IconTexture"), atlas = md("IconAtlas"), outdated = (reason == "INTERFACE_VERSION"), title = strip(title ~= "" and title or name), reason = reason, loaded = lok and (lv == true or lv == 1) or false, lod = dok and (dv == true or dv == 1) or false,
        blizz = name:find("^Blizzard_") ~= nil, deps = depsOf(i), usedBy = {} }
      list[#list + 1] = en; by[name] = en
    end
  end
  calibrate(list)
  for _, e in ipairs(list) do e.state = stateOf(e); e.on = e.state ~= 0 end
  for _, e in ipairs(list) do for _, d in ipairs(e.deps) do local t = by[d]; if t then t.usedBy[#t.usedBy + 1] = e.name end end end
  return list, by
end
-- ---------- switching ----------
M.switchLog = {}
local function logSwitch(t) local L = M.switchLog; L[#L + 1] = t; if #L > 40 then table.remove(L, 1) end end
local function setEnabled(n, on)
  local f = (ca() and (on and ca().EnableAddOn or ca().DisableAddOn)) or (on and _G.EnableAddOn or _G.DisableAddOn)
  if type(f) ~= "function" then logSwitch(n .. ": no Enable/DisableAddOn function"); return false end
  if scopeAll() then   -- every character: no character argument at all
    pcall(f, n); pcall(f, nil, n); pcall(f, n, nil)
    local a = accountState(n)
    local ag = (a == nil) or ((a ~= 0) == on)
    if ag then M.pend[n] = on end
    logSwitch(("%s -> %s: %s for all characters"):format(n, on and "on" or "off", ag and "ok" or "the game did not change it"))
    return ag
  end
  local order = {}
  if sig then order[1] = sig.kind end
  for _, k in ipairs(KINDS) do if k ~= (sig and sig.kind) then order[#order + 1] = k end end
  for _, k in ipairs(order) do
    local arg = charArg(k)
    if not (k == "guid" and not arg) then
      local ok = pcall(f, n, arg); if not ok and k == "nil" then ok = pcall(f, arg, n) end
      local ag = true
      if sig then local s = rawState(sig.order, n, sig.kind); if s ~= nil then ag = (s ~= 0) == on end end
      if ok and ag then M.pend[n] = on; logSwitch(("%s -> %s: ok via %s"):format(n, on and "on" or "off", k)); return true end
    end
  end
  logSwitch(("%s -> %s: the game did not change it"):format(n, on and "on" or "off"))
  return false
end
function M.SwitchReport()
  local L = { "Addon switching: read/write mode = " .. tostring(M.sigText or "not calibrated yet") .. "   scope = " .. M.Scope(), "GUID available: " .. tostring(guid() ~= nil) .. "   C_AddOns: " .. tostring(ca() and true or false), "" }
  for _, t in ipairs(M.switchLog) do L[#L + 1] = t end
  if #M.switchLog == 0 then L[#L + 1] = "(nothing switched yet this session)" end
  return table.concat(L, "\n")
end
local function turnOn(by, name, changed, seen)
  seen = seen or {}; if seen[name] then return end seen[name] = true
  local e = by[name]; if not e then return end
  for _, d in ipairs(e.deps) do turnOn(by, d, changed, seen) end
  if not e.on and setEnabled(name, true) then e.on, e.state = true, 2; changed[#changed + 1] = name end
end
local function turnOff(by, name, changed, seen)
  seen = seen or {}; if seen[name] then return end seen[name] = true
  local e = by[name]; if not e or name == MINE then return end
  for _, u in ipairs(e.usedBy) do if by[u] and by[u].on then turnOff(by, u, changed, seen) end end
  if e.on and setEnabled(name, false) then e.on, e.state = false, 0; changed[#changed + 1] = name end
end
local function blocked(what) if A.InCombat() then say("Cannot " .. what .. " in combat."); return true end return false end
local arm
-- click on an addon: on -> off (asking first when others need it), off -> on (with what it needs)
function M.Toggle(by, name)
  if blocked("change addons") then return end
  local e = by[name]; if not e or name == MINE then return end
  local changed = {}
  if e.on then
    local deps = {}; for _, u in ipairs(e.usedBy) do if by[u] and by[u].on then deps[#deps + 1] = by[u].title end end
    if #deps > 0 and S.Get("addons", "warn") ~= false and arm ~= name then arm = name; M.Msg(("%s is needed by %s. Click again to turn them all off."):format(e.title, table.concat(deps, ", "))); return end
    arm = nil; turnOff(by, name, changed)
  else arm = nil; turnOn(by, name, changed) end
  M.Msg(#changed > 0 and ("%d addon%s changed. They take effect after a reload."):format(#changed, #changed == 1 and "" or "s") or "Nothing changed.")
end
-- put every switch back to what is running now
function M.Undo(l)
  if blocked("change addons") then return end
  local n = 0; for _, e in ipairs(l) do if not e.blizz and not e.lod and e.on ~= e.loaded and setEnabled(e.name, e.loaded) then e.on, e.state = e.loaded, e.loaded and 2 or 0; n = n + 1 end end
  arm = nil; M.Msg(n > 0 and ("%d addon%s put back. No reload needed."):format(n, n == 1 and "" or "s") or "Nothing to undo.")
end
-- a whole section: any on -> all off (asks first), none on -> all on. Mentor's own section is left alone.
function M.ToggleSuite(l, by, key)
  if blocked("change addons") then return end
  if key == MINE or key == "~blizz" then M.Msg("This section is not switched as a whole."); return end
  for _, g in ipairs(M.Suites(l, by)) do if g.key == key then
    local on = 0; for _, e in ipairs(g.items) do if e.on then on = on + 1 end end
    if on > 0 and arm ~= "suite:" .. key then arm = "suite:" .. key; M.Msg(("Click again to turn off all %d in %s."):format(on, g.label)); return end
    arm = nil; local changed = {}
    for _, e in ipairs(g.items) do if on > 0 then turnOff(by, e.name, changed) else turnOn(by, e.name, changed) end end
    M.Msg(("%d addon%s changed. They take effect after a reload."):format(#changed, #changed == 1 and "" or "s")); return
  end end
end
function M.Reload() if blocked("reload") then return end if _G.C_UI and C_UI.Reload then C_UI.Reload() elseif _G.ReloadUI then _G.ReloadUI() end end
-- addons whose state will change at the next reload
function M.Pending(list) local n = 0; for _, e in ipairs(list) do if not e.blizz and not e.lod and e.on ~= e.loaded then n = n + 1 end end return n end
-- ---------- sets ----------
function M.SetNames() local t = {}; for k in pairs(sets()) do t[#t + 1] = k end table.sort(t, function(a, b) return a:lower() < b:lower() end) return t end
function M.SaveSet(name, list)
  name = (name or ""):gsub("^%s+", ""):gsub("%s+$", ""); if name == "" then M.Msg("Type a name for the set first."); return false end
  local on = {}; for _, e in ipairs(list) do if e.on and not e.blizz and e.name ~= MINE then on[#on + 1] = e.name end end
  sets()[name] = on; M.Msg(("Saved \"%s\" with %d addons."):format(name, #on)); return true
end
function M.DeleteSet(name) sets()[name] = nil end
function M.ApplySet(name, list, by, quiet)
  if blocked("apply a set") then return 0 end
  local s = sets()[name]; if not s then return 0 end
  local want, changed = {}, {}
  for _, n in ipairs(s) do want[n] = true end
  for _, e in ipairs(list) do if not e.blizz and want[e.name] then turnOn(by, e.name, changed) end end
  for _, e in ipairs(list) do
    if not e.blizz and e.name ~= MINE and not want[e.name] and e.on then
      local needed = false; for _, u in ipairs(e.usedBy) do if want[u] then needed = true end end
      if not needed and setEnabled(e.name, false) then e.on, e.state = false, 0; changed[#changed + 1] = e.name end
    end
  end
  if not quiet then M.Msg(("Set \"%s\" applied: %d change%s. They take effect after a reload."):format(name, #changed, #changed == 1 and "" or "s")) end; return #changed
end

-- ---------- spec profiles: a set tied to a talent tree or spec, or to this character ----------
-- Applied at login and when you switch spec (only when you turn "Apply the matching set" on); the addons change at once and take effect after a reload. Never in combat.
local function specStore() AzerothMentor5DB.m = AzerothMentor5DB.m or {}; local d = AzerothMentor5DB.m.addonSpecs or {}; AzerothMentor5DB.m.addonSpecs = d; return d end
local function classToken() local _, c = A.Safe(_G.UnitClass, "player"); return type(c) == "string" and c or "?" end
local function charKey() return "char:" .. (me() or "?") end
local function tabInfo(i)
  if not _G.GetTalentTabInfo then return nil end
  local ok, a, b, c, d, e = pcall(_G.GetTalentTabInfo, i)
  if not ok then return nil end
  if type(a) == "number" then return b, d, e end   -- (id, name, description, icon, points)
  return a, b, c                                  -- (name, icon, points)
end
function M.SpecList()
  local out, cls = {}, classToken()
  if _G.GetNumSpecializations and _G.GetSpecializationInfo then
    local ok, n = pcall(_G.GetNumSpecializations)
    for i = 1, ok and tonumber(n) or 0 do
      local ok2, _, name, _, icon = pcall(_G.GetSpecializationInfo, i)
      if ok2 and name then out[#out + 1] = { key = cls .. ":" .. i, name = name, icon = icon } end
    end
  elseif _G.GetNumTalentTabs then
    local ok, n = pcall(_G.GetNumTalentTabs)
    for i = 1, ok and tonumber(n) or 0 do
      local name, icon = tabInfo(i)
      if name then out[#out + 1] = { key = cls .. ":tree" .. i, name = name, icon = icon } end
    end
  end
  return out
end
function M.CurrentSpec()
  local cls = classToken()
  if _G.GetSpecialization then local ok, i = pcall(_G.GetSpecialization); if ok and tonumber(i) then return cls .. ":" .. i end end
  if _G.GetNumTalentTabs then
    local best, bi = 0, nil
    local ok, n = pcall(_G.GetNumTalentTabs)
    for i = 1, ok and tonumber(n) or 0 do local _, _, pts = tabInfo(i); if tonumber(pts) and pts > best then best, bi = pts, i end end
    if bi then return cls .. ":tree" .. bi end
  end
  return cls .. ":none"
end
function M.Assigned(key) return specStore()[key] end
function M.Assign(key, name) specStore()[key] = name end
function M.ProfileForNow() local a = specStore(); local n = a[M.CurrentSpec()] or a[charKey()]; if n and sets()[n] then return n end end
function M.AutoApply(why)
  if S.Get("addons", "autoApply") ~= true or A.InCombat() then return end
  local name = M.ProfileForNow(); if not name then return end
  local l, b = M.Read()
  local n = M.ApplySet(name, l, b, true)
  if n > 0 then say(("Addon set \"%s\" applied (%s): %d change%s. Press Reload in the Addon manager to finish."):format(name, why or "spec", n, n == 1 and "" or "s")) end
end
local token = 0
local function onSpec() token = token + 1; local mine = token; ns.Sched.After(2, function() if mine == token then M.AutoApply("spec change") end end) end
function M.OnLogin()
  if next(specStore()) == nil then return end
  ns.Ev.On("ACTIVE_TALENT_GROUP_CHANGED", "addons", onSpec)
  ns.Ev.On("PLAYER_SPECIALIZATION_CHANGED", "addons", function(_, unit) if unit == nil or unit == "player" then onSpec() end end)
  ns.Sched.After(1, function() M.AutoApply("login") end)
end

-- the small window that ties a set to each spec
local pwin
function M.PaintProfiles()
  local f = pwin; if not (f and f:IsShown()) then return end
  local names = M.SetNames()
  local cur = M.CurrentSpec()
  local rows = {}
  for _, sp in ipairs(M.SpecList()) do rows[#rows + 1] = { key = sp.key, label = sp.name, icon = sp.icon, hint = "Applied when this spec is active." } end
  rows[#rows + 1] = { key = charKey(), label = "This character", hint = "Applied at login when the current spec has no set of its own." }
  for i = 1, 6 do
    local r, d = f.rows[i], rows[i]
    if d then
      r.d = d; r:Show(); W.Dress(r, { i = i, edge = M.Assigned(d.key) and { .4, .9, .5 } or { .42, .44, .5 }, glow = d.key == cur and { .4, .9, .5 } or nil }); r.ic:SetTexture(d.icon or "Interface\\Icons\\INV_Misc_Gear_01")
      r.nm:SetText(d.label .. (d.key == cur and "  |cff66dd66(now)|r" or ""))
      local now = M.Assigned(d.key); r.val:SetText(now and (sets()[now] and now or (now .. " (deleted)")) or "|cff9a9a9anone|r")
    else r.d = nil; r:Hide() end
  end
  f.empty:SetShown(#names == 0)
end
function M.OpenProfiles()
  if not pwin then
    local f = W.New({ key = "addonspecs", title = "Addon sets per spec", w = 400, h = 60 + 6 * 26 + 90 }); pwin = f; f.rows = {}
    f.head = f.body:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); f.head:SetPoint("TOPLEFT", 2, 0); f.head:SetWidth(380); f.head:SetJustifyH("LEFT")
    f.head:SetText("Click a row to step through your sets, right-click to clear it.")
    for i = 1, 6 do
      local r = CreateFrame("Button", nil, f.body); r:SetHeight(24); r:SetPoint("TOPLEFT", 0, -20 - (i - 1) * 26); r:SetPoint("RIGHT", f.body, "RIGHT", 0, 0)
      r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
      r.hl = r:CreateTexture(nil, "HIGHLIGHT"); r.hl:SetAllPoints(); r.hl:SetColorTexture(1, 1, 1, .07)
      r.ic = r:CreateTexture(nil, "ARTWORK"); r.ic:SetSize(18, 18); r.ic:SetPoint("LEFT", 7, 0)
      r.nm = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); r.nm:SetPoint("LEFT", 31, 0); r.nm:SetWidth(168); r.nm:SetJustifyH("LEFT"); r.nm:SetWordWrap(false)
      r.val = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); r.val:SetPoint("LEFT", 204, 0); r.val:SetWidth(170); r.val:SetJustifyH("LEFT"); r.val:SetWordWrap(false)
      r:SetScript("OnClick", function(s, b)
        local d = s.d; if not d then return end
        if b == "RightButton" then M.Assign(d.key, nil)
        else
          local names = M.SetNames(); if #names == 0 then return end
          local now, idx = M.Assigned(d.key), 0
          for k, n in ipairs(names) do if n == now then idx = k end end
          idx = idx + 1; M.Assign(d.key, idx <= #names and names[idx] or nil)
        end
        M.PaintProfiles()
      end)
      r:SetScript("OnEnter", function(s) if GameTooltip and s.d then GameTooltip:SetOwner(s, "ANCHOR_RIGHT"); GameTooltip:SetText(s.d.label, 1, 1, 1); GameTooltip:AddLine(s.d.hint, .8, .8, .8, true); GameTooltip:AddLine("Click: next set. Right-click: none.", .4, 1, .4); GameTooltip:Show() end end)
      r:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
      f.rows[i] = r
    end
    f.empty = f.body:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); f.empty:SetPoint("TOPLEFT", 4, -20 - 6 * 26); f.empty:SetText("No sets yet. Save one in the Addon manager first.")
    f.auto = W.Button(f.body, "", function() S.Set("addons", "autoApply", not (S.Get("addons", "autoApply") == true)); f.paintAuto() end, 140, 22); f.auto:SetPoint("BOTTOMLEFT", 0, 4)
    f.paintAuto = function() f.auto:SetLabel((S.Get("addons", "autoApply") == true and "On   " or "Off  ") .. "Auto-apply") end
    W.Tip(f.auto, "Apply the matching set", "Off by default. On: Mentor switches your addons to the set for your spec (or this character) at login and when you change spec. You still press Reload yourself, and nothing happens in a fight. Takes effect from the next login.", "ANCHOR_TOP")
    f:HookScript("OnShow", function() f.paintAuto(); M.PaintProfiles() end)
  end
  pwin:Show(); pwin:Raise(); M.PaintProfiles()
end

-- ---------- memory (only when you ask) ----------
function M.Measure(list)
  if blocked("measure memory") then return end
  if _G.UpdateAddOnMemoryUsage then pcall(_G.UpdateAddOnMemoryUsage) end
  for _, e in ipairs(list) do local v = _G.GetAddOnMemoryUsage and A.Safe(_G.GetAddOnMemoryUsage, e.name); e.mem = type(v) == "number" and v or nil end
  M.memo = {}; for _, e in ipairs(list) do M.memo[e.name] = e.mem end
end

-- ---------- CPU: the game's addon profiler, read only when you press Read CPU (never while you fight) ----------
local KEYS = { cur = "RecentAverageTime", avg = "SessionAverageTime", peak = "PeakTime" }
function M.HasProfiler() local P, E = _G.C_AddOnProfiler, _G.Enum and _G.Enum.AddOnProfilerMetric; return (P and P.GetAddOnMetric and E and E.RecentAverageTime) and true or false end
local function metric(n, key)
  local P, E = _G.C_AddOnProfiler, _G.Enum and _G.Enum.AddOnProfilerMetric
  if not (P and P.GetAddOnMetric and E and E[KEYS[key]]) then return nil end
  local ok, v = pcall(P.GetAddOnMetric, n, E[KEYS[key]])
  if ok and type(v) == "number" then return v end
end
local FRAME_MS = 1000 / 60   -- one frame at 60 fps: "% of a frame" is measured against this so every addon is on one scale
function M.ReadCPU(l, quiet)
  if quiet and (A.InCombat() or not M.HasProfiler()) then return end
  if blocked("read CPU") then return end
  if not M.HasProfiler() then M.Msg("This game has no addon profiler, so there are no CPU numbers."); return end
  M.cpu = {}
  local total = 0
  for _, e in ipairs(l) do
    local c = metric(e.name, "cur"); local a = metric(e.name, "avg"); local pk = metric(e.name, "peak")
    if c or a then M.cpu[e.name] = { cur = c, avg = a, peak = pk }; total = total + (c or 0) end
  end
  M.cpuTotal = total
  if quiet then return end
  M.Msg(("CPU read: all addons together %.2f ms per frame (%.1f%% of a frame at 60 fps)."):format(total, total / FRAME_MS * 100))
end
local vstore
-- CPU as a share of one frame (or milliseconds when "CPU: ms" is chosen); red at 1 ms or more per frame, yellow from 0.3 ms (the 4.6 thresholds)
local function cpuFmt(cur)
  local c = { cur = cur }
  local col = (c.cur >= 1 and "|cffff6666") or (c.cur >= .3 and "|cffffcc33") or ""
  local t
  if vstore().cpuMs then t = (c.cur >= 100 and "%.0f ms" or c.cur >= 10 and "%.1f ms" or "%.2f ms"):format(c.cur)
  else local p = c.cur / FRAME_MS * 100; t = (p >= 10 and "%.1f%%" or "%.2f%%"):format(p) end
  return col .. t .. (col ~= "" and "|r" or "")
end
local function cpuText(n) local c = M.cpu and M.cpu[n]; if not (c and c.cur) then return "" end return cpuFmt(c.cur) end
local function memFmt(m) return m and (m >= 1024 and ("%.1f MB"):format(m / 1024) or ("%d KB"):format(m)) or "" end

-- ---------- sections: an addon belongs to the shortest other addon whose name starts its own, else to the addon it needs ----------
function M.Suites(l, byName)
  local names = {}
  for _, e in ipairs(l) do if not e.blizz then names[#names + 1] = e.name end end
  table.sort(names, function(a, b) return #a < #b or (#a == #b and a < b) end)
  local rootOf = {}
  for _, e in ipairs(l) do
    if not e.blizz then
      for _, n in ipairs(names) do
        if n ~= e.name and #n >= 4 and e.name:sub(1, #n) == n then rootOf[e.name] = n; break end
        if #n >= #e.name then break end
      end
      if not rootOf[e.name] then for _, dn in ipairs(e.deps) do if byName[dn] and not byName[dn].blizz and dn ~= e.name then rootOf[e.name] = rootOf[dn] or dn; break end end end
    end
  end
  local groups, order = {}, {}
  local function grp(k, label) local g = groups[k]; if not g then g = { key = k, label = label, items = {} }; groups[k] = g; order[#order + 1] = g end return g end
  for _, e in ipairs(l) do
    local r = rootOf[e.name]
    if e.blizz then local g = grp("~blizz", "Blizzard addons"); g.items[#g.items + 1] = e
    elseif r then local g = grp(r, byName[r] and byName[r].title or r); g.items[#g.items + 1] = e
    else e.solo = true end
  end
  for _, g in ipairs(order) do local rt = byName[g.key]; if rt and not rt.blizz then table.insert(g.items, 1, rt); rt.root = true end end
  local other
  for _, e in ipairs(l) do if e.solo and not groups[e.name] and not e.blizz then other = other or grp("~other", "Other addons"); other.items[#other.items + 1] = e end end
  return order
end
-- addons that raised Lua errors (from the Mentor error catcher, when it has them)
function M.ErrorSet(l)
  local set = {}
  local E = ns.errors
  if type(E) == "table" then
    for _, line in ipairs(E) do
      local txt = tostring(type(line) == "table" and (line.msg or line.text or line[1]) or line)
      local nm = txt:match("AddOns[/\\]([^/\\]+)[/\\]")
      if nm then set[nm] = (set[nm] or 0) + 1 end
    end
  end
  return set
end
local KIND = {
  INTERFACE_VERSION = "Made for a different game version. It may still work, or it may not start.",
  MISSING_DEPENDENCIES = "It needs another addon that is not installed.", DEP_MISSING = "It needs another addon that is missing.",
  DEP_DISABLED = "It needs another addon that is switched off.", DEP_CORRUPT = "An addon it needs looks damaged.",
  DEP_INCOMPATIBLE = "An addon it needs does not work with this game version.", DEP_INTERFACE_VERSION = "An addon it needs was made for a different game version.",
  BANNED = "The game will not load this addon.", INSECURE = "The game marked this addon as insecure.", CORRUPT = "This addon's files look damaged.",
}
function M.KindNote(e) return e and e.reason and KIND[e.reason] or nil end
function M.Report()
  local l = M.Read()
  if _G.UpdateAddOnMemoryUsage and not A.InCombat() then pcall(_G.UpdateAddOnMemoryUsage) end
  local L, fps = {}, _G.GetFramerate and select(2, pcall(_G.GetFramerate))
  local function add(t) L[#L + 1] = t end
  local function f1(v) return type(v) == "number" and ("%.2f"):format(v) or "-" end
  add("=== Addon manager report ===")
  add(("Mentor %s | profiler=%s | fps=%s | combat=%s | addons=%d"):format(tostring(ns.version or "?"), tostring(M.HasProfiler()), type(fps) == "number" and ("%.0f"):format(fps) or "-", tostring(A.InCombat()), #l))
  add(M.HistoryText())
  add("Frame times are milliseconds. Worst = the slowest single frame since the game started. Over 50 you notice a stutter.")
  add("")
  local rows = {}
  for _, e in ipairs(l) do if e.loaded or e.on then e.cur, e.avg, e.peak = metric(e.name, "cur"), metric(e.name, "avg"), metric(e.name, "peak"); rows[#rows + 1] = e end end
  table.sort(rows, function(a, b) local x, y = a.peak or 0, b.peak or 0; if x ~= y then return x > y end return (a.avg or 0) > (b.avg or 0) end)
  add("--- loaded addons, worst frame first ---"); add("name | now ms | avg ms | worst ms | mem KB | version")
  for _, e in ipairs(rows) do
    local mem = _G.GetAddOnMemoryUsage and select(2, pcall(_G.GetAddOnMemoryUsage, e.name))
    add(("%s | %s | %s | %s | %s | %s"):format(e.name, f1(e.cur), f1(e.avg), f1(e.peak), type(mem) == "number" and ("%d"):format(mem) or "-", tostring(e.version or "-")))
  end
  add("")
  local off, old, bad = {}, {}, {}
  for _, e in ipairs(l) do if not e.blizz then
    if not e.on then off[#off + 1] = e.name end
    if e.outdated then old[#old + 1] = e.name end
    if e.reason and e.reason ~= "" and not e.outdated and not e.on then bad[#bad + 1] = e.name .. "=" .. tostring(e.reason) end
  end end
  add("switched off: " .. (#off > 0 and table.concat(off, ", ") or "none")); add("out of date: " .. (#old > 0 and table.concat(old, ", ") or "none"))
  if #bad > 0 then add("could not load: " .. table.concat(bad, ", ")) end
  local es = M.ErrorSet(l); local el = {}; for k, v in pairs(es) do el[#el + 1] = k .. " x" .. v end; table.sort(el)
  add("Lua errors by addon: " .. (#el > 0 and table.concat(el, ", ") or "none"))
  if type(ns.errors) == "table" and #ns.errors > 0 then add("--- the errors, newest last ---"); for i = math.max(1, #ns.errors - 15), #ns.errors do add(tostring(ns.errors[i])) end end
  if type(ns.Slow) == "table" and #ns.Slow > 0 then add("--- slow timed jobs (over 100 ms), newest last ---"); for i = 1, #ns.Slow do add(ns.Slow[i]) end end
  add(""); add(M.SwitchReport())
  local text = table.concat(L, "\n")
  if ns.TestWin and ns.TestWin.Copy then ns.TestWin.Copy(text) end
  return text
end

-- ---------- the window ----------
vstore = function() AzerothMentor5DB.m = AzerothMentor5DB.m or {}; local d = AzerothMentor5DB.m.addonView or {}; AzerothMentor5DB.m.addonView = d; d.fold = d.fold or {}; return d end
local win, view = nil, { filter = "all", query = "", off = 0 }
local ROWS, RH, TOP = 15, 22, 170      -- TOP: where the list starts (the banner, the filters, the view row and the column names are above it)
local function rowH() return vstore().rows == "big" and 30 or 22 end
local FILTERS = { { "all", "All" }, { "on", "On" }, { "off", "Off" }, { "pending", "Changed" }, { "lod", "On demand" }, { "outdate", "Out of date" }, { "errors", "Problems" } }
local list, by = {}, {}
function M.Msg(t) if win and win.status then win.status:SetText(t) end M.Paint() end
local function statusText(e)
  if e.name == MINE then return "|cff9a9a9aAzeroth Mentor 5|r" end
  if e.reason == "INTERFACE_VERSION" then return "|cffffa040Out of date|r" end
  if e.on and e.loaded then return "|cff60e070Loaded|r" end
  if e.on and e.lod then return "|cff9a9a9aOn demand|r" end
  if e.on and not e.loaded then return "|cffffd100On after reload|r" end
  if not e.on and e.loaded then return "|cffffd100Off after reload|r" end
  return "|cff9a9a9aOff|r"
end
local function matches(e, q, f)
  if e.blizz and not vstore().blizz then return false end
  if q ~= "" and not (e.title:lower():find(q, 1, true) or e.name:lower():find(q, 1, true) or (e.author and e.author:lower():find(q, 1, true))) then return false end
  if f == "all" then return true end
  if f == "on" then return e.on end
  if f == "off" then return not e.on end
  if f == "pending" then return not e.lod and e.on ~= e.loaded end
  if f == "lod" then return e.lod end
  if f == "outdate" then return e.outdated end
  if f == "errors" then return (M.errSet and M.errSet[e.name]) or (e.on and not e.loaded and not e.lod and e.reason ~= nil and e.reason ~= "") or false end
  return true
end
function M.Rank(e) if M.errSet and M.errSet[e.name] then return 1 elseif not e.lod and e.on ~= e.loaded then return 2 elseif e.outdated then return 3 elseif e.on then return 4 end return 5 end
local function sorter(a, b)
  local sk = view.sort
  if sk == "cpu" and M.cpu then local x, y = M.cpu[a.name] and M.cpu[a.name].cur or -1, M.cpu[b.name] and M.cpu[b.name].cur or -1; if x ~= y then return x > y end
  elseif sk == "mem" and M.memo then local x, y = M.memo[a.name] or -1, M.memo[b.name] or -1; if x ~= y then return x > y end
  elseif sk == "state" then local x, y = M.Rank(a), M.Rank(b); if x ~= y then return x < y end
  elseif a.on ~= b.on then return a.on end
  return a.title:lower() < b.title:lower()
end
-- the rows on screen: addons, or (with sections) a header row then that section's addons unless it is folded
function M.View()
  local q, out, f = (view.query or ""):lower(), {}, view.filter
  local flat = {}
  for _, e in ipairs(list) do if matches(e, q, f) then flat[#flat + 1] = e end end
  if vstore().group == false then table.sort(flat, sorter); return flat end
  local keep = {}; for _, e in ipairs(flat) do keep[e] = true end
  local groups = M.Suites(list, by)
  for _, g in ipairs(groups) do
    local items = {}; for _, e in ipairs(g.items) do if keep[e] then items[#items + 1] = e end end
    if #items > 0 then
      table.sort(items, sorter)
      local on, mm, cc, hm, hc = 0, 0, 0, false, false
      for _, e in ipairs(items) do if e.on then on = on + 1 end local m = M.memo and M.memo[e.name]; if m then mm = mm + m; hm = true end local c = M.cpu and M.cpu[e.name]; if c and c.cur then cc = cc + c.cur; hc = true end end
      local folded = vstore().fold[g.key] and q == ""
      out[#out + 1] = { hdr = true, key = g.key, label = g.label, n = #items, on = on, folded = folded, mem = hm and mm or nil, cpu = hc and cc or nil }
      if not folded then for _, e in ipairs(items) do out[#out + 1] = e end end
    end
  end
  return out
end
local GREEN, GOLD, RED, GREY = { .4, .9, .5 }, { 1, .8, .25 }, { 1, .42, .4 }, { .42, .44, .5 }
local function paintSwitch(r, on, part)      -- the switch at the right of a line: on, off, or (a section) partly on
  local c = on and (part and GOLD or GREEN) or GREY
  r.trk:SetColorTexture(c[1] * .55, c[2] * .55, c[3] * .55, 1); r.knob:SetColorTexture(on and 1 or .7, on and 1 or .71, on and 1 or .74, 1)
  r.knob:ClearAllPoints(); r.knob:SetPoint("CENTER", r.trk, "CENTER", part and 0 or on and 7 or -7, 0)
end
function M.Paint()
  local f = win; if not (f and f:IsShown()) then return end
  local v = M.View(); local n = #v; local st = vstore()
  view.off = math.max(0, math.min(view.off, math.max(0, n - ROWS)))
  -- how many each filter holds
  local cnt = {}; for _, fl in ipairs(FILTERS) do cnt[fl[1]] = 0; for _, e in ipairs(list) do if matches(e, "", fl[1]) then cnt[fl[1]] = cnt[fl[1]] + 1 end end end
  for _, b in ipairs(f.filterBtns) do b:SetLabel(b.word .. " |cff9aa0ae" .. cnt[b.key] .. "|r"); b:SetSelected(b.key == view.filter); b:SetAlpha((cnt[b.key] > 0 or b.key == view.filter) and 1 or .5) end
  local pend, mem = M.Pending(list), 0; local anyMem; local topM, topC = 1, .0001
  for _, e in ipairs(list) do local m = M.memo and M.memo[e.name]; if m then mem = mem + m; anyMem = true; topM = math.max(topM, m) end local c = M.cpu and M.cpu[e.name]; if c and c.cur then topC = math.max(topC, c.cur) end end
  local function go(k) return function() view.filter = view.filter == k and "all" or k; view.off = 0; M.Paint() end end
  W.Banner(f, { icon = "Interface\\Icons\\INV_Misc_Gear_01", tint = pend > 0 and GOLD or { .45, .75, 1 }, a = cnt.on .. " on", b = pend > 0 and "Reload to finish" or "of " .. cnt.all .. " addons", bar = cnt.all > 0 and cnt.on / cnt.all or 0,
    barl = scopeAll() and "All characters" or "This character", barr = (M.cpuTotal and ("CPU " .. cpuFmt(M.cpuTotal)) or "") .. (anyMem and ("   " .. memFmt(mem)) or ""),
    chips = { { "Changed", pend, GOLD, { "Changed", "Switched, and waiting for a reload. Click to see them." }, go("pending") }, { "Problems", cnt.errors, cnt.errors > 0 and RED or GREEN, { "Problems", "Addons that raised errors or could not load. Click to see them." }, go("errors") },
      { "Old", cnt.outdate, cnt.outdate > 0 and GOLD or GREEN, { "Out of date", "Made for another game version. They may still work. Click to see them." }, go("outdate") } } })
  for i = 1, ROWS do
    local r, e = f.rows[i], v[view.off + i]
    if e and e.hdr then
      r.e = nil; r.h = e; r:Show(); r.ico:Hide(); r.st:SetText(("|cff9aa0ae%d of %d on|r"):format(e.on, e.n)); r.mem:SetText(memFmt(e.mem)); r.cpu:SetText(e.cpu and cpuFmt(e.cpu) or "")
      r.name:ClearAllPoints(); r.name:SetPoint("LEFT", 9, 0); r.name:SetText(("|cffffd100%s  %s|r"):format(e.folded and "+" or "-", e.label)); W.Dress(r, { head = true, rgb = { 1, .82, .3 } })
      local sw = e.key ~= MINE and e.key ~= "~blizz"; r.sw:SetShown(sw); if sw then paintSwitch(r, e.on > 0, e.on > 0 and e.on < e.n) end
    elseif e then
      r.h = nil; r.e = e; r:Show()
      local err = M.errSet and M.errSet[e.name]; local wait = not e.lod and e.on ~= e.loaded
      r.ico:Show(); r.ico:SetTexCoord(0, 1, 0, 1)
      if e.atlas and r.ico.SetAtlas and not e.icon then r.ico:SetAtlas(e.atlas) else r.ico:SetTexture(tonumber(e.icon) or e.icon or "Interface\\Icons\\INV_Misc_Gear_02"); if not e.icon then r.ico:SetTexCoord(.08, .92, .08, .92) end end
      r.ico:SetDesaturated(not e.on); r.ico:SetAlpha(e.on and 1 or .55)
      local dx = st.group == false and 0 or 8; r.ico:ClearAllPoints(); r.ico:SetPoint("LEFT", 8 + dx, 0); r.name:ClearAllPoints(); r.name:SetPoint("LEFT", 32 + dx, 0)
      r.name:SetText((e.name == MINE and "|cffff9ad0" or e.on and "" or "|cff8a90a0") .. e.title .. ((e.name == MINE or not e.on) and "|r" or "") .. (err and ("  |cffff5050" .. err .. " err|r") or ""))
      r.st:SetText(statusText(e)); local m, c = M.memo and M.memo[e.name], M.cpu and M.cpu[e.name]
      r.mem:SetText(memFmt(m)); r.cpu:SetText(cpuText(e.name)); r.sw:SetShown(e.name ~= MINE and not e.blizz); paintSwitch(r, e.on)
      W.Dress(r, { i = view.off + i, edge = err and RED or wait and GOLD or e.on and GREEN or GREY, glow = wait and GOLD or nil, meter = view.sort == "mem" and m and m / topM or view.sort == "cpu" and c and c.cur and c.cur / topC or nil })
    else r.e, r.h = nil, nil; r:Hide() end
  end
  f.cpuU:SetSelected(st.cpuMs and true or false); f.grpB:SetSelected(st.group ~= false); f.blzB:SetSelected(st.blizz and true or false); f.rowB:SetSelected(st.rows == "big")
  f.scopeB:SetLabel(scopeAll() and "All chars" or "This char"); f.scopeB:SetSelected(scopeAll()); f.foldB:SetShown(st.group ~= false)
  local sk = view.sort or "name"; for _, h in ipairs(f.cols) do h.t:SetText(h.word .. (h.key == sk and " |cffffd100v|r" or "")); h.t:SetTextColor(h.key == sk and 1 or .62, h.key == sk and .9 or .65, h.key == sk and .6 or .72) end
  f.count:SetText(n == 0 and "Nothing here." or ("%d-%d of %d"):format(view.off + 1, math.min(n, view.off + ROWS), n))
  local th = ROWS * RH; f.thumb:SetShown(n > ROWS)
  if n > ROWS then local h = math.max(18, th * ROWS / n); f.thumb:SetHeight(h); f.thumb:ClearAllPoints(); f.thumb:SetPoint("TOPRIGHT", f.body, "TOPRIGHT", 3, -TOP - (th - h) * view.off / math.max(1, n - ROWS)) end
  local names = M.SetNames()
  for i = 1, 6 do
    local b = f.setb[i]
    if names[i] then b:SetLabel(view.del == names[i] and "|cffff6060Delete?|r" or names[i]:sub(1, 12)); b.setName = names[i]; b:Show() else b:Hide() end
  end
  f.undo:SetShown(pend > 0); f.reload:SetLabel(pend > 0 and ("Reload (" .. pend .. ")") or "Reload"); f.reload:SetColor(pend > 0 and { .55, .4, .1 } or nil)
end
-- FPS and latency history: one sample every 5 s, only while the Addon manager window is open (nothing runs when it is closed); the last 120 samples (10 minutes)
M.hist = M.hist or {}
local function sample()
  local H = M.hist
  local ok, fps = pcall(_G.GetFramerate or function() end)
  local home, world
  if _G.GetNetStats then local ok2, _, _, h, w = pcall(_G.GetNetStats); if ok2 then home, world = h, w end end
  if type(fps) == "number" and not A.IsSecret(fps) then H[#H + 1] = { fps = fps, home = tonumber(home), world = tonumber(world) }; if #H > 120 then table.remove(H, 1) end end
end
function M.HistoryText()
  local H = M.hist; if #H == 0 then return "No samples yet: they are taken every 5 seconds while the Addon manager window is open." end
  local n, sum, lo, hi, hs, hn, ws, wn, hmax = #H, 0, 1e9, 0, 0, 0, 0, 0, 0
  for _, h in ipairs(H) do sum = sum + h.fps; lo = math.min(lo, h.fps); hi = math.max(hi, h.fps); if h.home then hs = hs + h.home; hn = hn + 1; hmax = math.max(hmax, h.home) end; if h.world then ws = ws + h.world; wn = wn + 1 end end
  return ("FPS over %d samples (about %d s): average %.0f, low %.0f, high %.0f. Latency: home %s ms average (worst %s), world %s ms average."):format(n, n * 5, sum / n, lo, hi, hn > 0 and ("%.0f"):format(hs / hn) or "-", hn > 0 and ("%.0f"):format(hmax) or "-", wn > 0 and ("%.0f"):format(ws / wn) or "-")
end
function M.ClearErrors() for i = #ns.errors, 1, -1 do ns.errors[i] = nil end ns.errRepeat = nil; ns.errKey = nil; M.errSet = {}; M.Msg("Error list cleared.") end
-- row size: small (22) or big (30) rows; the window height follows
local function layoutRows()
  local f = win; if not f then return end
  RH = rowH()
  for i = 1, ROWS do local r = f.rows[i]; r:SetHeight(RH); r:ClearAllPoints(); r:SetPoint("TOPLEFT", 0, -TOP - (i - 1) * RH); r:SetPoint("RIGHT", f.body, "RIGHT", -6, 0); r.ico:SetSize(RH > 22 and 24 or 17, RH > 22 and 24 or 17) end
  f.fullH = TOP + ROWS * RH + 130; f:SetHeight(f.fullH)
end
function M.Refresh() list, by = M.Read(); M.errSet = M.ErrorSet(list); M.Paint() end
function M.Open()
  if not win then
    local f = W.New({ key = "addons", title = "Addon manager", w = 650, h = TOP + ROWS * RH + 130 })
    win = f
    f.headTop, f.filterBtns, f.rows, f.setb, f.cols = 0, {}, {}, {}, {}
    do local need = 650; if (tonumber(f:GetWidth()) or 0) < need then f:SetWidth(need) end end      -- a window saved narrower grows to fit the rows of buttons
    local b0 = f.body
    local function btn(label, fn, w, tipT, tip, sel) local b = W.Button(b0, label, fn, w, 20); W.Tip(b, tipT, tip, "ANCHOR_TOP"); return b end
    -- the filters, each with how many it holds
    local TIPS = { all = "Every addon.", on = "Addons that are on.", off = "Addons that are off.", pending = "Addons whose on/off will change at the next reload.", lod = "Addons that load only when something asks for them.", outdate = "Made for a different game version. They may still work.", errors = "Addons that raised Lua errors, or that were on but could not load." }
    local WORD = { lod = "Demand", outdate = "Old" }; local fx = 0
    for i, fl in ipairs(FILTERS) do
      local word = WORD[fl[1]] or fl[2]; local w = #word * 6 + 34
      local b = W.Button(b0, word, function() view.filter = fl[1]; view.off = 0; M.Paint() end, w, 20); b.key, b.word = fl[1], word; b.noIcon = true; b:SetPoint("TOPLEFT", fx, -102); fx = fx + w + 4; f.filterBtns[i] = b
      W.Tip(b, fl[2], TIPS[fl[1]], "ANCHOR_TOP")
    end
    f.search = CreateFrame("EditBox", nil, b0, "InputBoxTemplate"); f.search:SetSize(116, 20); f.search:SetAutoFocus(false); f.search:SetPoint("TOPRIGHT", -6, -102)
    f.hint = W.text(f.search, "GameFontDisableSmall", "dim"); f.hint:SetPoint("LEFT", 2, 0); f.hint:SetText("Search")
    f.search:SetScript("OnTextChanged", function(s2) view.query = s2:GetText() or ""; f.hint:SetShown(view.query == ""); view.off = 0; M.Paint() end)
    f.search:SetScript("OnEscapePressed", function(s2) s2:ClearFocus() end)
    W.Tip(f.search, "Search", "Find an addon by name, title or author.", "ANCHOR_TOP")
    -- how the list looks
    f.grpB = btn("Sections", function() local v = vstore(); v.group = (v.group == false); view.off = 0; M.Paint() end, 84, "Sections", "Groups an addon with the others from the same suite (EllesmereUIBags under EllesmereUI). Click a section to fold it."); f.grpB:SetPoint("TOPLEFT", 0, -126)
    f.foldB = btn("Fold", function() local v = vstore(); local any = false; for _, g in ipairs(M.Suites(list, by)) do if not v.fold[g.key] then any = true end end
      for _, g in ipairs(M.Suites(list, by)) do v.fold[g.key] = any or nil end view.off = 0; M.Paint(); f.foldB:SetLabel(any and "Unfold" or "Fold") end, 64, "Fold", "Folds every section, or opens them all again.")
    f.blzB = btn("Blizzard", function() local v = vstore(); v.blizz = not v.blizz; view.off = 0; M.Paint() end, 80, "Blizzard addons", "Shows the game's own Blizzard_ addons in the list. Mentor never turns those off."); f.blzB:SetPoint("LEFT", f.grpB, "RIGHT", 4, 0)
    f.rowB = btn("Big rows", function() local v = vstore(); v.rows = (v.rows == "big") and "small" or "big"; layoutRows(); M.Paint() end, 80, "Big rows", "Small rows fit more addons; big rows are easier to read and click."); f.rowB:SetPoint("LEFT", f.blzB, "RIGHT", 4, 0)
    f.cpuU = btn("CPU in ms", function() local v = vstore(); v.cpuMs = not v.cpuMs; M.Paint() end, 86, "CPU in ms", "Off: CPU as a share of one frame. On: milliseconds per frame. Red from 1 ms, yellow from 0.3 ms."); f.cpuU:SetPoint("LEFT", f.rowB, "RIGHT", 4, 0)
    f.scopeB = btn("This char", function() local v = vstore(); v.scope = (v.scope == "all") and "char" or "all"; M.Refresh() end, 88, "Scope", "This character: switches count for the character you are playing. All characters: for every character on the account."); f.scopeB:SetPoint("LEFT", f.cpuU, "RIGHT", 4, 0)
    f.foldB:SetPoint("LEFT", f.scopeB, "RIGHT", 4, 0)
    -- the column names sort the list
    for _, c in ipairs({ { "name", "Addon", 32, 190, "LEFT", "By name, the ones that are on first." }, { "state", "State", 288, 110, "LEFT", "Problems first, then changed, out of date, on and off." }, { "cpu", "CPU", -106, 56, "RIGHT", "The most work per frame first." }, { "mem", "Memory", -42, 62, "RIGHT", "The most memory first. Press Measure to read it." } }) do
      local h = CreateFrame("Button", nil, b0); h:SetSize(c[4], 18); h:SetPoint(c[5] == "LEFT" and "TOPLEFT" or "TOPRIGHT", c[3], -TOP + 20); h.key, h.word = c[1], c[2]
      h.t = W.text(h, "GameFontDisableSmall", "dim"); h.t:SetPoint(c[5], 0, 0); h.t:SetJustifyH(c[5]); W.Tip(h, "Sort: " .. c[2], c[6], "ANCHOR_TOP")
      h:SetScript("OnClick", function() view.sort = c[1]; view.off = 0; if c[1] == "mem" and not M.memo then M.Measure(list) end if c[1] == "cpu" and not M.cpu then M.ReadCPU(list, true) end M.Paint() end)
      f.cols[#f.cols + 1] = h
    end
    for i = 1, ROWS do
      local r = CreateFrame("Button", nil, b0); r:SetHeight(RH); r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
      r.ico = r:CreateTexture(nil, "ARTWORK"); r.ico:SetSize(17, 17)
      r.name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); r.name:SetPoint("LEFT", 32, 0); r.name:SetWidth(238); r.name:SetJustifyH("LEFT"); r.name:SetWordWrap(false)
      r.st = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); r.st:SetPoint("LEFT", 288, 0); r.st:SetWidth(120); r.st:SetJustifyH("LEFT"); r.st:SetWordWrap(false)
      r.sw = CreateFrame("Button", nil, r); r.sw:SetSize(30, 18); r.sw:SetPoint("RIGHT", -2, 0)
      r.trk = W.RTex(r.sw, "ARTWORK", nil, "track"); r.trk:SetSize(26, 12); r.trk:SetPoint("CENTER"); r.knob = W.RTex(r.sw, "OVERLAY", nil, "knob"); r.knob:SetSize(9, 9)
      r.mem = r:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); r.mem:SetPoint("RIGHT", -38, 0); r.mem:SetWidth(60); r.mem:SetJustifyH("RIGHT")
      r.cpu = r:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); r.cpu:SetPoint("RIGHT", r.mem, "LEFT", -6, 0); r.cpu:SetWidth(56); r.cpu:SetJustifyH("RIGHT")
      local function click(_, mb)
        if r.h then if mb == "switch" or mb == "RightButton" then M.ToggleSuite(list, by, r.h.key) else local v = vstore(); v.fold[r.h.key] = (not v.fold[r.h.key]) or nil; M.Paint() end
        elseif r.e then M.Toggle(by, r.e.name) end
      end
      r:SetScript("OnClick", click); r.sw:SetScript("OnClick", function() click(r, "switch") end)
      local function tip(s2)
        if not GameTooltip then return end
        if r.h then GameTooltip:SetOwner(r, "ANCHOR_RIGHT"); GameTooltip:SetText(r.h.label, 1, .82, 0); GameTooltip:AddLine("Click: fold or open.", .4, 1, .4); if r.sw:IsShown() then GameTooltip:AddLine("The switch or right-click: the whole section on or off.", .4, 1, .4, true) end GameTooltip:Show(); return end
        local e = r.e; if not e then return end
        GameTooltip:SetOwner(r, "ANCHOR_RIGHT"); GameTooltip:SetText(e.title, 1, .82, 0); GameTooltip:AddLine(e.name .. (e.version and ("   v" .. e.version) or "") .. (e.author and ("   by " .. e.author) or ""), .6, .6, .65)
        if e.notes then GameTooltip:AddLine(e.notes, .85, .85, .85, true) end
        local kn = M.KindNote(e); if kn then GameTooltip:AddLine(kn, 1, .65, .25, true) end
        local ec = M.errSet and M.errSet[e.name]; if ec then GameTooltip:AddLine(("%d Lua error%s from this addon this session."):format(ec, ec == 1 and "" or "s"), 1, .35, .35, true) end
        local c = M.cpu and M.cpu[e.name]; if c and c.cur then GameTooltip:AddLine(("CPU: now %.2f ms, average %.2f ms, worst frame %.1f ms"):format(c.cur, c.avg or 0, c.peak or 0), .7, .85, 1, true) end
        if #e.deps > 0 then GameTooltip:AddLine("Needs: " .. table.concat(e.deps, ", "), .8, .8, .85, true) end
        if #e.usedBy > 0 then GameTooltip:AddLine("Needed by: " .. table.concat(e.usedBy, ", "), .8, .8, .85, true) end
        GameTooltip:AddLine(e.name == MINE and "This is Mentor itself: it stays on." or "Click: turn on or off (after a reload).", .4, 1, .4); GameTooltip:Show()
      end
      local function untip() if GameTooltip then GameTooltip:Hide() end end
      r:SetScript("OnEnter", tip); r:SetScript("OnLeave", untip); r.sw:SetScript("OnEnter", tip); r.sw:SetScript("OnLeave", untip)
      f.rows[i] = r
    end
    f.thumb = W.fill(b0, "OVERLAY", "dim", .8); f.thumb:SetWidth(4); f.thumb:Hide()
    -- under the list: what just happened, the sets, the tools
    f.count = b0:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); f.count:SetPoint("BOTTOMRIGHT", -6, 62)
    f.status = b0:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); f.status:SetPoint("BOTTOMLEFT", 2, 62); f.status:SetWidth(540); f.status:SetJustifyH("LEFT"); f.status:SetWordWrap(false); f.status:SetText("Click a line to switch it. It takes effect after a reload.")
    f.name = CreateFrame("EditBox", nil, b0, "InputBoxTemplate"); f.name:SetSize(92, 20); f.name:SetAutoFocus(false); f.name:SetPoint("BOTTOMLEFT", 8, 31)
    f.nhint = W.text(f.name, "GameFontDisableSmall", "dim"); f.nhint:SetPoint("LEFT", 2, 0); f.nhint:SetText("New set"); f.name:SetScript("OnTextChanged", function(s2) f.nhint:SetShown((s2:GetText() or "") == "") end)
    f.name:SetScript("OnEscapePressed", function(s2) s2:ClearFocus() end)
    f.save = btn("Save", function() if M.SaveSet(f.name:GetText(), list) then f.name:SetText(""); M.Paint() end end, 60, "Save set", "Saves the addons that are on right now under the name you typed."); f.save:SetPoint("LEFT", f.name, "RIGHT", 6, 0)
    for i = 1, 6 do
      local b = W.Button(b0, "", nil, 74, 20); b:SetPoint("BOTTOMLEFT", 174 + (i - 1) * 78, 31); b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
      b:SetScript("OnClick", function(s2, mb) if not s2.setName then return end
        if mb == "RightButton" then if view.del == s2.setName then view.del = nil; M.DeleteSet(s2.setName) else view.del = s2.setName end M.Paint(); return end
        view.del = nil; if IsShiftKeyDown and IsShiftKeyDown() then M.SaveSet(s2.setName, list); M.Paint() else M.ApplySet(s2.setName, list, by) end end)
      W.Tip(b, "Set", "Click: apply this set (those addons on, the rest off). Shift-click: replace it with what is on now. Right-click twice: delete it.", "ANCHOR_TOP")
      f.setb[i] = b
    end
    f.measure = btn("Measure", function() M.Measure(list); M.ReadCPU(list); M.Paint() end, 86, "Measure", "Reads each addon's memory and CPU right now. Only when you press this, never in combat."); f.measure:SetPoint("BOTTOMLEFT", 0, 4)
    f.profB = btn("Per spec", function() M.OpenProfiles() end, 80, "Sets per spec", "Tie a saved set to each spec or to this character, so the right addons come on for what you play."); f.profB:SetPoint("LEFT", f.measure, "RIGHT", 4, 0)
    f.fpsB = btn("FPS", function() ns.TestWin.Copy(M.HistoryText()) end, 60, "FPS history", "Frames per second and latency, sampled every 5 seconds while this window is open."); f.fpsB:SetPoint("LEFT", f.profB, "RIGHT", 4, 0)
    f.repB = btn("Report", function() M.Report() end, 74, "Report", "A copyable report: every loaded addon's frame time and memory, what is off or out of date, Lua errors by addon, and how the last switches went."); f.repB:SetPoint("LEFT", f.fpsB, "RIGHT", 4, 0)
    f.clrB = btn("Clear errors", function() M.ClearErrors() end, 96, "Clear errors", "Empties the list of Lua errors Mentor has caught this session."); f.clrB:SetPoint("LEFT", f.repB, "RIGHT", 4, 0)
    f.reload = btn("Reload", function() M.Reload() end, 96, "Reload", "Reloads the interface so the changes take effect. Never done for you, and not in combat."); f.reload:SetPoint("BOTTOMRIGHT", -6, 4)
    f.undo = btn("Undo", function() M.Undo(list) end, 64, "Undo", "Puts every switch back to what is running now."); f.undo:SetPoint("RIGHT", f.reload, "LEFT", -4, 0); f.undo:Hide()
    f:EnableMouseWheel(true); f:SetScript("OnMouseWheel", function(_, d) view.off = math.max(0, view.off - d * 3); M.Paint() end)
  end
  layoutRows(); win:Show(); M.Refresh(); M.ReadCPU(list, true); M.Paint()      -- CPU is a cheap read, so it is there at once (not in a fight); memory waits for Measure
  sample()
  if not M.sampling then   -- a chain of one-shot timers that ends by itself when the window is closed
    M.sampling = true
    local function step() if win and win:IsShown() then sample(); ns.Sched.After(5, step) else M.sampling = false end end
    ns.Sched.After(5, step)
  end
end
function M.Preview()
  ns.Preview.Show("addons", "Addon manager preview", function(p)
    p:Box(0, 0, 300, 74, .09, .09, .12, .96); p:Text(8, 6, "Addon manager", 1, 1, 1); p:Text(8, 26, "[x] Azeroth Mentor 5    Loaded", .6, .9, .6, 280); p:Text(8, 44, "[ ] Some Addon          Off", .6, .6, .65, 280)
  end)
end
function M.Status() return ("addons %d, enable-state call %s, on %d, need a reload %d"):format(#list, M.sigText or "not read yet", (function() local n = 0 for _, e in ipairs(list) do if e.on then n = n + 1 end end return n end)(), M.Pending(list)) end
S.Define("addons", {
  { key = "autoApply", default = false, kind = "check", label = "Match set", tip = "Apply the matching set at login and on spec change. Off by default. On: Mentor switches your addons to the set tied to your spec (Sets per spec) at login and when you change spec. You still press Reload, and nothing happens in a fight. Takes effect from the next login.", tab = "Sets" }, { key = "warn", default = true, kind = "check", label = "Addon warning", tip = "Warn before turning off an addon others need. Asks for a second click and names the addons that need it, because turning it off turns them off too.", tab = "Addons" } })
ns.Mark("Helpers/AddonMgr")
AzerothMentor5NS.disk = "5.0.851"      -- the version of these files (Core/Lazy.lua: Disk)

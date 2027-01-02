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
      local en = { name = name, author = md("Author"), version = md("Version"), notes = md("Notes"), outdated = (reason == "INTERFACE_VERSION"), title = strip(title ~= "" and title or name), reason = reason, loaded = lok and (lv == true or lv == 1) or false, lod = dok and (dv == true or dv == 1) or false,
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
function M.ReadCPU(l)
  if blocked("read CPU") then return end
  if not M.HasProfiler() then M.Msg("This game has no addon profiler, so there are no CPU numbers."); return end
  M.cpu = {}
  local total = 0
  for _, e in ipairs(l) do
    local c = metric(e.name, "cur"); local a = metric(e.name, "avg"); local pk = metric(e.name, "peak")
    if c or a then M.cpu[e.name] = { cur = c, avg = a, peak = pk }; total = total + (c or 0) end
  end
  M.cpuTotal = total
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
local ROWS, RH = 15, 22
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
local function sorter(a, b)
  local sk = view.sort
  if sk == "cpu" and M.cpu then local x, y = M.cpu[a.name] and M.cpu[a.name].cur or -1, M.cpu[b.name] and M.cpu[b.name].cur or -1; if x ~= y then return x > y end
  elseif sk == "mem" and M.memo then local x, y = M.memo[a.name] or -1, M.memo[b.name] or -1; if x ~= y then return x > y end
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
function M.Paint()
  local f = win; if not (f and f:IsShown()) then return end
  local v = M.View(); local n = #v
  view.off = math.max(0, math.min(view.off, math.max(0, n - ROWS)))
  for _, b in ipairs(f.filterBtns) do b:SetSelected(b.key == view.filter) end
  for i = 1, ROWS do
    local r, e = f.rows[i], v[view.off + i]
    if e and e.hdr then
      r.e = nil; r.h = e; r:Show(); r.chk:Hide(); r.box:Hide(); r.st:SetText(""); r.mem:SetText(memFmt(e.mem)); r.cpu:SetText(e.cpu and cpuFmt(e.cpu) or "")
      r.name:SetText(("|cffffd100%s %s|r  |cff9a9a9a%d of %d on|r"):format(e.folded and "+" or "-", e.label, e.on, e.n)); W.Dress(r, { head = true, rgb = { 1, .82, .3 } })
    elseif e then
      r.h = nil; r.box:Show(); r.e = e; r:Show(); r.chk:SetShown(e.on)
      local err = M.errSet and M.errSet[e.name]
      r.name:SetText((e.name == MINE and "|cffff9ad0" or "") .. (vstore().group == false and "" or "  ") .. e.title .. (e.name == MINE and "|r" or "") .. (err and ("  |cffff5050" .. err .. " err|r") or ""))
      r.st:SetText(statusText(e)); local m = M.memo and M.memo[e.name]
      r.mem:SetText(memFmt(m)); r.cpu:SetText(cpuText(e.name))
      W.Dress(r, { i = view.off + i })
    else r.e, r.h = nil, nil; r:Hide() end
  end
  f.cpuU:SetLabel(vstore().cpuMs and "CPU: ms" or "CPU: %")
  f.scopeB:SetLabel(scopeAll() and "All chars" or "This char")
  f.grpB:SetLabel(vstore().group == false and "Sections: off" or "Sections: on"); f.blzB:SetLabel(vstore().blizz and "Blizzard: shown" or "Blizzard: hidden")
  f.count:SetText(("%d-%d of %d rows  |  %d need a reload"):format(n > 0 and view.off + 1 or 0, math.min(n, view.off + ROWS), n, M.Pending(list)))
  local names = M.SetNames()
  for i = 1, 6 do
    local b = f.setb[i]
    if names[i] then b:SetLabel(names[i]:sub(1, 12)); b.setName = names[i]; b:Show() else b:Hide() end
  end
  f.reload:SetColor(M.Pending(list) > 0 and { .55, .4, .1 } or nil)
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
  for i = 1, ROWS do local r = f.rows[i]; r:SetHeight(RH); r:ClearAllPoints(); r:SetPoint("TOPLEFT", 0, -50 - (i - 1) * RH); r:SetPoint("RIGHT", f.body, "RIGHT", -2, 0) end
  local by0 = -50 - ROWS * RH - 6
  f.count:ClearAllPoints(); f.count:SetPoint("TOPLEFT", 2, by0)
  f.status:ClearAllPoints(); f.status:SetPoint("TOPLEFT", 2, by0 - 16)
  local h = 126 + ROWS * RH + 96; f.fullH = h; f:SetHeight(h)
  f.rowB:SetLabel(RH > 22 and "Rows: big" or "Rows: small")
end
function M.Refresh() list, by = M.Read(); M.errSet = M.ErrorSet(list); M.Paint() end
function M.Open()
  if not win then
    local f = W.New({ key = "addons", title = "Addon manager", w = 620, h = 126 + ROWS * RH + 96 })
    win = f
    f.filterBtns, f.rows, f.setb = {}, {}, {}
    local fx = 0
    for i, fl in ipairs(FILTERS) do
      local w = #fl[2] * 6 + 18
      local b = W.Button(f.body, fl[2], function() view.filter = fl[1]; view.off = 0; M.Paint() end, w, 20); b.key = fl[1]; f.filterBtns[i] = b; if W.FitButton then W.FitButton(b, w, 30); w = tonumber(b:GetWidth()) or w end; b:SetPoint("TOPLEFT", fx, 0); fx = fx + w + 4
      W.Tip(b, fl[2], ({ pending = "Addons whose on/off will change at the next reload.", lod = "Addons that load only when something asks for them.", outdate = "Made for a different game version. They may still work.", errors = "Addons that raised Lua errors, or that were on but could not start." })[fl[1]] or "Shows these addons.", "ANCHOR_BOTTOM")
    end
    do local need = fx + 100 + 20; if (tonumber(f:GetWidth()) or 0) < need then f:SetWidth(need) end end      -- the filter row needs room beside the Sort button (a window saved narrower grows to fit)
    f.search = CreateFrame("EditBox", nil, f.body, "InputBoxTemplate"); f.search:SetSize(130, 20); f.search:SetAutoFocus(false); f.search:SetPoint("TOPLEFT", 8, -24)
    f.search:SetScript("OnTextChanged", function(s) view.query = s:GetText() or ""; view.off = 0; M.Paint() end)
    f.search:SetScript("OnEscapePressed", function(s) s:ClearFocus() end)
    W.Tip(f.search, "Search", "Find an addon by name, title or author.", "ANCHOR_BOTTOM")
    f.grpB = W.Button(f.body, "Sections: on", function() local v = vstore(); v.group = (v.group == false); view.off = 0; M.Paint() end, 90, 20); f.grpB:SetPoint("LEFT", f.search, "RIGHT", 8, 0)
    W.Tip(f.grpB, "Sections", "Groups an addon with the others from the same suite (EllesmereUIBags under EllesmereUI). Click a section title to fold it.", "ANCHOR_BOTTOM")
    f.scopeB = W.Button(f.body, "This char", function() local v = vstore(); v.scope = (v.scope == "all") and "char" or "all"; M.Refresh() end, 92, 20); f.scopeB:SetPoint("TOPRIGHT", 0, -24)
    W.Tip(f.scopeB, "Scope", "This character: on/off changes apply to the character you are playing. All characters: they apply to every character on the account.", "ANCHOR_BOTTOM")
    f.rowB = W.Button(f.body, "Rows: small", function() local v = vstore(); v.rows = (v.rows == "big") and "small" or "big"; layoutRows(); M.Paint() end, 84, 20); f.rowB:SetPoint("BOTTOMRIGHT", -342, 56)
    W.Tip(f.rowB, "Row size", "Small rows fit more addons on the page; big rows are easier to read and click.", "ANCHOR_BOTTOM")
    f.cpuU = W.Button(f.body, "CPU: %", function() local v = vstore(); v.cpuMs = not v.cpuMs; M.Paint() end, 70, 22); f.cpuU:SetPoint("BOTTOMRIGHT", -428, 56)
    W.Tip(f.cpuU, "CPU unit", "Show CPU as a share of one frame (%) or in milliseconds per frame. Red: 1 ms or more per frame. Yellow: 0.3 ms or more.", "ANCHOR_TOP")
    f.foldB = W.Button(f.body, "Fold all", function() local v = vstore(); local any = false; for _, g in ipairs(M.Suites(list, by)) do if not v.fold[g.key] then any = true end end
      for _, g in ipairs(M.Suites(list, by)) do v.fold[g.key] = any or nil end view.off = 0; M.Paint(); f.foldB:SetLabel(any and "Open all" or "Fold all") end, 70, 20); f.foldB:SetPoint("LEFT", f.grpB, "RIGHT", 4, 0)
    W.Tip(f.foldB, "Fold all", "Folds every section, or opens them all again.", "ANCHOR_BOTTOM")
    f.blzB = W.Button(f.body, "Blizzard: hidden", function() local v = vstore(); v.blizz = not v.blizz; view.off = 0; M.Paint() end, 122, 20); f.blzB:SetPoint("LEFT", f.foldB, "RIGHT", 4, 0)
    W.Tip(f.blzB, "Blizzard addons", "Shows the game's own Blizzard_ addons in the list. Mentor never turns those off.", "ANCHOR_BOTTOM")
    for i = 1, ROWS do
      local r = CreateFrame("Button", nil, f.body); r:SetHeight(RH); r:SetPoint("TOPLEFT", 0, -50 - (i - 1) * RH); r:SetPoint("RIGHT", f.body, "RIGHT", -2, 0)
      r.bg = W.fill(r, "BACKGROUND", { 1, 1, 1 }, 0); r.bg:SetAllPoints()
      r.hl = r:CreateTexture(nil, "HIGHLIGHT"); r.hl:SetAllPoints(); r.hl:SetColorTexture(1, 1, 1, .07)
      r.box = W.fill(r, "ARTWORK", { 1, 1, 1 }, .18); r.box:SetSize(14, 14); r.box:SetPoint("LEFT", 4, 0)
      r.chk = r:CreateTexture(nil, "OVERLAY"); r.chk:SetTexture("Interface\\Buttons\\UI-CheckBox-Check"); r.chk:SetSize(20, 20); r.chk:SetPoint("CENTER", r.box, "CENTER", 0, 0)
      r.name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); r.name:SetPoint("LEFT", 26, 0); r.name:SetWidth(210); r.name:SetJustifyH("LEFT"); r.name:SetWordWrap(false)
      r.st = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); r.st:SetPoint("LEFT", r.name, "RIGHT", 6, 0); r.st:SetWidth(100); r.st:SetJustifyH("LEFT")
      r.mem = r:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); r.mem:SetPoint("RIGHT", -4, 0); r.mem:SetWidth(60); r.mem:SetJustifyH("RIGHT")
      r.cpu = r:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); r.cpu:SetPoint("RIGHT", r.mem, "LEFT", -6, 0); r.cpu:SetWidth(52); r.cpu:SetJustifyH("RIGHT")
      r:SetScript("OnClick", function(s)
        if s.h then local v = vstore(); v.fold[s.h.key] = (not v.fold[s.h.key]) or nil; M.Paint()
        elseif s.e then M.Toggle(by, s.e.name) end
      end)
      r:SetScript("OnEnter", function(s)
        local e = s.e; if not (GameTooltip and e) then return end
        GameTooltip:SetOwner(s, "ANCHOR_RIGHT"); GameTooltip:SetText(e.title, 1, .82, 0); GameTooltip:AddLine(e.name .. (e.version and ("   v" .. e.version) or "") .. (e.author and ("   by " .. e.author) or ""), .6, .6, .65)
        if e.notes then GameTooltip:AddLine(e.notes, .85, .85, .85, true) end
        local kn = M.KindNote(e); if kn then GameTooltip:AddLine(kn, 1, .65, .25, true) end
        local ec = M.errSet and M.errSet[e.name]; if ec then GameTooltip:AddLine(("%d Lua error%s from this addon this session."):format(ec, ec == 1 and "" or "s"), 1, .35, .35, true) end
        if #e.deps > 0 then GameTooltip:AddLine("Needs: " .. table.concat(e.deps, ", "), .8, .8, .85, true) end
        if #e.usedBy > 0 then GameTooltip:AddLine("Needed by: " .. table.concat(e.usedBy, ", "), .8, .8, .85, true) end
        GameTooltip:AddLine(e.name == MINE and "This is Mentor itself: it stays on." or "Click: turn on or off (after a reload).", .4, 1, .4); GameTooltip:Show()
      end)
      r:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
      f.rows[i] = r
    end
    local by0 = -50 - ROWS * RH - 6
    f.count = f.body:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); f.count:SetPoint("TOPLEFT", 2, by0)
    f.status = f.body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); f.status:SetPoint("TOPLEFT", 2, by0 - 16); f.status:SetWidth(496); f.status:SetJustifyH("LEFT")
    f.reload = W.Button(f.body, "Reload", function() M.Reload() end, 70, 22); f.reload:SetPoint("BOTTOMRIGHT", 0, 2)
    W.Tip(f.reload, "Reload", "Reloads the interface so the changes take effect. Never done for you, and not in combat.", "ANCHOR_TOP")
    f.measure = W.Button(f.body, "Measure memory", function() M.Measure(list); M.Paint() end, 126, 22); f.measure:SetPoint("RIGHT", f.reload, "LEFT", -6, 0)
    f.cpuB = W.Button(f.body, "Read CPU", function() M.ReadCPU(list); M.Paint() end, 80, 22); f.cpuB:SetPoint("RIGHT", f.measure, "LEFT", -6, 0)
    W.Tip(f.cpuB, "Read CPU", "Reads each addon's CPU from the game's profiler: the share of one frame, averaged over the last few seconds. Only when you press this, never in combat.", "ANCHOR_TOP")
    f.sortB = W.Button(f.body, "Sort: name", function(s) local o = { name = "cpu", cpu = "mem", mem = "name" }; view.sort = o[view.sort or "name"]; s:SetLabel("Sort: " .. view.sort); view.off = 0; M.Paint() end, 90, 20); f.sortB:SetPoint("TOPRIGHT", 0, 0)
    W.Tip(f.sortB, "Sort", "Steps through name (on first), most CPU, most memory. CPU and memory sorts need Read CPU or Measure memory first.", "ANCHOR_BOTTOM")
    f.repB = W.Button(f.body, "Report", function() M.Report() end, 60, 22); f.repB:SetPoint("BOTTOMRIGHT", -106, 56)
    W.Tip(f.repB, "Report", "Opens a copyable report: every loaded addon's frame time and memory, what is off or out of date, Lua errors by addon, and how the last switches went.", "ANCHOR_TOP")
    f.clrB = W.Button(f.body, "Clear errors", function() M.ClearErrors() end, 84, 22); f.clrB:SetPoint("BOTTOMRIGHT", -170, 56)
    W.Tip(f.clrB, "Clear errors", "Empties the list of Lua errors Mentor has caught this session (the per-addon error counts and the Dev report list start again from zero).", "ANCHOR_TOP")
    f.fpsB = W.Button(f.body, "FPS history", function() ns.TestWin.Copy(M.HistoryText()) end, 84, 22); f.fpsB:SetPoint("BOTTOMRIGHT", -256, 56)
    W.Tip(f.fpsB, "FPS history", "Frames per second and latency, sampled every 5 seconds while this window is open.", "ANCHOR_TOP")
    f.profB = W.Button(f.body, "Sets per spec", function() M.OpenProfiles() end, 100, 22); f.profB:SetPoint("BOTTOMRIGHT", 0, 56)
    W.Tip(f.profB, "Sets per spec", "Tie a saved set to each spec or to this character, so the right addons come on for the spec you play.", "ANCHOR_TOP")
    W.Tip(f.measure, "Measure memory", "Reads how much memory each addon uses right now. Only when you press this, never in combat.", "ANCHOR_TOP")
    f.name = CreateFrame("EditBox", nil, f.body, "InputBoxTemplate"); f.name:SetSize(90, 20); f.name:SetAutoFocus(false); f.name:SetPoint("BOTTOMLEFT", 8, 4)
    f.name:SetScript("OnEscapePressed", function(s) s:ClearFocus() end)
    f.save = W.Button(f.body, "Save set", function() if M.SaveSet(f.name:GetText(), list) then f.name:SetText(""); M.Paint() end end, 70, 22); f.save:SetPoint("LEFT", f.name, "RIGHT", 8, 0)
    W.Tip(f.save, "Save set", "Saves the addons that are on right now under the name you typed. Click a set below to apply it; right-click a set to delete it.", "ANCHOR_TOP")
    for i = 1, 6 do
      local b = W.Button(f.body, "", function(s) M.ApplySet(s.setName, list, by) end, 70, 20); b:SetPoint("BOTTOMLEFT", (i - 1) * 74, 30)
      b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
      b:SetScript("OnClick", function(s, mb) if not s.setName then return end if mb == "RightButton" then M.DeleteSet(s.setName); M.Paint() elseif IsShiftKeyDown and IsShiftKeyDown() then M.SaveSet(s.setName, list); M.Paint() else M.ApplySet(s.setName, list, by) end end)
      W.Tip(b, "Set", "Click: apply this set (turns those addons on and the rest off). Shift-click: replace it with what is on now. Right-click: delete it.", "ANCHOR_TOP")
      f.setb[i] = b
    end
    f:EnableMouseWheel(true); f:SetScript("OnMouseWheel", function(_, d) view.off = math.max(0, view.off - d * 3); M.Paint() end)
  end
  layoutRows(); win:Show(); M.Refresh()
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
AzerothMentor5NS.disk = "5.0.832"      -- the version of these files (Core/Lazy.lua: Disk)

-- Problems (ported from the 4.6 Addon manager's Problems / Errors / Performance tabs): which addons are slow or broken, the Lua errors the collector caught (click to copy, right-click to mute),
-- and frame rate / latency over the last minutes. One window, three tabs. Read-only: nothing here switches an addon off.
-- The game's profiler counts since the GAME started, so every reload adds a login. The first time this window is opened Mentor takes a snapshot; "Since opened" is measured from there,
-- "Since game start" is everything. (4.6 took the snapshot 90 s after every login; 5.0 takes none until you ask, so nothing runs idle.) FPS and latency are sampled every 5 s only while the window is open.
local ns = AzerothMentor5NS
local P = {}
ns.Problems = P
local S, A = ns.Settings, ns.Api
local E = function() return ns.ErrorLog end
local win, base
local view = "problems"
local KEYS = { cur = "RecentAverageTime", avg = "SessionAverageTime", peak = "PeakTime", o10 = "CountTimeOver10Ms", o50 = "CountTimeOver50Ms", o100 = "CountTimeOver100Ms" }
local function hasProfiler() local Pf, En = _G.C_AddOnProfiler, _G.Enum and _G.Enum.AddOnProfilerMetric; return (Pf and Pf.GetAddOnMetric and En and En.RecentAverageTime) and true or false end
local function metric(n, key)
  local Pf, En = _G.C_AddOnProfiler, _G.Enum and _G.Enum.AddOnProfilerMetric
  if not (Pf and Pf.GetAddOnMetric and En and En[KEYS[key]]) then return nil end
  local ok, v = pcall(Pf.GetAddOnMetric, n, En[KEYS[key]]); if ok and type(v) == "number" then return v end
end
local function ca() return _G.C_AddOns end
local function addons()
  local out = {}
  local nf = (ca() and ca().GetNumAddOns) or _G.GetNumAddOns; local gi = (ca() and ca().GetAddOnInfo) or _G.GetAddOnInfo
  if type(nf) ~= "function" or type(gi) ~= "function" then return out end
  for i = 1, tonumber((A.Safe(nf))) or 0 do
    local a, b = A.Safe(gi, i)
    local name, title
    if type(a) == "table" then name, title = a.name, a.title else name, title = a, b end
    if type(name) == "string" and not name:find("^Blizzard_") then
      local lf = (ca() and ca().IsAddOnLoaded) or _G.IsAddOnLoaded
      out[#out + 1] = { name = name, title = (type(title) == "string" and title ~= "") and title:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "") or name, loaded = A.Yes(lf, name) }
    end
  end
  return out
end
local function snapshot()
  local b = { at = A.Now(), a = {}, err = {} }
  for _, d in ipairs(addons()) do
    b.a[d.name] = { o10 = metric(d.name, "o10") or 0, o50 = metric(d.name, "o50") or 0, o100 = metric(d.name, "o100") or 0, peak = metric(d.name, "peak") or 0 }
    b.err[d.name] = E() and E().sessionBy and E().sessionBy[d.name] or 0
  end
  return b
end
local function ms(v) if not v then return "-" end if v >= 100 then return ("%.0f"):format(v) elseif v >= 10 then return ("%.1f"):format(v) end return ("%.2f"):format(v) end
local function cnt(v) if not v or v == 0 then return "-" end return tostring(math.floor(v)) end
local function ago(t) if not (t and _G.time) then return "?" end local d = _G.time() - t; if d < 90 then return d .. "s" elseif d < 5400 then return math.floor(d / 60) .. "m" elseif d < 172800 then return math.floor(d / 3600) .. "h" end return math.floor(d / 86400) .. "d" end
local function scoreView() local v = AzerothMentor5DB.m and AzerothMentor5DB.m.problemsView; if v ~= "all" then v = "now" end if not base then v = "all" end return v end

-- ---------- frame rate and latency, only while the window is open ----------
local hist = {}
local function sample()
  if not (win and win:IsShown()) then return end
  local fps = _G.GetFramerate and tonumber((A.Safe(_G.GetFramerate)))
  local home, world
  if _G.GetNetStats then local _, _, h, w = A.Safe(_G.GetNetStats); home, world = tonumber(h), tonumber(w) end
  if fps and not A.IsSecret(fps) then hist[#hist + 1] = { fps = fps, home = home, world = world }; while #hist > 120 do table.remove(hist, 1) end end
  if view == "speed" then P.Paint() end
end
local function series(key)
  local v = {}; for _, h in ipairs(hist) do if h[key] then v[#v + 1] = h[key] end end
  if #v == 0 then return nil end
  local sum, lo, hi = 0, 1e9, 0
  for _, x in ipairs(v) do sum = sum + x; lo = math.min(lo, x); hi = math.max(hi, x) end
  local sorted = {}; for i, x in ipairs(v) do sorted[i] = x end; table.sort(sorted)
  return { now = v[#v], avg = sum / #v, min = lo, max = hi, low1 = sorted[math.max(1, math.ceil(#sorted * .01))], n = #v }
end
function P.HistoryText()
  local f, h, w = series("fps"), series("home"), series("world")
  if not f then return "No samples yet: they are taken every 5 seconds while the Addon problems window is open." end
  return ("FPS over %d samples (about %d s): now %.0f, average %.0f, low %.0f, 1%% low %.0f, high %.0f. Latency home %s ms (worst %s), world %s ms (worst %s)."):format(f.n, f.n * 5, f.now, f.avg, f.min, f.low1, f.max,
    h and ("%.0f"):format(h.avg) or "?", h and ("%.0f"):format(h.max) or "?", w and ("%.0f"):format(w.avg) or "?", w and ("%.0f"):format(w.max) or "?")
end

-- ---------- tabs ----------
local RED, YELLOW = "|cffff6666", "|cffffcc33"
local function problemsRows()
  local L = {}
  local sv = scoreView()
  L[#L + 1] = { head = true, a = "Ranked by a score: errors, frames over 10/50/100 ms, the slowest frame, and addons that cannot start. Higher = more trouble." }
  L[#L + 1] = { a = sv == "now" and "Showing: since this window was first opened  (click for: since the game started)" or "Showing: since the game started" .. (base and "  (click for: since opened)" or ""), icon = "Interface\\Icons\\Spell_Holy_BorrowedTime",
    click = function() if not base then return end AzerothMentor5DB.m = AzerothMentor5DB.m or {}; AzerothMentor5DB.m.problemsView = (sv == "now") and "all" or "now"; P.Paint() end }
  if not hasProfiler() then L[#L + 1] = { a = "This game has no addon profiler: only Lua errors are ranked." } end
  local rows = {}
  local ER = E()
  for _, d in ipairs(addons()) do
    local b0 = base and base.a[d.name]
    local o10, o50, o100, peak, cur = metric(d.name, "o10") or 0, metric(d.name, "o50") or 0, metric(d.name, "o100") or 0, metric(d.name, "peak") or 0, metric(d.name, "cur") or 0
    local errs = ER and ER.Totals()[d.name] or 0
    local sess = ER and ER.sessionBy and ER.sessionBy[d.name] or 0
    if sv == "now" and b0 then
      o10, o50, o100 = math.max(0, o10 - b0.o10), math.max(0, o50 - b0.o50), math.max(0, o100 - b0.o100)
      peak = (peak > b0.peak) and peak or 0
      sess = math.max(0, sess - (base.err[d.name] or 0)); errs = sess
    end
    local score = errs * 3 + sess * 5 + o100 * 3 + o50 * 1.5 + o10 * .05 + peak / 10 + (cur >= 1 and 8 or 0)
    if score > 0.5 then rows[#rows + 1] = { d = d, score = score, errs = errs, sess = sess, o50 = o50, o100 = o100, peak = peak, cur = cur } end
  end
  table.sort(rows, function(x, y) return x.score > y.score end)
  if #rows == 0 then L[#L + 1] = { a = "Nothing stands out " .. (sv == "now" and "since this window was opened." or "so far.") }; return L end
  for i = 1, math.min(#rows, 25) do
    local r = rows[i]
    local why = {}
    if r.errs > 0 then why[#why + 1] = r.errs .. " Lua error" .. (r.errs == 1 and "" or "s") end
    if r.o100 > 0 then why[#why + 1] = r.o100 .. " frames over 100 ms" end
    if r.o50 > 0 then why[#why + 1] = r.o50 .. " frames over 50 ms" end
    if r.peak >= 16 then why[#why + 1] = "slowest frame " .. ms(r.peak) .. " ms" end
    if r.cur >= 1 then why[#why + 1] = ("%.2f ms per frame right now"):format(r.cur) end
    local col = (r.score >= 40 and RED) or (r.score >= 15 and YELLOW) or ""
    L[#L + 1] = { a = col .. ("%.0f"):format(r.score) .. "|r  " .. r.d.title, b = (r.errs > 0 and (r.errs .. " errors, ") or "") .. (r.peak > 0 and ("worst " .. ms(r.peak) .. " ms, ") or "") .. ">50: " .. cnt(r.o50) .. ", >100: " .. cnt(r.o100),
      icon = "Interface\\Icons\\INV_Misc_Gear_01", tip = { r.d.title, table.concat(why, "\n") } }
  end
  local files = ER and ER.Files() or {}
  local fl = {}; for k, n in pairs(files) do fl[#fl + 1] = { k, n } end
  table.sort(fl, function(a, b) return a[2] > b[2] end)
  if #fl > 0 then
    L[#L + 1] = { head = true, a = "Files that raised the most errors" }
    for i = 1, math.min(#fl, 8) do L[#L + 1] = { a = fl[i][1], b = RED .. fl[i][2] .. "|r" } end
  end
  return L
end
local function errorsRows()
  local L = {}
  local ER = E()
  if not ER then return { { a = "The error collector is not loaded." } } end
  local list = ER.List()
  L[#L + 1] = { head = true, a = ("Errors this session: %d (%d muted). Click an error to read and copy it, right-click to mute or unmute it."):format(ER.sessionCount or 0, ER.sessionMuted or 0) }
  if _G.BugGrabber or _G.BugSack then L[#L + 1] = { a = "|cff9a9a9aBugGrabber / BugSack found: every unmuted error is passed on to them.|r" } end
  if #list == 0 then L[#L + 1] = { a = "No errors collected. That is good." } end
  local by = {}
  for _, e in ipairs(list) do local b = by[e.addon]; if not b then b = { name = e.addon, n = 0, kinds = 0 }; by[e.addon] = b end; b.n = b.n + e.n; b.kinds = b.kinds + 1 end
  local arr = {}; for _, b in pairs(by) do arr[#arr + 1] = b end
  table.sort(arr, function(a, b) return a.n > b.n end)
  local muted = ER.MutedAddons()
  if #arr > 0 then L[#L + 1] = { head = true, a = "By addon (click to mute all of its errors)" } end
  for i = 1, math.min(#arr, 10) do
    local b = arr[i]
    L[#L + 1] = { a = b.name .. (muted[b.name] and "  |cffffcc33muted|r" or ""), b = RED .. b.n .. "|r seen, " .. b.kinds .. " kinds", icon = "Interface\\Icons\\INV_Misc_Note_01",
      tip = { b.name, "Click to " .. (muted[b.name] and "unmute" or "mute") .. " every error from this addon." }, click = function() ER.MuteAddon(b.name, not muted[b.name]); P.Paint() end }
  end
  if #list > 0 then L[#L + 1] = { head = true, a = "Latest errors" } end
  for i = 1, math.min(#list, 40) do
    local e = list[i]
    local m = ER.IsMuted(e)
    local first = e.msg:gsub("^.-:%d+:%s*", ""):gsub("%s+", " ")
    L[#L + 1] = { a = (m and "|cff9a9a9a" or "|cffffcc33") .. e.addon .. "|r  " .. first:sub(1, 70), b = RED .. e.n .. "x|r  " .. ago(e.last) .. (m and "  muted" or ""), icon = "Interface\\Icons\\Spell_Shadow_AuraOfDarkness",
      tip = { e.addon .. "  " .. tostring(e.file or "") .. ":" .. tostring(e.line or "?"), e.msg:sub(1, 300), "Click to read and copy. Right-click to " .. (m and "unmute" or "mute") .. " this error." },
      click = function() ns.TestWin.Copy(ER.Text(e)) end, rclick = function() ER.MuteSig(e.sig, not ER.IsMuted(e) or nil); P.Paint() end }
  end
  if type(ns.errors) == "table" and #ns.errors > 0 then
    L[#L + 1] = { head = true, a = "Errors Mentor caught inside its own windows" }
    for i = #ns.errors, math.max(1, #ns.errors - 8), -1 do L[#L + 1] = { a = tostring(ns.errors[i]):sub(1, 110), icon = "Interface\\Icons\\INV_Misc_Note_01" } end
  end
  local bl = ER.blocked
  if bl and #bl > 0 then
    L[#L + 1] = { head = true, a = "Blocked-action popups (which function, which addon)" }
    for i = #bl, math.max(1, #bl - 6), -1 do L[#L + 1] = { a = bl[i].addon .. ": " .. bl[i].fn, b = bl[i].at, tip = { bl[i].addon, tostring(bl[i].stack or "") } } end
  end
  return L
end
local function speedRows()
  local L = {}
  L[#L + 1] = { head = true, a = "Frame rate and latency (a sample every 5 s while this window is open, last 10 minutes)" }
  local f, h, w = series("fps"), series("home"), series("world")
  if not f then L[#L + 1] = { a = "Collecting samples: stay on this tab for 5 seconds." }; return L end
  L[#L + 1] = { a = "Frame rate now", b = ("%.0f fps"):format(f.now) }
  L[#L + 1] = { a = "Average / low / 1% low / high", b = ("%.0f / %.0f / %.0f / %.0f"):format(f.avg, f.min, f.low1, f.max), tip = { "1% low", "The value 99% of the samples were at or above." } }
  if h then L[#L + 1] = { a = "Home latency (average / worst)", b = ("%.0f / %.0f ms"):format(h.avg, h.max) } end
  if w then L[#L + 1] = { a = "World latency (average / worst)", b = ("%.0f / %.0f ms"):format(w.avg, w.max) } end
  L[#L + 1] = { a = "Lua memory (all addons)", b = ("%.1f MB"):format((collectgarbage("count") or 0) / 1024) }
  local o = _G.C_AddOnProfiler and _G.C_AddOnProfiler.GetOverallMetric and _G.Enum and _G.Enum.AddOnProfilerMetric
  if o then
    local ok, v = pcall(_G.C_AddOnProfiler.GetOverallMetric, o.RecentAverageTime)
    if ok and type(v) == "number" then L[#L + 1] = { a = "All addons together right now", b = ("%.2f ms per frame (%.1f%% of a frame at 60 fps)"):format(v, v / (1000 / 60) * 100) } end
  end
  return L
end
function P.Paint()
  if not (win and win:IsShown()) then return end
  for _, b in ipairs(win.tabs) do b:SetSelected(b.key == view) end
  win:Set(view == "errors" and errorsRows() or view == "speed" and speedRows() or problemsRows(), 0)
end
function P.Open(tab)
  if not ns.Modules.IsOn("errorlog") then return end
  if not base and hasProfiler() then base = snapshot() end
  if tab == "problems" or tab == "errors" or tab == "speed" then view = tab end
  if not win then
    win = ns.LineWin.New({ key = "problems", title = "Addon problems", w = 620, rows = 16, aw = 330, empty = "Nothing to show.",
      tabs = { { "problems", "Problems" }, { "errors", "Errors" }, { "speed", "Speed" } }, onTab = function(k) view = k; P.Paint() end,
      foot = { { "Copy errors", function() local ER = E(); local t = {}; for _, e in ipairs(ER and ER.List() or {}) do t[#t + 1] = ER.Text(e); t[#t + 1] = "----------" end ns.TestWin.Copy(#t > 0 and table.concat(t, "\n") or "(no errors)") end },
        { "Unmute all", function() if E() then E().UnmuteAll() end P.Paint() end }, { "Clear errors", function() if E() then E().Clear() end P.Paint() end } } })
    win:HookScript("OnShow", function() ns.Sched.Every("problems_sample", 5, sample, function() return win and win:IsShown() end); sample(); P.Paint() end)
    win:HookScript("OnHide", function() ns.Sched.Stop("problems_sample") end)
  end
  win:Show(); win:Raise(); P.Paint()
end
function P.Stalls() local Z = AzerothMentor5DB and AzerothMentor5DB.m and AzerothMentor5DB.m.stalls; return "\nFreezes at quest steps (a quarter second or more): " .. ((type(Z) == "table" and #Z > 0) and ("\n  " .. table.concat(Z, "\n  ")) or "none") end
function P.Report() return P.Stalls():sub(2) .. "\n" .. (E() and E().Report() or "Error collector not loaded") .. "\n" .. P.HistoryText() .. ("\nProfiler %s, baseline %s"):format(hasProfiler() and "found" or "missing", base and "taken" or "not yet (open the window)") end
function P.Preview() ns.Preview.Show("problems", "Addon problems preview", function(p) p:Box(0, 0, 300, 66, .09, .09, .12, .96); p:Text(8, 6, "Addon problems", 1, .82, .3); p:Text(8, 26, "42  SomeAddon   3 errors, worst 38 ms", .9, .9, .9); p:Text(8, 44, "12  OtherAddon  >50: 4", .9, .9, .9) end) end
ns.Mark("Errors/Problems")

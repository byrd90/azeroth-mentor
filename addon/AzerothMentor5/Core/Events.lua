-- Core/Events: ONE frame and ONE dispatcher for every game event. Features register callbacks, not frames.
-- No OnUpdate runs here: a slow clock is added only when something asks for it (and it is hidden when nothing does).
local _, ns = ...
local Ev = {}
ns.Ev = Ev

local subs = {}      -- event -> list of { owner, fn }
local frame

local stats = {}     -- event -> { n = calls of the event, t = ms spent in handlers (only while profiling is on) }
Ev.stats = stats
Ev.s = subs
Ev.profile = false  -- the Dev window turns this on; off at every login so it costs nothing
local clock = _G.debugprofilestop

local function dispatch(_, event, ...)
  local list = subs[event]; if not list then return end
  if Ev.logOn then local lg = Ev.log; if lg then lg[#lg + 1] = ("%s  %s"):format(date and date("%H:%M:%S") or "", event); if #lg > 200 then table.remove(lg, 1) end end end
  local st = stats[event]; if not st then st = { n = 0, t = 0 }; stats[event] = st end
  st.n = st.n + 1
  local t0 = Ev.profile and clock and clock() or nil
  for i = 1, #list do
    local s = list[i]
    if s then Ev.cur, Ev.who = event, s.owner; local c = t0 and clock(); local ok, e = pcall(s.fn, event, ...); if c then s.t = (s.t or 0) + clock() - c end if not ok then ns.Err("event " .. event .. " (" .. tostring(s.owner) .. ")", e) end end
  end
  Ev.cur = nil
  if t0 then st.t = st.t + (clock() - t0) end
end

function Ev.On(event, owner, fn)
  if not frame then frame = CreateFrame("Frame"); frame:SetScript("OnEvent", dispatch) end
  local list = subs[event]
  if not list then list = {}; subs[event] = list; pcall(frame.RegisterEvent, frame, event) end
  list[#list + 1] = { owner = owner, fn = fn }
end

function Ev.Off(event, owner)
  local list = subs[event]; if not list then return end
  local keep = {}   -- a new list, so a handler that removes handlers while the event is running does not shift the list being walked
  for i = 1, #list do if list[i].owner ~= owner then keep[#keep + 1] = list[i] end end
  if #keep == 0 then subs[event] = nil; if frame then pcall(frame.UnregisterEvent, frame, event) end else subs[event] = keep end
end

-- run fn once at login (right away if login already happened)
function Ev.Login(owner, fn)
  if ns.loggedIn then local ok, e = pcall(fn); if not ok then ns.Err("login " .. tostring(owner), e) end return end
  Ev.On("PLAYER_LOGIN", owner, function() ns.loggedIn = true; fn() end)
end
Ev.On("PLAYER_LOGIN", "evlogin", function() ns.loggedIn = true; ns.loginT = _G.GetTime and GetTime() end)
-- an event for one unit only (the handler gets the same arguments)
function Ev.OnUnit(event, unit, owner, fn)
  Ev.On(event, owner, function(e, u, ...) if u == unit then fn(e, u, ...) end end)
end

-- Sched: timers without a frame of their own. After uses the game's timer; Every and the rest share ONE OnUpdate driver that exists only while a job does.
local S = {}
ns.Sched = S
local jobs, driver, pending, acc, minS = {}, nil, {}, 0, 1
local function stopDriver() if driver then driver:SetScript("OnUpdate", nil) end end
local function recalc() minS = 1; for _, j in pairs(jobs) do if j.secs < minS then minS = j.secs end end end      -- the driver wakes no more often than its fastest job needs (it used to run its loop on every frame)
local function tick(_, el)
  acc = acc + (tonumber(el) or minS); if acc < minS then return end; acc = 0
  local now = ns.Api.Now()
  for k, j in pairs(jobs) do
    if now >= j.at then
      j.at = now + j.secs
      if not j.gate or j.gate() then local ok, e = pcall(j.fn); if not ok then ns.Err("sched " .. tostring(k), e) end end
    end
  end
  if next(jobs) == nil then stopDriver() end
end
function S.Every(key, secs, fn, gate)
  jobs[key] = { secs = secs, at = ns.Api.Now() + secs, fn = fn, gate = gate }; recalc()
  if not driver then driver = CreateFrame("Frame") end
  driver:SetScript("OnUpdate", tick)
end
function S.Stop(key) jobs[key] = nil; recalc(); if next(jobs) == nil then stopDriver() end end
function S.JobNames() local t = {}; for k, j in pairs(jobs) do t[#t + 1] = k .. " every " .. j.secs .. "s" end table.sort(t); return #t > 0 and table.concat(t, ", ") or "none" end
function S.Jobs() local n = 0 for _ in pairs(jobs) do n = n + 1 end return n end
-- 5.0.549: a timed job that keeps the game busy for over 100 ms is written down (what it was, how long, when), newest last, 20 at most. The Addon manager report prints the list.
ns.Slow = ns.Slow or {}
local clock = _G.debugprofilestop
local function noteSlow(fn, label, ms)
  local what = label
  if not what then
    local info = _G.debug and _G.debug.getinfo and _G.debug.getinfo(fn, "S")
    what = info and ((info.short_src or "?"):gsub("^.*[/\\]AddOns[/\\]", "") .. ":" .. tostring(info.linedefined)) or "?"
  end
  local L = ns.Slow
  L[#L + 1] = ("%s took %.0f ms (at %.0f s)"):format(tostring(what), ms, (_G.GetTime and GetTime() or 0))
  while #L > 20 do table.remove(L, 1) end
end
function S.After(secs, fn, label)
  if _G.C_Timer and _G.C_Timer.After then C_Timer.After(secs, function()
    local t0 = clock and clock()
    local ok, e = pcall(fn); if not ok then ns.Err("after", e) end
    if t0 then local ms = clock() - t0; if ms > 100 then noteSlow(fn, label, ms) end end
  end) end
end
-- many calls, one run: fn (the latest one given) runs once, secs after the first call with this key
function Ev.Coalesce(key, secs, fn)
  local p = pending[key]
  if p then p.fn = fn; p.n = p.n + 1; return end
  if not (_G.C_Timer and _G.C_Timer.After) then fn(); return end          -- no timer on this client: run now
  p = { fn = fn, n = 1 }; pending[key] = p
  S.After(secs, function() pending[key] = nil; p.fn() end, "job " .. tostring(key))
end

function Ev.Count() local n = 0 for _, l in pairs(subs) do n = n + #l end return n end

function Ev.Registrations() local n = 0 for _ in pairs(subs) do n = n + 1 end return n end
ns.Mark("Core/Events")

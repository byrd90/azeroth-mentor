-- Graphics monitor (ported from the 4.6 Gfx, read from the real 4.6 code; Debug > Performance > Graphics): a live frame-rate graph, your graphics settings in one list, and a test that
-- finds which setting costs you the most frames. The test lowers ONE setting at a time, measures the frame rate against the readings taken just before and after it (so slow drift
-- does not count as a gain), and puts every setting back. It only starts when you press the button, never in combat, and it stops (and restores everything) if a fight starts, if you press
-- Stop, or after a /reload (the originals are written down first). Profiles Looks / Mix / Performance / FPS are built from the test. Nothing runs while the window is closed.
local ns = AzerothMentor5NS
local G = {}
ns.Gfx = G
local W = ns.Window
local function say(m) if ns.Say then ns.Say(m) end end
local function getCV(n) local f = (_G.C_CVar and _G.C_CVar.GetCVar) or _G.GetCVar; if not f then return nil end local ok, v = pcall(f, n); if ok and v ~= nil then return tostring(v) end end
local function setCV(n, v) local f = (_G.C_CVar and _G.C_CVar.SetCVar) or _G.SetCVar; if not f then return false end local ok = pcall(f, n, v); return ok end
local function half(cur) local x = tonumber(cur); if not x then return nil end return tostring(math.floor(x / 2 * 100 + .5) / 100) end
local function nice(v) local x = tonumber(v); if not x then return tostring(v) end local t = ("%.2f"):format(x):gsub("0+$", ""):gsub("%.$", ""); return t end
local function zero() return "0" end
local function fixed(v) return function() return v end end

-- cvar, what the player calls it, the lower value to test (given the current one)
G.LIST = {
  { "shadowMode", "Shadows", zero }, { "particleDensity", "Particle density", half }, { "weatherDensity", "Weather density", zero },
  { "groundEffectDensity", "Ground clutter density", half }, { "groundEffectDist", "Ground clutter distance", half }, { "farclip", "View distance", half },
  { "projectedTextures", "Projected textures", zero }, { "reflectionMode", "Reflections", zero }, { "ssao", "Ambient occlusion", zero },
  { "outlineMode", "Outline mode", zero }, { "sunshafts", "Sun shafts", zero }, { "waterDetail", "Water detail", zero },
  { "nameplateMaxDistance", "Nameplate distance", fixed("20") }, { "MSAAQuality", "Anti-aliasing", zero }, { "vsync", "Vertical sync", zero },
  { "ffxGlow", "Glow effect", zero }, { "SkyCloudLOD", "Cloud detail", zero }, { "DepthBasedOpacity", "Depth-based opacity", zero },
  { "graphicsComputeEffects", "Compute effects", zero }, { "renderscale", "Render scale", fixed("0.75") }, { "textureFilteringMode", "Texture filtering", zero },
  { "environmentDetail", "Environment detail", half }, { "lodObjectCullSize", "Small-object culling", fixed("0") },
}
-- settings that only measure something when they change what is drawn; these are never suggested (vsync and anti-aliasing cost quality or tearing, so they are shown but only suggested when the gain is large)
local NOSUGGEST = { vsync = true }
local SETTLE, SAMPLES, GAP = 2, 10, 0.5   -- seconds to let the game settle, then 10 readings half a second apart

local function db() AzerothMentor5DB = AzerothMentor5DB or {}; AzerothMentor5DB.m = AzerothMentor5DB.m or {}; AzerothMentor5DB.m.gfx = AzerothMentor5DB.m.gfx or {}; return AzerothMentor5DB.m.gfx end
local function inCombat() return _G.InCombatLockdown and InCombatLockdown() end
local function fps() local f = _G.GetFramerate; if not f then return 0 end local ok, v = pcall(f); return ok and tonumber(v) or 0 end

function G.Current()
  local out = {}
  for _, e in ipairs(G.LIST) do local v = getCV(e[1]); if v ~= nil then out[#out + 1] = { cvar = e[1], label = e[2], value = v, test = e[3](v) } end end
  return out
end

-- ---------- the test ----------
local run
local function restore()
  local d = db()
  if d.pending then for cv, v in pairs(d.pending) do setCV(cv, v) end; d.pending = nil end
end
local function finish(msg)
  restore()
  if run and run.ev then run.ev:UnregisterAllEvents() end
  local r = run; run = nil
  if r and msg == "done" then
    local d = db(); d.res = { at = date and date("%Y-%m-%d %H:%M") or "", list = {} }
    for _, x in ipairs(r.results or {}) do if x.gain then d.res.list[x.cvar] = { pct = x.pct or 0, gain = x.gain, real = x.real and true or false } end end
  end
  if r then G.last = { at = date and date("%H:%M") or "", results = r.results, base1 = r.base1, base2 = r.base2, msg = msg, stopped = r.stopped, scene = r.scene, addons = (msg == "done") and G.AddonCost() or nil } end
  G.Paint()
end
local function measure(cb)
  local list, n = {}, 0
  local function tick()
    if not run then return end
    n = n + 1; list[#list + 1] = fps()
    if n >= SAMPLES then table.sort(list); cb((list[math.ceil(#list / 2)] + list[math.floor(#list / 2) + 1]) / 2) else C_Timer.After(GAP, tick) end   -- the middle reading, so one hitch does not skew it
  end
  C_Timer.After(SETTLE, tick)
end
-- every test is compared with the readings just before and just after it (the same reading closes one test and opens the next),
-- so a frame rate that slowly rises or falls during the run does not look like a gain
local function score()
  local R = run.results
  for i, r in ipairs(R) do
    local b1, b2 = r.before, r.after or r.before
    r.base = (b1 + b2) / 2; r.noise = math.abs(b2 - b1)
    r.gain = r.fps - r.base
    r.pct = r.base > 0 and r.gain / r.base * 100 or 0
    -- a real gain is clearly bigger than how much the baseline moved around it, and at least 4 percent
    r.real = r.gain > math.max(2 * r.noise, r.base * .04, 1.5)
  end
  table.sort(R, function(x, y) return x.gain > y.gain end)
end
local function nextItem(prev)
  if not run then return end
  local it = table.remove(run.queue, 1)
  if not it then
    run.base2 = prev
    local last = run.results[#run.results]; if last and not last.after then last.after = prev end
    score()
    finish("done")
    return
  end
  run.now = it.label; G.Paint()
  local d = db(); d.pending = d.pending or {}; if d.pending[it.cvar] == nil then d.pending[it.cvar] = it.value end
  setCV(it.cvar, it.test)
  measure(function(a)
    if not run then return end
    local rec = { label = it.label, cvar = it.cvar, from = it.value, to = it.test, fps = a, before = prev }
    run.results[#run.results + 1] = rec
    setCV(it.cvar, it.value); if d.pending then d.pending[it.cvar] = nil end
    -- the baseline again, with the setting back: it is this test's "after" and the next test's "before"
    measure(function(b)
      if not run then return end
      rec.after = b
      nextItem(b)
    end)
  end)
end
function G.Start()
  if run then return end
  if inCombat() then say("The graphics test does not run in combat.") return end
  if not (_G.C_Timer and _G.C_Timer.After) then say("The graphics test needs timers this game does not have.") return end
  local q = {}
  for _, c in ipairs(G.Current()) do if c.test and c.test ~= c.value then q[#q + 1] = c end end
  for i = #q, 2, -1 do local j = math.random(i); q[i], q[j] = q[j], q[i] end   -- a different order each run, so the order itself cannot explain the ranking
  if #q == 0 then say("No graphics setting to test (all are already at their lowest, or this game does not list them).") return end
  run = { queue = q, results = {}, total = #q }
  run.ev = CreateFrame("Frame"); run.ev:RegisterEvent("PLAYER_REGEN_DISABLED")
  run.ev:SetScript("OnEvent", function() if run then run.stopped = "a fight started" end; finish("stopped: a fight started") end)
  G.last = nil; G.Paint()
  run.scene = G.Scene()
  measure(function(a) if not run then return end run.base1 = a; nextItem(a) end)
end
function G.Stop() if run then run.stopped = "you pressed Stop"; finish("stopped") end end
function G.Running() return run ~= nil end

local hist = {}
-- ---------- what else costs frames ----------
local function try(f, ...) if not f then return nil end local ok, a, b, c, d = pcall(f, ...); if ok then return a, b, c, d end end
-- where and how busy you are when the test runs (a result only means something for the place it was taken in)
function G.Scene()
  local np = 0; local gp = _G.C_NamePlate and _G.C_NamePlate.GetNamePlates; local l = try(gp); if type(l) == "table" then np = #l end
  local grp = (_G.GetNumGroupMembers and try(GetNumGroupMembers)) or 0
  local _, itype = try(_G.IsInInstance)
  return { zone = (_G.GetZoneText and try(GetZoneText)) or "?", sub = (_G.GetSubZoneText and try(GetSubZoneText)) or "", plates = np, group = grp, instance = itype or "none" }
end
local function netStats()
  local _, _, home, world = try(_G.GetNetStats); return tonumber(home), tonumber(world)
end
-- addon memory (and CPU when the game's profiler is on), biggest first
function G.AddonCost()
  local out = { mem = {}, cpu = {}, profiling = (getCV("scriptProfile") == "1") }
  if _G.UpdateAddOnMemoryUsage then pcall(_G.UpdateAddOnMemoryUsage) end
  local n = (_G.C_AddOns and _G.C_AddOns.GetNumAddOns and try(_G.C_AddOns.GetNumAddOns)) or (_G.GetNumAddOns and try(GetNumAddOns)) or 0
  n = tonumber(n) or 0
  local nameOf = (_G.C_AddOns and _G.C_AddOns.GetAddOnInfo) or _G.GetAddOnInfo
  local memOf = (_G.C_AddOns and _G.C_AddOns.GetAddOnMemoryUsage) or _G.GetAddOnMemoryUsage
  local cpuOf = (_G.C_AddOns and _G.C_AddOns.GetAddOnCPUUsage) or _G.GetAddOnCPUUsage
  local loaded = _G.C_AddOns and _G.C_AddOns.IsAddOnLoaded or _G.IsAddOnLoaded
  local total = 0
  for i = 1, n do
    local name = nameOf and try(nameOf, i)
    if name and (not loaded or try(loaded, i) or try(loaded, name)) then
      local m = memOf and tonumber(try(memOf, i) or try(memOf, name))
      if m then total = total + m; out.mem[#out.mem + 1] = { name = name, v = m } end
      if out.profiling and cpuOf then local c = tonumber(try(cpuOf, i) or try(cpuOf, name)); if c then out.cpu[#out.cpu + 1] = { name = name, v = c } end end
    end
  end
  table.sort(out.mem, function(a, b) return a.v > b.v end); table.sort(out.cpu, function(a, b) return a.v > b.v end)
  out.total = total; out.count = #out.mem
  return out
end
-- the frame-rate picture from the live graph: how smooth it is, not just how high
function G.Smooth()
  local n = #hist; if n < 5 then return nil end
  local t = {}; local sum = 0; for i, v in ipairs(hist) do t[i] = v; sum = sum + v end
  table.sort(t); local avg = sum / n
  local low1 = t[math.max(1, math.ceil(n * .01))]; local low10 = t[math.max(1, math.ceil(n * .10))]
  local dips = 0; for _, v in ipairs(hist) do if v < avg * .6 then dips = dips + 1 end end
  return { avg = avg, low1 = low1, low10 = low10, dips = dips, n = n }
end
-- what to try, in plain words, from the system settings and the test
function G.Advice()
  local A = {}
  local function add(t) A[#A + 1] = t end
  local maxfps = tonumber(getCV("maxFPS")); local bk = tonumber(getCV("maxFPSBk")); local lat = tonumber(getCV("MaxFramesPerSecondLatency") or getCV("gxMaxFrameLatency"))
  if maxfps and maxfps > 0 and maxfps < 120 then add(("Frame limit is %d (maxFPS). That caps your fps; set it to 0 or your monitor's refresh rate if you want more."):format(maxfps)) end
  if getCV("vsync") == "1" then add("Vertical sync is on: it holds fps to your monitor's refresh rate and adds delay. Off gives the highest fps.") end
  local api = getCV("gxApi"); if api and api:lower():find("d3d12") then add("Graphics API is D3D12. If you see stutter, D3D11 is the steadier choice on some systems (needs a restart, so Mentor will not change it).") end
  local l0 = G.last
  if l0 and l0.msg == "done" and #(l0.results or {}) > 0 then
    local any = false; for _, r in ipairs(l0.results) do if r.real then any = true end end
    if not any then
      add("No graphics setting made a clear difference here, so the graphics are not what limits your fps. Look at the addon list below (memory and CPU), the frame limit, and whether the game is CPU-bound in crowds. Mix and Performance have nothing to lower from this test.")
    end
  end
  local sm = G.Smooth()
  if sm and sm.avg > 0 and sm.low1 < sm.avg * .5 then add(("Your 1%% low is %.0f against an average of %.0f: the stutter is bigger than the average shows. Look at addon memory/CPU below and at the biggest gains.") :format(sm.low1, sm.avg)) end
  local ac = G.last and G.last.addons
  if ac and ac.mem and ac.mem[1] and ac.total > 600 * 1024 then add(("Addons use %.0f MB in total. The biggest is %s (%.0f MB). Disabling a heavy addon you do not use is a free gain."):format(ac.total / 1024, ac.mem[1].name, ac.mem[1].v / 1024)) end
  if ac and not ac.profiling then add("For addon CPU cost, run  /console scriptProfile 1  then /reload, play a minute, and press Find my worst setting again (turn it back off afterwards: it slows the game a little).") end
  local sc = G.last and G.last.scene; if sc and sc.plates and sc.plates > 25 then add(("There were %d nameplates up during the test: lowering the nameplate distance helps in crowds."):format(sc.plates)) end
  local home, world = netStats(); if world and world > 250 then add(("World latency is %d ms: that is the connection, not the graphics."):format(world)) end
  return A
end
-- the settings worth lowering, from the last finished test
function G.Suggestions()
  local out = {}
  local l = G.last; if not (l and l.msg == "done") then return out end
  for _, r in ipairs(l.results or {}) do if r.real and not NOSUGGEST[r.cvar] then out[#out + 1] = r end end
  return out
end
-- apply the real gains (up to 4), remembering what each was so Undo puts them back
function G.Apply()
  if run then return end
  if inCombat() then say("Not in combat.") return end
  local list = G.Suggestions(); if #list == 0 then say("No tested setting gave a clear gain.") return end
  local d = db(); d.undo = d.undo or {}
  local n = 0
  for i, r in ipairs(list) do if i > 4 then break end
    if d.undo[r.cvar] == nil then d.undo[r.cvar] = r.from end
    if setCV(r.cvar, r.to) then n = n + 1 end
  end
  say(("Graphics: lowered %d setting%s. Press Undo to put them back."):format(n, n == 1 and "" or "s"))
  G.Paint()
end
function G.Undo()
  local d = db(); if not d.undo then return end
  if inCombat() then say("Not in combat.") return end
  for cv, v in pairs(d.undo) do setCV(cv, v) end
  d.undo = nil; d.profile = nil; say("Graphics: settings put back."); G.Paint()
end

-- ---------- profiles ----------
-- lowest / middle / highest value for each setting a profile may change (the game clamps anything outside its own range; nameplate distance, environment detail
-- and small-object culling are left alone because they change gameplay or their direction differs between game versions).
local LEVELS = {
  shadowMode = { "0", "2", "5" }, particleDensity = { "10", "50", "100" }, weatherDensity = { "0", "2", "3" }, groundEffectDensity = { "16", "32", "64" },
  groundEffectDist = { "70", "160", "320" }, farclip = { "1000", "5000", "10000" }, projectedTextures = { "0", "1", "1" }, reflectionMode = { "0", "1", "3" },
  ssao = { "0", "1", "4" }, outlineMode = { "0", "1", "2" }, sunshafts = { "0", "1", "2" }, waterDetail = { "0", "1", "3" }, ffxGlow = { "0", "1", "1" },
  SkyCloudLOD = { "0", "1", "3" }, DepthBasedOpacity = { "0", "0", "1" }, graphicsComputeEffects = { "0", "2", "4" }, renderscale = { "0.75", "1", "1" },
  textureFilteringMode = { "1", "3", "5" },
}
local FPSONLY = { vsync = "0", MSAAQuality = "0" }   -- only the FPS profile touches these (they cost looks or cause tearing)
G.PROFILES = {
  { key = "looks", name = "Looks", tip = "Everything as high as it goes: best picture, lowest fps. Never lowers a setting that is already high." },
  { key = "mix",   name = "Mix",   tip = "Built from YOUR test: high looks, but only the settings that cost you frames are set to a middle level. Needs a finished test first." },
  { key = "perf",  name = "Performance", tip = "Built from YOUR test: a middle level everywhere, and the settings that cost you frames go to their lowest. Needs a finished test first." },
  { key = "fps",   name = "FPS",   tip = "Frame rate matters more than looks: everything at its lowest, vertical sync and anti-aliasing off, render scale 75%." },
}
-- the profiles that depend on your computer (Mix, Performance) are built from the last finished test: this session's, or the one saved from an earlier session
local function tested()
  local real, any = {}, false
  local l = G.last
  if l and l.results and #l.results > 0 then any = true; for _, r in ipairs(l.results) do if r.real then real[r.cvar] = true end end
  else
    local sv = db().res
    if sv and sv.list and next(sv.list) then any = true; for cv, r in pairs(sv.list) do if r.real then real[cv] = true end end end
  end
  return real, any
end
function G.Tested() local _, any = tested(); return any end
-- what a profile would change right now: { cvar, label, from, to }
function G.ProfilePlan(key)
  local real, any = tested()
  local out = {}
  if (key == "mix" or key == "perf") and not any then return out end
  for _, e in ipairs(G.LIST) do
    local cv = e[1]; local cur = getCV(cv)
    if cur ~= nil then
      local to
      local lv = LEVELS[cv]
      if lv then
        local costly = any and real[cv]
        if key == "looks" then to = lv[3]
        elseif key == "mix" then to = costly and lv[2] or lv[3]
        elseif key == "perf" then to = costly and lv[1] or lv[2]
        elseif key == "fps" then to = lv[1] end
        -- a profile that aims high never lowers a setting that is already at or above it
        if (key == "looks" or (key == "mix" and to == lv[3])) and (tonumber(cur) or 0) >= (tonumber(to) or 0) then to = nil end
      elseif FPSONLY[cv] and key == "fps" then to = FPSONLY[cv] end
      if to and tonumber(to) ~= tonumber(cur) then out[#out + 1] = { cvar = cv, label = e[2], from = cur, to = to } end
    end
  end
  return out
end
-- roughly what a profile would do to your frame rate, from YOUR test: every setting it changes that the test measured adds (lowering) or takes away (raising) that setting's measured gain.
-- Effects do not add up exactly, so this is an estimate; settings the test did not measure are not counted.
function G.Expect(key)
  local plan = G.ProfilePlan(key)
  local m = {}
  local l = G.last
  if l and l.results and #l.results > 0 then for _, r in ipairs(l.results) do if r.gain then m[r.cvar] = { gain = r.gain, to = tonumber(r.to), from = tonumber(r.from) } end end
  else local sv = db().res; if sv and sv.list then for cv, r in pairs(sv.list) do m[cv] = { gain = r.gain } end end end
  local d, n = 0, 0
  for _, c in ipairs(plan) do
    local r = m[c.cvar]
    if r then
      local cur, to = tonumber(c.from), tonumber(c.to)
      local lowering = (cur and to) and (to < cur) or false
      if c.cvar == "renderscale" or true then d = d + (lowering and r.gain or -r.gain) end
      n = n + 1
    end
  end
  return d, n, #plan
end
function G.ExpectText(key)
  local d, n, total = G.Expect(key)
  if total == 0 then return "no change" end
  if n == 0 then return "not measured" end
  return ("%+.0f fps"):format(d)
end
local function remember(cv, v) local d = db(); d.undo = d.undo or {}; if d.undo[cv] == nil then d.undo[cv] = v end end
function G.ApplyProfile(key)
  if run then return end
  if inCombat() then say("Not in combat.") return end
  local name = key; for _, p in ipairs(G.PROFILES) do if p.key == key then name = p.name end end
  if (key == "mix" or key == "perf") and not G.Tested() then say("Run Find my worst setting first: " .. name .. " is built from what costs frames on your computer.") return end
  local n = 0
  for _, c in ipairs(G.ProfilePlan(key)) do remember(c.cvar, c.from); if setCV(c.cvar, c.to) then n = n + 1 end end
  db().profile = key
  say(n > 0 and ("Graphics: %s profile set (%d setting%s changed). Undo puts them back."):format(name, n, n == 1 and "" or "s") or ("Graphics: %s profile: nothing to change, your settings already match."):format(name))
  G.Paint()
end
-- one tested setting, lowered or put back on its own
function G.Lowered(cv) local u = db().undo; return u ~= nil and u[cv] ~= nil end
function G.Toggle(cv)
  if run then return end
  if inCombat() then say("Not in combat.") return end
  local d = db()
  if G.Lowered(cv) then setCV(cv, d.undo[cv]); d.undo[cv] = nil; if next(d.undo) == nil then d.undo = nil; d.profile = nil end
  else
    local r; for _, x in ipairs((G.last and G.last.results) or {}) do if x.cvar == cv then r = x end end
    if not r then return end
    remember(cv, r.from); setCV(cv, r.to)
  end
  G.Paint()
end

function G.Report()
  local L = { "=== Graphics monitor report ===", ("fps now %.0f | game %s"):format(fps(), tostring(ns.version or "?")), "" }
  local sm = G.Smooth()
  if sm then L[#L + 1] = ("live graph (%d s): average %.0f | 1%% low %.0f | 10%% low %.0f | readings under 60%% of average: %d"):format(sm.n, sm.avg, sm.low1, sm.low10, sm.dips) end
  local home, world = netStats(); if home then L[#L + 1] = ("latency: home %d ms, world %d ms"):format(home, world or 0) end
  if db().profile then L[#L + 1] = "profile applied: " .. tostring(db().profile) end
  local sc = (G.last and G.last.scene) or G.Scene()
  L[#L + 1] = ("where: %s%s | instance: %s | nameplates up: %d | group size: %d"):format(sc.zone, sc.sub ~= "" and (" / " .. sc.sub) or "", tostring(sc.instance), sc.plates or 0, sc.group or 0)
  L[#L + 1] = ""
  L[#L + 1] = "--- system ---"
  for _, n in ipairs({ "gxApi", "gxMaxFrameLatency", "maxFPS", "maxFPSBk", "gxWindow", "gxMaximize", "gxResolution", "useUiScale", "uiScale", "scriptProfile", "graphicsQuality", "RAIDgraphicsQuality" }) do local v = getCV(n); if v ~= nil then L[#L + 1] = ("%s = %s"):format(n, v) end end
  L[#L + 1] = ""
  L[#L + 1] = "--- settings ---"
  for _, c in ipairs(G.Current()) do L[#L + 1] = ("%s (%s) = %s"):format(c.label, c.cvar, nice(c.value)) end
  local l = G.last
  if l then
    L[#L + 1] = ""
    L[#L + 1] = ("--- test (%s, order was shuffled; each result is against the readings just before and after it) ---"):format(l.msg or "")
    for _, r in ipairs(l.results or {}) do
      if r.gain then L[#L + 1] = ("%s: %s -> %s  fps %.1f vs %.1f  gain %+.1f (%+.0f%%)  noise %.1f  %s"):format(r.label, r.from, r.to, r.fps, r.base or 0, r.gain, r.pct or 0, r.noise or 0, r.real and "REAL" or "within noise") end
    end
    local sg = G.Suggestions()
    if #sg > 0 then local t = {}; for _, r in ipairs(sg) do t[#t + 1] = ("%s %s -> %s"):format(r.label, r.from, r.to) end; L[#L + 1] = "worth lowering: " .. table.concat(t, "; ") end
    local ac = l.addons
    if ac then
      L[#L + 1] = ""
      L[#L + 1] = ("--- addons (%d loaded, %.0f MB) ---"):format(ac.count or 0, (ac.total or 0) / 1024)
      for i = 1, math.min(10, #ac.mem) do L[#L + 1] = ("%s: %.1f MB"):format(ac.mem[i].name, ac.mem[i].v / 1024) end
      if ac.profiling then L[#L + 1] = "CPU (since the profiler started):"; for i = 1, math.min(10, #ac.cpu) do L[#L + 1] = ("%s: %.0f ms"):format(ac.cpu[i].name, ac.cpu[i].v) end
      else L[#L + 1] = "(addon CPU: not measured, scriptProfile is off)" end
    end
  end
  local adv = G.Advice()
  if #adv > 0 then L[#L + 1] = ""; L[#L + 1] = "--- things to try ---"; for _, t in ipairs(adv) do L[#L + 1] = "- " .. t end end
  return table.concat(L, "\n")
end


-- ---------- the window ----------
local win
local BARS, BW, BH = 90, 5, 70
local showAll = false
function G.Paint()
  local f = win; if not (f and f:IsShown()) then return end
  local mx = 60; for _, v in ipairs(hist) do if v > mx then mx = v end end
  for i = 1, BARS do
    local b = f.bars[i]; local v = hist[#hist - BARS + i]
    if v then
      b:SetHeight(math.max(1, math.floor(v / mx * BH))); b:Show()
      if v >= 40 then b:SetColorTexture(.35, .8, .45, .9) elseif v >= 25 then b:SetColorTexture(.95, .8, .3, .9) else b:SetColorTexture(.9, .35, .3, .9) end
    else b:Hide() end
  end
  local mn, mxx, sum = 9999, 0, 0; for _, v in ipairs(hist) do mn = math.min(mn, v); mxx = math.max(mxx, v); sum = sum + v end
  local n = #hist
  local sm = G.Smooth()
  f.stat:SetText(n > 0 and ("now %.0f   average %.0f   low %.0f   high %.0f   (last %d seconds)%s"):format(hist[n], sum / n, mn, mxx, n, sm and ("\n1%% low %.0f   10%% low %.0f   dips %d"):format(sm.low1, sm.low10, sm.dips) or "") or "Reading the frame rate...")
  local cur = G.Current(); local t = {}
  for _, c in ipairs(cur) do t[#t + 1] = ("%s: %s"):format(c.label, nice(c.value)) end
  f.set:SetText(#t > 0 and table.concat(t, "    ") or "This game lists none of the graphics settings Mentor knows.")
  f.go:SetLabel(run and "Stop the test" or "Find my worst setting")
  local sg = (not run) and G.Suggestions() or {}
  if #sg > 0 then f.ap:Show() else f.ap:Hide() end
  if db().undo ~= nil and not run then f.un:Show() else f.un:Hide() end
  do
    local tt = {}
    for _, p in ipairs(G.PROFILES) do tt[#tt + 1] = ("%s |cff9fe6b0%s|r"):format(p.name, (tostring(G.ExpectText(p.key)):gsub(" fps", ""))) end
    f.px:SetText(run and "" or ("Expected fps: " .. table.concat(tt, "  ")))
  end
  for i, b in ipairs(f.pf) do
    local k = G.PROFILES[i].key
    if run then b:Hide() else b:Show() end
    b:SetAlpha(((k == "mix" or k == "perf") and not G.Tested()) and .45 or 1)
  end
  local prof; for _, p in ipairs(G.PROFILES) do if p.key == db().profile then prof = p.name end end
  f.pl:SetText(prof and ("Profile in use: |cffffd24d" .. prof .. "|r") or (G.Tested() and "Profiles (Mix and Performance use your test):" or "Profiles (run the test first for Mix and Performance):"))
  local lines = {}
  if run then
    lines[#lines + 1] = ("Testing: %s  (%d of %d)"):format(run.now or "baseline", run.total - #run.queue, run.total)
    lines[#lines + 1] = "Stand still. Your settings are put back when it ends."
  elseif G.last then
    local l = G.last
    lines[#lines + 1] = (l.msg == "done") and "Biggest gain first (green = clearly more than the noise around it):" or ("The test " .. tostring(l.msg) .. ". Settings are back as they were.")
    if l.addons and l.addons.mem and l.addons.mem[1] then lines[#lines + 1] = ("Addons: %.0f MB, heaviest %s (%.0f MB)"):format((l.addons.total or 0) / 1024, l.addons.mem[1].name, l.addons.mem[1].v / 1024) end
    for _, tx in ipairs(G.Advice()) do lines[#lines + 1] = "|cffffd24d- " .. tx .. "|r" end
  else lines[#lines + 1] = "Press Find my worst setting: it lowers each setting for a few seconds, one at a time, checks the frame rate before and after each, and puts them back (a few minutes in all). Run it where your fps is bad." end
  f.res:SetText(table.concat(lines, "\n"))
  local rl = {}
  if not run and G.last and G.last.results then
    for _, r in ipairs(G.last.results) do if r.gain then rl[#rl + 1] = r end end
    if not showAll then local keep = {}; for i, r in ipairs(rl) do if r.real or i <= 4 then keep[#keep + 1] = r end end; rl = keep end
  end
  local RH = 22
  for i = 1, #f.rows do
    local row, r = f.rows[i], rl[i]
    if r then
      row:ClearAllPoints(); row:SetPoint("TOPLEFT", f.res, "BOTTOMLEFT", 0, -(6 + (i - 1) * RH)); row:Show()
      local low = G.Lowered(r.cvar)
      row.t:SetText((r.real and "|cff66e68a" or "|cff8a8f99") .. ("%s  %+.1f fps (%+.0f%%)"):format(r.label, r.gain, r.pct or 0) .. "|r" .. (low and "  |cffffd24dlowered|r" or ""))
      row.b:SetLabel(low and "Put back" or "Lower"); row.cv = r.cvar
    else row:Hide() end
  end
  local nrows = #rl
  local more = (not run) and G.last and G.last.results and #G.last.results > 0
  if more then f.all:Show() else f.all:Hide() end
  f.all:SetLabel(showAll and "Show fewer" or "Show all tested settings")
  f.all:ClearAllPoints(); f.all:SetPoint("TOPLEFT", f.res, "BOTTOMLEFT", 0, -(8 + nrows * RH))
  local extra = nrows * RH + (more and 30 or 0)
  f.set:ClearAllPoints(); f.set:SetPoint("TOPLEFT", f.res, "BOTTOMLEFT", 0, -(12 + extra))
  local top = 44 + 100 + BH + 80
  f.fullH = math.ceil(top + (tonumber(f.res:GetStringHeight()) or 0) + 12 + extra + (tonumber(f.set:GetStringHeight()) or 0) + 16)
  f:Apply()
end
local function tick()
  hist[#hist + 1] = fps(); if #hist > 300 then table.remove(hist, 1) end
  G.Paint()
end
function G.Open()
  if not win then
    local f = W.New({ key = "gfx", title = "Graphics monitor", w = BARS * BW + 20, h = 330 }); win = f
    local b = f.body
    f.stat = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); f.stat:SetPoint("TOPLEFT", 0, 0); f.stat:SetWidth(BARS * BW); f.stat:SetJustifyH("LEFT")
    f.bars = {}
    for i = 1, BARS do local t = b:CreateTexture(nil, "ARTWORK"); t:SetWidth(BW - 1); t:SetPoint("BOTTOMLEFT", b, "TOPLEFT", (i - 1) * BW, -52 - BH); f.bars[i] = t end
    f.go = W.Button(b, "Find my worst setting", function() if run then G.Stop() else G.Start() end G.Paint() end, 200, 24); f.go:SetPoint("TOPLEFT", 0, -(62 + BH))
    f.cp = W.Button(b, "Copy report", function() ns.TestWin.Copy(G.Report()) end, 120, 24); f.cp:SetPoint("LEFT", f.go, "RIGHT", 8, 0)
    f.pl = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); f.pl:SetPoint("TOPLEFT", f.go, "BOTTOMLEFT", 0, -10)
    f.pf = {}
    for i, p in ipairs(G.PROFILES) do
      local pb = W.Button(b, p.name, function() G.ApplyProfile(p.key) end, 104, 22); f.pf[i] = pb
      pb:SetPoint("TOPLEFT", f.go, "BOTTOMLEFT", (i - 1) * 108, -26)
      pb:HookScript("OnEnter", function(self)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM"); GameTooltip:AddLine(p.name .. " profile", 1, 1, 1); GameTooltip:AddLine(p.tip, .8, .8, .8, true)
        local plan = G.ProfilePlan(p.key); GameTooltip:AddLine(("Changes %d setting%s now."):format(#plan, #plan == 1 and "" or "s"), 1, .82, .3)
        local d, n = G.Expect(p.key); if #plan > 0 and n > 0 then GameTooltip:AddLine(("Expected: about %+.0f fps (from %d measured setting%s; an estimate)."):format(d, n, n == 1 and "" or "s"), .6, .9, .6, true) end
        for j = 1, math.min(8, #plan) do GameTooltip:AddLine(("%s: %s -> %s"):format(plan[j].label, nice(plan[j].from), nice(plan[j].to)), .7, .7, .7) end
        GameTooltip:Show()
      end)
      pb:HookScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    end
    f.px = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); f.px:SetPoint("TOPLEFT", f.go, "BOTTOMLEFT", 0, -52); f.px:SetWidth(BARS * BW); f.px:SetJustifyH("LEFT")
    f.ap = W.Button(b, "Lower the clear gains", function() G.Apply() end, 160, 22); f.ap:SetPoint("TOPLEFT", f.go, "BOTTOMLEFT", 0, -70)
    f.un = W.Button(b, "Undo", function() G.Undo() end, 70, 22); f.un:SetPoint("LEFT", f.ap, "RIGHT", 8, 0)
    f.ap:Hide(); f.un:Hide()
    f.res = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); f.res:SetPoint("TOPLEFT", f.go, "BOTTOMLEFT", 0, -98); f.res:SetWidth(BARS * BW); f.res:SetJustifyH("LEFT"); f.res:SetWordWrap(true)
    f.rows = {}
    for i = 1, #G.LIST do
      local row = CreateFrame("Frame", nil, b); row:SetSize(BARS * BW, 20); row:Hide()
      row.t = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); row.t:SetPoint("LEFT", 0, 0); row.t:SetJustifyH("LEFT")
      row.b = W.Button(row, "Lower", function() G.Toggle(row.cv) end, 84, 20); row.b:SetPoint("RIGHT", 0, 0)
      f.rows[i] = row
    end
    f.all = W.Button(b, "Show all tested settings", function() showAll = not showAll; G.Paint() end, 190, 20); f.all:Hide()
    f.set = b:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); f.set:SetPoint("TOPLEFT", f.res, "BOTTOMLEFT", 0, -12); f.set:SetWidth(BARS * BW); f.set:SetJustifyH("LEFT"); f.set:SetWordWrap(true)
    -- one reading a second, only while the window is open
    f:HookScript("OnShow", function() ns.Sched.Every("gfxfps", 1, tick) end)
    f:HookScript("OnHide", function() ns.Sched.Stop("gfxfps") end)
  end
  win:Show(); G.Paint()
end
-- if the game was reloaded in the middle of a test, put the settings back (the module wakes at login only when a test was left half done)
function G.OnLogin() if db().pending then pcall(restore) end end
function G.Preview()
  ns.Preview.Show("gfx", "Graphics monitor preview", function(p)
    p:Box(0, 0, 300, 90, .09, .09, .12, .96); p:Text(8, 6, "now 62   average 58   low 41   high 75", 1, 1, 1, 280)
    for i = 0, 40 do local h = 10 + ((i * 7) % 30); p:Box(8 + i * 7, 80 - h, 5, h, .35, .8, .45, .9) end
  end)
end
ns.Mark("Tools/Gfx")

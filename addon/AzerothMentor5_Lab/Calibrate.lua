-- Rotation Lab, calibration test (5.0): a guided run on a training dummy. Mentor names one ability at a time ("press each once", then each a few more
-- times), watches what YOU cast, and at the end compares the measured damage per cast with what the Theory tab expects for each spell.
-- SAFE BY DESIGN: it never casts, targets or holds anything. It only watches your own casts and shows a prompt. Stop ends it at any moment.
-- The numbers travel the lab's normal road: the fight recorder (NPRec) and DamageLab book the dummy fight, tagged `dummy`, so it teaches damage per
-- cast (Facts, tally) but is never a test, a trial, an observation or a rollback baseline (see DamageLab.IsDummy). Damage is read by the game's meter
-- when the fight ENDS, so the measured numbers appear a few seconds after you leave combat.
-- Nothing runs idle: events are registered only while a run is on, and the window repaints on those events (no timer).
-- The run logic (NewRun / Next / Cast / Skip / Book / ReportLines) is pure and tested outside the game.
local R = AzerothMentor5NS
local ns = R.L4
local Cal = {}
ns.LabCal = Cal
R.LabCal = Cal

local floor, abs = math.floor, math.abs

-- ---------------------------------------------------------------------------------------------------------------------
-- pure run logic
-- ---------------------------------------------------------------------------------------------------------------------
-- how many casts to ask for: "a few more times as the game allows" (a long cooldown is asked once)
function Cal.Want(cd) cd = tonumber(cd) or 0; if cd >= 60 then return 1 elseif cd >= 20 then return 2 elseif cd >= 8 then return 3 end return 5 end
-- spells: { { name, cd, cant = reason|nil } } in the order to ask
function Cal.NewRun(spells)
  local run = { order = {}, s = {}, casts = 0, fights = 0 }
  for _, sp in ipairs(spells or {}) do
    if sp.name and not run.s[sp.name] then
      run.order[#run.order + 1] = sp.name
      run.s[sp.name] = { want = sp.want or Cal.Want(sp.cd), n = 0, cd = sp.cd or 0, cant = sp.cant, skip = sp.cant and true or nil, dmg = 0, booked = 0, ct = 0, ctN = 0 }
    end
  end
  return run
end
-- Cal.Next(run, state) -> name, pass (1 = "once each", 2 = "a few more"), waiting = { name = "cooldown"|"power"|... }
--   state(name) -> "ok", or why it cannot be pressed now ("cooldown", "power", "no"); such a spell is passed over and asked again later
function Cal.Next(run, state)
  local waiting, any = {}, false
  for pass = 1, 2 do
    for _, nm in ipairs(run.order) do
      local e = run.s[nm]
      if not e.skip and ((pass == 1 and e.n == 0) or (pass == 2 and e.n > 0 and e.n < e.want)) then
        local st = state and state(nm) or "ok"
        if st == "ok" then return nm, pass, waiting end
        waiting[nm] = st; any = true
      end
    end
  end
  return nil, nil, waiting, any
end
function Cal.Cast(run, name, castTime)
  local e = run.s[name]; if not e then return false end
  e.n = e.n + 1; run.casts = run.casts + 1
  if castTime and castTime > 0.2 and castTime < 15 then e.ct = e.ct + castTime; e.ctN = e.ctN + 1 end
  return true
end
function Cal.Skip(run, name) local e = run.s[name]; if e then e.skip = true; e.skipped = true; return true end return false end
function Cal.Done(run)
  for _, nm in ipairs(run.order) do local e = run.s[nm]; if not e.skip and e.n < e.want then return false end end
  return true
end
-- done, total, unmeasured (never cast and not skipped), skipped
function Cal.Progress(run)
  local done, un, sk = 0, {}, {}
  for _, nm in ipairs(run.order) do
    local e = run.s[nm]
    if e.skip then sk[#sk + 1] = nm; done = done + 1 elseif e.n >= e.want then done = done + 1 end
    if e.n == 0 and not e.skip then un[#un + 1] = nm end
  end
  return done, #run.order, un, sk
end
-- one finished dummy fight: damage per spell name and casts per spell name, as the lab booked them
function Cal.Book(run, dmg, cc)
  run.fights = run.fights + 1
  for nm, e in pairs(run.s) do
    local d, c = tonumber(dmg and dmg[nm]), tonumber(cc and cc[nm])
    if d and d > 0 then e.dmg = e.dmg + d end
    if c and c > 0 then e.booked = e.booked + c end
  end
end
-- Cal.ReportLines(run, expect, facts) -> lines
--   expect(name) -> expected damage per cast from theory (or nil), facts(name) -> { cast, costs } (or nil)
function Cal.ReportLines(run, expect, facts)
  local o = { "CALIBRATION REPORT: measured on a training dummy against the Theory tab's expected value per cast." }
  local done, total, un, sk = Cal.Progress(run)
  o[#o + 1] = ("%d of %d abilities done, %d casts watched, %d dummy fight(s) booked."):format(done, total, run.casts, run.fights)
  if run.fights == 0 then o[#o + 1] = "No damage booked yet: the game's meter is read when the fight ENDS. Stop attacking, leave combat, wait a few seconds, then open this report again." end
  o[#o + 1] = ""
  local off = 0
  for _, nm in ipairs(run.order) do
    local e = run.s[nm]
    local f = facts and facts(nm) or nil
    local cost = ""
    if f and type(f.costs) == "table" then for t, n in pairs(f.costs) do cost = (", cost %d %s"):format(floor(n + .5), tostring(t):lower()) end end
    local ct = e.ctN > 0 and (", cast time %.2f s measured"):format(e.ct / e.ctN) or (f and f.cast and f.cast > 0 and (", cast time %.2f s (game)"):format(f.cast) or ", instant")
    local ex = expect and expect(nm) or nil
    if e.booked > 0 and e.dmg > 0 then
      local per = e.dmg / e.booked
      local line = ("%s: %d damage per cast measured (%d casts)%s%s"):format(nm, floor(per + .5), e.booked, ct, cost)
      if ex and ex > 0 then
        local rel = per / ex - 1
        line = line .. (". Theory expects %d (%+.0f%%)"):format(floor(ex + .5), rel * 100)
        if abs(rel) > 0.25 then line = line .. "  <-- MORE THAN 25% APART"; off = off + 1 end
      else line = line .. ". Theory has no number for it" end
      o[#o + 1] = line .. "."
    elseif e.n > 0 then o[#o + 1] = ("%s: cast %d time(s), no damage booked for it yet%s%s%s."):format(nm, e.n, ct, cost, ex and (". Theory expects %d"):format(floor(ex + .5)) or "")
    elseif e.cant then o[#o + 1] = ("%s: not possible on a dummy (%s)."):format(nm, e.cant)
    elseif e.skipped then o[#o + 1] = ("%s: skipped."):format(nm)
    else o[#o + 1] = ("%s: not cast."):format(nm) end
  end
  o[#o + 1] = ""
  o[#o + 1] = off > 0 and ("%d spell(s) are more than 25%% from theory: a hidden mechanic, gear the tooltip leaves out, or a tooltip read wrong. The Theory tab lists the same under Notes once 10 samples exist."):format(off) or "No spell is more than 25% from theory."
  o[#o + 1] = "Read with care: a damage-over-time spell recast before it ran out loses ticks, ticks still running when the fight ended are not counted, crits and misses average out only over many casts, and a dummy may be a higher level than you (more misses)."
  if #un > 0 then o[#o + 1] = "Still unmeasured: " .. table.concat(un, ", ") .. "." end
  return o
end

-- ---------------------------------------------------------------------------------------------------------------------
-- in the game
-- ---------------------------------------------------------------------------------------------------------------------
local function NP() return R.NP end
local function DL() return ns.DamageLab end
local run, active, castStart, recWas, repaint
local EVENTS = { "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_CHANNEL_START", "UNIT_SPELLCAST_SUCCEEDED", "PLAYER_TARGET_CHANGED", "PLAYER_REGEN_ENABLED", "PLAYER_REGEN_DISABLED", "SPELL_UPDATE_COOLDOWN", "SPELL_UPDATE_USABLE" }
local function now() return _G.GetTime and _G.GetTime() or 0 end
local function paint() if repaint then pcall(repaint) end end

-- can this be pressed right now? Only what the game shows: usable, enough power, off cooldown. An unreadable answer counts as "ok" (the prompt is only a hint).
function Cal.State(name)
  local A = NP() and NP().API; if not A then return "ok" end
  local u, noPower = ns.Pcall(A.Usable, name)
  if noPower == true then return "power" end
  local rdy = ns.Pcall(A.Ready, name)
  if rdy == false then return "cooldown" end
  if u == false then return "no" end
  return "ok"
end
-- the abilities to ask for: every spell you know whose tooltip (with your talents and stats) gives a damage number, cooldown ones first
function Cal.Spells()
  local n = NP(); local Th, F = ns.LabTheory, ns.LabFacts
  if not (n and n.API and Th and F) then return nil, "The lab is not ready." end
  local out = {}
  for _, nm in ipairs(ns.Pcall(n.API.KnownNames) or {}) do
    local okp, f, m = pcall(Th.Prior, nm)
    if okp and f and (f.dmg or f.dot) and not (m and m.passive) then
      local okf, ff = pcall(F.Spell, nm)
      local cd = (okf and ff and tonumber(ff.cd)) or f.cd or 0
      if f.nextMelee then cd = 0 end
      out[#out + 1] = { name = nm, cd = cd, cant = (m and m.reactive and m.reactive.below) and "it needs an enemy low on health" or nil }
    elseif nm == "Shoot" and F.WandClass and F.WandClass() then out[#out + 1] = { name = nm, cd = 0 } end
  end
  table.sort(out, function(a, b) if (a.cd >= 8) ~= (b.cd >= 8) then return a.cd >= 8 end return a.name < b.name end)
  if #out == 0 then return nil, "No spell tooltip with a damage number could be read. Start it out of combat, on an English client." end
  return out
end
local function expect(name)
  local Th = ns.LabTheory; if not Th then return nil end
  local ok, f = pcall(Th.Prior, name)
  if ok and f then local v = (f.dmg or 0) + (f.dot and f.dot.total or 0); if v > 0 then return v end end
end
local function facts(name) local F = ns.LabFacts; if F then local ok, f = pcall(F.Spell, name); if ok then return f end end end

-- book the dummy fights the lab finished since the run began (their damage is filled a moment after the fight ends)
local function book()
  if not run then return end
  local c = ns.db and ns.db.npRec; local fights = c and c.fights or {}
  for i = math.min(#fights, 5), 1, -1 do
    local f = fights[i]
    if type(f) == "table" and f.dummy and not f.calSeen and f.dmg and type(f.dmg.spells) == "table" and (f.t0 or 0) >= (run.t0 or 0) then
      f.calSeen = true
      Cal.Book(run, f.dmg.spells, f.cc)
    end
  end
  paint()
end
local function restoreRecorder()
  if recWas == false and ns.NPRec and ns.NPRec.Set then
    if _G.UnitAffectingCombat and ns.Pcall(_G.UnitAffectingCombat, "player") then return end   -- still fighting: the end of this fight restores it
    pcall(ns.NPRec.Set, false)
  end
  recWas = nil
end
local function onEvent(e, unit, _, spellID)
  if not active then return end
  if e == "UNIT_SPELLCAST_START" or e == "UNIT_SPELLCAST_CHANNEL_START" then
    if unit == "player" then castStart = now() end
  elseif e == "UNIT_SPELLCAST_SUCCEEDED" then
    if unit ~= "player" then return end
    local A = NP() and NP().API
    local nm = spellID and A and not (ns.IsSecret and ns.IsSecret(spellID)) and ns.Pcall(A.Name, spellID)
    local ct = castStart and (now() - castStart) or nil; castStart = nil
    if type(nm) == "string" and run and run.s[nm] then
      if DL() and DL().IsDummy and DL().IsDummy() then Cal.Cast(run, nm, ct) else run.offDummy = (run.offDummy or 0) + 1 end   -- a cast at something else is not counted
      if Cal.Done(run) then run.finished = true end
    end
    paint()
  elseif e == "PLAYER_REGEN_ENABLED" then
    if R.Sched and R.Sched.After then R.Sched.After(3.5, function() book(); if not active then restoreRecorder() end end) end
    paint()
  else
    -- cooldown and usable changes come in bursts: one repaint a moment later
    if R.Ev and R.Ev.Coalesce then R.Ev.Coalesce("labcal", 0.3, paint) else paint() end
  end
end
function Cal.Active() return active == true end
function Cal.Run() return run end
-- Cal.Start() -> true, or false and why. Out of combat (tooltips are read once).
function Cal.Start()
  if active then return true end
  if _G.InCombatLockdown and ns.Pcall(_G.InCombatLockdown) == true then return false, "Start it out of combat." end
  if DL() and DL().Available and not DL().Available() then return false, "COMING SOON on this game version: the lab needs the game's damage meter to measure." end
  local spells, why = Cal.Spells()
  if not spells then return false, why end
  run = Cal.NewRun(spells); run.t0 = now()
  active = true
  -- the fight recorder carries the numbers: switched on for the run, and put back as it was afterwards
  local N = ns.NPRec
  if N and N.On and N.Set then recWas = N.On() and true or false; if not recWas then pcall(N.Set, true) end end
  for _, e in ipairs(EVENTS) do R.Ev.On(e, "labcal", onEvent) end
  paint()
  return true
end
function Cal.Stop()
  if not active then return end
  active = false
  for _, e in ipairs(EVENTS) do R.Ev.Off(e, "labcal") end
  if _G.UnitAffectingCombat and ns.Pcall(_G.UnitAffectingCombat, "player") then
    -- the fight still has to end and be booked: one last look after it
    R.Ev.On("PLAYER_REGEN_ENABLED", "labcalend", function() R.Ev.Off("PLAYER_REGEN_ENABLED", "labcalend"); if R.Sched and R.Sched.After then R.Sched.After(3.5, function() book(); restoreRecorder() end) end end)
  else book(); restoreRecorder() end
  paint()
end
function Cal.Reset() Cal.Stop(); run = nil; paint() end
function Cal.SkipNow()
  if not (run and active) then return end
  local nm = Cal.Next(run, Cal.State)
  if nm then Cal.Skip(run, nm); if Cal.Done(run) then run.finished = true end end
  paint()
end
-- what the window says right now: { state, title, lines = {}, spell }
function Cal.Prompt()
  if not run then return { state = "idle", title = "Calibrate", lines = { "Stand at a training dummy, target it, press Start.", "Mentor names one ability at a time. You press it. Nothing is cast for you." } } end
  local done, total, un = Cal.Progress(run)
  local count = ("%d of %d done, %d casts"):format(done, total, run.casts)
  if run.finished or Cal.Done(run) then
    return { state = "done", title = "Done", lines = { count, run.fights > 0 and "Open the report." or "Leave combat: the damage is read when the fight ends. Then open the report." } }
  end
  if not active then return { state = "stopped", title = "Stopped", lines = { count, "Start goes on from here. Reset starts over." } } end
  local isDummy = DL() and DL().IsDummy and DL().IsDummy()
  if not isDummy then
    local has = _G.UnitExists and ns.Pcall(_G.UnitExists, "target")
    return { state = "target", title = "Target", lines = { has and "This is not a training dummy. Target a dummy: casts at anything else are not counted." or "Target a training dummy.", count } }
  end
  local nm, pass, waiting = Cal.Next(run, Cal.State)
  local lines = {}
  if nm then
    lines[1] = pass == 1 and "Press each ability once." or ("A few more: %d of %d."):format(run.s[nm].n, run.s[nm].want)
  else
    local w = {}
    for k, v in pairs(waiting or {}) do w[#w + 1] = k .. " (" .. (v == "power" and "not enough power" or v == "cooldown" and "on cooldown" or "not usable now") .. ")" end
    table.sort(w)
    lines[1] = "Wait: " .. (#w > 0 and table.concat(w, ", ") or "nothing can be pressed right now") .. ". It is asked again by itself."
  end
  lines[#lines + 1] = count
  if #un > 0 then lines[#lines + 1] = "Unmeasured: " .. table.concat(un, ", ") end
  if (run.offDummy or 0) > 0 then lines[#lines + 1] = ("%d cast(s) at something else were not counted."):format(run.offDummy) end
  return { state = nm and "press" or "wait", title = nm or "Wait", spell = nm, lines = lines }
end
function Cal.Lines()
  if not run then
    local p = Cal.Prompt()
    return { "Calibration test: a guided run on a training dummy. It only watches and prompts; it never casts for you.", p.lines[1], p.lines[2], "", "Start: the Calibrate button below, or the Lab action Calibrate." }
  end
  book()
  local o = Cal.ReportLines(run, expect, facts)
  local D = DL()
  if D and D.pausedWhy then o[#o + 1] = "Last fight: " .. tostring(D.pausedWhy) .. "." end
  return o
end
function Cal.Report() return table.concat(Cal.Lines(), "\n") end

-- ---------------------------------------------------------------------------------------------------------------------
-- the small window: what to press next, the count, what is still unmeasured, Start / Skip / Stop / Reset / Report
-- ---------------------------------------------------------------------------------------------------------------------
local win
local function icon(name)
  local t
  if _G.C_Spell and _G.C_Spell.GetSpellTexture then local ok, v = pcall(_G.C_Spell.GetSpellTexture, name); if ok then t = v end end
  if type(t) == "string" or type(t) == "number" then return t end
end
local function draw()
  local f = win; if not (f and f:IsShown()) then return end
  local p = Cal.Prompt()
  local tx = p.spell and icon(p.spell)
  if tx then f.ico:SetTexture(tx); f.ico:Show() else f.ico:Hide() end
  f.big:ClearAllPoints(); f.big:SetPoint("TOPLEFT", tx and 40 or 0, -6)
  f.big:SetText(p.title)
  local ac = R.Theme.AccentRGB()
  if p.state == "target" then f.big:SetTextColor(1, .45, .4) elseif p.state == "press" then f.big:SetTextColor(ac[1], ac[2], ac[3]) else f.big:SetTextColor(R.Theme.C("text")) end
  f.txt:SetText(table.concat(p.lines, "\n"))
  f.start:SetLabel(active and "Stop" or "Start")
  f.skip:SetShown(active and p.state == "press")
end
function Cal.Open()
  local W = R.Window
  if not win then
    win = W.New({ key = "labcal", title = "Calibrate", w = 320, h = 190 })
    local b = win.body
    win.ico = b:CreateTexture(nil, "ARTWORK"); win.ico:SetSize(32, 32); win.ico:SetPoint("TOPLEFT", 0, 0); win.ico:SetTexCoord(.08, .92, .08, .92)
    win.big = W.text(b, "GameFontNormalLarge", "accent"); win.big:SetJustifyH("LEFT"); win.big:SetWidth(270); win.big:SetWordWrap(false)
    win.txt = W.text(b, "GameFontHighlightSmall", "text"); win.txt:SetPoint("TOPLEFT", 0, -40); win.txt:SetPoint("RIGHT", b, "RIGHT", -2, 0); win.txt:SetJustifyH("LEFT"); win.txt:SetJustifyV("TOP")
    local function say(why) if why then win.txt:SetText(tostring(why)) end end
    win.start = W.Button(b, "Start", function() if active then Cal.Stop() else local ok, why = Cal.Start(); draw(); if not ok then say(why) end end end, 68, 20); win.start:SetPoint("BOTTOMLEFT", 0, 0); win.start.noIcon = true
    win.skip = W.Button(b, "Skip", function() Cal.SkipNow() end, 60, 20); win.skip:SetPoint("LEFT", win.start, "RIGHT", 4, 0); win.skip.noIcon = true
    win.reset = W.Button(b, "Reset", function() Cal.Reset() end, 60, 20); win.reset:SetPoint("LEFT", win.skip, "RIGHT", 4, 0); win.reset.noIcon = true
    win.rep = W.Button(b, "Report", function() R.TestWin.Copy(Cal.Report()) end, 68, 20); win.rep:SetPoint("LEFT", win.reset, "RIGHT", 4, 0); win.rep.noIcon = true
    W.Tip(win.start, "Start / Stop", "Start: begins (or goes on with) the guided run. Target a training dummy first, out of combat. Stop: ends the watching at once; what was measured is kept. Mentor never casts for you.")
    W.Tip(win.skip, "Skip", "Leaves the ability shown out of this run (for one you cannot use on a dummy, or do not want to press). It is listed as skipped in the report.")
    W.Tip(win.reset, "Reset", "Stops and forgets this run's counts. Damage per cast the lab already learned from the dummy fights stays in the lab.")
    W.Tip(win.rep, "Report", "Opens the calibration report as text you can copy: per spell the measured damage per cast, cast time and cost, against what the Theory tab expects, with anything more than 25% apart marked. Leave combat first: the damage is read when the fight ends.")
    local hov = CreateFrame("Frame", nil, b); hov:SetPoint("TOPLEFT", 0, 0); hov:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 0, 24); hov:EnableMouse(true)
    W.Tip(hov, "Calibrate", "The ability to press next, how far the run is, and which abilities are still unmeasured. An ability on cooldown or without enough power is passed over and asked again later. Casts at anything but a training dummy are not counted.")
    win:HookScript("OnHide", function() repaint = nil end)
  end
  repaint = draw
  win:Show(); if win.Raise then win:Raise() end
  draw()
end

AzerothMentor5NS.Mark("Lab/Calibrate")

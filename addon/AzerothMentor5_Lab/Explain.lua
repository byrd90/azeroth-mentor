-- Lab Explain (5.0): two read-only pages for the Rotation Lab window.
--  "How it works": the whole lab in plain words, one short step at a time, with your live numbers in each step.
--  "Coverage": is the lab getting the best and the most data it can? Every check says ok or not yet, why it matters, and what to do about it.
-- It only reads what the lab already stored. Nothing here runs on a timer and nothing is stored.
local ns = AzerothMentor5NS.L4
local E = {}
ns.LabExplain = E

local NEED = 8
local function DL() return ns.DamageLab end
local function L() return ns.db and ns.db.dmgLab or nil end
local function num(v) return type(v) == "number" and v or 0 end
local function bar(n, of) n = math.max(0, math.min(of, num(n))); return ("[%s%s] %s of %d"):format(("#"):rep(n), ("-"):rep(of - n), (n >= of and (tostring(of) .. "+") or tostring(n)), of) end
local function pct(a, b) return b > 0 and math.floor(a / b * 100 + .5) or 0 end

-- my fights that are long enough to measure
local function mine()
  local d, l = DL(), L(); local out = {}
  if not (d and l) then return out end
  for _, r in ipairs(l.log or {}) do if r.done and r.dur and r.dur >= 3 and (not d.Mine or d.Mine(r)) then out[#out + 1] = r end end
  return out
end

function E.CoverageData()
  local d, l = DL(), L()
  if not (d and l) then return nil end
  local out, todo, ok, total = {}, {}, 0, 0
  local checks = {}
  local function chk(good, label, detail, fix, na)
    if na then checks[#checks + 1] = { s = "na", label = label, detail = detail }; return end   -- information only: not counted, nothing to do
    total = total + 1; if good then ok = ok + 1 end
    checks[#checks + 1] = { s = good and "ok" or "no", label = label, detail = detail }
    if not good and fix then todo[#todo + 1] = fix end
  end
  local f = mine(); local n = #f
  local fair, short, lvAt, lvUp, packOne, mp, grp = 0, 0, 0, 0, 0, 0, 0
  local builds, curTh, onBuild = {}, nil, 0
  do local okB, b = pcall(d.Build); curTh = okB and type(b) == "table" and b.th or nil end
  for _, r in ipairs(f) do
    local lv = r.lv; local pk = r.pk
    if (type(lv) ~= "number" or math.abs(lv) <= 3) and (type(pk) ~= "number" or pk <= 2) and not r.gp then fair = fair + 1 end
    if r.gp then grp = grp + 1 end
    if r.dur < 10 then short = short + 1 end
    if type(lv) == "number" then if lv <= 0 then lvAt = lvAt + 1 else lvUp = lvUp + 1 end end
    if type(pk) ~= "number" or pk <= 1 then packOne = packOne + 1 end
    if r.m0 ~= nil then mp = mp + 1 end
    if r.th ~= nil then builds[tostring(r.th)] = true; if r.th == curTh then onBuild = onBuild + 1 end end
  end
  local nb = 0; for _ in pairs(builds) do nb = nb + 1 end

  chk((l.noMeter or 0) < 3, "The game gives the lab damage numbers", (l.noMeter or 0) < 3 and "Yes. Without these numbers nothing can be measured." or ("No: the last " .. l.noMeter .. " fights gave nothing. See the Status tab for the cause (another meter addon can be taking them)."), "Fix the damage number feed first (Status tab). Nothing else counts until it works.")
  chk(n >= 40, "Enough fights in total", ("%d fights measured. Each spell test needs %d with the spell and %d without, so about 40 fights fills a few tests."):format(n, NEED, NEED), "Play more: every normal fight over 3 seconds counts by itself.")
  local solo = n - grp
  chk(solo == 0 or pct(fair, solo) >= 60, "The solo fights are fair ones", ("%d of %d solo fights (%d%%) were against 1 or 2 mobs within 3 levels of you. A further %d fights were in a group: those are kept and tested on their own, so they are not wasted. Other fights are kept but not used for the main result."):format(fair, solo, pct(fair, solo), grp), "Pull ONE mob at your level when you are alone. Not 3 at once, not much higher or lower.")
  chk(n > 0 and pct(n - short, n) >= 60, "The fights are long enough", ("%d of %d fights lasted 10 seconds or more. Spells with a cooldown or a damage-over-time only show up in longer fights."):format(n - short, n), "Fight tougher mobs (a level above you, or an elite) so a fight lasts 10 seconds or more.")
  chk(lvAt >= 3 and lvUp >= 3, "A mix of mob levels", ("%d fights against mobs at or below your level, %d against higher ones. A mix proves the result is not a one-mob accident."):format(lvAt, lvUp), "Fight a few mobs one level above you as well as ones at your level.")
  chk(n > 0 and pct(mp, n) >= 50, "Your mana is readable", mp == 0 and n > 0 and "This game hides your mana in a fight, so the lab compares all fights instead. That is a limit of the game, not a problem. Nothing to do." or ("%d of %d fights had a readable mana at the start."):format(mp, n), "Nothing to do: the game may hide your mana.", mp == 0 and n > 0)
  chk(onBuild >= 16, "Enough fights on your current talents and gear", ("%d fights on this exact build (you have used %d builds). A change of talents starts a new set, because it is a different character."):format(onBuild, nb), "Stay on one talent build while the lab is testing. Do not respec in the middle of a test.")

  -- the spell tests
  local entries = d.Entries and d.Entries() or {}
  local dec, few, unc = 0, 0, 0
  for _, e in ipairs(entries) do if e.call == "few" then few = few + 1 elseif e.call == "unclear" then unc = unc + 1 else dec = dec + 1 end end
  chk(#entries > 0 and dec >= math.ceil(#entries * .6), "Spell tests that reached an answer", ("%d decided, %d still counting, %d not sure yet, of %d spells the lab can test."):format(dec, few, unc, #entries), "Keep the lab running. Press Start the lab, then fight; it rotates to the next spell by itself.")
  local sk = d.skipped or {}
  local skipped = num(sk.short) + num(sk.lv) + num(sk.pk) + num(sk.gp) + num(sk.th)
  chk(skipped <= math.max(3, n * .3), "Few fights thrown away", ("%d fights were recorded but not counted (too short %d, level %d, 3+ mobs %d, group %d, other talents %d)."):format(skipped, num(sk.short), num(sk.lv), num(sk.pk), num(sk.gp), num(sk.th)), "Match the fair-fight rules above and fewer fights are wasted.")
  -- the recorder (rule self-check)
  local N = ns.NPRec; local rec = l and ns.db.npRec and ns.db.npRec.fights or {}
  chk(#rec >= 10, "Recorded fights for the rule self-check", ("%d fights recorded. Mentor checks its own rules against them (%d problems found now)."):format(#rec, (N and N.Findings and #N.Findings() or 0)), "Press Record fights and fight with your usual rotation. Ten fights is a good start.")
  local w = d.WandCompare and d.WandCompare() or {}
  chk((w.lowWand or 0) >= 4 and (w.lowSpell or 0) >= 4, "Wand against spells (casters)", ("%d fights with the wand, %d without. Needs 4 of each. Not needed for classes without a wand."):format(num(w.lowWand), num(w.lowSpell)), "Casters: use the wand when you are low on mana in some fights, and spells in others.")

  return { checks = checks, todo = todo, ok = ok, total = total, fights = n, decided = dec, tests = #entries }
end
local MARK = { ok = "[ok]  ", no = "[  ]  ", na = "[i]  " }
local HOW = { "Press Start the lab and Record fights.", "Fight 20 mobs near your level with your normal rotation.", "Open the Coverage tab. Every red line says what is still missing.", "Repeat until the score stops going up. Then press Copy this page and send it. It holds every number." }
E.HowToCheck = HOW
function E.Coverage()
  local c = E.CoverageData(); if not c then return { "The lab is not available here." } end
  local out = { "IS THE LAB GETTING ALL THE DATA IT CAN?", "Each line is a check. [ok] is good. [  ] is not yet. [i] is information only.", "" }
  for _, k in ipairs(c.checks) do out[#out + 1] = MARK[k.s] .. k.label; out[#out + 1] = "        " .. k.detail end
  out[#out + 1] = ""; out[#out + 1] = ("SCORE: %d of %d checks are ok."):format(c.ok, c.total); out[#out + 1] = ""
  if #c.todo > 0 then out[#out + 1] = "WHAT TO DO NEXT, MOST IMPORTANT FIRST"; for i, t in ipairs(c.todo) do out[#out + 1] = ("  %d.  %s"):format(i, t) end
  else out[#out + 1] = "Nothing missing. Keep playing and the lab keeps learning." end
  out[#out + 1] = ""; out[#out + 1] = "HOW TO CHECK THE LAB YOURSELF"
  for i, t in ipairs(HOW) do out[#out + 1] = ("  %d.  %s"):format(i, t) end
  return out
end

-- the lab in plain steps: { title, say (what it does), live (your numbers right now), bars = { {label, n, of} } }
function E.ExplainData()
  local d, l = DL(), L()
  if not (d and l) then return nil end
  local steps = {}
  local on = d.On and d.On() == true
  local N = ns.NPRec; local recOn = N and N.On and N.On() == true
  local n = #mine()
  steps[#steps + 1] = { "The lab watches you fight", "You just play. Every fight that lasts 3 seconds or more is counted.",
    ("The lab is %s. Recording is %s. Fights counted so far: %d."):format(on and "RUNNING" or "WAITING", recOn and "ON" or "off", n) }
  local spell = l.spell
  local live2
  if spell and on then
    local now = d.now and d.now.spell == spell and d.now.skip
    live2 = ("Testing %s. This fight: %s."):format(tostring(spell), now and "DO NOT use it (it is hidden)" or "use it as normal")
  else live2 = "Nothing is being tested. " .. ((ns.DamageLab and ns.DamageLab.OffReason and ns.DamageLab.OffReason()) or "") end
  steps[#steps + 1] = { "It hides ONE spell on some fights", "Like asking: do I really need this spell? On some fights Mentor does not show you that spell. On the other fights it shows it as normal.", live2 }
  local c = spell and d.Compare and d.Compare(spell) or nil
  steps[#steps + 1] = { "It counts the damage each second", "After every fight it writes down one number: how much damage per second did I do?",
    (c and c.n1) and ("With %s: %.0f damage per second (%d fights). Without it: %.0f (%d fights)."):format(tostring(spell), num(c.m1), num(c.n1), num(c.m2), num(c.n2)) or "No numbers yet." }
  steps[#steps + 1] = { "It does this 8 times each way", "One fight can be lucky. Eight fights each way make the luck cancel out.", nil,
    (c and c.n1) and { { "With it", c.n1, NEED }, { "Without it", c.n2, NEED } } or nil }
  local words = { better = "BETTER. You do more damage with it. Keep it.", worse = "WORSE. You do less damage with it. Mentor stops suggesting it that way.", same = "SAME. It makes no difference.", unclear = "NOT SURE yet. It asks for more fights.", few = "Still counting. Not enough fights yet." }
  steps[#steps + 1] = { "It decides", "Three answers. BETTER: you do more damage with the spell. SAME: it makes no difference. NOT SURE: it needs more fights.", c and c.call and ("Right now: " .. (words[c.call] or tostring(c.call))) or nil }
  local done = 0; for sp, dd in pairs(l.done or {}) do if sp ~= d.PLACEBO and d.DoneMine and d.DoneMine(sp, dd) then done = done + 1 end end
  local fixes = 0; do local RA = ns.RuleAudit; local okT, t = pcall(function() return RA and RA.Table and RA.Table() end); if okT and type(t) == "table" and type(t.relax) == "table" then for _ in pairs(t.relax) do fixes = fixes + 1 end end end   -- the fixes live per character (this read a table that never existed, so it always said 0)
  local nxt = d.Opt and d.Opt("rotate") and spell and d.NextSpell and d.NextSpell(spell)
  steps[#steps + 1] = { "It teaches itself", "A clear answer becomes a rule. Mentor uses the rule by itself the next time. A rule can be undone. Then the lab moves on to the next spell.",
    ("%d finished tests turned into rules. %d rules repaired by the self-check.%s"):format(done, fixes, nxt and ("  Up next: " .. tostring(nxt)) or "") }
  local fnd = N and N.Findings and N.Findings() or {}
  steps[#steps + 1] = { "It checks itself too", "With Record fights on, Mentor compares what it advised with what you did. If a rule never fires when it should, it tells you, and where it is safe it fixes the rule.",
    ("%d fights recorded, %d problems found."):format(#(ns.db and ns.db.npRec and ns.db.npRec.fights or {}), #fnd) }
  return steps
end
E.WhatToDo = { "Press Start the lab and Record fights.", "Fight mobs near your level, one or two at a time.", "Use your spells as Mentor shows them. When one is hidden, leave it alone.", "Look at the Session tab for the exact next step, and at the Coverage tab to see what data is still missing." }
function E.Explain()
  local st = E.ExplainData(); if not st then return { "The lab is not available here." } end
  local out = { "HOW THE ROTATION LAB WORKS", "It is a game of with and without. Read the steps in order. The line marked Now is your own number, right now.", "" }
  for i, x in ipairs(st) do
    out[#out + 1] = ("STEP %d.  %s."):format(i, x[1]); out[#out + 1] = "  " .. x[2]; if x[3] then out[#out + 1] = "  Now: " .. x[3] end
    if x[4] then for _, b in ipairs(x[4]) do out[#out + 1] = ("  %s: [%s%s] %d of %d"):format(b[1], ("#"):rep(math.max(0, math.min(b[3], num(b[2])))), ("-"):rep(b[3] - math.max(0, math.min(b[3], num(b[2])))), num(b[2]), b[3]) end end
    out[#out + 1] = ""
  end
  out[#out + 1] = "WHAT DO I DO?"; for i, t in ipairs(E.WhatToDo) do out[#out + 1] = ("  %d.  %s"):format(i, t) end
  return out
end
if AzerothMentor5NS.Mark then AzerothMentor5NS.Mark("Lab/Explain") end

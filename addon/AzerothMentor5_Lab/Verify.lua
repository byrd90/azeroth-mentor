-- Rotation lab: list-versus-list verification and the hands-off loop (4.6.121).
-- 1) Out of combat, once per build (level band, talents, gear), the simulator (Lab/Optimize.lua) looks for a better rotation list than the guide.
-- 2) A finding is only a hypothesis. It is checked in your own fights: one fight with the guide list, the next with the new list, in seeded random blocks of two
--    (so mana, cooldowns and mobs cannot line up with one side). Both lists are good lists, so the cost to you is small (no spell is held back).
-- 3) Analysis is on the assigned list (intention to treat), on the log of damage per second, adjusted only for things known before the fight
--    (level gap, pack at the pull, starting mana), with sequential limits (8, 12 and 15+ fights per side) so peeking does not create false wins.
-- 4) A proven list goes to Lab/Versions.lua, which uses it only when you have no custom list and rolls it back by itself if your damage drops.
local ns = AzerothMentor5NS.L4
local W = {}
ns.LabVerify = W

local function DL() return ns.DamageLab end
local function NP() return AzerothMentor5NS.NP end
local function L() return ns.db and ns.db.dmgLab or nil end

local function specKey() local n = NP(); local Pr = n and n.Profiles; return Pr and Pr.ActiveSpecKey and Pr.ActiveSpecKey() or nil end
local function guideRules(key)
  local n = NP(); local Pr = n and n.Profiles
  if not (Pr and Pr.Rules) then return nil end
  return Pr.Rules(key)   -- the base list (your custom list if you made one, else the guide); never the lab overlay
end
local function copyRules(t)
  local out = {}
  for i, r in ipairs(t or {}) do local c = {}; for k, v in pairs(r) do c[k] = (type(v) == "table") and { unpack(v) } or v end out[i] = c end
  return out
end

-- ---------------------------------------------------------------------------------------------------------------------
-- 1) find
-- ---------------------------------------------------------------------------------------------------------------------
-- a short log of what the lab decided and why (shown in Debug > Rotation lab tools > Thinking)
function W.Note(text)
  local l = L(); if not l then return end
  l.decisions = l.decisions or {}
  l.decisions[#l.decisions + 1] = { t = (_G.time and _G.time()) or 0, s = tostring(text) }
  while #l.decisions > 40 do table.remove(l.decisions, 1) end
end
local running, job
-- 5.0.187: THE DRIVER. The optimizer is a time-sliced job (about 2 ms of work per step) that something has to keep stepping. The 5.0 port started the job and
-- never stepped it, so "Search for better rotation lists by simulation" has not run once (the saved lab has no simulator result at all), and "running" stayed
-- set for the whole session. One short step every 50 ms, only out of combat; a fight pauses it and it carries on afterwards.
local function drive()
  if not running or not job then return end
  local T = _G.C_Timer; if not (T and T.After) then running = false; return end
  if _G.InCombatLockdown and _G.InCombatLockdown() then T.After(3, drive); return end
  local ok, more = pcall(ns.LabOpt.Step, job)
  if not ok then running = false; job = nil; if ns.Log then ns.Log("error", "rotation lab optimizer step: " .. tostring(more)) end return end
  if more then T.After(0.05, drive) else job = nil end
end
function W.Running() return running and true or false end
function W.Maybe()
  local l = L(); local d = DL()
  if running or not (l and d and d.On and d.On() and d.Opt("model")) then return end
  if not (ns.LabOpt and ns.LabOpt.Start and ns.LabFacts) then return end
  if _G.InCombatLockdown and _G.InCombatLockdown() then return end
  if l.vtest then return end
  local key = specKey(); if not key then return end
  local n = NP(); local Pr = n and n.Profiles
  if Pr and Pr.IsCustom and Pr.IsCustom(key) then return end   -- never second-guess a list you wrote yourself
  local bk = ns.LabFacts.BuildKey2()
  if l.optKey == bk then return end
  local guide = guideRules(key); if not (guide and #guide > 0) then return end
  running = true
  local role; do local okS, sp = pcall(function() return Pr and Pr.ActiveSpec and Pr.ActiveSpec() end); role = okS and type(sp) == "table" and sp.role or nil end
  local function finished(res)
    l.optKey = bk; l.optN = (l.optN or 0) + 1
    if type(res) ~= "table" then return end
    -- the optimizer hands back its range as { low, high } (a list). This used to read res.ci.lo (always nil, so no result could ever pass the bar)
    -- and res.ciFacts.lo (ciFacts is true / false, so a real finding raised an error and was dropped).
    local ci = type(res.ci) == "table" and res.ci or {}
    local lo, hi = tonumber(ci[1] or ci.lo) or 0, tonumber(ci[2] or ci.hi) or 0
    -- the two full results carry one number per simulated fight; only the summary is saved
    local function brief(r) if type(r) ~= "table" then return nil end return { dps = r.dps, sd = r.sd, se = r.se, n = r.n, spk = r.spk, casts = r.casts } end
    l.optRes = { key = key, gain = res.gain or 0, lo = lo, hi = hi, moves = res.moves or {}, unc = res.uncertainty, at = (_G.time and _G.time()) or 0,
      evals = res.evals, seconds = res.seconds, base = brief(res.base), best = brief(res.best), ciFacts = res.ciFacts and true or nil, note = res.note or res.error, nmoves = res.moves and #res.moves or 0,
      candidate = (type(res.candidate) == "table") and { gain = res.candidate.gain, moves = res.candidate.moves } or nil }
    local pass = (res.gain or 0) >= 0.03 and lo > 0 and res.moves and #res.moves > 0 and res.rules
    W.Note(("Simulator for %s: best alternative %+.1f%% (range %+.1f%% to %+.1f%%), %d move(s). Bar: at least +3%% and range above zero. %s"):format(tostring(key), (res.gain or 0) * 100, lo * 100, hi * 100, res.moves and #res.moves or 0,
      pass and ((d.Opt("verify") or res.gain > 0.5) and "Passed: sent to a test in your fights." or "Passed: used straight away (verification is off).") or (res.note or res.error or "Below the bar: list left alone.")))
    if pass then
      if d.Opt("verify") or res.gain > 0.5 then W.Begin(key, res)
      elseif ns.LabVersions then ns.LabVersions.Activate(key, res.rules, { source = "model", gain = res.gain, lo = lo, hi = hi, moves = res.moves }) end
    end
  end
  local ok, err = pcall(ns.LabOpt.Start, copyRules(guide), { seed = #bk * 7919 + (l.optN or 0), objective = "dps", role = role }, function(res)
    running = false
    local okF, eF = pcall(finished, res)   -- a problem in the write-up must not leave the lab thinking a search is still running
    if not okF then l.optKey = bk; if ns.Log then ns.Log("error", "rotation lab optimizer result: " .. tostring(eF)) end end
  end)
  if not ok then running = false; job = nil; if ns.Log then ns.Log("error", "rotation lab optimizer: " .. tostring(err)) end return end
  job = err   -- pcall's second result is the job
  drive()
end
-- call this a few seconds after a fight ended (out of combat); costs nothing when there is nothing to do
function W.After()
  if not (_G.C_Timer and _G.C_Timer.After) then return end
  _G.C_Timer.After(4, function() pcall(W.Maybe) end)
end

-- ---------------------------------------------------------------------------------------------------------------------
-- 2) test
-- ---------------------------------------------------------------------------------------------------------------------
function W.Begin(key, res)
  local l = L(); if not l then return end
  l.vtest = { spec = key, list = res.rules, moves = res.moves, gain = res.gain, lo = res.ci and (res.ci[1] or res.ci.lo), hi = res.ci and (res.ci[2] or res.ci.hi), rows = {}, q = {}, at = (_G.time and _G.time()) or 0, bk = ns.LabFacts.BuildKey2() }
end
function W.Active() local l = L(); return l and l.vtest or nil end

-- called at the pull: true when this fight belongs to a list test (the spell test then waits)
function W.Pick(cur)
  local l = L(); local vt = l and l.vtest
  if not vt then return false end
  if vt.spec ~= specKey() or vt.bk ~= ns.LabFacts.BuildKey2() then W.Stop("the character changed (level band, talents, gear or spec)"); return false end
  if not vt.q[1] then local a = DL().Rand() < 0.5; vt.q = { a, not a } end
  local useB = table.remove(vt.q, 1)
  cur.varm = useB and "B" or "A"
  local n = NP(); local API = n and n.API
  if API then API.labList = useB and { key = vt.spec, rules = vt.list } or nil end
  if n and n.Engine and n.Engine.Invalidate then pcall(n.Engine.Invalidate) end
  return true
end
function W.Clear()
  local n = NP(); local API = n and n.API
  if API and API.labList then API.labList = nil; if n.Engine and n.Engine.Invalidate then pcall(n.Engine.Invalidate) end end
end
function W.Stop(why)
  local l = L(); if l then l.vtest = nil end
  W.Clear()
  if ns.Log and why then ns.Log("info", "rotation lab list test stopped: " .. tostring(why)) end
end

function W.Record(cur, got)
  local l = L(); local vt = l and l.vtest
  if not (vt and cur and cur.varm and got and got.done and got.dur and got.dur >= 3 and got.done > 0) then return end
  local lvd = DL().LevelDiff and DL().LevelDiff(cur) or nil
  local pk = cur.pk0 or cur.pk or 1
  if type(cur.gp) == "number" and cur.gp > 1 then return end   -- solo fights only (group fights have other players' damage around)
  if type(lvd) == "number" and (lvd > 4 or lvd < -7) then return end
  if type(pk) == "number" and pk > 3 then return end
  vt.rows[#vt.rows + 1] = { b = cur.varm == "B", dps = got.done / got.dur, lvd = lvd or 0, pk = pk, m0 = cur.m0 or 100, ord = #vt.rows + 1 }
  while #vt.rows > 200 do table.remove(vt.rows, 1) end
  pcall(W.Analyze)
end

-- ---------------------------------------------------------------------------------------------------------------------
-- 3) analyze
-- ---------------------------------------------------------------------------------------------------------------------
function W.Compare(rows)
  local d = DL()
  local a, b = {}, {}
  for _, r in ipairs(rows) do local g = r.b and b or a; g[#g + 1] = r.dps end
  local function ms(t) local n = #t; if n == 0 then return 0, 0, 0 end local m = 0; for _, x in ipairs(t) do m = m + x end m = m / n local q = 0; for _, x in ipairs(t) do q = q + (x - m) ^ 2 end return n, m, n > 1 and math.sqrt(q / (n - 1)) or 0 end
  local nA, mA = ms(a); local nB, mB = ms(b)
  local out = { nA = nA, nB = nB, mA = mA, mB = mB, call = "few" }
  local n = math.min(nA, nB)
  if n < 8 then return out end
  local X, y = {}, {}
  local mo = 0; for _, r in ipairs(rows) do mo = mo + r.ord end mo = mo / #rows
  local function col(fn) local c, any = {}, false; for i, r in ipairs(rows) do c[i] = fn(r); if c[i] ~= c[1] then any = true end end return any and c or nil end
  local cols = { col(function(r) return r.b and 1 or 0 end), col(function(r) return r.lvd end), col(function(r) return r.pk - 1 end), col(function(r) return r.m0 / 100 end), (#rows >= 12) and col(function(r) return r.ord - mo end) or nil }
  local list = {}; for i = 1, 5 do if cols[i] then list[#list + 1] = cols[i] end end
  local hasB = cols[1] ~= nil
  for i, r in ipairs(rows) do local row = { 1 }; for j, c in ipairs(list) do row[j + 1] = c[i] end X[i] = row; y[i] = math.log(math.max(r.dps, 0.01)) end
  if not hasB then return out end
  local beta, bse, bdf = d.OLS(X, y)
  if not (beta and bdf and bdf >= 5) then return out end
  local est, se = beta[2], bse[2]   -- log ratio B over A
  local tc = math.max(d.TCrit(bdf), d.SeqCrit(n))
  out.est = math.exp(est) - 1; out.lo = math.exp(est - tc * se) - 1; out.hi = math.exp(est + tc * se) - 1
  out.t = se > 0 and est / se or 0; out.p = d.PValue(out.t)
  local margin = 0.02
  if out.lo > 0 then out.call = "better" elseif out.hi < 0 then out.call = "worse" elseif out.lo > -margin and out.hi < margin then out.call = "same" else out.call = "unclear" end
  return out
end

function W.Analyze()
  local l = L(); local vt = l and l.vtest; if not vt then return end
  local c = W.Compare(vt.rows)
  vt.last = c
  local n = math.min(c.nA, c.nB)
  if c.call == "better" and c.lo >= 0.01 then   -- proven, and the gain is worth having
    local V = ns.LabVersions
    W.Note(("List test finished: the lab list WON (%d vs %d fights, %+.1f%%, range %+.1f%% to %+.1f%%, p=%.3f). It replaces the built-in list."):format(c.nA, c.nB, c.est * 100, c.lo * 100, c.hi * 100, c.p or 1))
    if V and V.Activate then V.Activate(vt.spec, vt.list, { source = "verified", gain = c.est, lo = c.lo, hi = c.hi, moves = vt.moves }) end
    l.vdone = l.vdone or {}; l.vdone[#l.vdone + 1] = { bk = vt.bk, call = "better", est = c.est, lo = c.lo, hi = c.hi, nA = c.nA, nB = c.nB, p = c.p }
    W.Stop("proven better")
  elseif c.call == "worse" or c.call == "same" or (c.call == "unclear" and n >= 30) then
    W.Note(("List test finished: %s (%d vs %d fights, %s). The built-in list was kept."):format(c.call, c.nA, c.nB, c.est and ("%+.1f%%, range %+.1f%% to %+.1f%%"):format(c.est * 100, c.lo * 100, c.hi * 100) or "no estimate"))
    l.vdone = l.vdone or {}; l.vdone[#l.vdone + 1] = { bk = vt.bk, call = c.call, est = c.est, lo = c.lo, hi = c.hi, nA = c.nA, nB = c.nB, p = c.p }
    while #l.vdone > 30 do table.remove(l.vdone, 1) end
    W.Stop("the new list was not better (" .. c.call .. ")")
  end
end

function W.Lines()
  local out = {}
  local l = L(); if not l then return out end
  if running then out[#out + 1] = "  Simulator: searching now (a little at a time, only while you are not fighting)." end
  local mine = specKey()      -- 5.0.566: this data is kept for the whole account: lines about another class's spec (a Hunter's in a Warlock's report) are not shown
  if l.optRes and (not mine or l.optRes.key == mine) then out[#out + 1] = ("  Simulator: %s %+.1f%% predicted (95%% range %+.1f%% to %+.1f%%)%s%s"):format(tostring(l.optRes.key), (l.optRes.gain or 0) * 100, (l.optRes.lo or 0) * 100, (l.optRes.hi or 0) * 100, (#(l.optRes.moves or {}) > 0) and (": " .. table.concat(l.optRes.moves, "; ")) or "", l.optRes.note and ("  (" .. tostring(l.optRes.note) .. ")") or "") end
  local shown = 0
  for i = #(l.decisions or {}), 1, -1 do
    local tx = tostring(l.decisions[i].s)
    if not mine or tx:find(" for " .. tostring(mine) .. ":", 1, true) or not tx:find(" for [%w_]+:") then table.insert(out, #out + 1 - shown, "  Decision: " .. tx); shown = shown + 1; if shown >= 5 then break end end
  end
  local vt = l.vtest
  if vt then
    local c = vt.last or { nA = 0, nB = 0 }
    out[#out + 1] = ("  List test running: built-in list %d fights, new list %d fights.%s"):format(c.nA or 0, c.nB or 0, c.est and (" So far %+.1f%% (range %+.1f%% to %+.1f%%)"):format(c.est * 100, c.lo * 100, c.hi * 100) or " Needs 8 each.") end
  for _, v in ipairs(l.vdone or {}) do out[#out + 1] = ("  Finished list test: %s %s%s"):format(v.call, v.est and ("%+.1f%%"):format(v.est * 100) or "", (" (%d vs %d fights)"):format(v.nA or 0, v.nB or 0)) end
  return out
end

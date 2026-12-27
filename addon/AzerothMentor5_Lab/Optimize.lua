-- Rotation Lab, optimizer (LAB_DESIGN.md 2(b), patches 6 and 9): searches the NextPress rule DSL itself for a list that beats
-- the guide default in ns.LabSim, with common random numbers, a paired bootstrap and Facts resampling for the interval.
-- Advice only: it never applies anything. Nothing runs at load time. No class-specific code.
--
-- MOVES (all on copies; the guide table is never changed)
--   turn a row off / back on; move a row above the previous live row (or the one before it); step a threshold
--   (refresh, spare, pmin, pbelow, manaAbove, manaBelow, exec, tAbove, cpMin, cpMax) by +/- one step; add a threshold
--   (manaAbove=20 on mana spenders, tAbove=25 and refresh=2 on DoT / debuff rows); remove a threshold; add an on-use item
--   row { item = { id }, tier = "e", note } at the top for each ns.LabFacts.OnUseGear() entry the list has no row for.
-- SEARCH: greedy best-improvement from the guide, then first-improvement local search in random order (with larger moves),
--   every candidate on the same seeded fights (opts.searchFights, default 60). Then the winner and the guide are both
--   re-run on fresh fights (opts.fights, default 200) for the verdict. The guide is returned unless the interval is above 0.
local ns = AzerothMentor5NS.L4
ns = ns or {}
local LabOpt = {}
ns.LabOpt = LabOpt

local floor, sqrt, abs = math.floor, math.sqrt, math.abs
local pairs, ipairs, type, tostring, tonumber = pairs, ipairs, type, tostring, tonumber
local clock = (_G.debugprofilestop and function() return _G.debugprofilestop() / 1000 end) or (os and os.clock) or function() return 0 end
local co = coroutine

-- ---------------------------------------------------------------------------------------------------------------------
-- small helpers
-- ---------------------------------------------------------------------------------------------------------------------
local function copyRow(r) local t = {}; for k, v in pairs(r) do t[k] = v end return t end
local function copyList(l) local t = {}; for i, r in ipairs(l) do t[i] = r end return t end
local function valKey(v)
  if type(v) == "table" then local p = {}; for i, x in ipairs(v) do p[i] = tostring(x) end return "{" .. table.concat(p, ",") .. "}" end
  return tostring(v)
end
local function rowKey(r)
  local ks = {}
  for k in pairs(r) do if k ~= "noPowerFor" then ks[#ks + 1] = k end end
  table.sort(ks)
  for i, k in ipairs(ks) do ks[i] = k .. "=" .. valKey(r[k]) end
  return table.concat(ks, ";")
end
local function listKey(l) local p = {}; for i, r in ipairs(l) do p[i] = rowKey(r) end return table.concat(p, "|") end
LabOpt.ListKey = listKey

local function itemIds(r) if type(r.item) == "table" then return r.item end if r.item then return { r.item } end return {} end
local function rowName(r) return r.spell or r.note or (r.item and ("item " .. tostring(itemIds(r)[1]))) or "?" end

-- relative gain of B over A for the objective (dps: more is better; spk: fewer seconds per kill is better)
local function relGain(objective, a, b)
  if objective == "spk" then if b <= 0 then return 0 end return a / b - 1 end
  if a <= 0 then return (b > 0) and 1 or 0 end
  return b / a - 1
end

-- ---------------------------------------------------------------------------------------------------------------------
-- the job: budget, time slicing, memo
-- ---------------------------------------------------------------------------------------------------------------------
local function newJob(guide, opts)
  opts = opts or {}
  local job = {
    guide = guide, opts = opts, spent = 0, sliceStart = clock(), max = opts.maxSeconds or 0.5, evals = 0, maxEvals = opts.maxEvals,
    sliced = false, slice = (opts.sliceMs or 2) / 1000, memo = {}, objective = opts.objective == "spk" and "spk" or "dps",
    seed = floor(opts.seed or 1), nSearch = opts.searchFights or 60, nFinal = opts.fights or 200,
  }
  if job.nSearch > job.nFinal then job.nSearch = job.nFinal end
  return job
end
local function elapsed(job) return job.spent + (clock() - job.sliceStart) end
local function outOfBudget(job) return elapsed(job) >= job.max or (job.maxEvals ~= nil and job.evals >= job.maxEvals) end
local function pause(job)   -- Step() books the slice's time when the coroutine comes back
  if job.sliced and clock() - job.sliceStart >= job.slice then co.yield() end
end

-- one simulation, memoized on (list, fights, seed, facts tag)
local function eval(job, list, n, seed, facts, tag)
  local key = (tag or "") .. "#" .. n .. "#" .. seed .. "#" .. listKey(list)
  local m = job.memo[key]
  if m then return m end
  job.evals = job.evals + 1
  local r = ns.LabSim.Run(list, { seed = seed, fights = n, objective = job.objective, facts = facts or job.opts.facts, refDps = job.refDps,
    useCDs = job.opts.useCDs, latency = job.opts.latency, onFight = job.onFight })
  job.memo[key] = r
  return r
end

-- ---------------------------------------------------------------------------------------------------------------------
-- moves
-- ---------------------------------------------------------------------------------------------------------------------
-- numeric fields: step, min, max, and whether the value is a { TYPE, n } pair
local NUM = {
  refresh = { step = 1, lo = 0, hi = 60 }, manaAbove = { step = 10, lo = 0, hi = 95 }, manaBelow = { step = 10, lo = 5, hi = 100 },
  exec = { step = 5, lo = 5, hi = 95 }, tAbove = { step = 5, lo = 0, hi = 95 }, cpMin = { step = 1, lo = 1, hi = 5 }, cpMax = { step = 1, lo = 0, hi = 5 },
  spare = { step = 10, lo = 0, hi = 1000, pair = true }, pmin = { step = 10, lo = 0, hi = 1000, pair = true }, pbelow = { step = 10, lo = 5, hi = 1000, pair = true },
}
local NUM_ORDER = { "refresh", "manaAbove", "manaBelow", "exec", "tAbove", "cpMin", "cpMax", "spare", "pmin", "pbelow" }
local REMOVABLE = { manaAbove = true, tAbove = true, spare = true, pmin = true, exec = true }
local STEPS, STEPS_WIDE = { -2, -1, 1, 2 }, { -3, -2, -1, 1, 2, 3 }
local function numOf(r, k) local v = r[k]; if NUM[k].pair then return type(v) == "table" and tonumber(v[2]) or nil end return tonumber(v) end
local function setNum(r, k, v) if NUM[k].pair then r[k] = { r[k][1], v } else r[k] = v end end

local function liveIdx(rows) local t = {}; for i, x in ipairs(rows) do if x.live then t[#t + 1] = i end end return t end

-- every move from the current list: { kind, i, j?, field?, value?, row? }
local function genMoves(job, cur, rows, wide)
  local out = {}
  local live = liveIdx(rows)
  for li, i in ipairs(live) do
    local r = cur[i]
    if r.off then out[#out + 1] = { kind = "on", i = i } else out[#out + 1] = { kind = "off", i = i } end
    if li > 1 then out[#out + 1] = { kind = "move", i = i, j = live[li - 1] } end
    if wide and li > 2 then out[#out + 1] = { kind = "move", i = i, j = live[li - 2] } end
    if wide and li > 3 then out[#out + 1] = { kind = "move", i = i, j = live[li - 3] } end
    if not r.off then
      for _, k in ipairs(NUM_ORDER) do
        local v = numOf(r, k)
        if v then
          local d = NUM[k]
          for _, mul in ipairs(wide and STEPS_WIDE or STEPS) do   -- two-step moves too: cast/tick alignment makes plateaus
            local nv = v + mul * d.step
            if nv >= d.lo and nv <= d.hi then out[#out + 1] = { kind = "num", i = i, field = k, value = nv } end
          end
          if REMOVABLE[k] then out[#out + 1] = { kind = "num", i = i, field = k, value = false } end
        end
      end
      local x = rows[i]
      if x.mana and r.manaAbove == nil and r.manaBelow == nil then out[#out + 1] = { kind = "num", i = i, field = "manaAbove", value = 20, add = true } end
      if (x.dot or x.debuff) and r.tAbove == nil and r.debuff then out[#out + 1] = { kind = "num", i = i, field = "tAbove", value = 25, add = true } end
      if r.debuff and r.refresh == nil then out[#out + 1] = { kind = "num", i = i, field = "refresh", value = 2, add = true } end
    end
  end
  -- on-use gear the list has no row for (patch 9)
  for _, g in ipairs(job.gear or {}) do
    local have = false
    for _, r in ipairs(cur) do for _, id in ipairs(itemIds(r)) do if id == g.id then have = true end end end
    if not have and g.id then out[#out + 1] = { kind = "item", row = { item = { g.id }, tier = "e", note = g.spell or ("item " .. tostring(g.id)) }, gid = g.id } end
  end
  return out
end

-- apply a move: returns the new list and the new ids (ids[i] = the guide row index, or "new:<id>" for an added row)
local function apply(cur, ids, m)
  local l, d = copyList(cur), copyList(ids)
  if m.kind == "off" then local r = copyRow(l[m.i]); r.off = true; l[m.i] = r
  elseif m.kind == "on" then local r = copyRow(l[m.i]); r.off = nil; l[m.i] = r
  elseif m.kind == "move" then
    local r, id = table.remove(l, m.i), table.remove(d, m.i)
    table.insert(l, m.j, r); table.insert(d, m.j, id)
  elseif m.kind == "num" then
    local r = copyRow(l[m.i])
    if m.value == false then r[m.field] = nil
    elseif m.add and NUM[m.field].pair then r[m.field] = { "MANA", m.value }
    elseif m.add then r[m.field] = m.value
    else setNum(r, m.field, m.value) end
    l[m.i] = r
  elseif m.kind == "item" then
    table.insert(l, 1, m.row); table.insert(d, 1, "new:" .. tostring(m.gid))
  end
  return l, d
end

-- ---------------------------------------------------------------------------------------------------------------------
-- human-readable differences between the guide and the result
-- ---------------------------------------------------------------------------------------------------------------------
local function labeler(list)
  local count = {}
  for _, r in ipairs(list) do local n = rowName(r); count[n] = (count[n] or 0) + 1 end
  return function(r, idx) local n = rowName(r); if count[n] > 1 and idx then return n .. " (row " .. tostring(idx) .. ")" end return n end
end
local function describeNum(name, k, v, r)
  if v == nil then
    if k == "manaAbove" then return name .. " at any mana" end
    if k == "tAbove" then return name .. " even on a dying target" end
    if k == "exec" then return name .. " at any target health" end
    return "removed the " .. k .. " condition on " .. name
  end
  if k == "refresh" then return "refresh " .. name .. " at " .. v .. "s" end
  if k == "manaAbove" then return "dropped " .. name .. " below " .. v .. "% mana" end
  if k == "manaBelow" then return name .. " only below " .. v .. "% mana" end
  if k == "exec" then return name .. " only below " .. v .. "% target health" end
  if k == "tAbove" then return "skip " .. name .. " when the target is below " .. v .. "%" end
  if k == "cpMin" then return name .. " at " .. v .. "+ combo points" end
  if k == "cpMax" then return name .. " at " .. v .. " combo points or fewer" end
  local t = type(r[k]) == "table" and tostring(r[k][1]):lower() or "power"
  if k == "spare" then return name .. " only with " .. v .. " " .. t .. " spare" end
  if k == "pmin" then return name .. " only with " .. t .. " " .. v .. "+" end
  if k == "pbelow" then return name .. " only while " .. t .. " is below " .. v end
  return name .. ": " .. k .. " " .. tostring(v)
end
local function describe(guide, best, ids, rows)
  local out = {}
  local L = labeler(guide)
  for pos, r in ipairs(best) do
    local id = ids[pos]
    if type(id) ~= "number" then
      out[#out + 1] = "added " .. rowName(r) .. " (on-use item) " .. (pos == 1 and "at the top" or ("at row " .. pos))
    else
      local g = guide[id]
      local name = L(g, id)
      if (g.off and true or false) ~= (r.off and true or false) then out[#out + 1] = (r.off and "dropped " or "turned back on ") .. name end
      for _, k in ipairs(NUM_ORDER) do
        local a, b = g[k] ~= nil and numOf(g, k) or nil, r[k] ~= nil and numOf(r, k) or nil
        if a ~= b then out[#out + 1] = describeNum(name, k, b, r) end
      end
    end
  end
  -- order: a live row that now sits directly above a row it was below in the guide
  local prev
  for pos, r in ipairs(best) do
    if rows[pos] and rows[pos].live and not r.off then
      local id = ids[pos]
      if prev and type(id) == "number" and type(prev.id) == "number" and prev.id > id then
        out[#out + 1] = "moved " .. L(guide[prev.id], prev.id) .. " above " .. L(guide[id], id)
      end
      prev = { id = id }
    end
  end
  return out
end

-- ---------------------------------------------------------------------------------------------------------------------
-- statistics: paired bootstrap over the common-random-number fights, Facts resampling, sensitivity
-- ---------------------------------------------------------------------------------------------------------------------
local function series(job, r) return job.objective == "spk" and r.perSpk or r.perFight end
local function pairedBoot(job, ra, rb, B)
  local a, b = series(job, ra), series(job, rb)
  local n = #a; if #b < n then n = #b end
  if n < 2 then return 0, 0 end
  local rng = ns.LabSim.NewRng(job.seed, 99991, 3)
  local Rnd = ns.LabSim.Rnd
  local gs = {}
  for k = 1, B do
    local sa, sb = 0, 0
    for _ = 1, n do local i = floor(Rnd(rng) * n) + 1; if i > n then i = n end sa = sa + a[i]; sb = sb + b[i] end
    gs[k] = relGain(job.objective, sa, sb)
    if k % 25 == 0 then pause(job) end
  end
  table.sort(gs)
  return gs[floor(0.025 * B) + 1], gs[floor(0.975 * B)]
end

-- the uncertain Facts: { name, apply = function(over, z) } where z is a draw in standard errors
local function relSE(f) return (f.sd and f.dmg and f.dmg > 0 and f.sd / f.dmg or 0.25) / sqrt(f.n or 4) end
local function factList(job, lists)
  local F = ns.LabSim.Facts(job.opts.facts)
  local seen, out = {}, {}
  for _, l in ipairs(lists) do
    local rows = ns.LabSim.Rows(l, { facts = job.opts.facts })
    for i, x in ipairs(rows) do
      local f = x.f
      if x.live and f and not seen[x.name] then
        seen[x.name] = true
        local isItem = l[i].item and not l[i].spell
        local key = isItem and itemIds(l[i])[1] or x.name
        if f.dmg and f.dmg > 0 then
          out[#out + 1] = { name = x.name .. " damage", key = key, item = isItem, w = (f.dmg or 0) * relSE(f),
            apply = function(c, z) c.dmg = f.dmg * (1 + z * relSE(f)) end }
        end
        if f.dot and (f.dot.total or 0) > 0 then
          out[#out + 1] = { name = x.name .. " DoT damage", key = key, item = isItem, w = f.dot.total * relSE(f),
            apply = function(c, z) local d = copyRow(f.dot); d.total = f.dot.total * (1 + z * relSE(f)); c.dot = d end }
        end
      end
    end
  end
  local fight = F.fight or {}
  local ttd = fight.ttd or {}
  if ttd.mean then out[#out + 1] = { name = "fight length", fight = true, w = 1,
    apply = function(fc, z) local t = copyRow(ttd); t.mean = ttd.mean + z * (ttd.sd or ttd.mean * 0.3) / sqrt(ttd.n or 10); if t.mean < 3 then t.mean = 3 end fc.ttd = t end } end
  if (fight.auto or 0) > 0 then out[#out + 1] = { name = "background damage (auto attack, wand, pet)", fight = true, w = fight.auto,
    apply = function(fc, z) fc.auto = fight.auto * (1 + 0.15 * z) end } end
  return out, F
end
-- a Facts override with the listed perturbations (z per fact)
local function overrideWith(job, F, facts, zs)
  local over = { spells = {}, items = {}, fight = copyRow(F.fight or {}), player = F.player, OnUseGear = F.gear }
  local base = job.opts.facts
  if base then for k, v in pairs(base) do if over[k] == nil then over[k] = v end end
    if base.spells then for k, v in pairs(base.spells) do over.spells[k] = v end end
    if base.items then for k, v in pairs(base.items) do over.items[k] = v end end
  end
  for i, fc in ipairs(facts) do
    local z = zs[i]
    if z and z ~= 0 then
      if fc.fight then fc.apply(over.fight, z)
      else
        local map = fc.item and over.items or over.spells
        local cur = map[fc.key] or (fc.item and F.item(fc.key)) or F.spell(fc.key)
        if cur then local c = copyRow(cur); fc.apply(c, z); map[fc.key] = c end
      end
    end
  end
  return over
end

-- ---------------------------------------------------------------------------------------------------------------------
-- the search body (shared by Search and the time-sliced Start)
-- ---------------------------------------------------------------------------------------------------------------------
local function body(job)
  local guide, opts = job.guide, job.opts
  local LS = ns.LabSim
  local t0 = elapsed(job)
  local function result(extra)
    extra.seconds = elapsed(job) - t0; extra.evals = job.evals
    extra.moves = extra.moves or {}; extra.uncertainty = extra.uncertainty or {}
    extra.ci = extra.ci or { 0, 0 }; extra.gain = extra.gain or 0
    return extra
  end
  if not LS then return result({ rules = guide, error = "LabSim not loaded" }) end
  if opts.role == "TANK" or opts.role == "HEALER" then
    return result({ rules = guide, note = "tank and healer lists are kept: their value is not damage, so the model cannot judge them" })
  end
  local F = LS.Facts(opts.facts)
  if not F.fight or not F.player then return result({ rules = guide, error = "no facts" }) end
  job.onFight = function() pause(job) end
  job.gear = F.gear() or {}
  -- spk: the mob's health is fixed from the guide's own dps so every candidate fights the same mobs
  if job.objective == "spk" and not job.refDps then
    local r0 = LS.Run(guide, { seed = job.seed, fights = job.nSearch, facts = opts.facts, useCDs = opts.useCDs, latency = opts.latency, onFight = job.onFight })
    job.refDps = (r0 and r0.dps > 0) and r0.dps or 1
  end
  local minGain = opts.minGain or 0.002
  local nS, sS = job.nSearch, job.seed
  local ids = {}; for i = 1, #guide do ids[i] = i end
  local cur = copyList(guide)
  local curScore = eval(job, cur, nS, sS).score
  local guideScore = curScore
  local function better(s) return s > curScore + abs(curScore) * minGain + 1e-9 end
  -- phase 1: greedy, best improvement
  while not outOfBudget(job) do
    local rows = LS.Rows(cur, { facts = opts.facts })
    local ms = genMoves(job, cur, rows, false)
    local bestL, bestD, bestS
    for _, m in ipairs(ms) do
      if outOfBudget(job) then break end
      local l, d = apply(cur, ids, m)
      local s = eval(job, l, nS, sS).score
      if better(s) and (not bestS or s > bestS) then bestL, bestD, bestS = l, d, s end
    end
    if not bestL then break end
    cur, ids, curScore = bestL, bestD, bestS
  end
  -- phase 2: local search, first improvement in random order, with wider moves
  local rng = LS.NewRng(job.seed, 4242, 5)
  local stale = false
  while not outOfBudget(job) and not stale do
    stale = true
    local rows = LS.Rows(cur, { facts = opts.facts })
    local ms = genMoves(job, cur, rows, true)
    for i = #ms, 2, -1 do local j = floor(LS.Rnd(rng) * i) + 1; if j > i then j = i end ms[i], ms[j] = ms[j], ms[i] end
    for _, m in ipairs(ms) do
      if outOfBudget(job) then break end
      local l, d = apply(cur, ids, m)
      local s = eval(job, l, nS, sS).score
      if better(s) then cur, ids, curScore = l, d, s; stale = false; break end
    end
  end
  local changed = listKey(cur) ~= listKey(guide)
  -- verdict on fresh fights (always run, even over budget: it is what keeps a worse list from being returned)
  local vSeed = job.seed + 7777
  local base = eval(job, guide, job.nFinal, vSeed)
  local best = changed and eval(job, cur, job.nFinal, vSeed) or base
  local gain = relGain(job.objective, job.objective == "spk" and base.spk or base.dps, job.objective == "spk" and best.spk or best.dps)
  local lo, hi = 0, 0
  if changed then lo, hi = pairedBoot(job, base, best, opts.boot or 200) end
  -- Facts resampling (budget permitting): the gain under Facts drawn from their own uncertainty
  local facts, FF = factList(job, { guide, cur })
  local ciFacts = false
  if changed and not outOfBudget(job) then
    local K, nR = opts.factDraws or 6, opts.drawFights or 60
    local frng = LS.NewRng(job.seed, 31337, 9)
    local gs = {}
    for k = 1, K do
      if outOfBudget(job) then break end
      local zs = {}; for i = 1, #facts do zs[i] = LS.Gauss(frng) end
      local over = overrideWith(job, FF, facts, zs)
      local a = eval(job, guide, nR, vSeed + k, over, "draw" .. k)
      local b = eval(job, cur, nR, vSeed + k, over, "draw" .. k)
      gs[#gs + 1] = relGain(job.objective, job.objective == "spk" and a.spk or a.dps, job.objective == "spk" and b.spk or b.dps)
    end
    if #gs >= 3 then
      local m = 0; for _, g in ipairs(gs) do m = m + g end m = m / #gs
      local v = 0; for _, g in ipairs(gs) do v = v + (g - m) ^ 2 end v = v / (#gs - 1)
      local seB = (hi - lo) / 3.92
      local se = sqrt(seB * seB + v)
      lo, hi = gain - 1.96 * se, gain + 1.96 * se
      ciFacts = true
    end
  end
  -- which Facts drive the uncertainty: one-at-a-time +1 standard error, measured on the gain (budget permitting), else by weight
  local unc = {}
  if changed and not outOfBudget(job) then
    local nU = opts.sensFights or 40
    local a0 = eval(job, guide, nU, vSeed + 101); local b0 = eval(job, cur, nU, vSeed + 101)
    local g0 = relGain(job.objective, job.objective == "spk" and a0.spk or a0.dps, job.objective == "spk" and b0.spk or b0.dps)
    local eff = {}
    for i, fc in ipairs(facts) do
      if i > 8 or outOfBudget(job) then break end
      local zs = {}; zs[i] = 1
      local over = overrideWith(job, FF, facts, zs)
      local a = eval(job, guide, nU, vSeed + 101, over, "sens" .. i)
      local b = eval(job, cur, nU, vSeed + 101, over, "sens" .. i)
      local g = relGain(job.objective, job.objective == "spk" and a.spk or a.dps, job.objective == "spk" and b.spk or b.dps)
      eff[#eff + 1] = { name = fc.name, d = abs(g - g0) }
    end
    table.sort(eff, function(x, y) return x.d > y.d end)
    for i = 1, (#eff < 3 and #eff or 3) do if eff[i].d > 0 then unc[#unc + 1] = eff[i].name end end
  end
  if #unc == 0 then
    local w = {}
    for _, fc in ipairs(facts) do w[#w + 1] = fc end
    table.sort(w, function(x, y) return (x.w or 0) > (y.w or 0) end)
    for i = 1, (#w < 3 and #w or 3) do unc[#unc + 1] = w[i].name end
  end
  local rowsBest = LS.Rows(cur, { facts = opts.facts })
  local moves = changed and describe(guide, cur, ids, rowsBest) or {}
  if changed and lo > 0 and gain > minGain then
    return result({ rules = cur, base = base, best = best, gain = gain, ci = { lo, hi }, ciFacts = ciFacts, moves = moves, uncertainty = unc, accepted = true })
  end
  local res = result({ rules = guide, base = base, best = base, gain = 0, ci = { 0, 0 }, moves = {}, uncertainty = unc, accepted = false })
  if changed then res.candidate = { rules = cur, gain = gain, ci = { lo, hi }, moves = moves, ciFacts = ciFacts } end
  return res
end

-- ---------------------------------------------------------------------------------------------------------------------
-- public API
-- ---------------------------------------------------------------------------------------------------------------------
-- LabOpt.Search(guideRules, opts) -> result (blocking; opts.maxSeconds of work, default 0.5)
--   opts: seed, fights (verdict fights, 200), searchFights (60), objective "dps"|"spk", facts (override), maxSeconds, maxEvals,
--         minGain (0.002), boot (200), factDraws (6), drawFights (60), sensFights (40), role ("TANK"/"HEALER" keep the guide),
--         useCDs, latency
--   result: { rules, base, best, gain, ci = { lo, hi }, ciFacts, moves = { text }, uncertainty = { fact names }, accepted,
--             candidate (a rejected list with its gain / ci / moves), evals, seconds, note | error }
function LabOpt.Search(guideRules, opts)
  local job = newJob(guideRules or {}, opts)
  return body(job)
end

-- time-sliced: LabOpt.Start(guide, opts, done) -> job; drive it with LabOpt.Step() (about opts.sliceMs = 2 ms per call) from
-- C_Timer.After until it returns false; done(result) is called once at the end. Default budget: opts.maxSeconds = 4 s of work.
local jobs = {}
function LabOpt.Start(guideRules, opts, done)
  opts = opts or {}
  local job = newJob(guideRules or {}, opts)
  job.sliced = true; job.done = done
  if opts.maxSeconds == nil then job.max = 4 end
  job.co = co.create(function() return body(job) end)
  jobs[#jobs + 1] = job
  return job
end
local function finish(job, res)
  job.finished, job.result = true, res
  for i = #jobs, 1, -1 do if jobs[i] == job then table.remove(jobs, i) end end
  if job.done then job.done(res) end
end
-- returns true while the job (default: the oldest one) still has work
function LabOpt.Step(job)
  job = job or jobs[1]
  if not job or job.finished then return false end
  job.sliceStart = clock()
  local ok, res = co.resume(job.co)
  job.spent = job.spent + (clock() - job.sliceStart); job.sliceStart = clock()   -- elapsed() = spent + (now - sliceStart)
  if not ok then finish(job, { rules = job.guide, gain = 0, ci = { 0, 0 }, moves = {}, uncertainty = {}, error = tostring(res) }); return false end
  if co.status(job.co) == "dead" then finish(job, res); return false end
  return true
end
function LabOpt.Cancel(job) job = job or jobs[1]; if job and not job.finished then job.done = nil; finish(job, nil) end end
function LabOpt.Busy() return #jobs > 0 end

do local n = ns; if n and n.Mark then n.Mark("Lab/Optimize") end end

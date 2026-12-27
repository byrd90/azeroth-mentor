-- Lab Smart (5.0): fewer, smarter tests, and the "press this now" policy.
--  Why: a fight is a noisy measurement. Your own fights vary by roughly 40% from one to the next, so a with and without test of 8 fights per side can only see
--  a difference of about half your damage. A single cast is far steadier, so the question "is this spell worth a cast, or is the filler better?" is
--  answered from the damage per cast the lab already measured (with its error range), in a handful of casts, with no fight given up.
--   Mde / Share / Testable: the smallest difference a with and without test can see, against what the spell can plausibly change. Tests that cannot be
--      decided are skipped (option "Skip tests that cannot be decided").
--   Duels: each damage spell against the filler for the same slot, from damage per cast with error bars.
--   Proposals: a duel that clearly goes against a spell becomes a normal lab proposal (drop rule), merged by DamageLab.Proposals.
--   Policy: the plain "press this, then this" list built from the numbers.
local ns = AzerothMentor5NS.L4
local S = {}
ns.LabSmart = S

local function DL() return ns.DamageLab end
local function L() return ns.db and ns.db.dmgLab or nil end
local function facts(name)
  local F = ns.LabFacts
  if not (F and F.Spell) then return nil end
  local ok, f = pcall(F.Spell, name)
  if ok and type(f) == "table" then return f end
  return nil
end

-- the spread of damage per second from one fight to the next, as a share of the mean
function S.Spread()
  local l, d = L(), DL()
  local xs = {}
  for _, r in ipairs(l and l.log or {}) do
    if not r.dummy and type(r.done) == "number" and type(r.dur) == "number" and r.dur >= 3 and (not d or not d.Mine or d.Mine(r)) then xs[#xs + 1] = r.done / r.dur end
  end
  if #xs < 6 then return nil, #xs end
  local s = 0; for _, v in ipairs(xs) do s = s + v end
  local mean = s / #xs
  if mean <= 0 then return nil, #xs end
  local q = 0; for _, v in ipairs(xs) do q = q + (v - mean) ^ 2 end
  return math.sqrt(q / (#xs - 1)) / mean, #xs
end

-- the smallest relative difference a with and without test with n fights on each side can see (95% sure, 80% power)
function S.Mde(n)
  local rel = S.Spread(); if not rel then return nil end
  return 2.8 * rel * math.sqrt(2 / math.max(2, n or 8))
end

-- the share of all your spell damage a spell makes (lifetime tally)
function S.Share(sp)
  local T = L() and L().tally; if not T then return nil end
  local tot = 0; for _, t in pairs(T) do tot = tot + (t.d or 0) end
  local t = T[sp]
  if not t or tot <= 0 then return nil end
  return (t.d or 0) / tot
end

-- can a with and without test of this spell (or this order of two spells) ever show its effect? Removing a spell only loses part of its damage (the filler takes its time), so 60% of its share is the most a test could see
function S.Testable(key, n)
  local mde = S.Mde(n or 15)
  if not mde then return true end
  local d = DL()
  local ox, oy
  if d and d.OrderParse then ox, oy = d.OrderParse(key) end      -- (an "and" chain would drop the second value: the order test was never judged, so it always ran)
  local sh
  if ox then local a, b = S.Share(ox), S.Share(oy); sh = (a and b) and math.min(a, b) * 0.25 or nil   -- an order test changes timing only, a small part of the damage
  else sh = S.Share(key) end
  if not sh then return true end
  if ox then return sh >= mde end
  return sh * 0.6 >= mde
end

-- ---------------------------------------------------------------------------------------------------------------------
-- duels from damage per cast
-- ---------------------------------------------------------------------------------------------------------------------
-- damage per cast pooled over this class's builds within one level of now (a gear or talent change starts a new build, which used to split the casts too thin to compare)
local pool, poolRev
local function pooled()
  local l, F = L(), ns.LabFacts
  if not (l and F and l.facts) then return {} end
  local rev = (l.rev or 0) + (l.factsRev or 0)   -- factsRev: a fight that added damage-per-cast facts but no log row used to leave this pool stale
  if pool and poolRev == rev then return pool end
  local cur = F.BuildKey2 and F.BuildKey2() or ""
  local cls, lv = cur:match("/([^/]+)/[^/]*/L(%d+)/")
  lv = tonumber(lv)
  local out = {}
  for bk, t in pairs(l.facts) do
    local c2, l2 = bk:match("/([^/]+)/[^/]*/L(%d+)/")
    if c2 == cls and lv and math.abs((tonumber(l2) or -99) - lv) <= 1 then
      for nm, f in pairs(t) do
        if type(f) == "table" and (f.n or 0) > 0 then
          local o = out[nm]; if not o then o = { n = 0, sx = 0, sxx = 0 }; out[nm] = o end
          o.n = o.n + f.n; o.sx = o.sx + f.sx; o.sxx = o.sxx + f.sxx
        end
      end
    end
  end
  pool, poolRev = out, rev
  return out
end
local function perCast(name)
  local f = pooled()[name]
  if not (type(f) == "table" and (f.n or 0) >= 5) then return nil end
  local mean = f.sx / f.n
  local var = math.max(0, f.sxx / f.n - mean * mean) * f.n / math.max(f.n - 1, 1)
  return mean, math.sqrt(var / f.n), f.n
end
local function slot(name)   -- the time one cast takes out of the rotation: the cast time, but never less than the global cooldown
  local f = facts(name)
  local c = f and tonumber(f.cast) or 0
  local g = f and tonumber(f.gcd) or 1.5
  if g <= 0 then g = 1.5 end
  return math.max(c, g)
end

-- the filler: the spell with no cooldown and no debuff that makes the most damage for its slot
function S.Filler()
  local best, bv
  for nm in pairs(pooled()) do
    local f = facts(nm)
    if f and not f.dot and (tonumber(f.cd) or 0) <= 1.5 and not f.wand and f.kind ~= "util" and f.kind ~= "heal" then
      local m, _, n = perCast(nm)
      if m and n >= 15 then
        local v = m / slot(nm)
        if not bv or v > bv then best, bv = nm, v end
      end
    end
  end
  return best
end

-- 5.0.187: how mana-bound you are: the share of your filler time that the wand takes (0 = you never wand, 1 = you only wand), with the wand's damage per second.
-- A caster who wands most of the time cannot simply cast the filler instead of a cheap spell: the mana is not there. nil when there is no wand data.
function S.ManaBound()
  local F, l = ns.LabFacts, L()
  local w = F and F.WandMeasured and F.WandMeasured()
  local fl = S.Filler()
  if not (w and fl and l and l.tally) then return nil end
  local wf = facts((DL() and DL().WandName and DL().WandName()) or "Shoot")
  local ws = wf and tonumber(wf.gcd) or 1.5; if ws <= 0 then ws = 1.5 end
  local fc = l.tally[fl] and l.tally[fl].c or 0
  local wt, ft = w.shots * ws, fc * slot(fl)
  if wt + ft <= 0 then return nil end
  return wt / (wt + ft), w.per / ws
end
local function manaCost(name) local f = facts(name); local c = f and type(f.costs) == "table" and tonumber(f.costs.MANA); return (c and c > 0) and c or nil end

-- every damage spell of the rotation against the filler: one cast of it against the filler in the same slot
function S.Duels()
  local d = DL(); local out = {}
  if not (d and d.Candidates) then return out, nil end
  local fl = S.Filler()
  if not fl then return out, nil end
  local mF, seF, nF = perCast(fl); local tF = slot(fl)
  local mb, wandRate = S.ManaBound()
  local cF = manaCost(fl)
  for _, sp in ipairs(d.Candidates()) do
    if sp ~= fl then
      local mX, seX, nX = perCast(sp)
      if mX then
        local tX = slot(sp)
        local ratio = tX / tF                           -- filler casts that fit in the time of one cast of this spell
        -- when you are mana-bound, leaving this spell out only frees ITS mana: that buys cost / filler cost fillers (never more than fit in the time), and the
        -- wand fills the rest of the slot. Blended by how mana-bound you are, so a class that never wands is judged exactly as before.
        local wandPart = 0
        local cX = manaCost(sp)
        if mb and mb > 0 and cF and cX then
          local k = (1 - mb) * ratio + mb * math.min(cX / cF, ratio)
          wandPart = math.max(0, tX - k * tF) * (wandRate or 0)
          ratio = k
        end
        local base = mF * ratio + wandPart              -- what you would make instead in the time of one cast of this spell
        local diff = mX - base
        local se = math.sqrt(seX ^ 2 + (ratio * seF) ^ 2)
        local z = se > 0 and diff / se or 0
        local call = "unclear"
        if nX >= 15 and nF >= 15 then
          if z <= -2 then call = "worse" elseif z >= 2 then call = "better" elseif math.abs(diff) / math.max(base, 1) < 0.05 then call = "same" end
        end
        out[#out + 1] = { spell = sp, per = mX, se = seX, n = nX, filler = fl, fillerPer = base, diff = diff, rel = base > 0 and diff / base or 0, z = z, call = call }
      end
    end
  end
  table.sort(out, function(a, b) return a.rel < b.rel end)
  return out, fl
end

-- a spell that clearly makes less than the filler in its slot becomes a proposal like any other (the lab applies it only when you accept it, or by itself when it is very clear)
function S.Proposals()
  local out = {}
  local duels = S.Duels()
  for _, x in ipairs(duels) do
    if x.call == "worse" then
      local pv = DL() and DL().PValue and DL().PValue(x.z) or 0.05
      out[#out + 1] = { id = "duel:" .. x.spell, kind = "drop", spell = x.spell, p = pv, gain = -x.rel, duel = true, auto = (x.z <= -3 and -x.rel >= 0.25),
        text = ("Leave %s out: a cast of it makes about %d damage, %s makes about %d in the same time (from %d casts).%s"):format(x.spell, math.floor(x.per + .5), x.filler, math.floor(x.fillerPer + .5), x.n, x.spell == "Siphon Life" and " This counts damage only: Siphon Life also heals you on every tick, which this does not weigh." or ""),
        rule = { kind = "drop", spell = x.spell } }
    end
  end
  return out
end

-- tests that were skipped because they cannot be decided with the fights a player can fight
function S.Skipped()
  local d = DL(); local out = {}
  if not (d and d.Candidates) then return out end
  for _, sp in ipairs(d.Candidates()) do if not S.Testable(sp, 15) then out[#out + 1] = sp end end
  return out
end

-- ---------------------------------------------------------------------------------------------------------------------
-- the policy: what to press, in order, as the numbers see it
-- ---------------------------------------------------------------------------------------------------------------------
function S.Policy()
  local out = {}
  local duels, fl = S.Duels()
  if not fl then
    local st, pl; if ns.LabPeers then local _, c = _G.UnitClass("player"); local ok, a, b = pcall(ns.LabPeers.Start, c, _G.UnitLevel("player") or 1); if ok then st, pl = a, b end end
    if st then local k, n = {}, AzerothMentor5NS.NP; for _, x in ipairs(st) do if n and n.API and n.API.Known and n.API.Known(x[1]) and #k < 6 then k[#k + 1] = ("%s (%.0f%%)"):format(x[1], x[2] * 100) end end
      if #k > 0 then out[2] = "Starting point: players of your class near your level do most of their damage with " .. table.concat(k, ", ") .. "." end end
    out[1] = "Not enough casts measured yet. The lab needs about 15 casts of your filler spell and of each damage spell on this build. Keep fighting."
    -- 5.0 theory: until your fights have the casts, the list worked out from your tooltips, talents and stats stands in (an estimate, marked as one)
    local Th = ns.LabTheory; local res = Th and Th.last
    if res and type(res.list) == "table" and #res.list > 0 then
      out[#out + 1] = ("Meanwhile, from THEORY (tooltips, talents and your stats; %s-limited at %d seconds):"):format(tostring(res.limit), math.floor((res.T or 30) + .5))
      for i, r in ipairs(res.list) do if i <= 12 then out[#out + 1] = ("Theory %d: %s. %s"):format(i, tostring(r.spell or r.note or "item"), tostring(res.why and res.why[i] or "")) end end
    else out[#out + 1] = "Open the Theory tab and press Build for a first list from your tooltips, talents and stats." end
    return out
  end
  local mF = perCast(fl)
  out[#out + 1] = ("Filler: %s, about %d damage per cast. Press it whenever nothing below is due."):format(fl, math.floor((mF or 0) + .5))
  local keep, dropped, unsure = {}, {}, {}
  for _, x in ipairs(duels) do
    local f = facts(x.spell)
    local line = ("%s: about %d damage per cast, the filler would make %d in that time (%+.0f%%)"):format(x.spell, math.floor(x.per + .5), math.floor(x.fillerPer + .5), x.rel * 100)
    if x.call == "worse" then dropped[#dropped + 1] = line
    elseif x.call == "unclear" then unsure[#unsure + 1] = line
    else keep[#keep + 1] = { line, f } end
  end
  for _, k in ipairs(keep) do
    local f = k[2]
    local when = (f and f.dot) and "Recast it when it has about one global cooldown left (not earlier, not after it ran out)."
      or ((f and tonumber(f.cd) or 0) >= 5) and "Cast it as soon as it is ready." or "Cast it when it comes up."
    out[#out + 1] = "Keep: " .. k[1] .. ". " .. when
  end
  for _, l in ipairs(dropped) do out[#out + 1] = "Leave out: " .. l .. "." end
  for _, l in ipairs(unsure) do out[#out + 1] = "Not clear yet: " .. l .. ". More casts will settle it." end
  local a = ns.LabTimeline and ns.LabTimeline.AuditData and ns.LabTimeline.AuditData()
  if a and a.fights > 0 and a.cats[1] then out[#out + 1] = ("Biggest loss in your own play: %s (about %d damage over %d fights). See the Audit tab."):format(a.cats[1].title:lower(), math.floor(a.cats[1].loss + .5), a.fights) end
  return out
end

function S.Lines()
  local o = {}
  local mde = S.Mde(8)
  local rel, n = S.Spread()
  if rel then
    o[#o + 1] = ("Your fights vary by about %.0f%% from one to the next (%d fights). A with and without test of 8 fights each side can only see a difference of about %.0f%%, and 15 each side about %.0f%%."):format(rel * 100, n, (mde or 0) * 100, (S.Mde(15) or 0) * 100)
  else o[#o + 1] = "Not enough fights measured yet to know how much your damage varies." end
  local sk = S.Skipped()
  o[#o + 1] = #sk > 0 and ("Tests skipped because they cannot be decided: " .. table.concat(sk, ", ") .. ". They are answered from damage per cast instead.") or "No test is skipped."
  o[#o + 1] = ""
  for _, l in ipairs(S.Policy()) do o[#o + 1] = l end
  if ns.LabPeers then o[#o + 1] = ""; o[#o + 1] = "FROM THE METER: YOU AND OTHERS OF YOUR CLASS"; for _, l in ipairs(ns.LabPeers.Lines()) do o[#o + 1] = l end end
  return o
end

AzerothMentor5NS.Mark("Lab/Smart")

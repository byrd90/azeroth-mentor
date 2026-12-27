-- Rotation lab versions (4.6.121): a rotation list the lab found or proved, kept per character, scoped to a level band and talent build,
-- shown by the rotation engine ONLY when you have no custom list of your own, and rolled back by itself when your damage drops.
-- Nothing here runs between fights except a few numbers per fight (CUSUM). Every automatic change is announced and has an on/off (Settings > Debug > Rotation lab options: "Use proven rotation lists by itself").
local ns = AzerothMentor5NS.L4
local V = {}
ns.LabVersions = V

local function DL() return ns.DamageLab end
local function NP() return AzerothMentor5NS.NP end
local function L() return ns.db and ns.db.dmgLab or nil end

local function specKey()
  local n = NP(); local Pr = n and n.Profiles
  return Pr and Pr.ActiveSpecKey and Pr.ActiveSpecKey() or nil
end
-- the scope a version is valid for: level band (5 levels) and talent build. A level-up past the band or a respec stops using it (it is kept for when you come back).
function V.Scope()
  local b = DL() and DL().Build and DL().Build() or {}
  return { band = b.band or 0, th = b.th or 0 }
end
local function inScope(v)
  local s = V.Scope()
  return v and v.scope and v.scope.band == s.band and v.scope.th == s.th
end

-- what the engine asks: the list to show for this spec, or nil for "use the guide / your own list"
function V.Active(key)
  local l = L(); if not (l and l.vers) then return nil end
  if DL() and DL().Opt and not DL().Opt("autolist") then return nil end
  local v = l.vers[key]
  if not (v and v.state == "active" and v.list and inScope(v)) then return nil end
  local n = NP(); local Pr = n and n.Profiles
  if Pr and Pr.IsCustom and Pr.IsCustom(key) then return nil end   -- your own list always wins
  return v.list
end

local function invalidate() local n = NP(); if n and n.Engine and n.Engine.Invalidate then pcall(n.Engine.Invalidate) end end

-- baseline: what your damage looked like before the list was switched on (log of damage per second, from fair solo fights of this build)
local function baseline()
  local l = L(); local xs = {}
  local d = DL()
  for i = #(l.log or {}), 1, -1 do
    local r = l.log[i]
    if #xs >= 20 then break end
    if r.done and r.dur and r.dur >= 3 and not r.dummy and d.Mine(r) and not (type(r.gp) == "number" and r.gp > 1) and (type(r.lv) ~= "number" or (r.lv >= -7 and r.lv <= 4)) then xs[#xs + 1] = math.log(math.max(r.done / r.dur, 0.01)) end
  end
  if #xs < 8 then return nil end
  local m = 0; for _, x in ipairs(xs) do m = m + x end m = m / #xs
  local q = 0; for _, x in ipairs(xs) do q = q + (x - m) ^ 2 end
  return { mean = m, sd = math.max(math.sqrt(q / (#xs - 1)), 0.05), n = #xs }
end

function V.Activate(key, list, info)
  local l = L(); if not (l and key and type(list) == "table") then return false end
  l.vers = l.vers or {}
  l.vers[key] = { list = list, scope = V.Scope(), source = info and info.source or "model", gain = info and info.gain, lo = info and info.lo, hi = info and info.hi,
    moves = info and info.moves, at = (_G.time and _G.time()) or 0, state = "active", base = baseline(), S = 0, seen = 0 }
  invalidate()
  if ns.LabVerify and ns.LabVerify.Note then ns.LabVerify.Note(("Switched on a list for %s (%s)."):format(tostring(key), info and info.source or "model")) end
  ns.Say(("Rotation lab: a better rotation was %s for %s and is now in use (%s). Turn it off in the Rotation Lab window > Options (\"Use proven rotation lists by itself\"). It rolls back by itself if your damage drops.")
    :format(info and info.source == "verified" and "proven in your own fights" or "found by the simulator", tostring(key), table.concat(info and info.moves or {}, "; ")))
  if ns.Cards and ns.Cards.Show then
    pcall(ns.Cards.Show, ns.Cards, { key = "labversion", title = "Rotation lab: new rotation", expanded = true,
      rows = { { text = info and info.gain and ("Predicted about %+.1f%% damage"):format(info.gain * 100) or "A better list was found" }, { text = table.concat(info and info.moves or {}, "; ") }, { text = "It rolls back by itself if damage drops. Switch it off in Settings > Debug." } },
      summary = "The lab switched to a better rotation." })
  end
  return true
end

function V.Rollback(key, why)
  local l = L(); local v = l and l.vers and l.vers[key]; if not (v and v.state == "active") then return end
  v.state = "rolledback"; v.why = why
  if ns.LabVerify and ns.LabVerify.Note then ns.LabVerify.Note(("Rolled back the list for %s: %s (CUSUM %.1f over %d fights)."):format(tostring(key), tostring(why), v.S or 0, v.seen or 0)) end
  invalidate()
  ns.Say(("Rotation lab: the lab rotation for %s was switched back to the normal list (%s)."):format(tostring(key), tostring(why or "damage dropped")))
end

-- one number per fight: a one-sided CUSUM on log damage per second against the baseline; a drop of about 1.7 baseline deviations summed over several fights rolls back
function V.OnFight(done, dur, lvd, gp)
  local l = L(); if not (l and l.vers and done and dur and dur >= 3) then return end
  local key = specKey(); local v = key and l.vers[key]
  if not (v and v.state == "active" and v.base and inScope(v)) then return end
  if type(gp) == "number" and gp > 1 then return end
  if type(lvd) == "number" and (lvd < -7 or lvd > 4) then return end
  local z = (math.log(math.max(done / dur, 0.01)) - v.base.mean) / v.base.sd
  v.S = math.min(0, (v.S or 0) + z + 0.5)   -- k = 0.5: only a sustained drop counts
  v.seen = (v.seen or 0) + 1
  if v.S <= -4 and v.seen >= 6 then V.Rollback(key, "your damage was lower than before it") ; return end
  if v.seen >= 40 then v.confirmed = true; v.base = nil end   -- 40 good fights: stop watching
end

function V.Lines()
  local out = {}
  local l = L(); if not (l and l.vers) then return out end
  for key, v in pairs(l.vers) do
    local st = v.state == "active" and (inScope(v) and "in use" or "kept for its level band") or v.state
    out[#out + 1] = ("  %s: %s (%s)%s"):format(key, st, v.source or "?", v.gain and (" predicted %+.1f%%"):format(v.gain * 100) or "")
    for _, m in ipairs(v.moves or {}) do out[#out + 1] = "      - " .. m end
  end
  table.sort(out)
  return out
end

-- let the NextPress engine see this (the engine does not know about Mentor's namespace)
local function hook() local n = NP(); if n then n.LabVersions = V end end
hook()
V.Hook = hook

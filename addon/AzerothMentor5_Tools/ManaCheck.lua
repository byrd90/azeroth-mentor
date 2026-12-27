-- ManaCheck (Dev tools > Module checks): the FIRST STEP of the Forever mana plan. Mana itself is hidden in and out of combat, but C_Spell.IsSpellUsable(spell) hands back readable booleans
-- (usable, noMana). This check watches those for every mana spell you know, sorted by cost (the "cost ladder"), and logs the moment a spell turns noMana (and back). Mana sits between
-- the dearest spell you can still cast and the cheapest one you can not. It never reads or compares your mana number. Runs only while you switch it on (events are removed when it is off),
-- and only for classes that have mana. Run it, fight until you are low on mana, then press Mana check report.
local ns = AzerothMentor5NS
local A = ns.Api
local M = {}
ns.ManaCheck = M
local on, ladder, last, log, flips, firstNo, cheapestNoAt = false, {}, {}, {}, 0, nil, nil
local MAXLOG = 200
local t0 = 0
local function now() return (_G.GetTime and _G.GetTime()) or 0 end
local function put(s) log[#log + 1] = ("%6.1f  %s"):format(now() - t0, s); if #log > MAXLOG then table.remove(log, 1) end end
function M.IsManaClass()      -- UnitPowerMax is readable on Forever
  local mx = A.Safe(_G.UnitPowerMax, "player", 0); mx = tonumber(mx)      -- (a number you may compare: it is not the hidden current value)
  return mx ~= nil and mx > 0
end
local function costOf(id)
  local f = _G.C_Spell and _G.C_Spell.GetSpellPowerCost; if not f then return nil end
  local ok, t = pcall(f, id); if not ok or type(t) ~= "table" then return nil end
  for _, c in ipairs(t) do if c.type == 0 and tonumber(c.cost) and c.cost > 0 then return c.cost end end
end
function M.Build()      -- every mana spell you know, cheapest first
  ladder = {}
  local NP = ns.NP or AzerothMentor5NS.NP
  local names = NP and NP.API and NP.API.KnownNames and NP.API.KnownNames() or {}
  local seen = {}
  for _, nm in ipairs(names) do
    local gi = _G.C_Spell and _G.C_Spell.GetSpellInfo; local info = gi and A.Safe(gi, nm)
    local id = type(info) == "table" and tonumber(info.spellID) or nil
    local cost = id and costOf(id)
    if id and cost and not seen[id] then seen[id] = true; ladder[#ladder + 1] = { id = id, name = nm, cost = cost } end
  end
  table.sort(ladder, function(a, b) if a.cost ~= b.cost then return a.cost < b.cost end return a.id < b.id end)
  return #ladder
end
-- one look. usable == true means mana >= cost; noMana == true means mana < cost. usable == false AND noMana == false means blocked for another reason (reagent, shard, form,
-- target): it says nothing about mana, so that rung is left out of this look (Probe 12: Create Soulstone). Returns the dearest affordable rung and the cheapest unaffordable one.
function M.Look()
  local hi, lo
  for i, e in ipairs(ladder) do
    local ok, usable, noMana = pcall(_G.C_Spell.IsSpellUsable, e.id)
    local st
    if ok then if usable == true then st = false elseif noMana == true then st = true end end      -- st: nil = skip, false = affordable, true = no mana
    if st ~= nil and e.no ~= nil and e.no ~= st then
      flips = flips + 1
      put(("%s (%d mana) %s  [%s]"):format(e.name, e.cost, st and "NOW NO MANA" or "affordable again", A.InCombat() and "combat" or "out of combat"))
      if st and not firstNo then firstNo = ("%s at %.1f s"):format(e.name, now() - t0) end
    end
    e.no = st; e.blocked = (st == nil)
    if st == true then if not lo then lo = i end elseif st == false then hi = i end
  end
  last.hi, last.lo = hi and ladder[hi], lo and ladder[lo]
  return last.hi, last.lo
end
local pending
local function tick()
  if not on then return end
  M.Look()
end
local function onPower(_, unit) if unit ~= "player" or pending then return end pending = true; ns.Sched.After(.4, function() pending = nil; tick() end) end      -- throttled: at most 2 looks a second
function M.Start()
  if on then return true end
  if not M.IsManaClass() then return false, "This class has no mana." end
  if not (_G.C_Spell and _G.C_Spell.IsSpellUsable) then return false, "This client has no C_Spell.IsSpellUsable." end
  local n = M.Build(); if n == 0 then return false, "No mana spells found." end
  on, flips, firstNo, log = true, 0, nil, {}; t0 = now()
  put(("started, %d mana spells on the ladder (%s ... %s)"):format(n, ladder[1].name .. " " .. ladder[1].cost, ladder[n].name .. " " .. ladder[n].cost))
  ns.Ev.On("UNIT_POWER_UPDATE", "manacheck", onPower)
  ns.Ev.On("SPELLS_CHANGED", "manacheck", function() M.Build() end)
  M.Look()
  return true
end
function M.Stop() if not on then return end on = false; ns.Ev.Off("UNIT_POWER_UPDATE", "manacheck"); ns.Ev.Off("SPELLS_CHANGED", "manacheck"); put("stopped") end
function M.On() return on end
function M.Toggle() if on then M.Stop(); return true end return M.Start() end
function M.Report()
  local L = { "Mana check (Forever mana plan, step 1)" }
  L[#L + 1] = ("Mana class: %s | UnitPowerMax: %s | running: %s"):format(tostring(M.IsManaClass()), tostring(A.Safe(_G.UnitPowerMax, "player", 0)), tostring(on))
  L[#L + 1] = ("Ladder: %d mana spells"):format(#ladder)
  for i, e in ipairs(ladder) do if i <= 14 then L[#L + 1] = ("  %2d. %-28s %4d mana   noMana now: %s"):format(i, e.name, e.cost, e.blocked and "blocked for another reason (left out)" or e.no == nil and "?" or tostring(e.no)) end end
  if #ladder > 14 then L[#L + 1] = ("  ... %d more"):format(#ladder - 14) end
  L[#L + 1] = ("Mana is between: cast-able up to %s, not cast-able from %s"):format(last.hi and (last.hi.name .. " " .. last.hi.cost) or "(none)", last.lo and (last.lo.name .. " " .. last.lo.cost) or "(none)")
  L[#L + 1] = ("noMana flips seen: %d   first noMana: %s"):format(flips, firstNo or "NOT SEEN YET (fight until you are low on mana)")
  L[#L + 1] = ("VERDICT: %s"):format(firstNo and "noMana does turn true at low mana: the cost ladder can be built on it." or "not confirmed yet.")
  L[#L + 1] = "Log (seconds since start):"
  for i = math.max(1, #log - 40), #log do L[#L + 1] = "  " .. log[i] end
  return table.concat(L, "\n")
end
ns.Mark("Tools/ManaCheck")

-- Combat: the game's own damage meter (ported from the 4.6 Recap). Forever closes the combat log to addons, but the game's damage meter still has your totals.
-- Proven on Forever 1.60.1: Current (1) and Expired (2) are fight sessions, Overall (0) is the whole play session.
-- Overall is never used as "the last fight". It is only used as a before/after difference for a fight Mentor watched. Hidden numbers stay unknown (never 0).
local ns = AzerothMentor5NS
local C = ns.Combat
local A = ns.Api

function C.MeterAvailable() return _G.C_DamageMeter ~= nil and _G.C_DamageMeter.GetCombatSessionFromType ~= nil and _G.Enum ~= nil and _G.Enum.DamageMeterSessionType ~= nil end
local function types()
  local T = _G.Enum and _G.Enum.DamageMeterType or {}
  return { done = T.DamageDone, taken = T.DamageTaken, heal = T.HealingDone, kicks = T.Interrupts }
end
local function same(a, b) local ok, r = pcall(function() return a ~= nil and b ~= nil and a == b end); return ok and r == true end
local function clean(v) if A.IsSecret(v) then return nil end return v end

-- one session + one meter type -> { total = my number or nil, dur = seconds or nil, spells = { name = amount } }
local function readMine(sess, kind, me, withSpells)
  local M = _G.C_DamageMeter
  if sess == nil or kind == nil or not (M and M.GetCombatSessionFromType) then return nil end
  local okS, s = pcall(M.GetCombatSessionFromType, sess, kind)
  if not okS or type(s) ~= "table" then return nil end
  local out = { dur = A.Num(s.durationSeconds), spells = {} }
  local okL, list = pcall(function() return s.combatSources end)
  if okL and type(list) == "table" then
    for i = 1, math.min(#list, 60) do
      local src = list[i]
      if type(src) == "table" then
        if same(clean(src.sourceGUID), me) or clean(src.isLocalPlayer) == true then out.total = A.Num(src.totalAmount); break end
      end
    end
  end
  if me and M.GetCombatSessionSourceFromType and (out.total == nil or withSpells) then
    local okD, d = pcall(M.GetCombatSessionSourceFromType, sess, kind, me)
    if okD and type(d) == "table" then
      if out.total == nil then out.total = A.Num(d.totalAmount) end
      if withSpells and type(d.combatSpells) == "table" then
        for i = 1, math.min(#d.combatSpells, 40) do
          local sp = d.combatSpells[i]
          if type(sp) == "table" then
            local id, amt = A.Num(sp.spellID), A.Num(sp.totalAmount)
            local nm = id and _G.C_Spell and _G.C_Spell.GetSpellName and A.Safe(_G.C_Spell.GetSpellName, id)
            if type(nm) == "string" and amt and amt > 0 then out.spells[nm] = (out.spells[nm] or 0) + amt end
          end
        end
      end
    end
  end
  -- no source row for me in a session that exists: I did none of this, but only when the list itself was readable
  if out.total == nil and okL and type(list) == "table" and #list == 0 then out.total = 0 end
  return out
end

-- totals now, for a before/after difference against Overall (taken at the pull)
function C.MeterSnap()
  if not C.MeterAvailable() then return nil end
  local ST = _G.Enum.DamageMeterSessionType
  if ST.Overall == nil then return nil end
  local me = A.Safe(_G.UnitGUID, "player")
  local snap = {}
  for k, kind in pairs(types()) do local r = readMine(ST.Overall, kind, me); snap[k] = r and r.total end
  return snap
end

-- the name the meter gave its newest fight (often the boss or the creature); nil when there is none or the game hides it
function C.MeterName()
  local M = _G.C_DamageMeter; if not (M and M.GetAvailableCombatSessions) then return nil end
  local ok, l = pcall(M.GetAvailableCombatSessions); if not ok or type(l) ~= "table" then return nil end
  local e = l[#l]; local nm = type(e) == "table" and clean(e.name) or nil
  return type(nm) == "string" and nm ~= "" and nm or nil
end

-- what the meter says for this fight: { from, done, taken, heal, kicks, dur, spells } or nil
function C.MeterRead(f)
  if not C.MeterAvailable() then return nil end
  local ST = _G.Enum.DamageMeterSessionType
  local me = A.Safe(_G.UnitGUID, "player")
  local K = types()
  local fd = f and tonumber(f.dur) or nil
  for _, pick in ipairs({ { "current", ST.Current }, { "expired", ST.Expired } }) do
    local sess = pick[2]
    if sess ~= nil then
      local d = readMine(sess, K.done, me, true)
      -- a fight session much longer than the fight Mentor saw is some other fight: skip it
      local fits = d and (not d.dur or not fd or d.dur <= fd + 15)
      if d and fits and d.dur and d.dur > 0 then
        local t, hl, ki = readMine(sess, K.taken, me), readMine(sess, K.heal, me), readMine(sess, K.kicks, me)
        local got = { from = pick[1], done = d.total, dur = d.dur, spells = d.spells, taken = t and t.total, heal = hl and hl.total, kicks = ki and ki.total }
        if got.done or got.taken or got.heal then return got end
      end
    end
  end
  -- last resort: Overall now minus Overall at the pull, only for a short fight Mentor watched from the start
  local a = f and f.meter0
  if type(a) == "table" and fd and fd > 0 and fd <= 600 then
    local b = C.MeterSnap() or {}
    local function delta(k) local x, y = a[k], b[k]; if type(x) == "number" and type(y) == "number" and y >= x then return y - x end end
    local got = { from = "delta", done = delta("done"), taken = delta("taken"), heal = delta("heal"), kicks = delta("kicks"), spells = {} }
    -- a before/after difference of all zeros means the meter gave nothing (not that you did 0 damage)
    if (got.done or 0) > 0 or (got.taken or 0) > 0 or (got.heal or 0) > 0 then return got end
  end
  return nil
end

-- everyone in one session: { dur, total, list = { { name, cls, me, done, ps, spells = { { name, amount } } } } }, most damage first. The game hides these numbers
-- during a fight and gives them when it ends, so in a fight this returns nil.
-- what: done (damage, as before), heal, taken or kicks
function C.GroupRead(sess, max, what)
  local M = _G.C_DamageMeter; local kind = types()[what or "done"]
  if not C.MeterAvailable() or sess == nil or kind == nil or A.InCombat() then return nil end
  local okS, s = pcall(M.GetCombatSessionFromType, sess, kind); if not okS or type(s) ~= "table" or type(s.combatSources) ~= "table" then return nil end
  local out = { dur = A.Num(s.durationSeconds), total = 0, list = {} }
  for i = 1, math.min(#s.combatSources, 40) do
    local src = s.combatSources[i]
    local nm, amt = clean(src.name), A.Num(src.totalAmount)
    local cls = clean(src.classFilename)
    if type(nm) == "string" and nm ~= "" and amt and amt > 0 and type(cls) == "string" and cls ~= "" then
      out.total = out.total + amt
      if #out.list < (max or 5) or clean(src.isLocalPlayer) == true then
        local e = { name = nm:match("^([^-]+)") or nm, cls = cls, me = clean(src.isLocalPlayer) == true or nil, done = math.floor(amt), ps = A.Num(src.amountPerSecond), spells = {} }
        local g = clean(src.sourceGUID)
        local okD, d = pcall(M.GetCombatSessionSourceFromType, sess, kind, g)
        if g and okD and type(d) == "table" and type(d.combatSpells) == "table" then
          local by = {}
          for k = 1, math.min(#d.combatSpells, 40) do
            local sp = d.combatSpells[k]; local id, n = A.Num(sp.spellID), A.Num(sp.totalAmount)
            local sn = id and _G.C_Spell and _G.C_Spell.GetSpellName and A.Safe(_G.C_Spell.GetSpellName, id)
            local pet = clean(sp.creatureName)
            if type(sn) == "string" and n and n > 0 then if type(pet) == "string" and pet ~= "" then sn = "Pet: " .. sn end by[sn] = (by[sn] or 0) + n end
          end
          for sn, n in pairs(by) do e.spells[#e.spells + 1] = { sn, math.floor(n) } end
          table.sort(e.spells, function(x, y) return x[2] > y[2] end)
          for k = #e.spells, 13, -1 do e.spells[k] = nil end
        end
        out.list[#out.list + 1] = e
      end
    end
  end
  table.sort(out.list, function(x, y) return x.done > y.done end)
  return #out.list > 0 and out or nil
end
-- you against one other player: rows { spell, yours, theirs } with the biggest difference first, and one plain sentence
function C.Versus(g, who)
  local me, him; for _, e in ipairs(g.list) do if e.me then me = e elseif e.name == who then him = e end end
  if not (me and him) then return nil end
  local by, rows = {}, {}
  for _, x in ipairs(me.spells) do by[x[1]] = { x[1], x[2], 0 } end
  for _, x in ipairs(him.spells) do local r = by[x[1]] or { x[1], 0, 0 }; r[3] = x[2]; by[x[1]] = r end
  for _, r in pairs(by) do rows[#rows + 1] = r end
  table.sort(rows, function(a, b) local x, y = math.abs(a[2] - a[3]), math.abs(b[2] - b[3]); if x ~= y then return x > y end return a[1] < b[1] end)
  local gap = him.done - me.done; local lead, low = gap >= 0 and him or me, gap >= 0 and me or him
  local say = math.abs(gap) < math.max(me.done, him.done) * .05 and "About even." or ("%s did %d%% more."):format(lead.me and "You" or lead.name, math.abs(gap) / math.max(1, low.done) * 100 + .5)
  local best; for _, r in ipairs(rows) do local d = (r[3] - r[2]) * (gap >= 0 and 1 or -1); if d > 0 and (not best or d > best[2]) then best = { r[1], d } end end
  if best and not say:find("even") then say = say .. (" The biggest part is %s."):format(best[1]) end
  return rows, say, me, him
end

-- copy the known numbers onto the fight; unknown stays nil
function C.Meter(f)
  if type(f) ~= "table" then return end
  local ok, got = pcall(C.MeterRead, f)
  if not ok or type(got) ~= "table" then return end
  if got.from ~= "delta" then local okG, g = pcall(C.GroupRead, got.from == "current" and _G.Enum.DamageMeterSessionType.Current or _G.Enum.DamageMeterSessionType.Expired); if okG and g and #g.list > 1 then f.group = g end end
  f.meterFrom = got.from
  if got.from ~= "delta" then local okN, nm = pcall(C.MeterName); if okN then f.label = nm end end
  if type(got.done) == "number" then f.done = got.done end
  if type(got.taken) == "number" then f.taken = got.taken end
  if type(got.heal) == "number" then f.heal = got.heal end
  if type(got.kicks) == "number" then f.kicks = got.kicks end
  if next(got.spells or {}) then
    f.spells = got.spells   -- every ability's total, for the statistics
    local list = {}; for nm, n in pairs(got.spells) do list[#list + 1] = { nm, n } end
    table.sort(list, function(x, y) return x[2] > y[2] end)
    f.top = {}; for i = 1, math.min(3, #list) do f.top[i] = list[i] end
  end
  return f.done or f.taken or f.heal
end
local function num(n) n = math.floor(tonumber(n) or 0); local s = tostring(n); while true do local r, k = s:gsub("^(-?%d+)(%d%d%d)", "%1,%2"); s = r; if k == 0 then break end end return s end
function C.MeterLines(f)
  if not (f and (f.done or f.taken or f.heal)) then return nil end
  local out, p = {}, {}
  if f.done then p[#p + 1] = "damage " .. num(f.done) end
  if f.taken then p[#p + 1] = "taken " .. num(f.taken) end
  if f.heal then p[#p + 1] = "healing " .. num(f.heal) end
  if (f.kicks or 0) > 0 then p[#p + 1] = "interrupts " .. f.kicks end
  out[1] = table.concat(p, "  ")
  if f.top and #f.top > 0 then local t = {}; for _, x in ipairs(f.top) do t[#t + 1] = x[1] .. " " .. num(x[2]) end; out[2] = "Top spells: " .. table.concat(t, ", ") end
  return out
end
C.Num = num
ns.Mark("Combat/Meter")

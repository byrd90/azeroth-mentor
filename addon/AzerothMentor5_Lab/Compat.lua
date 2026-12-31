-- Compat: the small set of 4.6 helpers the ported Rotation Lab files call (ns.Pcall, ns.Say, ns.Capture, cards, the saved data table ...), so those files stay the 4.6 code.
-- Each helper here is a thin wrapper over a 5.0 service; nothing in it is new behaviour. The lab's saved data lives in AzerothMentor5DB.m.lab (one table, like 4.6's ns.db).
local ns = AzerothMentor5NS
local R = ns
local L4 = {}
R.L4 = L4
AzerothMentor5DB.m = AzerothMentor5DB.m or {}
AzerothMentor5DB.m.lab = type(AzerothMentor5DB.m.lab) == "table" and AzerothMentor5DB.m.lab or {}
L4.db = AzerothMentor5DB.m.lab
L4.NP = R.NP
L4.NextPress = R.NP
L4.Mark = R.Mark
L4.Dock = R.Dock   -- the lab files ask the dock to redraw its Lab tile when a test starts or stops
L4.Game = setmetatable({ talentTree = function(d) return d and d.forever end }, { __index = R.Game })
L4.Data = setmetatable({}, { __index = function(_, k) if k == "classes" then local cd = R.ClassData; return cd and cd.classes end end })

function L4.Pcall(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, a, b, c, d, e, f, g = pcall(fn, ...)
  if ok then return a, b, c, d, e, f, g end
end
function L4.IsSecret(v) return type(_G.issecretvalue) == "function" and _G.issecretvalue(v) == true end
function L4.SafeValue(v) if v ~= nil and L4.IsSecret(v) then return nil end return v end
function L4.Number(v) if v == nil or L4.IsSecret(v) then return nil end return tonumber(v) end
function L4.Prof(_, fn) return fn end
function L4.Log(kind, msg) if R.Log then R.Log(tostring(kind) .. ": " .. tostring(msg)) end end
function L4.Player()
  local p = R.State.Player()
  return { class = p.classKey, classLoc = p.class, level = p.level, name = p.name }
end

-- chat lines: Say prints one line; Capture(title, fn) runs fn and opens everything it said in the copy window instead
local buf
function L4.Say(t)
  t = tostring(t)
  if buf then buf[#buf + 1] = t
  elseif R.Say then R.Say(t) end
end
function L4.Capture(title, fn, ...)
  local old = buf; buf = {}
  local ok, err = pcall(fn, ...)
  local out = buf; buf = old
  if not ok then out[#out + 1] = "error: " .. tostring(err) end
  R.TestWin.Copy(tostring(title) .. "\n\n" .. table.concat(out, "\n"))
end
L4.Debug = { ShowText = function(title, _, text) R.TestWin.Copy(tostring(title) .. "\n\n" .. tostring(text or "")) end }

-- cards: the 4.6 Cards:Show(spec) goes to the 5.0 dock card
local specs, docked = {}, {}
L4.Cards = { specs = specs, docked = docked }
function L4.Cards.Show(_, spec)
  specs[spec.key] = spec
  local rows = {}
  for i, r in ipairs(spec.rows or {}) do rows[i] = { type = "row", text = type(r) == "table" and r.text or tostring(r) } end
  local buttons = {}
  for i, b in ipairs(spec.buttons or {}) do buttons[i] = b end
  R.Dock.Show("lab_" .. spec.key, { title = spec.title, icon = spec.icon or "Interface\\Icons\\INV_Misc_Spyglass_02", w = 300, rows = rows, buttons = buttons, tip = spec.summary,
    lineTypes = { { key = "row", label = "Lines" } } })
end
function L4.Cards.Close(_, key) specs[key] = nil; if R.Dock.Hide then R.Dock.Hide("lab_" .. key) end end
function L4.Cards.RefreshDock() end

-- the game's own damage meter (C_DamageMeter): ported from 4.6 Recap.lua unchanged
local Recap = {}
L4.Recap = Recap
local function meterTypes()
  local T = Enum and Enum.DamageMeterType or {}
  return { done = T.DamageDone, taken = T.DamageTaken, heal = T.HealingDone, kicks = T.Interrupts }
end
local function sameGUID(a, b)
  local ok, r = pcall(function() return a ~= nil and b ~= nil and a == b end)
  return ok and r == true
end
-- one session + one meter type -> { total = my number or nil, dur = number or nil, spells = {name = n} }
local function readMine(sess, kind, me, withSpells)
  local M = C_DamageMeter
  if sess == nil or kind == nil or not (M and M.GetCombatSessionFromType) then return nil end
  local num = L4.Number
  local okS, s = pcall(M.GetCombatSessionFromType, sess, kind)
  if not okS or type(s) ~= "table" then return nil end
  local out = { dur = num(s.durationSeconds), spells = {} }
  local okL, list = pcall(function() return s.combatSources end)
  if okL and type(list) == "table" then
    for i = 1, math.min(#list, 60) do
      local src = list[i]
      if type(src) == "table" then
        local mine = sameGUID(L4.SafeValue(src.sourceGUID), me) or L4.SafeValue(src.isLocalPlayer) == true
        if mine then out.total = num(src.totalAmount); break end
      end
    end
  end
  local okD, d
  if me and M.GetCombatSessionSourceFromType and (out.total == nil or withSpells) then
    okD, d = pcall(M.GetCombatSessionSourceFromType, sess, kind, me)
    if okD and type(d) == "table" then
      if out.total == nil then out.total = num(d.totalAmount) end
      if withSpells and type(d.combatSpells) == "table" then
        for i = 1, math.min(#d.combatSpells, 150) do
          local sp = d.combatSpells[i]
          if type(sp) == "table" then
            local id, amt = num(sp.spellID), num(sp.totalAmount)
            local nm = id and L4.Pcall(function() return C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(id) end)
            if type(nm) == "string" and amt and amt > 0 then out.spells[nm] = (out.spells[nm] or 0) + amt end
          end
        end
      end
    end
  end
  -- no source row for me in a session that exists: I did none of this (a known 0), but only when the list itself was readable
  if out.total == nil and okL and type(list) == "table" and #list == 0 then out.total = 0 end
  return out
end
-- totals now, for a before/after difference against Overall
function Recap.MeterSnap()
  local ST = Enum and Enum.DamageMeterSessionType
  if not (ST and ST.Overall ~= nil and C_DamageMeter) then return nil end
  local me = UnitGUID and L4.Pcall(UnitGUID, "player")
  local snap = {}
  for k, kind in pairs(meterTypes()) do local r = readMine(ST.Overall, kind, me); snap[k] = r and r.total end
  return snap
end
-- 5.0.679: your own running totals (all damage, and per spell) as they stood before a fight. The game's own "current fight" often runs longer than yours in a group
-- (it starts and ends with the others), and such a fight used to be thrown away: about half of all group fights taught the lab nothing. After minus before is always exactly yours.
function Recap.Take()
  local ST = Enum and Enum.DamageMeterSessionType
  if not (ST and ST.Overall ~= nil and C_DamageMeter) then return nil end
  local r = readMine(ST.Overall, meterTypes().done, UnitGUID and L4.Pcall(UnitGUID, "player"), true)
  return r and r.total and { done = r.total, spells = r.spells } or nil
end
function Recap.SetBase() local b = Recap.Take(); if b then Recap.base = b end return b end
local function since(a, b)
  if not (a and b) or b.done < a.done then return nil end      -- lower than before: the meter was reset in between
  local out = { done = b.done - a.done, spells = {} }
  for nm, v in pairs(b.spells) do local d = v - (a.spells[nm] or 0); if d > 0 then out.spells[nm] = d elseif d < 0 then return nil end end
  return out
end
Recap.Since = since
-- read-only: what the meter says for this fight. Returns { from=, done=, taken=, heal=, kicks=, spells= } or nil
function Recap.MeterRead(f)
  local ST = Enum and Enum.DamageMeterSessionType
  if not (ST and C_DamageMeter and C_DamageMeter.GetCombatSessionFromType) then return nil end
  local me = UnitGUID and L4.Pcall(UnitGUID, "player")
  local K = meterTypes()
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
  if type(f and f.base) == "table" then
    local x = since(f.base, Recap.Take())
    if x and x.done > 0 then return { from = "before/after", done = x.done, dur = fd, spells = x.spells } end
  end
  -- last resort: Overall now minus Overall at the pull, only for a short fight Mentor watched from the start
  local a = f and f.meter0
  if type(a) == "table" and fd and fd > 0 and fd <= 600 then
    local b = Recap.MeterSnap() or {}
    local function delta(k) local x, y = a[k], b[k]; if type(x) == "number" and type(y) == "number" and y >= x then return y - x end end
    local got = { from = "delta", done = delta("done"), taken = delta("taken"), heal = delta("heal"), kicks = delta("kicks"), spells = {} }
    -- 3.73: a before/after difference of all zeros means the meter gave nothing (not that you did 0 damage)
    if (got.done or 0) > 0 or (got.taken or 0) > 0 or (got.heal or 0) > 0 then return got end
  end
  return nil
end

AzerothMentor5NS.Mark("Lab/Compat")
AzerothMentor5NS.disk = "5.0.789"      -- the version of these files (Core/Lazy.lua: Disk)

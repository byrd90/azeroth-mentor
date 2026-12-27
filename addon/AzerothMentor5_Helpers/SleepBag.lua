-- Sleeping bag timer: while you lie in the Cozy Sleeping Bag (WoW Forever), a small card counts how long you have been in it, how many Well-Rested stacks you have of the most
-- you can get, and when the next one is due, so you know when to leave with the full buff. The wait for a stack is learned from your own bag time (nothing is guessed).
-- It only reads your own buffs, a few times a second at most, and only while the bag buff is on you.
local ns = AzerothMentor5NS
local B = {}
ns.SleepBag = B
local S, A = ns.Settings, ns.Api
local function get(k) return S.Get("sleepbag", k) end
local function db() AzerothMentor5DB.m = AzerothMentor5DB.m or {}; local d = AzerothMentor5DB.m.sleepbag or {}; AzerothMentor5DB.m.sleepbag = d; d.gaps = d.gaps or {}; return d end
local NAMES = { "well-rested", "cozy sleeping bag", "sleeping bag" }      -- buff names looked for (lower case, plain match)
local state = { since = nil, stacks = 0, at = nil, maxHit = false, pre = false }
local running = false

-- 5.0.267: an hour or more reads as hours and minutes ("1h 16m"), not 76:17 (setting: Hours and minutes)
local function mmss(sec)
  sec = math.max(0, math.floor(sec + .5))
  if sec >= 3600 and get("hours") ~= false then return ("%dh %02dm"):format(math.floor(sec / 3600), math.floor(sec % 3600 / 60)) end
  return ("%d:%02d"):format(math.floor(sec / 60), sec % 60)
end
-- the bag buff on you: name, stacks, time left (nil when no timer), icon
local function bagAura()
  local C = _G.C_UnitAuras; local get1 = C and C.GetAuraDataByIndex
  if not get1 then return nil end
  for i = 1, 40 do
    local ok, d = pcall(get1, "player", i, "HELPFUL")
    if not ok or type(d) ~= "table" then break end
    local nm = d.name
    if type(nm) == "string" and not A.IsSecret(nm) then
      local l = nm:lower()
      for _, p in ipairs(NAMES) do
        if l:find(p, 1, true) then
          local left = (type(d.expirationTime) == "number" and not A.IsSecret(d.expirationTime) and d.expirationTime > 0) and (d.expirationTime - A.Now()) or nil
          return { idx = i, id = d.spellId, name = nm, stacks = (type(d.applications) == "number" and not A.IsSecret(d.applications) and d.applications > 0) and d.applications or 1, left = left, icon = d.icon }
        end
      end
    end
  end
end
-- what the buff does, read from the game's own buff tooltip (e.g. "Experience gains increased by 3%."), once per stack count
local scan, descCache = nil, {}
local function describe(a)
  local key = a.name .. ":" .. a.stacks
  if descCache[key] ~= nil then return descCache[key] or nil end
  if not scan then
    if not _G.CreateFrame then return nil end
    local ok, t = pcall(CreateFrame, "GameTooltip", "AM5BagBuffTip", nil, "GameTooltipTemplate"); if not ok or not t then return nil end
    scan = t
  end
  pcall(scan.SetOwner, scan, UIParent, "ANCHOR_NONE"); pcall(scan.ClearLines, scan)
  local ok = pcall(scan.SetUnitAura, scan, "player", a.idx, "HELPFUL")
  if not ok then ok = pcall(scan.SetUnitBuff, scan, "player", a.idx) end
  local out
  if ok then
    local n = tonumber((A.Safe(scan.NumLines, scan))) or 0
    local parts = {}
    for i = 2, n do
      local l = _G["AM5BagBuffTipTextLeft" .. i]; local t = l and l.GetText and A.Safe(l.GetText, l)
      if type(t) == "string" and not A.IsSecret(t) and t ~= "" and not t:find("remaining", 1, true) then parts[#parts + 1] = t end
    end
    if #parts > 0 then out = table.concat(parts, " ") end
  end
  pcall(scan.Hide, scan)
  descCache[key] = out or false
  return out
end
local function avgGap()
  local g = db().gaps; if #g == 0 then return nil end
  local sum = 0; for _, v in ipairs(g) do sum = sum + v end
  return sum / #g
end
local function rows(a, now)
  local mx = tonumber(get("max")) or 3
  local r = {}
  r[#r + 1] = { type = "buff", icon = a.icon, text = ("|cff8fd18b%s|r  %d of %d"):format(a.name, a.stacks, mx), tip = { a.name, "How many stacks of the bag buff you have, and the most you can get (the Max stacks setting)." } }
  if state.pre and a.stacks >= mx then   -- 5.0.251: the buff was already full when Mentor first saw it (login, reload, or you left the bag): no bag timer, only the buff and what is left of it
    if a.left then r[#r + 1] = { type = "left", icon = "Interface\\Icons\\INV_Misc_Hourglass", text = "Buff left  " .. mmss(a.left), tip = { "Buff left", "How long the buff itself still has." } } end
    return r
  end
  local d = get("effect") ~= false and describe(a)
  if d then r[#r + 1] = { type = "effect", icon = "Interface\\Icons\\Spell_Holy_GreaterBlessingofKings", text = "|cffe6e6e6" .. d .. "|r", tip = { "What you get", "The buff's own description." } } end
  r[#r + 1] = { type = "time", icon = "Interface\\Icons\\INV_Misc_PocketWatch_01", text = "In the bag  |cffffd24d" .. mmss(now - (state.since or now)) .. "|r", tip = { "Time in the bag", "How long you have been lying in it this time." } }
  if a.stacks >= mx then
    r[#r + 1] = { type = "next", icon = "Interface\\Icons\\Spell_ChargePositive", text = "|cff8fd18bFull buffs. Leave whenever you like.|r" }
  else
    local gap, since = avgGap(), now - (state.at or state.since or now)
    local rem = gap and (gap - since)
    if gap and gap > 5 and rem <= 0 then rem = gap - (since % gap) end      -- 5.0.328: overdue (the stack came later than the average): count down a fresh stretch instead of sitting at 0:00
    if gap then r[#r + 1] = { type = "next", icon = "Interface\\Icons\\Spell_Nature_TimeStop", text = "Next stack in about |cffffd24d" .. mmss(rem) .. "|r", tip = { "Next stack", "Worked out from how long the last stacks took you (" .. #db().gaps .. " measured)." } }
    else r[#r + 1] = { type = "next", icon = "Interface\\Icons\\Spell_Nature_TimeStop", text = "|cffc8c8c8Learning how long a stack takes ...|r" } end
  end
  if a.left then r[#r + 1] = { type = "left", icon = "Interface\\Icons\\INV_Misc_Hourglass", text = "Buff left  " .. mmss(a.left), tip = { "Buff left", "How long the buff itself still has." } } end
  return r
end
local LT = { { key = "buff", label = "Buff and stacks" }, { key = "effect", label = "What you get" }, { key = "time", label = "Time in the bag" }, { key = "next", label = "Next stack" }, { key = "left", label = "Buff left" } }
local function paint(a)
  local now = A.Now()
  ns.Dock.Show("sleepbag", { title = "Sleeping bag", icon = a.icon or "Interface\\Icons\\INV_Misc_Bag_10", w = 260, rows = rows(a, now), lineTypes = LT, fit = true,
    buttons = { { "Reset timer", function() local t = A.Now(); state.since, state.at = t, t; local bb = bagAura(); if bb then paint(bb) end end } },      -- 5.0.328: start the bag time and the next-stack count again
    tip = "Counts your time in the Cozy Sleeping Bag and the Well-Rested stacks, so you know when you have the full buff. Right-click to snooze." })
end
local function stop()
  if running then ns.Sched.Stop("sleepbag"); running = false end
  state.since, state.stacks, state.at, state.maxHit, state.pre = nil, 0, nil, false, false
  ns.Dock.Hide("sleepbag")
end
local function update()
  if not (ns.Modules.IsOn("sleepbag") and get("on") ~= false) then stop(); return end
  local a = bagAura()
  if not a then if state.since then stop() end return end
  local now = A.Now()
  if not state.since then state.since, state.at, state.stacks = now, now, a.stacks; if a.stacks >= (tonumber(get("max")) or 3) then state.maxHit = true; state.pre = true end end   -- 5.0.244: a buff that is already full when first seen (login, reload) does not chime
  if a.stacks > state.stacks then      -- a new stack: remember how long it took, for the next-stack time
    local g = db().gaps; g[#g + 1] = now - (state.at or now); while #g > 6 do table.remove(g, 1) end
    state.at, state.stacks = now, a.stacks
  elseif a.stacks < state.stacks then state.stacks, state.at = a.stacks, now end
  local mx = tonumber(get("max")) or 3
  if a.stacks >= mx and not state.maxHit then state.maxHit = true; local now = _G.GetTime and _G.GetTime() or 0; if get("sound") ~= false and _G.PlaySound and now - (state.lastSnd or -1e9) > 600 then state.lastSnd = now; pcall(_G.PlaySound, 888) end end   -- 5.0.243: at most once every 10 minutes (it replayed whenever the buff was re-read)
  paint(a)
  if not running then running = true; ns.Sched.Every("sleepbag", 1, update) end
end
function B.Apply()
  if ns.Modules.IsOn("sleepbag") and get("on") ~= false then
    ns.Ev.On("UNIT_AURA", "sleepbag", function(_, unit) if unit == "player" then ns.Ev.Coalesce("sleepbag_aura", .4, update) end end)
    ns.Ev.On("PLAYER_ENTERING_WORLD", "sleepbag", function() ns.Ev.Coalesce("sleepbag_aura", 1, update) end)
    update()
  else ns.Ev.Off("UNIT_AURA", "sleepbag"); ns.Ev.Off("PLAYER_ENTERING_WORLD", "sleepbag"); stop() end
end
function B.OnLogin() S.OnChange("sleepbag", "sleepbag", function() B.Apply() end); B.Apply() end
function B.Sample()
  ns.Dock.Show("sleepbag", { title = "Sleeping bag (sample)", icon = "Interface\\Icons\\INV_Misc_Bag_10", w = 260, lineTypes = LT, fit = true,
    rows = { { type = "buff", icon = "Interface\\Icons\\INV_Misc_Bag_10", text = "|cff8fd18bWell-Rested|r  2 of 3" }, { type = "effect", icon = "Interface\\Icons\\Spell_Holy_GreaterBlessingofKings", text = "|cffe6e6e6Experience gains increased by 2%.|r" }, { type = "time", text = "In the bag  |cffffd24d12:40|r" }, { type = "next", text = "Next stack in about |cffffd24d4:10|r" } },
    tip = "A sample of the card shown while you lie in the Cozy Sleeping Bag." })
end
function B.Report()
  local L = { ("Sleeping bag check: module %s, switch %s, in the bag now %s, stacks %d, learned stack times %d (average %s)"):format(tostring(ns.Modules.IsOn("sleepbag")), tostring(get("on") ~= false), tostring(state.since ~= nil), state.stacks, #db().gaps, avgGap() and mmss(avgGap()) or "none yet") }
  L[#L + 1] = "Your buffs right now (name, stacks, time left). Send me this list while you are in the bag if the card does not show:"
  local C = _G.C_UnitAuras; local get1 = C and C.GetAuraDataByIndex
  for i = 1, 40 do
    local ok, d = pcall(get1 or function() end, "player", i, "HELPFUL"); if not ok or type(d) ~= "table" then break end
    local nm = A.IsSecret(d.name) and "(hidden)" or tostring(d.name)
    local left = (type(d.expirationTime) == "number" and not A.IsSecret(d.expirationTime) and d.expirationTime > 0) and mmss(d.expirationTime - A.Now()) or "-"
    L[#L + 1] = ("  %s | stacks %s | left %s"):format(nm, A.IsSecret(d.applications) and "?" or tostring(d.applications), left)
  end
  return table.concat(L, "\n")
end
function B.Preview()
  ns.Preview.Show("sleepbag", "Sleeping bag preview", function(p)
    p:Box(0, 0, 250, 66, .05, .06, .08, .9)
    p:Text(8, 6, "Well-Rested  2 of 3", .56, .82, .55, 230); p:Text(8, 24, "In the bag  12:40", 1, .82, .3, 230); p:Text(8, 42, "Next stack in about 4:10", .78, .78, .8, 230)
  end)
end
S.Define("sleepbag", {
  { key = "on", default = true, kind = "check", label = "Sleeping bag timer", tip = "A small card while you lie in the Cozy Sleeping Bag: your time in it, the Well-Rested stacks and when the next one comes.", tab = "Card", preview = true },
  { key = "max", default = 3, kind = "slider", min = 1, max = 5, step = 1, label = "Max stacks", tip = "The most Well-Rested stacks the bag gives (3 on WoW Forever). The card says when you have them all.", tab = "Card", preview = true },
  { key = "effect", default = true, kind = "check", label = "Buff effect", tip = "Show what the buff gives. A line with the buff's own description, like 'Experience gains increased by 3%'.", tab = "Card", preview = true },
  { key = "hours", default = true, kind = "check", label = "Hours and minutes", tip = "Times of an hour or more read as 1h 16m instead of 76:17.", tab = "Card", preview = true },
  { key = "sound", default = true, kind = "check", label = "Sound at full buffs", tip = "A short sound when you reach the most stacks.", tab = "Card" },
})
ns.Mark("Helpers/SleepBag")

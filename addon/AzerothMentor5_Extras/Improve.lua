-- Improve (ported from the 4.6 Improve): how well you used your buttons in a fight. It counts presses, how long a ready ability waited for you, and how much of the fight your
-- damage-over-time spells and your buffs were up, then says what to do better. Mentor only watches. Reads of cooldowns and auras that the game hides in combat are skipped, never
-- guessed. Nothing runs outside a fight (the half-second check starts with the fight and stops with it). Per character; the last 150 scored fights are kept.
-- Not ported: the 4.6 "Reminders" filter that chose which buffs to judge (5.0 judges every buff of your class that you know), the link from the recap card.
local ns = AzerothMentor5NS
local Imp = {}
ns.Improve = Imp
local S, A = ns.Settings, ns.Api
local I = "Interface\\Icons\\"
local fight, last, tracked, buffs, recent = nil, nil, {}, {}, {}
local function now() return A.Now() end
local function num(x) x = tonumber(x); return x and x == x and x or nil end
local function db() AzerothMentor5DB.m = AzerothMentor5DB.m or {}; AzerothMentor5DB.m.improveBy = AzerothMentor5DB.m.improveBy or {}; return AzerothMentor5DB.m.improveBy end
local function classKey() local _, c = A.Safe(_G.UnitClass, "player"); return A.Str(c) end
-- 5.0.681: filed by the character's own id: characters can share a first name on Forever, and playing another class wiped the scores of the first
local ckey
local function charKey()
  if ckey then return ckey end
  local n, r, g = A.Str(A.Safe(_G.UnitName, "player")), A.Str(A.Safe(_G.GetRealmName)), A.Str(A.Safe(_G.UnitGUID, "player"))
  if not n or not g then return nil end
  local d = db()
  if not d[g] then for _, k in ipairs({ n .. "-" .. tostring(r or ""), n .. "-" }) do if d[k] and d[k].class == classKey() then d[g] = d[k]; d[k] = nil; break end end end
  ckey = g
  return g
end
local function life()
  local k = charKey(); if not k then return nil end
  local d = db(); if not d[k] then d[k] = { fights = 0, abil = {}, dots = {}, buffs = {}, log = {}, class = classKey() } end
  local L = d[k]
  -- 5.0.833: fights counted while nothing was watched (the class data was never loaded) say nothing: start the count over, once
  if not L.seen833 then L.seen833 = true; if not L.scoreN and next(L.abil or {}) == nil and next(L.dots or {}) == nil and next(L.buffs or {}) == nil then L.fights = 0 end end
  local c = classKey()
  if c and L.class ~= c then L.abil, L.dots, L.buffs, L.log, L.fights, L.scoreSum, L.scoreN, L.best, L.worst = {}, {}, {}, {}, 0, nil, nil, nil, nil; L.class = c end
  return L
end
local function def() local c = classKey(); return c and ns.ClassData and ns.ClassData.classes and ns.ClassData.classes[c] end

local function cooldownOf(id)
  local start, dur
  local C = _G.C_Spell
  if C and C.GetSpellCooldown then local t = A.Safe(C.GetSpellCooldown, id); if type(t) == "table" then start, dur = t.startTime, t.duration end
  elseif ns.Api.Old.GetSpellCooldown then start, dur = A.Safe(ns.Api.Old.GetSpellCooldown, id) end
  if type(start) ~= "number" or type(dur) ~= "number" or A.IsSecret(start) or A.IsSecret(dur) then return nil end
  if start == 0 or dur <= 1.6 then return 0 end
  return math.max(0, start + dur - now())
end
local function baseCD(id) local ms = _G.GetSpellBaseCooldown and A.Safe(_G.GetSpellBaseCooldown, id); return type(ms) == "number" and ms / 1000 or nil end
function Imp.BaseCD(id) return baseCD(id) end
function Imp.CooldownOf(id) return cooldownOf(id) end
local function usable(id)
  local f = (_G.C_Spell and _G.C_Spell.IsSpellUsable) or _G.IsUsableSpell; if not f then return true end
  local u = A.Safe(f, id); if u == nil or type(u) == "table" then return true end
  return u == true
end
-- names of auras on a unit; value true when you cast it. nil when the game hides auras
local function aurasOf(unit, harmful)
  local out = {}
  local C = _G.C_UnitAuras
  if C and C.GetAuraDataByIndex then
    for i = 1, 40 do
      local ok, d = pcall(C.GetAuraDataByIndex, unit, i, harmful and "HARMFUL" or "HELPFUL")
      if not ok or A.IsSecret(d) then return nil end
      if d == nil then break end
      if type(d) ~= "table" or A.IsSecret(d.name) or A.IsSecret(d.sourceUnit) then return nil end
      local ok2, nm, mine = pcall(function() return d.name, d.sourceUnit == "player" end)
      if ok2 and type(nm) == "string" then out[nm] = mine and true or (out[nm] or false) end
    end
  else
    local f = harmful and _G.UnitDebuff or _G.UnitBuff; if not f then return nil end
    for i = 1, 40 do
      local ok, nm, _, _, _, _, _, src = pcall(f, unit, i)
      if not ok or A.IsSecret(nm) or A.IsSecret(src) then return nil end
      if type(nm) ~= "string" then break end
      out[nm] = (src == "player") or (out[nm] or false)
    end
  end
  return out
end
local function idOf(a)
  if a.id then return a.id end
  local C = _G.C_Spell
  if C and C.GetSpellInfo then local i = A.Safe(C.GetSpellInfo, a.name); if type(i) == "table" and tonumber(i.spellID) then return i.spellID end end
end

-- how long a damage-over-time spell lasts, for every class (the class texts give it only for some)
local LAST = { ["Corruption"] = 18, ["Immolate"] = 15, ["Curse of Agony"] = 24, ["Bane of Agony"] = 24, ["Siphon Life"] = 30, ["Shadow Word: Pain"] = 18, ["Devouring Plague"] = 24, ["Serpent Sting"] = 15, ["Moonfire"] = 12, ["Insect Swarm"] = 12,
  ["Rake"] = 9, ["Rip"] = 12, ["Flame Shock"] = 12, ["Garrote"] = 18, ["Rend"] = 15 }
-- what to watch this fight: your learned class abilities that have a cooldown of 6 seconds or more, are in the press order, or are damage over time
-- rank 1's number is not always "known" once you have a higher rank: the game answers a spell's NAME only when it is in your book
local function knows(id, name)
  if A.SpellKnown(id) then return true end
  local C = _G.C_Spell; if C and C.GetSpellInfo and type(name) == "string" then local i = A.Safe(C.GetSpellInfo, name); return type(i) == "table" and tonumber(i.spellID) ~= nil and A.SpellKnown(i.spellID) end
  return false
end
local needData
local function setup()
  tracked, buffs = {}, {}
  local d = def(); if not d then needData = not ns.ClassData; return end      -- 5.0.833: loaded after this fight (finish), never during one
  local inOrder = {}
  for _, s in ipairs((d.castOrder and d.castOrder.steps) or {}) do for _, sp in ipairs(s.spells or {}) do inOrder[sp[1]] = true end end
  for _, a in ipairs(d.abilities or {}) do
    local sid = idOf(a)
    if sid and knows(sid, a.name) then
      local cd = baseCD(sid) or 0
      local dot = LAST[a.name] ~= nil or type(a.desc) == "string" and a.group ~= "Healing" and a.desc:find("over %d+ sec") ~= nil and a.desc:lower():find("damage", 1, true) ~= nil
      if cd >= 6 or inOrder[a.name] or dot then
        tracked[#tracked + 1] = { name = a.name, id = sid, cd = cd, dot = dot and cd < 6, dur = LAST[a.name] or type(a.desc) == "string" and tonumber(a.desc:match("over (%d+) sec")), st = {} }
        if #tracked >= 30 then break end
      end
    end
  end
  for _, b in ipairs(d.buffs or {}) do if b.id and knows(b.id, b.name) then buffs[#buffs + 1] = b.name end end
end
local tgtKey
local function find(name) for _, t in ipairs(tracked) do if t.name == name then return t end end end

-- the enemy a damage-over-time spell sits on: its own id, or "t" and the number of times you changed target when the game hides the id
local hop = 0
function tgtKey() local g = A.Safe(_G.UnitGUID, "target"); if type(g) == "string" and not A.IsSecret(g) then return "on:" .. g end return "on:t" .. hop end
local function tick()
  if not fight then return end
  local dt = .5
  fight.len = now() - fight.t0
  for _, t in ipairs(tracked) do
    if t.cd >= 6 then
      local left = cooldownOf(t.id)
      if left == nil then fight.cdHidden[t.name] = true; t.st.since = nil end
      if left == 0 and usable(t.id) then t.st.since = t.st.since or now(); fight.ready[t.name] = (fight.ready[t.name] or 0) + dt
      elseif left then t.st.since = nil end
    end
  end
  local hostile = A.Yes(_G.UnitCanAttack, "player", "target") and not A.Yes(_G.UnitIsDead, "player") and not A.Yes(_G.UnitIsDead, "target")
  if hostile then
    local mine = aurasOf("target", true)
    if mine then fight.tgt = fight.tgt + dt; for nm, m in pairs(mine) do if m then fight.dots[nm] = (fight.dots[nm] or 0) + dt end end
    else      -- 5.0.833: the game hides the enemy's effects in a fight: then it is worked out from when you cast each one and how long it lasts ("about")
      fight.tgt = fight.tgt + dt; fight.est = true
      local who, t2 = tgtKey(), now()
      for _, t in ipairs(tracked) do if t.dot and t.dur and (t.st[who] or 0) > t2 then fight.dots[t.name] = (fight.dots[t.name] or 0) + dt end end
    end
  end
  if #buffs > 0 then
    local have = aurasOf("player", false)
    if have then for _, nm in ipairs(buffs) do if have[nm] ~= nil then fight.up[nm] = (fight.up[nm] or 0) + dt end end fight.buffSecs = (fight.buffSecs or 0) + dt end
  end
end
local function start()
  setup()
  fight = { t0 = now(), tgt = 0, casts = {}, ready = {}, delay = {}, cdHidden = {}, dots = {}, up = {}, len = 0, tracked = {} }
  for _, t in ipairs(tracked) do fight.tracked[#fight.tracked + 1] = { name = t.name, cd = t.cd, dot = t.dot, dur = t.dur } end
  local t1 = now()
  for _, c in ipairs(recent) do local ft = t1 - c.t <= 3 and find(c.nm); if ft then fight.casts[c.nm] = (fight.casts[c.nm] or 0) + 1; if ft.dot and ft.dur then ft.st[tgtKey()] = c.t + ft.dur end end end
  recent = {}
  ns.Sched.Every("improve", .5, tick, function() return fight ~= nil end)
end
local function onCast(id)
  local nm = A.SpellName(id); if type(nm) ~= "string" then return end
  if not fight then recent[#recent + 1] = { nm = nm, t = now() }; while #recent > 12 do table.remove(recent, 1) end return end
  local t = find(nm); if not t then return end
  if t.dot and t.dur then t.st[tgtKey()] = now() + t.dur end
  fight.casts[nm] = (fight.casts[nm] or 0) + 1
  if t.st.since then local dl = now() - t.st.since; local e = fight.delay[nm] or { sum = 0, n = 0 }; e.sum = e.sum + dl; e.n = e.n + 1; fight.delay[nm] = e; t.st.since = nil end
end

local function judge(r) if r >= .8 then return "good" elseif r >= .5 then return "warn" end return "bad" end
Imp.Judge = judge
local function summarize(f)
  local s = { len = f.len, abil = {}, dots = {}, buffs = {}, tips = {} }
  for _, t in ipairs(f.tracked) do
    local casts = f.casts[t.name] or 0
    if t.cd >= 6 and not f.cdHidden[t.name] then
      local possible = math.max(1, math.floor(f.len / t.cd) + (f.len >= t.cd and 0 or 1))
      if f.len >= 6 then local d = f.delay[t.name]; s.abil[#s.abil + 1] = { name = t.name, casts = casts, possible = possible, idle = f.ready[t.name] or 0, wait = d and d.n > 0 and d.sum / d.n or nil, cd = t.cd } end
    end
    if t.dot and f.tgt >= 8 and casts > 0 then      -- only one you used in this fight: a cat is not told to keep Moonfire up
      s.dots[#s.dots + 1] = { name = t.name, up = math.min(f.tgt, f.dots[t.name] or 0), of = f.tgt, casts = casts, dur = t.dur, est = f.est } end
  end
  if (f.buffSecs or 0) >= 8 then for _, nm in ipairs(buffs) do s.buffs[#s.buffs + 1] = { name = nm, up = f.up[nm] or 0, of = f.buffSecs } end end
  local tips = s.tips
  local function tip(tag, text, tint) tips[#tips + 1] = { tag = tag, text = text, tint = tint } end
  local worst
  for _, a in ipairs(s.abil) do if a.possible >= 2 and a.casts / a.possible < .5 and (not worst or a.casts / a.possible < worst.casts / worst.possible) then worst = a end end
  if worst then tip("Use more", ("Use %s more. You pressed it %d of about %d times."):format(worst.name, worst.casts, worst.possible), "bad") end
  for _, a in ipairs(s.abil) do if a.wait and a.wait >= 6 and (not worst or a.name ~= worst.name) then tip("Sooner", ("Press %s sooner. It waited about %d seconds after it was ready."):format(a.name, math.floor(a.wait)), "warn"); break end end
  for _, d in ipairs(s.dots) do if d.up / d.of < .5 then tip("Keep up", ("Keep %s on the enemy. It was up only %d%% of the fight."):format(d.name, math.floor(d.up / d.of * 100)), "warn"); break end end
  for _, d in ipairs(s.dots) do
    if d.dur and d.dur > 0 then local expected = math.max(1, math.ceil(f.tgt / d.dur)); if d.casts >= 3 and d.casts >= expected * 2 then tip("Cast less", ("Cast %s less. You cast it %d times, about %d is enough."):format(d.name, d.casts, expected), "warn"); break end end
  end
  for _, b in ipairs(s.buffs) do if b.up / b.of < .6 then tip("Buff", ("%s was off you for much of the fight. Cast it before you pull."):format(b.name), "warn"); break end end
  local sum, n = 0, 0
  for _, a in ipairs(s.abil) do if a.possible >= 2 then sum = sum + math.min(1, a.casts / a.possible); n = n + 1 end end
  for _, d in ipairs(s.dots) do sum = sum + (d.of > 0 and math.min(1, d.up / d.of) or 0); n = n + 1 end
  for _, b in ipairs(s.buffs) do sum = sum + (b.of > 0 and math.min(1, b.up / b.of) or 0); n = n + 1 end
  if n > 0 then s.score = math.floor(sum / n * 100) end
  return s
end
local function avg(t, from, to) local s, n = 0, 0; for i = from, math.min(to, #t) do s = s + t[i]; n = n + 1 end return n > 0 and s / n or nil, n end
function Imp.Trend(log) local t = {}; for i, e in ipairs(log or {}) do t[i] = e.score end return (avg(t, 1, 5)), (avg(t, 6, 10)) end
local function card(s)
  if not (S.Get("improve", "card") and s.tips and #s.tips > 0) then return end
  local rows = {}
  if s.score then
    local L = life(); local a, b = Imp.Trend(L and L.log)
    rows[#rows + 1] = { type = "line", text = ("This fight: %d out of 100%s"):format(s.score, (a and b and #L.log > 5) and (a >= b and "  (getting better)" or "  (dipping)") or "") }
  end
  for i, t in ipairs(s.tips) do if i <= 4 then rows[#rows + 1] = { type = "line", text = t.text } end end
  ns.Dock.Show("improve", { stack = true, title = "Improve", icon = I .. "Spell_Holy_BlessingOfStrength", w = 340, rows = rows, tip = "How well you used your buttons in the last fight. Right-click to snooze.",
    buttons = { { "See all", function() Imp.Open() end } } })
end
local function finish()
  local f = fight; if not f then return end
  fight = nil; ns.Sched.Stop("improve")
  if needData then needData = nil; ns.Sched.After(3, function() if not ns.ClassData and not A.InCombat() then pcall(ns.Load, "cdata") elseif not ns.ClassData then needData = true end end) end
  f.len = now() - f.t0
  if f.len < 5 then last = nil; return end
  local s = summarize(f); last = s
  pcall(card, s)
  local L = life(); if not L then return end
  if #tracked == 0 and #buffs == 0 then return end      -- nothing was watched: not a fight to count
  L.fights = L.fights + 1
  if s.score then
    L.scoreSum = (L.scoreSum or 0) + s.score; L.scoreN = (L.scoreN or 0) + 1
    if not L.best or s.score > L.best then L.best = s.score end
    if not L.worst or s.score < L.worst then L.worst = s.score end
    table.insert(L.log, 1, { t = _G.time and _G.time() or 0, len = s.len, score = s.score, tip = s.tips[1] and s.tips[1].text, zone = A.Str(A.Safe(_G.GetRealZoneText)) or "" })
    while #L.log > 150 do table.remove(L.log) end
  end
  for _, a in ipairs(s.abil) do
    local e = L.abil[a.name] or { casts = 0, possible = 0, idle = 0, waitSum = 0, waitN = 0, fights = 0, cd = a.cd }
    e.casts = e.casts + a.casts; e.possible = e.possible + a.possible; e.idle = e.idle + a.idle; e.fights = e.fights + 1; e.cd = a.cd
    if a.wait then e.waitSum = e.waitSum + a.wait; e.waitN = e.waitN + 1 end
    L.abil[a.name] = e
  end
  for _, d in ipairs(s.dots) do local e = L.dots[d.name] or { up = 0, of = 0 }; e.up = e.up + d.up; e.of = e.of + d.of; L.dots[d.name] = e end
  for _, b in ipairs(s.buffs) do local e = L.buffs[b.name] or { up = 0, of = 0 }; e.up = e.up + b.up; e.of = e.of + b.of; L.buffs[b.name] = e end
end
function Imp.Last() return last end
function Imp.Reset() local k = charKey(); if k then db()[k] = nil end end
-- seconds an ability has been ready but not pressed in this fight; nil outside a fight
function Imp.ReadyFor(name) if not fight then return nil end local t = find(name); if t and t.st.since then return now() - t.st.since end return 0 end
Imp.Test = { start = start, cast = onCast, tick = tick, finish = finish, tracked = function() return #tracked end }

-- ---------- the window ----------
local win
local function pct(r) return ("%d%%"):format(math.floor(r * 100 + .5)) end
local function tint(r) return r >= .8 and "|cff40d95a" or r >= .5 and "|cffffd24d" or "|cffff5a4a" end
function Imp.Rows(tab)
  local L = life(); local list = {}
  if not L or L.fights == 0 then return list end
  if tab == "all" then
    if (L.scoreN or 0) > 0 then
      local a = L.scoreSum / L.scoreN
      list[#list + 1] = { a = "Your fight score, all time", b = tint(a / 100) .. math.floor(a) .. "|r  (best " .. (L.best or 0) .. ", worst " .. (L.worst or 0) .. ", " .. L.scoreN .. " fights)", tip = { "Fight score", "Every scored fight since you started. 100 means you used everything about as often as you could." } }
      local x, y = Imp.Trend(L.log)
      if x and y and #L.log > 5 then list[#list + 1] = { a = "Last 5 fights vs the 5 before", b = ("%d vs %d  (%s)"):format(x, y, x >= y and "getting better" or "dipping") } end
    end
    local items = {}
    for n, e in pairs(L.abil) do if e.possible >= 3 then items[#items + 1] = { n = n, r = math.min(1, e.casts / e.possible) } end end
    table.sort(items, function(a, b) return a.r < b.r end)
    if #items > 0 and items[1].r < .7 then list[#list + 1] = { a = "Best thing to work on", b = ("Press %s more often (used %d%% of the times you could)"):format(items[1].n, math.floor(items[1].r * 100)) } end
    if (L.scoreN or 0) == 0 then list[#list + 1] = { a = ("No fight scored yet. Mentor is watching %d of your spells and %d buffs."):format(#tracked, #buffs), tip = { "Nothing to score", "A fight is scored only when Mentor can watch at least one of your big buttons, damage over time spells or buffs. Run Improve check to see how many it found." } } end
    list[#list + 1] = { a = ("Based on %d fights. Mentor only watches."):format(L.fights), head = true }
  elseif tab == "buttons" then
    local items = {}
    for n, e in pairs(L.abil) do if e.possible >= 3 then items[#items + 1] = { n = n, e = e, r = math.min(1, e.casts / e.possible) } end end
    table.sort(items, function(a, b) return a.r < b.r end)
    for _, it in ipairs(items) do
      local e = it.e; local wait = e.waitN > 0 and e.waitSum / e.waitN or nil
      list[#list + 1] = { a = it.n, icon = A.SpellIcon(it.n), b = tint(it.r) .. pct(it.r) .. "|r used" .. (wait and ("  waits " .. math.floor(wait) .. "s") or ""),
        tip = { it.n, ("Pressed %d times. You could have used it about %d times."):format(e.casts, e.possible), ("Cooldown %d seconds. Ready but unused for about %d seconds per fight."):format(e.cd or 0, e.fights > 0 and math.floor(e.idle / e.fights) or 0) } }
    end
  elseif tab == "dots" then
    local items = {}
    for n, e in pairs(L.dots) do if e.of > 0 then items[#items + 1] = { n = n, r = e.up / e.of } end end
    table.sort(items, function(a, b) return a.r < b.r end)
    for _, it in ipairs(items) do list[#list + 1] = { a = it.n, icon = A.SpellIcon(it.n), b = tint(it.r) .. pct(it.r) .. "|r of the fight on the enemy", tip = { it.n, "Share of the time you fought an enemy that this spell was on it. Press it again just before it ends." } } end
  elseif tab == "buffs" then
    local items = {}
    for n, e in pairs(L.buffs) do if e.of > 0 then items[#items + 1] = { n = n, r = e.up / e.of } end end
    table.sort(items, function(a, b) return a.r < b.r end)
    for _, it in ipairs(items) do list[#list + 1] = { a = it.n, icon = A.SpellIcon(it.n), b = tint(it.r) .. pct(it.r) .. "|r of the fight on you" } end
  else   -- last
    local s = last
    if s then
      if s.score then list[#list + 1] = { a = "Score", b = tint(s.score / 100) .. s.score .. "|r out of 100" } end
      for _, t in ipairs(s.tips) do list[#list + 1] = { a = t.tag, b = t.text } end
      for _, a in ipairs(s.abil) do list[#list + 1] = { a = a.name, icon = A.SpellIcon(a.name), b = ("pressed %d of about %d%s"):format(a.casts, a.possible, a.wait and ("  waits " .. math.floor(a.wait) .. "s") or "") } end
      for _, d in ipairs(s.dots) do list[#list + 1] = { a = d.name, icon = A.SpellIcon(d.name), b = (d.est and "on the enemy about %d%% of the fight" or "on the enemy %d%% of the fight"):format(d.of > 0 and math.floor(d.up / d.of * 100) or 0) } end
      for _, b in ipairs(s.buffs) do list[#list + 1] = { a = b.name, icon = A.SpellIcon(b.name), b = ("on you %d%% of the fight"):format(b.of > 0 and math.floor(b.up / b.of * 100) or 0) } end
    end
  end
  return list
end
function Imp.Paint() if win then local t = win.tab or "all"; local l = Imp.Rows(t); win:Set(l, 0) end end
function Imp.Open()
  if not ns.Modules.IsOn("improve") then return end
  if not win then
    win = ns.LineWin.New({ key = "improve", title = "Improve", banner = { icon = "Interface\\Icons\\Ability_Marksmanship", noun = "note", b = "How your last fights went", tint = { .95, .55, .48 } }, w = 540, rows = 14, aw = 190, empty = "Fight a few enemies. After a fight of 6 seconds or more this shows how often you pressed your big buttons, how long they waited for you, and how much of the fight your damage over time and buffs were up.",
      tabs = { { "all", "Overall" }, { "buttons", "Big buttons" }, { "dots", "Over time" }, { "buffs", "Buffs" }, { "last", "Last fight" } },
      onTab = function() Imp.Paint() end, foot = { { "Start over", function() Imp.Reset(); Imp.Paint() end } } })
    win:HookScript("OnShow", Imp.Paint)
  end
  win:Show(); win:Raise(); Imp.Paint()
end
function Imp.Report()
  local L = life(); local n = 0; for _ in pairs(L and L.abil or {}) do n = n + 1 end
  return ("Improve | module %s | card %s | fights %d | scored %d | abilities %d | in fight %s | watching %d spells, %d buffs"):format(ns.Modules.StatusText("improve"), tostring(S.Get("improve", "card")), L and L.fights or 0, L and L.scoreN or 0, n, tostring(fight ~= nil), #tracked, #buffs)
end
function Imp.Preview() ns.Preview.Show("improve", "Improve preview", function(p) p:Box(0, 0, 300, 66, .09, .09, .12, .96); p:Text(8, 6, "This fight: 78 out of 100", 1, .82, .3); p:Text(8, 26, "Use Corruption more. Pressed 2 of about 5.", .9, .9, .9) end) end
S.Define("improve", { { key = "card", default = true, kind = "check", label = "Fight card", tip = "Show a card after a fight with what to do better. Only when a fight of 6 seconds or more had something to improve." } })
ns.Ev.On("PLAYER_REGEN_DISABLED", "improve", function() if ns.Modules.IsOn("improve") then start() end end)
ns.Ev.On("PLAYER_REGEN_ENABLED", "improve", function() finish() end)
ns.Ev.On("PLAYER_TARGET_CHANGED", "improve", function() if fight then hop = hop + 1 end end)
ns.Ev.On("PLAYER_DEAD", "improve", function() finish() end)
ns.Ev.On("UNIT_SPELLCAST_SUCCEEDED", "improve", function(_, unit, _, id) if unit == "player" and type(id) == "number" and ns.Modules.IsOn("improve") then onCast(id) end end)
ns.Mark("Extras/Improve")

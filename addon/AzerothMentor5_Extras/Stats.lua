-- Statistics (ported from the 4.6 Stats): lifetime numbers from every fight Mentor records (damage per ability, records, streaks, creatures that beat you) and this session's
-- experience and gold. Read-only; nothing here changes play. Per character. Critical hit rate, casts per spell, kills and experience per fight are counted only while a fight is on (Combat.lua calls FightStart); the Rotation lab's findings have their own window.
local ns = AzerothMentor5NS
local St = {}
ns.Stats = St
local S, A = ns.Settings, ns.Api
local CAP = 80
local function db() AzerothMentor5DB.m = AzerothMentor5DB.m or {}; AzerothMentor5DB.m.statsBy = AzerothMentor5DB.m.statsBy or {}; return AzerothMentor5DB.m.statsBy end
-- 5.0.681: filed by the character's own id. Name and realm are not enough on Forever: characters can share a first name, and all of them counted into one list.
-- The old shared list goes to the highest character of that name (it did most of it); the others start their own.
local ckey
local function charKey()
  if ckey then return ckey end
  local n, r, g = A.Str(A.Safe(_G.UnitName, "player")), A.Str(A.Safe(_G.GetRealmName)), A.Str(A.Safe(_G.UnitGUID, "player"))
  if not n or not g then return nil end
  local d = db()
  if not d[g] then
    local lv, top = A.Num(A.Safe(_G.UnitLevel, "player")) or 0, true
    for k, a in pairs(AzerothMentor5DB.alts or {}) do if k ~= g and type(a) == "table" and (a.name == n or type(a.name) == "string" and a.name:sub(1, #n + 1) == n .. " ") and (tonumber(a.level) or 0) > lv then top = false end end
    if top then for _, k in ipairs({ n .. "-" .. tostring(r or ""), n .. "-" }) do if d[k] then d[g] = d[k]; d[k] = nil; break end end end
  end
  ckey = g
  return g
end
local function fresh() return { v = 1, kills = 0, xp = 0, swings = 0, crits = 0, since = _G.time and _G.time() or 0, spells = {}, killers = {}, zones = {}, mobs = {}, fights = 0, deaths = 0, dur = 0, done = 0, taken = 0, heal = 0, kicks = 0, streak = 0, bestStreak = 0 } end
local function st() local k = charKey(); if not k then return nil end local d = db(); if not d[k] then d[k] = fresh() end return d[k] end
local function num(x) x = tonumber(x); return x and x == x and x or nil end
function St.Raw() return st() end      -- the numbers themselves (Home > Combat)

-- ---------- what the game's damage meter cannot give: casts per spell, critical hits, kills and experience per fight ----------
-- Listened to only while a fight is on: the Combat recap calls FightStart when it begins and Record when it ends (which stops the listening).
local cur, watching, lastCast
local XPPAT
local function spellName(id)
  if type(id) ~= "number" or A.IsSecret(id) then return nil end
  local n = _G.C_Spell and C_Spell.GetSpellName and A.Safe(C_Spell.GetSpellName, id) or (ns.Api.Old.GetSpellInfo and A.Safe(ns.Api.Old.GetSpellInfo, id))
  return type(n) == "string" and not A.IsSecret(n) and n ~= "" and n or nil
end
local function stale() return cur and A.Now() - cur.t0 > 900 end
local function onCast(_, unit, _, id)
  if not cur then return end
  if stale() then St.FightStop(); return end
  local n = spellName(id); if not n then return end
  cur.casts[n] = (cur.casts[n] or 0) + 1; lastCast = A.Now()
end
local function onCombat(_, unit, action, flag, amount)
  if not cur or type(unit) ~= "string" or A.IsSecret(unit) or A.IsSecret(action) or action ~= "WOUND" then return end
  -- your own hits on your target only (the same hit arrives for "target" and for its nameplate): the ones right after a cast of yours
  local mine = unit == "target"
  if not mine and unit:find("^nameplate") then mine = not (_G.UnitIsUnit and A.Yes(_G.UnitIsUnit, unit, "target")) end
  if not mine or not lastCast or A.Now() - lastCast > 2 then return end
  cur.swings = cur.swings + 1
  if (not A.IsSecret(flag)) and flag == "CRITICAL" then cur.crits = cur.crits + 1 end
end
local function onXp(_, msg)
  if not cur or type(msg) ~= "string" or A.IsSecret(msg) then return end
  XPPAT = XPPAT or (type(_G.COMBATLOG_XPGAIN_FIRSTPERSON) == "string" and _G.COMBATLOG_XPGAIN_FIRSTPERSON:gsub("([%^%$%(%)%.%[%]%*%+%-%?])", "%%%1"):gsub("%%%%s", "(.+)"):gsub("%%%%d", "(%%d+)") or false)
  local n = XPPAT and select(2, msg:match("^" .. XPPAT)) or msg:match("gain (%d+)")
  n = tonumber(n); if n and n > 0 then cur.kills = cur.kills + 1; cur.xp = cur.xp + n end
end
function St.FightStart()
  if not ns.Modules.IsOn("stats") or cur then return end
  cur = { t0 = A.Now(), casts = {}, swings = 0, crits = 0, kills = 0, xp = 0 }; lastCast = nil
  ns.Ev.OnUnit("UNIT_SPELLCAST_SUCCEEDED", "player", "statsfight", onCast)
  ns.Ev.On("UNIT_COMBAT", "statsfight", onCombat)
  ns.Ev.On("CHAT_MSG_COMBAT_XP_GAIN", "statsfight", onXp)
end
function St.FightStop()
  cur = nil
  ns.Ev.Off("UNIT_SPELLCAST_SUCCEEDED", "statsfight"); ns.Ev.Off("UNIT_COMBAT", "statsfight"); ns.Ev.Off("CHAT_MSG_COMBAT_XP_GAIN", "statsfight")
end

-- called once per finished fight by the Combat recap
function St.Record(f, died, killer)
  local mine = cur; St.FightStop()
  if not ns.Modules.IsOn("stats") then return end
  local s = st(); if not (s and f) then return end
  mine = mine or { casts = {}, swings = 0, crits = 0, kills = 0, xp = 0 }
  local dur = num(f.dur) or 0
  if dur < 3 and not died then return end
  s.fights = s.fights + 1; s.dur = s.dur + dur
  if died then s.deaths = s.deaths + 1; s.streak = 0
    if killer and killer ~= "Unknown" then s.killers[killer] = (s.killers[killer] or 0) + 1 end
  else s.streak = s.streak + 1; if s.streak > s.bestStreak then s.bestStreak = s.streak end end
  s.kills = (s.kills or 0) + mine.kills; s.xp = (s.xp or 0) + mine.xp; s.swings = (s.swings or 0) + mine.swings; s.crits = (s.crits or 0) + mine.crits
  local zone = A.Safe(_G.GetRealZoneText)
  if type(zone) == "string" and zone ~= "" then s.zones[zone] = (s.zones[zone] or 0) + dur end
  local done, taken, heal, kicks = num(f.done), num(f.taken), num(f.heal), num(f.kicks)
  s.taken = s.taken + (taken or 0); s.heal = s.heal + (heal or 0); s.kicks = s.kicks + (kicks or 0)
  -- how fights against one kind of creature went (single-creature and pair fights only, so the numbers mean something)
  local names, nn = {}, 0
  for nm in pairs(f.enemies or {}) do nn = nn + 1; names[#names + 1] = nm end
  if nn >= 1 and nn <= 2 then
    for _, nm in ipairs(names) do
      local m = s.mobs[nm]
      if not m then local c = 0; for _ in pairs(s.mobs) do c = c + 1 end if c < 150 then m = { n = 0, d = 0, dur = 0, tk = 0 }; s.mobs[nm] = m end end
      if m then m.n = m.n + 1; m.dur = m.dur + dur; m.tk = m.tk + (taken or 0); if died then m.d = m.d + 1 end end
    end
  end
  local when, lv = _G.time and _G.time() or 0, A.Num(A.Safe(_G.UnitLevel, "player"))
  local function rec(key, val, extra) if val and val > 0 and (not s[key] or val > s[key].v) then s[key] = { v = val, t = when, lv = lv, z = zone, x = extra } end end
  if done and done > 0 then s.done = s.done + done; rec("bestFight", done); if dur >= 8 then rec("bestDps", done / dur, math.floor(dur)) end end
  rec("longest", dur); rec("mostKills", mine.kills); rec("mostXp", mine.xp); rec("mostTaken", taken); rec("mostHeal", heal); rec("mostKicks", kicks)
  if f.minHp and num(f.minHp) and not died and (not s.closest or f.minHp < s.closest.v) then s.closest = { v = f.minHp, t = when, z = zone, x = killer } end
  for nm, c in pairs(mine.casts) do
    local sp = s.spells[nm]
    if not sp then local n = 0; for _ in pairs(s.spells) do n = n + 1 end if n < CAP then sp = { dmg = 0, fights = 0, best = 0, casts = 0 }; s.spells[nm] = sp end end
    if sp then sp.casts = (sp.casts or 0) + c end
  end
  for nm, amt in pairs(f.spells or {}) do
    local sp = s.spells[nm]
    if not sp then local n = 0; for _ in pairs(s.spells) do n = n + 1 end if n < CAP then sp = { dmg = 0, fights = 0, best = 0 }; s.spells[nm] = sp end end
    if sp then sp.casts = sp.casts or 0 end
    if sp and num(amt) then sp.dmg = sp.dmg + amt; sp.fights = sp.fights + 1; if amt > sp.best then sp.best = amt end end
  end
end

-- ---------- this session: experience, gold and time since login ----------
local sess = { t0 = A.Now(), xp = 0 }
function St.SessionRows()
  local rows = {}
  local secs = math.max(A.Now() - sess.t0, 1)
  local h = secs / 3600
  rows[#rows + 1] = { "Time played this session", secs >= 3600 and ("%dh %dm"):format(math.floor(secs / 3600), math.floor((secs % 3600) / 60)) or ("%dm"):format(math.floor(secs / 60)), "How long since you logged in or reloaded." }
  if sess.xp > 0 then
    rows[#rows + 1] = { "Experience gained", ("%d  (%d per hour)"):format(sess.xp, math.floor(sess.xp / h)) }
    local mx, cur = sess.lastMax, sess.last
    if mx and cur and sess.xp / h > 0 and mx > cur then
      local mins = (mx - cur) / (sess.xp / h) * 60
      rows[#rows + 1] = { "Next level at this pace", mins >= 60 and ("%dh %dm"):format(math.floor(mins / 60), math.floor(mins % 60)) or ("%dm"):format(math.ceil(mins)) }
    end
  end
  local m = sess.gold0 and num(A.Safe(_G.GetMoney))
  if m then
    local d = m - sess.gold0
    local g = math.floor(math.abs(d) / 10000)
    rows[#rows + 1] = { d >= 0 and "Gold gained" or "Gold spent", ("%s%dg %ds"):format(d < 0 and "-" or "", g, math.floor((math.abs(d) % 10000) / 100)) .. (d > 0 and ("  (%dg per hour)"):format(math.floor(d / 10000 / h)) or "") }
  end
  return rows
end

local function fmt(n) n = n or 0; if n >= 1e6 then return ("%.2fM"):format(n / 1e6) elseif n >= 1e4 then return ("%.1fk"):format(n / 1e3) end return ("%.0f"):format(n) end
local function dt(sec) sec = sec or 0; if sec >= 3600 then return ("%dh %dm"):format(math.floor(sec / 3600), math.floor((sec % 3600) / 60)) end return ("%dm %ds"):format(math.floor(sec / 60), math.floor(sec % 60)) end
-- sections { title, rows = { { label, value, tip } } }
function St.Sections()
  local s = st(); local out = {}
  local function add(title) local t = { title = title, rows = {} }; out[#out + 1] = t; return t.rows end
  do local r = add("This session"); for _, x in ipairs(St.SessionRows()) do r[#r + 1] = x end end
  if not s or s.fights == 0 then return out end
  local function when(r) return r.t and r.t > 0 and _G.date and _G.date("%b %d", r.t) or "" end
  local list = {}
  for nm, m in pairs(s.mobs or {}) do if m.d > 0 and m.n >= 2 then list[#list + 1] = { nm, m } end end
  table.sort(list, function(a, b) local ra, rb = a[2].d / a[2].n, b[2].d / b[2].n; if ra ~= rb then return ra > rb end return a[1] < b[1] end)
  if #list > 0 then local r = add("Creatures that beat you"); for i = 1, math.min(5, #list) do local m = list[i][2]; r[#r + 1] = { list[i][1], ("died %d of %d fights (%d%%)"):format(m.d, m.n, math.floor(m.d / m.n * 100 + .5)) } end end
  local r = add("Overview")
  r[#r + 1] = { "Fights recorded", tostring(s.fights) }
  r[#r + 1] = { "Won / died", ("%d / %d  (%d%% survived)"):format(s.fights - s.deaths, s.deaths, math.floor((s.fights - s.deaths) / s.fights * 100 + .5)) }
  r[#r + 1] = { "Time in combat", dt(s.dur) }
  r[#r + 1] = { "Average fight", dt(s.dur / s.fights) }
  if s.done > 0 then r[#r + 1] = { "Damage dealt", fmt(s.done) }; r[#r + 1] = { "Damage per second, all fights", ("%.1f"):format(s.done / math.max(s.dur, 1)) } end
  if (s.kills or 0) > 0 then r[#r + 1] = { "Kills", tostring(s.kills) }; if s.done > 0 then r[#r + 1] = { "Average damage per kill", fmt(s.done / s.kills) } end end
  if s.taken > 0 then r[#r + 1] = { "Damage taken", fmt(s.taken) } end
  if s.heal > 0 then r[#r + 1] = { "Healing done", fmt(s.heal) } end
  if s.kicks > 0 then r[#r + 1] = { "Interrupts", tostring(s.kicks) } end
  if (s.xp or 0) > 0 then r[#r + 1] = { "Experience from fights", fmt(s.xp) } end
  if (s.swings or 0) >= 10 then r[#r + 1] = { "Critical hit rate", ("%.1f%%  (%.0f of %.0f hits)"):format(s.crits / s.swings * 100, s.crits, s.swings), "Counted for hits that land right after one of your casts (ranged and spell hits; pure auto-attack swings are not counted)." } end
  local rr = add("Records")
  local function R(label, key, f2) local x = s[key]; if x then rr[#rr + 1] = { label, f2(x) .. (x.z and x.z ~= "" and ("  " .. x.z) or "") .. (when(x) ~= "" and ("  " .. when(x)) or "") } end end
  R("Best damage per second", "bestDps", function(x) return ("%.1f /s over %.0fs"):format(x.v, x.x or 0) end)
  R("Most damage in one fight", "bestFight", function(x) return fmt(x.v) end)
  R("Longest fight", "longest", function(x) return dt(x.v) end)
  R("Most kills in one fight", "mostKills", function(x) return tostring(x.v) end)
  R("Most experience in one fight", "mostXp", function(x) return fmt(x.v) end)
  R("Most damage taken in a fight", "mostTaken", function(x) return fmt(x.v) end)
  R("Most healing in a fight", "mostHeal", function(x) return fmt(x.v) end)
  R("Most interrupts in a fight", "mostKicks", function(x) return tostring(x.v) end)
  if s.closest then rr[#rr + 1] = { "Closest call (lowest health survived)", ("%.0f%%"):format((s.closest.v or 0) * ((s.closest.v or 0) <= 1 and 100 or 1)) } end
  rr[#rr + 1] = { "Longest streak without dying", ("%d fights (now %d)"):format(s.bestStreak, s.streak) }
  local sl = {}
  for nm, sp in pairs(s.spells) do sl[#sl + 1] = { nm, sp } end
  table.sort(sl, function(a, b) return a[2].dmg > b[2].dmg end)
  if #sl > 0 then
    local ab = add("Damage per ability (average per fight it was used)")
    for i = 1, math.min(#sl, 12) do local nm, sp = sl[i][1], sl[i][2]; if sp.dmg > 0 then ab[#ab + 1] = { nm, "avg " .. fmt(sp.dmg / math.max(sp.fights, 1)), ("total %s, best %s in one fight, used in %d fights"):format(fmt(sp.dmg), fmt(sp.best), sp.fights) .. ((sp.casts or 0) > 0 and (", %.0f casts, %s per cast"):format(sp.casts, fmt(sp.dmg / sp.casts)) or "") } end end
    if s.done > 0 then local sh = add("Share of your damage"); for i = 1, math.min(#sl, 6) do if sl[i][2].dmg > 0 then sh[#sh + 1] = { sl[i][1], ("%.0f%%"):format(sl[i][2].dmg / s.done * 100) } end end end
  end
  local fn = add("Fun")
  local fav, favN = nil, 0; for nm, sp in pairs(s.spells) do if (sp.casts or 0) > favN then fav, favN = nm, sp.casts end end
  if fav then fn[#fn + 1] = { "Favourite spell (most casts)", ("%s, %.0f casts"):format(fav, favN) } end
  local totalCasts = 0; for _, sp in pairs(s.spells) do totalCasts = totalCasts + (sp.casts or 0) end
  if totalCasts > 0 then fn[#fn + 1] = { "Spells cast", tostring(totalCasts) .. (s.dur > 0 and (" (about %.1f per minute of combat)"):format(totalCasts / s.dur * 60) or "") } end
  local kn, kv = nil, 0; for nm, c in pairs(s.killers) do if c > kv then kn, kv = nm, c end end
  if kn then fn[#fn + 1] = { "Your nemesis", ("%s, killed you %d time%s"):format(kn, kv, kv == 1 and "" or "s") } end
  local zn, zv = nil, 0; for nm, c in pairs(s.zones) do if c > zv then zn, zv = nm, c end end
  if zn then fn[#fn + 1] = { "Most fighting time in", ("%s, %s"):format(zn, dt(zv)) } end
  if (s.kills or 0) > 0 and (s.xp or 0) > 0 then fn[#fn + 1] = { "Average experience per kill", fmt(s.xp / s.kills) } end
  if s.deaths > 0 then fn[#fn + 1] = { "A fight ends in your death about", ("once in %.0f"):format(s.fights / s.deaths) } end
  return out
end
function St.Text()
  local L = { "Mentor statistics" }
  for _, sec in ipairs(St.Sections()) do L[#L + 1] = ""; L[#L + 1] = sec.title; for _, r in ipairs(sec.rows) do L[#L + 1] = "  " .. r[1] .. ": " .. r[2] end end
  return table.concat(L, "\n")
end
-- your own record against one creature name: { n = fights, d = deaths, dur = average seconds, tk = average damage taken } or nil (needs 2 fights)
function St.MobRecord(name)
  local s = st(); local m = s and s.mobs and name and s.mobs[name]
  if not m or m.n < 2 then return nil end
  return { n = m.n, d = m.d, dur = m.dur / m.n, tk = m.tk / m.n }
end
function St.Reset() local k = charKey(); if k then db()[k] = nil end end

-- ---------- the window ----------
local win
local TIPS = { ["Fights recorded"] = "Every fight of 3 seconds or more that Mentor saw.", ["Damage per second, all fights"] = "All your damage divided by all your time in combat." }
function St.Paint()
  if not win then return end
  local list = {}
  for _, sec in ipairs(St.Sections()) do
    list[#list + 1] = { a = sec.title, head = true }
    for _, r in ipairs(sec.rows) do list[#list + 1] = { a = r[1], b = r[2], right = true, tip = { r[1], r[3] or TIPS[r[1]] or r[2] } } end
  end
  -- 5.0.780: a banner with the first numbers of the first section as chips
  do
    local secs = St.Sections(); local first = secs[1]; local chips, n = {}, 0
    for _, sec in ipairs(secs) do n = n + #sec.rows end
    local cols = { { .45, .8, 1 }, { .6, .9, .5 }, { 1, .82, .3 } }
    for i = 1, math.min(3, first and #first.rows or 0) do local r = first.rows[i]; chips[i] = { (tostring(r[1]):match("^(%S+)") or ""):sub(1, 10), tostring(r[2]), cols[i], { r[1], r[3] or TIPS[r[1]] or tostring(r[2]) } } end
    ns.LineWin.Banner(win, { icon = "Interface\\Icons\\INV_Misc_Note_01", a = "Statistics", b = n .. " numbers in " .. #secs .. " groups", chips = chips, tint = { .45, .72, 1 } })
  end
  win:Set(list)
end
function St.Open()
  if not ns.Modules.IsOn("stats") then return end
  if not win then
    win = ns.LineWin.New({ key = "stats", title = "Statistics", w = 560, rows = 18, aw = 250, headH = 100, empty = "No fights recorded yet. Finish a fight of 3 seconds or more and the numbers start here.",
      foot = { { "Copy statistics", function() ns.TestWin.Copy(St.Text()) end }, { "Reset statistics", function() St.Reset(); St.Paint() end } } })
    win:HookScript("OnShow", St.Paint)
  end
  win:Show(); win:Raise(); St.Paint()
end
function St.Report() local s = st(); return ("Statistics | module %s | fights %d | deaths %d | abilities known %d\n"):format(ns.Modules.StatusText("stats"), s and s.fights or 0, s and s.deaths or 0, (function() local n = 0 for _ in pairs(s and s.spells or {}) do n = n + 1 end return n end)()) .. St.Text() end
function St.Preview()
  ns.Preview.Show("stats", "Statistics preview", function(p) p:Box(0, 0, 300, 70, .09, .09, .12, .96); p:Text(8, 6, "Overview", 1, .82, .3); p:Text(8, 24, "Fights recorded: 42", .9, .9, .9); p:Text(8, 42, "Won / died: 39 / 3  (93% survived)", .9, .9, .9) end)
end
ns.Ev.On("PLAYER_ENTERING_WORLD", "stats", function() sess.gold0 = sess.gold0 or num(A.Safe(_G.GetMoney)); sess.last = num(A.Safe(_G.UnitXP, "player")); sess.lastMax = num(A.Safe(_G.UnitXPMax, "player")) end)
ns.Ev.On("PLAYER_XP_UPDATE", "stats", function()
  if not ns.Modules.IsOn("stats") then return end
  local cur, mx = num(A.Safe(_G.UnitXP, "player")), num(A.Safe(_G.UnitXPMax, "player"))
  if cur and sess.last then local gain = cur - sess.last; if gain < 0 and sess.lastMax then gain = gain + sess.lastMax end if gain > 0 then sess.xp = sess.xp + gain end end   -- a level-up in between
  sess.last, sess.lastMax = cur or sess.last, mx or sess.lastMax
end)
ns.Ev.Login("stats", function() sess.gold0 = num(A.Safe(_G.GetMoney)); sess.last = num(A.Safe(_G.UnitXP, "player")); sess.lastMax = num(A.Safe(_G.UnitXPMax, "player")) end)
ns.Mark("Extras/Stats")

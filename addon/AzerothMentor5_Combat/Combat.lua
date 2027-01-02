-- Combat: what just happened in a fight, who killed you, and who has killed you before. Mentor only watches and explains.
-- Forever does not let addons read the combat log, so a fight is described by what the game still shows: how long it lasted, who you fought,
-- how low your health went, and the enemy player who was fighting you when you died (a best guess, marked as one).
-- Listens only while the module is on; the one-second health sample runs only during a fight.
local ns = AzerothMentor5NS
local C = {}
ns.Combat = C
local S, A, W = ns.Settings, ns.Api, ns.Window
local function get(k) return S.Get("combat", k) end
local function db()
  AzerothMentor5DB.m = AzerothMentor5DB.m or {}
  local d = AzerothMentor5DB.m.combat or {}; AzerothMentor5DB.m.combat = d
  d.fights, d.deaths, d.pvp = d.fights or {}, d.deaths or {}, d.pvp or {}
  return d
end
local function now() return A.Now and A.Now() or (_G.GetTime and _G.GetTime() or 0) end
local function stamp() return _G.time and _G.time() or 0 end
local function zone() local z, s = A.Safe(_G.GetZoneText), A.Safe(_G.GetSubZoneText); z = type(z) == "string" and z or "?"; return (type(s) == "string" and s ~= "") and (z .. " - " .. s) or z end
local function dur(s) s = math.floor(tonumber(s) or 0); if s >= 60 then return ("%dm %ds"):format(math.floor(s / 60), s % 60) end return s .. "s" end
local function healthPct() local h, m = A.Num(A.Safe(_G.UnitHealth, "player")), A.Num(A.Safe(_G.UnitHealthMax, "player")); if h and m and m > 0 then return h / m end end
local function inPvpInstance() local _, t = A.Safe(_G.IsInInstance); return t == "pvp" or t == "arena" end
local function worldOnly() return not A.Yes(_G.IsInInstance) end

-- ---------- who is around ----------
local seenP, lastThreat, lastEngaged = {}, nil, nil
local function remember(unit)
  if type(unit) ~= "string" or not A.Yes(_G.UnitExists, unit) then return end
  if A.Yes(_G.UnitIsUnit, unit, "player") then return end
  local name = A.Safe(_G.UnitName, unit); if type(name) ~= "string" or A.IsSecret(name) or name == "" or name == "Unknown" then return end
  if A.Yes(_G.UnitIsPlayer, unit) then
    local _, cls = A.Safe(_G.UnitClass, unit); local g = A.Safe(_G.UnitGUID, unit)
    local e = { name = name, guid = (type(g) == "string" and not A.IsSecret(g)) and g or nil, class = type(cls) == "string" and cls or nil,
      level = A.Num(A.Safe(_G.UnitLevel, unit)), faction = A.Safe(_G.UnitFactionGroup, unit), t = now() }
    seenP[name] = e
    if A.Yes(_G.UnitIsEnemy, "player", unit) and (A.Yes(_G.UnitIsUnit, unit .. "target", "player") or A.Yes(_G.UnitAffectingCombat, unit)) then lastThreat = e end
  elseif A.Yes(_G.UnitCanAttack, "player", unit) then lastEngaged = { name = name, t = now() } end
end

-- ---------- a fight ----------
local fight
local function sample()
  if not fight then return end
  local p = healthPct(); if p and (not fight.minHp or p < fight.minHp) then fight.minHp = p end
  local t = A.Safe(_G.UnitName, "target"); if type(t) == "string" and not A.IsSecret(t) and A.Yes(_G.UnitCanAttack, "player", "target") then fight.enemies[t] = true end
end
local bossNow
local function startFight()
  fight = { boss = bossNow and now() - bossNow.t < 4 and bossNow.name or nil, t0 = now(), enemies = {}, minHp = healthPct(), zone = zone(), kills = 0 }
  if get("meter") ~= false and C.MeterSnap then fight.meter0 = C.MeterSnap() end
  remember("target"); sample()
  if ns.Modules.IsOn("stats") and ns.Stats then pcall(ns.Stats.FightStart) end
  ns.Sched.Every("combat_sample", 1, sample)
end
local function addDeath(f)
  local d = db()
  local threat = lastThreat and now() - lastThreat.t < 12 and lastThreat or nil
  local mob = lastEngaged and now() - lastEngaged.t < 60 and lastEngaged.name or nil
  local rec = { t = stamp(), zone = zone(), level = A.Num(A.Safe(_G.UnitLevel, "player")), killer = threat and threat.name or mob or "Unknown", player = threat ~= nil, sure = false, dur = f and f.dur }
  table.insert(d.deaths, 1, rec); while #d.deaths > 40 do table.remove(d.deaths) end
  if threat and worldOnly() then
    local k = threat.guid or ("n:" .. threat.name)
    local e = d.pvp[k]
    if not e then
      e = { kills = 0, deaths = 0 }; d.pvp[k] = e; d.pvpN = (d.pvpN or 0) + 1
      if d.pvpN > 400 then local oK, oT; for k2, v2 in pairs(d.pvp) do if k2 ~= k and (not oT or (v2.last or 0) < oT) then oK, oT = k2, v2.last or 0 end end if oK then d.pvp[oK] = nil; d.pvpN = d.pvpN - 1 end end
    end
    e.name, e.class, e.level, e.faction = threat.name, threat.class or e.class, threat.level or e.level, threat.faction or e.faction
    e.deaths = e.deaths + 1; e.last = stamp(); e.zone = rec.zone; e.myLevel = rec.level or e.myLevel
    C.Dirty()
  end
  return rec
end
function C.Card(f, died, rec)
  local rows = {}
  local n = 0; for _ in pairs(f.enemies) do n = n + 1 end
  rows[#rows + 1] = { type = "time", text = ("%s  |cff9a9a9a%s|r"):format(died and "|cffff6060You died|r" or "Fight over", dur(f.dur)) }
  if died and rec then rows[#rows + 1] = { type = "killer", text = ("Killed by %s%s"):format(rec.killer, rec.player and " |cff9a9a9a(best guess: an enemy player who was fighting you)|r" or (rec.killer == "Unknown" and "" or " |cff9a9a9a(best guess)|r")) } end
  if n > 0 then
    local names = {}; for nm in pairs(f.enemies) do names[#names + 1] = nm end; table.sort(names)
    rows[#rows + 1] = { type = "enemies", text = ("Fought: %s"):format(table.concat(names, ", ", 1, math.min(#names, 4)) .. (#names > 4 and (" +" .. (#names - 4)) or "")) }
  end
  local ml = C.MeterLines and C.MeterLines(f)
  if ml then rows[#rows + 1] = { type = "meter", text = ml[1] }; if ml[2] then rows[#rows + 1] = { type = "meter", text = "|cff9a9a9a" .. ml[2] .. "|r" } end end
  if f.minHp then rows[#rows + 1] = { type = "health", text = ("Lowest health: %d%%"):format(math.floor(f.minHp * 100 + .5)) } end
  local classTip   -- a death tip written for your class (ported from the 4.6 recap); loads the class data only when you die
  if died then
    local _, cl = A.Safe(_G.UnitClass, "player"); if not ns.ClassData then ns.Load("cdata") end
    local cd = ns.ClassData and ns.ClassData.classes and ns.ClassData.classes[A.Str(cl) or ""]
    classTip = cd and type(cd.deathTip) == "string" and cd.deathTip or nil
  end
  if died then rows[#rows + 1] = { type = "tip", text = classTip or (n >= 3 and "You fought several enemies at once. Pull one or two at a time.") or (f.dur < 8 and "That was quick. Use a defensive ability or heal before you get that low.") or "Use your best defensive ability earlier, or pull fewer enemies." }
  elseif f.minHp and f.minHp < .3 then rows[#rows + 1] = { type = "tip", text = "You were close to dying. Fight at higher health or use a defensive ability sooner." }
  elseif f.dur > 30 then rows[#rows + 1] = { type = "tip", text = "A long fight. Rest, eat or drink before the next one." } end
  ns.Dock.Show("combatrecap", { stack = true, title = died and "Died" or "Recap", icon = "Interface\\Icons\\Ability_SteelMelee", w = 330, nobadge = true, rows = rows,
    tip = "What just happened in the fight. Right-click to snooze.", buttons = { { "History", function() C.Open("fights") end } }, lineTypes = { { key = "time", label = "Time" }, { key = "killer", label = "Killed by" }, { key = "enemies", label = "Enemies" }, { key = "health", label = "Health" }, { key = "meter", label = "Damage meter totals" }, { key = "tip", label = "Tip" } } })
end
local function finishFight(f, died, rec)
  local d = db()
  local n = 0; for _ in pairs(f.enemies) do n = n + 1 end
  local keep = { t = stamp(), dur = math.floor(f.dur), n = n, minHp = f.minHp, zone = f.zone, died = died or nil, enemies = {}, done = f.done, taken = f.taken, heal = f.heal, kicks = f.kicks, name = f.boss or f.label }
  -- 5.0.833: your spells and the group's damage were read after every fight and then thrown away: now they stay with the fight (click it in the list)
  if f.spells and next(f.spells) then
    local l = {}; for nm, a in pairs(f.spells) do l[#l + 1] = { nm, math.floor(a) } end table.sort(l, function(x, y) return x[2] > y[2] end)
    for i = #l, 13, -1 do l[i] = nil end keep.spells = l
  end
  if f.group then keep.group = { total = f.group.total, list = {} }; for i, e in ipairs(f.group.list) do if i <= 6 or e.me then keep.group.list[#keep.group.list + 1] = { name = e.name, cls = e.cls, me = e.me, done = e.done, ps = e.ps } end end end
  C.lastGroup = f.group or C.lastGroup
  for nm in pairs(f.enemies) do if #keep.enemies < 4 then keep.enemies[#keep.enemies + 1] = nm end end
  if died or f.dur >= 3 then table.insert(d.fights, 1, keep); while #d.fights > 30 do table.remove(d.fights) end end
  if get("card") and (died or f.dur >= (tonumber(get("minSecs")) or 8)) then C.Card(f, died, rec) end
  if ns.Modules.IsOn("stats") and ns.Stats then pcall(ns.Stats.Record, f, died, rec and rec.killer) end   -- lifetime statistics
  C.Dirty()
end
local function endFight(died)
  ns.Sched.Stop("combat_sample")
  local f = fight; if not f then return end
  sample(); fight = nil
  f.dur = now() - f.t0
  local rec; if died then rec = addDeath(f) end
  -- the game's damage meter needs a moment to close the session, so the totals are read 1.5 s after the fight
  if get("meter") ~= false and C.MeterAvailable and C.MeterAvailable() then
    ns.Sched.After(1.5, function() pcall(C.Meter, f); finishFight(f, died, rec) end)
  else finishFight(f, died, rec) end
end

-- ---------- killed-you-before alert ----------
local nmCard, plateMarks, pool = {}, {}, {}
local function plateOf(unit) local p = _G.C_NamePlate and A.Safe(_G.C_NamePlate.GetNamePlateForUnit, unit); if type(p) == "table" or type(p) == "userdata" then return p end end
local SOUNDS = { raid = 8959, ready = 8960, alarm = 12867 }
local function bare(n) return type(n) == "string" and (n:match("^([^-]+)") or n) or nil end
local byGuid, byName, built = {}, {}, -100
local function build()
  built = now(); byGuid, byName = {}, {}
  for k, e in pairs(db().pvp) do
    if type(e) == "table" and (e.deaths or 0) > 0 then
      if type(k) == "string" and k:sub(1, 2) ~= "n:" then byGuid[k] = e end
      local nm = bare(e.name); if nm then byName[nm] = e end
    end
  end
end
function C.Dirty() built = -100 end
local function onList(unit)
  if now() - built > 30 then build() end
  local g = A.Safe(_G.UnitGUID, unit)
  if type(g) == "string" and not A.IsSecret(g) and byGuid[g] then return byGuid[g] end
  local nm = A.Safe(_G.UnitName, unit); if type(nm) == "string" and not A.IsSecret(nm) then return byName[bare(nm)] end
end
local function release(plate) local m = plateMarks[plate]; if m then m:Hide(); m:ClearAllPoints(); m:SetParent(UIParent); pool[#pool + 1] = m; plateMarks[plate] = nil end end
-- 5.0.282: their level (live from the nameplate when it shows, else the last one seen) against yours when they killed you
local function levelLine(e, unit)
  local live = unit and A.Num(A.Safe(_G.UnitLevel, unit))
  local theirs = (live and live > 0 and live) or e.level
  local mine = e.myLevel
  if not (theirs or mine) then return "" end
  local col = (theirs and mine and theirs > mine and "ff6060") or (theirs and mine and theirs < mine and "8fd18b") or "ffd24d"
  local t = theirs and ("Level |cff" .. col .. theirs .. "|r") or "Level ??"
  if mine then t = t .. "  |cffc8c8c8(you were " .. mine .. " when killed)|r" end
  return t
end
local function check(unit, wantMark)
  if not get("nemesis") or inPvpInstance() then return end
  if not A.Yes(_G.UnitIsPlayer, unit) or not A.Yes(_G.UnitCanAttack, "player", unit) then return end
  local e = onList(unit); if not e then return end
  local plate = wantMark and get("mark") and plateOf(unit)
  if plate and not plateMarks[plate] then
    local m = table.remove(pool)
    if not m then
      m = CreateFrame("Frame", nil, UIParent); m:SetSize(26, 26)
      m.t = m:CreateTexture(nil, "OVERLAY"); m.t:SetAllPoints(); m.t:SetTexture("Interface\\TargetingFrame\\UI-TargetingFrame-Skull")
      m.s = m:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall"); m.s:SetPoint("BOTTOM", m, "TOP", 0, 0); m.s:SetText("|cffff5050KILLED YOU|r")
    end
    m:SetParent(plate); m:ClearAllPoints(); m:SetPoint("BOTTOM", plate, "TOP", 0, 14); m:Show(); plateMarks[plate] = m
  end
  local nm = bare(e.name) or "?"
  local t = now()
  if get("ncard") and (not nmCard[nm] or t - nmCard[nm] > (tonumber(get("every")) or 90)) then
    nmCard[nm] = t
    local snd = SOUNDS[get("sound")]; if snd and _G.PlaySound then pcall(_G.PlaySound, snd) end
    ns.Dock.Show("nemesis", { title = "Nemesis", icon = "Interface\\Icons\\Ability_Creature_Cursed_02", w = 300, rows = {
      { type = "who", text = ("|cffff6060%s|r%s"):format(e.name or "?", e.class and ("  " .. (_G.LOCALIZED_CLASS_NAMES_MALE and _G.LOCALIZED_CLASS_NAMES_MALE[e.class] or e.class)) or "") },
      { type = "level", text = levelLine(e, unit) },
      { type = "count", text = ("Has killed you %d time%s%s"):format(e.deaths, e.deaths == 1 and "" or "s", (e.kills or 0) > 0 and (", you have killed them " .. e.kills) or "") },
      { type = "where", text = e.zone and ("Last: " .. e.zone) or "" } }, tip = "A player from your own history who has killed you before. Right-click to snooze.",
      lineTypes = { { key = "who", label = "Name" }, { key = "level", label = "Levels" }, { key = "count", label = "Count" }, { key = "where", label = "Place" } },
      buttons = { { "History", function() C.Open("pvp") end }, { "Clear", function() nmCard = {}; ns.Dock.Remove("nemesis") end } } })      -- 5.0.324: Clear closes it with no dock tile; the next alert opens it again
  end
end
function C.TestNemesis()
  local d = db(); d.pvp["n:Demo Nemesis"] = { demo = true, name = "Demo Nemesis", class = "ROGUE", level = 24, deaths = 3, kills = 1, last = stamp(), zone = zone() }
  C.Dirty(); nmCard["Demo Nemesis"] = nil
  ns.Dock.Show("nemesis", { force = true, title = "Nemesis", icon = "Interface\\Icons\\Ability_Creature_Cursed_02", w = 300, rows = { { type = "who", text = "|cffff6060Demo Nemesis|r  Rogue" }, { type = "level", text = "Level |cffff606024|r  |cffc8c8c8(you were 22 when killed)|r" }, { type = "count", text = "Has killed you 3 times, you have killed them 1" } } })
  d.pvp["n:Demo Nemesis"] = nil; C.Dirty()
end

-- ---------- events ----------
local KILLPAT
local function honorKill(msg)
  if type(msg) ~= "string" then return end
  KILLPAT = KILLPAT or ((_G.COMBATLOG_HONORGAIN or "%s dies, honorable kill Rank: %s (Estimated Honor Points: %d)"):gsub("([%^%$%(%)%.%[%]%*%+%-%?])", "%%%1"):gsub("%%%%s", "(.+)"):gsub("%%%%d", "%%d+"))
  local nm = msg:match("^" .. KILLPAT)
  if not nm then return end
  nm = bare(nm); local d = db()
  for _, e in pairs(d.pvp) do if bare(e.name) == nm then e.kills = (e.kills or 0) + 1; C.Dirty() return end end
end
local active = false
local EV = {
  PLAYER_REGEN_DISABLED = function() if not fight then startFight() end end,
  ENCOUNTER_START = function(_, _, nm) if type(nm) == "string" and not A.IsSecret(nm) and nm ~= "" then bossNow = { name = nm, t = now() }; if fight then fight.boss = nm end end end,
  BOSS_KILL = function(_, _, nm) if type(nm) == "string" and not A.IsSecret(nm) and nm ~= "" and fight then fight.boss = nm end end,
  PLAYER_REGEN_ENABLED = function() if fight and not A.Yes(_G.UnitIsDeadOrGhost, "player") then endFight(false) end end,
  PLAYER_DEAD = function()
    if C.lastDead and now() - C.lastDead < 5 then return end      -- the game can send this event twice for one death: it counts once
    C.lastDead = now()
    if not fight then fight = { t0 = now() - 1, enemies = {}, zone = zone(), kills = 0 } end endFight(true) end,
  PLAYER_TARGET_CHANGED = function() remember("target"); check("target", false) end,
  UPDATE_MOUSEOVER_UNIT = function() remember("mouseover"); check("mouseover", false) end,
  NAME_PLATE_UNIT_ADDED = function(_, unit) remember(unit); check(unit, true) end,
  NAME_PLATE_UNIT_REMOVED = function(_, unit) local p = plateOf(unit); if p then release(p) end end,
  CHAT_MSG_COMBAT_HONOR_GAIN = function(_, msg) honorKill(msg) end,
}
function C.Apply()
  local want = ns.Modules.IsOn("combat")
  if want and not active then active = true; for e, fn in pairs(EV) do ns.Ev.On(e, "combat", fn) end
  elseif not want and active then active = false; for e in pairs(EV) do ns.Ev.Off(e, "combat") end ns.Sched.Stop("combat_sample"); fight = nil; for p in pairs(plateMarks) do release(p) end end
end
function C.OnLogin()
  local d = db()   -- one time: deaths counted twice by the old build show as 1 again
  if not d.fix1 then d.fix1 = true; for _, e in pairs(d.pvp or {}) do if type(e) == "table" and (e.deaths or 0) > 1 then e.deaths = 1 end end end
  S.OnChange("combat", "combat", C.Apply); C.Apply() end

-- ---------- the window ----------
local win
local ROWS, RH = 14, 23
local TABS = { { "fights", "Fights" }, { "deaths", "Deaths" }, { "pvp", "Killed you" }, { "seen", "Seen" }, { "group", "Compare" }, { "spells", "Spells" } }
local view, off = "fights", 0
local one      -- the fight that is open (click a line of Fights)
local function ago(t) local s = stamp() - (t or 0); if s < 90 then return "just now" elseif s < 5400 then return math.floor(s / 60) .. " min ago" elseif s < 172800 then return math.floor(s / 3600) .. " h ago" end return math.floor(s / 86400) .. " d ago" end
-- Compare: you next to the others in your group, from the game's own damage meter
local span, versus, what = "all", nil, "done"
local WHAT = { { "done", "Damage", "damage" }, { "heal", "Healing", "healing" }, { "taken", "Taken", "taken" }, { "kicks", "Interrupts", "interrupts" } }
local function whatWord(i) for _, w in ipairs(WHAT) do if w[1] == what then return w[i] end end return "" end
local function classHex(c) local k = c and _G.RAID_CLASS_COLORS and _G.RAID_CLASS_COLORS[c]; if not k then return "ffffff" end return ("%02x%02x%02x"):format((k.r or 1) * 255, (k.g or 1) * 255, (k.b or 1) * 255) end
local function groupNow()
  local ST = _G.Enum and _G.Enum.DamageMeterSessionType
  if span == "last" and what == "done" and C.lastGroup then return C.lastGroup end
  if not (ST and C.GroupRead) then return nil end
  if span == "last" then return C.GroupRead(ST.Current, 10, what) or C.GroupRead(ST.Expired, 10, what) end
  return C.GroupRead(ST.Overall, 10, what)
end
local function groupLines(out)
  local n = C.Num or tostring
  out[1] = { "|cffffd100" .. (span == "last" and "Last fight" or "This session") .. "|r", "click to change", go = function() span = span == "last" and "all" or "last" end }
  out[2] = { "|cffffd100" .. whatWord(2) .. "|r", "click for the next one", go = function() for i, w in ipairs(WHAT) do if w[1] == what then what = WHAT[i % #WHAT + 1][1]; break end end end }
  if A.InCombat() and span ~= "last" then out[3] = { "In a fight", "The game shows these numbers when the fight ends." } return end
  local g = groupNow()
  if not g then out[3] = { "Nothing yet", (C.MeterAvailable and C.MeterAvailable()) and "Fight something with your group. The game's damage meter must be on." or "The game's damage meter is not there." } return end
  local mine; for _, e in ipairs(g.list) do if e.me then mine = e end end
  local pick; for _, e in ipairs(g.list) do if e.name == versus and not e.me then pick = e end end
  if not pick then for _, e in ipairs(g.list) do if not e.me and mine and e.cls == mine.cls then pick = e; break end end end
  if not pick then for _, e in ipairs(g.list) do if not e.me then pick = e; break end end end
  for _, e in ipairs(g.list) do
    out[#out + 1] = { ("|cff%s%s|r%s"):format(classHex(e.cls), e.name, e == pick and "  |cffffd100<|r" or ""), ("%s %s   %d%%%s"):format(n(e.done), whatWord(3), g.total > 0 and e.done / g.total * 100 + .5 or 0, e.ps and ("   %.0f a second"):format(e.ps) or ""), go = not e.me and function() versus = e.name end or nil, icon = W.ClassIcon(e.cls), edge = W.ClassRGB(e.cls), meter = g.total > 0 and g.list[1] and e.done / math.max(1, g.list[1].done) or nil }
  end
  if not (pick and mine) then return end
  local rows, say = C.Versus(g, pick.name); if not rows then return end
  out[#out + 1] = { " ", " " }
  out[#out + 1] = { ("|cffffd100You and |r|cff%s%s|r"):format(classHex(pick.cls), pick.name), "|cffffffff" .. say .. "|r" }
  if #pick.spells == 0 then out[#out + 1] = { "Spells", "The game gave no spell list for " .. pick.name .. "." } return end
  for _, r in ipairs(rows) do
    local d = r[2] - r[3]
    out[#out + 1] = { r[1], ("you %s   %s %s   %s%s|r"):format(n(r[2]), pick.name, n(r[3]), d >= 0 and "|cff55e070+" or "|cffff6060-", n(math.abs(d))) }
  end
end
function C.CompareText()
  local out = {}; groupLines(out); local t = { "Azeroth Mentor compare" }
  for _, e in ipairs(out) do t[#t + 1] = ((e[1] .. ": " .. e[2]):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
  return table.concat(t, "\n")
end
function C.Lines()
  local d, out = db(), {}
  local num = C.Num or tostring
  if view == "fights" and one then
    local f = one
    out[1] = { "|cffffd100< Fights|r", "back to the list", go = function() one = nil end }
    if f.group and #f.group.list > 0 then
      out[#out + 1] = { "Group", "", head = true }
      local top = 1; for _, e in ipairs(f.group.list) do top = math.max(top, e.done or 0) end
      for _, e in ipairs(f.group.list) do out[#out + 1] = { ("|cff%s%s|r%s"):format(classHex(e.cls), e.name or "?", e.me and "  |cff9aa0aeyou|r" or ""), ("%s   %d%%   %.0f a second"):format(num(e.done or 0), (f.group.total or 0) > 0 and (e.done or 0) / f.group.total * 100 + .5 or 0, e.ps or (e.done or 0) / math.max(1, f.dur or 1)), icon = W.ClassIcon(e.cls), edge = W.ClassRGB(e.cls), meter = (e.done or 0) / top } end
    end
    out[#out + 1] = { "Your spells", "", head = true, rgb = { 1, .78, .3 } }
    if f.spells and #f.spells > 0 then
      local all, top = math.max(1, f.done or 0), math.max(1, f.spells[1][2])
      local sum = 0; for _, x in ipairs(f.spells) do sum = sum + x[2] end all = math.max(all, sum)
      for _, x in ipairs(f.spells) do out[#out + 1] = { x[1], ("%s   %d%%   %.0f a second"):format(num(x[2]), x[2] / all * 100 + .5, x[2] / math.max(1, f.dur or 1)), icon = A.SpellIcon and A.SpellIcon(x[1]) or nil, edge = { 1, .78, .3 }, meter = x[2] / top } end
    else out[#out + 1] = { "Not kept", "Spells are kept for fights from version 5.0.833 on." } end
    if #(f.enemies or {}) > 0 then out[#out + 1] = { "Enemies", table.concat(f.enemies, ", ") } end
  elseif view == "spells" then      -- every spell in the kept fights, added up
    local by, l, all, top = {}, {}, 0, 1
    for _, f in ipairs(d.fights) do for _, x in ipairs(f.spells or {}) do local e = by[x[1]]; if not e then e = { x[1], 0, 0, 0 }; by[x[1]] = e; l[#l + 1] = e end e[2] = e[2] + x[2]; e[3] = e[3] + 1; e[4] = math.max(e[4], x[2]); all = all + x[2] end end
    table.sort(l, function(x, y) return x[2] > y[2] end); if l[1] then top = l[1][2] end
    for _, x in ipairs(l) do out[#out + 1] = { x[1], ("%s   %d%%   in %d fight%s   best %s"):format(num(x[2]), x[2] / math.max(1, all) * 100 + .5, x[3], x[3] == 1 and "" or "s", num(x[4])), icon = A.SpellIcon and A.SpellIcon(x[1]) or nil, edge = { 1, .78, .3 }, meter = x[2] / math.max(1, top) } end
  elseif view == "fights" then
    local top = 1; for _, f in ipairs(d.fights) do top = math.max(top, f.done or 0) end
    for _, f in ipairs(d.fights) do
      local t = { dur(f.dur) }; if (f.n or 0) > 0 then t[#t + 1] = f.n .. (f.n == 1 and " enemy" or " enemies") end
      if f.minHp then local p = math.floor(f.minHp * 100 + .5); t[#t + 1] = (p < 25 and "|cffff6060low " or p < 50 and "|cffffb84dlow " or "|cff8fd99clow ") .. p .. "%|r" end
      if f.done then t[#t + 1] = "|cffffd27a" .. num(f.done) .. "|r  |cff9aa0ae" .. math.floor(f.done / math.max(1, f.dur or 1) + .5) .. " a second|r" end; if f.taken then t[#t + 1] = "taken " .. num(f.taken) end; t[#t + 1] = "|cff8a8d98" .. ago(f.t) .. "|r"
      out[#out + 1] = { (f.died and "|cffff6060" or "|cffffffff") .. ((f.name or (#(f.enemies or {}) == 1 and f.enemies[1])) and ((f.name or f.enemies[1]) .. "|r  |cff8a8d98" .. (f.zone or ""):gsub("^.- %- ", "")) or (f.zone or "?")) .. "|r", table.concat(t, "   "), go = function() one = f end, icon = f.died and "Interface\\Icons\\INV_Misc_Bone_HumanSkull_01" or "Interface\\Icons\\Ability_DualWield", edge = f.died and { 1, .38, .36 } or { 1, .72, .3 }, meter = (f.done or 0) / top }
    end
  elseif view == "group" then groupLines(out)
  elseif view == "deaths" then
    for _, x in ipairs(d.deaths) do out[#out + 1] = { ("|cffff6060%s|r%s"):format(x.killer or "Unknown", x.player and " (player)" or ""), ("%s   level %s   |cff8a8d98%s|r"):format(x.zone or "?", tostring(x.level or "?"), ago(x.t)), icon = "Interface\\Icons\\" .. (x.player and "INV_BannerPVP_01" or "INV_Misc_Bone_HumanSkull_01"), edge = { 1, .38, .36 } } end
  elseif view == "seen" then
    local list = {}
    for nm, e in pairs((AzerothMentor5DB.m and AzerothMentor5DB.m.enemySeen) or {}) do if type(e) == "table" then list[#list + 1] = { nm = nm, e = e } end end
    table.sort(list, function(a, b) if (a.e.n or 0) ~= (b.e.n or 0) then return (a.e.n or 0) > (b.e.n or 0) end return (a.e.last or 0) > (b.e.last or 0) end)
    for _, x in ipairs(list) do
      local e = x.e
      local col = e.cls and _G.RAID_CLASS_COLORS and _G.RAID_CLASS_COLORS[e.cls]
      local hex = col and ("%02x%02x%02x"):format(math.floor((col.r or 1) * 255 + .5), math.floor((col.g or 1) * 255 + .5), math.floor((col.b or 1) * 255 + .5)) or "ffffff"
      local lvl = tonumber(e.level) and tonumber(e.level) > 0 and (" |cffc8c8c8" .. math.floor(tonumber(e.level)) .. "|r") or ""      -- their level, from the last time you saw them
      out[#out + 1] = { ("|cff%s%s|r%s %s"):format(hex, x.nm, lvl, e.cls and (_G.LOCALIZED_CLASS_NAMES_MALE and _G.LOCALIZED_CLASS_NAMES_MALE[e.cls] or e.cls) or ""), ("seen %d time%s  %s  %s"):format(e.n or 1, (e.n or 1) == 1 and "" or "s", ago(e.last), e.zone or "") .. ((ns.History and ns.History.KDText and select(2, pcall(ns.History.KDText, x.nm)) and ("  " .. (select(2, pcall(ns.History.KDText, x.nm)) or ""))) or ""), icon = W.ClassIcon(e.cls), edge = W.ClassRGB(e.cls) or { .6, .62, .7 }, meter = (e.n or 1) / math.max(1, list[1].e.n or 1) }
    end
  else
    local list = {}; for _, e in pairs(d.pvp) do if type(e) == "table" and not e.demo then list[#list + 1] = e end end
    table.sort(list, function(a, b) if (a.deaths or 0) ~= (b.deaths or 0) then return (a.deaths or 0) > (b.deaths or 0) end return (a.last or 0) > (b.last or 0) end)
    local me = A.Num(A.Safe(_G.UnitLevel, "player")) or 0
    for _, e in ipairs(list) do
      local parts = { ("killed you %d, you killed %d"):format(e.deaths or 0, e.kills or 0) }
      if get("k_level") then
        local lv = tonumber(e.level) or 0
        if lv > 0 then
          local mine = tonumber(e.myLevel) or me; local diff = lv - mine
          local c = diff >= 3 and "|cffff6060" or (diff <= -3 and "|cff55e070" or "|cffe0d070")
          parts[#parts + 1] = ("%sLv %d|r vs %d (%s%d)"):format(c, lv, mine, diff >= 0 and "+" or "", diff)
        else parts[#parts + 1] = "Lv ?" end
      end
      if get("k_faction") and e.faction then parts[#parts + 1] = tostring(e.faction) end
      if get("k_zone") and e.zone then parts[#parts + 1] = e.zone end
      if get("k_ago") then parts[#parts + 1] = ago(e.last) end
      out[#out + 1] = { ("|cffff6060%s|r %s"):format(e.name or "?", e.class and (_G.LOCALIZED_CLASS_NAMES_MALE and _G.LOCALIZED_CLASS_NAMES_MALE[e.class] or e.class) or ""), table.concat(parts, "   "), icon = W.ClassIcon(e.class), edge = W.ClassRGB(e.class) or { 1, .38, .36 } }
    end
  end
  return out
end
-- the banner over the list: what this tab holds, in numbers
function C.Top(f, lines)
  local d = db(); local s, t = {}, #lines
  local function chip(l, v, c, a, b) s[#s + 1] = { l, tostring(v), c, { a, b } } end
  local G, R, O = { .4, .9, .5 }, { 1, .42, .4 }, { 1, .78, .3 }
  local spec = { icon = "Interface\\Icons\\Ability_DualWield", tint = { 1, .55, .35 }, chips = s }
  if view == "fights" and one then
    local f1 = one; spec.icon = f1.died and "Interface\\Icons\\INV_Misc_Bone_HumanSkull_01" or spec.icon; spec.a = f1.name or (f1.enemies and f1.enemies[1]) or (f1.zone or "Fight"):gsub("^.- %- ", ""); spec.b = dur(f1.dur) .. "  " .. ago(f1.t)
    if f1.done then chip("Damage", (C.Num or tostring)(f1.done), O, "Damage", "Your damage in this fight."); chip("A second", ("%.0f"):format(f1.done / math.max(1, f1.dur or 1)), O, "Damage a second", "Your damage for each second of this fight.") end
    if f1.taken then chip("Taken", (C.Num or tostring)(f1.taken), R, "Taken", "Damage you took.") end
  elseif view == "spells" then
    spec.icon = "Interface\\Icons\\Spell_Fire_SelfDestruct"; spec.a = t .. (t == 1 and " spell" or " spells"); local k = 0; for _, x in ipairs(d.fights) do if x.spells then k = k + 1 end end; spec.b = k > 0 and ("From your last " .. k .. " fights") or "Kept from your next fight on"
  elseif view == "fights" then
    local died, dmg, sec = 0, 0, 0; for _, x in ipairs(d.fights) do if x.died then died = died + 1 end if x.done and (x.dur or 0) > 0 then dmg = dmg + x.done; sec = sec + x.dur end end
    spec.a = t .. (t == 1 and " fight" or " fights"); spec.b = t > 0 and "Newest first" or "None yet"
    if t > 0 then chip("Won", t - died, G, "Won", "Fights you walked away from."); chip("Died", died, R, "Died", "Fights that killed you."); if sec > 0 then chip("A second", ("%.0f"):format(dmg / sec), O, "Damage a second", "Your damage in these fights, for each second of fighting.") end end
  elseif view == "deaths" then spec.icon = "Interface\\Icons\\INV_Misc_Bone_HumanSkull_01"; spec.tint = R; spec.a = t .. (t == 1 and " death" or " deaths"); spec.b = "Who or what got you"
    local pl = 0; for _, x in ipairs(d.deaths) do if x.player then pl = pl + 1 end end; if t > 0 then chip("Players", pl, { .85, .5, .95 }, "Players", "Deaths by another player."); chip("Creatures", t - pl, O, "Creatures", "Deaths by a creature or a fall.") end
  elseif view == "seen" then spec.icon = "Interface\\Icons\\INV_Misc_Spyglass_02"; spec.tint = { .45, .7, 1 }; spec.a = t .. (t == 1 and " enemy" or " enemies"); spec.b = "Enemy players you have met"
  elseif view == "pvp" then spec.icon = "Interface\\Icons\\INV_BannerPVP_01"; spec.tint = { .85, .5, .95 }; spec.a = t .. (t == 1 and " player" or " players"); spec.b = "They killed you"
    local k, e2 = 0, 0; for _, e in pairs(d.pvp) do if type(e) == "table" and not e.demo then k = k + (e.kills or 0); e2 = e2 + (e.deaths or 0) end end; if t > 0 then chip("You got", k, G, "You got", "How often you killed these players."); chip("They got", e2, R, "They got", "How often they killed you.") end
  else spec.icon = "Interface\\Icons\\INV_Scroll_03"; spec.tint = { .5, .75, 1 }; spec.a = "Compare"; spec.b = "You next to your group" end
  W.Banner(f, spec)
end
function C.Paint()
  local f = win; if not (f and f:IsShown()) then return end
  local lines = C.Lines(); off = math.max(0, math.min(off, math.max(0, #lines - ROWS))); C.Top(f, lines)
  for _, b in ipairs(f.tabs) do b:SetSelected(b.key == view) end
  -- the window is as wide as its text: the first column as wide as its longest name, the second as its longest line (the window's Auto-fit option turns this off)
  if not f.measure then f.measure = f.body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); f.measure:SetWordWrap(false); f.measure:Hide() end
  if ns.Fonts and ns.Fonts.Skin then pcall(ns.Fonts.Skin, f.measure) end      -- measure in the Look font the rows are drawn in (the zone names were cut)
  local ma, mb = 0, 0
  for _, e in ipairs(lines) do
    f.measure:SetWidth(0); f.measure:SetText(e[1]); local wa = tonumber(f.measure:GetStringWidth()) or 0; if wa > ma then ma = wa end
    f.measure:SetText(e[2]); local wb = tonumber(f.measure:GetStringWidth()) or 0; if wb > mb then mb = wb end
  end
  local pad = 6; for _, e in ipairs(lines) do if e.icon then pad = 32 end end
  local colA = math.max(110, math.ceil(ma) + 10)
  f.fitWidth = math.max(590, math.min(900, colA + math.ceil(mb) + 52 + pad))
  for i = 1, ROWS do local r = f.rows[i]; r.a:SetWidth(colA); r.a:ClearAllPoints(); r.a:SetPoint("LEFT", pad, 0); r.b:ClearAllPoints(); r.b:SetPoint("LEFT", colA + 8 + pad, 0); r.b:SetPoint("RIGHT", -4, 0) end
  f:Apply()
  for i = 1, ROWS do local r, e = f.rows[i], lines[off + i]; r.go = e and e.go; r:EnableMouse(r.go ~= nil); if e then r:Show(); r.a:SetText(e[1]); r.b:SetText(e[2]); r.ic:SetShown(e.icon ~= nil); if e.icon then r.ic:SetTexture(e.icon) end; W.Dress(r, { i = off + i, edge = e.edge, meter = e.meter, head = e.head, rgb = e.rgb }) else r:Hide() end end
  f.copy:SetShown(view == "group"); f.empty:SetShown(#lines == 0); f.empty:SetText(view == "pvp" and "No player has killed you yet." or view == "seen" and "No enemy player seen yet. Switch on History in Enemy alerts." or "Nothing recorded yet.")
  f.count:SetText(("%d-%d of %d"):format(#lines > 0 and off + 1 or 0, math.min(#lines, off + ROWS), #lines))
end
function C.Dirty_() if win and win:IsShown() then C.Paint() end end
local oldDirty = C.Dirty; function C.Dirty() oldDirty(); C.Dirty_() end
function C.Open(tab)
  if tab then view = tab; off = 0; one = nil end
  if not win then
    local f = W.New({ key = "combat", title = "Combat", w = 620, h = 200 + ROWS * RH + 30 }); win = f; f.headTop = 26; f.rows, f.tabs = {}, {}
    f.fitW = function(self) return self.fitWidth end
    for i, t in ipairs(TABS) do
      local b = W.Button(f.body, t[2], function() view = t[1]; off = 0; one = nil; C.Paint() end, 90, 20); b.key = t[1]; b:SetPoint("TOPLEFT", (i - 1) * 94, 0); f.tabs[i] = b
    end
    for i = 1, ROWS do
      local r = CreateFrame("Frame", nil, f.body); r:SetHeight(RH); r:SetPoint("TOPLEFT", 0, -128 - (i - 1) * RH); r:SetPoint("RIGHT", f.body, "RIGHT", -2, 0)
      r.ic = r:CreateTexture(nil, "ARTWORK"); r.ic:SetSize(17, 17); r.ic:SetPoint("LEFT", 8, 0); r.ic:SetTexCoord(.08, .92, .08, .92)
      r.bg = W.fill(r, "BACKGROUND", { 1, 1, 1 }, 0); r.bg:SetAllPoints()
      r.a = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); r.a:SetPoint("LEFT", 6, 0); r.a:SetWidth(170); r.a:SetJustifyH("LEFT"); r.a:SetWordWrap(false)
      r.b = r:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); r.b:SetPoint("LEFT", 182, 0); r.b:SetPoint("RIGHT", -4, 0); r.b:SetJustifyH("LEFT"); r.b:SetWordWrap(false)
      r:SetScript("OnMouseUp", function(s) if s.go then s.go(); off = 0; C.Paint() end end)
      f.rows[i] = r
    end
    f.copy = W.Button(f.body, "Copy", function() if ns.Load("tools") and ns.TestWin then ns.TestWin.Copy(C.CompareText()) end end, 70, 20); f.copy:SetPoint("BOTTOMRIGHT", -4, 2)
    f.empty = f.body:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); f.empty:SetPoint("TOPLEFT", 8, -138)
    f.count = f.body:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); f.count:SetPoint("BOTTOMLEFT", 2, 6)
    f:EnableMouseWheel(true); f:SetScript("OnMouseWheel", function(_, d) off = math.max(0, off - d * 3); C.Paint() end)
  end
  win:Show(); C.Paint()
end
function C.TestRecap()
  local f = { t0 = 0, dur = 34, enemies = { ["Defias Bandit"] = true, ["Defias Thug"] = true }, minHp = .22 }
  C.Card(f, false)
end
function C.Preview()
  ns.Preview.Show("combat", "Combat preview", function(p)
    p:Box(0, 0, 300, 74, .09, .09, .12, .96); p:Text(8, 6, "You died  34s", 1, .4, .4, 280); p:Text(8, 26, "Killed by Demo Nemesis (best guess)", .9, .9, .9, 280); p:Text(8, 46, "Lowest health: 0%", .7, .7, .8, 280)
  end)
end
function C.Status()
  local d = db(); local np = 0; for _, e in pairs(d.pvp) do if type(e) == "table" and not e.demo then np = np + 1 end end
  local base = ("combat: %s, fights saved %d, deaths saved %d, players who killed you %d, %s%s"):format(active and "listening" or "off", #d.fights, #d.deaths, np, fight and "in a fight now" or "not in a fight", get("nemesis") and ", killed-you alert on" or ", killed-you alert off") .. " | " .. ((C.MeterAvailable and C.MeterAvailable()) and (get("meter") ~= false and "damage meter on" or "damage meter off") or "no damage meter in this game")
  if ns.Modules.IsOn("combattext") and ns.Load then pcall(ns.Modules.Load, "combattext") end
  return base .. ((ns.CombatText and ns.CombatText.Status) and ("\n" .. ns.CombatText.Status()) or "")
end
S.Define("combat", {
  { key = "meter", default = true, kind = "check", label = "Meter totals", tip = "Damage meter totals on the recap. Adds your damage, damage taken, healing and interrupts to the recap card, read from the game's own damage meter a moment after the fight. A number the game hides stays unknown, never 0.", tab = "Recap" },
  { key = "card", default = true, kind = "check", label = "Recap card", tip = "Recap card after a fight. A small card when a fight ends: how long, who you fought, how low your health went, and a tip. After a death it also says who killed you (a best guess: Forever does not tell addons who dealt the blow).", tab = "Recap" },
  { key = "minSecs", default = 8, kind = "slider", min = 3, max = 60, step = 1, label = "Minimum", tip = "Only for fights longer than (seconds). Shorter fights are saved in the list but do not pop a card. Deaths always do.", tab = "Recap" },
  { key = "nemesis", default = true, kind = "check", label = "Nemesis", tip = "Warn me about players who killed me. Looks only at players in your own World PvP history who have killed you, and only when a nameplate, target or mouseover shows one. Costs nothing while the list is empty.", tab = "Killed you" },
  { key = "mark", default = true, kind = "check", label = "Skull", tip = "Skull and KILLED YOU over their nameplate. Mentor's own small mark above the plate.", tab = "Killed you" },
  { key = "k_level", default = true, kind = "check", label = "Line: level", tip = "Shows their level against yours when they killed you: green if they were lower, red if 3 or more higher.", tab = "Killed you" },
  { key = "k_faction", default = true, kind = "check", label = "Line: faction", tip = "Shows their faction on each Killed you line.", tab = "Killed you" },
  { key = "k_zone", default = true, kind = "check", label = "Line: zone", tip = "Shows where they last killed you.", tab = "Killed you" },
  { key = "k_ago", default = true, kind = "check", label = "Line: when", tip = "Shows how long ago they last killed you.", tab = "Killed you" },
  { key = "ncard", default = true, kind = "check", label = "Nemesis card", tip = "Card when one shows up. A card with their name, class and how often they killed you.", tab = "Killed you" },
  { key = "sound", default = "none", kind = "choice", label = "Sound", test = function(v) local id = SOUNDS[v]; if id and _G.PlaySound then pcall(_G.PlaySound, id) end end, tip = "A sound with the card. Off by default. Click one to hear it.", choices = { { "none", "None" }, { "raid", "Raid warning" }, { "ready", "Ready check" }, { "alarm", "Alarm" } }, tab = "Killed you" },
  { key = "every", default = 90, kind = "choice", label = "Repeat", tip = "Warn again for the same player after (seconds). How long before the same player can set off another card.", choices = { { 30, "30" }, { 90, "90" }, { 300, "300" } }, tab = "Killed you" },
})
ns.Mark("Combat/Combat")
AzerothMentor5NS.disk = "5.0.841"      -- the version of these files (Core/Lazy.lua: Disk)

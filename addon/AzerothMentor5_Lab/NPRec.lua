-- NextPressRec: fight recorder for testing the embedded NextPress rotation helper (lives outside the generated NextPress block, like NextPressProf.lua).
-- Off by default and free while off (no events, no timer). Turn it on with /mn nptest or on the NextPress page > Bug report tab.
-- It writes into your saved data (ns.db.npRec), so nothing leaves the game and nothing needs the internet:
--   * a profile snapshot taken at the start of every fight: level, class, the spec NextPress detected, talent points per tree, how many rotation rows are usable
--   * what NextPress showed against what you cast (matched or not), idle time between casts, how often the icon changed, target switches, out-of-mana picks
--   * "learned" per-spell counters over all recordings: how often each spell was suggested and followed or skipped
-- Read it afterwards with /mn nptest show, or hand the saved file over for analysis.
local ns = AzerothMentor5NS.L4
local R = {}; ns.NPRec = R

local MAXFIGHTS, MAXEVENTS = 12, 500
local function NP() return AzerothMentor5NS.NP end
local function cfg() ns.db.npRec = ns.db.npRec or { on = false, fights = {}, learn = {} }; local c = ns.db.npRec; c.fights = c.fights or {}; c.learn = c.learn or {}; return c end
function R.On() return ns.db and cfg().on == true end

local function num(v) if v == nil then return nil end if _G.issecretvalue and _G.issecretvalue(v) then return nil end return tonumber(v) end
local function str(v) if v == nil then return nil end if _G.issecretvalue and _G.issecretvalue(v) then return nil end return tostring(v) end
local function now() return (GetTime and GetTime()) or 0 end
local function spellName(id)
  if not id then return nil end
  if C_Spell and C_Spell.GetSpellInfo then local ok, i = pcall(C_Spell.GetSpellInfo, id); if ok and type(i) == "table" then return str(i.name) end end
  if GetSpellInfo then local ok, n = pcall(GetSpellInfo, id); if ok then return str(n) end end
end
local function casterNow() local _, c; if _G.UnitClass then _, c = _G.UnitClass("player") end; return c == "MAGE" or c == "WARLOCK" or c == "PRIEST" end
local function castTime(id)
  if C_Spell and C_Spell.GetSpellInfo then local ok, i = pcall(C_Spell.GetSpellInfo, id); if ok and type(i) == "table" then return (num(i.castTime) or 0) / 1000 end end
  if GetSpellInfo then local ok, _, _, _, ct = pcall(GetSpellInfo, id); if ok then return (num(ct) or 0) / 1000 end end
  return 0
end
local function pct(cur, max) cur, max = num(cur), num(max); if cur and max and max > 0 then return math.floor(cur / max * 100 + .5) end end
-- the client may hide the raw numbers in a fight; its own percent functions (when it has them) still answer
local function pctFn(fn, ...) if type(fn) ~= "function" then return nil end local ok, v = pcall(fn, ...); v = ok and num(v) or nil; if v then if v <= 1 then v = v * 100 end return math.floor(v + .5) end end
local function exact(k) local X = ns.NP and ns.NP.Sense; local ok, v = pcall(function() return X and X.Pct and X.Pct(k) end); return ok and v and math.floor(v) or nil end      -- 5.0.737: what NextPress itself reads in 5% steps, so a recording shows it
local function mana() local ok, a, b = pcall(function() return UnitPower("player", 0), UnitPowerMax("player", 0) end); local v = ok and pct(a, b) or nil; return v or pctFn(_G.UnitPowerPercent, "player", 0) or exact("mana") end
local function hp(unit) local ok, a, b = pcall(function() return UnitHealth(unit), UnitHealthMax(unit) end); local v = ok and pct(a, b) or nil; return v or pctFn(_G.UnitHealthPercent, unit) or exact(unit == "player" and "me" or unit) end

-- ---------- talent points per tree on Forever ----------
-- Forever's talent window is the modern one (PlayerSpellsFrame), so the old GetTalentTabInfo reads nothing. The points are read from the talent
-- configuration instead: every node's current rank, matched to a tree by the talent's name (names come from Data/ForeverTalents.lua).
-- Returns { [treeName] = points }, or nil and a short reason.
-- the three talent trees of this class from Data/ForeverTalents.lua (they sit on ns.Data.classes[class].forever.talents)
function R.Trees()
  local P = ns.Player and ns.Player() or {}
  local d = P.class and ns.Data and ns.Data.classes and ns.Data.classes[P.class]
  local F = d and ns.Game and ns.Game.talentTree(d)
  return F and type(F.talents) == "table" and F.talents or nil
end
function R.ForeverPoints()
  if not (C_ClassTalents and C_Traits and C_ClassTalents.GetActiveConfigID) then return nil, "no C_Traits" end
  local okc, cid = pcall(C_ClassTalents.GetActiveConfigID); cid = okc and num(cid) or nil
  if not cid then return nil, "no active config" end
  local trees = R.Trees()
  if not trees then return nil, "no Forever tree data" end
  local treeOf = {}
  for _, tr in ipairs(trees) do for _, e in ipairs(tr.t or {}) do treeOf[e[2]] = tr.name end end
  local oki, info = pcall(C_Traits.GetConfigInfo, cid); if not (oki and type(info) == "table" and type(info.treeIDs) == "table") then return nil, "no config info" end
  local pts, nodes = {}, 0
  for _, tid in ipairs(info.treeIDs) do
    local okn, list = pcall(C_Traits.GetTreeNodes, tid)
    if okn and type(list) == "table" then
      for _, nid in ipairs(list) do
        nodes = nodes + 1
        local okx, ni = pcall(C_Traits.GetNodeInfo, cid, nid)
        local rank = okx and type(ni) == "table" and num(ni.currentRank) or 0
        if rank and rank > 0 and type(ni.entryIDs) == "table" then
          local eid = (ni.activeEntry and num(ni.activeEntry.entryID)) or num(ni.entryIDs[1])
          local oke, ei = pcall(C_Traits.GetEntryInfo, cid, eid)
          local did = oke and type(ei) == "table" and num(ei.definitionID)
          local okd, di = pcall(C_Traits.GetDefinitionInfo, did)
          local nm = okd and type(di) == "table" and spellName(num(di.spellID))
          local tree = nm and treeOf[nm]
          if tree then pts[tree] = (pts[tree] or 0) + rank end
        end
      end
    end
  end
  if nodes == 0 then return nil, "no nodes" end
  return pts
end
local function pointsText()
  local pts, why = R.ForeverPoints()
  if not pts then return nil, why end
  local t = {}
  for nm, v in pairs(pts) do t[#t + 1] = nm .. "=" .. v end
  table.sort(t); return #t > 0 and table.concat(t, ", ") or "none spent"
end

-- NextPress picks the spec from talent points on Classic only. On Forever it fell back to the first spec with no signature spell (Demonology) for
-- anyone below the signature talent. This asks the points above first, and leaves NextPress's own choice (or your /np spec choice) as the fallback.
local wrapped
local function wrapDetect()
  local n = NP(); if wrapped or not (n and n.Profiles and n.Profiles.DetectSpecKey and n.FLAVOR == "FOREVER") then return end
  wrapped = true
  local orig = n.Profiles.DetectSpecKey
  local lastAt, lastKey = -99, nil
  -- a form that has its own list wins over talent points: with 5+ points in Balance or Restoration a Druid in Bear or Cat Form was handed the caster list
  -- (the points were asked first and the form never got a say)
  local formOf
  local function formSpec()
    if formOf == nil then
      formOf = false
      for _, sp in ipairs(n.Profiles.Specs()) do if type(sp.form) == "table" then formOf = formOf or {}; for _, f in ipairs(sp.form) do formOf[f] = true end end end
    end
    if not formOf then return false end
    local f = n.API and n.API.FormName and n.API.FormName()
    return f and formOf[f] or false
  end
  n.Profiles.DetectSpecKey = function(...)
    if formSpec() then return orig(...) end
    local t = now()
    if t - lastAt > 5 then
      lastAt, lastKey = t, nil
      local ok, pts = pcall(R.ForeverPoints)
      if ok and type(pts) == "table" then
        local best, bp = nil, 0
        for nm, v in pairs(pts) do if v > bp then best, bp = nm, v end end
        if best and bp >= 5 then
          for _, sp in ipairs(n.Profiles.Specs()) do
            if type(sp.name) == "string" and sp.name:find(best, 1, true) then lastKey = sp.key; break end
          end
        end
      end
    end
    return lastKey or orig(...)
  end
  if n.Engine and n.Engine.Invalidate then n.Engine.Invalidate() end
end
R.WrapDetect = wrapDetect

-- ---------- profile snapshot: what Mentor and NextPress detected on their own ----------
function R.Profile()
  local n = NP()
  local p = { level = num(UnitLevel and UnitLevel("player")), game = ns.game }
  local _, cls = UnitClass("player"); p.class = str(cls)
  if n and n.Profiles then
    local ok, key = pcall(n.Profiles.ActiveSpecKey); if ok then p.spec = str(key) end
    local ok2, sp = pcall(n.Profiles.ActiveSpec); if ok2 and type(sp) == "table" then p.specName = str(sp.name) end
    -- how many of the rotation rows can run right now (spell known, level fine)
    local ok3, rules = pcall(n.Profiles.Rules, p.spec)
    if ok3 and type(rules) == "table" and n.API then
      local known, total, missing = 0, 0, {}
      for _, r in ipairs(rules) do
        if r.spell and r.spell ~= "@blizzard" then
          total = total + 1
          local okk, k = pcall(n.API.Known, r.spell)
          if okk and k then known = known + 1 else missing[#missing + 1] = r.spell end
        end
      end
      if known == 0 and total > 0 and n.API.ScanBook then   -- the spell list was not read yet (right after a reload): read it and count again
        pcall(n.API.ScanBook); known, missing = 0, {}
        for _, r in ipairs(rules) do if r.spell and r.spell ~= "@blizzard" then local okk, k = pcall(n.API.Known, r.spell); if okk and k then known = known + 1 else missing[#missing + 1] = r.spell end end end
      end
      p.rows, p.rowsKnown = total, known
      if #missing > 0 then p.rowsMissing = table.concat(missing, ", ") end
    end
  end
  -- talent points per tree
  local tabs = {}
  if GetNumTalentTabs and GetTalentTabInfo then
    local okn, nt = pcall(GetNumTalentTabs)
    for i = 1, (okn and num(nt) or 0) do
      local r = { pcall(GetTalentTabInfo, i) }
      if r[1] then
        local nm = type(r[2]) == "string" and r[2] or str(r[3])
        local pts = type(r[2]) == "string" and num(r[4]) or num(r[6])
        tabs[#tabs + 1] = tostring(nm) .. "=" .. tostring(pts)
      end
    end
  end
  if #tabs > 0 then p.talents = table.concat(tabs, ", ") end
  if not p.talents and ns.Game.has("foreverData") then local t, why = pointsText(); p.talents = t or ("unreadable: " .. tostring(why)) end
  if ns.Checks and ns.Checks.Unspent then p.unspent = num(ns.Checks.Unspent()) end
  local okI, inI, itype = pcall(IsInInstance); if okI then p.instance = (inI and str(itype)) or "none" end
  return p
end

-- ---------- one fight ----------
local recent = {}   -- spell name -> last time NextPress offered it (main icon or the defensive / heal icons)
local cur, lastCastAt, lastCastDur, shownSeen, pollAcc = nil, nil, 0, nil, 0
local frame

local function ev(kind, a, b)
  if not cur or #cur.ev >= MAXEVENTS then return end
  cur.ev[#cur.ev + 1] = ("%.1f %s %s%s"):format(now() - cur.t0, kind, a or "", b and (" " .. b) or "")
end

local function targetInfo()
  local ok, e = pcall(UnitExists, "target"); if not (ok and e) then return "none" end
  local nm = str(UnitName("target")) or "?"
  return nm .. " L" .. tostring(num(UnitLevel("target")) or "?")
end

local poll   -- AM-PERF: the per-frame timer only exists while a fight is being recorded
local function pollStep(_, dt) pollAcc = pollAcc + dt; if pollAcc >= 0.2 then pollAcc = 0; poll() end end
local pollWrapped
local function startFight()
  if cur then return end
  local c = cfg()
  cur = { t0 = now(), ev = {}, profile = R.Profile(), target = targetInfo(), casts = 0, matched = 0, idle = 0, flips = 0, oom = 0, switches = 0, nopick = 0, cc = {} }
  lastCastAt, lastCastDur, shownSeen, pollAcc = nil, 0, nil, 0; wipe(recent)
  if frame then pollWrapped = pollWrapped or (ns.Prof and ns.Prof("NPRec:OnUpdate", pollStep) or pollStep); frame:SetScript("OnUpdate", pollWrapped) end
  ev("start", cur.target)
  if R.hooks and R.hooks.start then pcall(R.hooks.start, cur) end
end

local function endFight()
  if not cur then return end
  local c = cfg()
  cur.dur = now() - cur.t0
  ev("end", ("%.0fs"):format(cur.dur))
  if R.hooks and R.hooks["end"] then pcall(R.hooks["end"], cur) end
  if cur.casts > 0 then
    table.insert(c.fights, 1, cur)
    while #c.fights > MAXFIGHTS do table.remove(c.fights) end
  end
  cur = nil
  if frame then frame:SetScript("OnUpdate", nil) end
end

-- why the rules above the shown pick were skipped (read from the engine's own explanation); written next to each "show" line
local DULL = { ["off"] = true, ["out of combat"] = true, ["not known"] = true, ["cooldowns off"] = true, ["AoE mode off"] = true }
local function whySkipped()
  local n = NP(); local E, Pr = n and n.Engine, n and n.Profiles
  if not (E and Pr and E.Decide and E.Context and Pr.Rules and Pr.ActiveSpecKey) then return nil end
  local ok, txt = pcall(function()
    local rules = Pr.RulesLive(Pr.ActiveSpecKey()); local why, parts = {}, {}
    E.Decide(8, E.Context(), why)
    for i, r in ipairs(rules) do
      local w = why[i]
      if w == "PASS" then break end
      if w and r.spell and not DULL[w] then parts[#parts + 1] = r.spell .. ": " .. tostring(w) end
      if #parts >= 14 then break end
    end
    return table.concat(parts, "; ")
  end)
  if ok and type(txt) == "string" then return txt:sub(1, 420) end
end

R.Why = whySkipped
local function offered(nm) if nm then recent[nm] = now() end end
poll = function()
  local n = NP(); local st = n and n.Engine and n.Engine.state
  if not (cur and st) then return end
  local s = st.shown
  offered(s)
  local H = n.Health
  if H and H.Pick and n.Engine.Context then
    local okc, ctx = pcall(n.Engine.Context)
    if okc then
      local okp, pk = pcall(H.Pick, "e", ctx); if okp and pk then offered(pk.spell) end
      okp, pk = pcall(H.Pick, "h", ctx); if okp and pk then offered(pk.spell) end
    end
  end
  if s ~= shownSeen then
    if shownSeen ~= nil then cur.flips = cur.flips + 1 end
    shownSeen = s
    ev("show", s or "(nothing)")
    do   -- is the filler greyed out for lack of mana right now? (the question behind "stuck on Shadow Bolt with no mana")
      if s then
        local okU, u, np = pcall(n.API.Usable, s)
        if okU then ev("mana", s .. " usable=" .. tostring(u) .. " noPower=" .. tostring(np) .. " shown=" .. tostring(s)) end
      end
    end
    if not s then cur.nopick = cur.nopick + 1 end
    local w = whySkipped(); if w and w ~= "" then ev("why", w) end
  end
end

local function onCast(spellID)
  if not cur then return end
  local nm = spellName(spellID); if not nm then return end
  local n = NP(); local st = n and n.Engine and n.Engine.state
  local shown = st and st.shown
  -- Auto Shot / Attack repeat on their own: they are not a rotation choice, so they are not compared with the icon or counted as idle gaps
  if nm == "Auto Shot" or nm == "Attack" or nm == "Shoot" then cur.cc = cur.cc or {}; cur.cc[nm] = (cur.cc[nm] or 0) + 1; ev("auto", nm); return end
  local t = now()
  local c = cfg()
  -- idle: the gap before this cast beyond the global cooldown / the previous cast time
  if lastCastAt then
    local gap = t - lastCastAt
    local need = math.max(1.5, lastCastDur) + (casterNow() and 1.2 or 0)      -- a caster pauses to let damage-over-time tick and mana come back
    if gap > need then cur.idle = cur.idle + math.min(gap - need, 10) end
  end
  lastCastAt, lastCastDur = t, castTime(spellID)
  cur.casts = cur.casts + 1
  cur.cc = cur.cc or {}; cur.cc[nm] = (cur.cc[nm] or 0) + 1
  cur.fc = cur.fc or {}; if cur.fc[nm] == nil then cur.fc[nm] = t - (cur.t0 or t) end   -- when each spell was first cast (the lab's order test reads this)
  local match = shown ~= nil and shown == nm
  local lastOffer = recent[nm]
  if not match and lastOffer and t - lastOffer <= 3 then match = true end   -- it was on screen (main, defensive or heal icon) within the last 3 seconds
  if match then cur.matched = cur.matched + 1 end
  local deb, buf = "", ""
  do local n2 = NP(); local E2 = n2 and n2.Engine; if E2 and E2.Snapshot then local ok, d, b = pcall(E2.Snapshot); if ok then deb, buf = d or "", b or "" end end end
  ev("cast", nm, ("sug=%s m=%s%% h=%s%% t=%s%% deb=[%s] buf=[%s]"):format(tostring(shown or "-"), tostring(mana() or "?"), tostring(hp("player") or "?"), tostring(hp("target") or "?"), deb, buf))
  -- learned counters over every recording
  local L = c.learn
  L[nm] = L[nm] or { cast = 0, followed = 0, skipped = 0 }
  L[nm].cast = L[nm].cast + 1
  if match then L[nm].followed = L[nm].followed + 1
  elseif shown then L[shown] = L[shown] or { cast = 0, followed = 0, skipped = 0 }; L[shown].skipped = L[shown].skipped + 1 end
end


-- 3.65.7: what happened to each cast. Failed and interrupted casts, and misses / resists / immunes read from your own combat messages,
-- get a line in the timeline; hits and crits are only counted per spell (cur.out[spell] = { hit, crit, miss, resist, immune, fail, int, dmg }).
local function outFor(spell) cur.out = cur.out or {}; local o = cur.out[spell]; if not o then o = {}; cur.out[spell] = o end; return o end
local function outcome(spell, what, amount)
  if not (cur and spell) then return end
  local o = outFor(spell); o[what] = (o[what] or 0) + 1
  if amount then o.dmg = (o.dmg or 0) + amount end
  if what ~= "hit" and what ~= "crit" and what ~= "press" then ev("out", spell, what) end
end
local function onMessage(msg)
  msg = str(msg); if not msg then return end
  local sp, amt = msg:match("^Your (.-) crits .- for (%d+)")
  if sp then outcome(sp, "crit", tonumber(amt)); return end
  sp, amt = msg:match("^Your (.-) hits .- for (%d+)")
  if sp then outcome(sp, "hit", tonumber(amt)); return end
  sp = msg:match("^Your (.-) was resisted") or msg:match("^Your (.-) is resisted"); if sp then outcome(sp, "resist"); return end
  sp = msg:match("^Your (.-) missed") or msg:match("^Your (.-) misses"); if sp then outcome(sp, "miss"); return end
  sp = msg:match("^Your (.-) failed%.? .-immune") or msg:match("^Your (.-) fails%..-immune") or (msg:find("immune", 1, true) and msg:match("^Your (.-) ")); if sp then outcome(sp, "immune"); return end
  sp = msg:match("^Your (.-) was dodged") or msg:match("^Your (.-) was parried"); if sp then outcome(sp, "miss"); return end
end
local function onFail(kind, spellID)
  if not cur then return end
  local nm = spellID and not (_G.issecretvalue and _G.issecretvalue(spellID)) and spellName(spellID) or nil
  if nm then outcome(nm, kind) else ev("out", "?", kind) end
end
local castStarted = {}
local function onEvent(_, e, a, b, spellID)
  if e == "PLAYER_TARGET_CHANGED" then if ns.DamageLab and ns.DamageLab.NoteMana then ns.DamageLab.NoteMana() end   -- mana just before a pull, for fights where the game hides it
  end
  if e == "PLAYER_REGEN_DISABLED" then startFight()
  elseif e == "PLAYER_REGEN_ENABLED" then endFight()
  elseif e == "UNIT_SPELLCAST_START" then if a == "player" and spellID then castStarted[spellID] = true end
  elseif e == "UNIT_SPELLCAST_CHANNEL_START" then   -- the game has no "is a channel" flag: the lab learns it here (the simulator needs it, see Facts / Sim)
    if a == "player" and spellID and ns.db then
      local nm = spellName(spellID)
      if nm then ns.db.chan = ns.db.chan or {}; if not ns.db.chan[nm] then ns.db.chan[nm] = true; if ns.LabFacts and ns.LabFacts.Clear then ns.LabFacts.Clear() end end end
    end
  elseif e == "UNIT_SPELLCAST_SUCCEEDED" then
    -- (unit, castGUID, spellID)
    if a == "player" then if spellID then castStarted[spellID] = nil end onCast(spellID) end
  elseif e == "UNIT_SPELLCAST_FAILED" then
    -- a press the game refused (not ready, still casting, global cooldown) also fires FAILED: only a cast that really started and then failed counts
    if a == "player" then if spellID and castStarted[spellID] then castStarted[spellID] = nil; onFail("fail", spellID) else onFail("press", spellID) end end
  elseif e == "UNIT_SPELLCAST_INTERRUPTED" then if a == "player" then if spellID then castStarted[spellID] = nil end onFail("interrupted", spellID) end
  elseif e == "CHAT_MSG_SPELL_SELF_DAMAGE" or e == "CHAT_MSG_SPELL_PERIODIC_SELF_DAMAGE" then onMessage(a)
  elseif e == "PLAYER_TARGET_CHANGED" then
    if cur then cur.switches = cur.switches + 1; ev("target", targetInfo()) end
  end
end

R.Feed = onEvent   -- the smoke test feeds it fake events
local function setEvents(on)
  if on then
    if not frame then
      frame = CreateFrame("Frame")
      frame:SetScript("OnEvent", ns.Prof and ns.Prof("NPRec:OnEvent", onEvent, true) or onEvent)
    end
    for _, e in ipairs({ "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_TARGET_CHANGED" }) do pcall(frame.RegisterEvent, frame, e) end
    pcall(frame.RegisterUnitEvent, frame, "UNIT_SPELLCAST_SUCCEEDED", "player")
    pcall(frame.RegisterUnitEvent, frame, "UNIT_SPELLCAST_FAILED", "player")
    pcall(frame.RegisterUnitEvent, frame, "UNIT_SPELLCAST_START", "player")
    pcall(frame.RegisterUnitEvent, frame, "UNIT_SPELLCAST_INTERRUPTED", "player")
    pcall(frame.RegisterUnitEvent, frame, "UNIT_SPELLCAST_CHANNEL_START", "player")
    for _, e in ipairs({ "CHAT_MSG_SPELL_SELF_DAMAGE", "CHAT_MSG_SPELL_PERIODIC_SELF_DAMAGE" }) do pcall(frame.RegisterEvent, frame, e) end
    frame:Show()
    local okc, c2 = pcall(UnitAffectingCombat, "player"); if okc and c2 then startFight() end
  elseif frame then
    frame:UnregisterAllEvents(); frame:Hide()
    if cur then endFight() end
  end
end

function R.Set(on)
  if not ns.db then return end
  cfg().on = on and true or false
  setEvents(cfg().on)
  if ns.Dock and ns.Dock.Layout then ns.Dock.Layout() end
end

-- ---------- reading it back ----------
function R.SummaryLines(f)
  local p = f.profile or {}
  local m = (f.casts or 0) > 0 and math.floor((f.matched or 0) / f.casts * 100 + .5) or 0
  local idleP = f.dur and f.dur > 0 and math.floor((f.idle or 0) / f.dur * 100 + .5) or 0
  local out = {
    ("%s  %.0fs  %d casts, %d%% were what NextPress showed"):format(f.target or "?", f.dur or 0, f.casts or 0, m),
    ("  idle %.1fs (%d%% of the fight)  icon changes %d  target switches %d  nothing shown %d"):format(f.idle or 0, idleP, f.flips or 0, f.switches or 0, f.nopick or 0),
    ("  level %s %s  spec %s  talents %s  rows usable %s/%s%s"):format(tostring(p.level), tostring(p.class), tostring(p.spec), tostring(p.talents or "?"), tostring(p.rowsKnown or "?"), tostring(p.rows or "?"),
      p.rowsMissing and ("  (not known: " .. p.rowsMissing .. ")") or ""),
  }
  if type(f.out) == "table" then   -- what happened to each spell: hits, crits, misses, resists, failed or interrupted casts
    local names = {}; for nm in pairs(f.out) do names[#names + 1] = nm end; table.sort(names)
    local parts = {}
    for _, nm in ipairs(names) do
      local o, b = f.out[nm], {}
      for _, k in ipairs({ "hit", "crit", "miss", "resist", "immune", "fail", "interrupted" }) do if o[k] then b[#b + 1] = k .. " " .. o[k] end end
      if o.dmg then b[#b + 1] = "dmg " .. o.dmg end
      parts[#parts + 1] = nm .. " (" .. table.concat(b, ", ") .. ")"
    end
    if #parts > 0 then out[#out + 1] = "  outcomes: " .. table.concat(parts, "; ") end
  end
  if R.DamageLine then local dl = R.DamageLine(f); if dl then out[#out + 1] = dl end end
  return out
end
function R.Show()
  local c = cfg()
  if #c.fights == 0 then ns.Say("No fights recorded yet. Recording is " .. (c.on and "ON: fight something." or "OFF: press Record fights in the Rotation Lab window.")); return end
  ns.Say(("NextPress recordings (%d, newest first). Recording is %s."):format(#c.fights, c.on and "ON" or "OFF"))
  for i = 1, math.min(5, #c.fights) do for _, l in ipairs(R.SummaryLines(c.fights[i])) do ns.Say(i .. ". " .. l) end end
  local skip = {}
  for nm, l in pairs(c.learn) do if (l.skipped or 0) >= 3 then skip[#skip + 1] = ("%s skipped %d of %d times shown"):format(nm, l.skipped, l.skipped + l.followed) end end
  if #skip > 0 then table.sort(skip); ns.Say("Often skipped: " .. table.concat(skip, "; ")) end
end

-- everything the recorder knows, as one block of text for the copy window (and a live look at the rules right now, with every reason)
function R.NowLines()
  local L = {}
  local n = NP(); local E, A, Pr = n and n.Engine, n and n.API, n and n.Profiles
  if not (E and A and Pr and Pr.Rules and Pr.ActiveSpecKey) then L[#L + 1] = "NextPress is not loaded."; return L end
  local okc, ctx = pcall(E.Context)
  L[#L + 1] = ("now: combat=%s enemy target=%s pet out=%s"):format(tostring(okc and ctx.combat), tostring(okc and ctx.enemy), tostring(A.HasPet and A.HasPet()))
  local okr, rules = pcall(Pr.Rules, Pr.ActiveSpecKey())
  if okr and type(rules) == "table" and okc then
    local why = {}; pcall(E.Decide, 8, ctx, why)
    for i, r in ipairs(rules) do
      if r.spell then
        local kn = A.Known and A.Known(r.spell); local u, np2; if A.Usable then u, np2 = A.Usable(r.spell) end
        L[#L + 1] = ("  rule %d %-22s known=%s usable=%s%s  -> %s"):format(i, r.spell, tostring(kn), tostring(u), np2 and " (no power)" or "", tostring(why[i] or "-"))
      end
    end
  end
  if okr and type(rules) == "table" and A.KnownNames then
    local used = {}; for _, r in ipairs(rules) do if r.spell then used[r.spell] = true end end
    used["Auto Shot"] = true; used["Attack"] = true   -- repeat on their own
    local okd, cd = pcall(Pr.ClassData); if okd and type(cd) == "table" and type(cd.defensives) == "table" then for _, r in ipairs(cd.defensives) do if r.spell then used[r.spell] = true end end end
    local un = {}; for _, nm in ipairs(A.KnownNames()) do if not used[nm] then un[#un + 1] = nm end end
    L[#L + 1] = "spells you know that no rule uses (look for a damage or buff spell that should be in the rotation): " .. (#un > 0 and table.concat(un, ", ") or "none")
  end
  return L
end
-- ---------- self-check: problems found without anyone reading the raw fights ----------
local function parseEv(line)
  local t, kind, rest = line:match("^([%d%.]+) (%S+) ?(.*)$")
  return tonumber(t), kind, rest or ""
end
local function top(map, n)
  local arr = {}; for k, v in pairs(map) do arr[#arr + 1] = { k, v } end
  table.sort(arr, function(x, y) if x[2] ~= y[2] then return x[2] > y[2] end return x[1] < y[1] end)
  local out = {}; for i = 1, math.min(n or 4, #arr) do out[#out + 1] = arr[i] end
  return out
end
function R.Findings()
  local c = cfg(); local fights = c.fights or {}
  if #fights == 0 then return { "nothing recorded yet, so nothing to check" } end
  -- only this class's recordings: another class's fights say nothing about the rules you have now
  local myCls = select(2, ns.Pcall(_G.UnitClass, "player"))
  do local mine = {}; for _, f in ipairs(fights) do local pc = f.profile and f.profile.class; if pc == nil or myCls == nil or pc == myCls then mine[#mine + 1] = f end end; fights = mine end
  if #fights == 0 then return { "no recording of this class yet, so nothing to check" } end
  local failBy, resBy = {}, {}
  local NOTRULE = { ["Health Funnel"] = true, ["Shoot"] = true, ["Shoot interrupted"] = true }   -- 5.0.234: channelled pet heal and the wand stopping are not a disagreement with the icon
  local stuck, stuckSec, offCast, grey, nothing, flipFights, lowFights, shows, trialFights = {}, {}, {}, 0, 0, 0, 0, {}, 0
  local pong = {}   -- "A <> B" -> how often the icon went A, B and back to A inside 4 seconds
  for _, f in ipairs(fights) do
    local hasTarget, open, openT, castSince, openTarget = false, nil, 0, false, false
    local s1, s1T, s2, castReal = nil, 0, nil, false   -- what is shown now and since when, what was shown before it, and whether you cast a spell (not a wand shot) since
    -- a fight where the rotation lab held a spell back (order test) shows a spell on purpose: what you cast then is not a rule problem
    local trial = false
    for _, line in ipairs(f.ev or {}) do if line:find("held back for the order test", 1, true) then trial = true; break end end
    if trial then trialFights = trialFights + 1 end
    local function close(t)
      if open and open ~= "(nothing)" and openTarget and not castSince and (t - openT) >= 8 then
        stuck[open] = (stuck[open] or 0) + 1; stuckSec[open] = (stuckSec[open] or 0) + (t - openT)
      end
    end
    for _, line in ipairs(f.ev or {}) do
      local t, kind, rest = parseEv(line)
      if t then
        if kind == "start" or kind == "target" then
          if kind == "target" then close(t); open = nil; s1, s2, castReal = nil, nil, false end   -- 5.0.348: a new target changes which debuffs are up: not a rule flip-flop
          hasTarget = kind == "target" and rest ~= "none"   -- the start line names the monster that began the fight, not a target you hold
        elseif kind == "show" then
          if s2 and rest == s2 and s1 and s1 ~= rest and (t - s1T) <= 4 and not castReal then   -- back to what it showed before, within 4 s and with no cast in between
            local k = (s1 < rest) and (s1 .. " <> " .. rest) or (rest .. " <> " .. s1); pong[k] = (pong[k] or 0) + 1
          end
          s2, s1, s1T, castReal = s1, rest, t, false
          close(t); open, openT, castSince, openTarget = rest, t, false, hasTarget
          shows[rest] = (shows[rest] or 0) + 1
          if rest == "(nothing)" and hasTarget then nothing = nothing + 1 end
        elseif kind == "auto" then castSince = true   -- a wand or auto shot going off is you following the icon (Shoot counted as "stuck, no cast" while you were wanding)
        elseif kind == "cast" then
          castSince = true; castReal = true
          local nm, sug = rest:match("^(.-) sug=(.-) m=")
          if not trial and nm and sug and nm ~= sug and sug ~= "nil" and sug ~= "" and nm ~= "Shoot" and sug ~= "Shoot" and not NOTRULE[nm] and not NOTRULE[sug] then local k = nm .. "  (icon said " .. sug .. ")"; offCast[k] = (offCast[k] or 0) + 1 end
        elseif kind == "mana" then
          local u, np, sh = rest:match("usable=(%S+) noPower=(%S+) shown=(.*)$")
          if u == "false" and np == "true" and sh and sh ~= "nil" and rest:find("^%S+ %S+") then
            local filler = rest:match("^(.-) usable=")
            if filler and sh == filler then grey = grey + 1 end
          end
        elseif kind == "end" then close(t) end
      end
    end
    for nm, o in pairs(f.out or {}) do
      if (o.interrupted or 0) + (o.fail or 0) > 0 and not NOTRULE[nm] and not tostring(nm):find("^Shoot") then failBy[nm] = (failBy[nm] or 0) + (o.interrupted or 0) + (o.fail or 0) end
      if (o.resist or 0) + (o.miss or 0) + (o.immune or 0) > 0 then resBy[nm] = (resBy[nm] or 0) + (o.resist or 0) + (o.miss or 0) + (o.immune or 0) end
    end
    if f.dur and f.dur > 0 and (f.flips or 0) / f.dur > 0.5 then flipFights = flipFights + 1 end
    if not trial and (f.casts or 0) >= 3 and (f.matched or 0) / f.casts < 0.85 then lowFights = lowFights + 1 end
  end
  local L = {}
  if trialFights > 0 then L[#L + 1] = ("LAB TRIALS: %d of %d fights were rotation-lab order tests (a spell was held back on purpose), so what you cast in them is not judged against the icon"):format(trialFights, #fights) end
  for _, e in ipairs(top(stuck, 4)) do L[#L + 1] = ("STUCK: %s was shown for 8s or more with no cast, %d time(s), %.0fs in all (you were idle, or the icon is wrong)"):format(e[1], e[2], stuckSec[e[1]] or 0) end
  if grey > 0 then L[#L + 1] = ("NO MANA: the greyed-out filler spell was the shown pick %d time(s); the wand (or a mana spell like Life Tap) should have taken over"):format(grey) end
  if nothing > 0 then L[#L + 1] = ("NOTHING SHOWN: the icon went blank %d time(s) while you had a target"):format(nothing) end
  if flipFights > 0 then L[#L + 1] = ("FLICKER: the icon changed more often than once every 2 seconds, on average, in %d of %d fights"):format(flipFights, #fights) end
  for _, e in ipairs(top(pong, 3)) do if e[2] >= 4 then L[#L + 1] = ("PING-PONG: the icon went back and forth between %s %d time(s) with no cast in between (one of the two rules keeps passing and failing; a wand shot used to do this to every spell)"):format(e[1], e[2]) end end
  for _, e in ipairs(top(failBy, 3)) do if e[2] >= (casterNow() and 8 or 3) and e[1] ~= "Shoot" then L[#L + 1] = ("FAILED CASTS: %s failed or was interrupted %d time(s) (moving, being hit, or pressed too early?)"):format(e[1], e[2]) end end
  for _, e in ipairs(top(resBy, 3)) do if e[2] >= 3 then L[#L + 1] = ("MISSES: %s missed, was resisted or hit an immune target %d time(s)"):format(e[1], e[2]) end end
  if lowFights > 0 then L[#L + 1] = ("LOW MATCH: you cast something else in %d of %d fights (under 85%% followed)"):format(lowFights, #fights) end
  for _, e in ipairs(top(offCast, 5)) do if e[2] >= 2 then L[#L + 1] = ("YOU DIFFER: you cast %s %d time(s); if that is your choice, the rule order may need to change"):format(e[1], e[2]) end end
  -- rules you can use that were never shown in any recording (for example one that can never pass because its reading is hidden)
  local n = NP()
  if #fights >= 3 and n and n.Profiles and n.API then
    local okr, rules = pcall(n.Profiles.Rules, n.Profiles.ActiveSpecKey())
    if okr and type(rules) == "table" then
      local never, seen = {}, {}
      for _, r in ipairs(rules) do
        local sp = r.spell
        if sp and sp ~= "@blizzard" and not seen[sp] and not r.pet and not r.self and not r.buff and (shows[sp] or 0) == 0 then
          seen[sp] = true
          local okk, k = pcall(n.API.Known, sp)
          if okk and k then never[#never + 1] = sp end
        end
      end
      if #never > 0 then L[#L + 1] = ("NEVER SHOWN in %d fights: %s (a rule that never passes, or one that did not come up; check its conditions)"):format(#fights, table.concat(never, ", ")) end
    end
  end
  if #L == 0 then L[1] = ("no problems found in %d fight(s)"):format(#fights) end
  return L
end

function R.AllText()
  local c = cfg(); local L = { ("NextPress recordings (%d, newest first). Recording is %s. Mentor %s."):format(#c.fights, c.on and "ON" or "OFF", tostring(ns.version)) }
  L[#L + 1] = "--- problems found (self-check) ---"
  for _, l in ipairs(R.Findings()) do L[#L + 1] = "  " .. l end
  L[#L + 1] = ""
  for i, f in ipairs(c.fights) do
    for _, l in ipairs(R.SummaryLines(f)) do L[#L + 1] = i .. ". " .. l end
    if f.ev then for _, e in ipairs(f.ev) do L[#L + 1] = "     " .. tostring(e) end end
    L[#L + 1] = ""
  end
  if R.DamageSection then for _, l in ipairs(R.DamageSection()) do L[#L + 1] = l end; L[#L + 1] = "" end
  local skip = {}
  for nm, l in pairs(c.learn or {}) do if (l.skipped or 0) >= 3 then skip[#skip + 1] = ("%s skipped %d of %d times shown"):format(nm, l.skipped, l.skipped + l.followed) end end
  table.sort(skip); if #skip > 0 then L[#L + 1] = "Often skipped: " .. table.concat(skip, "; ") end
  L[#L + 1] = ""; L[#L + 1] = "--- rules right now ---"
  for _, l in ipairs(R.NowLines()) do L[#L + 1] = l end
  return table.concat(L, "\n")
end
function R.ShowWindow()
  if ns.Debug and ns.Debug.ShowText then
    ns.Debug.ShowText("NextPress recordings", "Click in the box, press Ctrl+A then Ctrl+C, and paste it where you want it.", R.AllText())
  else ns.Capture("NextPress recordings", R.Show) end
end
function R.Clear() local c = cfg(); c.fights = {}; c.learn = {} end
-- ---------- memory probe: bytes of garbage per call, measured in the real game ----------
-- /mn nptest mem runs each NextPress read and each rule check many times and prints how much garbage one call makes. Do it in combat on a
-- target dummy (or just standing next to a mob) for the real numbers. Results are also saved in ns.db.npRec.memProbe.
local function perCall(fn)
  if not collectgarbage then return nil end
  local worst = 0
  for trial = 1, 4 do
    local c0 = collectgarbage("count")
    for i = 1, 40 do fn() end
    local d = (collectgarbage("count") - c0) * 1024 / 40
    if d > worst then worst = d end
  end
  return worst
end
function R.MemProbe(force)
  local n = NP(); local E, A, Pr, H = n and n.Engine, n and n.API, n and n.Profiles, n and n.Health
  if not (E and A and Pr) then ns.Say("NextPress is not loaded."); return end
  -- the garbage only shows up with a fight going and an enemy targeted (out of combat most rules stop at the first check), so wait for one
  if not force and not (UnitAffectingCombat and UnitAffectingCombat("player")) then
    R.ArmProbe(); return
  end
  local out = {}
  local function add(label, fn) local ok, b = pcall(perCall, fn); out[#out + 1] = { label, ok and b or -1 } end
  local ctx = E.Context()
  add("Engine.Context", function() E.Context() end)
  add("Engine.Decide(3)", function() E.Decide(3, ctx) end)
  add("Health.Pick e", function() if H then H.Pick("e", ctx) end end)
  add("Health.Pick h", function() if H then H.Pick("h", ctx) end end)
  add("API.InCombat", function() A.InCombat() end)
  add("API.EnemyTarget", function() A.EnemyTarget() end)
  add("API.Power MANA", function() A.Power("MANA") end)
  add("API.HealthPct player", function() A.HealthPct("player") end)
  add("API.HealthPct target", function() A.HealthPct("target") end)
  local rules = Pr.RulesLive(Pr.ActiveSpecKey())
  for i, r in ipairs(rules) do
    if r.spell then
      add(("rule %d %s: Check"):format(i, r.spell), function() E.Check(r, ctx) end)
      add(("rule %d %s: Known/Ready/Usable/InRange"):format(i, r.spell), function() A.Known(r.spell); A.Ready(r.spell); A.Usable(r.spell); A.InRange(r.spell) end)
    end
  end
  table.sort(out, function(a, b) return a[2] > b[2] end)
  local c = cfg(); c.memProbe = {}
  ns.Say("NextPress garbage per call (bytes), biggest first:")
  for i = 1, math.min(#out, 14) do
    local line = ("%6.0f  %s"):format(out[i][2], out[i][1]); c.memProbe[#c.memProbe + 1] = line; ns.Say(line)
  end
  for i = 15, #out do c.memProbe[#c.memProbe + 1] = ("%6.0f  %s"):format(out[i][2], out[i][1]) end
end

local armF
function R.ArmProbe()
  if not armF then
    armF = CreateFrame("Frame"); armF:SetScript("OnEvent", function(f)
      f:UnregisterAllEvents()
      if C_Timer then C_Timer.After(4, function() ns.Capture("NextPress memory probe", R.MemProbe, true) end) else ns.Capture("NextPress memory probe", R.MemProbe, true) end
    end)
  end
  armF:RegisterEvent("PLAYER_REGEN_DISABLED")
  ns.Say("Memory probe ready: it runs 4 seconds into your next fight (keep your target and keep casting). The numbers appear in chat.")
end

function R.Command(arg)
  arg = (arg or ""):lower()
  if arg == "show" or arg == "window" then R.ShowWindow()
  elseif arg == "chat" then ns.Capture("NextPress recordings", R.Show)
  elseif arg == "check" then ns.Capture("NextPress self-check", function() for _, l in ipairs(R.Findings()) do ns.Say(l) end end)
  elseif arg == "now" then ns.Capture("NextPress rules right now", function() for _, l in ipairs(R.NowLines()) do ns.Say(l) end end)
  elseif arg == "dps" or arg == "damage" then if R.DamageSection then ns.Capture("Damage by spell", function() for _, l in ipairs(R.DamageSection()) do ns.Say(l) end end) end
  elseif arg == "lab" or arg:match("^lab ") then if R.LabCommand then R.LabCommand(arg:match("^lab%s*(.*)$")) end
  elseif arg == "clear" then R.Clear(); ns.Say("NextPress recordings cleared.")
  elseif arg == "mem" then ns.Capture("NextPress memory probe", R.MemProbe)
  elseif arg == "profile" then
    local p = R.Profile(); local t = {}
    for k, v in pairs(p) do t[#t + 1] = k .. "=" .. tostring(v) end; table.sort(t); ns.Capture("NextPress detected", function() ns.Say("Detected: " .. table.concat(t, "  ")) end)
  elseif arg == "on" or arg == "off" then R.Set(arg == "on"); ns.Say("NextPress recording " .. arg:upper() .. ".")
  else R.Set(not R.On()); ns.Say("NextPress recording " .. (R.On() and "ON. Fight with your usual rotation, then open the Rotation Lab window." or "OFF.")) end
end

function R.OnLogin() pcall(wrapDetect); if ns.db and R.On() then setEvents(true) end end
AzerothMentor5NS.Mark("Lab/NextPressRec")

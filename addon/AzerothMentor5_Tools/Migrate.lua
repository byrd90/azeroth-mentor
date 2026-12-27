-- Migrate: reads the 4.6 saved variables (MentorNextDB) ONCE after the first login of 5.0 and copies the settings that have a 5.0 home. The old table is never changed.
-- Keys without a home yet are listed in the Migration report (Debug > Logs and state) and move over when their module is ported. Add a line to MAP for each one.
local ns = AzerothMentor5NS
local M = {}
ns.Migrate = M

-- { old path in MentorNextDB, module, new key }  (paths use dots)
local MAP = {
  { "items.tooltip", "items", "tooltip" }, { "items.sellIcon", "items", "sellIcon" }, { "items.ahLimit", "items", "ahLimit" },
  { "gear.tip", "gear", "tip" }, { "gear.arrows", "gear", "arrows" },
  { "snoozeMins", "dock", "snoozeMins" },
}
local DROP = { page = true, sub = true, win = true, debugOn = true }     -- 4.6 navigation and window state: 5.0 windows keep their own
-- where each parked key goes when its module is ported
local HINT = { check = "checks", hud = "checks", alerts = "alerts", keys = "keys", keymod = "keys", keysel = "keys", lessons = "learn", done = "learn", goal = "talents",
  talentOverlay = "talents", talentDim = "talents", compact = "dock cards", iconTint = "dock cards", dockBadge = "dock cards", dockLabel = "dock cards", dockInfo = "dock cards",
  dockIcon = "dock cards", dockGap = "dock cards", dockAlpha = "dock cards", cardAlpha = "dock cards", cardText = "dock cards", cards = "dock cards", dock = "dock cards",
  craftIcon = "professions", craftDock = "professions", supply = "professions", prof = "professions", mailIcon = "mail", mailDock = "mail", petDock = "party", petCare = "party",
  petTip = "party", improveCard = "combat", lootCard = "loot", recapDeath = "combat", deathTip = "combat", recap = "combat", trainerOrder = "trainer", scale = "look",
  reading = "look", launcher = "shell", minimap = "shell", items = "items (extra 4.6 options)", gear = "gear (extra 4.6 options)" }
-- a copy with a size cap so a huge old table cannot bloat the new saved variables
local function capCopy(v, budget)
  budget = budget or { n = 400 }
  local t = type(v)
  if t == "boolean" or t == "number" or t == "string" then return v end
  if t ~= "table" then return nil end
  local c = {}
  for k, x in pairs(v) do
    budget.n = budget.n - 1; if budget.n <= 0 then break end
    if type(k) == "string" or type(k) == "number" then local y = capCopy(x, budget); if y ~= nil then c[k] = y end end
  end
  return c
end

local function get(t, path) for k in path:gmatch("[^%.]+") do if type(t) ~= "table" then return nil end t = t[k] end return t end
-- an old value goes into a 5.0 setting only when it is the right kind of value; numbers are pulled into the setting's range
local function fit(m, key, v)
  local sp = ns.Settings.Spec(m, key); if not sp then return nil end
  if sp.kind == "check" then if type(v) == "boolean" then return v end return nil end
  if sp.kind == "slider" then if type(v) ~= "number" or v ~= v then return nil end return math.max(sp.min or v, math.min(sp.max or v, v)) end
  if sp.kind == "choice" then for _, c in ipairs(sp.choices or {}) do if c[1] == v then return v end end return nil end
  if sp.kind == "input" then if type(v) == "string" then return v end return nil end
  return nil
end
local function simple(v) local t = type(v); return t == "boolean" or t == "number" or t == "string" end


-- NextPress (the 4.6 press bar) keeps its settings in NextPressAM2DB (account) and NextPressAM2CharDB (per character); 5.0 keeps the same shapes in m.np and m.npChar[guid]
-- and its on-screen settings in the "nextpress" module. Account part: once. Character part: once for each character the first time that character logs in.
local NP_MAP = { showWhen = "showWhen", scale = "scale", alpha = "alpha", locked = "locked", showQueue = "showQueue", queueCount = "queueCount", showKey = "showKey", showDef = "showDef", iconSize = "iconSize", showOpener = "showOpener" }
local FILL = false     -- later runs on an install that migrated long ago: only fill what is still empty, never overwrite a choice made since
local function rawSet(module, key, v) local m = AzerothMentor5DB.m or {}; AzerothMentor5DB.m = m; m[module] = type(m[module]) == "table" and m[module] or {}; if FILL and m[module][key] ~= nil then return end m[module][key] = v end
local function npAccount(r, notes)
  local old = _G.NextPressAM2DB
  if type(old) ~= "table" or r.npDone then return 0 end
  r.npDone = true
  local n = 0
  local d = type(old.display) == "table" and old.display or {}
  for k, f in pairs(NP_MAP) do local v = d[f]; if simple(v) then rawSet("nextpress", k, v); n = n + 1 end end
  if type(old.rotation) == "table" and type(old.rotation.useCDs) == "boolean" then rawSet("nextpress", "useCDs", old.rotation.useCDs); n = n + 1 end
  if type(old.heal) == "table" and type(old.heal.enabled) == "boolean" then rawSet("nextpress", "heal", old.heal.enabled); n = n + 1 end
  if type(old.health) == "table" and type(old.health.enabled) == "boolean" then rawSet("nextpress", "health", old.health.enabled); n = n + 1 end
  if type(old.minimap) == "table" and type(old.minimap.hide) == "boolean" then rawSet("nextpress", "minimap", not old.minimap.hide); n = n + 1 end
  -- everything else (your own rotations, defensives, heal lists, profiles, the other look sliders) is copied as it is, over the 5.0 defaults
  AzerothMentor5DB.m = AzerothMentor5DB.m or {}
  local np = AzerothMentor5DB.m.np; if type(np) ~= "table" then np = {}; AzerothMentor5DB.m.np = np end
  local copied = {}
  for k, v in pairs(old) do
    if type(k) == "string" then
      local c = capCopy(v, { n = 3000 })
      if c ~= nil then
        if type(c) == "table" and type(np[k]) == "table" then for kk, vv in pairs(c) do np[k][kk] = vv end else np[k] = c end
        copied[#copied + 1] = k
      end
    end
  end
  table.sort(copied)
  notes[#notes + 1] = "NextPressAM2DB -> nextpress settings (" .. n .. ") and np store (" .. table.concat(copied, ", ") .. ")"
  return n + #copied
end
local function npChar(r, notes)
  local old = _G.NextPressAM2CharDB
  local guid = _G.UnitGUID and _G.UnitGUID("player")
  if type(old) ~= "table" or not guid then return 0 end
  r.npCharDone = type(r.npCharDone) == "table" and r.npCharDone or {}
  if r.npCharDone[guid] then return 0 end
  r.npCharDone[guid] = true
  AzerothMentor5DB.m = AzerothMentor5DB.m or {}
  local nc = type(AzerothMentor5DB.m.npChar) == "table" and AzerothMentor5DB.m.npChar or {}; AzerothMentor5DB.m.npChar = nc
  nc[guid] = type(nc[guid]) == "table" and nc[guid] or {}
  local c = capCopy(old, { n = 1500 })
  if type(c) == "table" then for k, v in pairs(c) do nc[guid][k] = v end end
  notes[#notes + 1] = "NextPressAM2CharDB (this character: AoE mode and spec choices) -> npChar"
  return 1
end
-- 4.6 Quality of life (db.qol): the same switches, but the 4.6 choices (sell off/button/auto, repair off/own/guild, loot off/faster/always) become 5.0 checks
local function qol(old, notes)
  local q = old.qol; if type(q) ~= "table" then return 0 end
  local n = 0
  local function put(key, v) if v ~= nil then rawSet("qol", key, v); n = n + 1 end end
  if q.sell == "button" then put("button", true) elseif q.sell == "auto" then put("sell", true) end
  if q.repair == "own" or q.repair == "guild" then put("repair", true) end
  if q.loot == "faster" or q.loot == "always" then put("loot", q.loot) end
  if type(q.quest) == "boolean" then put("quests", q.quest) end
  for _, k in ipairs({ "invite", "trainBtn", "bagCounter" }) do if type(q[k]) == "boolean" then put(k, q[k]) end end
  if n > 0 then notes[#notes + 1] = "qol -> qol (" .. n .. " switches; repair from the guild bank and the chat summary are not in 5.0)" end
  return n
end

-- beta214: 4.6 settings whose 5.0 setting is the same switch. { old path, module, key, kind, inverted }  kind: "b" on/off, "n" number 0..600, or a list of allowed words.
-- Written raw (these modules load later, so their Define is not there yet); a value of the wrong type is skipped and listed in the report.
local SAME = {
  { "dungeonBar.names", "dungeonbar", "names", "b" }, { "dungeonBar.auto", "dungeonbar", "auto", "b" }, { "dungeonBar.dungeons", "dungeonbar", "dungeons", "b" },
  { "dungeonBar.raids", "dungeonbar", "raids", "b" }, { "dungeonBar.count", "dungeonbar", "count", "b" }, { "dungeonBar.check", "dungeonbar", "check", "b" },
  { "dungeonBar.ring", "dungeonbar", "ring", "b" }, { "dungeonBar.hideDone", "dungeonbar", "hideDone", "b" },
  { "enemyAlert.card", "alerts", "card", "b" }, { "nemesis.on", "combat", "nemesis", "b" }, { "nemesis.mark", "combat", "mark", "b" }, { "nemesis.card", "combat", "ncard", "b" },
  { "nemesis.sound", "combat", "sound", { "none", "raid", "ready", "alarm" } },
  { "mailPanel.on", "mail", "panel", "b" }, { "mailPanel.replace", "mail", "replace", "b" }, { "mailPanel.gold", "mail", "gold", "b" }, { "mailPanel.ah", "mail", "ah", "b" }, { "mailPanel.items", "mail", "items", "b" },
  { "mailDock", "mail", "card", "b" }, { "craftDock", "crafts", "dock", "b" }, { "petDock", "pet", "deadCard", "b" }, { "petTip", "pet", "tip", "b" }, { "petFeed.auto", "pet", "feedAuto", "b" },
  { "fishing.panel", "fishing", "window", "b" }, { "fishing.logOff", "fishing", "panel", "b", true }, { "fishing.lure", "fishing", "lure", "b" }, { "fishing.interact", "fishing", "interact", "b" },
  { "fishing.autoloot", "fishing", "autoloot", "b" }, { "fishing.mark", "fishing", "mark", "b" }, { "fishing.splash", "fishing", "splash", "b" },
  { "fishing.snd.catch", "fishing", "sndcatch", "b" }, { "fishing.snd.escape", "fishing", "sndescape", "b" }, { "fishing.snd.remind", "fishing", "sndremind", "b" },
  { "heal.panel", "heal", "panel", "b" }, { "heal.label", "heal", "label", "b" }, { "heal.defer", "heal", "defer", "b" },
  { "dotHint.on", "dothint", "on", "b" }, { "dotHint.skipLow", "dothint", "skipLow", "b" }, { "manaAlert.on", "manaalert", "on", "b" }, { "manaAlert.locked", "manaalert", "locked", "b" },
  { "talentAuto.on", "talents", "auto", "b" }, { "talentDim", "talents", "dim", "b" }, { "talentOverlay", "talents", "marks", "b" },
  { "ruleAutoOff", "ruleaudit", "auto", "b", true }, { "ruleAuditOff", "ruleaudit", "on", "b", true },
  { "questGlow.on", "world", "glow", "b" }, { "arrowSet.pin", "places", "pin", "b" }, { "arrowSet.auto", "places", "a_auto", "b" },
  { "lootRoll.keep", "rollwin", "keep", "b" }, { "lootRoll.keepSecs", "rollwin", "keepSecs", "n" }, { "lootRoll.replaceOther", "rollwin", "replaceOther", "b" },
  { "rollTrack.group", "rolltrack", "group", "b" }, { "rollTrack.winner", "rolltrack", "winner", "b" }, { "rollTrack.waiting", "rolltrack", "waiting", "b" }, { "rollTrack.say", "rolltrack", "say", "b" },
  { "lootCard", "loot", "card", "b" }, { "lootWinAutoClose", "loot", "close", "b" }, { "lootWinClose", "loot", "close", "b" }, { "lootWinSecs", "loot", "closeSecs", "n" },
  { "lootWinCloseSecs", "loot", "closeSecs", "n" }, { "lootWinKeepQuest", "loot", "keepQuest", "b" }, { "lootWinCloseQuest", "loot", "keepQuest", "b" }, { "lootWinOld", "loot", "trip", "b", true },
  { "improveCard", "improve", "card", "b" }, { "targetCard", "coach", "targetCard", "b" }, { "gems", "gems", "on", "b" },
  { "macroRanks.auto", "macroranks", "auto", "b" }, { "macroRanks.all", "macroranks", "all", "b" },
  { "keys.allow", "keys", "allow", "b" }, { "keys.useQE", "keys", "useQE", "b" }, { "keys.panels", "keys", "panels", "b" },
  { "questBuy.on", "vendor", "questBuy", "b" }, { "buyPlan.on", "vendor", "card", "b" }, { "buyPlan.bags", "vendor", "bags", "b" }, { "buyPlan.ammo", "vendor", "ammo", "b" },
  { "buyPlan.food", "vendor", "food", "b" }, { "buyPlan.reagents", "vendor", "reagents", "b" },
  { "items.groupParty", "gear", "party", "b" }, { "items.oneSpeaker", "party", "oneSpeaker", "b" }, { "altItems.on", "items", "altCard", "b" },
  { "invCfg.track", "account", "track", "b" }, { "invCfg.tip", "account", "tip", "b" }, { "mobWhyFull", "mobwhy", "full", "b" }, { "dropAhead", "dropup", "ahead", "n" },
  { "gameMenuBtn", "gamemenu", "btn", "b" },
  { "check.repair", "checks", "c_repair", "b" }, { "check.bags", "checks", "c_bags", "b" }, { "check.food", "checks", "c_food", "b" }, { "check.potion", "checks", "c_potion", "b" }, { "check.talents", "checks", "c_talents", "b" }, { "check.trainer", "checks", "c_trainer", "b" }, { "check.ammo", "checks", "c_ammo", "b" }, { "check.pet", "checks", "c_pet", "b" }, { "check.petmood", "checks", "c_petmood", "b" }, { "check.shards", "checks", "c_shards", "b" }, { "check.hearth", "checks", "c_hearth", "b" }, { "check.questfull", "checks", "c_questfull", "b" }, { "check.turnin", "checks", "c_turnin", "b" }, { "check.bagslot", "checks", "c_bagslot", "b" }, { "check.rested", "checks", "c_rested", "b" }, { "check.gearup", "checks", "c_gearup", "b" }, { "check.mail", "checks", "c_mail", "b" }, { "alerts.buffs", "checks", "r_buffs", "b" }, { "alerts.party", "checks", "r_party", "b" }, { "alerts.empty", "checks", "r_empty", "b" }, { "alerts.levelup", "checks", "r_level", "b" },
  { "hud.problemsOnly", "checks", "problemsOnly", "b" }, { "hud.always", "checks", "bar", "b" },
}
local function same(old, notes)
  local n, bad = 0, 0
  for _, e in ipairs(SAME) do
    local v = get(old, e[1]); local kind = e[4]
    if v ~= nil then
      if kind == "b" and type(v) == "boolean" then if e[5] then v = not v end
      elseif kind == "n" and type(v) == "number" and v == v and v >= 0 and v <= 600 then
      elseif type(kind) == "table" and type(v) == "string" and (function() for _, w in ipairs(kind) do if w == v then return true end end end)() then
      else v = nil end
      if v ~= nil then rawSet(e[2], e[3], v); n = n + 1 else bad = bad + 1 end
    end
  end
  if n > 0 or bad > 0 then notes[#notes + 1] = "same switch in 5.0: " .. n .. " copied" .. (bad > 0 and (", " .. bad .. " had a value 5.0 cannot use") or "") end
  return n
end

-- beta217: the dock's own look. 5.0 keeps it with the dock window (AzerothMentor5DB.ui.dock): icon size, scale, badges, direction. Only filled when 5.0 has no value yet.
local function dockLook(old, notes)
  local n = 0
  local ui = AzerothMentor5DB.ui or {}; AzerothMentor5DB.ui = ui
  local d = ui.dock or {}
  local function put(k, v) if d[k] == nil then d[k] = v; n = n + 1 end end
  if type(old.dockIcon) == "number" then put("iconSz", math.max(20, math.min(48, math.floor(old.dockIcon + .5)))) end
  if type(old.dockScale) == "number" and old.dockScale >= .5 and old.dockScale <= 2 then put("scale", old.dockScale) end
  if old.dockBadge == false then put("badges", false) end
  if type(old.dockGap) == "number" and old.dockGap >= 0 and old.dockGap <= 12 and old.dockGap ~= 5 then put("gap", math.floor(old.dockGap + .5)) end
  if type(old.dockInfo) == "string" and old.dockInfo ~= "full" then put("short", true) end
  local dk = type(old.dock) == "table" and old.dock.dir
  if dk == "right" or dk == "left" or dk == "up" or dk == "down" then put("dir", dk) end
  if n > 0 then ui.dock = d; notes[#notes + 1] = "dock look -> dock window (" .. n .. " values: icon size, scale, badges, direction, spacing, tooltips)" end
  return n
end

local function mapOld(old, notes)
  local mapped = 0
  for _, e in ipairs(MAP) do
    local v = get(old, e[1])
    local cur = AzerothMentor5DB.m and AzerothMentor5DB.m[e[2]] and AzerothMentor5DB.m[e[2]][e[3]]
    if v ~= nil and simple(v) and not (FILL and cur ~= nil) then
      local fv = fit(e[2], e[3], v)
      if fv == nil and not ns.Settings.Spec(e[2], e[3]) and (type(v) == "boolean" or type(v) == "number") then fv = v; rawSet(e[2], e[3], v)      -- its module has not loaded yet, so there is no spec to check against
      elseif fv ~= nil then ns.Settings.Set(e[2], e[3], fv) end
      if fv ~= nil then mapped = mapped + 1; notes[#notes + 1] = e[1] .. " -> " .. e[2] .. "." .. e[3] .. " = " .. tostring(fv) .. (fv ~= v and (" (was " .. tostring(v) .. ", moved into range)") or "")
      else notes[#notes + 1] = e[1] .. " = " .. tostring(v) .. " not used (not a valid value for " .. e[2] .. "." .. e[3] .. ")" end
    end
  end
  return mapped
end

-- class quests ticked off by hand in 4.6 (done["cq:<name>"]): the Home step skips them. Lesson ticks (done["l:<id>"]) wait for the 5.0 lessons.
local function ticks(old, notes)
  local d = old.done; if type(d) ~= "table" then return 0 end
  local n, l = 0, 0
  for k, v in pairs(d) do
    if v == true and type(k) == "string" and #k < 80 then
      if k:sub(1, 3) == "cq:" then local m = AzerothMentor5DB.m or {}; AzerothMentor5DB.m = m; m.questDone = m.questDone or {}; if m.questDone[k] == nil then m.questDone[k] = true; n = n + 1 end
      elseif k:sub(1, 2) == "l:" then l = l + 1 end
    end
  end
  if n > 0 or l > 0 then notes[#notes + 1] = "ticks: " .. n .. " class quests carried to the Home step; " .. l .. " lesson ticks wait for the 5.0 lessons (kept in the parked data)" end
  return n
end

-- 4.6 lessons: how often, which were shown, which you know (db.lessons.{seen,last,known,done} and the "I know this" ticks db.done["l:<id>"])
local function lessons(old, notes)
  local l, n = type(old.lessons) == "table" and old.lessons or nil, 0
  local r = AzerothMentor5DB; r.m = r.m or {}
  local st = r.m.lessonState or {}; r.m.lessonState = st
  for _, f in ipairs({ "seen", "last", "known", "done" }) do
    st[f] = st[f] or {}
    if l and type(l[f]) == "table" then for k, v in pairs(l[f]) do if type(k) == "string" and #k < 40 and (type(v) == "number" or v == true) and st[f][k] == nil then st[f][k] = v; n = n + 1 end end end
  end
  if type(old.done) == "table" then for k, v in pairs(old.done) do if v == true and type(k) == "string" and k:sub(1, 2) == "l:" and #k < 40 and st.known[k:sub(3)] == nil then st.known[k:sub(3)] = true; n = n + 1 end end end
  if l and (l.freq == "often" or l.freq == "sometimes" or l.freq == "rarely" or l.freq == "off") then rawSet("gems", "lessons", l.freq); n = n + 1 end
  if n > 0 then notes[#notes + 1] = "lessons -> Did you know? lessons (" .. n .. " values: frequency, shown, known)" end
  return n
end

local function trainerWin(old, notes)
  local t, n = type(old.trainerWin) == "table" and old.trainerWin or nil, 0
  if not t then return 0 end
  for _, p in ipairs({ { "on", "win" }, { "auto", "auto" }, { "tab", "tab" } }) do if type(t[p[1]]) == "boolean" then rawSet("trainer", p[2], t[p[1]]); n = n + 1 end end
  if t.soon == 2 or t.soon == 3 or t.soon == 5 or t.soon == 10 then rawSet("trainer", "soon", t.soon); n = n + 1 end
  if n > 0 then notes[#notes + 1] = "trainer window -> Trainer window settings (" .. n .. " values; ignored spells are not carried: 4.6 and 5.0 name them differently)" end
  return n
end

-- step 7: five one-time imports (reminders, levels ahead, beast notebook, loot roll look, small helpers, account items) read the parked 4.6 copy, which has a size cap, so on a big 4.6 file they found nothing and marked themselves done.
-- They now read the 4.6 file itself; this lets each of them run once more where the parked copy did not have its key. They only fill what is still empty.
local function reimport(old, notes)
  local r = AzerothMentor5DB; r.m = r.m or {}
  local pk = r.parked46 or {}
  local n = 0
  local function again(tbl, flag, key) if type(tbl) == "table" and tbl[flag] and pk[key] == nil and old[key] ~= nil then tbl[flag] = nil; n = n + 1 end end
  again(r.m, "customImported", "custom"); again(r.m, "dropupImported", "dropAhead"); again(r.m.tames, "imported", "tames"); again(r.m.rollwin, "imported", "lootRoll")
  again(r.m, "smallhelpImported", "extras"); again(r.m, "accountImported", "invCfg")
  if n > 0 then notes[#notes + 1] = "re-import: " .. n .. " one-time imports will read the 4.6 file again (their data was too big for the parked copy)" end
  return n
end

-- places you found (repair NPCs and the like) and vendors you opened: same shape in 5.0, copied once and only where 5.0 has nothing yet
local function found(old, notes)
  local r = AzerothMentor5DB; r.m = r.m or {}
  local n = 0
  if type(old.learnedSpots) == "table" then
    local pl = r.m.places or {}; r.m.places = pl; pl.learned = pl.learned or {}
    for map, list in pairs(old.learnedSpots) do
      if type(map) == "number" and type(list) == "table" and #list <= 200 then
        local mine = pl.learned[map] or {}; pl.learned[map] = mine
        for _, e in ipairs(list) do
          if type(e) == "table" and type(e[1]) == "string" and type(e[2]) == "number" and type(e[3]) == "number" then
            local dup; for _, x in ipairs(mine) do if x[1] == e[1] and math.abs((x[2] or 0) - e[2]) < 1.5 and math.abs((x[3] or 0) - e[3]) < 1.5 then dup = true; break end end
            if not dup then mine[#mine + 1] = { e[1], e[2], e[3], tostring(e[4] or ""):sub(1, 60), tostring(e[5] or "found by you"):sub(1, 40) }; n = n + 1 end
          end
        end
      end
    end
  end
  local v = 0
  if type(old.vendorStock) == "table" then
    local vs = r.m.vendorStock or {}; r.m.vendorStock = vs
    for id, st in pairs(old.vendorStock) do
      if vs[id] == nil and type(st) == "table" then local c = {}; for iid, on in pairs(st) do if type(iid) == "number" and on == true then c[iid] = true end end vs[id] = c; v = v + 1 end
    end
  end
  if n + v > 0 then notes[#notes + 1] = ("found places and vendors -> Places and Vendors (%d spots, %d vendors you had opened)"):format(n, v) end
  return n + v
end

-- beta355: the collected data (mobs, vendors, trainers, loot, quests...) has its own 5.0 store, AzerothMentor5Data, so 5.0 never writes 4.6's AzerothMentorData (two addons saving one variable could overwrite
-- each other's newer data). 4.6's data is merged into the 5.0 store, read-only: only ids 5.0 does not have yet are added. Safe to run any time, as often as you like.
local DKEYS = { "mobs", "loot", "items", "vendors", "trainers", "quests", "gather", "fish", "spells", "prof", "flights" }
function M.MergeData()
  local src, dst = rawget(_G, "AzerothMentorData"), rawget(_G, "AzerothMentor5Data")
  if type(src) ~= "table" then return 0 end
  if type(dst) ~= "table" then dst = {}; _G.AzerothMentor5Data = dst end
  if dst.id == nil and src.id ~= nil then dst.id = src.id end
  if dst.v == nil and src.v ~= nil then dst.v = src.v end
  if dst.game == nil then dst.game = src.game or "forever" end
  local added = 0
  for _, k in ipairs(DKEYS) do
    local st = src[k]
    if type(st) == "table" then
      dst[k] = type(dst[k]) == "table" and dst[k] or {}
      for id, v in pairs(st) do if dst[k][id] == nil then dst[k][id] = v; added = added + 1 end end
    end
  end
  return added
end

function M.Run()
  local r = AzerothMentor5DB
  pcall(M.MergeData)      -- 4.6's collected data into 5.0's own store (adds only what is missing)
  if type(_G.MentorNextDB) ~= "table" then npAccount(r, {}); npChar(r, {}); return end   -- no 4.6 settings, but NextPress may still have saved data
  local old = _G.MentorNextDB
  if type(r.migrated) == "table" and r.migrated.done then
    npAccount(r, {}); npChar(r, {})
    if (r.migrated.step or 0) < 8 then      -- settings mapped after this install first migrated (beta214 and later): fill only what is still empty
      FILL = true; local notes = r.migrated.notes or {}; r.migrated.notes = notes
      pcall(function() return mapOld(old, notes) + same(old, notes) + dockLook(old, notes) + ticks(old, notes) + lessons(old, notes) + trainerWin(old, notes) + reimport(old, notes) + found(old, notes) end)
      FILL = false; r.migrated.step = 8; notes[#notes + 1] = "later run (" .. tostring(ns.version) .. "): newer settings filled in where still empty"
    end
    return
  end      -- once only: a second run would undo what the player changed since (the NextPress part also copies each new character once)
  r.migrated = r.migrated or {}
  local mapped, notes = 0, {}
  mapped = mapped + qol(old, notes) + same(old, notes) + dockLook(old, notes) + ticks(old, notes) + lessons(old, notes) + trainerWin(old, notes) + reimport(old, notes) + found(old, notes) + npAccount(r, notes) + npChar(r, notes)
  mapped = mapped + mapOld(old, notes)
  -- the Nameplates module is a port of two 4.6 files with the same setting names: NPC icons (db.npcIcons.<key> -> nameplates.<key>) and name marks (db.marks.<key> -> nameplates.m_<key>)
  for _, pair in ipairs({ { "npcIcons", "" }, { "marks", "m_" } }) do
    local src = old[pair[1]]
    if type(src) == "table" then
      local keys = {}; for k in pairs(src) do if type(k) == "string" then keys[#keys + 1] = k end end; table.sort(keys)
      for _, k in ipairs(keys) do
        local v = src[k]
        if simple(v) and ns.Settings.Spec("nameplates", pair[2] .. k) then
          local fv = fit("nameplates", pair[2] .. k, v)
          if fv ~= nil then ns.Settings.Set("nameplates", pair[2] .. k, fv); mapped = mapped + 1; notes[#notes + 1] = pair[1] .. "." .. k .. " -> nameplates." .. pair[2] .. k .. " = " .. tostring(fv) end
        end
      end
    end
  end
  local mk = old.marks    -- name mark colours, nicknames and per-group choices are tables: copied into the name marks' own store
  if type(mk) == "table" then
    AzerothMentor5DB.m = AzerothMentor5DB.m or {}
    local d = AzerothMentor5DB.m.nameMarks or {}; AzerothMentor5DB.m.nameMarks = d
    for _, k in ipairs({ "col", "nick", "cat" }) do
      if type(mk[k]) == "table" and d[k] == nil then d[k] = capCopy(mk[k], { n = 300 }); mapped = mapped + 1; notes[#notes + 1] = "marks." .. k .. " -> nameMarks." .. k end
    end
  end
  local g = type(old.gear) == "table" and old.gear or nil     -- stat-value overrides and goals are tables: copied as they are
  if g and (type(g.goal) == "table" or type(g.w) == "table") then
    AzerothMentor5DB.m = AzerothMentor5DB.m or {}
    local d = AzerothMentor5DB.m.gearData or {}; AzerothMentor5DB.m.gearData = d
    if type(g.goal) == "table" then d.goal = d.goal or {}; for k, v in pairs(g.goal) do if d.goal[k] == nil and type(v) == "string" then d.goal[k] = v end end end
    if type(g.w) == "table" then d.w = d.w or {}; for k, v in pairs(g.w) do if d.w[k] == nil and type(v) == "table" then d.w[k] = v end end end
    mapped = mapped + 1; notes[#notes + 1] = "gear.goal / gear.w -> gearData"
  end
  if old.classColor ~= nil and ns.Theme then AzerothMentor5DB.look = AzerothMentor5DB.look or {}; if AzerothMentor5DB.look.accent == nil and old.classColor == true then AzerothMentor5DB.look.accent = "class"; mapped = mapped + 1; notes[#notes + 1] = "classColor -> look.accent = class" end end
  if type(old.theme) == "string" and ns.Theme and ns.Theme.themes then
    for _, th in ipairs(ns.Theme.themes) do if th.key == old.theme then AzerothMentor5DB.look = AzerothMentor5DB.look or {}; if AzerothMentor5DB.look.theme == nil then AzerothMentor5DB.look.theme = old.theme; mapped = mapped + 1; notes[#notes + 1] = "theme -> look.theme = " .. old.theme end end end
  end
  -- everything else: nothing is lost. DROP = navigation state that means nothing in 5.0; every other key is PARKED (copied as it is, size-capped) under
  -- AzerothMentor5DB.parked46[key] so its module reads it with ns.Migrate.Parked(key) when it is ported. The report says where each one is going.
  local used = { qol = true, gear = true, items = true, theme = true, snoozeMins = true, classColor = true, npcIcons = true, marks = true }
  local parked, dropped, left = {}, {}, {}
  local pk, budget, toobig = {}, { n = 4000 }, {}     -- ONE size cap for everything parked, so a huge old table cannot bloat the saved variables
  local keys = {}; for k in pairs(old) do if type(k) == "string" then keys[#keys + 1] = k end end; table.sort(keys)
  for _, k in ipairs(keys) do local v = old[k]
    if not used[k] or k == "items" or k == "gear" then
      if DROP[k] then dropped[#dropped + 1] = k
      elseif type(v) ~= "function" then
        if budget.n <= 0 then toobig[#toobig + 1] = k
        else local c = capCopy(v, budget); if c ~= nil then pk[k] = c; parked[#parked + 1] = k .. " -> " .. (HINT[k] or "unknown module") .. (budget.n <= 0 and " (cut at the size cap)" or "") end end
      end
    end
  end
  if next(pk) then r.parked46 = r.parked46 or {}; for k, v in pairs(pk) do if r.parked46[k] == nil then r.parked46[k] = v end end end
  table.sort(parked); table.sort(dropped)
  r.migrated = { done = true, step = 8, version = tostring(ns.version), mapped = mapped, notes = notes, parked = parked, dropped = dropped, left = left, toobig = toobig }
end
function M.Parked(key) local p = AzerothMentor5DB.parked46; return p and p[key] end

function M.Report()
  local m = AzerothMentor5DB.migrated
  local L = { "== 4.6 settings migration ==" }
  if type(_G.MentorNextDB) ~= "table" then L[#L + 1] = "No 4.6 saved settings (MentorNextDB) found. 4.6 must be enabled once so the game loads them."; return table.concat(L, "\n") end
  if type(m) ~= "table" or not m.done then L[#L + 1] = "Not migrated yet (it runs at the next login)."; return table.concat(L, "\n") end
  L[#L + 1] = ("Done in %s. Copied: %d."):format(tostring(m.version), tonumber(m.mapped) or 0)
  for _, n in ipairs(m.notes or {}) do L[#L + 1] = "  " .. n end
  L[#L + 1] = ("Kept for their module (%d keys, copied as they are; nothing is lost):"):format(#(m.parked or {}))
  for _, n in ipairs(m.parked or {}) do L[#L + 1] = "  " .. n end
  L[#L + 1] = ("Dropped on purpose (%d keys, 4.6 window and page state):"):format(#(m.dropped or {}))
  L[#L + 1] = "  " .. table.concat(m.dropped or {}, ", ")
  if #(m.toobig or {}) > 0 then L[#L + 1] = "Too large to keep (size cap, still in the 4.6 file): " .. table.concat(m.toobig, ", ") end
  L[#L + 1] = "Not accounted for: " .. ((#(m.left or {}) == 0) and "none" or table.concat(m.left, ", "))
  return table.concat(L, "\n")
end

-- beta353: "Move over from 4.6". After this, 4.6 can be deleted: NPC roles and learned spots are copied into 5.0's own stores, every other 4.6 key that the one-time migration could not
-- keep (size cap) gets a full copy under AzerothMentor5DB.big46, and the verdict says plainly whether anything is still only in the 4.6 file. The 4.6 file is only read.
local FIELDS = { "r", "v", "c", "f", "a", "b", "i", "s", "p", "q", "g", "t" }
function M.Transfer()
  local old = _G.MentorNextDB
  if type(old) ~= "table" then return false, { "4.6's saved file is not loaded, so there is nothing to move now. If you still have 4.6: switch it on, log in once, then press Move again. If you already deleted it: put the optional AzerothMentor data stub folder (in the download) into AddOns, log in, and press Move." } end
  local r = AzerothMentor5DB; r.m = r.m or {}
  local L = {}
  local nk = old.npcKinds
  if type(nk) == "table" then
    local d = type(r.m.npcKinds) == "table" and r.m.npcKinds or {}; r.m.npcKinds = d
    local n, e = 0, 0
    for id, t in pairs(nk) do
      if type(id) == "number" and type(t) == "table" then
        e = e + 1; local dst = d[id]; if type(dst) ~= "table" then dst = {}; d[id] = dst end
        for _, f in ipairs(FIELDS) do if t[f] ~= nil and dst[f] == nil and simple(t[f]) then dst[f] = t[f]; n = n + 1 end end
      end
    end
    L[#L + 1] = ("NPC roles 4.6 learned: %d NPCs looked at, %d facts copied into 5.0."):format(e, n)
  end
  local ls = old.learnedSpots
  if type(ls) == "table" then
    local pl = type(r.m.places) == "table" and r.m.places or {}; r.m.places = pl; pl.learned = type(pl.learned) == "table" and pl.learned or {}
    local added, seen = 0, 0
    for m, list in pairs(ls) do
      if type(list) == "table" then
        local dst = type(pl.learned[m]) == "table" and pl.learned[m] or {}; pl.learned[m] = dst
        local have = {}; for _, x in ipairs(dst) do have[tostring(x[1]) .. "|" .. math.floor((tonumber(x[2]) or 0) * 10 + .5) .. "|" .. math.floor((tonumber(x[3]) or 0) * 10 + .5)] = true end
        for _, x in ipairs(list) do
          if type(x) == "table" and type(x[2]) == "number" and type(x[3]) == "number" then
            seen = seen + 1; local key = tostring(x[1]) .. "|" .. math.floor(x[2] * 10 + .5) .. "|" .. math.floor(x[3] * 10 + .5)
            if not have[key] then have[key] = true; dst[#dst + 1] = { x[1], x[2], x[3], x[4], x[5] }; added = added + 1 end
          end
        end
      end
    end
    L[#L + 1] = ("Places 4.6 wrote down: %d spots looked at, %d new ones added to 5.0's list."):format(seen, added)
  end
  -- every other key: kept for its module (parked46) or, when that was cut by the size cap, copied in full here
  r.big46 = type(r.big46) == "table" and r.big46 or {}
  local pk = type(r.parked46) == "table" and r.parked46 or {}
  local kept, bigN, missing = 0, 0, {}
  for k, v in pairs(old) do
    if type(k) == "string" and not DROP[k] and type(v) ~= "function" and k ~= "npcKinds" and k ~= "learnedSpots" then
      if pk[k] ~= nil or r.big46[k] ~= nil then kept = kept + 1
      else
        local c = capCopy(v, { n = 30000 })
        if c ~= nil then r.big46[k] = c; bigN = bigN + 1 else missing[#missing + 1] = k end
      end
    end
  end
  L[#L + 1] = ("Other 4.6 settings: %d already kept, %d more copied in full."):format(kept, bigN)
  local dn = M.MergeData(); L[#L + 1] = ("Collected data (mobs, vendors, trainers, loot, quests...): %d entries added to 5.0's own store."):format(dn)
  r.transfer46 = { done = true, at = (_G.date and _G.date("%Y-%m-%d %H:%M")) or "", version = tostring(ns.version), missing = missing }
  return #missing == 0, L
end
-- what to tell the player: can 4.6 be deleted?
function M.Verdict()
  local old = _G.MentorNextDB; local t = AzerothMentor5DB.transfer46
  local L, ok = {}, false
  if type(old) ~= "table" then
    if type(t) == "table" and t.done then L[1] = "4.6 is not loaded, and its data was already moved on " .. tostring(t.at) .. ". It is safe to delete."; ok = true
    else L[1] = "4.6 is not loaded here and nothing was moved yet. If you have 4.6, switch it on, log in once and press Move. If you deleted it, use the optional 4.6 data stub folder from the download."; end
  elseif type(t) ~= "table" or not t.done then L[1] = "Not moved yet. Press Move everything now."
  else
    ok = #(t.missing or {}) == 0
    L[1] = ok and ("Moved on " .. tostring(t.at) .. ". Everything in the 4.6 file is now in 5.0.") or ("Moved, but these 4.6 keys could not be copied: " .. table.concat(t.missing, ", "))
  end
  local ch = 0; for _ in pairs((AzerothMentor5DB.migrated and AzerothMentor5DB.npCharDone) or {}) do ch = ch + 1 end
  L[#L + 1] = "Other characters: their own press-bar choices move over the first time each one logs in while 4.6 is still on. Log each character in once before deleting 4.6."
  L[#L + 1] = "Not ported yet (a feature that is not in 5.0 yet keeps its data safe but has no page): see the Migration report in Debug."
  return ok, L
end
local OK, NO = "|TInterface\\RaidFrame\\ReadyCheck-Ready:14|t", "|TInterface\\RaidFrame\\ReadyCheck-NotReady:14|t"
-- the whole job as a short checklist: each step is done or not, and the first undone one is what to do now
function M.Steps()
  local _, vOk = M.Verdict()
  local ok = M.Verdict()
  local list, nd = M.Characters()
  local moved = (AzerothMentor5DB.transfer46 or {}).done and ok
  local chars = #list > 0 and nd >= #list
  local running = type(_G.MentorNextDB) == "table"
  local s = {
    { done = moved and true or false, text = "Move your data into 5.0", todo = "Press Move my data now." },
    { done = chars, text = ("Every character logged in once (%d of %d)"):format(nd, #list), todo = "Log in each character once with 4.6 on. Still to do: " .. (function() local t = {}; for _, c in ipairs(list) do if not c.done then t[#t + 1] = c.name end end; while #t > 6 do table.remove(t) end; return #t > 0 and table.concat(t, ", ") or "none" end)() },
    { done = not running, text = "Turn 4.6 off", todo = "Press Turn 4.6 off, then reload." },
    { done = false, text = "Delete the AddOns\\AzerothMentor folder (optional, game closed)", todo = "Never delete the WTF folder.", manual = true },
  }
  local nxt; for i, st in ipairs(s) do if not st.done and not st.manual then nxt = i; break end end
  return s, nxt
end
function M.StepText()
  local s, nxt = M.Steps(); local out = {}
  for i, st in ipairs(s) do
    local mark = st.manual and "   " or (st.done and OK or NO)
    out[#out + 1] = ("%s  %d. %s%s"):format(mark, i, st.text, (i == nxt) and ("\n        |cffffd060Do this now: " .. st.todo .. "|r") or "")
  end
  if not nxt then out[#out + 1] = "|cff60ff60All done. 4.6 is off and nothing is lost.|r" end
  return table.concat(out, "\n"), nxt
end

function M.Show()
  local W = ns.Window
  local f = M.win
  if not f then
    f = W.New({ key = "transfer", title = "Move over from 4.6", w = 560, h = 420, y = 40 })
    f.steps = W.text(f.body, "GameFontHighlight", "text"); f.steps:SetPoint("TOPLEFT", 0, -4); f.steps:SetJustifyH("LEFT"); f.steps:SetWidth(520)
    f.txt = W.text(f.body, "GameFontHighlightSmall", "text"); f.txt:SetPoint("TOPLEFT", f.steps, "BOTTOMLEFT", 0, -12); f.txt:SetJustifyH("LEFT"); f.txt:SetWidth(520)
    f.go = W.Button(f.body, "Move my data now", function() local _, lines = M.Transfer(); M.lines = lines; M.Show() end, 150, 24); f.go:SetPoint("BOTTOMLEFT", 0, 0)
    f.off = W.Button(f.body, "Turn 4.6 off", function() local _, n = M.Steps(); if n and n < 3 then M.lines = { "Not yet: step " .. n .. " is not done. Turning 4.6 off now could lose data." }; M.Show() return end local did = M.Disable46(); M.lines = { did and "4.6 is switched off. It stays off after the next reload." or "Could not switch it off from here. Use Esc > AddOns and untick Azeroth Mentor (the 4.6 one)." }; M.Show() end, 170, 24); f.off:SetPoint("LEFT", f.go, "RIGHT", 8, 0)
    f.cl = W.Button(f.body, "Close", function() f:Hide() end, 80, 24); f.cl:SetPoint("LEFT", f.off, "RIGHT", 8, 0)
    M.win = f
  end
  local stepText, nxt = M.StepText()
  f.steps:SetText(stepText)
  local ok, v = M.Verdict()
  local out = { "Details", (ok and "Safe to delete 4.6: yes" or "Safe to delete 4.6: not yet") }
  for _, l in ipairs(v) do out[#out + 1] = l end
  if M.lines then out[#out + 1] = ""; out[#out + 1] = "Just now:"; for _, l in ipairs(M.lines) do out[#out + 1] = "  " .. l end end
  f.txt:SetText(table.concat(out, "\n"))
  local blocked = nxt ~= nil and nxt < 3
  f.off:SetLabel(blocked and "Turn 4.6 off: not yet" or "Turn 4.6 off")
  f.off:SetColor(blocked and { .22, .22, .26 } or { .16, .38, .2 })
  f.off.text:SetTextColor(blocked and .5 or 1, blocked and .5 or 1, blocked and .55 or 1)
  f.go:SetColor(nxt == 1 and { .7, .45, .1 } or nil)         -- the button to press now is the highlighted one
  f:Show()
  if ns.Old46 and ns.Old46.Card then pcall(ns.Old46.Card, false) end      -- the dock card shows the same checklist, so it updates with this window
end
-- beta357: which characters 4.6 knows (its alts list, by GUID) and which of them have been moved. A character is moved when it has logged in with 4.6 (or the data stub) loaded, which copies its
-- own press-bar data (NextPressAM2CharDB, a per-character file the game only loads for the character you are on).
function M.Characters()
  local old = _G.MentorNextDB; local alts = type(old) == "table" and type(old.alts) == "table" and old.alts or {}
  local r = AzerothMentor5DB
  pcall(npChar, r, {})      -- this character, if 4.6 is loaded right now
  local done = type(r.npCharDone) == "table" and r.npCharDone or {}
  local me = _G.UnitGUID and _G.UnitGUID("player")
  local list, nd = {}, 0
  local function add(g, a) local d = done[g] == true; if d then nd = nd + 1 end; list[#list + 1] = { guid = g, name = (type(a) == "table" and type(a.name) == "string" and a.name) or "?", class = type(a) == "table" and a.class or nil, level = type(a) == "table" and a.level or nil, done = d, me = g == me } end
  local seenMe = false
  for g, a in pairs(alts) do if type(g) == "string" then add(g, a); if g == me then seenMe = true end end end
  if me and not seenMe and type(_G.NextPressAM2CharDB) == "table" then add(me, { name = _G.UnitName and _G.UnitName("player") or "this character" }) end
  table.sort(list, function(a, b) if a.done ~= b.done then return not a.done end return a.name < b.name end)
  return list, nd
end
-- switch 4.6 off for the next reload (only offered when everything is moved). The game's own call; we read the state back so we never claim more than happened.
function M.Disable46(force)
  if not force then local _, nxt = M.Steps(); if nxt and nxt < 3 then return false end end      -- never while data is not moved / a character has not logged in
  local f = (_G.C_AddOns and _G.C_AddOns.DisableAddOn) or _G.DisableAddOn
  local st = (_G.C_AddOns and _G.C_AddOns.GetAddOnEnableState) or _G.GetAddOnEnableState
  if not f then return false end
  local nm = _G.UnitName and _G.UnitName("player")
  local function on() if not st then return nil end local ok, v = pcall(st, nm, "AzerothMentor"); if ok and type(v) == "number" then return v > 0 end ok, v = pcall(st, "AzerothMentor", nm); if ok and type(v) == "number" then return v > 0 end end
  pcall(f, "AzerothMentor", nm); if on() == false then return true end
  pcall(f, "AzerothMentor"); if on() == false then return true end
  return false
end

ns.Mark("Core/Migrate")

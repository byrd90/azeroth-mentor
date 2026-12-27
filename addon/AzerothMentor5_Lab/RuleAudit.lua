-- Rule audit (ported from the 4.6 RuleAudit, read from the real 4.6 code): Mentor checks its own rotation rules so no spell or item is silently left out.
-- While you fight (and only then) it looks at every rule of your rotation every few seconds and counts how often each one could be pressed, and why not. It also watches what you cast.
-- It flags a spell you keep casting that the rotation never offered, or a rule that was available for a long time of fighting but never offered. The list opens from the Lab or a quiet card.
-- When the game hides a reading (your mana in a fight) and you keep casting the spell yourself, it relaxes that ONE mana check for this character only, never a health or heal check,
-- never a safety spell (see VETO), at most 3 fixes, each listed and undoable. Nothing runs outside combat. Events are registered only while the check is on.
local ns = AzerothMentor5NS.L4
local R = AzerothMentor5NS
local A = {}; ns.RuleAudit = A; AzerothMentor5NS.RuleAudit = A

local MIN_SAMPLES, MIN_CASTS, EVERY = 60, 3, 4
local function NP() return AzerothMentor5NS.NP end
local function data() ns.db.ruleAudit = ns.db.ruleAudit or {}; return ns.db.ruleAudit end
local function keyOf(r) if r.spell and r.spell ~= "@blizzard" then return r.spell end if r.item and not r.spell then return "item: " .. tostring(type(r.item) == "table" and (r.item[1] or "?") or r.item) end end
local function bump(map, k) map[k] = (map[k] or 0) + 1 end
local function top(why)
  local best, n
  for k, c in pairs(why or {}) do if not n or c > n then best, n = k, c end end
  return best, n
end

-- 3.68: no pop-up. A finding is only remembered; it shows as a quiet card on Home (and in Combat) that opens the details.
local flagged = {}
local function flag(key, text)
  if flagged[key] then return end
  flagged[key] = text
end
function A.Pending() local n = 0; for _ in pairs(flagged) do n = n + 1 end return n end
function A.Seen() flagged = {} end

-- only these "blocked by a hidden reading" reasons can be relaxed. "health unreadable" (a health SAFETY check such as Life Tap's) never is.
local HID = { ["health fine"] = "hp", ["no one to heal"] = "heal", ["mana not low"] = "mana" }
local SUSPECT = { ["health fine"] = true, ["no one to heal"] = true, ["mana not low"] = true, ["health unreadable"] = true }
local fightId = 0
local function classTok() return select(2, ns.Pcall(_G.UnitClass, "player")) or "?" end
-- 3.62: fixes belong to ONE character (not every character of that class) and are cleared when you level up or change talents or spec.
-- The key is the character's GUID (no names are stored). Each fix is per spell AND per reason ("Shadow Bolt:mana").
local function charKey()
  local g = ns.Pcall(_G.UnitGUID, "player")
  if type(g) == "string" and g ~= "" then return g end
  return "class:" .. classTok()
end
local function relaxTable()
  ns.db.ruleAuto = ns.db.ruleAuto or {}; local ra = ns.db.ruleAuto
  ra.relax = nil   -- older builds kept one account-wide list that switched off every check of a spell: dropped
  ra.byChar = ra.byChar or {}
  local k = charKey()
  local c = ra.byChar[k]; if not c then c = { relax = {}, log = {}, gaps = {} }; ra.byChar[k] = c end
  c.relax = c.relax or {}; c.log = c.log or {}; c.gaps = c.gaps or {}
  return c
end
A.Table = relaxTable
-- 3.62 safety veto: these are never relaxed, because the hidden reading is what keeps you safe (Life Tap costs health, Drain Life and the wand
-- would push your main spell aside, Evocation at full mana wastes it). Only a hidden MANA reading can ever be relaxed, and never on a row that
-- also checks health, heals or a dying target. Old saved fixes for these stop working at once.
local VETO = { ["Life Tap"] = true, ["Dark Pact"] = true, ["Drain Life"] = true, ["Evocation"] = true, ["Shoot"] = true, ["Bloodrage"] = true,
  ["Death Coil"] = true, ["Drain Mana"] = true, ["Health Funnel"] = true, ["Lay on Hands"] = true, ["Divine Shield"] = true, ["Last Stand"] = true }
A.VETO = VETO
-- the list the engine really runs (a lab list in use, your own list, or the built-in one); it used to audit the built-in list even while another one was showing
local function liveRules(n)
  local okk, key = pcall(n.Profiles.ActiveSpecKey); if not okk then return nil end
  local okr, rules = pcall(n.Profiles.RulesLive or n.Profiles.Rules, key)
  if okr and type(rules) == "table" then return rules end
end
local function rowsOf(spell)
  local n = NP(); if not (n and n.Profiles and n.Profiles.Rules) then return {} end
  local rules = liveRules(n); if not rules then return {} end
  local out = {}
  for _, r in ipairs(rules) do if r.spell == spell then out[#out + 1] = r end end
  return out
end
function A.Vetoed(spell, kind)
  if kind ~= "mana" or VETO[spell] then return true end
  for _, r in ipairs(rowsOf(spell)) do if r.hpAbove or r.hpBelow or r.heal or r.exec then return true end end
  return false
end
-- level up, new talents or a new spec: what Mentor learned about your casts no longer fits, so this character's fixes start over
function A.ClearChar(why)
  local c = relaxTable()
  local n = 0; for _ in pairs(c.relax) do n = n + 1 end
  c.relax, c.gaps = {}, {}
  if c.aoeCount then n = n + 1 end
  c.aoeCount, c.aoeHits, c.aoeFights, c.aoeFight, c.aoeBy = nil, nil, nil, nil, nil
  if n > 0 and ns.Log then ns.Log("info", ("rotation fixes cleared for this character (%s): %d"):format(tostring(why), n)) end
  if A.Load then A.Load() end
end
local lastCast = {}   -- spell -> GetTime of your last cast (this session)
local function median(t) local c = {}; for i, v in ipairs(t) do c[i] = v end table.sort(c); return c[math.ceil(#c / 2)] end
-- a relaxed rule passes only as often as YOU use the spell: at least 90% of the usual gap between your own casts (8 to 90 s). No spam, no safety checks removed.
function A.RelaxOK(spell, kind)
  if ns.db.ruleAutoOff then return false end
  if kind ~= "mana" or VETO[spell] then return false end   -- 3.62 safety veto (see above)
  local ra = relaxTable(); if not ra.relax[spell .. ":" .. kind] then return false end
  local g = ra.gaps[spell]; if not g or #g < 2 then return false end
  local m = math.max(8, math.min(90, median(g)))
  return ((_G.GetTime and _G.GetTime() or 0) - (lastCast[spell] or 0)) >= m * 0.9
end
function A.Load() local n = NP(); if n and n.API and ns.db then local c = relaxTable(); n.API.RelaxOK = A.RelaxOK; n.aoeLearn = (not ns.db.ruleAutoOff) and tonumber(c.aoeCount) or nil end end
-- 5.0.646 (from a tester's data: Swipe cast 785 times, offered 0 times, always "AoE mode off"): when you keep casting an area spell yourself with
-- fewer enemies than the area-spell setting asks for, Mentor learns it for this character and shows area spells from 2 enemies on.
-- Needs 8 such casts over 3 fights. Only ever lowers the count to 2, never changes a safety check, and "Clear fixes" undoes it.
local function learnAoe(n, rules, name, ctx)
  if ns.db.ruleAutoOff or not (ctx and ctx.combat) or ctx.aoe then return end
  local need = math.min(tonumber(n.db and n.db.rotation and n.db.rotation.aoeCount) or 3, tonumber(n.aoeLearn) or 99)
  if need <= 2 or (ctx.pack or 0) < 2 or ctx.pack >= need then return end
  local isAoe = false; for _, r in ipairs(rules) do if r.spell == name and r.aoe then isAoe = true; break end end
  if not isAoe then return end
  local c = relaxTable()
  c.aoeHits = (c.aoeHits or 0) + 1
  if c.aoeFight ~= fightId then c.aoeFight = fightId; c.aoeFights = (c.aoeFights or 0) + 1 end
  if c.aoeHits >= 8 and (c.aoeFights or 0) >= 3 then
    c.aoeCount = 2; c.aoeBy = name; n.aoeLearn = 2
    c.log[#c.log + 1] = ("area spells from 2 enemies (you cast %s with 2 enemies %d times)"):format(name, c.aoeHits); if #c.log > 20 then table.remove(c.log, 1) end
    if ns.Log then ns.Log("info", "rotation learned: area spells from 2 enemies for this character (" .. name .. ")") end
  end
end
-- automatic fix: from now on this one hidden reading no longer blocks this rule for this class (the gap between your own casts still limits how often)
function A.TryFix(name, e, reason, kind)
  if ns.db.ruleAutoOff then return end
  if (e.hid or 0) < MIN_CASTS or e.hid < e.cast * 0.6 or (e.fights or 0) < 2 then return end   -- three casts, in at least two different fights
  if A.Vetoed(name, kind) then return end   -- 3.62: never relax a safety check
  local ra = relaxTable(); local k = name .. ":" .. kind; if ra.relax[k] or (ra.rejected and ra.rejected[name]) then return end
  local n = 0; for _ in pairs(ra.relax) do n = n + 1 end
  if n >= 3 then return end   -- at most 3 automatic fixes per character
  ra.relax[k] = true
  ra.log[#ra.log + 1] = { spell = name, why = reason, kind = kind, casts = e.hid, at = (_G.time and _G.time()) or 0 }
  e.miss, e.hid, e.missWhy = 0, 0, {}
  A.Load()
  if ns.Log then ns.Log("info", ("rotation rule fixed by itself: %s (%s) no longer waits for a hidden reading (%s, you cast it %d times); it now shows about as often as you cast it"):format(name, kind, tostring(reason), ra.log[#ra.log].casts)) end
end
function A.Undo(name) local ra = relaxTable(); for k in pairs(ra.relax) do if k:sub(1, #name + 1) == name .. ":" then ra.relax[k] = nil end end ra.rejected = ra.rejected or {}; ra.rejected[name] = true end
local function active()
  local n = NP(); if not (n and n.Engine and n.Profiles and n.API) then return nil end
  local rules = liveRules(n); if not rules then return nil end
  return n, rules
end
-- the counts are kept per spell for the whole account, so each entry remembers its class: a Druid's counts no longer show up for a Warlock, and a spell two
-- classes share by name (the wand) starts over when the other class plays
local function entry(key)
  local d = data(); local e = d[key]; local c = classTok()
  if e and e.cls and e.cls ~= c then e = nil end
  if not e then e = { n = 0, pass = 0, cast = 0, miss = 0, why = {}, missWhy = {}, cls = c }; d[key] = e end
  e.cls = e.cls or c
  return e
end
local function mine(key, e) local c = classTok(); if e.cls then return e.cls == c end return #rowsOf(key) > 0 end

-- every few seconds in a fight: could each rule be pressed right now, and if not, why
local sPass, sWhy, sKeys = {}, {}, {}   -- scratch, reused
local function sample()
  local n, rules = active(); if not n then return end
  if n.API.InCombat and not n.API.InCombat() then return end
  local ctx = n.Engine.Context(); if ctx.enemy ~= true then return end
  -- one count per SPELL per look (it passes when any of its rows passes). A spell with two rows (Shadow Bolt on a proc and as the filler, the two wand rows)
  -- used to be counted twice per look, which doubled its checks and filed "no proc" against a spell that was being offered.
  local nk = 0
  for _, r in ipairs(rules) do
    local key = keyOf(r)
    if key and r.combat ~= false and not r.off then
      local okc, pass, reason = pcall(n.Engine.Check, r, ctx)
      if okc and not (reason == "not known") then
        if sPass[key] == nil then nk = nk + 1; sKeys[nk] = key; sPass[key] = false end
        if pass then sPass[key] = true elseif not sWhy[key] then sWhy[key] = tostring(reason or "?") end
      end
    end
  end
  for i = 1, nk do
    local key = sKeys[i]; local e = entry(key); e.n = e.n + 1
    if sPass[key] then e.pass = e.pass + 1 else bump(e.why, sWhy[key] or "?") end
    sPass[key], sWhy[key], sKeys[i] = nil, nil, nil
  end
end

-- when you cast a spell the rotation has a rule for: did the rule agree?
local function onCast(spellID)
  local n, rules = active(); if not n then return end
  local name = spellID and not (n.secret and n.secret(spellID)) and n.API.Name(spellID); if not name then return end
  local ctx, any, pass1, reasonHid
  for _, r in ipairs(rules) do   -- every rule row of this spell: one passing row means the rotation did offer it
    if r.spell == name and r.combat ~= false and not r.off then
      any = true; ctx = ctx or n.Engine.Context()
      local okc, pass, reason = pcall(n.Engine.Check, r, ctx)
      if okc and pass then pass1 = true elseif okc and HID[reason] and not reasonHid then reasonHid = reason end
    end
  end
  if not any then return end
  if not pass1 then pcall(learnAoe, n, rules, name, ctx) end
  local now = (_G.GetTime and _G.GetTime() or 0); local ra = relaxTable()
  local e = entry(name); e.cast = e.cast + 1
  if ctx and ctx.combat and ctx.enemy == true then
    if not pass1 and reasonHid then
      e.miss = e.miss + 1; bump(e.missWhy, reasonHid)
      local kind = HID[reasonHid]
      local hidden = (kind == "hp" and n.API.HealthPct("player") == nil) or (kind == "heal" and n.API.HealthPct((n.API.FriendlyTarget() and "target") or "player") == nil)
        or (kind == "mana" and (n.API.PowerPct("MANA") == nil or n.API.manaEstimated == true))   -- an estimate is still a hidden reading (with the estimate on, this never counted and no rule could ever be relaxed)
      if hidden then
        e.hid = (e.hid or 0) + 1
        if e.lastFight ~= fightId then e.lastFight = fightId; e.fights = (e.fights or 0) + 1 end
        local g = ra.gaps[name] or {}; ra.gaps[name] = g
        if lastCast[name] and now - lastCast[name] < 120 then g[#g + 1] = now - lastCast[name]; if #g > 9 then table.remove(g, 1) end end   -- your own rhythm
        if not (ra.rejected and ra.rejected[name]) then A.TryFix(name, e, reasonHid, kind) end
      end
    end
  end
  lastCast[name] = now
end

-- findings: { { key, kind, text } }
function A.Findings()
  local out = {}
  for key, e in pairs(ns.db and ns.db.ruleAudit or {}) do
    local mw, mn = top(e.missWhy)
    if type(e) ~= "table" or not mine(key, e) then   -- another class's counts
    elseif VETO[key] then   -- 5.0.391: safety and utility spells (Life Tap, Drain Life, Death Coil...) are cast by choice and are never relaxed, so they are not a rule problem
    elseif e.miss >= MIN_CASTS and e.miss >= e.cast * 0.6 and SUSPECT[mw or ""] then
      out[#out + 1] = { key = key, kind = "cast", text = ("%s: you cast it %d time(s) when Mentor was not offering it (usually: %s). Its rule may be wrong or blocked."):format(key, e.miss, tostring(mw)) }
    elseif e.n >= MIN_SAMPLES and e.pass == 0 then
      local w = top(e.why)
      if SUSPECT[w or ""] then
        out[#out + 1] = { key = key, kind = "never", text = ("%s: never offered in %d checks during fights (usually: %s). A rule that can never pass?"):format(key, e.n, tostring(w)) }
      end
    end
  end
  -- 5.0 theory cross-check: a spell whose measured damage per cast is more than 25% away from what its tooltip says with your stats (10+ samples).
  -- Only spells whose tooltip was already read are looked at (cached; nothing is read here).
  local Th = ns.LabTheory
  if Th and Th.Mismatches then local okm, mm = pcall(Th.Mismatches); if okm and type(mm) == "table" then for _, x in ipairs(mm) do out[#out + 1] = { key = x.key, kind = "tip", text = x.text } end end end
  -- 5.0 reference order: where the list the engine runs differs from the hand-written reference for this spec (report only; memoized, nothing is read)
  local Rf = ns.LabRef
  if Rf and Rf.Findings then local okr, rf = pcall(Rf.Findings); if okr and type(rf) == "table" then for _, x in ipairs(rf) do out[#out + 1] = x end end end
  table.sort(out, function(a, b) if a.key ~= b.key then return a.key < b.key end return a.kind < b.kind end)
  return out
end
function A.Text()
  local L = { "Rotation rules that may be left out, and tooltips that do not match your fights (found while you played):" }
  local f = A.Findings()
  for _, x in ipairs(f) do L[#L + 1] = "  " .. x.text end
  if #f == 0 then L[#L + 1] = "  none found so far" end
  local fixed = {}
  for sp in pairs(relaxTable().relax) do fixed[#fixed + 1] = sp:gsub(":", " (") .. ")" end
  table.sort(fixed)
  if #fixed > 0 then L[#L + 1] = ""; L[#L + 1] = "Fixed by itself (the game hides a reading, and you cast these yourself, so Mentor stopped waiting for it):"; for _, sp in ipairs(fixed) do L[#L + 1] = "  " .. sp .. "   (undo: /am audit undo " .. sp:match("^(.-) %(") :lower() .. ")" end end
  do local rc = relaxTable()
    if rc.aoeCount then L[#L + 1] = ""; L[#L + 1] = ("Learned by itself: area spells show from %d enemies for this character (you kept casting %s with 2 enemies)."):format(rc.aoeCount, tostring(rc.aoeBy or "one"))
    elseif (rc.aoeHits or 0) > 0 then L[#L + 1] = ""; L[#L + 1] = ("Watching: you cast an area spell with 2 enemies %d time(s) in %d fight(s). At 8 casts over 3 fights Mentor shows area spells from 2 enemies."):format(rc.aoeHits, rc.aoeFights or 0) end
  end
  local c = 0; for _ in pairs(ns.db and ns.db.ruleAudit or {}) do c = c + 1 end
  L[#L + 1] = ("(%d rules tracked. Counts are saved and grow as you fight.)"):format(c)
  return table.concat(L, "\n")
end
function A.Reset() if ns.db then ns.db.ruleAudit = nil; flagged = {} end end

local function raise()
  local n = 0
  for _, x in ipairs(A.Findings()) do if not flagged[x.kind .. x.key] then flag(x.kind .. x.key, x.text); n = n + 1 end end
  if A.Pending() > 0 and not (ns.db and ns.db.ruleAuditCardOff) and R.Dock and R.Dock.Show then
    R.Dock.Show("ruleaudit", { icon = "Interface\\Icons\\INV_Misc_Note_06", title = "Audit", rows = { { type = "found", text = A.Pending() .. (A.Pending() == 1 and " rule may be wrong." or " rules may be wrong.") } },
      buttons = { { "Show the list", function() A.Show(); A.Seen() end } }, tip = "Mentor noticed a rotation rule that may not match how you play. Open the list to see which one. Right-click to snooze.", lineTypes = { { key = "found", label = "Rules found" } } })
  end
end
A.Raise = raise

-- ---------- wiring: events only while the check is on; the 4-second sample runs only inside a fight ----------
local S = R.Settings
S.Define("ruleaudit", {
  { key = "on", default = true, kind = "check", label = "Warn me when a rotation rule never gets used", tip = "While you fight, Mentor counts how often each rotation rule could be pressed and flags a rule that never is, or a spell you cast that the rotation never offered. A quiet card with the list.", tab = "Rule check" },
  { key = "auto", default = true, kind = "check", label = "Fix hidden-reading rules by itself", tip = "The game hides your mana in a fight. If a rule waits only for a hidden mana reading and you keep casting that spell yourself, Mentor stops waiting for it for this character (at most 3, never a health or safety check). Undo every fix with the button.", tab = "Rule check" },
})
local RESET = { PLAYER_LEVEL_UP = "level up", CHARACTER_POINTS_CHANGED = "talents", ACTIVE_TALENT_GROUP_CHANGED = "spec", PLAYER_SPECIALIZATION_CHANGED = "spec", TRAIT_CONFIG_UPDATED = "talents" }
local EV = { "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "UNIT_SPELLCAST_SUCCEEDED", "PLAYER_LEVEL_UP", "CHARACTER_POINTS_CHANGED", "ACTIVE_TALENT_GROUP_CHANGED", "PLAYER_SPECIALIZATION_CHANGED", "TRAIT_CONFIG_UPDATED" }
local inFight = false
local function handle(e, unit, _, spellID)
  if RESET[e] then if e ~= "PLAYER_SPECIALIZATION_CHANGED" or unit == "player" or unit == nil then pcall(A.ClearChar, RESET[e]) end return end
  if e == "PLAYER_REGEN_DISABLED" then
    fightId = fightId + 1; inFight = true
    R.Sched.Every("ruleaudit", EVERY, function() pcall(sample) end)
  elseif e == "PLAYER_REGEN_ENABLED" then
    inFight = false; R.Sched.Stop("ruleaudit"); pcall(raise)
  elseif e == "UNIT_SPELLCAST_SUCCEEDED" then
    if unit == "player" and inFight then pcall(onCast, spellID) end
  end
end
local active = false
function A.Apply()
  ns.db.ruleAutoOff = (S.Get("ruleaudit", "auto") == false) or nil
  ns.db.ruleAuditOff = (S.Get("ruleaudit", "on") == false) or nil
  local want = R.Modules.IsOn("lab") and not ns.db.ruleAuditOff
  if want and not active then
    active = true
    for _, e in ipairs(EV) do R.Ev.On(e, "ruleaudit", function(ev, ...) handle(ev, ...) end) end
  elseif not want and active then
    active = false; inFight = false; R.Sched.Stop("ruleaudit")
    for _, e in ipairs(EV) do R.Ev.Off(e, "ruleaudit") end
  end
  pcall(A.Load)
end
function A.OnLogin() S.OnChange("ruleaudit", "ruleaudit", A.Apply); A.Apply() end
function A.Report()
  return ("Rule audit: %s | auto fixes %s | listening %s | rules tracked %d | findings %d | fixed by itself %d"):format(ns.db.ruleAuditOff and "off" or "on", ns.db.ruleAutoOff and "off" or "on", active and "yes" or "no",
    (function() local c = 0; for _ in pairs(ns.db.ruleAudit or {}) do c = c + 1 end return c end)(), #A.Findings(), (function() local c = 0; for _ in pairs(relaxTable().relax) do c = c + 1 end return c end)())
end
function A.Show() R.TestWin.Copy(A.Text()) end
ns.Mark("Lab/RuleAudit")

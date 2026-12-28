-- Damage lab: what each spell really does, read from the game's own damage meter, plus an A/B test.
--   * Every recorded fight gets a damage line: total, damage per second, and damage per spell (with casts and damage per cast).
--   * The recordings window gets a "damage by spell" roll-up: share of damage, damage per cast and, where the game tells us the cost, damage per mana.
--   * The lab flips ONE rotation spell on and off from fight to fight ("alternate") and compares average damage per second of the two groups.
-- Needs the damage meter (C_DamageMeter). Classic Era has the combat log instead: that version is "coming soon" here.
-- The lab only changes which spell NextPress shows, never what the game does, and it stops when you turn it off.
local ns = AzerothMentor5NS.L4
local DL = {}
ns.DamageLab = DL
local function NP() return AzerothMentor5NS.NP end
-- 4.6.121: the lab belongs to ONE character. ns.db.dmgLab is always this character's lab; the labs of other characters wait in ns.db.labOther.
-- (Before, one account-wide table was shared: a Mage finishing a test could delete the Warlock's accepted rules.)
local function splitLegacy(old)   -- the old shared table is split by class: rows and finished tests by their class, everything else goes to the class that owns most of it
  local cnt, best, bn = {}, nil, 0
  for _, k in ipairs({ "done", "log", "obs" }) do
    for _, e in pairs(old[k] or {}) do local c = type(e) == "table" and e.cls; if c then cnt[c] = (cnt[c] or 0) + 1; if cnt[c] > bn then best, bn = c, cnt[c] end end end
  end
  local out = {}
  local function get(c) out[c] = out[c] or { enabled = old.enabled, opt = old.opt }; return out[c] end
  for _, k in ipairs({ "log", "obs" }) do for _, e in ipairs(old[k] or {}) do local c = type(e) == "table" and (e.cls or best); if c then local t = get(c); t[k] = t[k] or {}; t[k][#t[k] + 1] = e end end end
  for sp, e in pairs(old.done or {}) do local c = type(e) == "table" and (e.cls or best); if c then local t = get(c); t.done = t.done or {}; t.done[sp] = e end end
  if best then local t = get(best)
    for k, v in pairs(old) do if k ~= "log" and k ~= "obs" and k ~= "done" and t[k] == nil then t[k] = v end end
    -- lifetime tally, noise check, tried spells, rules and the test now running belong to the main owner; since 5.0.681 a spell another class is known to use goes to that class
    t.tally = old.tally; t.facts = old.facts
    local owner = {}
    for bk, f in pairs(old.facts or {}) do local c = tostring(bk):match("^[^/]*/([^/]+)/"); if c then for nm in pairs(f) do owner[nm] = owner[nm] or {}; owner[nm][c] = true end end end
    for c, l in pairs(ns.ClassSeed or {}) do for _, e in ipairs(l) do for nm in pairs(e.sp or {}) do owner[nm] = owner[nm] or {}; owner[nm][c] = true end end end
    if type(old.tally) == "table" then
      t.tally = {}
      for nm, x in pairs(old.tally) do
        local o, to = owner[nm], best
        if o and not o[best] then to = next(o) end
        local d = get(to); d.tally = d.tally or {}; d.tally[nm] = x
      end
    end
    if type(old.facts) == "table" then
      t.facts = {}
      for bk, f in pairs(old.facts) do local d = get(tostring(bk):match("^[^/]*/([^/]+)/") or best); d.facts = d.facts or {}; d.facts[bk] = f end
    end
  end
  return out
end
-- 5.0.681: filed by the character's own id and class. Forever lets characters share a first name, and four of them (Warlock, Hunter, Druid, Paladin) wrote into one lab.
local function charKey()
  local n = _G.UnitName and ns.Pcall(_G.UnitName, "player")
  local g = _G.UnitGUID and ns.Pcall(_G.UnitGUID, "player")
  local c = select(2, ns.Pcall(_G.UnitClass, "player"))
  if type(n) ~= "string" or n == "" or type(g) ~= "string" or type(c) ~= "string" then return nil end
  return g .. "|" .. c, n, c
end
local claimed
local function claim()
  local key, name, cls = charKey(); if not key or not ns.db then return end
  ns.db.labOther = ns.db.labOther or {}
  -- a lab filed under the name alone ("Name-Realm"): split by class, and each class picks up its own part
  local function byName(k) return type(k) == "string" and not k:find("|", 1, true) and k:sub(1, #name + 1) == name .. "-" end
  local function apart(t) for c, x in pairs(splitLegacy(t)) do local k = "name:" .. name .. "|" .. c; if ns.db.labOther[k] == nil then ns.db.labOther[k] = x end end end
  if byName(ns.db.labOwner) and ns.db.dmgLab then
    if type(ns.db.labBackup) == "table" and ns.db.labBackup.owner == ns.db.labOwner then ns.db.labBackup.owner = key end
    apart(ns.db.dmgLab); ns.db.dmgLab, ns.db.labOwner = nil, false
  end
  local olds = {}; for k, t in pairs(ns.db.labOther) do if byName(k) and type(t) == "table" then olds[#olds + 1] = k end end
  for _, k in ipairs(olds) do local t = ns.db.labOther[k]; ns.db.labOther[k] = nil; apart(t) end
  if ns.db.dmgLab and ns.db.labOwner == nil and not ns.db.labLegacyDone then   -- first run of this version: split the old shared table by class
    ns.db.labLegacyDone = true
    for c, t in pairs(splitLegacy(ns.db.dmgLab)) do ns.db.labOther["legacy:" .. c] = t end
    ns.db.dmgLab = nil
  elseif ns.db.labOwner and ns.db.labOwner ~= key and ns.db.dmgLab then
    ns.db.labOther[ns.db.labOwner] = ns.db.dmgLab; ns.db.dmgLab = nil
  end
  if ns.db.labOwner ~= key then
    ns.db.dmgLab = ns.db.labOther[key]; ns.db.labOther[key] = nil
    if not ns.db.dmgLab then local k = "name:" .. name .. "|" .. cls; ns.db.dmgLab = ns.db.labOther[k]; ns.db.labOther[k] = nil end
    if not ns.db.dmgLab and cls then ns.db.dmgLab = ns.db.labOther["legacy:" .. cls]; ns.db.labOther["legacy:" .. cls] = nil end
    ns.db.labOwner = key
  end
  claimed = true
end
local function cfgL()
  if not claimed then claim() end
  ns.db.dmgLab = ns.db.dmgLab or {}; return ns.db.dmgLab
end
local function fights() local c = ns.db and ns.db.npRec; return c and c.fights or {} end
function DL.Store() return cfgL() end
-- Start fresh: everything this character's lab learned (fights, tallies, facts, finished tests, rules, the timeline, the rule audit) goes into ONE backup and the lab starts again
-- with the current logic. Your options (and whether the lab is on) stay. Undo puts the backup back (a newer start-fresh replaces the backup).
local KEEP = { opt = true, enabled = true }
function DL.StartFresh()
  local d = cfgL(); local wasOn, en = DL.On and DL.On(), d.enabled
  if wasOn then pcall(DL.Stop); d.enabled = en end      -- Stop switches the lab off for good; a fresh start is not that
  local bk = { at = _G.time and _G.time() or 0, owner = ns.db.labOwner, data = {}, audit = ns.db.ruleAudit }
  local n = 0
  for k, v in pairs(d) do if not KEEP[k] then bk.data[k] = v; d[k] = nil; n = n + 1 end end
  ns.db.ruleAudit = nil; ns.db.labBackup = bk
  if wasOn and en ~= false then pcall(DL.Start, nil, "alternate", true) end      -- it was running: it keeps running, from zero
  return n
end
function DL.CanUndo() return ns.db and type(ns.db.labBackup) == "table" and ns.db.labBackup.owner == ns.db.labOwner end
function DL.UndoFresh()
  if not DL.CanUndo() then return false end
  local d, bk = cfgL(), ns.db.labBackup
  for k in pairs(d) do if not KEEP[k] then d[k] = nil end end
  for k, v in pairs(bk.data) do d[k] = v end
  ns.db.ruleAudit = bk.audit; ns.db.labBackup = nil
  return true
end   -- this character's lab table (the timeline module keeps its fights here)

function DL.Available()
  if not (ns.Game and ns.Game.has) then return false end
  if ns.Game.has("readsCombatLog") then return ns.LabFacts and ns.LabFacts.EraAvailable and ns.LabFacts.EraAvailable() or false end   -- 4.6.121: Classic Era reads its combat log during lab fights only
  return (_G.C_DamageMeter and _G.C_DamageMeter.GetCombatSessionFromType) and true or false
end

-- ---------- which spell the lab tests ----------
local function rules()
  local n = NP(); local Pr = n and n.Profiles
  if not (Pr and Pr.Rules and Pr.ActiveSpecKey) then return {} end
  local ok, r = pcall(Pr.Rules, Pr.ActiveSpecKey())
  return (ok and type(r) == "table") and r or {}
end
DL.PLACEBO = "(noise check)"
function DL.Resolve(name)
  if type(name) ~= "string" or name == "" then return nil end
  if name == DL.PLACEBO then return name end
  do local ox, oy = DL.OrderParse(name); if ox then local a, b = DL.Resolve(ox), DL.Resolve(oy); if a and b then return DL.OrderKey(a, b) end return nil end end
  local want = name:lower()
  for _, r in ipairs(rules()) do if r.spell and r.spell:lower() == want then return r.spell end end
end
-- debuffs that do no damage of their own: testing them on and off only measures noise
local UTILITY = { ["Hunter's Mark"] = true, ["Sunder Armor"] = true, ["Expose Armor"] = true, ["Demoralizing Shout"] = true, ["Thunder Clap"] = true,
  ["Faerie Fire"] = true, ["Curse of Weakness"] = true, ["Curse of Recklessness"] = true, ["Curse of Tongues"] = true, ["Curse of the Elements"] = true,
  ["Curse of Exhaustion"] = true, ["Judgement of the Crusader"] = true, ["Judgement of Light"] = true, ["Judgement of Wisdom"] = true,
  ["Screech"] = true, ["Concussive Shot"] = true, ["Wing Clip"] = true, ["Counterspell"] = true, ["Insect Swarm"] = false, ["Hamstring"] = true, ["Rend"] = false }
function DL.DefaultSpell()
  local n = NP(); local A = n and n.API
  local best, bestDmg
  local dmg = {}
  for _, f in ipairs(fights()) do if f.dmg then for nm, amt in pairs(f.dmg.spells or {}) do dmg[nm] = (dmg[nm] or 0) + amt end end end
  for _, r in ipairs(rules()) do
    if r.spell and r.debuff and not UTILITY[r.spell] and (not (A and A.Known) or A.Known(r.spell)) then
      -- a damage-over-time spell with a measured damage total wins; otherwise the first one in the rotation
      if not best then best, bestDmg = r.spell, dmg[r.spell] or 0
      elseif (dmg[r.spell] or 0) > bestDmg then best, bestDmg = r.spell, dmg[r.spell] end
    end
  end
  return best
end

-- every rotation spell that can be switched off for a fight: a damage-over-time or a cooldown the character knows (no buffs, no utility debuffs)
function DL.Candidates()
  local n = NP(); local A = n and n.API
  local out, seen = {}, {}
  for _, r in ipairs(rules()) do
    if r.spell and not seen[r.spell] and not UTILITY[r.spell] and not r.buff and (r.debuff or r.cd) and (not (A and A.Known) or A.Known(r.spell)) then
      seen[r.spell] = true; out[#out + 1] = r.spell
    end
  end
  -- 4.6.119: every class, not only those whose rules mark a damage-over-time or a cooldown (Paladin, Protection Warrior, Frost Mage, healers' damage spells ...):
  -- any other damage spell in the rotation with a real cooldown (5 seconds or more) can be switched off for a fight too, so each spec has something to test
  for _, r in ipairs(rules()) do
    local sp = r.spell
    if sp and not seen[sp] and not UTILITY[sp] and not r.buff and (not (A and A.Known) or A.Known(sp)) then
      local sid = ns.SpellWatch and ns.SpellWatch.SpellId and ns.SpellWatch.SpellId(sp)
      if not sid and _G.C_Spell and C_Spell.GetSpellInfo then local i = ns.Pcall(C_Spell.GetSpellInfo, sp); sid = type(i) == "table" and i.spellID or nil end
      local ms = sid and _G.GetSpellBaseCooldown and ns.Pcall(_G.GetSpellBaseCooldown, sid)
      if type(ms) == "number" and not (ns.IsSecret and ns.IsSecret(ms)) and ms >= 5000 and DL.SpellDamages(sp) == true then seen[sp] = true; out[#out + 1] = sp end
    end
  end
  -- 4.6.120: on-use buffs count too ("gain 20% damage for 15 seconds": Death Wish, Recklessness, Avenging Wrath, Power Infusion ...): a buff with a cooldown of 30 seconds or more
  -- whose own text raises damage, attack power, spell power, haste or crit. Always-on buffs (seals, auras, shouts) have short or no cooldowns and stay out.
  for _, r in ipairs(rules()) do
    local sp = r.spell
    if sp and not seen[sp] and not UTILITY[sp] and (r.buff or r.cd) and (not (A and A.Known) or A.Known(sp)) then
      local sid = ns.SpellWatch and ns.SpellWatch.SpellId and ns.SpellWatch.SpellId(sp)
      if not sid and _G.C_Spell and C_Spell.GetSpellInfo then local i = ns.Pcall(C_Spell.GetSpellInfo, sp); sid = type(i) == "table" and i.spellID or nil end
      local ms = sid and _G.GetSpellBaseCooldown and ns.Pcall(_G.GetSpellBaseCooldown, sid)
      if type(ms) == "number" and not (ns.IsSecret and ns.IsSecret(ms)) and ms >= 30000 and DL.SpellBoosts(sp) == true then seen[sp] = true; out[#out + 1] = sp end
    end
  end
  return out
end
-- 4.6.120: does the spell's own text raise your damage output? (true = yes, false = text says no, nil = no text to read)
function DL.SpellBoosts(sp)
  local sid = ns.SpellWatch and ns.SpellWatch.SpellId and ns.SpellWatch.SpellId(sp)
  if not sid and _G.C_Spell and C_Spell.GetSpellInfo then local i = ns.Pcall(C_Spell.GetSpellInfo, sp); sid = type(i) == "table" and i.spellID or nil end
  if not sid then return nil end
  local d
  if _G.C_Spell and C_Spell.GetSpellDescription then d = ns.Pcall(C_Spell.GetSpellDescription, sid) end
  if type(d) ~= "string" and _G.GetSpellDescription then d = ns.Pcall(_G.GetSpellDescription, sid) end
  if type(d) ~= "string" or d == "" or (ns.IsSecret and ns.IsSecret(d)) then return nil end
  d = d:lower()
  if not (d:find("increas") or d:find("gain") or d:find("additional") or d:find("bonus")) then return false end
  return (d:find("damage") or d:find("attack power") or d:find("spell power") or d:find("haste") or d:find("critical") or d:find("attack speed") or d:find("casting speed")) and true or false
end
-- up to 3 pairs of damage-over-time spells you know (the first three, in rule order)
function DL.OrderPairs()
  local n = NP(); local A = n and n.API
  local dots, seen = {}, {}
  for _, r in ipairs(rules()) do
    if r.spell and r.debuff and not seen[r.spell] and not UTILITY[r.spell] and not r.buff and (not (A and A.Known) or A.Known(r.spell)) then seen[r.spell] = true; dots[#dots + 1] = r.spell end
    if #dots >= 3 then break end
  end
  local out = {}
  for i = 1, #dots do for j = i + 1, #dots do out[#out + 1] = DL.OrderKey(dots[i], dots[j]) end end
  return out
end
local function isAoe(nm)   -- 5.0.234: an area spell's damage per cast counts every mob it hit, so it can not be ranked against single-target spells
  local LF = ns.LabFacts; if not (LF and LF.Spell) then return false end
  local ok, f = pcall(LF.Spell, nm); return ok and type(f) == "table" and f.aoe and true or false
end
local function myLevel() return (_G.UnitLevel and tonumber(ns.Pcall(UnitLevel, "player"))) or 0 end
-- the next spell to test: one never finished, or finished 4 or more levels ago. nil when everything is up to date.
function DL.NextSpell(current)
  local L = cfgL(); L.done = L.done or {}
  local done = L.done
  if not done[DL.PLACEBO] and current ~= DL.PLACEBO and (L.noiseSkip ~= true) and DL.Opt("noise") then return DL.PLACEBO end   -- first, measure how much damage varies when nothing changes
  local lv = myLevel()
  local cand = DL.Candidates()
  if ns.LabPeers then local h, o = {}, {}; for _, x in ipairs(ns.LabPeers.Hints()) do h[x.spell] = true end      -- what others of your class do well with is tested first
    for _, sp in ipairs(cand) do if h[sp] then o[#o + 1] = sp end end for _, sp in ipairs(cand) do if not h[sp] then o[#o + 1] = sp end end cand = o end
  for _, sp in ipairs(cand) do
    if not done[sp] then   -- a spell that already has 8 fights on and 8 off in the history is finished, whatever happened to the lab since
      local c = DL.Compare(sp)
      if c.call ~= "few" and (c.call ~= "unclear" or math.min(c.n1, c.n2) >= 15) then local b = DL.Build(); done[sp] = { lvl = lv, n1 = c.n1, n2 = c.n2, m1 = c.m1, m2 = c.m2, sig = c.sig, call = c.call, p = c.p, lo = c.lo, hi = c.hi, be = c.be, bl = b.band, tp = b.tp, wd = (DL.rowTier or 0) > 0 and DL.rowTier or nil, cls = select(2, ns.Pcall(_G.UnitClass, "player")) } end
    end
    local d = done[sp]
    local smart = ns.LabSmart and DL.Opt("smart") and not ns.LabSmart.Testable(sp, 15)   -- a test that fights cannot decide is answered from damage per cast instead (Lab > Press now)
    if not smart and sp ~= current and (not d or (d.lvl or 0) + 4 <= lv or (d.tp and DL.Build().tp - d.tp >= 3)) then return sp end   -- 4 levels or 3 new talent points since the test
  end
  if DL.Opt("order") then   -- every single spell is done: now the order of the damage-over-time spells
    for _, key in ipairs(DL.OrderPairs()) do
      local d = done[key]
      if key ~= current and (not (ns.LabSmart and DL.Opt("smart") and not ns.LabSmart.Testable(key, 15))) and (not d or (d.lvl or 0) + 4 <= lv or (d.tp and DL.Build().tp - d.tp >= 3)) then return key end
    end
  end
end
-- ---------- options (checkboxes in Settings > Debug, and the Shift-hover ring on the bug icon) ----------
DL.OPTIONS = {
  { "enabled", "Rotation lab on", "Tests your rotation spells on and off from fight to fight and compares your damage per second. On by default. Needs the game's damage meter feed switched on; you can keep using another meter addon such as EllesmereUI or Details." },
  { "try", "Try spells the rotation has never used", "When you learn a spell no rotation rule uses, the lab shows it by itself on every other fight until it has been cast a few times, measures what it does (damage per cast and per mana) and tells you whether it beats your filler spell. Mentor never changes a rule by itself." },
  { "hideBliz", "Hide the game's own meter window when you use another meter", "The lab reads numbers from the game's damage meter feed, which only works while the game's Damage Meter setting is on. If you use another meter (EllesmereUI, Details, Skada, Recount...), this keeps the game's own meter window invisible so only the numbers are used. Nothing else about the game's meter changes. Undo: turn this off and /reload." },
  { "rotate", "Rotate through every damage spell", "When one spell has 8 fights on and 8 off, the lab moves to the next damage spell by itself, and tests again after you gain 4 levels or spend 3 more talent points." },
  { "fair", "Only count fair fights", "Counts a fight for the main result only when the mobs are within 3 levels of you and the pull is 1 or 2 mobs. Other fights are listed as skipped. Mob levels and pack size come from the nameplates (turn enemy nameplates on); without them every fight counts." },
  { "book", "Look at the whole spellbook", "The report lists every spell you know: how much damage it did per cast, which ones never did damage, and which you have never cast in a recorded fight." },
  { "noise", "Measure the noise first", "Before the first real test the lab runs 8 + 8 fights where nothing is hidden, only labelled, to see how much your damage varies by itself. It shows the smallest gain the lab can see, and warns if the method finds a difference where there is none." },
  { "order", "Test the order of damage-over-time spells", "After the single spells are done, the lab tests whether it matters which of two damage-over-time spells you cast first: one fight with the first spell held back for 5 seconds, the next with the other." },
  { "auto", "Accept proven findings by itself", "When a test finishes with a clear result (enough fights and a gap bigger than the noise), the lab turns it into a rotation rule by itself. A later retest at a new level or rank removes the rule again if the result no longer holds. Every rule it made is listed in the lab report and can be undone. Off means the lab only suggests and waits for your Accept." },
  { "player", "Learn from how you play", "Fights you play freely (no spell held back by the lab) also teach the lab: for each rotation spell, fights where you cast it are compared with fights where you did not, and for damage-over-time spells, which one you opened with. These fights are kept per fight, not pooled with the held-back tests, so they cannot bias them. Your play never changes the icon by itself; only a clear result does, as with any test." },
  { "model", "Search for better rotation lists by simulation", "Out of combat the lab simulates your class with your real numbers (cast times, cooldowns, damage per cast, mana, mobs you fight, trinkets) and looks for a better order or a spell to add or drop than Mentor's built-in list. It runs in tiny slices and only when you are not in a fight. A simulation result is only a guess until verified." },
  { "verify", "Prove a simulated list in your own fights", "A list the simulator likes is tried against your built-in list in your own solo fights, in random pairs (one fight each). It is only used when the gain is clear after at least 8 fights each, so one lucky fight cannot fool it. Off means a simulator list is used straight away when its predicted range is above zero." },
  { "autolist", "Use proven rotation lists by itself", "A list the lab proved for your level band and talents replaces the built-in list, only when you have no custom list of your own. It is announced when it starts, and it rolls back by itself if your damage per second drops over several fights." },
  { "session", "Show the lab session card", "A card that tells you step by step what to do for the fastest, cleanest lab data: how many fights, which mob levels, what to follow and what to keep the same. It sits in the dock and closes when the lab needs nothing." },
  { "smart", "Skip tests that cannot be decided", "Your damage varies a lot from fight to fight, so a with and without test of a small spell can never show its effect. With this on the lab skips those tests (no fight is given up) and answers from the damage per cast it measured instead: a spell is compared with the filler for the same slot. Lab > Press now shows which tests were skipped and why." },
  { "gear", "Look at trinkets and usable gear", "The report lists equipped items you can use (trinkets and other on-use gear) and the damage the meter saw from them." },
}
function DL.Opt(key)
  local o = ns.db and ns.db.dmgLab and ns.db.dmgLab.opt
  if o and o[key] ~= nil then return o[key] and true or false end
  return true   -- everything starts on
end
function DL.SetOpt(key, on)
  if key == "enabled" then
    if on then cfgL().enabled = true; DL.Start(nil, "alternate") else DL.Stop() end
    return
  end
  local L = cfgL(); L.opt = L.opt or {}; L.opt[key] = on and true or false
  if key == "hideBliz" then if on then pcall(DL.HideBliz) elseif _G.DamageMeter and _G.DamageMeter.SetAlpha then _G.DamageMeter:SetAlpha(1) end end
end
function DL.OptOn(key) if key == "enabled" then return DL.On() end return DL.Opt(key) end

-- ---------- spell cost (mana) so damage per mana can be shown; nil when the game will not say ----------
local costCache = {}
function DL.Cost(name)
  if costCache[name] ~= nil then return costCache[name] or nil end
  local fn = (_G.C_Spell and _G.C_Spell.GetSpellPowerCost) or _G.GetSpellPowerCost
  local cost = false
  if fn then
    local ok, t = pcall(fn, name)
    if ok and type(t) == "table" then
      for i = 1, 8 do   -- bounded on purpose: never loop over a table the game hands us
        local e = rawget(t, i)
        if type(e) == "table" and type(rawget(e, "cost")) == "number" and rawget(e, "cost") > 0 and not (_G.issecretvalue and _G.issecretvalue(e.cost)) then cost = e.cost; DL.costType = DL.costType or {}; DL.costType[name] = rawget(e, "type"); break end   -- 4.6.121: any resource (mana, rage, energy, focus ...), the first that costs something
      end
    end
  end
  costCache[name] = cost
  return cost or nil
end

-- ---------- mob level and pack size (read from the nameplates while a lab fight runs) ----------
local function nnum(v) if type(v) == "number" and not (_G.issecretvalue and _G.issecretvalue(v)) then return v end end
local function hostile(u)
  return ns.Pcall(_G.UnitExists, u) == true and ns.Pcall(_G.UnitCanAttack, "player", u) == true and ns.Pcall(_G.UnitIsPlayer, u) ~= true
end
-- 3.76: when the game's damage meter gives no numbers (Forever), measure by the health the mobs lose: first seen minus lowest seen, per mob.
-- It counts you AND your pet (the meter did too); the lab compares fights with and without a spell, so that cancels out.
function DL.SampleHealth(cur)
  if not cur then return end
  cur.hp = cur.hp or {}
  local n = 0
  local function look(u)
    if not hostile(u) or ns.Pcall(_G.UnitAffectingCombat, u) ~= true then return end
    local g = ns.Pcall(_G.UnitGUID, u); if type(g) ~= "string" then g = u .. ":" .. tostring(ns.Pcall(_G.UnitName, u)) end
    local h, m = nnum(ns.Pcall(_G.UnitHealth, u)), nnum(ns.Pcall(_G.UnitHealthMax, u))
    if not (h and m and m > 0) then return end
    local e = cur.hp[g]
    if not e then if n >= 12 then return end e = { first = h, low = h, max = m }; cur.hp[g] = e; n = n + 1 end
    if h < e.low then e.low = h end
  end
  look("target")
  for i = 1, 12 do look("nameplate" .. i) end
end
function DL.HealthLost(cur)
  local t = 0
  for _, e in pairs(cur and cur.hp or {}) do
    local lost = (e.first or 0) - (e.low or 0)
    if lost > 0 then t = t + lost end
  end
  return t
end
function DL.Sample(cur)
  if not cur then return end
  local pack, top = 0, nil
  for i = 1, 20 do   -- bounded on purpose
    local u = "nameplate" .. i
    if hostile(u) and ns.Pcall(_G.UnitAffectingCombat, u) == true then
      pack = pack + 1
      local lv = nnum(ns.Pcall(_G.UnitLevel, u)); if lv then if lv < 1 then lv = 99 end top = math.max(top or lv, lv) end
    end
  end
  pcall(DL.SampleHealth, cur)   -- 3.76: mob health, for games whose damage meter gives nothing
  if hostile("target") then
    pack = math.max(pack, 1)
    local lv = nnum(ns.Pcall(_G.UnitLevel, "target")); if lv then if lv < 1 then lv = 99 end top = math.max(top or lv, lv) end
  end
  if pack > 0 then cur.pk = math.max(cur.pk or 0, pack); if not cur.pk0 then cur.pk0 = pack end end   -- pk0: the pack when the fight began (before anything the spell could change)
  do local gn = nnum((ns.Pcall(_G.GetNumGroupMembers))); if gn and gn > 0 then cur.gp = math.max(cur.gp or 1, gn) end end
  if top then cur.mlv = math.max(cur.mlv or top, top) end
end
-- highest mob level seen minus your level (nil when unknown)
function DL.LevelDiff(f)
  local mlv = f and f.mlv
  if type(mlv) ~= "number" then return nil end
  return mlv - myLevel()
end

-- ---------- build stamp: what the character was when a fight happened (level, talents, gear) ----------
-- A fight at level 14 with 0 talent points says little about level 40 with 30; stamping each fight lets the lab compare like with like and retest on change.
local buildMemo
function DL.Build()
  local nowT = _G.GetTime and _G.GetTime() or 0
  if buildMemo and nowT - buildMemo.t < 3 and buildMemo.lv == myLevel() then return buildMemo.b end
  local b = DL.Build0(); buildMemo = { t = nowT, lv = b.lv, b = b }; return b
end
function DL.Build0()
  local lv = myLevel()
  local pts, hash = 0, 0
  local nt = nnum((ns.Pcall(_G.GetNumTalentTabs))) or 0
  for t = 1, math.min(nt, 4) do
    local n = nnum((ns.Pcall(_G.GetNumTalents, t))) or 0
    for i = 1, math.min(n, 40) do
      local rank = select(5, ns.Pcall(_G.GetTalentInfo, t, i))
      rank = nnum(rank)
      if rank and rank > 0 then pts = pts + rank; hash = (hash * 31 + t * 97 + i * 13 + rank) % 1000003 end
    end
  end
  local spec = nnum((ns.Pcall(_G.GetSpecialization)))
  if spec then hash = (hash * 31 + spec) % 1000003 end
  local il = nnum((select(2, ns.Pcall(_G.GetAverageItemLevel)))) or 0
  local F = ns.LabFacts
  if F and F.TalentHash then local tp2, th2 = F.TalentHash(); if tp2 and (tp2 > 0 or th2 ~= 0) then pts, hash = tp2, th2 end end   -- 4.6.121: Retail talents (the old grid read gave 0 points there)
  local gh = F and F.GearHash and (F.GearHash()) or 0
  return { lv = lv, tp = pts, th = hash, il = math.floor(il / 5) * 5, band = math.floor(lv / 5) * 5, gh = gh, spec = spec }
end
-- same talents as now? (rows with no stamp, from older versions, count as same)
function DL.BuildLines()
  local b = DL.Build(); local L = {}
  L[#L + 1] = ("Build now: level %d, %d talent points spent (talent id %d), gear level about %d."):format(b.lv, b.tp, b.th, b.il)
  local bands = {}
  for _, r in ipairs(cfgL().log or {}) do
    if r.bl and DL.Mine(r) then bands[r.bl] = (bands[r.bl] or 0) + 1 end   -- only this class's fights
  end
  local keys = {}; for k in pairs(bands) do keys[#keys + 1] = k end; table.sort(keys)
  if #keys == 0 then L[#L + 1] = "No fights stamped with their build yet (new fights are)." else
    local t = {}; for _, k in ipairs(keys) do t[#t + 1] = ("levels %d-%d: %d fights"):format(k, k + 4, bands[k]) end
    L[#L + 1] = "Fights by level band: " .. table.concat(t, ", ")
  end
  local d = cfgL().done or {}
  local re = 0; for sp, e in pairs(d) do if type(e) == "table" and e.bl and e.bl ~= b.band and DL.DoneMine(sp, e) then re = re + 1 end end
  L[#L + 1] = re > 0 and ("%d finished tests were done in an earlier level band and will be retested."):format(re) or "No finished test is out of date for this level band."
  return L
end

-- ---------- fight hooks (called by the recorder) ----------
local function setSkip(spell)
  local n = NP(); local A = n and n.API
  if A then A.lab = spell and { skip = spell } or nil end
end
local function setLab(t)
  local n = NP(); local A = n and n.API
  if A then A.lab = t end
end
-- ---------- order tests: does it matter which damage-over-time spell you cast first? ----------
DL.ORDER, DL.HOLD = "order: ", 5
function DL.OrderKey(x, y) return DL.ORDER .. x .. " > " .. y end
function DL.OrderParse(key)
  if type(key) ~= "string" or key:sub(1, #DL.ORDER) ~= DL.ORDER then return nil end
  local x, y = key:sub(#DL.ORDER + 1):match("^(.-) > (.+)$")
  if x and y then return x, y end
end
-- The recorder keeps only the last 12 fights, so the lab keeps its own small history: one short row per lab fight (cap 300).
-- Fights recorded before this history existed (still in the recorder list, not yet logged) are counted too.
-- a logged fight belongs to the class it was fought as; old rows without a class count only for a spell this class can test
function DL.Fits(sp) return next(rules()) == nil or DL.Resolve(sp) ~= nil end   -- is this spell part of the current class's rotation
function DL.DoneMine(sp, d)   -- a finished test that belongs to this class
  return DL.Fits(sp) and (type(d) ~= "table" or d.cls == nil or d.cls == select(2, ns.Pcall(_G.UnitClass, "player")))
end
function DL.NoiseMine()
  local n = cfgL().noise
  if not (n and n.pct) then return false end
  if n.cls ~= nil then return n.cls == select(2, ns.Pcall(_G.UnitClass, "player")) end
  return next(rules()) == nil
end
function DL.KnownHere(sp)     -- a spell this character has (for the lists of spells with no rule)
  local n = NP(); local A = n and n.API
  if A and A.Known then return A.Known(sp) and true or false end
  return true
end
function DL.Mine(r)
  local c = select(2, ns.Pcall(_G.UnitClass, "player"))
  if r.cls ~= nil then return r.cls == c end
  if next(rules()) == nil then return true end   -- rules not ready: cannot tell, keep it
  if type(r.v) ~= "string" or r.v:sub(1, #DL.PLACEBO) == DL.PLACEBO then return false end
  local base = r.v:gsub(" on$", ""):gsub(" off$", "")
  return DL.Resolve(base) ~= nil
end
function DL.Ctx()   -- "group" while you are in a party: the arms are balanced inside the kind of fights you are in now
  local gn = nnum((ns.Pcall(_G.GetNumGroupMembers)))
  return (gn and gn > 1) and "group" or nil
end
local TIERS = { { lo = -3, hi = 3, pk = 2 }, { lo = -7, hi = 4, pk = 3 }, { lo = -13, hi = 6, pk = 5 } }   -- 4.6.117: the fair-fights filter widens by itself when it keeps skipping, so a character that has outlevelled its zone still finishes tests
function DL.Rows0(spell, all, grp, tier)   -- grp == "group": only fights fought in a party; otherwise only solo fights. The two are tracked and compared separately.
  local out = {}
  local skipped = { lv = 0, pk = 0 }
  if grp == nil then grp = DL.Ctx() end   -- 4.6.4: the test you see (and finish) is the kind of fight you are in now: solo, or in a group
  local fair = (not all) and DL.Opt("fair")
  local bnow = DL.Build()
  local function add(variant, done, dur, casts, lvd, pk, th, gp, m0)
    if type(variant) ~= "string" or not spell or (variant ~= spell .. " on" and variant ~= spell .. " off") then return end   -- 4.6.121: exact (a "Judgement" test no longer picks up "Judgement of the Crusader" fights)
    if type(done) ~= "number" or type(dur) ~= "number" or dur < 3 or done <= 0 then skipped.short = (skipped.short or 0) + 1; return end   -- 3.72: counted, so the lab can say why
    local inGroup = type(gp) == "number" and gp > 1
    if grp == "group" then if not inGroup then return end
    elseif inGroup then skipped.gp = (skipped.gp or 0) + 1; return end   -- counted in the separate group test instead
    if fair then
      if th ~= nil and th ~= bnow.th then skipped.th = (skipped.th or 0) + 1; return end   -- different talents: not the same character
      local T = TIERS[tier or 1]
      if type(lvd) == "number" and (lvd > T.hi or lvd < T.lo) then skipped.lv = skipped.lv + 1; return end
      if type(pk) == "number" and pk > T.pk then skipped.pk = skipped.pk + 1; return end
    end
    local on = variant:sub(-3) == " on"   -- 4.6.121: intention to treat. The fight counts for the side the lab ASSIGNED, whatever got pressed; the casts are kept only to report compliance.
    out[#out + 1] = { on = on, dps = done / dur, dur = dur, lvd = lvd, pk = pk, ord = #out + 1, cs = casts, m0 = m0 }
  end
  for _, r in ipairs(cfgL().log or {}) do if DL.Mine(r) and r.mb ~= "mobhealth" and not r.dummy then add(r.v, r.done, r.dur, r.c, r.lv, r.pk0 or r.pk, r.th, r.gp, r.m0) end end
  if all == "obs" then for _, r in ipairs(cfgL().obs or {}) do if DL.Mine(r) then add(r.v, r.done, r.dur, r.c, r.lv, r.pk0 or r.pk, r.th, r.gp, r.m0) end end end   -- 4.6.121: free-play rows are observational (you dot the tough mobs), so they never mix into the randomized test   -- 3.78: your own free play
  for _, f in ipairs(fights()) do
    if f.dmg and f.variant and not f.logged and not f.dummy then add(f.variant, f.dmg.done, (f.dmg.dur and f.dmg.dur > 0) and f.dmg.dur or f.dur, DL.CastsOf(f, f.variant), DL.LevelDiff(f), f.pk, nil, f.gp) end
  end
  if grp ~= "group" then DL.skipped = skipped end
  return out, skipped
end
local rowsMemo = {}
function DL.Rows(spell, all, grp)
  local L = cfgL()
  local ver = tostring(L.rev or 0) .. ":" .. #(L.log or {}) .. ":" .. #(L.obs or {}) .. ":" .. tostring(DL.Opt("fair")) .. ":" .. tostring(DL.Build().th)
  if rowsMemo.ver ~= ver then rowsMemo = { ver = ver } end
  local k = tostring(spell) .. "|" .. tostring(all) .. "|" .. tostring(grp or DL.Ctx())
  local m = rowsMemo[k]
  if m then DL.rowTier = m.tier; DL.skipped = m.skipped; return m.out end
  local out = DL.Rows1(spell, all, grp)
  rowsMemo[k] = { out = out, tier = DL.rowTier, skipped = DL.skipped }
  return out
end
function DL.Rows1(spell, all, grp)   -- widens the fair-fights filter one step at a time while an arm has fewer than 8 fights and fights are being skipped
  local out, sk
  for t = 1, #TIERS do
    out, sk = DL.Rows0(spell, all, grp, t)
    local on, off = 0, 0
    for _, r in ipairs(out) do if r.on then on = on + 1 else off = off + 1 end end
    if all or not DL.Opt("fair") or math.min(on, off) >= 8 or ((sk.lv or 0) + (sk.pk or 0)) < 4 then
      if grp ~= "group" or grp == nil then DL.rowTier = t - 1 end
      return out
    end
    if t == #TIERS then DL.rowTier = t - 1 end
  end
  return out
end
-- how far along the test is: "off" (not running), "collecting", "ready" (8 on and 8 off), "great" (15 on and 15 off)
-- a tiny seeded generator (xorshift-ish LCG): the sequence is kept in the saved lab so a reload does not restart it, and tests can replay it
function DL.Rand()
  local L = cfgL()
  if not L.seed then L.seed = math.floor(((_G.GetTime and _G.GetTime() or 0) * 1000) % 2147483647) + 12345 end
  L.seed = (L.seed * 1103515245 + 12345) % 2147483648
  return L.seed / 2147483648
end
function DL.State()
  local L = cfgL()
  if not (L.spell and (L.mode == "alternate" or L.mode == "off")) then return "off", 0, 0 end
  local on, off = 0, 0
  for _, r in ipairs(DL.Rows(L.spell)) do if r.on then on = on + 1 else off = off + 1 end end
  local lo = math.min(on, off)
  if lo >= 8 and lo < 15 then   -- a clear result may stop at a look (8, 12); a murky one gets more fights, up to 15 each
    local c = DL.Compare(L.spell)
    if c.call == "unclear" then return "collecting", on, off end
  end
  return (lo >= 15 and "great") or (lo >= 8 and "ready") or "collecting", on, off
end
function DL.Ready()
  local s = DL.State()
  if s == "ready" or s == "great" then return true end
  return next(cfgL().unsent or {}) ~= nil   -- finished tests nobody has copied yet
end
-- the report was shown: the finished tests count as sent
function DL.Label()
  local l = DL.Label0()
  if l and l:find("/") and DL.Ctx() == "group" then return "GROUP " .. l end   -- 4.6.19: say which tests the numbers are for
  return l
end
function DL.Label0()
  local s, on, off = DL.State()
  if s == "off" then return nil end
  if s == "collecting" and next(cfgL().unsent or {}) ~= nil then return "READY" end
  if ((cfgL().shortRun or 0) >= 6 or (cfgL().noMeter or 0) >= 3) and s == "collecting" then return "waiting" end   -- 3.72: the mobs die too fast to measure
  if s == "collecting" and math.min(on, off) >= 8 then return ("%d+%d/30"):format(on, off) end   -- murky result: collecting up to 15 each
  if s == "collecting" then return ("%d+%d/16"):format(math.min(on, 8), math.min(off, 8)) end
  return s == "great" and "READY+" or "READY"
end
local function notifyReady()
  local L = cfgL(); local s, on, off = DL.State()
  if (s ~= "ready" and s ~= "great") or L.notified == s then return end
  L.notified = s
  local sp = L.spell
  local nxt
  if (s == "ready" or s == "great") and DL.Opt("rotate") and L.mode == "alternate" then
    local c = DL.Compare(sp)
    if sp == DL.PLACEBO then
      local mean = math.max((c.m1 + c.m2) / 2, 0.001)
      L.noise = { n1 = c.n1, n2 = c.n2, pct = c.lo and (c.hi - c.lo) / 2 / mean * 100 or nil, call = c.call, lvl = myLevel(), cls = select(2, ns.Pcall(_G.UnitClass, "player")) }
    end
    L.done = L.done or {}
    local b = DL.Build(); L.done[sp] = { lvl = myLevel(), n1 = c.n1, n2 = c.n2, m1 = c.m1, m2 = c.m2, sig = c.sig, call = c.call, p = c.p, lo = c.lo, hi = c.hi, be = c.be, bl = b.band, tp = b.tp, wd = (DL.rowTier or 0) > 0 and DL.rowTier or nil, cls = select(2, ns.Pcall(_G.UnitClass, "player")) }
    L.unsent = L.unsent or {}; L.unsent[sp] = true
    pcall(DL.RecheckRules)
    pcall(DL.AutoAccept)
    nxt = DL.NextSpell(sp)
    if nxt then L.spell, L.flip, L.notified = nxt, nil, nil
    elseif sp ~= DL.PLACEBO then
      -- 5.0.187: nothing left to test. The lab used to stay on the finished spell and keep hiding it on every other fight for no reason. It now parks on the
      -- noise check, which hides nothing; DL.Maintain looks for a new test after every fight (a level-up, a new spell, a retest that came due).
      L.spell, L.flip, L.notified = DL.PLACEBO, nil, nil
      local s2 = DL.State(); if s2 == "ready" or s2 == "great" then L.notified = s2 end   -- an old noise check is already complete: no second "finished" line for it
    end
  end
  ns.Say(("Rotation lab: %s is finished (%d fights on, %d off).%s The lab keeps going and applies clear results by itself."):format(sp == DL.PLACEBO and "the noise check (nothing was hidden, it measures how much damage varies by itself)" or tostring(sp), on, off, nxt and (" Next test: " .. nxt .. ".") or ""))
  -- 4.6.177: the "Rotation lab READY" card is gone. It opened as a bare title bar with nothing in it and asked you to copy a report by hand; the chat line above and the LAB READY icon say the same.
  if ns.BugReport and ns.BugReport.RefreshWarn then pcall(ns.BugReport.RefreshWarn) end
end
local ticker
local function stopTicker() if ticker and ticker.Cancel then pcall(ticker.Cancel, ticker) end ticker = nil end

-- blocked assignment: when both sides have the same number of fights, look at the mob you are about to fight (its level against yours) and give the spell to the side
-- whose mobs have been tougher/easier so far, so the two groups stay alike. nil = no information, use the plain alternation.
-- mana as a percent. The raw numbers can be hidden in a fight, so the game's own percent function is tried next, and a reading taken just
-- before the pull (DL.NoteMana, from target changes out of combat) stands in for the start of a fight.
local lastMana
local function manaNow()
  local ok, a, b = pcall(function() return _G.UnitPower("player", 0), _G.UnitPowerMax("player", 0) end)
  a, b = ok and nnum(a), ok and nnum(b)
  if a and b and b > 0 then return math.floor(a / b * 100 + .5) end
  if type(_G.UnitPowerPercent) == "function" then
    local ok2, v = pcall(_G.UnitPowerPercent, "player", 0)
    v = ok2 and nnum(v) or nil
    if v then if v <= 1 then v = v * 100 end return math.floor(v + .5) end
  end
end
local function manaPct() return manaNow() end
function DL.NoteMana()
  if _G.InCombatLockdown and _G.InCombatLockdown() then return end
  local m = manaNow(); if m then lastMana = m end
end
-- why the lab sits this fight out, or nil: group content and battlegrounds, a mount or flight path, or no control of your character.
-- The fight is still recorded by the recorder; the lab just does not change your rotation or count it as a test.
-- 5.0 dummy safety: a training dummy never dies, never moves and has no level a fair test knows, so a fight on one is tagged `dummy`. It still teaches damage
-- per cast (the spell facts and the tally), but it is never a with/without test, never an observation row, never part of the fight-length or damage-per-second
-- statistics, and never feeds the rollback watch of a lab list. Add a name to ns.db.dummyNames (lower case) for a dummy this does not catch.
function DL.IsDummy(unit)
  unit = unit or "target"
  if not (_G.UnitExists and ns.Pcall(_G.UnitExists, unit)) then return false end
  local nm = _G.UnitName and ns.Pcall(_G.UnitName, unit)
  if type(nm) ~= "string" or (ns.IsSecret and ns.IsSecret(nm)) then return false end
  local l = nm:lower()
  if l:find("dummy", 1, true) or l:find("training target", 1, true) or l:find("practice target", 1, true) then return true end
  local extra = ns.db and ns.db.dummyNames
  if type(extra) == "table" then for k, v in pairs(extra) do local w = type(k) == "string" and k or v; if type(w) == "string" and w ~= "" and l:find(w:lower(), 1, true) then return true end end end
  return false
end
function DL.PauseReason()
  local ok, inst, kind = pcall(function() if _G.IsInInstance then return IsInInstance() end end)
  if ok and inst and (kind == "party" or kind == "raid" or kind == "pvp" or kind == "arena" or kind == "scenario") then return "inside " .. tostring(kind) .. " content" end
  if _G.UnitOnTaxi and ns.Pcall(UnitOnTaxi, "player") == true then return "on a flight path" end
  if _G.IsMounted and ns.Pcall(IsMounted) == true then return "mounted" end
  if _G.HasFullControl and ns.Pcall(HasFullControl) == false then return "not in control of your character" end
  return nil
end

-- ---------- trying spells the rotation has never seen ----------
-- Spells found by SpellWatch (ns.db.unmodeled: learned, no rule). Every other fight the lab shows one of them on its own (NextPress Engine hook, API.lab.try)
-- until it has been cast in 3 fights, then writes down damage per cast and per mana next to your filler spell. It is only a measurement: no rule is changed.
local TRY_SKIP = { "^Create ", "^Summon ", "Armor$", "^Demon ", "Aspect", "Fear", "Banish", "Enslave", "Polymorph", "Sleep", "Hibernate", "Taunt", "Resurrection", "Revive", "Teleport", "Portal", "Ritual", "Eye of Kilrogg", "Detect", "Unending Breath", "Soulstone", "Health Funnel", "Blessing", "Mark of", "Curse of Recklessness", "Curse of Weakness", "Curse of Tongues", "Curse of Exhaustion", "Curse of the Elements", "Curse of Shadow", "Hellfire", "Inferno", "Rain of Fire", "Divine Intervention", "Psychic Scream", "Intimidating Shout", "Howl of Terror", "Blink", "Death Coil" }
local function trySkip(sp) for _, pat in ipairs(TRY_SKIP) do if sp:find(pat) then return true end end return false end
local function fillerSpell()
  local rs = rules()
  for i = #rs, 1, -1 do
    local r = rs[i]
    if r.spell and r.spell ~= "Shoot" and r.spell ~= "@blizzard" then
      local plain = true; for k in pairs(r) do if k ~= "spell" and k ~= "note" and k ~= "off" then plain = false; break end end
      if plain then return r.spell end
    end
  end
end
-- 4.6.8: what a spell does, read from its own tooltip text (true = deals damage, false = no damage in the text, nil = no text to read)
function DL.SpellDamages(sp)
  local sid = ns.SpellWatch and ns.SpellWatch.SpellId and ns.SpellWatch.SpellId(sp)
  if not sid and _G.C_Spell and C_Spell.GetSpellInfo then local i = ns.Pcall(C_Spell.GetSpellInfo, sp); sid = type(i) == "table" and i.spellID or nil end
  if not sid then return nil end
  local d
  if _G.C_Spell and C_Spell.GetSpellDescription then d = ns.Pcall(C_Spell.GetSpellDescription, sid) end
  if type(d) ~= "string" and _G.GetSpellDescription then d = ns.Pcall(_G.GetSpellDescription, sid) end
  if type(d) ~= "string" or d == "" or (_G.issecretvalue and _G.issecretvalue(d)) then return nil end
  d = d:lower()
  for _, junk in ipairs({ "damage taken", "damage done", "damage dealt", "damage reduction", "reduces? [%w%s]-damage", "reduced damage", "absorbs? [%w%s]-damage", "prevents? [%w%s]-damage", "immune to [%w%s]-damage", "increases? [%w%s]-damage", "spell damage", "attack power" }) do d = d:gsub(junk, "") end
  return d:find("damage", 1, true) ~= nil
end
function DL.TrialPick()
  if not (DL.Opt("try") and ns.db and type(ns.db.unmodeled) == "table") then return nil end
  local n = NP(); local A = n and n.API
  local L = cfgL(); L.tried = L.tried or {}
  local lv = myLevel()
  local best, bestLv
  local pool = {}; for sp, at in pairs(ns.db.unmodeled) do pool[sp] = at end
  if ns.LabPeers then for _, h in ipairs(ns.LabPeers.Hints()) do local ty = L.tally and L.tally[h.spell]; if not isAoe(h.spell) and (not ty or (ty.c or 0) < 10) then pool[h.spell] = 1e6 end end end      -- a spell others of your class do a lot with and you have hardly cast: tried first
  for sp, learnedAt in pairs(pool) do
    local t = L.tried[sp]
    if type(sp) == "string" and not trySkip(sp) and (not (A and A.Known) or A.Known(sp)) then
      local ru = ns.db.rankUp and ns.db.rankUp[sp]
      if t and t.done and ((ru and ru ~= t.rankSeen) or (t.lvl or 0) + 8 <= lv) then   -- a new rank was learned (or a long time passed): test again
        L.tried[sp] = { n = 0, c = 0, d = 0, miss = 0, prev = t.per, prevRank = t.rank }; t = L.tried[sp]
      end
      if not (t and t.done) and DL.SpellDamages(sp) == false then   -- its tooltip says it does no damage: nothing to measure, so it never takes a fight
        L.tried[sp] = { n = 0, c = 0, d = 0, miss = 0, done = true, lvl = lv, verdict = "no damage in its tooltip: a buff, heal or utility spell (not tested)" }; t = L.tried[sp]
      end
      if not (t and t.done) and (not t or (t.miss or 0) < 4) then
        local l = tonumber(learnedAt) or 0
        if not best or l > bestLv or (l == bestLv and sp < best) then best, bestLv = sp, l end
      end
    end
  end
  return best
end
-- called with every finished fight record once its damage is known
function DL.TrialRecord(cur)
  local sp = cur and cur.trial; if not sp then return end
  local L = cfgL(); L.tried = L.tried or {}
  local t = L.tried[sp] or { n = 0, c = 0, d = 0, miss = 0 }; L.tried[sp] = t
  local casts = type(cur.cc) == "table" and tonumber(rawget(cur.cc, sp)) or 0
  local dmg = cur.dmg and cur.dmg.spells and tonumber(cur.dmg.spells[sp]) or 0
  if casts > 0 then t.n = t.n + 1; t.c = t.c + casts; t.d = t.d + dmg else t.miss = (t.miss or 0) + 1 end
  if t.n >= 3 or (t.miss or 0) >= 4 then
    t.done, t.lvl = true, myLevel()
    t.rankSeen = ns.db.rankUp and ns.db.rankUp[sp]
    local sid = ns.SpellWatch and ns.SpellWatch.SpellId and ns.SpellWatch.SpellId(sp)
    local okr, rk = false, nil
    if sid and C_Spell and C_Spell.GetSpellSubtext then okr, rk = pcall(C_Spell.GetSpellSubtext, sid) end
    t.rank = okr and type(rk) == "string" and rk ~= "" and rk or nil
    local per = t.c > 0 and t.d / t.c or 0
    local cost = DL.Cost(sp)
    t.per, t.perMana = per, (cost and cost > 0) and per / cost or nil
    local fs = fillerSpell(); local ft = fs and L.tally and L.tally[fs]
    local fper = ft and (ft.c or 0) > 0 and (ft.d or 0) / ft.c or nil
    t.filler, t.fper = fs, fper
    if t.c == 0 then t.verdict = "never cast in 4 trial fights (could not be used, or out of range or mana each time)"
    elseif t.d == 0 then t.verdict = "no damage seen: a buff, heal or utility spell"
    elseif fper and per >= fper * 1.15 then t.verdict = ("%.0f per cast, more than your filler %s (%.0f): worth testing in the rotation"):format(per, fs, fper)
    elseif fper then t.verdict = ("%.0f per cast, not better than your filler %s (%.0f)"):format(per, fs, fper)
    else t.verdict = ("%.0f per cast (no filler number to compare with yet)"):format(per) end
    if t.prev and t.prev > 0 and t.per and t.per > 0 then t.verdict = t.verdict .. (" (%s before: %.0f per cast)"):format(t.prevRank or "previous rank", t.prev) end
    ns.Say(("Rotation lab tried %s%s: %s."):format(sp, t.rank and (" " .. t.rank) or "", t.verdict))
  end
end
function DL.TrialLines()
  local L = cfgL(); local out = {}
  for sp, t in pairs(L.tried or {}) do
    if not DL.KnownHere(sp) then
    elseif t.done then out[#out + 1] = ("  %-22s %s%s"):format(sp, t.verdict or "?", t.perMana and (" (%.1f per mana)"):format(t.perMana) or "")
    else out[#out + 1] = ("  %-22s trying: cast in %d of 3 fights%s"):format(sp, t.n or 0, (t.miss or 0) > 0 and (", missed " .. t.miss) or "") end
  end
  table.sort(out)
  local pick = DL.TrialPick()
  if pick and not (L.tried and L.tried[pick]) then table.insert(out, 1, ("  %-22s next to try (new spell, no rule uses it)"):format(pick)) end
  return out
end
function DL.OnStart(cur)
  local L = cfgL()
  if ns.Recap and ns.Recap.Take then local okB, b = pcall(ns.Recap.Take); DL.base0 = okB and b or ns.Recap.base end      -- the running totals at the pull (the last ones known when the game hides them already)
  if ns.LabTimeline and DL.Available() then pcall(ns.LabTimeline.Begin, cur) end   -- capture v2: every fight gets a cast and debuff timeline, tested or not
  local why = DL.PauseReason()
  if not why and DL.IsDummy() then cur.dummy = true; why = "a training dummy (damage per cast is still learned)" end
  if why then cur.labPaused = why; setSkip(nil); DL.pausedWhy = why; return end   -- nothing is held or hidden, and the fight is not a test
  DL.pausedWhy = nil
  if ns.LabVerify and DL.Opt("verify") and ns.LabVerify.Active() and ns.LabVerify.Pick(cur) then setSkip(nil); pcall(DL.StartHolds); return end   -- a list test fight: the spell tests wait
  -- 3.72: when the last 6 fights all ended in under 3 seconds (a pet or strong spells kill the mob before a test can measure anything), the lab stops hiding
  -- or holding spells, and tries again only every 5th fight. Your rotation is left alone meanwhile; it comes back by itself when a longer fight shows up.
  if (L.noMeter or 0) >= 3 and (L.noMeterSkip or 0) % 6 ~= 5 then   -- 3.73: no damage reading at all: do not hold or hide anything for a test that cannot be measured
    L.noMeterSkip = (L.noMeterSkip or 0) + 1
    cur.labPaused = "the damage meter gives no numbers"; setSkip(nil); DL.pausedWhy = cur.labPaused; return
  end
  if (L.noMeter or 0) >= 3 then L.noMeterSkip = 0 end   -- this one is the retry fight
  if (L.shortRun or 0) >= 6 and (L.shortSkip or 0) % 5 ~= 4 then
    L.shortSkip = (L.shortSkip or 0) + 1
    cur.labPaused = "mobs die in under 3 seconds"; setSkip(nil); DL.pausedWhy = cur.labPaused; return
  end
  L.shortSkip = 0
  cur.m0 = manaPct() or lastMana
  pcall(DL.ApplyRules)
  if ns.LabFacts and ns.LabFacts.EraBegin then pcall(ns.LabFacts.EraBegin) end   -- Classic Era only: the combat log is read from here to the end of the fight
  stopTicker(); DL.Sample(cur)
  if _G.C_Timer and C_Timer.NewTicker and cur then ticker = C_Timer.NewTicker(1, function() DL.Sample(cur) end, 600) end
  if DL.On() then   -- a spell the rotation has never used: every other fight it is shown on its own, to measure it (no A/B arm is recorded for that fight)
    local tp = DL.TrialPick()
    if tp then
      L.trialFlip = not L.trialFlip
      if L.trialFlip then setLab({ try = tp, tryRule = { spell = tp, combat = true }, cast = 0 }); cur.trial = tp; pcall(DL.StartHolds); return end
    end
  end
  if L.mode and L.spell and not DL.Resolve(L.spell) then   -- respec or another character: the old spell is gone
    local nx = DL.NextSpell(nil) or DL.DefaultSpell()
    if nx then L.spell, L.flip, L.notified = nx, nil, nil end
  end
  if L.mode and L.spell and L.spell ~= DL.PLACEBO and DL.Opt("smart") and ns.LabSmart and not ns.LabSmart.Testable(L.spell, 15) then   -- a test already running that fights cannot decide (it asked for 34 more fights): stop hiding the spell, move on, answer it from damage per cast
    L.spell, L.flip, L.notified = DL.NextSpell(L.spell), nil, nil
  end
  if not (L.spell and (L.mode == "alternate" or L.mode == "off")) then setSkip(nil); pcall(DL.StartHolds); return end
  local skip
  if L.mode == "off" then skip = true
  else
    -- 4.6.121: seeded random blocks of two (one fight with, one without, in random order). The assignment never depends on how earlier fights turned out,
    -- so mana, cooldowns and which mobs were pulled cannot line up with one side; fights that are not counted no longer shift the sequence.
    L.blk = L.blk or {}
    local bk = L.blk
    if bk.spell ~= L.spell or not bk.q or #bk.q == 0 then
      local a = (DL.Rand() < 0.5); bk.spell = L.spell; bk.q = { a, not a }
    end
    skip = table.remove(bk.q, 1); L.flip = skip
    -- fights that are not counted (too short, wrong mobs) can leave one side behind: when the counted fights differ by 2 or more, the next one goes to the short side (this looks only at how many, never at how they turned out)
    do local on, off = 0, 0; for _, r in ipairs(DL.Rows(L.spell)) do if r.on then on = on + 1 else off = off + 1 end end
      if math.abs(on - off) >= 2 then skip = (on > off); L.flip = skip end end
  end
  local ox, oy = DL.OrderParse(L.spell)
  if ox then setLab({ hold = skip and ox or oy, holdUntil = (_G.GetTime and _G.GetTime() or 0) + DL.HOLD })   -- order test: the other spell waits a few seconds, so this one goes first
  else   -- the "on" fight lifts an accepted "leave it out" rule for this one spell, so the lab can really retest it
    if skip and L.spell ~= DL.PLACEBO then setSkip(L.spell) elseif L.spell ~= DL.PLACEBO then setLab({ on = L.spell }) else setSkip(nil) end
  end   -- the noise check only labels fights: nothing is ever hidden
  cur.variant = L.spell .. (skip and " off" or " on"); cur.arm = skip and "off" or "on"
  DL.now = { spell = L.spell, skip = skip and true or false }
  pcall(DL.StartHolds)
end
-- lifetime tally per spell (damage and casts over every measured fight, any spell, items included): this is how the whole spellbook gets looked at
function DL.Tally(cur)
  local L = cfgL(); L.tally = L.tally or {}
  local n = 0; for _ in pairs(L.tally) do n = n + 1 end
  local lv = myLevel()
  local wandCls = ns.LabFacts and ns.LabFacts.WandClass and ns.LabFacts.WandClass()
  for nm, amt in pairs(cur.dmg and cur.dmg.spells or {}) do
    -- a dummy fight: auto attacks are left out (they are the per-fight background damage of the fight profile, and a dummy fight has no real length)
    local bg = cur.dummy and (nm == "Attack" or (nm == "Auto Shot" and not wandCls))
    if type(nm) == "string" and type(amt) == "number" and not bg and (L.tally[nm] or n < 120) then
      local t = L.tally[nm] or { d = 0, c = 0, f = 0 }; L.tally[nm] = t
      t.d = t.d + amt; t.f = t.f + 1; t.lv = lv
    end
  end
  for nm, c in pairs(cur.cc or {}) do
    if type(nm) == "string" and type(c) == "number" and (L.tally[nm] or n < 120) then
      local t = L.tally[nm] or { d = 0, c = 0, f = 0 }; L.tally[nm] = t
      t.c = t.c + c; t.lv = lv
    end
  end
end
-- how often the lab spell was really cast this fight (nil when not known)
function DL.CastsOf(cur, variant)
  local sp = type(variant) == "string" and variant:gsub(" o[nf]+$", "") or nil
  do   -- order test: 1 when the first spell was cast first, 0 when the second was, nil when one of them was never cast
    local ox, oy = DL.OrderParse(sp)
    if ox then local fx, fy = cur and cur.fc and cur.fc[ox], cur and cur.fc and cur.fc[oy]; if fx and fy then return fx < fy and 1 or 0 end return nil end
  end
  if not (sp and cur and type(cur.cc) == "table") then return nil end
  return tonumber(rawget(cur.cc, sp)) or 0
end
function DL.Fill(cur)
  local Rc = ns.Recap
  if not (cur and Rc and Rc.MeterRead) then return end
  local ok, got = pcall(Rc.MeterRead, { dur = cur.dur, base = cur.base })
  -- the exact before and after count wins over the game's fight, which can hold two of your fights in one; the length stays the game's where it has one
  if ok and type(got) == "table" and got.from ~= "before/after" and cur.base and Rc.Take then
    local okT, now = pcall(Rc.Take); local x = okT and now and Rc.Since(cur.base, now)
    if x and x.done > 0 and x.done < got.done and next(x.spells) then got.done, got.spells, got.from = x.done, x.spells, "before/after" end
  end
  do local L = cfgL(); L.mt = L.mt or { ok = 0, ba = 0, no = 0 }; local m = L.mt
    if not (ok and type(got) == "table" and (got.done or 0) > 0) then if (tonumber(cur.dur) or 0) >= 5 then m.no = m.no + 1 end elseif got.from == "before/after" then m.ba = m.ba + 1 else m.ok = m.ok + 1 end end
  if ns.LabPeers then pcall(ns.LabPeers.After) end
  if not (ok and type(got) == "table" and type(got.done) == "number" and got.done > 0) and ns.LabFacts and ns.LabFacts.EraEnd then
    local eg = ns.LabFacts.EraEnd(cur.dur); if eg then ok, got = true, eg end
  end
  if not (ok and type(got) == "table" and type(got.done) == "number" and got.done > 0) then
    local hl = DL.HealthLost(cur)
    if hl > 0 then ok, got = true, { done = hl, dur = cur.dur, spells = {}, from = "mobhealth" } end
  end
  pcall(DL.NoteRead, cur, ok and got or nil)
  if ok and type(got) == "table" and type(got.done) == "number" and got.done > 0 then
    cur.dmg = { done = got.done, dur = got.dur or cur.dur, spells = got.spells or {}, from = got.from }
    if not cur.dummy and DL.IsDummy() then cur.dummy = true end   -- targeted after the pull
    if not cur.dummy then pcall(DL.ObsRecord, cur, cur.dmg) end
    if cur.trial and not cur.dummy then pcall(DL.TrialRecord, cur) end
    if cur.dummy then   -- no list test, no rollback watch
    elseif cur.varm and ns.LabVerify then pcall(ns.LabVerify.Record, cur, cur.dmg)
    elseif not cur.labPaused and ns.LabVersions and cur.dmg.dur then pcall(ns.LabVersions.OnFight, cur.dmg.done, cur.dmg.dur, DL.LevelDiff(cur), cur.gp) end
    if ns.LabFacts and ns.LabFacts.Record then pcall(ns.LabFacts.Record, cur) end
    if ns.LabSession then pcall(ns.LabSession.After) end
    do local okT, eT = pcall(DL.Tally, cur); cfgL().tallyErr = (not okT) and tostring(eT):sub(1, 160) or nil end
    if ns.LabTimeline then pcall(ns.LabTimeline.Store, cur) end
    pcall(DL.Maintain)
    if cur.variant and not cur.varm then
      local L = cfgL(); L.log = L.log or {}
      L.rev = (L.rev or 0) + 1; L.log[#L.log + 1] = { cls = select(2, ns.Pcall(_G.UnitClass, "player")), v = cur.variant, pk0 = cur.pk0, arm = cur.arm, mb = (got and got.from) or nil, done = got.done, dur = cur.dmg.dur, c = DL.CastsOf(cur, cur.variant), lv = DL.LevelDiff(cur), pk = cur.pk, gp = cur.gp, m0 = cur.m0, m1 = cur.m1, w = DL.WandCasts(cur), th = cur.bth or DL.Build().th, bl = cur.bband or DL.Build().band, il = DL.Build().il, dummy = cur.dummy or nil }
      while #L.log > 300 do table.remove(L.log, 1) end
      cur.logged = true
      notifyReady()
      if ns.BugReport and ns.BugReport.RefreshWarn then pcall(ns.BugReport.RefreshWarn) end
    end
  end
end
-- 3.73: the lab could not read damage for a fight that lasted long enough to measure: say so (do not blame short fights)
function DL.NoteRead(cur, got)
  local L = cfgL(); local d = tonumber(cur and cur.dur)
  if type(got) == "table" and type(got.done) == "number" and got.done > 0 then L.noMeter = 0; return end
  if d and d >= 8 then L.noMeter = (L.noMeter or 0) + 1; L.noMeterDur = d; if L.noMeter >= 3 then pcall(DL.AskMeter) end end
end
-- 3.74: ask (never silently) to switch the game's damage meter on; one click does it. Asked once per session.
function DL.AskMeter()
  if DL.askedMeter or DL.MeterCVar() ~= "0" then return false end
  -- 4.6.155: EllesmereUI's meter switches the game's setting OFF itself at every login and reads the same feed with it off (its source says the feed still works), so
  -- asking would only be undone at the next login. Do not ask; the lab report says what the feed returns instead.
  local om = DL.OtherMeter(); if om and om:find("Ellesmere") then DL.askedMeter = true; return false end
  if not (_G.StaticPopupDialogs and _G.StaticPopup_Show and _G.SetCVar) then return false end
  if _G.InCombatLockdown and _G.InCombatLockdown() then return false end
  DL.askedMeter = true
  local other = DL.OtherMeter()
  local extra = other and ("\n\nYou use " .. other .. " for your meter. That is fine: the lab only needs the game's number feed, not its window. Mentor can keep the game's own meter window hidden (Rotation lab options).") or "\n\nThe lab only needs the game's number feed; any meter addon you use keeps working."
  StaticPopupDialogs["MENTOR_METER_ON"] = { text = "Azeroth Mentor: the Rotation Lab reads the game's Damage Meter setting, and it is switched OFF." .. extra .. "\n\nTurn it on now? (You can undo it in Esc > Options > Gameplay > Advanced Options.)", button1 = "Turn it on", button2 = "Not now", timeout = 0, whileDead = 1, hideOnEscape = 1,
    OnAccept = function() pcall(_G.SetCVar, "damageMeterEnabled", "1"); local L = cfgL(); L.noMeter = 0; if C_Timer then C_Timer.After(1, function() pcall(DL.HideBliz) end) end; if ns.Say then pcall(ns.Say, "Damage Meter is on. The lab will measure your next fights.") end end }
  pcall(_G.StaticPopup_Show, "MENTOR_METER_ON")
  return true
end
-- 4.6.152: another damage meter addon the player uses (the lab never needs the game's meter WINDOW, only its numbers)
function DL.OtherMeter()
  local AO = _G.C_AddOns
  local num = AO and AO.GetNumAddOns and AO.GetNumAddOns() or (_G.GetNumAddOns and _G.GetNumAddOns()) or 0
  if type(num) ~= "number" then return nil end
  for i = 1, num do
    local name = AO and AO.GetAddOnInfo and AO.GetAddOnInfo(i) or (_G.GetAddOnInfo and _G.GetAddOnInfo(i))
    if type(name) == "string" and (name:find("^Details") or name:find("^Skada") or name:find("^Recount") or name:find("^Numeric") or (name:find("^Ellesmere") and name:find("Meter"))) then
      local on = AO and AO.IsAddOnLoaded and AO.IsAddOnLoaded(name) or (_G.IsAddOnLoaded and _G.IsAddOnLoaded(name))
      if on then return (name:gsub("^EllesmereUI", "EllesmereUI ")) end
    end
  end
  return nil
end
-- keep the game's own meter window invisible (alpha only: nothing is disabled) when another meter is used and the player left this on
function DL.HideBliz()
  if not DL.Opt("hideBliz") or DL.MeterCVar() ~= "1" then return end
  local m = _G.DamageMeter; if not (m and m.SetAlpha) then return end
  if not DL.OtherMeter() then return end
  m:SetAlpha(0)
  if not DL.blizHooked and m.HookScript then DL.blizHooked = true; m:HookScript("OnShow", function(s) if DL.Opt("hideBliz") and DL.OtherMeter() then s:SetAlpha(0) end end) end
end
-- 4.6.155: what the number feed itself says right now (for the lab report when no numbers come in)
function DL.FeedDiag()
  local M = _G.C_DamageMeter
  if not M then return "C_DamageMeter missing" end
  local out = {}
  if M.IsDamageMeterAvailable then local ok, a, why = pcall(M.IsDamageMeterAvailable); out[#out + 1] = "available=" .. tostring(ok and a) .. (why and (" (" .. tostring(why) .. ")") or "") end
  if M.GetAvailableCombatSessions then local ok, l = pcall(M.GetAvailableCombatSessions); out[#out + 1] = "sessions=" .. (ok and type(l) == "table" and #l or "?") end
  local ST, MT = _G.Enum and Enum.DamageMeterSessionType, _G.Enum and Enum.DamageMeterType
  if ST and MT and M.GetCombatSessionFromType then
    for _, p in ipairs({ { "current", ST.Current }, { "overall", ST.Overall } }) do
      if p[2] ~= nil then
        local ok, sx = pcall(M.GetCombatSessionFromType, p[2], MT.DamageDone)
        local n = ok and type(sx) == "table" and type(sx.combatSources) == "table" and #sx.combatSources or "none"
        out[#out + 1] = p[1] .. " sources=" .. tostring(n)
      end
    end
  end
  out[#out + 1] = "other meter=" .. tostring(DL.OtherMeter())
  return table.concat(out, ", ")
end
function DL.MeterCVar()
  local v = _G.GetCVar and ns.Pcall(_G.GetCVar, "damageMeterEnabled")
  return v
end
-- 3.78: a freely played fight (nothing held by the lab) becomes one short row per rotation spell: cast it ("on") or not ("off"),
-- and per damage-over-time pair, which one came first. Same row shape as a lab fight, so the same comparison and fairness rules apply.
function DL.ObsRecord(cur, got)
  if not (cur and got and DL.Opt("player")) or cur.trial then return end
  -- 3.92: fights the lab itself is testing teach it too, about every OTHER spell (the one held back is already in the lab's own row)
  local tested = cur.variant and (cur.variant:gsub(" o[nf]+$", "")) or nil
  if type(cur.cc) ~= "table" or (cur.casts or 0) < 3 then return end
  local L = cfgL(); L.obs = L.obs or {}
  local cls = select(2, ns.Pcall(_G.UnitClass, "player"))
  local lv, bd = DL.LevelDiff(cur), DL.Build()
  local function put(v)
    local c = DL.CastsOf(cur, v:gsub(" o[nf]+$", ""))
    if c == nil then return end
    L.rev = (L.rev or 0) + 1; L.obs[#L.obs + 1] = { cls = cls, v = v, done = got.done, dur = got.dur or cur.dur, c = c, lv = lv, pk = cur.pk, gp = cur.gp, m0 = cur.m0, m1 = cur.m1, w = DL.WandCasts(cur), th = cur.bth or bd.th, bl = cur.bband or bd.band, il = bd.il, obs = true }
  end
  for _, sp in ipairs(DL.Candidates()) do if sp ~= tested then put(sp .. ((tonumber(rawget(cur.cc, sp)) or 0) > 0 and " on" or " off")) end end
  for _, key in ipairs(DL.OrderPairs()) do
    local ox, oy = DL.OrderParse(key)
    if key == tested then ox = nil end
    local fx, fy = cur.fc and ox and cur.fc[ox], cur.fc and oy and cur.fc[oy]
    if fx and fy then
      L.rev = (L.rev or 0) + 1; L.obs[#L.obs + 1] = { cls = cls, v = key .. (fx < fy and " on" or " off"), done = got.done, dur = got.dur or cur.dur, c = fx < fy and 1 or 0, lv = lv, pk = cur.pk, gp = cur.gp, m0 = cur.m0, m1 = cur.m1, w = DL.WandCasts(cur), th = cur.bth or bd.th, bl = cur.bband or bd.band, il = bd.il, obs = true }
    end
  end
  while #L.obs > 800 do table.remove(L.obs, 1) end
end
function DL.OnEnd(cur)
  if cur and ns.Recap then cur.base = DL.base0 or ns.Recap.base; DL.base0 = nil
    if _G.C_Timer then _G.C_Timer.After(1.7, function() if not (_G.InCombatLockdown and _G.InCombatLockdown()) then pcall(ns.Recap.SetBase) end end) end end
  stopTicker(); DL.Sample(cur)
  if ns.LabTimeline then pcall(ns.LabTimeline.End, cur) end
  do
    local L = cfgL(); local d = cur and tonumber(cur.dur)
    if d and (not cur.labPaused or cur.labPaused == "mobs die in under 3 seconds") then
      if d < 3 then L.shortRun = (L.shortRun or 0) + 1; L.shortAll = (L.shortAll or 0) + 1 else L.shortRun = 0 end
    end
  end
  if cur then
    cur.m1 = manaPct()
    if not cur.m1 and _G.C_Timer then C_Timer.After(1, function() local m = manaNow(); if m and not cur.m1 then cur.m1 = m end end) end   -- the lock on the numbers can outlast the end event by a moment
  end
  DL.NoteMana()
  DL.now = nil
  setSkip(nil)   -- between fights the icon is back to normal
  if ns.LabVerify then pcall(ns.LabVerify.Clear); pcall(ns.LabVerify.After) end
  if cur and (cur.casts or 0) > 0 and DL.Available() then   -- 3.78: paused fights are free play: they still teach the lab
    if _G.C_Timer then _G.C_Timer.After(1.5, function() DL.Fill(cur) end) else DL.Fill(cur) end
  end
end

-- ---------- reading it back ----------
local function fmt(n) n = tonumber(n) or 0; if n >= 10000 then return ("%.1fk"):format(n / 1000) end return ("%d"):format(math.floor(n + .5)) end
local function sortedSpells(sp)
  local t = {}
  for nm, amt in pairs(sp or {}) do t[#t + 1] = { nm, amt } end
  table.sort(t, function(a, b) return a[2] > b[2] end)
  return t
end
function DL.FightLine(f)
  local d = f and f.dmg
  if not d then return nil end
  local dur = (d.dur and d.dur > 0) and d.dur or f.dur or 0
  local parts = {}
  for i, e in ipairs(sortedSpells(d.spells)) do
    if i > 5 then break end
    local c = f.cc and f.cc[e[1]] or 0
    parts[#parts + 1] = c > 0 and ("%s %s (%d cast%s, %s each)"):format(e[1], fmt(e[2]), c, c == 1 and "" or "s", fmt(e[2] / c)) or ("%s %s"):format(e[1], fmt(e[2]))
  end
  return ("  damage %s in %.0fs = %.1f per second%s   %s"):format(fmt(d.done), dur, dur > 0 and d.done / dur or 0, f.variant and ("   [" .. f.variant .. "]") or "", table.concat(parts, ", "))
end

local function stats(list)
  local n = #list; if n == 0 then return 0, 0, 0 end
  local m = 0; for _, v in ipairs(list) do m = m + v end; m = m / n
  local ss = 0; for _, v in ipairs(list) do ss = ss + (v - m) ^ 2 end
  return n, m, n > 1 and math.sqrt(ss / (n - 1)) or 0
end
-- ---------- statistics (3.12) ----------
-- Welch's t for the plain gap, then a regression that takes out the fight length, the level gap and the pack size, so a long fight or a tougher mob
-- does not pass for "the spell helped". Gives a 95% range for the gain, an effect size, a call, and (with enough fights) the fight length where a spell starts to pay.
local TCRIT = { 12.71, 4.30, 3.18, 2.78, 2.57, 2.45, 2.36, 2.31, 2.26, 2.23, 2.20, 2.18, 2.16, 2.14, 2.13, 2.12, 2.11, 2.10, 2.09, 2.09, 2.08, 2.07, 2.07, 2.06, 2.06, 2.06, 2.05, 2.05, 2.05, 2.04 }
function DL.TCrit(df) df = math.floor(tonumber(df) or 1); if df < 1 then return 12.71 end if df <= 30 then return TCRIT[df] end if df <= 60 then return 2.00 end if df <= 120 then return 1.98 end return 1.96 end
-- least squares: X is a list of rows (each a list of numbers), y a list. Returns beta list and the standard error list, or nil when the columns are not independent.
function DL.OLS(X, y)
  local n = #X; local p = n > 0 and #X[1] or 0
  if p == 0 or n <= p then return nil end
  local A = {}
  for i = 1, p do A[i] = {}; for j = 1, p do local sum = 0; for r = 1, n do sum = sum + X[r][i] * X[r][j] end A[i][j] = sum end; for j = 1, p do A[i][p + j] = (i == j) and 1 or 0 end end
  for c = 1, p do   -- Gauss-Jordan with a pivot row swap
    local piv = c; for r = c + 1, p do if math.abs(A[r][c]) > math.abs(A[piv][c]) then piv = r end end
    if math.abs(A[piv][c]) < 1e-9 then return nil end
    A[c], A[piv] = A[piv], A[c]
    local d = A[c][c]; for j = 1, 2 * p do A[c][j] = A[c][j] / d end
    for r = 1, p do if r ~= c then local f = A[r][c]; if f ~= 0 then for j = 1, 2 * p do A[r][j] = A[r][j] - f * A[c][j] end end end end
  end
  local beta = {}
  for i = 1, p do local sum = 0; for r = 1, n do local xy = 0; for j = 1, p do xy = xy + A[i][p + j] * X[r][j] end sum = sum + xy * y[r] end beta[i] = sum end
  local sse = 0; for r = 1, n do local fit = 0; for j = 1, p do fit = fit + beta[j] * X[r][j] end sse = sse + (y[r] - fit) ^ 2 end
  local sig2 = sse / (n - p)
  local se = {}; for i = 1, p do se[i] = math.sqrt(math.max(sig2 * A[i][p + i], 0)) end
  return beta, se, n - p
end
local function varies(col) local lo, hi = col[1], col[1]; for _, v in ipairs(col) do if v < lo then lo = v end if v > hi then hi = v end end return hi - lo > 1e-9 end
-- build the regression columns (on, then fight length centred, level gap, pack size, and on*length when asked)
-- 4.6.121: only things known BEFORE the fight can adjust the comparison: the level gap, the pack at the pull, the mana you started with, order drift.
-- Fight length is NOT used: a spell that adds damage shortens the fight, so adjusting for it hides part of the real effect.
local function design(rows)
  local cols, names = {}, {}
  local function add(nm, fn) local c, any = {}, false; for i, r in ipairs(rows) do c[i] = fn(r); if c[i] ~= c[1] then any = true end end if any then cols[#cols + 1] = c; names[#names + 1] = nm end end
  add("on", function(r) return r.on and 1 or 0 end)
  add("lvd", function(r) return r.lvd or 0 end)
  add("pk", function(r) return (r.pk or 1) - 1 end)
  add("m0", function(r) return (r.m0 or 100) / 100 end)
  if #rows >= 12 then local mo = 0; for _, r in ipairs(rows) do mo = mo + (r.ord or 0) end mo = mo / #rows; add("ord", function(r) return (r.ord or 0) - mo end) end
  local X = {}
  for i = 1, #rows do local row = { 1 }; for j = 1, #cols do row[j + 1] = cols[j][i] end X[i] = row end
  local idx = {}; for j, nm in ipairs(names) do idx[nm] = j + 1 end
  return X, idx
end
-- compare one spell's on and off fights. Fields kept from before: n1 m1 n2 m2 diff sig. New: lo hi (95% range of the gain), d (effect size), call, adj, df, be (break-even seconds), t
local function median(t) local c = {}; for i, v in ipairs(t) do c[i] = v end table.sort(c); local n = #c; if n == 0 then return 0 end return n % 2 == 1 and c[(n + 1) / 2] or (c[n / 2] + c[n / 2 + 1]) / 2 end
-- drop freak fights (a trinket proc storm, the pet pulling a second pack): more than 3.5 robust deviations from the median of their own side; never more than 15%
function DL.Trim(rows)
  local by = { {}, {} }
  for _, r in ipairs(rows) do local g = by[r.on and 1 or 2]; g[#g + 1] = r.dps end
  if #by[1] < 10 or #by[2] < 10 then return rows, 0 end
  local lim = {}
  for k = 1, 2 do
    local m = median(by[k]); local dev = {}; for i, v in ipairs(by[k]) do dev[i] = math.abs(v - m) end
    local mad = median(dev) * 1.4826; lim[k] = { m, mad }
  end
  local keep, drop = {}, 0
  for _, r in ipairs(rows) do
    local l = lim[r.on and 1 or 2]
    if l[2] > 0 and math.abs(r.dps - l[1]) > 3.5 * l[2] then drop = drop + 1 else keep[#keep + 1] = r end
  end
  if drop > math.floor(#rows * 0.15) then return rows, 0 end
  return keep, drop
end
-- 4.6.121: looks at 8, 12 and 15+ fights per side use stricter limits than a single final test (an O'Brien-Fleming-like shape), so peeking does not inflate false positives
function DL.SeqCrit(n) if n < 8 then return 99 elseif n < 12 then return 3.3 elseif n < 15 then return 2.8 end return 2.4 end
local function normCdf(z) -- Abramowitz-Stegun 7.1.26 via erf
  local x = math.abs(z) / math.sqrt(2); local t = 1 / (1 + 0.3275911 * x)
  local y = 1 - (((((1.061405429 * t - 1.453152027) * t) + 1.421413741) * t - 0.284496736) * t + 0.254829592) * t * math.exp(-x * x)
  return z >= 0 and (1 + y) / 2 or (1 - y) / 2
end
function DL.PValue(t) return 2 * (1 - normCdf(math.abs(t or 0))) end
local compareMemo = {}
function DL.Compare(spell, grp)
  local L = cfgL()
  local ver = tostring(L.rev or 0) .. ":" .. #(L.log or {}) .. ":" .. tostring(DL.Build().th) .. ":" .. tostring(DL.Opt("fair"))
  if compareMemo.ver ~= ver then compareMemo = { ver = ver } end
  local k = tostring(spell) .. "|" .. tostring(grp or DL.Ctx())
  if compareMemo[k] then return compareMemo[k] end
  local out = DL.Compare1(spell, grp); compareMemo[k] = out; return out
end
function DL.Compare1(spell, grp)
  local L = cfgL()
  local rows, trimmed = DL.Trim(DL.Rows(spell, false, grp))
  local on, off = {}, {}
  for _, r in ipairs(rows) do local grp = r.on and on or off; grp[#grp + 1] = r.dps end
  local n1, m1, s1 = stats(on); local n2, m2, s2 = stats(off)
  local diff = m1 - m2
  local se = math.sqrt(s1 ^ 2 / math.max(n1, 1) + s2 ^ 2 / math.max(n2, 1))
  local out = { n1 = n1, m1 = m1, n2 = n2, m2 = m2, diff = diff, se = se, call = "few", sig = false, trimmed = trimmed }
  if n1 < 8 or n2 < 8 then return out end   -- 4.6.121: 8 each at the first look; there is no 5-each early stop any more
  local df = (se > 0) and ((s1 ^ 2 / n1 + s2 ^ 2 / n2) ^ 2 / ((s1 ^ 2 / n1) ^ 2 / (n1 - 1) + (s2 ^ 2 / n2) ^ 2 / (n2 - 1))) or (n1 + n2 - 2)
  local est, sem = diff, se
  -- adjusted gain: pre-treatment covariates only, on the log scale (damage is heavy-tailed and effects are ratios), converted back to damage per second
  local y = {}; for i, r in ipairs(rows) do y[i] = math.log(math.max(r.dps, 0.01)) end
  local X, idx = design(rows)
  local beta, bse, bdf = DL.OLS(X, y)
  if beta and idx.on and bdf and bdf >= 5 then
    local ref = math.max(m2, 0.001)
    est, sem, df = ref * (math.exp(beta[idx.on]) - 1), ref * bse[idx.on] * math.exp(beta[idx.on]), bdf; out.adj = true
    if idx.ord and bse[idx.ord] > 0 then out.drift = beta[idx.ord] / bse[idx.ord] end   -- |t| above 2.5: your damage changed during the test for some other reason
  end
  local tc = math.max(DL.TCrit(df), DL.SeqCrit(math.min(n1, n2)))   -- the sequential limit is never looser than the plain 95% range
  out.est, out.df, out.lo, out.hi = est, df, est - tc * sem, est + tc * sem
  out.t = sem > 0 and est / sem or 0
  out.p = DL.PValue(out.t)
  out.cs1, out.cs2 = 0, 0   -- compliance: how many fights the spell was really cast in each arm
  do local c1, c2, k1, k2 = 0, 0, 0, 0; for _, r in ipairs(rows) do if r.cs ~= nil then if r.on then k1 = k1 + 1; if r.cs > 0 then c1 = c1 + 1 end else k2 = k2 + 1; if r.cs > 0 then c2 = c2 + 1 end end end end
    out.cs1 = k1 > 0 and c1 / k1 or nil; out.cs2 = k2 > 0 and c2 / k2 or nil end
  local pooled = math.sqrt(((n1 - 1) * s1 ^ 2 + (n2 - 1) * s2 ^ 2) / math.max(n1 + n2 - 2, 1))
  out.d = pooled > 0 and diff / pooled or 0
  local mean = math.max((m1 + m2) / 2, 0.001)
  -- "same" needs a real equivalence: the whole range inside a practical margin (2% of the mean, or what the noise check says we can see)
  local margin = 0.02 * mean
  do local nz = L.noise; if nz and nz.pct and nz.cls == select(2, ns.Pcall(_G.UnitClass, "player")) then margin = math.max(margin, 0.5 * nz.pct / 100 * mean) end end
  margin = math.min(margin, 0.06 * mean)
  if out.lo > 0 then out.call = "better" elseif out.hi < 0 then out.call = "worse"
  elseif out.lo > -margin and out.hi < margin then out.call = "same"
  else out.call = "unclear" end
  out.sig = (out.call == "better" or out.call == "worse")
  out.early = out.sig and math.min(n1, n2) < 15
  -- how many more fights to decide
  do
    local sd = pooled; local target = math.max(math.abs(est), margin)
    local per = (sd > 0 and target > 0) and math.ceil(2 * (tc * sd / target) ^ 2) or 15
    per = math.min(math.max(per, 8), 30)
    out.need = math.max(0, per - math.min(n1, n2)) * 2
  end
  return out
end
function DL.LabVerdict()
  local L = cfgL(); if not L.spell then return nil end
  local on, off = {}, {}
  for _, r in ipairs(DL.Rows(L.spell)) do local grp = r.on and on or off; grp[#grp + 1] = r.dps end
  local n1, m1, s1 = stats(on); local n2, m2, s2 = stats(off)
  local out = { ("  %s ON : %d fights, average %.1f damage per second"):format(L.spell, n1, m1), ("  %s OFF: %d fights, average %.1f damage per second"):format(L.spell, n2, m2) }
  if DL.Compare(L.spell).call == "few" then
    out[#out + 1] = ("  Not enough fights yet (%d on, %d off). 8 each is the minimum, 15 each is better. Fight the same kind of mobs for a fair test."):format(n1, n2)
  else
    local c = DL.Compare(L.spell)
    if L.spell == DL.PLACEBO then
      local mean = math.max((m1 + m2) / 2, 0.001)
      out[#out + 1] = ("  NOISE CHECK: with nothing changed, the two sides differ by %+.1f damage per second (95%% range %s). Real gains smaller than about %.0f%% can not be seen."):format(c.est or c.diff, c.lo and ("%+.1f to %+.1f"):format(c.lo, c.hi) or "?", c.lo and (c.hi - c.lo) / 2 / mean * 100 or 0)
      if c.sig then out[#out + 1] = "  WARNING: the lab saw a difference where there is none. Something other than the spell is moving the numbers; results are not trustworthy until that is found." end
      return out
    end
    local base = math.max(m1, m2, 0.001)
    local rng = c.lo and ("%+.1f to %+.1f"):format(c.lo, c.hi) or "?"
    if c.call == "better" or c.call == "worse" then
      local ox, oy = DL.OrderParse(L.spell); local tag = ox and ("casting %s before %s"):format(ox, oy) or ("with " .. L.spell)
      out[#out + 1] = ("  RESULT: %s you do %.0f%% %s damage per second. 95%% range of the gain: %s per second%s. Effect size %.2f. This is probably real."):format(tag, math.abs(c.est or c.diff) / base * 100, c.call == "better" and "MORE" or "LESS", rng, c.adj and " (fight length, mob level and pack size taken out)" or "", c.d or 0)
    elseif c.call == "same" then
      out[#out + 1] = ("  RESULT: no difference that matters (95%% range %s per second, tight around zero). Safe to treat it as a free choice."):format(rng)
    else
      out[#out + 1] = ("  RESULT: not decided yet (95%% range %s per second still includes zero and is wide). The lab keeps going to 15 fights each."):format(rng)
    end
    if c.be then out[#out + 1] = ("  Fight length: the gain turns %s at about %.0f seconds. %s"):format(c.beUp and "positive" or "negative", c.be, c.beUp and ("Use it on fights longer than that; skip it on short ones.") or "Use it on fights shorter than that.") end
    if (c.trimmed or 0) > 0 then out[#out + 1] = ("  %d freak fight(s) were left out (far from the rest of their side)."):format(c.trimmed) end
    if c.drift and math.abs(c.drift) > 2.5 then out[#out + 1] = "  WARNING: your damage kept moving up or down during this test (new gear, talents or level?). The result already accounts for it, but treat it with care." end
    if c.need and c.need > 0 and c.call == "unclear" then out[#out + 1] = ("  About %d more fights should decide it."):format(c.need) end
  end
  return out
end


-- what the next fight will be (does not change anything)
function DL.NextSkip()
  local L = cfgL()
  if L.mode == "off" then return true end
  local on, off = 0, 0
  for _, r in ipairs(DL.Rows(L.spell, false, DL.Ctx())) do if r.on then on = on + 1 else off = off + 1 end end
  if on == off then return not L.flip end
  return on > off
end
-- lines for the tooltip on the bug and reload icons: what the lab is testing right now
function DL.StatusLines()
  local L = cfgL()
  local out = {}
  if not DL.Available() then return { "Rotation lab: coming soon on this game version." } end
  if not (L.spell and (L.mode == "alternate" or L.mode == "off")) then
    return { "Rotation lab: not running. " .. DL.OffReason() }
  end
  if DL.pausedWhy then out[#out + 1] = "Rotation lab paused for the last fight: " .. DL.pausedWhy .. ". Those fights are recorded but not counted as tests." end
  do local Th = ns.LabTheory; if Th and Th.Mismatches then local okm, mm = pcall(Th.Mismatches); if okm and type(mm) == "table" then for _, x in ipairs(mm) do out[#out + 1] = x.text end end end end
  local s, on, off = DL.State()
  out[#out + 1] = ("Rotation lab testing: %s"):format(tostring(L.spell))
  if DL.now and DL.now.spell == L.spell then
    out[#out + 1] = DL.now.skip and ("This fight: do NOT use %s (Mentor hides it)."):format(L.spell) or ("This fight: use %s as normal."):format(L.spell)
  else
    out[#out + 1] = DL.NextSkip() and ("Next fight: %s is hidden (leave it alone)."):format(L.spell) or ("Next fight: use %s as normal."):format(L.spell)
  end
  out[#out + 1] = ("Fights: %d with, %d without (8 of each finishes the test)."):format(on, off)
  do
    local sk = DL.skipped or {}
    local why = {}
    if (sk.short or 0) > 0 then why[#why + 1] = ("%d too short (under 3 seconds or no damage seen)"):format(sk.short) end
    if (sk.lv or 0) > 0 then why[#why + 1] = ("%d with mobs more than 3 levels from you"):format(sk.lv) end
    if (sk.pk or 0) > 0 then why[#why + 1] = ("%d with 3 or more mobs"):format(sk.pk) end
    if (sk.gp or 0) > 0 then why[#why + 1] = ("%d in a group (tested separately, see below)"):format(sk.gp) end
    if (sk.th or 0) > 0 then why[#why + 1] = ("%d with other talents"):format(sk.th) end
    if #why > 0 then out[#out + 1] = "Recorded but not counted: " .. table.concat(why, "; ") .. "." end
    if (L.noMeter or 0) >= 3 then
      local cv = DL.MeterCVar()
      out[#out + 1] = "Number feed now: " .. (ns.Pcall(DL.FeedDiag) or "?")
      out[#out + 1] = ("No damage numbers: the game's damage meter gave nothing for the last %d fights (they lasted about %.0f s, long enough to measure). The lab cannot test without it (it only needs the game's number feed, not its window; another meter addon keeps working).%s"):format(L.noMeter, L.noMeterDur or 0, cv == "0" and " Its switch is OFF: Mentor asks once per session to turn it on, or use Esc > Options > Gameplay > Advanced Options > Enable Damage Meter." or " Check that the game's own damage meter is turned on (Esc > Options > Gameplay) and that no other meter addon switched it off.")
    end
    if (L.shortRun or 0) >= 6 then out[#out + 1] = "Waiting for a longer fight: the last " .. L.shortRun .. " mobs died in under 3 seconds, so there is nothing to measure. Your rotation is not being changed. Fight a tougher mob (a higher level or an elite) and the test continues by itself." end
  end
  local done = L.done or {}
  local n = 0; for _ in pairs(done) do n = n + 1 end
  if n > 0 then out[#out + 1] = ("Finished tests: %d (list in the report)."):format(n) end
  local nxt = DL.Opt("rotate") and DL.NextSpell(L.spell)
  if nxt then out[#out + 1] = "Up next: " .. nxt end
  return out
end

-- ---------- everything learned so far, as proposed rotation rules ----------
function DL.LearnedRules()
  local L = cfgL()
  local P = ns.Player and ns.Player() or {}
  local out = { ("ROTATION RULES LEARNED (%s, level %s). These come from your own fights. Clear results are applied by the lab itself; you can undo any of them."):format(tostring(P.class or "?"), tostring(P.level or myLevel())) }
  local n = 0
  local names = {}; for sp, d in pairs(L.done or {}) do if sp ~= DL.PLACEBO and DL.DoneMine(sp, d) then names[#names + 1] = sp end end
  table.sort(names)
  if L.noise and L.noise.pct and DL.NoiseMine() then out[#out + 1] = ("  NOISE FLOOR: with nothing changed, damage per second varied so that gains below about %.0f%% can not be seen (%d + %d fights, level %s).%s"):format(L.noise.pct, L.noise.n1 or 0, L.noise.n2 or 0, tostring(L.noise.lvl or "?"), (L.noise.call == "better" or L.noise.call == "worse") and " WARNING: it found a difference where there is none, so other results need care." or "") end
  for _, sp in ipairs(names) do
    local d = L.done[sp]; n = n + 1
    local m1, m2 = d.m1 or 0, d.m2 or 0
    local pct = math.max(m1, m2, 0.001)
    local rng = d.lo and (" 95%% range %+.1f to %+.1f."):format(d.lo, d.hi) or ""
    local be = d.be and (" Pays off in fights longer than about %.0fs."):format(d.be) or ""
    local ox, oy = DL.OrderParse(sp)
    if ox then
      if d.sig and m1 > m2 then out[#out + 1] = ("  ORDER: cast %s before %s: %.0f%% more damage per second than the other way round (%.1f vs %.1f), %d + %d fights, level %s."):format(ox, oy, (m1 - m2) / pct * 100, m1, m2, d.n1 or 0, d.n2 or 0, tostring(d.lvl or "?")) .. rng
      elseif d.sig then out[#out + 1] = ("  ORDER: cast %s before %s: %.0f%% more damage per second than %s first (%.1f vs %.1f), %d + %d fights, level %s."):format(oy, ox, (m2 - m1) / pct * 100, ox, m2, m1, d.n1 or 0, d.n2 or 0, tostring(d.lvl or "?")) .. rng
      else out[#out + 1] = ("  ORDER: %s and %s can be cast in either order (no measurable difference at level %s, %d + %d fights)."):format(ox, oy, tostring(d.lvl or "?"), d.n1 or 0, d.n2 or 0) end
    elseif d.sig and m1 > m2 then out[#out + 1] = ("  KEEP %s: %.0f%% more damage per second with it (%.1f vs %.1f), %d + %d fights, level %s."):format(sp, (m1 - m2) / pct * 100, m1, m2, d.n1 or 0, d.n2 or 0, tostring(d.lvl or "?")) .. rng .. be
    elseif d.sig then out[#out + 1] = ("  TRY WITHOUT %s: %.0f%% more damage per second without it (%.1f vs %.1f), %d + %d fights, level %s."):format(sp, (m2 - m1) / pct * 100, m1, m2, d.n1 or 0, d.n2 or 0, tostring(d.lvl or "?")) .. rng .. be
    else out[#out + 1] = ("  %s: no measurable difference at level %s (%.1f with, %.1f without, %d + %d fights). Keep the rule as it is; do not spend mana on it when mana is short."):format(sp, tostring(d.lvl or "?"), m1, m2, d.n1 or 0, d.n2 or 0) .. rng .. be end
  end
  if n == 0 then out[#out + 1] = "  No finished lab test yet (a test finishes at 8 fights with the spell and 8 without)." end
  -- efficiency: damage per mana for spells cast at least 5 times
  local eff, aoeNames = {}, {}
  for nm, t in pairs(L.tally or {}) do
    local cost = DL.Cost(nm)
    if DL.KnownHere(nm) and type(t) == "table" and t.c >= 5 and t.d > 0 and cost and cost > 0 then
      if isAoe(nm) then aoeNames[#aoeNames + 1] = nm else eff[#eff + 1] = { nm, t.d / (t.c * cost), t.d / t.c } end
    end
  end
  table.sort(eff, function(a, b) return a[2] > b[2] end)
  if #eff > 0 then
    out[#out + 1] = "  Mana: when mana is short, cast in this order (damage per mana, best first):"
    for i = 1, math.min(#eff, 8) do out[#out + 1] = ("    %d. %s  %.1f per mana, %s per cast"):format(i, eff[i][1], eff[i][2], fmt(eff[i][3])) end
  end
  if #aoeNames > 0 then table.sort(aoeNames); out[#out + 1] = "  Left out of that list (they hit several mobs, so the number does not compare): " .. table.concat(aoeNames, ", ") end
  return out
end
function DL.LearnedWindow()
  local t = table.concat(DL.LearnedRules(), "\n")
  if ns.Debug and ns.Debug.ShowText then ns.Debug.ShowText("Rotation rules learned", "Click in the box, press Ctrl+A then Ctrl+C, and paste it. These are proposals; Mentor changes nothing by itself.", t) end
  return t
end


-- structured lab results for the Lab page: one entry per spell with the numbers the page draws
function DL.Entries()
  local L = cfgL(); local out, seen = {}, {}
  local function add(sp)
    if seen[sp] then return end seen[sp] = true
    local c = DL.Compare(sp); local d = (L.done or {})[sp]
    local e = { spell = sp, n1 = c.n1, n2 = c.n2, m1 = c.m1, m2 = c.m2, call = c.call, lo = c.lo, hi = c.hi, est = c.est, need = c.need, be = c.be, drift = c.drift, now = (L.spell == sp) }
    if c.call == "few" then
      if d then e.call, e.n1, e.n2, e.m1, e.m2, e.lo, e.hi, e.be, e.old = d.call or (d.sig and "better" or "same"), d.n1, d.n2, d.m1, d.m2, d.lo, d.hi, d.be, d.lvl
      else e.call = "few" end
    end
    out[#out + 1] = e
  end
  -- only this class's tests: a test another character armed, or finished as another class, is not shown here
  local myCls = select(2, ns.Pcall(_G.UnitClass, "player"))
  if L.spell and DL.Fits(L.spell) then add(L.spell) end
  for _, sp in ipairs(DL.Candidates() or {}) do add(sp) end
  for sp, d in pairs(L.done or {}) do
    if DL.Fits(sp) and (type(d) ~= "table" or d.cls == nil or d.cls == myCls) then add(sp) end
  end
  for _, e in ipairs(out) do
    if e.spell == DL.PLACEBO then e.label = "Noise check (nothing hidden)" else local ox, oy = DL.OrderParse(e.spell); if ox then e.label = ("Order: %s before %s"):format(ox, oy) end end
  end
  return out
end
function DL.Efficiency()   -- damage per mana, best first (spells cast at least 5 times)
  local out = {}
  for nm, t in pairs(cfgL().tally or {}) do
    local cost = DL.Cost and DL.Cost(nm)
    if DL.KnownHere(nm) and type(t) == "table" and t.c and t.c >= 5 and t.d and t.d > 0 and cost and cost > 0 and not isAoe(nm) then out[#out + 1] = { spell = nm, dpm = t.d / (t.c * cost), casts = t.c } end
  end
  table.sort(out, function(a, b) return a.dpm > b.dpm end)
  return out
end

function DL.FightDps(n)   -- damage per second of your last fights (oldest first), for the Charts tab
  local out = {}
  for _, r in ipairs(cfgL().log or {}) do if r.done and r.dur and r.dur >= 3 and DL.Mine(r) then out[#out + 1] = r.done / r.dur end end
  local from = math.max(1, #out - (n or 30) + 1); local res = {}
  for i = from, #out do res[#res + 1] = out[i] end
  return res
end

-- ---------- mana economy: what fights cost in mana and what running low does to damage ----------
-- Observation only (the lab can not safely force a mana level): fights with a readable mana at start and end are compared by how they finished.

-- ---------- wand against spells (3.19) ----------
-- Not armed by the lab (Mentor never hides your wand): it reads what you did. A fight "with wand" has 2+ Shoot casts. The fair comparison is between fights that
-- STARTED low on mana (under 35%), because that is when the choice is real; a full-mana fight with a wand is just a different, slower fight.
function DL.WandName()
  local n = ns.Pcall(function() return (C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(5019)) or (GetSpellInfo and GetSpellInfo(5019)) end)
  return type(n) == "string" and n or "Shoot"
end
function DL.WandCasts(cur) local cc = cur and cur.cc; return cc and tonumber(cc[DL.WandName()]) or 0 end
function DL.WandCompare()
  local L = cfgL(); local w, sp, wa, sa = {}, {}, {}, {}
  for _, r in ipairs(L.log or {}) do
    if r.done and r.dur and r.dur >= 3 and r.w ~= nil and DL.Mine(r) then
      local dps = r.done / r.dur
      local g = (r.w or 0) >= 2
      if g then wa[#wa + 1] = dps else sa[#sa + 1] = dps end
      if r.m0 and r.m0 < 35 then if g then w[#w + 1] = dps else sp[#sp + 1] = dps end end
    end
  end
  local out = { allWand = #wa, allSpell = #sa, lowWand = #w, lowSpell = #sp }
  -- 4.6.189: this game hides your current mana (even out of combat), so no fight ever has a start mana and the low-mana pairs stay empty.
  -- When the mana is unreadable, compare every fight that used the wand with every fight that did not, and say so.
  if (#w < 4 or #sp < 4) and #wa >= 4 and #sa >= 4 and manaNow() == nil then w, sp = wa, sa; out.wide = true; out.lowWand, out.lowSpell = #wa, #sa end
  if #w >= 4 and #sp >= 4 then
    local n1, m1, s1 = stats(w); local n2, m2, s2 = stats(sp)
    local se = math.sqrt(s1 ^ 2 / n1 + s2 ^ 2 / n2); local d = m1 - m2; local tc = DL.TCrit(n1 + n2 - 2)
    out.m1, out.m2, out.d, out.lo, out.hi = m1, m2, d, d - tc * se, d + tc * se
    local mean = math.max((m1 + m2) / 2, 0.001)
    if out.lo > 0 then out.call = "wand" elseif out.hi < 0 then out.call = "spell" elseif (out.hi - out.lo) / 2 < mean * 0.06 then out.call = "same" else out.call = "unclear" end
  end
  return out
end
function DL.WandLines()
  local c = DL.WandCompare()
  if not c.call then
    return { ("Wand against spells: not enough fights yet (%d low-mana fights with the wand, %d without; 4 of each are needed). Just play: Mentor reads what you did, it never hides your wand."):format(c.lowWand, c.lowSpell) }
  end
  local rng = ("95%% range %+.1f to %+.1f"):format(c.lo, c.hi)
  local t
  if c.wide then
    local word = ({ wand = "the WAND fights did better", spell = "SPELL fights did better", same = "they are EQUAL" })[c.call] or "NOT DECIDED"
    return { ("Wand against spells, ALL fights (this game hides your mana, so low-mana starts can not be picked out): %s. %.1f damage per second in fights with the wand against %.1f without (%s), %d and %d fights. A wand fight is usually a longer, lower-mana fight, so read it as a hint."):format(word, c.m1, c.m2, rng, c.lowWand, c.lowSpell) }
  end
  if c.call == "wand" then t = ("WAND is better when you start low on mana: %.1f against %.1f damage per second with spells (%s). Start wanding earlier."):format(c.m1, c.m2, rng)
  elseif c.call == "spell" then t = ("SPELLS are better even when you start low on mana: %.1f against %.1f damage per second for fights that used the wand (%s). Keep casting."):format(c.m2, c.m1, rng)
  elseif c.call == "same" then t = ("WAND and SPELLS are EQUAL when you start low on mana: %.1f against %.1f damage per second (%s). Pick whichever is easier."):format(c.m1, c.m2, rng)
  else t = ("Wand against spells is NOT DECIDED: %.1f (wand) against %.1f (spells) damage per second, but the range (%s) still includes zero. Based on %d and %d fights."):format(c.m1, c.m2, rng, c.lowWand, c.lowSpell) end
  return { t }
end

function DL.ManaLines()
  local L = cfgL(); local rows = {}
  for _, r in ipairs(L.log or {}) do if r.m0 and r.m1 and r.done and r.dur and r.dur >= 3 and DL.Mine(r) then rows[#rows + 1] = r end end
  local out = {}
  if #rows < 8 then
    out[1] = ("Mana: %d fight(s) with a readable mana so far (8 needed). The lab reads mana at the start and end of each fight; if the game hides it (this game does), the mana test can not run and stays empty."):format(#rows)
    for _, l in ipairs(DL.WandLines()) do out[#out + 1] = l end
    return out
  end
  local used, low, hi = 0, {}, {}
  for _, r in ipairs(rows) do
    used = used + math.max(r.m0 - r.m1, 0)
    local dps = r.done / r.dur
    if r.m1 < 15 then low[#low + 1] = dps else hi[#hi + 1] = dps end
  end
  DL.lastMana = { fights = #rows, used = math.floor(used / #rows + .5), low = #low, hi = #hi }
  for _, l in ipairs(DL.WandLines()) do out[#out + 1] = l end
  out[#out + 1] = ("Mana: a fight uses %d%% of your mana on average; %d of %d fights ended below 15%%."):format(math.floor(used / #rows + .5), #low, #rows)
  if #low >= 4 and #hi >= 4 then
    local n1, m1, s1 = stats(low); local n2, m2, s2 = stats(hi)
    DL.lastMana.lowDps, DL.lastMana.hiDps = m1, m2
    local se = math.sqrt(s1 ^ 2 / n1 + s2 ^ 2 / n2); local d = m1 - m2
    local tc = DL.TCrit(n1 + n2 - 2)
    out[#out + 1] = ("  Fights that ended low did %.1f damage per second against %.1f in the others (gap %+.1f, 95%% range %+.1f to %+.1f)."):format(m1, m2, d, d - tc * se, d + tc * se)
    if d + tc * se < 0 then out[#out + 1] = "  Running low on mana costs you damage: lean on the cheapest damage per mana first and start the wand earlier." end
  end
  return out
end

-- ---------- proposals: what the lab suggests you change, and the ones you said yes to ----------
-- A proposal is only ever a suggestion. Accepting it writes a small rule (L.rules) that the engine obeys; undoing it removes the rule. The lab never accepts for you.
function DL.Proposals()
  local L = cfgL(); local out = {}
  for sp, d in pairs(L.done or {}) do
    if type(d) == "table" and sp ~= DL.PLACEBO and d.n1 and d.n1 >= 5 and (not d.cls or d.cls == select(2, UnitClass("player"))) then
      local band = d.bl or 0
      local ox, oy = DL.OrderParse(sp)
      local m1, m2 = d.m1 or 0, d.m2 or 0
      local pct = math.max(m1, m2, 0.001)
      local rng = d.lo and (" (95%% range %+.1f to %+.1f per second)"):format(d.lo, d.hi) or ""
      if ox and d.sig then
        local first, second = (m1 > m2) and ox or oy, (m1 > m2) and oy or ox
        out[#out + 1] = { id = "order:" .. first .. ">" .. second, kind = "order", spell = second, other = first, p = d.p, gain = math.abs(m1 - m2) / pct,
          text = ("Cast %s before %s: %.0f%% more damage per second%s."):format(first, second, math.abs(m1 - m2) / pct * 100, rng),
          rule = { kind = "hold", spell = second, secs = DL.HOLD } }
      elseif (not ox) and d.sig and m2 > m1 then
        out[#out + 1] = { id = "drop:" .. sp, kind = "drop", spell = sp, p = d.p, gain = (m2 - m1) / pct,
          text = ("Leave %s out of the rotation: %.0f%% more damage per second without it%s."):format(sp, (m2 - m1) / pct * 100, rng),
          rule = { kind = "drop", spell = sp } }
      end
    end
  end
  if ns.LabSmart and DL.Opt("smart") then for _, p in ipairs(ns.LabSmart.Proposals()) do out[#out + 1] = p end end   -- spells a duel from damage per cast clearly rules out
  table.sort(out, function(a, b) return a.id < b.id end)
  for _, p in ipairs(out) do p.state = (L.props or {})[p.id] or (L.rules and L.rules[p.id] and "accepted") or "new" end
  return out
end
function DL.Accept(id)
  local L = cfgL()
  for _, p in ipairs(DL.Proposals()) do
    if p.id == id then
      L.rules = L.rules or {}; L.rules[id] = p.rule; L.rules[id].text = p.text
      L.props = L.props or {}; L.props[id] = "accepted"
      DL.ApplyRules(); ns.Say("Rotation lab: rule accepted. " .. p.text); return true
    end
  end
end
-- the lab accepts its own clear findings (option "auto"); RecheckRules removes a rule again when a retest stops supporting it
-- 4.6.121: Benjamini-Hochberg over every finished test of this character (q = 5%): with 100+ tests across 60 levels, plain 5% tests would turn false alarms into rules
function DL.BHPass()
  local L = cfgL(); local ps = {}
  for sp, d in pairs(L.done or {}) do if type(d) == "table" and sp ~= DL.PLACEBO and d.p and (not d.cls or d.cls == select(2, ns.Pcall(_G.UnitClass, "player"))) then ps[#ps + 1] = { sp = sp, p = d.p } end end
  table.sort(ps, function(a, b) return a.p < b.p end)
  local m, cut = #ps, 0
  for i, e in ipairs(ps) do if e.p <= 0.05 * i / m then cut = i end end
  local pass = {}; for i = 1, cut do pass[ps[i].sp] = true end
  return pass
end
function DL.AutoAccept()
  if not DL.Opt("auto") then return end
  local nz = cfgL().noise
  if nz and (nz.call == "better" or nz.call == "worse") then return end   -- the noise check saw a difference where nothing changed: nothing is trusted until a fresh noise check passes
  local pass = DL.BHPass()
  for _, p in ipairs(DL.Proposals()) do
    local okp
    if p.duel then okp = (p.auto == true)   -- a duel from damage per cast is applied by itself only when it is very clear
    elseif p.p == nil then okp = true   -- an older result without a p-value keeps its old standing
    elseif p.kind == "order" then okp = (pass[DL.OrderKey(p.other, p.spell)] or pass[DL.OrderKey(p.spell, p.other)]) and true or false
    else okp = pass[p.spell] and true or false end
    if p.state == "new" and okp and (p.gain == nil or p.gain >= 0.03) then
      local L = cfgL(); L.rules = L.rules or {}; L.rules[p.id] = p.rule; L.rules[p.id].text = p.text; L.rules[p.id].auto = true
      L.props = L.props or {}; L.props[p.id] = "accepted"
      DL.ApplyRules()
      if ns.Log then ns.Log("info", "rotation lab applied a rule by itself: " .. p.text) end
    end
  end
end
function DL.Undo(id)
  local L = cfgL(); if L.rules then L.rules[id] = nil end
  L.props = L.props or {}; L.props[id] = "undone"   -- stays undone: auto-accept never brings it back (you can still press Accept yourself)
  DL.ApplyRules()
end
-- a rule from an older level band is dropped when a retest no longer supports it (the safe direction: back to the default rotation)
function DL.RecheckRules()
  local L = cfgL(); if not L.rules then return end
  local live = {}; for _, p in ipairs(DL.Proposals()) do live[p.id] = true end
  local changed = false
  for id, r in pairs(L.rules) do
    if not live[id] then
      if r.auto then   -- the lab made this rule by itself, so the lab takes it back by itself
        L.rules[id] = nil; L.props = L.props or {}; L.props[id] = nil; changed = true
        ns.Say("Rotation lab: the newest numbers no longer support the rule \"" .. tostring(r.text) .. "\", so it was switched off.")
      else r.unsupported = true end   -- a rule YOU accepted is yours: it stays, and the Status page says the numbers no longer back it
    elseif r.unsupported then r.unsupported = nil end
  end
  if changed then DL.ApplyRules() end
end
-- rules you accepted yourself that the newest numbers no longer back (kept; listed so you can undo them)
function DL.UnsupportedLines()
  local out = {}
  for id, r in pairs(cfgL().rules or {}) do if type(r) == "table" and r.unsupported then out[#out + 1] = "  " .. tostring(r.text or id) end end
  table.sort(out)
  if #out > 0 then table.insert(out, 1, "Rules you accepted that the newest numbers no longer back (kept because you chose them; undo them in Rules learned if you agree):") end
  return out
end
-- 5.0.187: upkeep after every measured fight (out of combat, about 1.5 s after it ended). The lab is meant to look after itself:
--   * accepted rules are re-checked against the newest numbers (this only ran when a test finished, so with no test left a rule from older data stayed for ever:
--     "leave Immolate out" was still applied after the damage per cast that justified it was gone), and clear new findings are accepted (option "auto");
--   * a lab parked on a finished test looks for the next one (it never did: once the last test finished nothing was ever tested again, not even after 4 levels).
function DL.Maintain()
  local L = cfgL()
  pcall(DL.RecheckRules)
  pcall(DL.AutoAccept)
  if L.idle then
    if L.mode then L.idle = nil   -- started again by hand
    else
      local nx = DL.NextSpell(nil)
      if nx and DL.Opt("rotate") then L.idle, L.mode, L.spell, L.flip, L.notified = nil, "alternate", nx, nil, nil end
      return
    end
  end
  if L.mode ~= "alternate" or not L.spell or not DL.Opt("rotate") then return end
  if not (L.notified and (L.done or {})[L.spell]) then return end   -- the test now running is not finished
  local nx = DL.NextSpell(L.spell)
  if nx then L.spell, L.flip, L.notified = nx, nil, nil
  elseif (L.done or {})[DL.PLACEBO] then
    -- 5.0.234: nothing left to test and the noise check is done: stop counting more noise fights. The lab rests (hides nothing) and wakes when a new test is due.
    L.idle, L.mode, L.spell, L.flip, L.notified = true, nil, nil, nil, nil
  elseif L.spell ~= DL.PLACEBO then
    L.spell, L.flip, L.notified = DL.PLACEBO, nil, nil
    local s2 = DL.State(); if s2 == "ready" or s2 == "great" then L.notified = s2 end
  end
end
function DL.ApplyRules()
  local n = NP(); local A = n and n.API; if not A then return end
  local L = cfgL(); local drop, hold = {}, {}
  local any = false
  for _, r in pairs(L.rules or {}) do
    if r.kind == "drop" then drop[r.spell] = true; any = true elseif r.kind == "hold" then hold[r.spell] = r.secs or DL.HOLD; any = true end
  end
  A.labRules = any and { drop = drop, hold = hold, holdUntil = 0 } or nil
end
-- at the start of every fight the hold timers start; an order test running its own hold takes over
function DL.StartHolds()
  local n = NP(); local A = n and n.API; if not (A and A.labRules) then return end
  local L = cfgL(); local mx = 0
  for _, s in pairs(A.labRules.hold or {}) do mx = math.max(mx, s) end
  A.labRules.holdUntil = (L.spell and DL.OrderParse(L.spell)) and 0 or ((_G.GetTime and _G.GetTime() or 0) + mx)
end

-- ---------- lab dashboard: every spell the lab knows about, what it found, what is left ----------
function DL.Dashboard()
  local L = cfgL(); local out = { "--- rotation lab dashboard ---" }
  local b = DL.Build()
  out[#out + 1] = ("Now: level %d, %d talent points. Lab %s. Testing: %s."):format(b.lv, b.tp, DL.On() and "ON" or "OFF", L.spell or "nothing")
  local cands = DL.Candidates() or {}
  local seen = {}
  local function line(sp)
    if seen[sp] then return end seen[sp] = true
    local c = DL.Compare(sp); local d = (L.done or {})[sp]
    local sd = ns.LabSeed and ns.LabSeed[(select(2, ns.Pcall(_G.UnitClass, "player")))]; sd = sd and sd[sp]
    local state
    if c.call ~= "few" then
      state = ("%s, %d+%d fights, gain %s"):format(c.call, c.n1, c.n2, c.lo and ("%+.1f to %+.1f /s"):format(c.lo, c.hi) or "?")
      if c.call == "unclear" and c.need and c.need > 0 then state = state .. (", ~%d more fights"):format(c.need) end
    elseif d then state = ("finished earlier (%s) at level %s, %d+%d fights"):format(d.call or (d.sig and "clear" or "same"), tostring(d.lvl or "?"), d.n1 or 0, d.n2 or 0)
    elseif sp ~= DL.PLACEBO and ns.LabSmart and not ns.LabSmart.Testable(sp, 15) then state = "skipped: your fights vary too much for this test to decide (see Why some tests are skipped)"
    else state = ("collecting %d with, %d without (needs 8 of each)"):format(c.n1, c.n2) end
    if c.be then state = state .. (", pays off after ~%.0fs"):format(c.be) end
    out[#out + 1] = ("  %-24s %s"):format(sp == DL.PLACEBO and "noise check" or sp, state)
    if sd then for _, e in ipairs(sd) do if e.fl == nil or e.fl == (ns.FLAVOR or e.fl) then out[#out + 1] = ("      shipped finding, levels %d-%d: %s (%d fights)"):format(e.band or 0, (e.band or 0) + 4, tostring(e.call), (e.n1 or 0) + (e.n2 or 0)) end end end
  end
  for _, sp in ipairs(cands) do line(sp) end
  for sp, d in pairs(L.done or {}) do if DL.DoneMine(sp, d) then line(sp) end end
  if #out <= 2 then out[#out + 1] = "  No spell to test yet (needs a damage-over-time spell or a cooldown that you know)." end
  local sk = DL.skipped or {}
  do local tl = DL.TrialLines(); if #tl > 0 then out[#out + 1] = "New spells the lab is trying by itself (it only measures; no rule is changed):"; for _, l in ipairs(tl) do out[#out + 1] = l end end end
  for _, l in ipairs(DL.ManaLines()) do out[#out + 1] = l end
  for _, l in ipairs(DL.UnsupportedLines()) do out[#out + 1] = l end
  do   -- the simulator and the lab lists (these lines existed but no page showed them)
    local t = {}
    if ns.LabVerify and ns.LabVerify.Lines then local ok, ls = pcall(ns.LabVerify.Lines); if ok then for _, l in ipairs(ls) do t[#t + 1] = l end end end
    if ns.LabVersions and ns.LabVersions.Lines then local ok, ls = pcall(ns.LabVersions.Lines); if ok then for _, l in ipairs(ls) do t[#t + 1] = l end end end
    if #t > 0 then out[#out + 1] = "Simulator and lab lists:"; for _, l in ipairs(t) do out[#out + 1] = l end end
  end
  out[#out + 1] = ("Fairness: %d fights skipped for mob level, %d for pack size, %d for other talents, %d fought in a group (they make their own test while you are grouped)."):format(sk.lv or 0, sk.pk or 0, sk.th or 0, sk.gp or 0)
  return out
end
function DL.DashboardWindow()
  local t = table.concat(DL.Dashboard(), "\n")
  if ns.Debug and ns.Debug.ShowText then ns.Debug.ShowText("Rotation lab dashboard", "Click in the box, press Ctrl+A then Ctrl+C, and paste it.", t) end
  return t
end

-- ---------- the whole spellbook and usable gear ----------
local BOOKSKIP = { ["Auto Shot"] = true, ["Attack"] = true, ["Shoot"] = true, ["Tame Beast"] = true, ["Feed Pet"] = true, ["Dismiss Pet"] = true, ["Revive Pet"] = true,
  ["Beast Training"] = true, ["Pet Utilities"] = true, ["Aspect"] = true, ["Call Bear"] = true, ["Perception"] = true, ["Will to Survive"] = true,
  -- 4.6.108: buffs whose damage comes back when you are hit (reflect), not from the cast: a per-cast number for them is meaningless
  ["Thorns"] = true, ["Lightning Shield"] = true, ["Fire Shield"] = true, ["Retribution Aura"] = true, ["Immolation Aura"] = true, ["Frost Armor"] = true, ["Ice Armor"] = true, ["Fire Ward"] = true, ["Mana Shield"] = true }
function DL.BookLines()
  local n = NP(); local A = n and n.API
  local names = (A and A.KnownNames and A.KnownNames()) or {}
  local L = cfgL(); local tally = {}
  for nm, t in pairs(L.tally or {}) do tally[nm] = t end
  -- the recorder's own recent fights fill any spell the lifetime tally does not have (the tally starts when this version is installed)
  local fromFights = {}
  for _, f in ipairs(fights()) do
    if f.dmg then
      for nm, amt in pairs(f.dmg.spells or {}) do
        if type(nm) == "string" and type(amt) == "number" then local t = fromFights[nm] or { d = 0, c = 0, f = 0 }; fromFights[nm] = t; t.d = t.d + amt; t.f = t.f + 1 end
      end
      for nm, c in pairs(f.cc or {}) do
        if type(nm) == "string" and type(c) == "number" then local t = fromFights[nm] or { d = 0, c = 0, f = 0 }; fromFights[nm] = t; t.c = t.c + c end
      end
    end
  end
  for nm, t in pairs(fromFights) do if not tally[nm] then tally[nm] = t end end
  local dmg, quiet, never = {}, {}, {}
  for i = 1, math.min(#names, 400) do
    local nm = names[i]
    if type(nm) == "string" and not BOOKSKIP[nm] then
      local t = tally[nm]
      if t and t.d > 0 and t.c > 0 then dmg[#dmg + 1] = { nm, t.d / t.c, t.c }
      elseif t and t.c > 0 then quiet[#quiet + 1] = nm
      else never[#never + 1] = nm end
    end
  end
  table.sort(dmg, function(a, b) return a[2] > b[2] end)
  DL.lastBook = { dmg = dmg, quiet = quiet, never = never }   -- for the Spells tab
  local out = { ("--- spellbook: %d spells looked at ---"):format(#dmg + #quiet + #never) }
  if L.tallyErr then out[#out + 1] = "  (lifetime tally error: " .. L.tallyErr .. ")" end
  if #dmg > 0 then
    out[#out + 1] = "  Damage per cast (best first, from every measured fight):"
    for i = 1, math.min(#dmg, 25) do
      local e = dmg[i]; local cost = DL.Cost(e[1])
      out[#out + 1] = ("    %-24s %6s per cast  (%d casts)%s"):format(e[1], fmt(e[2]), e[3], (cost and cost > 0) and ("  %.1f per mana"):format(e[2] / cost) or "")
    end
  end
  if #quiet > 0 then out[#out + 1] = "  Cast, but no damage seen (buffs, heals, utility, or the meter does not list them): " .. table.concat(quiet, ", ") end
  if #never > 0 then out[#out + 1] = "  Not cast in any recorded fight yet: " .. table.concat(never, ", ") end
  return out
end
-- equipped items you can use (trinkets and other on-use gear). Reading only: switching an item on and off in the lab is coming soon.
function DL.GearLines()
  local out = { "--- usable gear ---" }
  local tally = cfgL().tally or {}
  local any = false
  for slot = 1, 19 do
    local link = _G.GetInventoryItemLink and ns.Pcall(GetInventoryItemLink, "player", slot)
    if type(link) == "string" then
      local spell = (_G.C_Item and C_Item.GetItemSpell and ns.Pcall(C_Item.GetItemSpell, link)) or (AzerothMentor5NS.Api.Old.GetItemSpell and ns.Pcall(GetItemSpell, link))
      if type(spell) == "string" and spell ~= "" then
        any = true
        local nm = link:match("%[(.-)%]") or ("slot " .. slot)
        local t = tally[spell]
        out[#out + 1] = ("  %s (use: %s) - %s"):format(nm, spell, (t and t.d > 0) and ("damage seen: %s over %d fights"):format(fmt(t.d), t.f) or "no damage seen yet (a heal, buff or shield shows nothing here)")
      end
    end
  end
  if not any then out[#out + 1] = "  No equipped item with a use effect." end
  out[#out + 1] = "  Switching items on and off for a fight is coming soon. Use them in fights and their damage shows up in the lists above."
  return out
end
-- 4.6.117: one plain line for the Lab page: how many fights count for the test now running, and why others were left out
function DL.StuckLine()
  local L = cfgL(); if not L.spell then return nil end
  local rows = DL.Rows(L.spell)
  local sk = DL.skipped or {}
  local on, off = 0, 0
  for _, r in ipairs(rows) do if r.on then on = on + 1 else off = off + 1 end end
  local why = {}
  if (sk.lv or 0) > 0 then why[#why + 1] = ("%d with mobs far from your level"):format(sk.lv) end
  if (sk.pk or 0) > 0 then why[#why + 1] = ("%d against big packs"):format(sk.pk) end
  if (sk.th or 0) > 0 then why[#why + 1] = ("%d with other talents"):format(sk.th) end
  if (sk.gp or 0) > 0 then why[#why + 1] = ("%d in a group (counted in the group test)"):format(sk.gp) end
  if (sk.short or 0) > 0 then why[#why + 1] = ("%d too short"):format(sk.short) end
  if #why == 0 and on + off == 0 then return "No fights counted yet. Fight a few mobs and this fills in." end
  local t = ("Counted for this test: %d with it, %d without."):format(on, off)
  if #why > 0 then t = t .. " Left out: " .. table.concat(why, ", ") .. "." end
  if (DL.rowTier or 0) > 0 then t = t .. (" The fair-fights filter has widened to step %d of 3 so the test can finish."):format(DL.rowTier + 1) end
  return t
end
-- fair-fight bookkeeping for the spell being tested: what was skipped, and short fights against long fights
function DL.FairLines()
  local L = cfgL(); local out = {}
  if not L.spell then return out end
  local rows = DL.Rows(L.spell)
  local sk = DL.skipped or { lv = 0, pk = 0 }
  if DL.Opt("fair") then
    if (DL.rowTier or 0) > 0 then out[#out + 1] = ("  The filter widened to step %d of 3 because too many fights were skipped (mobs far below you or big packs). Results are marked as wide."):format(DL.rowTier + 1) end
    out[#out + 1] = ("  Fair fights only (mobs within 3 levels, 1-2 mobs): skipped %d for mob level, %d for pack size, %d fought with other talents, %d fought in a group (still counted)."):format(sk.lv, sk.pk, sk.th or 0, sk.gp or 0)
  else
    out[#out + 1] = "  Every fight counts (fair-fights filter is off)."
  end
  local b = { short = { {}, {} }, long = { {}, {} } }
  for _, r in ipairs(rows) do local k = r.dur < 15 and "short" or "long"; local g = b[k][r.on and 1 or 2]; g[#g + 1] = r.dps end
  local function avg(t) local sum = 0; for _, v in ipairs(t) do sum = sum + v end return #t > 0 and sum / #t or 0 end
  for _, k in ipairs({ "short", "long" }) do
    local w, wo = b[k][1], b[k][2]
    out[#out + 1] = ("  %s fights (%s): with %s %.1f per second (%d), without %.1f (%d)%s"):format(k == "short" and "Short" or "Long", k == "short" and "under 15s" or "15s or more", L.spell, avg(w), #w, avg(wo), #wo, (#w < 3 or #wo < 3) and " - too few to compare" or "")
  end
  return out
end
function DL.DoneLines()
  local out = {}
  local done = cfgL().done or {}
  local names = {}; for sp, e in pairs(done) do if DL.DoneMine(sp, e) then names[#names + 1] = sp end end   -- only this class's finished tests
  table.sort(names)
  for _, sp in ipairs(names) do
    local d = done[sp]
    local verdict = "no clear difference"
    if d.sig then verdict = (d.m1 or 0) > (d.m2 or 0) and "KEEP: more damage with it" or "TRY WITHOUT: more damage without it" end
    out[#out + 1] = ("  %s (level %s): %.1f per second with, %.1f without (%d + %d fights) - %s"):format(sp, tostring(d.lvl or "?"), d.m1 or 0, d.m2 or 0, d.n1 or 0, d.n2 or 0, verdict)
  end
  if #out > 0 then table.insert(out, 1, "Finished tests:") end
  return out
end

function DL.Section()
  local L = { "--- damage by spell (the game's damage meter) ---" }
  if not DL.Available() then
    L[#L + 1] = "Not available on this game version yet.."
    return L
  end
  local tot, durSum, n = {}, 0, 0
  local casts, done = {}, 0
  for _, f in ipairs(fights()) do
    local d = f.dmg
    if d then
      n = n + 1; done = done + d.done; durSum = durSum + ((d.dur and d.dur > 0) and d.dur or f.dur or 0)
      for nm, amt in pairs(d.spells or {}) do tot[nm] = (tot[nm] or 0) + amt end
      for nm, c in pairs(f.cc or {}) do casts[nm] = (casts[nm] or 0) + c end
    end
  end
  if n == 0 then
    L[#L + 1] = "No fight has a damage reading yet. Turn recording on and fight a few mobs (the numbers arrive about a second after each fight ends)."
  else
    L[#L + 1] = ("%d of the last recorded fights have a reading: %s damage in %.0fs = %.1f per second overall. (The lab below keeps its own longer history.)"):format(n, fmt(done), durSum, durSum > 0 and done / durSum or 0)
    local noCast = 0
    for nm, amt in pairs(tot) do if (casts[nm] or 0) == 0 then noCast = noCast + amt end end
    L[#L + 1] = ("  The meter counts you AND your pet. Damage from spells with no cast count (your pet, or auto-attack) is %.0f%% of the total; spells you cast yourself are %.0f%%."):format(done > 0 and noCast / done * 100 or 0, done > 0 and (done - noCast) / done * 100 or 0)
    for _, e in ipairs(sortedSpells(tot)) do
      local nm, amt = e[1], e[2]
      local c = casts[nm] or 0
      local cost = DL.Cost(nm)
      local bits = { ("%-18s %7s  %3.0f%% of damage"):format(nm, fmt(amt), done > 0 and amt / done * 100 or 0) }
      if c > 0 then bits[#bits + 1] = ("%d casts, %s per cast"):format(c, fmt(amt / c)) end
      if c == 0 then
        local cl = select(2, ns.Pcall(_G.UnitClass, "player"))
        bits[#bits + 1] = ((nm == "Auto Shot" or nm == "Shoot") and (cl == "MAGE" or cl == "PRIEST" or cl == "WARLOCK")) and "(your wand)" or "(pet or auto-attack)"   -- the game's meter files a caster's wand under Auto Shot
      end
      if c > 0 and cost and cost > 0 then bits[#bits + 1] = ("%.1f damage per mana"):format(amt / (c * cost)) end
      L[#L + 1] = "  " .. table.concat(bits, "   ")
    end
  end
  local lab = cfgL()
  L[#L + 1] = ""
  L[#L + 1] = "--- rotation lab ---"
  if lab.spell and (lab.mode == "alternate" or lab.mode == "off") then
    L[#L + 1] = ("Lab is ON: %s is %s. Fight normally; recording must stay on."):format(lab.spell, lab.mode == "alternate" and "switched on and off every other fight" or "switched OFF for every fight")
  else
    L[#L + 1] = "Lab is not running. " .. DL.OffReason()
  end
  for _, l in ipairs(DL.LabVerdict() or {}) do L[#L + 1] = l end
  for _, l in ipairs(DL.Dashboard()) do L[#L + 1] = l end
  for _, l in ipairs(DL.FairLines()) do L[#L + 1] = l end
  for _, l in ipairs(DL.BuildLines()) do L[#L + 1] = "  " .. l end
  for _, l in ipairs(DL.DoneLines()) do L[#L + 1] = l end
  L[#L + 1] = ""; for _, l in ipairs(DL.LearnedRules()) do L[#L + 1] = l end
  if DL.Opt("book") then L[#L + 1] = ""; for _, l in ipairs(DL.BookLines()) do L[#L + 1] = l end end
  if DL.Opt("gear") then L[#L + 1] = ""; for _, l in ipairs(DL.GearLines()) do L[#L + 1] = l end end
  return L
end

-- ---------- turning it on and off ----------
-- why the lab is not running right now, in plain words (it starts by itself; it stays quiet when nothing can be tested fairly)
function DL.OffReason()
  local L = cfgL()
  if L.enabled == false then return "You stopped it. Press Start the lab to run it again." end
  local ok, n = pcall(function() return #DL.Candidates() end)
  if ok and n == 0 then return "Waiting: the rotation rules are not ready yet. It starts by itself." end
  local okS, sp, nn = pcall(function() return ns.LabSmart and ns.LabSmart.Spread and ns.LabSmart.Spread() end)
  local pct = okS and tonumber(sp) and ("%.0f%%"):format(sp * 100) or "a lot"
  return "Not needed right now: your fights vary by " .. pct .. " (your pet and wand add to it), too much for with and without tests to show anything. Mentor answers from damage per cast instead: see Press now. It keeps recording, and tests start on their own if your fights become steadier. Press Start the lab to run a test anyway."
end
function DL.Start(spell, mode, quiet)
  local L = cfgL()
  if not DL.Available() then ns.Say("Rotation lab: coming soon on this game version (needs the game's damage meter)."); return false end
  spell = DL.Resolve(spell) or ((not spell) and DL.Opt("rotate") and DL.NextSpell(nil)) or DL.DefaultSpell()
  if not spell then if not quiet then ns.Say("Rotation lab: no rotation spell to test was found.") end return false end
  -- 5.0.346: a spell whose test cannot be decided with your fights is not picked as the one being tested (it showed "Testing Corruption" while it was skipped)
  if spell ~= DL.PLACEBO and DL.Opt("smart") and ns.LabSmart and not ns.LabSmart.Testable(spell, 15) then
    spell = DL.NextSpell(spell)
    if not spell then return false end   -- 5.0.348: every test is skipped as undecidable: nothing to hide
  end
  L.spell, L.mode, L.flip, L.notified, L.enabled = spell, mode or "alternate", nil, nil, true
  if ns.NPRec and ns.NPRec.Set and not (ns.NPRec.On and ns.NPRec.On()) then pcall(ns.NPRec.Set, true) end
  if not quiet then ns.Say(("Rotation lab: %s %s. Fight normally, then open the Rotation Lab window."):format(spell, L.mode == "alternate" and "will switch on and off every other fight" or "is OFF for every fight")) end
  return true
end
function DL.Stop()
  local L = cfgL(); L.mode = nil; L.flip = nil; L.enabled = false; setSkip(nil)
  ns.Say("Rotation lab: stopped.")
  if ns.Dock and ns.Dock.Layout then ns.Dock.Layout() end
end
function DL.On() local L = cfgL(); return L.mode == "alternate" or L.mode == "off" end

-- on by default: starts quietly a few seconds after login (unless you turned it off), also when the saved test belongs to another character
function DL.Boot()
  if ns.db then pcall(DL.ApplyRules) end   -- rules you accepted apply even when the lab itself is off
  if not (ns.db and DL.Available()) then return end
  local L = cfgL()
  if L.enabled == false then return end
  if L.spell and next(rules()) ~= nil and not DL.Resolve(L.spell) then L.spell, L.mode = nil, nil end   -- a test left by another character: drop it
  if #DL.Candidates() == 0 then return end   -- the rotation rules are not ready yet: try again later, change nothing
  if ns.NPRec and ns.NPRec.Set and not (ns.NPRec.On and ns.NPRec.On()) then pcall(ns.NPRec.Set, true) end
  if L.spell and L.spell ~= DL.PLACEBO and DL.Opt("smart") and ns.LabSmart and not ns.LabSmart.Testable(L.spell, 15) then L.spell, L.mode = nil, nil end   -- 5.0.348: a saved test that fights cannot decide is dropped too
  if L.mode and L.spell and DL.Resolve(L.spell) then return end
  L.mode = nil
  DL.Start(nil, "alternate", true)
end
function DL.OnLogin()
  pcall(cfgL)   -- claim this character's lab at login
  C_Timer.After(8, function() if not (_G.InCombatLockdown and _G.InCombatLockdown()) then pcall(ns.Recap.SetBase); if ns.LabPeers then pcall(ns.LabPeers.Base) end end pcall(DL.Boot); pcall(DL.HideBliz) end)
  C_Timer.After(30, function() pcall(DL.Boot) end)   -- the rotation rules are sometimes not ready at 8 seconds
end

-- /mn nptest lab <spell> alternate | off | stop      (the recorder lowercases the text)
function DL.Command(arg)
  arg = (arg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
  if arg == "" then
    ns.Capture("Rotation lab", function() for _, l in ipairs(DL.Section()) do ns.Say(l) end end); return
  end
  if arg == "stop" then DL.Stop(); return end
  if arg == "rules" or arg == "learned" then DL.LearnedWindow(); return end
  if arg == "dash" or arg == "dashboard" or arg == "status" then DL.DashboardWindow(); return end
  local spell, mode = arg:match("^(.-)%s*(alternate)$")
  if not mode then spell, mode = arg:match("^(.-)%s*(off)$") end
  if not mode then spell, mode = arg, "alternate" end
  DL.Start(spell ~= "" and spell or nil, mode)
end

-- hook into the recorder
do
  local R = ns.NPRec
  if R then
    R.hooks = R.hooks or {}
    R.hooks.start, R.hooks["end"] = DL.OnStart, DL.OnEnd
    R.DamageLine, R.DamageSection, R.LabCommand = DL.FightLine, DL.Section, DL.Command
  end
end
AzerothMentor5NS.Mark("Lab/DamageLab")

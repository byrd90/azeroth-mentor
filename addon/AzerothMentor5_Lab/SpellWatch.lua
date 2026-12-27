-- SpellWatch: notices when you learn a spell that no rotation rule uses, so a missing rule shows up the day it matters (level-ups, new ranks of
-- something new, a talent). It works for every class and game version. The first scan only records what you already know (no card).
-- The list is kept in ns.db.unmodeled; /mn newspells opens it in a copy window. Turn the card off in Settings > Rotation (ns.db.spellWatchOff).
local ns = AzerothMentor5NS.L4
local W = {}; ns.SpellWatch = W

local function NP() return AzerothMentor5NS.NP end

-- every spell name some rule, defensive or heal row already covers
-- things that are never part of a damage or buff rotation: auto-repeat, pet management, trainers and umbrella spells
local SKIP = { ["Demonic Sacrifice"] = true, ["Fel Domination"] = true, ["Shadow Ward"] = true, ["Auras"] = true, ["Blessings"] = true, ["Bear Form"] = true, ["Entangling Roots"] = true, ["Nature's Grasp"] = true, ["Purify"] = true, ["Stoneform"] = true, ["Elune's Light"] = true, ["Growl"] = true, ["Hammer of Justice"] = true,   -- 5.0.391: utility, defence, racials and umbrella entries from the saved list; no damage rotation uses them
  ["Concussive Shot"] = true, ["Wing Clip"] = true, ["Ritual of Summoning"] = true, ["Create Soulstone"] = true, ["Curse of Recklessness"] = true, ["Fade"] = true, ["Resurrection"] = true, ["Divine Grace"] = true, ["Perception"] = true, ["Will to Survive"] = true, ["Auto Shot"] = true, ["Attack"] = true, ["Shoot"] = true, ["Tame Beast"] = true, ["Feed Pet"] = true, ["Dismiss Pet"] = true, ["Revive Pet"] = true,
  ["Beast Training"] = true, ["Pet Utilities"] = true, ["Aspect"] = true, ["Call Bear"] = true, ["Perception"] = true, ["Will to Survive"] = true }
-- 4.6.157: tracking spells are not rotation spells. 5.0.187: neither are travel, summoning, crafting, resurrection and the "Shapeshift" umbrella entry; the saved
-- list was mostly these (Teleport: Moonglade, Revive, Shapeshift), each raising a "new spell, no rule" card.
local SKIP_PAT = { "^Track ", "^Tracking", "^Find ", "^Teleport", "^Portal", "^Summon ", "^Create ", "^Conjure ", "^Ritual ", "^Detect ", "^Revive", "^Rebirth", "^Resurrect", "^Redemption", "^Ancestral Spirit",
  "^Shapeshift$", "^Astral Recall", "^Eye of ", "^Unending Breath", "^Water Breathing", "^Water Walking", "^Levitate", "^Slow Fall", "^Mind Vision", "^Far Sight", "^Sense ", "^Pick Lock", "^Disarm Trap", "^Stealth$", "^Prowl$", "^Shadowmeld$",
  -- 5.0.635 (from a tester's report, where these filled the list): forms, auras, blessings, cures, crowd control and racials are not rotation gaps
  " Form$", " Aura$", "^Blessing of ", "^Greater Blessing", "^Cure ", "^Abolish ", "^Remove ", "^Dispel", "^Cleanse", "^Dampen Magic", "^Amplify Magic", "^Escape Artist$", "^Eureka!$",
  "^Comprehend ", "^Polymorph", "^Hibernate$", "^Dash$", "^Cower$", "^Challenging Roar$", "^Divine Intervention$", "^Feral Charge", "^Repentance$", "^Bash$", "^Earthbind Totem$" }
local function isSkip(nm)
  if SKIP[nm] then return true end
  if type(nm) ~= "string" then return false end
  for i = 1, #SKIP_PAT do if nm:find(SKIP_PAT[i]) then return true end end
  return false
end
local function modeled()
  local n = NP(); local set = {}
  if not (n and n.Profiles) then return nil end
  local function add(rules) if type(rules) == "table" then for _, r in ipairs(rules) do if r.spell then set[r.spell] = true end end end end
  local okk, key = pcall(n.Profiles.ActiveSpecKey)
  if okk then local okr, rules = pcall(n.Profiles.Rules, key); if okr then add(rules) end end
  local okc, cd = pcall(n.Profiles.ClassData)
  if okc and type(cd) == "table" then
    add(cd.defensives); add(cd.heals); add(cd.utility)
    if type(cd.specs) == "table" then for _, sp in pairs(cd.specs) do if type(sp) == "table" then add(sp.rules) end end end
  end
  return set
end

local function otherAddon() if ns.db and ns.db.spellWatchDetect == false then return false end
  for _, a in ipairs({ "Hekili", "Ovale", "RotationAssist", "Ovale_Classic" }) do if C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded(a) then return true end end return false end
function W.SpellId(nm)
  local id
  if C_Spell and C_Spell.GetSpellInfo then local ok, i = pcall(C_Spell.GetSpellInfo, nm); if ok and type(i) == "table" then id = i.spellID end end
  if not id and GetSpellInfo then local ok, _, _, _, _, _, _, i = pcall(GetSpellInfo, nm); if ok then id = i end end
  return type(id) == "number" and id or nil
end
function W.Check(silent)
  local n = NP(); if not (ns.db and n and n.API and n.API.KnownNames) then return end
  local names = n.API.KnownNames(); if #names == 0 then return end
  ns.db.spellSeen = ns.db.spellSeen or {}; ns.db.unmodeled = ns.db.unmodeled or {}
  local baseline = next(ns.db.spellSeen) == nil
  local cover = modeled(); if not cover then return end
  local fresh = {}
  for _, nm in ipairs(names) do
    if not ns.db.spellSeen[nm] then
      ns.db.spellSeen[nm] = true
      if not baseline and not cover[nm] and not isSkip(nm) then
        ns.db.unmodeled[nm] = UnitLevel and UnitLevel("player") or 0
        fresh[#fresh + 1] = nm
      end
    end
  end
  -- a higher rank of a spell the lab is watching: remember it so the lab tests the new rank again (first sighting is only a baseline)
  ns.db.spellId = ns.db.spellId or {}; ns.db.rankUp = ns.db.rankUp or {}
  for nm in pairs(ns.db.unmodeled) do if isSkip(nm) or cover[nm] then ns.db.unmodeled[nm] = nil end end
  -- 5.0.635: the list is shared by all your characters, so each entry remembers the class that knows it; reports then show this class's gaps only
  ns.db.unmodeledClass = ns.db.unmodeledClass or {}
  do
    local _, cls = UnitClass("player"); local known = {}; for _, nm in ipairs(names) do known[nm] = true end
    for nm in pairs(ns.db.unmodeled) do if known[nm] and cls then ns.db.unmodeledClass[nm] = cls end end
    for nm in pairs(ns.db.unmodeledClass) do if ns.db.unmodeled[nm] == nil then ns.db.unmodeledClass[nm] = nil end end
  end   -- self-clean: a spell that got a rule since, or that is no rotation spell after all
  for nm in pairs(ns.db.unmodeled) do
    local sid = W.SpellId(nm)
    if sid then
      local old = ns.db.spellId[nm]
      if old and old ~= sid then ns.db.rankSeq = (ns.db.rankSeq or 0) + 1; ns.db.rankUp[nm] = ns.db.rankSeq end
      ns.db.spellId[nm] = sid
    end
  end
  if #fresh > 0 and not silent and not ns.db.spellWatchOff and not otherAddon() and ns.Cards and ns.Cards.Show then
    local rows = {}
    for i, nm in ipairs(fresh) do if i <= 4 then rows[#rows + 1] = { text = nm .. "  has no rotation rule yet" } end end
    if #fresh > 4 then rows[#rows + 1] = { text = ("and %d more (Rotation Lab > Spells)"):format(#fresh - 4) } end
    pcall(ns.Cards.Show, ns.Cards, { key = "newspell", title = "New spell, no rule", rows = rows, summary = "A spell you learned that the rotation helper does not use yet", expanded = true })
  end
  return fresh
end

function W.Text()
  local L = { "Spells you learned that no rotation rule uses (tell the developer, or check whether a rule should cover them):" }
  local any = false
  -- 4.6.108: the list is saved for the whole account; only show spells this character actually has (a Warlock alt's spell does not belong on a Druid's list)
  local known = {}
  do local n = NP(); local names = n and n.API and n.API.KnownNames and n.API.KnownNames(); if type(names) == "table" then for _, k in ipairs(names) do known[k] = true end end end
  local haveKnown = next(known) ~= nil
  for nm, lvl in pairs(ns.db and ns.db.unmodeled or {}) do
    if isSkip(nm) then ns.db.unmodeled[nm] = nil
    elseif not haveKnown or known[nm] then any = true; L[#L + 1] = ("  %s (learned at level %s)"):format(nm, tostring(lvl)) end
  end
  if not any then L[#L + 1] = "  none" end
  return table.concat(L, "\n")
end
function W.Show() if ns.Debug and ns.Debug.ShowText then ns.Debug.ShowText("New spells without a rule", "Click the box, Ctrl+A, Ctrl+C.", W.Text()) end end

-- one look a few seconds after login and after spell-book changes (the events come in bursts); called from the Lab module's event hook
local timer
function W.OnEvent(e)
  if not ns.db or timer then return end
  timer = true
  C_Timer.After(e == "PLAYER_LOGIN" and 8 or 3, function() timer = nil; pcall(W.Check, e == "PLAYER_LOGIN") end)
end
AzerothMentor5NS.Mark("Lab/SpellWatch")

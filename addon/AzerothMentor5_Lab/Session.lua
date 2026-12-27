-- Rotation lab session (4.6.123): tells the player, step by step, what to do to give the lab the best data in the fewest fights.
-- It reads what the lab needs right now (a list test, a spell test, the wand check), counts what is missing, and says which mobs to pull, how many, and what to follow.
-- Nothing runs on a timer: it is rebuilt after a fight ends and when you open the page. The card sits in the dock and can be switched off (dock options, or the lab option "Show the lab session card").
local ns = AzerothMentor5NS.L4
local S = {}
ns.LabSession = S

local I = "Interface\\Icons\\"
local function DL() return ns.DamageLab end
local function L() return ns.db and ns.db.dmgLab or nil end
local function NPd() return AzerothMentor5NS.NP end
local function secret(x) return _G.issecretvalue and _G.issecretvalue(x) and true or false end
local function myLevel() local v = _G.UnitLevel and ns.Pcall(_G.UnitLevel, "player"); return (type(v) == "number" and not secret(v)) and v or 1 end

local NEED = 8   -- fights per side before the first look at a result

local function avgFight()
  local l = L(); local s, n = 0, 0
  for i = #(l and l.log or {}), 1, -1 do
    local r = l.log[i]; if n >= 20 then break end
    if type(r.dur) == "number" and r.dur >= 3 and r.dur <= 300 then s = s + r.dur; n = n + 1 end
  end
  return n > 0 and s / n or 20
end

local function rulesHave(name)
  local n = NPd(); local Pr = n and n.Profiles
  local ok, rules = pcall(function() return Pr and Pr.RulesLive and Pr.RulesLive() end)
  if not (ok and type(rules) == "table") then return false end
  for _, r in ipairs(rules) do if r.spell == name then return true end end
  return false
end

-- what the lab is waiting for right now: { kind, label, icon, have1, have2, name1, name2, need, spell }
local function currentNeed()
  local d, l = DL(), L()
  if not (d and l) then return nil end
  local vt = l.vtest
  if vt then
    local c = vt.last or {}
    local a, b = c.nA or 0, c.nB or 0
    if not vt.last then for _, r in ipairs(vt.rows or {}) do if r.b then b = b + 1 else a = a + 1 end end end
    local more = math.max(0, NEED - a) + math.max(0, NEED - b)
    return { kind = "list", label = "Mentor's built-in list against the lab list", icon = I .. "INV_Misc_Spyglass_02", have1 = a, have2 = b, name1 = "built-in list", name2 = "lab list",
      need = more > 0 and more or 4, extra = more == 0 }
  end
  local best
  for _, e in ipairs(d.Entries and d.Entries() or {}) do
    -- a test the lab itself skips (your damage varies too much for it to ever decide) is not something to ask for fights for
    local skipped = ns.LabSmart and d.Opt and d.Opt("smart") and e.spell ~= d.PLACEBO and not ns.LabSmart.Testable(e.spell, 15)
    if (e.call == "few" or e.call == "unclear") and not skipped then
      if not best or e.now then best = e end
      if e.now then break end
    end
  end
  if best then
    local more = math.max(0, NEED - (best.n1 or 0)) + math.max(0, NEED - (best.n2 or 0))
    if best.call == "unclear" and (best.need or 0) > more then more = best.need end
    return { kind = "spell", spell = best.spell, label = best.label or best.spell, icon = (function() local n = NPd(); local A = n and n.API; return A and A.Icon and A.Icon(best.spell) or (I .. "INV_Misc_Spyglass_02") end)(),
      have1 = best.n1 or 0, have2 = best.n2 or 0, name1 = "with it", name2 = "without it", need = math.max(more, 2), extra = more == 0 }
  end
  return nil
end

-- the wand check: low-mana fights with the wand and with spells (4 each), only when your rotation has a wand row
local function wandNeed()
  local d = DL(); if not (d and d.WandCompare and rulesHave("Shoot")) then return nil end
  local ok, c = pcall(d.WandCompare); if not (ok and c) or c.call then return nil end
  return { have1 = c.lowWand or 0, have2 = c.lowSpell or 0, need = math.max(0, 4 - (c.lowWand or 0)) + math.max(0, 4 - (c.lowSpell or 0)) }
end

function S.TargetCheck()
  if not (_G.UnitExists and ns.Pcall(_G.UnitExists, "target") == true) then return nil end
  if ns.Pcall(_G.UnitCanAttack, "player", "target") ~= true or ns.Pcall(_G.UnitIsPlayer, "target") == true then return nil end
  local lv = ns.Pcall(_G.UnitLevel, "target")
  if type(lv) ~= "number" or secret(lv) then return nil end
  local me = myLevel()
  if lv < 1 then return "Your target is a boss-level mob (??): skip it, it will not count.", false end
  local d = lv - me
  if d >= 0 and d <= 2 then return ("Your target is level %d: a good one."):format(lv), true end
  if d >= -3 and d < 0 then return ("Your target is level %d: it counts, but a higher one gives longer fights."):format(lv), true end
  if d > 2 and d <= 4 then return ("Your target is level %d: it may count, but %d levels up is risky; pick a lower one."):format(lv, d), false end
  if d > 4 then return ("Your target is level %d: too high, it will not count."):format(lv), false end
  return ("Your target is level %d: too low, it dies too fast to count."):format(lv), false
end

-- the whole session as data. steps = { { text, tag, icon, hint, done } }
function S.Build()
  local d = DL()
  if not (d and d.Available and d.Available() and d.On and d.On()) then return { state = "off", steps = {} } end
  local n, w = currentNeed(), wandNeed()
  if not n and not w then return { state = "none", steps = {}, summary = "Nothing needs data right now." } end
  local me = myLevel()
  local lo, hi = me, me + 2
  local total = (n and n.need or 0) + (w and w.need or 0)
  local mins = math.max(1, math.ceil(total * (avgFight() + 8) / 60))
  local steps = {}
  if n then
    local have = (n.have1 or 0) + (n.have2 or 0)
    steps[#steps + 1] = { icon = n.icon, text = ("Fight %d more mob%s, one after another%s"):format(n.need, n.need == 1 and "" or "s", n.extra and " (8 each side are in; a few more settle a close result)" or ""),
      tag = ("%d with, %d without"):format(n.have1 or 0, n.have2 or 0), hint = n.kind == "list" and ("Testing %s. Each side needs %d fights; the lab stops by itself when the answer is clear."):format(n.label, NEED) or ("Testing %s: %d fights %s, %d %s so far. Each side needs %d."):format(n.label, n.have1 or 0, n.name1, n.have2 or 0, n.name2, NEED) }
    if n.kind == "list" then steps[#steps].tag = ("%d built-in, %d lab"):format(n.have1 or 0, n.have2 or 0) end
  end
  steps[#steps + 1] = { icon = I .. "Ability_Hunter_SniperShot", text = ("Pick mobs of level %d to %d (you are level %d)"):format(lo, hi, me), tag = "levels",
    hint = ("Mobs within 3 levels of you count. Same level or a little higher is best: they live long enough for several casts. Mobs 4+ below die in under 3 seconds and are skipped; 4+ above are skipped too."):format() }
  steps[#steps + 1] = { icon = I .. "Spell_Nature_Invisibility", text = "Pull one mob at a time, alone (leave your group)", tag = "1 mob",
    hint = "Fights with a party, or with a pack of 3 or more, are left out of the test so they cannot confuse it." }
  if n and n.kind == "spell" then
    steps[#steps + 1] = { icon = I .. "INV_Misc_Eye_01", text = ("Follow the icon exactly. In some fights it hides %s on purpose: do not cast it yourself"):format(n.label), tag = "follow",
      hint = "The lab turns the spell off in some fights and on in others, at random. The icon you see is the plan for that fight. Casting a hidden spell by hand spoils the fight." }
  elseif n then
    steps[#steps + 1] = { icon = I .. "INV_Misc_Eye_01", text = "Follow the icon exactly: it shows the list being tested this fight", tag = "follow",
      hint = "One fight uses Mentor's built-in list, the next uses the lab list, in random order. Do not cast spells the icon does not show." }
  end
  steps[#steps + 1] = { icon = I .. "INV_Misc_Gear_01", text = "Keep everything the same: gear, talents, pet, food and potions", tag = "same",
    hint = "A change in the middle (new gear, a respec, a buff food on some fights only) moves your damage for reasons that are not the test. The lab restarts the test when your talents or level band change." }
  steps[#steps + 1] = { icon = I .. "Spell_Nature_TimeStop", text = "Let each fight last at least 10 seconds", tag = "10 s+",
    hint = "Fights under 3 seconds do not count. Longer fights give more casts and a clearer answer." }
  if w then
    steps[#steps + 1] = { icon = I .. "INV_Wand_07", text = ("Wand check: %d more fight%s that START under 35%% mana: wand in %d, spells in %d"):format(w.need, w.need == 1 and "" or "s", math.max(0, 4 - w.have1), math.max(0, 4 - w.have2)), tag = ("%d wand, %d spells"):format(w.have1, w.have2),
      hint = "The wand costs no mana. The lab compares fights that begin low on mana, where the choice is real: do not drink before the pull, and use the wand in some of them and spells in others (2+ wand shots counts as a wand fight)." }
  end
  steps[#steps + 1] = { icon = I .. "INV_Misc_PocketWatch_01", text = ("About %d minute%s of fighting, then the lab tells you what it found"):format(mins, mins == 1 and "" or "s"), tag = ("%d fights"):format(total),
    hint = "An estimate from your own fight lengths plus a few seconds between pulls." }
  local sum = ("%d fight%s to go (about %d min)"):format(total, total == 1 and "" or "s", mins)
  return { state = n and n.kind or "wand", steps = steps, summary = sum, total = total, mins = mins, lo = lo, hi = hi, label = n and n.label or "wand check" }
end

-- how the last fight counted (read after the fight was recorded)
local lastN
local lastSk
function S.NoteFight()
  local d = DL(); if not (d and d.Entries) then return end
  local n = currentNeed()
  local have = n and ((n.have1 or 0) + (n.have2 or 0)) or nil
  local sk = d.skipped or {}
  if have and lastN then
    if have > lastN then S.last = "Last fight counted."
    else
      local why = "it was too short, or did not fit the test"
      if lastSk then
        if (sk.lv or 0) > (lastSk.lv or 0) then why = "the mob's level was too far from yours"
        elseif (sk.pk or 0) > (lastSk.pk or 0) then why = "there were too many mobs in the pull"
        elseif (sk.gp or 0) > (lastSk.gp or 0) then why = "you were in a group"
        elseif (sk.th or 0) > (lastSk.th or 0) then why = "your talents changed" end
      end
      S.last = "Last fight did not count: " .. why .. "."
    end
  end
  lastN = have; lastSk = { lv = sk.lv, pk = sk.pk, gp = sk.gp, th = sk.th }
end

-- the dock card
function S.Refresh()
  local C = ns.Cards; local d = DL()
  if not (C and d and ns.db) then return end
  if _G.InCombatLockdown and _G.InCombatLockdown() then return end
  pcall(S.NoteFight)
  local on = d.Opt and d.Opt("session")
  local b = on and S.Build() or { state = "off", steps = {} }
  if b.state == "off" or b.state == "none" or #b.steps == 0 then
    if C.specs and C.specs.labsession and C.Close then pcall(C.Close, C, "labsession") end
    return
  end
  local rows = {}
  if S.last then rows[#rows + 1] = { text = S.last, icon = I .. "INV_Misc_Note_01", tag = "" } end
  for _, st in ipairs(b.steps) do rows[#rows + 1] = { text = st.text, tag = st.tag, icon = st.icon, hint = st.hint } end
  local prev = C.specs and C.specs.labsession
  local first = not prev
  -- 4.6.203: parked in the dock (minimized by you, or put there on arrival): keep its text current but never pop it open again
  if prev and C.docked and C.docked.labsession then
    prev.rows, prev.summary = rows, b.summary
    if C.RefreshDock then pcall(C.RefreshDock, C) end
    return
  end
  C:Show({ key = "labsession", title = "Rotation lab session", icon = I .. "INV_Misc_Spyglass_02", expanded = (prev == nil) or (prev.expanded and true or false), rows = rows, summary = b.summary, toDock = first,
    buttons = { { "Open lab", function() AzerothMentor5NS.Lab.Open() end } } })
end
function S.After() if _G.C_Timer then _G.C_Timer.After(2, function() pcall(S.Refresh) end) end end

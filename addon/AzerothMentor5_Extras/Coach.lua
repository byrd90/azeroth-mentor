-- Coach (ported from the 4.6 Coach): what to press, which big buttons are ready, how your resource works, who to hit first, and an optional small card for your target.
-- Mentor only suggests; it never presses anything. The press order is the same list NextPress presses from, so Coach, Keys and NextPress never disagree.
-- Not ported: the click-through to the spell reference cards (5.0 has no Rich reference yet), the "Improve" tab (it is its own window now).
local ns = AzerothMentor5NS
local Co = {}
ns.Coach = Co
local S, A = ns.Settings, ns.Api
local I = "Interface\\Icons\\"
local function classKey() local _, c = A.Safe(_G.UnitClass, "player"); return A.Str(c) end
local function def() local c = classKey(); return c and ns.ClassData and ns.ClassData.classes and ns.ClassData.classes[c] end
local RES = {
  { key = "mana", name = "Mana", classes = { MAGE = 1, PRIEST = 1, WARLOCK = 1, PALADIN = 1, SHAMAN = 1, HUNTER = 1, DRUID = 1 }, head = "Mana pays for spells.",
    tips = { "Drink when your mana is under about 30%, before the next pull.", "Spirit gives mana back while you are not casting (the five-second rule).", "A wand or bow costs no mana. Use it to save mana." } },
  { key = "rage", name = "Rage", classes = { WARRIOR = 1 }, head = "Rage is how Warriors fight.", tips = { "Rage builds when you hit and when you are hit. It drains when you stop fighting.", "Spend it on Heroic Strike or your best attack. Don't sit on a full bar." } },
  { key = "energy", name = "Energy", classes = { ROGUE = 1 }, head = "Energy is how Rogues fight.", tips = { "Energy comes back fast on its own, so use it steadily.", "Spend it on combo-point builders, then finish with a finisher." } },
}
local FIRST = {
  "Skull marker first, then the X. Hit what the tank hits.",
  "No markers? Hit the healers and casters first (they have a blue mana bar). They are squishy and dangerous.",
  "Never hit a sheep (Polymorph), a Banished or Frozen enemy, or one that is asleep. It wakes up.",
  "Low health and running away? Finish it before it pulls friends.",
}
local MARKS = {
  "What are the raid markers? Small icons (skull, X, square, triangle, diamond, circle, moon, star) that a player puts over an enemy's head.",
  "Mostly used in dungeons and raids. Usually the tank or group leader sets them; the person who marks decides what they mean.",
  "Common use: skull = kill first, X = kill second, moon = crowd control (sheep), square = trap, star/circle = interrupt this one. Always check with your group.",
  "Solo or in the open world you will rarely see them. If you do, ask what the marks mean before you pull.",
}
local function known(name, id)
  if id and A.SpellKnown(id) then return true end
  local C = _G.C_Spell; local i = name and C and C.GetSpellInfo and A.Safe(C.GetSpellInfo, name)
  if type(i) == "table" and tonumber(i.spellID) then return A.SpellKnown(i.spellID) end
  if name and ns.Api.Old.GetSpellInfo then local _, _, _, _, _, _, sid = A.Safe(ns.Api.Old.GetSpellInfo, name); if tonumber(sid) then return A.SpellKnown(sid) end end
  return false
end
-- the press order NextPress uses for your spec: { { name, why } } or nil
local function fromNextPress()
  local NP = ns.NP
  if not (NP and NP.Profiles and NP.Profiles.ActiveSpecKey and NP.Profiles.Rules) then return nil end
  local ok, rules = pcall(function() return NP.Profiles.Rules(NP.Profiles.ActiveSpecKey()) end)
  if not (ok and type(rules) == "table") then return nil end
  local out, seen = {}, {}
  for _, r in ipairs(rules) do
    if type(r.spell) == "string" and r.spell:sub(1, 1) ~= "@" and not seen[r.spell] and known(r.spell) then
      seen[r.spell] = true
      local why = NP.Profiles.Summary and NP.Profiles.Summary(r) or ""
      out[#out + 1] = { name = r.spell, why = (why ~= "" and (why:sub(1, 1):upper() .. why:sub(2) .. ".") or "Press it when it is ready.") }
    end
  end
  return #out > 0 and out or nil
end

function Co.Rows(tab)
  local d = def(); local list = {}
  if not d then return list end
  local function add(a, b, icon, tip) list[#list + 1] = { a = a, b = b, icon = icon, tip = tip } end
  local function head(t) list[#list + 1] = { a = t, head = true } end
  if tab == "press" then
    local co = d.castOrder
    local np = fromNextPress()
    if np then
      local sn = ns.NP.Profiles.ActiveSpecName and ns.NP.Profiles.ActiveSpecName() or ""
      head("On a normal enemy, in order" .. ((sn ~= "" and sn ~= "none") and (" (" .. sn .. ")") or "") .. ", the same order NextPress presses")
      for i, e in ipairs(np) do add(i .. ".  " .. e.name, e.why, A.SpellIcon(e.name), { e.name, e.why }) end
    elseif co and co.steps then
      head("On a normal enemy, in order")
      for i, s in ipairs(co.steps) do
        local nm
        for _, sp in ipairs(s.spells or {}) do if known(sp[1], sp[2]) then nm = sp[1]; break end end
        if s.pet then add(i .. ".  " .. (s.label or "Pet"), s.why, s.icon and (type(s.icon) == "string" and s.icon or nil), { s.label or "Pet", s.why })
        elseif nm then add(i .. ".  " .. nm, s.why, A.SpellIcon(nm), { nm, s.why }) end
      end
    end
    if co and co.after then
      head("After the fight")
      for _, s in ipairs(co.after) do for _, sp in ipairs(s.spells or {}) do if known(sp[1], sp[2]) then add(sp[1], s.why, A.SpellIcon(sp[1]), { sp[1], s.why }) end end end
    end
    if co and co.situational then
      head("Sometimes")
      for _, s in ipairs(co.situational) do if known(s.spell, s.id) then add(s.spell, s.why, A.SpellIcon(s.spell), { s.spell, s.why }) end end
    end
    if #list == 0 then add("No press order written for your class yet", "Open My Class > Keys to see the keys Mentor suggests.") end
    if d.runawayTip then head("Too many enemies?"); add(d.runawayTip, nil, nil, { "Too many enemies?", d.runawayTip }) end
  elseif tab == "big" then
    head("The big buttons: save them for hard fights. Green = ready.")
    local n = 0
    for _, a in ipairs(d.abilities or {}) do
      if a.id and A.SpellKnown(a.id) then
        local base = ns.Improve and ns.Improve.BaseCD(a.id)
        if base and base >= 30 then
          n = n + 1
          local left = ns.Improve.CooldownOf(a.id)
          local idle = ns.Improve.ReadyFor(a.name)
          local tag
          if left == nil then tag = "?" elseif left <= 0 and idle and idle >= 10 then tag = ("|cffffd24dReady %ds|r"):format(idle) elseif left <= 0 then tag = "|cff40d95aReady|r" else tag = ("|cffff9a4a%ds|r"):format(left) end
          add(a.name, tag, A.SpellIcon(a.id), { a.name, (a.desc or ""), (a.when and a.when ~= "") and ("When: " .. a.when) or nil })
        end
      end
    end
    if n == 0 then add("No long cooldowns learned yet", "Big buttons (30 seconds or more) show up here as you learn them.") end
    Co.watch = true; Co.WatchCooldowns()
  elseif tab == "res" then
    local c = classKey(); local shown = false
    for _, r in ipairs(RES) do
      if r.classes[c] then
        shown = true; head(r.name); add(r.head)
        if r.key == "mana" then
          local cur, mx
          cur, mx = A.Num(A.Safe(_G.UnitPower, "player", 0)), A.Num(A.Safe(_G.UnitPowerMax, "player", 0))
          if cur and mx and mx > 0 then add(("You have %d of %d mana right now."):format(cur, mx)) end
        end
        for _, t in ipairs(r.tips) do add(t) end
      end
    end
    if not shown then head("Your resource"); add("Your class uses a different resource.") end
    if d.manaTip then head("Low on mana?"); add(d.manaTip, nil, nil, { "Low on mana?", d.manaTip }) end
    head("Health")
    add("Eat between fights to get your health back faster than resting.")
    add("Bandages (First Aid) heal you for free. Rest in an inn to fill up.")
    add("Under about 30% health in a fight: use a defensive ability or run.")
  else   -- first
    head("More than one enemy? Hit them in this order.")
    for i, t in ipairs(FIRST) do add(i .. ".", t, nil, { tostring(i), t }) end
    head("What are the raid markers?")
    for _, t in ipairs(MARKS) do add(t, nil, nil, { "Raid markers", t }) end
    if d.killOrderNotes then
      head("For your class")
      local keys = {}; for k in pairs(d.killOrderNotes) do keys[#keys + 1] = k end; table.sort(keys)
      for _, k in ipairs(keys) do add(k == "any" and "In a group" or k, d.killOrderNotes[k], nil, { k, d.killOrderNotes[k] }) end
    end
  end
  return list
end
local win, pend
local function wrapLong(list)   -- rows that carry a long sentence in a (no value) keep it on one row; hover shows the rest
  return list
end
function Co.Paint() if win then win:Set(wrapLong(Co.Rows(win.tab or "press")), win.off or 0) end end
function Co.Open()
  if not ns.Modules.IsOn("coach") then return end
  if not win then
    win = ns.LineWin.New({ key = "coach", title = "Coach", banner = { icon = "Interface\\Icons\\INV_Misc_Book_09", noun = "tip", b = "Advice for your class", tint = { .95, .55, .48 } }, w = 600, rows = 15, aw = 230, empty = "Coach has no guide for your class in this game.",
      tabs = { { "press", "What to press" }, { "big", "Big buttons" }, { "res", "Mana and more" }, { "first", "Who to hit first" } },
      onTab = function(k) Co.watch = (k == "big"); Co.Paint() end })
    local c = classKey()
    for _, b in ipairs(win.tabs) do if b.key == "res" then b:SetText(c == "WARRIOR" and "Rage and more" or c == "ROGUE" and "Energy and more" or "Mana and more") end end
    win:HookScript("OnShow", Co.Paint)
    win:HookScript("OnHide", function() Co.watch = false end)
  end
  win:Show(); win:Raise(); Co.watch = (win.tab == "big"); Co.Paint()
end
function Co.Report()
  local rows = Co.Rows("press"); local np = fromNextPress()
  return ("Coach | module %s | class %s guide %s | press order from NextPress: %s | %d press rows | target card %s"):format(ns.Modules.StatusText("coach"), tostring(classKey()), def() and "yes" or "MISSING", np and ("yes, " .. #np .. " spells") or "no (class data order)", #rows, tostring(S.Get("coach", "targetCard")))
end
function Co.Preview() ns.Preview.Show("coach", "Coach preview", function(p) p:Box(0, 0, 300, 66, .09, .09, .12, .96); p:Text(8, 6, "1.  Corruption", 1, .82, .3); p:Text(8, 26, "First thing on every enemy.", .9, .9, .9); p:Text(8, 44, "2.  Immolate", 1, .82, .3) end) end

-- ---------- the optional target card ----------
local function levelRank(lv, tl)
  if not tl then return "Level hidden" end
  if tl < 0 then return "Skull: far too strong" end
  local d = tl - lv
  if d >= 5 then return "Too strong" elseif d >= 3 then return "Hard" elseif d >= -2 then return "Fair fight" elseif d >= -5 then return "Easy" end
  return "Too low for XP"
end
function Co.TargetCard()
  if not (S.Get("coach", "targetCard") and ns.Modules.IsOn("coach")) then ns.Dock.Hide("coachtarget"); return end
  if A.InCombat() then return end
  local exists = A.Safe(_G.UnitExists, "target")
  if not exists or not A.Safe(_G.UnitCanAttack, "player", "target") or A.Safe(_G.UnitIsDead, "target") then ns.Dock.Hide("coachtarget"); return end
  local name, tl, lv = A.Str(A.Safe(_G.UnitName, "target")), A.Num(A.Safe(_G.UnitLevel, "target")), A.Num(A.Safe(_G.UnitLevel, "player")) or 1
  local rows = { { type = "line", text = (name or "Enemy") .. (tl and tl > 0 and ("  (level " .. tl .. ")") or "  (level ??)") .. "  " .. levelRank(lv, tl) } }
  local cl = A.Safe(_G.UnitClassification, "target")
  if cl == "elite" or cl == "rareelite" or cl == "worldboss" then rows[#rows + 1] = { type = "line", text = "Elite: stronger than it looks. Bring a group." } end
  if A.Safe(_G.UnitPowerType, "target") == 0 then rows[#rows + 1] = { type = "line", text = "Has mana: a caster. In a group, hit it first." } end
  ns.Dock.Show("coachtarget", { stack = true, title = "Target", icon = I .. "Ability_Hunter_SniperShot", w = 300, rows = rows, tip = "A quick read on your target. Off in a fight." })
end
S.Define("coach", { { key = "targetCard", default = false, kind = "check", label = "Target card", tip = "Show a small card when I click an enemy (level color, caster or elite). Off by default. It sits on the dock and never shows in a fight." } })
local listening
local function listen()   -- events only while the target card is on or the Big buttons tab is open
  if listening then return end listening = true
  ns.Ev.On("PLAYER_TARGET_CHANGED", "coach", function() if S.Get("coach", "targetCard") then Co.TargetCard() end end)
  ns.Ev.On("PLAYER_REGEN_DISABLED", "coach", function() ns.Dock.Hide("coachtarget") end)
end
S.OnChange("coach", "coach", function() if S.Get("coach", "targetCard") then listen() end Co.TargetCard() end)
ns.Ev.Login("coach", function() if S.Get("coach", "targetCard") then listen() end end)
local cdOn
function Co.WatchCooldowns()
  if cdOn then return end cdOn = true
  ns.Ev.On("SPELL_UPDATE_COOLDOWN", "coach", function()
    if not (Co.watch and win and win:IsShown() and not pend) then return end
    pend = true; ns.Sched.After(1, function() pend = nil; if win and win:IsShown() and win.tab == "big" then Co.Paint() end end)
  end)
end
ns.Mark("Extras/Coach")

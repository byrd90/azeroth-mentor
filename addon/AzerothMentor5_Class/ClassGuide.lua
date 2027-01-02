-- Class guide (ported from the 4.6 ClassGuides): warlock grimoire plan and buy order, hunter pet families, weapon rules.
-- Source-reported and unchecked in game; unknown stays unknown. Mentor only suggests: it never buys, trains or equips.
-- Warlocks also get a small tag on each grimoire at a vendor (BUY #1, Already known, Skip, Level N). Events are listened to only for a warlock.
local ns = AzerothMentor5NS
local G = {}
ns.ClassGuide = G
local S, A, W = ns.Settings, ns.Api, ns.Window
local function C() ns.Modules.Load("classguide"); return ns.ClassGuideData end
local function db() AzerothMentor5DB.m = AzerothMentor5DB.m or {}; local d = AzerothMentor5DB.m.classguide or {}; AzerothMentor5DB.m.classguide = d; d.known = d.known or {}; return d end
local function classTok() local _, t = A.Safe(_G.UnitClass, "player"); return type(t) == "string" and t or nil end
local function plvl() return A.Num(A.Safe(_G.UnitLevel, "player")) or 1 end
local function faction() local f = A.Safe(_G.UnitFactionGroup, "player"); return type(f) == "string" and f or nil end
local DEMONS = { "Imp", "Voidwalker", "Succubus", "Felhunter" }

-- ---------- grimoires you already know ----------
-- A grimoire teaches your warlock's demon a spell. Mentor reads the spellbook (yours, and the demon's while it is out) and remembers every demon spell
-- it has seen you know, so "Already known" still works when the demon is away. Spells can not be unlearned, so the memory never shrinks.
local lastScan = 0
local function known() local g = A.Safe(_G.UnitGUID, "player"); if type(g) ~= "string" or A.IsSecret(g) then g = "me" end local k = db().known; k[g] = k[g] or {}; return k[g] end
local function remember(K, nm, sub)
  if type(nm) ~= "string" or A.IsSecret(nm) then return end
  local r = (type(sub) == "string" and not A.IsSecret(sub)) and tonumber(sub:match("(%d+)")) or 0
  if (K[nm] or -1) < r then K[nm] = r elseif K[nm] == nil then K[nm] = r end
end
local function readBook(K)
  local SB = _G.C_SpellBook; if not (SB and SB.GetSpellBookItemName) then return end
  local E = _G.Enum and _G.Enum.SpellBookSpellBank
  local function bank(b, n) local hp = SB.HasPetSpells and A.Safe(SB.HasPetSpells); return b, n end
  local pet = SB.HasPetSpells and A.Safe(SB.HasPetSpells)
  if type(pet) == "number" then
    for i = 1, math.min(pet, 60) do local nm, sub = A.Safe(SB.GetSpellBookItemName, i, (E and E.Pet) or 1); remember(K, nm, sub) end
  end
  if SB.GetNumSpellBookSkillLines and SB.GetSpellBookSkillLineInfo then
    local lines = A.Num(A.Safe(SB.GetNumSpellBookSkillLines)) or 0
    for li = 1, math.min(lines, 20) do
      local line = A.Safe(SB.GetSpellBookSkillLineInfo, li)
      if type(line) == "table" and type(line.numSpellBookItems) == "number" then
        for j = 1, math.min(line.numSpellBookItems, 400) do
          local nm, sub = A.Safe(SB.GetSpellBookItemName, (line.itemIndexOffset or 0) + j, (E and E.Player) or 0); remember(K, nm, sub)
        end
      end
    end
  end
end
function G.Scan(force)
  local t = A.Now(); if not force and t - lastScan < 3 then return end
  lastScan = t; readBook(known())
end
-- "known" | "higher" | nil, and the rank you know
function G.Known(itemName)
  if type(itemName) ~= "string" then return nil end
  local ab = itemName:match("^Grimoire of (.-)%s*%(Rank %d+%)$") or itemName:match("^Grimoire of (.+)$"); if not ab then return nil end
  local rank = tonumber(itemName:match("%(Rank (%d+)%)"))
  G.Scan()
  local have
  for nm, r in pairs(known()) do if nm == ab or nm:find(ab, 1, true) then if not have or r > have then have = r end end end
  if have == nil then return nil end
  if not rank or have == rank then return "known", have end
  if have > rank then return "higher", have end
  return nil, have
end
-- the buy plan for one demon: for each spell only the best rank you can use now (a higher rank replaces the lower ones)
function G.Plan(demon)
  local D = C(); local ord = ns.AbilityOrder and ns.AbilityOrder[demon]
  if not (D and ord) then return nil end
  local lv = plvl(); local byAb = {}
  for _, g in ipairs(D.grimoires) do if g[3] == demon then byAb[g[4]] = byAb[g[4]] or {}; table.insert(byAb[g[4]], g) end end
  local now, later, status = {}, {}, {}
  for pri, e in ipairs(ord) do
    local list = byAb[e[1]] or {}
    table.sort(list, function(a, b) return (a[5] or 0) < (b[5] or 0) end)
    local bestNow, nextLater
    for gi, g in ipairs(list) do
      local kn = G.Known(g[2])
      if kn then
        bestNow = nil; nextLater = nil; status[g[2]] = { kind = kn }
        for j = 1, gi - 1 do status[list[j][2]] = { kind = "higher" } end
      elseif not g[6] or g[6] <= lv then bestNow = g; status[g[2]] = { kind = "skip" }
      elseif not nextLater then nextLater = g; status[g[2]] = { kind = "later" }
      else status[g[2]] = { kind = "later" } end
    end
    if bestNow then now[#now + 1] = { g = bestNow, pri = pri }; status[bestNow[2]] = { kind = "now", n = #now, pri = pri, worth = e[3] } end
    if nextLater then later[#later + 1] = { g = nextLater, pri = pri } end
  end
  return now, later, ord, status
end

-- ---------- the text of each view ----------
local view, demon, fam, win = nil, "Imp", nil, nil
local WORTH = { "|cff66ff66Core|r", "|cffffcc33When you use it|r", "|cffa8adb8Can wait|r" }
local function grimoireText()
  local D = C(); if not D then return "No class data." end
  local now, later, ord = G.Plan(demon)
  local L = { ("|cffffcc33Your %s: order of importance|r"):format(demon) }
  for i, e in ipairs(ord) do L[#L + 1] = ("%d. %s  %s: %s"):format(i, e[1], WORTH[e[3] or 2], e[2]) end
  L[#L + 1] = ""; L[#L + 1] = ("|cffffcc33Buy order for your %s|r"):format(demon)
  if #now == 0 then L[#L + 1] = "Nothing to buy right now: you know the best rank you can use at your level."
  else
    L[#L + 1] = "|cffaaaaaaOnly the best rank you can use now is listed, because you can skip the lower ones.|r"
    for i, e in ipairs(now) do L[#L + 1] = ("%d. %s  |cffaaaaaa(level %s)|r  %s"):format(i, e.g[2], tostring(e.g[6] or "?"), WORTH[ord[e.pri][3] or 2]) end
  end
  if #later > 0 then
    table.sort(later, function(a, b) return (a.g[6] or 99) < (b.g[6] or 99) end)
    L[#L + 1] = ""; L[#L + 1] = "|cffffcc33Coming at higher levels|r"
    for _, e in ipairs(later) do L[#L + 1] = ("%s  |cffaaaaaa(level %s)|r"):format(e.g[2], tostring(e.g[6] or "?")) end
  end
  L[#L + 1] = ""; L[#L + 1] = ("|cffffcc33All %s grimoires|r"):format(demon)
  local me = faction()
  for _, g in ipairs(D.grimoires) do
    if g[3] == demon then
      local kn = G.Known(g[2])
      L[#L + 1] = ("|cff9fd8ff%s|r%s"):format(g[2], kn == "known" and "  |cff66ff66Already known|r" or kn == "higher" and "  |cff66ff66Higher rank known|r" or "")
      L[#L + 1] = "   " .. (ns.AbilityLine and ns.AbilityLine(g[4]) or "")
      L[#L + 1] = "   " .. (g[6] and ("Book needs player level " .. g[6] .. ((plvl() >= g[6]) and " (you have it)." or ".")) or "Required level not reported.")
      local shown = 0
      for _, id in ipairs(g[7]) do
        local vd = D.vendors[id]
        if vd and (not me or vd[2] == me) and shown < 3 then
          shown = shown + 1
          local loc = vd[3] and ("%s %.0f, %.0f"):format(vd[3], vd[4], vd[5]) or (vd[6] and (vd[6] .. " (exact spot not listed)")) or ""
          L[#L + 1] = ("   Sold by %s - %s"):format(vd[1], loc)
        end
      end
      if shown == 0 then L[#L + 1] = "   No vendor listed for your side." end
    end
  end
  return table.concat(L, "\n")
end
local HOW = { t = "pet trainer", w = "learned from a wild beast that knows it", u = "source unknown" }
local function petFamily()
  if not (_G.UnitExists and A.Yes(_G.UnitExists, "pet") and _G.UnitCreatureFamily) then return nil end
  local f = A.Safe(_G.UnitCreatureFamily, "pet"); return type(f) == "string" and f or nil
end
local function famIds()
  local D = C(); local ids = {}
  for id in pairs(D.families) do ids[#ids + 1] = id end
  table.sort(ids, function(a, b) return D.families[a].name < D.families[b].name end); return ids
end
local function familyText()
  local D = C(); local ids = famIds(); local mine = petFamily()
  if not fam then for _, id in ipairs(ids) do if D.families[id].name == mine then fam = id end end; fam = fam or ids[1] end
  local f = D.families[fam]; if not f then return "No family." end
  local L = { "|cffffcc33" .. f.name .. "|r", "Eats: " .. (#f.diet > 0 and table.concat(f.diet, ", ") or "unknown"), f.dietNote }
  if mine == f.name then L[#L + 1] = "This is your current pet's family." end
  if ns.Tames and ns.Tames.FamilySeen and ns.Tames.FamilySeen(f.name) then L[#L + 1] = "You have spotted one of these." end
  if #f.active > 0 then L[#L + 1] = "Skills it can train (active): " .. table.concat(f.active, ", ") end
  if #f.passive > 0 then L[#L + 1] = "Skills it can train (passive): " .. table.concat(f.passive, ", ") end
  L[#L + 1] = ""; L[#L + 1] = "|cffffcc33" .. f.name .. " skills by rank|r"
  for _, a in ipairs(f.ab) do
    L[#L + 1] = "|cff9fd8ff" .. a[1] .. "|r"; L[#L + 1] = "   " .. (ns.AbilityLine and ns.AbilityLine(a[1]) or "")
    for _, r in ipairs(a[2]) do
      L[#L + 1] = ("   Rank %s: pet level %s, %s training point%s, %s"):format(tostring(r[1]), r[2] and tostring(r[2]) or "?", r[3] and tostring(r[3]) or "?", r[3] == 1 and "" or "s", HOW[r[4]] or HOW.u)
    end
  end
  if #D.uncertain > 0 then
    local t = {}
    for _, u in ipairs(D.uncertain) do t[#t + 1] = (u[1] ~= "" and (u[1] .. " ") or "") .. u[2] end
    L[#L + 1] = ""; L[#L + 1] = "|cffaaaaaaReported but not clear enough to list: " .. table.concat(t, ", ") .. ".|r"
  end
  return table.concat(L, "\n")
end
local SPELL = { ["Axes"] = 196, ["Two-Handed Axes"] = 197, ["Maces"] = 198, ["Two-Handed Maces"] = 199, ["Swords"] = 201, ["Two-Handed Swords"] = 202, ["Daggers"] = 1180, ["Fist Weapons"] = 15590, ["Polearms"] = 200, ["Staves"] = 227, ["Bows"] = 264, ["Crossbows"] = 5011, ["Guns"] = 266, ["Thrown"] = 2567, ["Wands"] = 5009 }
local function knows(id)
  if not id then return nil end
  local r; if _G.IsPlayerSpell then r = A.Safe(_G.IsPlayerSpell, id) end
  if r == nil and _G.IsSpellKnown then r = A.Safe(_G.IsSpellKnown, id) end
  if r == true or r == false then return r end
  return nil
end
-- ---------- the demons: every one, whether you have it, when it unlocks, and the situation it is best in ----------
-- level / spell ids are the summon spells from the class data; Felguard is a talent pet, so it has no fixed level.
local DEM = {
  { "Imp", 688, 1, "Ranged fire damage, and its Blood Pact gives your whole party extra Stamina.", "Groups with a tank: it stays safe with Phase Shift. ForeverDB keeps it out in raids. Demonic Sacrifice: +15% Shadow damage for you.", "Starter demon: you have it from the start." },
  { "Voidwalker", 697, 10, "A sturdy tank. Torment holds enemies, Consume Shadows heals it.", "Questing alone, several enemies, or a group with no tank. Demons got 25% more base health in Forever, and with the Soul Link talent (from level 30) it takes 30% of your damage. The safe default while leveling. Demonic Sacrifice: 2% of your mana every 4 seconds.", "Warlock class quest at level 10." },
  { "Succubus", 712, 20, "Fast melee damage, and Seduction takes one humanoid out of the fight.", "Dungeons, fast single kills, or crowd control. Master Demonologist adds up to 10% Shadow damage while it is out. With Demonic Pact (from level 40): sacrifice the Imp first, then summon this one and keep both bonuses. Do not pull several enemies with it. Demonic Sacrifice: +15% Fire damage.", "Warlock class quest at level 20." },
  { "Incubus", 713, 20, "Fast melee damage, and Seduction takes one humanoid out of the fight. Your spellbook shows Summon Incubus next to Summon Succubus.", "The same as the Succubus: dungeons, fast single kills, crowd control, and the same talents.", "Warlock class quest at level 20 (a second pick next to the Succubus)." },
  { "Felhunter", 691, 30, "Devour Magic removes enemy buffs, Spell Lock silences casters.", "Casters and PvP, and enemies that buff themselves. Weak at tanking. Demonic Sacrifice: 3% of your health every 4 seconds.", "Warlock class quest at level 30." },
  { "Felguard", 30146, nil, "A strong melee demon: it hits hard and can take hits.", "Use when you want one pet that does both: soloing hard elites, and groups without a tank. Needs the Demonology talent.", "Learned from the deep Demonology talent. Whether Forever has it is not checked." },
}
local function spellIcon(id)
  local t = _G.C_Spell and _G.C_Spell.GetSpellTexture and A.Safe(_G.C_Spell.GetSpellTexture, id)
  if not t and ns.Api.Old.GetSpellTexture then t = A.Safe(ns.Api.Old.GetSpellTexture, id) end
  return t
end
function G.DemonRows()
  local lvl, grouped = plvl(), (_G.IsInGroup and A.Yes(_G.IsInGroup)) or false
  local rows, have = {}, {}
  for _, d in ipairs(DEM) do
    local got = A.SpellKnown(d[2]) == true; have[d[1]] = got
    local state, col
    if d[1] == "Incubus" and not got then state = false     -- listed only once you actually have Summon Incubus (not every game version has it)
    elseif got then state, col = "Unlocked", "|cff66ff66"
    elseif d[3] and lvl >= d[3] then state, col = "Available now: not learned yet (" .. d[6] .. ")", "|cffffcc33"
    elseif d[3] then state, col = "Level " .. d[3] .. " (" .. (d[3] - lvl) .. " to go). " .. d[6], "|cffa8adb8"
    else state, col = d[6], "|cffa8adb8" end
    if state then rows[#rows + 1] = { name = d[1], icon = spellIcon(d[2]), got = got, state = state, col = col, does = d[4], use = d[5] } end
  end
  local pick
  if grouped then pick = have.Imp and not have.Voidwalker and "Imp" or (have.Voidwalker and "Voidwalker (no tank) or Imp (with a tank)") or "Imp"
  else pick = have.Felguard and "Felguard" or have.Voidwalker and "Voidwalker" or "Imp" end
  return rows, pick, grouped
end
local function demonText()
  local rows, pick, grouped = G.DemonRows()
  local L = { ("|cffffcc33Right now|r (%s): %s"):format(grouped and "in a group" or "solo", pick), "" }
  for _, r in ipairs(rows) do
    L[#L + 1] = ("|T%s:18|t |cffffffff%s|r  %s%s|r"):format(tostring(r.icon or "Interface\\Icons\\INV_Misc_QuestionMark"), r.name, r.col, r.state)
    L[#L + 1] = r.does
    L[#L + 1] = "|cff9fd8ffWhen:|r " .. r.use
    L[#L + 1] = ""
  end
  return table.concat(L, "\n")
end
local function weaponText()
  local D = C(); local class = classTok(); local w = D.weapons and D.weapons[class]
  if not w then return "No weapon data for your class." end
  local known_, notYet, unknown = {}, {}, {}
  for _, s in ipairs(w.skills) do
    local k, label = knows(SPELL[s[1]]), s[1]
    if k == true then known_[#known_ + 1] = label
    elseif k == nil then unknown[#unknown + 1] = label
    else
      if s[2] then label = label .. " (reported from level " .. s[2] .. ")" end
      if s[3] == "unconfirmed" then label = label .. " (unconfirmed)" end
      notYet[#notYet + 1] = label
    end
  end
  local L = {}
  if #known_ > 0 then L[#L + 1] = "|cff66ff66You know:|r " .. table.concat(known_, ", ") end
  if #notYet > 0 then L[#L + 1] = "|cffffcc33Not learned yet:|r " .. table.concat(notYet, ", ") end
  if #unknown > 0 then L[#L + 1] = "|cffaaaaaaNot checked (the game would not say):|r " .. table.concat(unknown, ", ") end
  local d, lv = w.dual, plvl()
  if d[2] == "reported" then L[#L + 1] = "Dual wield: reported unlock at level " .. d[1] .. (lv >= d[1] and " (you are past it)" or "") .. ". You still need to learn it and carry two one-handed weapons."
  elseif d[2] == "conflict" then L[#L + 1] = "Dual wield: Forever guides disagree on the level (10 in one, 20 in another). You still need to learn it and carry two one-handed weapons."
  elseif d[2] == "no" then L[#L + 1] = "Dual wield: not possible for this class on Forever."
  elseif d[2] == "unconfirmed" then L[#L + 1] = "Dual wield: a client row exists but it is not confirmed for this class. Mentor does not assume you can until the game says you know it."
  else L[#L + 1] = "Dual wield: not listed for this class." end
  L[#L + 1] = w.shield and "Shield: listed for this class." or "Shield: not listed. That does not prove it is not allowed."
  L[#L + 1] = "|cffaaaaaaLearning levels, trainers and starting skills are not known. This is a list of what the class may use, not what it starts with.|r"
  return table.concat(L, "\n")
end

-- ---------- every class: what it is, how it fights, which stats it wants (the class files the coach and the talents already use) ----------
local function def() ns.Load("cdata"); return ns.ClassData and ns.ClassData.classes and ns.ClassData.classes[classTok() or ""] end
local function put(L, head, list) if type(list) == "table" and #list > 0 then if #L > 0 then L[#L + 1] = " " end L[#L + 1] = "|cffffcc33" .. head .. "|r"; for _, t in ipairs(list) do if type(t) == "string" then L[#L + 1] = "\226\128\162  " .. t end end end end
local function classText()
  local d = def(); if not d then return "No class guide for your class." end
  local L = {}; put(L, d.name or "Your class", d.overview)
  local r = d.roleText or {}
  for _, k in ipairs({ { "DPS", "Damage" }, { "TANK", "Tank" }, { "HEAL", "Healer" } }) do local t = r[k[1]]; if type(t) == "table" then local o = {}; for i = 2, #t do o[#o + 1] = t[i] end put(L, k[2], o) end end
  return table.concat(L, "\n")
end
local function fightText()
  local d = def(); if not d then return "No class guide for your class." end
  local function steps(list)
    local o = {}
    for _, s in ipairs(type(list) == "table" and list or {}) do
      local names, seen = {}, {}
      for _, sp in ipairs(s.spells or {}) do if type(sp[1]) == "string" and not seen[sp[1]] then seen[sp[1]] = true; names[#names + 1] = sp[1] end end
      o[#o + 1] = "|cffffe9a0" .. (#names > 0 and table.concat(names, " / ") or s.spell or (s.pet and "Pet: Attack") or s.label or "") .. "|r" .. (s.why and (": " .. s.why) or "")
    end
    return o
  end
  local L, c = {}, d.castOrder or {}
  put(L, "Order", steps(c.steps)); put(L, "After", steps(c.after)); put(L, "Sometimes", steps(c.situational)); put(L, "Leveling", d.levelTips)
  put(L, "Danger", { d.deathTip, d.runawayTip })
  L[#L + 1] = " "; L[#L + 1] = "|cffaaaaaaWhat to press (Combat) follows the fight live for your level and talents.|r"
  return table.concat(L, "\n")
end
local function statText()
  local d = def(); if not d then return "No class guide for your class." end
  local L = {}; put(L, "Priority", d.statPriority)
  do      -- 5.0.834: the values Mentor scores your gear with, for your job and level
    ns.Load("items"); local okW, list, _, goal = pcall(function() if ns.Gear and ns.Gear.Worth then return ns.Gear.Worth() end end)
    if okW and type(list) == "table" and #list > 0 then
      local o = {}; for i, e in ipairs(list) do if i <= 12 then o[#o + 1] = ("|cffffe9a0%d %s|r: %.1f"):format(e[3], e[1], e[2]) end end
      o[#o + 1] = "|cff9aa0aePoints each gives an item, for you at your level. Crit, hit and haste grow in worth up to 60.|r"
      put(L, "Worth now (" .. (({ SOLO = "solo", DPS = "damage", TANK = "tank", HEAL = "healing", SURV = "survival", ARCANE = "arcane" })[goal or ""] or "you") .. ")", o)
    end
  end
  local ks, o = {}, {}; for k in pairs(d.statNotes or {}) do ks[#ks + 1] = k end table.sort(ks); for _, k in ipairs(ks) do o[#o + 1] = "|cffffe9a0" .. k .. "|r: " .. tostring(d.statNotes[k]) end
  put(L, "Stats", o); return table.concat(L, "\n")
end

-- ---------- the window ----------
local function tabs()
  local t, c = {}, classTok()
  if c == "WARLOCK" then t[#t + 1] = { "dem", "Demons" }; t[#t + 1] = { "grim", "Grimoires" } end
  if c == "HUNTER" then t[#t + 1] = { "fam", "Pet families" } end
  if def() then t[#t + 1] = { "class", "Class" }; t[#t + 1] = { "fight", "Fight" }; t[#t + 1] = { "stat", "Stats" } end
  t[#t + 1] = { "weap", "Weapons" }
  return t
end
function G.Paint()
  local f = win; if not (f and f:IsShown()) then return end
  local ok = false; for _, t in ipairs(tabs()) do if t[1] == view then ok = true end end
  if not ok then view = tabs()[1][1] end
  for _, b in ipairs(f.tabs) do b:SetShown(false) end
  for i, t in ipairs(tabs()) do local b = f.tabs[i]; b:SetLabel(t[2]); b.key = t[1]; b:SetSelected(t[1] == view); b:Show() end
  for _, b in ipairs(f.pick) do b:Hide() end
  local bw = tonumber(f.body:GetWidth()) or 0; if bw < 200 then bw = 504 end      -- narrow (a tab of the main window): the buttons wrap
  local row = {}; for _, b in ipairs(f.tabs) do if b:IsShown() then row[#row + 1] = b end end
  local top = 6 - (tonumber(W.Flow(row, 0, 0, bw, 4, 22)) or -22); local per = math.max(3, math.min(6, math.floor((bw + 4) / 78)))
  local items = {}
  if view == "grim" then for _, d in ipairs(DEMONS) do items[#items + 1] = { d, d } end
  elseif view == "fam" then for _, id in ipairs(famIds()) do items[#items + 1] = { id, C().families[id].name } end end
  for i, it in ipairs(items) do
    local b = f.pick[i]
    if not b then b = W.Button(f.body, "", function(s) if view == "grim" then demon = s.val else fam = s.val end G.Paint() end, 74, 18); f.pick[i] = b end
    b.val = it[1]; b:SetLabel(it[2]); b:ClearAllPoints(); b:SetPoint("TOPLEFT", ((i - 1) % per) * 78, -top - math.floor((i - 1) / per) * 20); b:Show()
    b:SetSelected((view == "grim" and demon == it[1]) or (view == "fam" and fam == it[1]))
  end
  local rows = math.ceil(#items / per)
  f.scroll:ClearAllPoints(); f.scroll:SetPoint("TOPLEFT", 0, -top - 2 - rows * 20); f.scroll:SetPoint("BOTTOMRIGHT", f.body, "BOTTOMRIGHT", -6, 4)   -- the window decides the height, so the text can never run below it
  local okT, txt = pcall(function() return view == "dem" and demonText() or view == "grim" and grimoireText() or view == "fam" and familyText() or view == "class" and classText() or view == "fight" and fightText() or view == "stat" and statText() or weaponText() end)
  if not okT then ns.Err("classguide text", txt); txt = "Mentor could not build this page. The error was saved (Dev tools)." end
  -- fixed widths: a scroll frame has no size until the game lays it out, and a text given a zero or negative width wraps one letter per line (that froze the game)
  local tw = 460; if f.am5tab then local bw2 = tonumber(f.body:GetWidth()) or 0; if bw2 > 200 then tw = bw2 - 24 end end      -- as a tab: the width of the page
  f.child:SetWidth(tw + 8); local h = W.TextCards(f.child, txt, tw)      -- 5.0.751: a card for every part instead of one long text
  f.child:SetHeight(math.min(h, 20000) + 10)
  local need = math.max(150, math.min(480, math.floor(h + 56 + top + rows * 20))); if f.fullH ~= need and not f.dragging then f.fullH = need; f:Apply() end      -- as tall as its text
  f.scroll:SetVerticalScroll(0)
end
function G.Open()
  if not win then
    local f = W.New({ key = "classguide", title = "My class", w = 520, h = 440 }); win = f; f.tabs, f.pick = {}, {}; f.TabPaint = function() G.Paint() end
    for i = 1, 6 do local b = W.Button(f.body, "", function(s) view = s.key; G.Paint() end, 78, 20); b:SetPoint("TOPLEFT", (i - 1) * 82, 0); f.tabs[i] = b end
    f.scroll = CreateFrame("ScrollFrame", nil, f.body); f.child = CreateFrame("Frame", nil, f.scroll); f.child:SetSize(480, 100); f.scroll:SetScrollChild(f.child)
    f.scroll:EnableMouseWheel(true)
    f.scroll:SetScript("OnMouseWheel", function(s, d) local max = math.max(0, (tonumber(f.child:GetHeight()) or 0) - (tonumber(s:GetHeight()) or 0)); s:SetVerticalScroll(math.max(0, math.min(max, s:GetVerticalScroll() - d * 40))) end)
  end
  win:Show()
  local ok, e = pcall(G.Paint)       -- a paint error is reported quietly (Dev tools > errors) instead of reaching the game's error screen
  if not ok then ns.Err("classguide paint", e) end
end

-- ---------- warlock vendor tags: BUY #n / Already known / Skip / Level ----------
local tags = {}
local function merchantName(i)
  local link = A.Safe(_G.GetMerchantItemLink, i)
  local info = type(link) == "string" and A.ItemInfo(link)
  return info and info.name or nil
end
function G.PaintVendor()
  for _, o in pairs(tags) do o:Hide() end
  local mf = _G.MerchantFrame
  if not (classTok() == "WARLOCK" and S.Get("classguide", "vendorTags") and mf and mf.IsShown and mf:IsShown() == true) then return end
  local D = C(); if not D then return end
  local byName = {}; for _, g in ipairs(D.grimoires) do byName[g[2]] = g end
  local count = A.Num(A.Safe(_G.GetMerchantNumItems)) or 0
  local votes = {}
  for i = 1, math.min(count, 150) do local nm = merchantName(i); local g = nm and byName[nm]; if g then votes[g[3]] = (votes[g[3]] or 0) + 1 end end
  local dm, best; for d, n in pairs(votes) do if not best or n > best then dm, best = d, n end end
  if not dm then return end
  local now, _, _, status = G.Plan(dm); if not now then return end
  local per, page = tonumber(_G.MERCHANT_ITEMS_PER_PAGE) or 10, tonumber(mf.page) or 1
  for i = 1, per do
    local btn = _G["MerchantItem" .. i .. "ItemButton"]
    if btn and btn.IsShown and btn:IsShown() == true then
      local nm = merchantName((page - 1) * per + i); local g = nm and byName[nm]; local st = g and status[nm]
      if st then
        local o = tags[i]
        if not o then
          o = CreateFrame("Frame", nil, btn); o:EnableMouse(false); o:SetFrameStrata("DIALOG"); o:SetHeight(14)
          o.bg = o:CreateTexture(nil, "BACKGROUND"); o.bg:SetAllPoints(); o.bg:SetColorTexture(0, 0, 0, .8)
          o.fs = o:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall"); o.fs:SetPoint("CENTER"); tags[i] = o
          o.pet = o:CreateTexture(nil, "OVERLAY"); o.pet:SetSize(17, 17); o.pet:SetPoint("BOTTOMLEFT", btn, "BOTTOMLEFT", 0, 14); o.pet:SetTexCoord(.08, .92, .08, .92)
        end
        o.pet:SetTexture(ns.Api.DEMONICON[g[3]])
        local txt, r, gg, b
        if st.kind == "now" and st.worth == 3 then txt, r, gg, b = "Can wait", .7, .7, .75
        elseif st.kind == "now" then txt, r, gg, b = ("BUY #%d of %d"):format(st.n, #now), .4, 1, .4
        elseif st.kind == "known" then txt, r, gg, b = "Already known", .6, .6, .6
        elseif st.kind == "higher" then txt, r, gg, b = "Higher rank known", .6, .6, .6
        elseif st.kind == "skip" then txt, r, gg, b = "Skip: a higher rank is better", .8, .6, .3
        else txt, r, gg, b = "Level " .. tostring(g[6] or "?"), 1, .8, .2 end
        o.fs:SetText(txt); o.fs:SetTextColor(r, gg, b); o:SetWidth(math.min(150, math.max(60, (o.fs:GetStringWidth() or 60) + 10)))
        o:ClearAllPoints(); o:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", 0, 0); o:Show()
      end
    end
  end
end
local active = false
function G.Apply()
  local on = ns.Modules.IsOn("classguide") and classTok() == "WARLOCK"
  if on and not active then
    active = true
    for _, e in ipairs({ "LEARNED_SPELL_IN_TAB", "SPELLS_CHANGED", "UNIT_PET" }) do ns.Ev.On(e, "classguide", function(_, unit) if e == "UNIT_PET" and unit ~= "player" then return end lastScan = 0; ns.Ev.Coalesce("cgscan", 3, function() G.Scan(true) end) end) end
    ns.Ev.On("MERCHANT_SHOW", "classguide", function() ns.Ev.Coalesce("cgvendor", .3, G.PaintVendor) end)
    ns.Ev.On("MERCHANT_UPDATE", "classguide", function() ns.Ev.Coalesce("cgvendor", .3, G.PaintVendor) end)
    ns.Ev.On("MERCHANT_CLOSED", "classguide", function() for _, o in pairs(tags) do o:Hide() end end)
    ns.Sched.After(10, function() G.Scan(true) end)
  elseif not on and active then
    active = false
    for _, e in ipairs({ "LEARNED_SPELL_IN_TAB", "SPELLS_CHANGED", "UNIT_PET", "MERCHANT_SHOW", "MERCHANT_UPDATE", "MERCHANT_CLOSED" }) do ns.Ev.Off(e, "classguide") end
    for _, o in pairs(tags) do o:Hide() end
  end
end
function G.OnLogin() G.Apply() end
function G.Status()
  local n = 0; for _ in pairs(known()) do n = n + 1 end
  return ("class guide: class %s, listening %s, demon spells remembered %d, class data %s"):format(classTok() or "?", active and "yes" or "no", n, ns.ClassGuideData and "loaded" or "not loaded")
end
function G.Preview()
  ns.Preview.Show("classguide", "Class guide preview", function(p)
    p:Box(0, 0, 230, 70, .09, .09, .12, .96); p:Text(8, 6, "Grimoire of Firebolt (Rank 3)", .62, .85, 1, 220); p:Text(8, 26, "BUY #1 of 2", .4, 1, .4); p:Text(8, 46, "Seduction: level 26", 1, .8, .2)
  end)
end
S.Define("classguide", {
  { key = "vendorTags", default = true, kind = "check", class = "WARLOCK", label = "Tag grimoires at vendors", tip = "A small tag on each grimoire a vendor sells: BUY #1, Already known, Skip, or the level you need. Warlock only; it never buys anything.", tab = "Warlock", preview = true },
})
ns.Mark("Class/ClassGuide")

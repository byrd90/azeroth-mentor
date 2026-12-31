-- Keys: which key each of your spells should sit on. Suggestions; KeyWrite.lua writes them only when you turn on "Let Mentor change my keys".
-- Every spell has a job (KeyRoles.lua) and every key has a reach score (how easy it is with your hand on W A S D). The most-pressed
-- spells get the easiest keys; long buffs, summons and far-away jobs never get the main keys; mounts, tracking, conjure and
-- professions get no key. One key per spell, no key twice. Once Mentor shows an idea for a spell it stays on that key until you press
-- "Make a fresh plan"; a spell you learn later takes a free key. The plan never looks at what is on your keys now, so everyone
-- with the same class and spells gets the same one.
local ns = AzerothMentor5NS
local K = {}
ns.Keys = K
local S, A, W = ns.Settings, ns.Api, ns.Window
local function get(k) return S.Get("keys", k) end
local function db()
  AzerothMentor5DB.m = AzerothMentor5DB.m or {}
  local d = AzerothMentor5DB.m.keys or {}; AzerothMentor5DB.m.keys = d
  d.ideas = d.ideas or {}
  return d
end

-- ---------- keys: how easy each one is to reach ----------
K.SCORE = {
  ["1"] = 100, ["2"] = 99, ["3"] = 98, Q = 97, E = 96, R = 95, F = 94,
  ["4"] = 86, T = 83, G = 81, Z = 80, X = 79, V = 78, ["5"] = 76, ["`"] = 70, C = 74,
  ["SHIFT-1"] = 72, ["SHIFT-2"] = 71, ["SHIFT-3"] = 70, ["SHIFT-Q"] = 69, ["SHIFT-E"] = 68, ["SHIFT-R"] = 67, ["SHIFT-F"] = 66,
  ["SHIFT-Z"] = 64, ["SHIFT-4"] = 63, ["SHIFT-X"] = 62, ["SHIFT-V"] = 61, ["SHIFT-T"] = 60, ["SHIFT-G"] = 59, ["SHIFT-C"] = 58, ["6"] = 57, ["SHIFT-5"] = 56,
  ["CTRL-Q"] = 50, ["CTRL-E"] = 49, ["CTRL-R"] = 48, ["CTRL-F"] = 47, ["CTRL-Z"] = 46, ["CTRL-X"] = 45, ["CTRL-V"] = 44, ["CTRL-T"] = 43, ["CTRL-G"] = 42,
  ["CTRL-1"] = 54, ["CTRL-2"] = 53, ["CTRL-3"] = 52, ["CTRL-4"] = 51, ["CTRL-5"] = 41,
  ["ALT-1"] = 40, ["ALT-2"] = 39, ["ALT-3"] = 38, ["ALT-4"] = 37, ["ALT-Q"] = 36, ["ALT-E"] = 35, ["ALT-R"] = 34, ["ALT-F"] = 33, ["ALT-T"] = 32, ["ALT-G"] = 31,
  ["7"] = 30, ["8"] = 28, ["9"] = 26, ["0"] = 24, ["SHIFT-6"] = 22, Y = 20, H = 19,
}
local ORDER = {}   -- every key, easiest first
for k in pairs(K.SCORE) do ORDER[#ORDER + 1] = k end
table.sort(ORDER, function(a, b) if K.SCORE[a] ~= K.SCORE[b] then return K.SCORE[a] > K.SCORE[b] end return a < b end)
-- 1 = easiest (next to W), 2 = easy, 3 = Shift + an easy key, 4 = Ctrl + a key, 5 = far away
function K.Tier(key)
  if not key then return 5 end
  if key:find("^SHIFT%-") then return key == "SHIFT-6" and 5 or 3 end
  if key:find("^CTRL%-") then return 4 end
  if key:find("^ALT%-") then return 5 end
  local s = K.SCORE[key] or 0
  if s >= 90 then return 1 elseif s >= 70 then return 2 elseif s >= 55 then return 3 end
  return 5
end
local PRIME = { ["1"] = true, ["2"] = true, ["3"] = true, Q = true, E = true, R = true, F = true }
local PANEL = { B = true, C = true, H = true, I = true, J = true, K = true, L = true, M = true, N = true, O = true, P = true, U = true, Y = true }
local MOVEQE = { Q = true, E = true }
local PETBAR = { ["CTRL-1"] = true, ["CTRL-2"] = true, ["CTRL-3"] = true, ["CTRL-4"] = true, ["CTRL-5"] = true, ["CTRL-6"] = true, ["CTRL-7"] = true }
function K.Pretty(key) return (tostring(key or ""):gsub("^SHIFT%-", "Shift+"):gsub("^CTRL%-", "Ctrl+"):gsub("^ALT%-", "Alt+")) end

-- ---------- what a spell is for ----------
local PRIME_OK = { core = true, dot = true, shortcd = true, execute = true, aoe = true, interrupt = true, stun = true }
local NOKEY = { noncombat = true, passive = true }
local PREF = {
  interrupt = { "V", "4", "T", "G", "5" }, stun = { "T", "G", "4", "5", "SHIFT-T" },
  cc = { "SHIFT-Q", "SHIFT-E", "SHIFT-R", "SHIFT-F", "G", "T", "SHIFT-V", "SHIFT-C", "SHIFT-G" },
  defensive = { "Z", "SHIFT-Z", "CTRL-Z", "SHIFT-1", "SHIFT-2" }, mobility = { "X", "SHIFT-X", "CTRL-X" },
  heal = { "5", "SHIFT-3", "SHIFT-R", "SHIFT-F", "CTRL-Q", "CTRL-E" }, burst = { "SHIFT-1", "SHIFT-2", "SHIFT-3", "SHIFT-4", "4", "5" },
  stance = { "`", "SHIFT-1", "SHIFT-2", "SHIFT-3", "SHIFT-4" }, pet = { "CTRL-Q", "CTRL-E", "CTRL-R", "CTRL-F" },
  totem = { "SHIFT-Q", "SHIFT-E", "SHIFT-R", "SHIFT-F", "SHIFT-4", "SHIFT-T", "SHIFT-G", "CTRL-Q", "CTRL-E", "CTRL-R", "CTRL-F" },
  aspect = { "SHIFT-T", "SHIFT-G", "CTRL-T", "CTRL-G", "ALT-1", "ALT-2", "ALT-3", "ALT-4" },
  utility = { "6", "SHIFT-C", "SHIFT-V", "CTRL-V", "SHIFT-5", "CTRL-X", "CTRL-T", "CTRL-G" },
  buff = { "ALT-1", "ALT-2", "ALT-3", "ALT-4", "ALT-Q", "ALT-E", "ALT-R", "ALT-F", "ALT-T", "ALT-G", "7", "8", "9", "0" },
  taunt = { "T", "G", "4" },
}
PREF.petsummon = PREF.buff
-- which tiers a job may fall back to when its favourite keys are taken
local TIERS = { core = { 1, 2, 3, 4 }, dot = { 1, 2, 3, 4 }, shortcd = { 1, 2, 3, 4 }, execute = { 1, 2, 3, 4 }, aoe = { 1, 2, 3, 4 },
  interrupt = { 2, 3, 1, 4 }, stun = { 2, 3, 1, 4 }, cc = { 3, 2, 4, 5 }, defensive = { 2, 3, 4 }, mobility = { 2, 3, 4 }, heal = { 3, 4, 2 },
  burst = { 3, 2, 4, 5 }, stance = { 3, 2, 4 }, pet = { 4, 3 }, totem = { 3, 4, 5 }, aspect = { 3, 4, 5 }, utility = { 3, 4, 5 },
  buff = { 5 }, petsummon = { 5 }, taunt = { 2, 3 } }
-- order of picking: the main fight buttons claim the easiest keys first, then the keys that must be fast, then the rest
local PHASE = { core = 1, dot = 1, shortcd = 1, execute = 1, aoe = 1, interrupt = 2, stun = 2, defensive = 2, mobility = 2, taunt = 2,
  heal = 4, burst = 4, cc = 4, stance = 4, pet = 4, totem = 4, aspect = 5, utility = 5, buff = 6, petsummon = 6 }
-- keys with one job in every guide: V stops spells, Z saves you, X moves you. Nothing else is put there.
local RESERVED = { V = { interrupt = true, stun = true }, Z = { defensive = true }, X = { mobility = true } }
local GUESS = {
  { "^Track ", "noncombat" }, { "^Find ", "noncombat" }, { "^Teleport", "noncombat" }, { "^Portal", "noncombat" }, { "^Conjure", "noncombat" },
  { "^Create ", "noncombat" }, { "^Ritual of", "noncombat" }, { "Hearthstone", "noncombat" }, { "^Summon .*[Hh]orse", "noncombat" },
  { "^Summon .*steed", "noncombat" }, { "^Summon Charger", "noncombat" }, { "^Pick Lock", "noncombat" }, { "Fishing", "noncombat" }, { "Cooking", "noncombat" },
  { "First Aid", "noncombat" }, { "Smelting", "noncombat" }, { "Disenchant", "noncombat" }, { "Prospecting", "noncombat" }, { "Campfire", "noncombat" },
  { "^Resurrect", "noncombat" }, { "^Revive", "noncombat" }, { "^Redemption", "noncombat" }, { "^Ancestral Spirit", "noncombat" },
  { "^Aspect of", "aspect" }, { " Aura$", "aspect" }, { "^Blessing of", "buff" }, { " Weapon$", "buff" }, { " Poison$", "buff" }, { " Armor$", "buff" },
  { "^Mark of", "buff" }, { " Totem$", "totem" }, { " Form$", "stance" }, { " Stance$", "stance" }, { "^Summon ", "petsummon" },
}
local DRUID_BEAR = { Maul = true, Swipe = true, ["Demoralizing Roar"] = true, Bash = true, Growl = true, Enrage = true, ["Frenzied Regeneration"] = true,
  Lacerate = true, ["Challenging Roar"] = true, ["Feral Charge"] = true, ["Bear Form"] = true, ["Dire Bear Form"] = true, Mangle = true }
local DRUID_CAT = { Ravage = true, Cower = true, Claw = true, Shred = true, Rake = true, Rip = true, ["Ferocious Bite"] = true, ["Tiger's Fury"] = true, Pounce = true, Prowl = true, Dash = true, ["Cat Form"] = true }

local function classTok() local _, t = A.Safe(_G.UnitClass, "player"); return type(t) == "string" and t or nil end
local function level() return A.Num(A.Safe(_G.UnitLevel, "player")) or 1 end
-- the goal you picked in Talents (SOLO, DPS, TANK, HEAL) decides your role
function K.Goal(class)
  local g = AzerothMentor5DB and AzerothMentor5DB.m and AzerothMentor5DB.m.talents and AzerothMentor5DB.m.talents.goal and AzerothMentor5DB.m.talents.goal[class]
  if type(g) ~= "string" then local d = ns.ClassData and ns.ClassData.classes[class]; g = d and d.defaultGoal or "SOLO" end
  return g
end
function K.Role(goal) return goal == "TANK" and "TANK" or goal == "HEAL" and "HEAL" or "DPS" end

-- returns category, weight, from ("data" | "guess")
function K.Job(name, class, role, goal)
  local R = ns.KeyRoles or {}
  local row = (R[class or ""] or {})[name] or (R.ANY or {})[name]
  local cat, w, from
  if row then cat, w, from = row[1], row[2], "data"
  else
    for _, g in ipairs(GUESS) do if name:find(g[1]) then cat = g[2]; break end end
    if not cat then cat, w = "core", 55 end
    w = w or 30; from = "guess"
  end
  if role == "HEAL" and (cat == "core" or cat == "dot" or cat == "shortcd" or cat == "execute" or cat == "aoe") then w = w - 35 end
  if cat == "heal" and role == "HEAL" then cat, w = "core", w + 25 end
  if (cat == "tank" or cat == "taunt") and role == "TANK" then cat = (cat == "tank") and "core" or "taunt"; w = w + 10
  elseif cat == "tank" then cat, w = "utility", math.min(w, 45)
  elseif cat == "taunt" then cat, w = "utility", math.min(w, 35) end
  if class == "DRUID" then
    if DRUID_BEAR[name] then w = w + (goal == "TANK" and 12 or (goal == "SOLO" and -5 or -45)) end
    if DRUID_CAT[name] then w = w + (goal == "SOLO" and 10 or (goal == "TANK" and -10 or -45)) end
    local off = (DRUID_BEAR[name] and goal ~= "TANK" and goal ~= "SOLO") or (DRUID_CAT[name] and goal ~= "SOLO")
    if off and cat ~= "stance" and cat ~= "mobility" and cat ~= "defensive" and cat ~= "stun" and cat ~= "interrupt" then cat = "utility" end
  end
  if name == "Aquatic Form" then cat, w = "utility", math.min(w or 20, 20) end
  return cat, w, from
end

-- ---------- what you know ----------
local book
function K.Book()
  if book then return book end
  local out, at = {}, {}
  local tabs = A.Num(A.Safe(_G.GetNumSpellTabs))
  if tabs and _G.GetSpellTabInfo and _G.GetSpellBookItemName then
    for t = 2, math.min(tabs, 12) do   -- tab 1 is General (Attack, professions, racials)
      local _, _, off, cnt = A.Safe(_G.GetSpellTabInfo, t)
      off, cnt = A.Num(off), A.Num(cnt)
      if off and cnt then
        for i = off + 1, math.min(off + cnt, off + 400) do
          local nm = A.Safe(_G.GetSpellBookItemName, i, "spell")
          local passive = _G.IsPassiveSpell and A.Safe(_G.IsPassiveSpell, i, "spell")
          if type(nm) == "string" and passive ~= true and not at[nm] then out[#out + 1] = nm; at[nm] = true end
        end
      end
    end
  end
  -- the newer spellbook interface (what Forever uses): skill lines, then the items in each
  local SB = _G.C_SpellBook
  if #out == 0 and SB and SB.GetNumSpellBookSkillLines and SB.GetSpellBookSkillLineInfo and SB.GetSpellBookItemInfo then
    local lines = A.Num(A.Safe(SB.GetNumSpellBookSkillLines))
    local want = (_G.Enum and _G.Enum.SpellBookItemType and _G.Enum.SpellBookItemType.Spell) or 1
    if lines then
      for li = 2, math.min(lines, 20) do   -- line 1 is General
        local line = A.Safe(SB.GetSpellBookSkillLineInfo, li)
        if type(line) == "table" and type(line.numSpellBookItems) == "number" and not line.offSpecID then
          for j = 1, math.min(line.numSpellBookItems, 400) do
            local item = A.Safe(SB.GetSpellBookItemInfo, (line.itemIndexOffset or 0) + j, 0)
            if type(item) == "table" and (item.itemType == nil or item.itemType == want) and not item.isPassive and not item.isOffSpec and item.spellID then
              local nm = (_G.C_Spell and _G.C_Spell.GetSpellName and A.Safe(_G.C_Spell.GetSpellName, item.spellID)) or item.name
              if type(nm) == "string" and not at[nm] then out[#out + 1] = nm; at[nm] = true end
            end
          end
        end
      end
    end
  end
  if #out > 0 then book = out end   -- an empty read (spellbook not ready yet) is never kept
  return out
end
function K.Forget() book = nil end

-- ---------- the plan ----------
local function usable(key, petClass)
  if not key or key:match("^[WASD]$") or key == "SPACE" or key == "TAB" or key == "ESCAPE" or key == "ENTER" or key == "ALT-Z" then return false end
  if PANEL[key] and not get("panels") then return false end
  if MOVEQE[key] and get("useQE") == false then return false end
  if petClass and PETBAR[key] then return false end
  return true
end
local function fits(key, cat)
  local res = RESERVED[key]
  if res then return res[cat] == true end
  if PRIME[key] and not PRIME_OK[cat] then return false end
  return true
end
-- returns list { key, spell, cat, w, why }, noKey list { spell, cat, why }, later list { spell, level }
function K.Build()
  local class = classTok(); if not class then return {}, {}, {} end
  local goal = K.Goal(class); local role = K.Role(goal)
  local petClass = (class == "HUNTER" or class == "WARLOCK")
  local lv = level()
  local R = ns.KeyRoles or {}
  local learn = ((R.LEARN or {}).forever or {})[class] or {}
  local known, cand = {}, {}
  for _, nm in ipairs(K.Book()) do known[nm] = true end
  for nm in pairs(known) do local cat, w, from = K.Job(nm, class, role, goal); cand[#cand + 1] = { spell = nm, cat = cat, w = w, from = from } end
  -- spells everyone has (racials) count only when you know them
  local later = {}
  for nm, l in pairs(learn) do
    local row = (R[class] or {})[nm]
    if not known[nm] and tonumber(l) and tonumber(l) > lv and not (row and NOKEY[row[1]]) then later[#later + 1] = { spell = nm, level = tonumber(l) } end
  end
  table.sort(later, function(a, b) if a.level ~= b.level then return a.level < b.level end return a.spell < b.spell end)
  table.sort(cand, function(a, b)
    local pa, pb = PHASE[a.cat] or 9, PHASE[b.cat] or 9
    if pa ~= pb then return pa < pb end
    if (a.w or 0) ~= (b.w or 0) then return (a.w or 0) > (b.w or 0) end
    return a.spell < b.spell
  end)
  local d = db(); d.ideas[class] = d.ideas[class] or {}; local ideas = d.ideas[class]
  local used, out, noKey = {}, {}, {}
  -- ideas you already have stay where they are (the stable rule), unless the key is no longer allowed
  for _, c in ipairs(cand) do
    local k = ideas[c.spell]
    if k and not NOKEY[c.cat] and usable(k, petClass) and fits(k, c.cat) and not used[k] then used[k] = c.spell; c.key = k end
  end
  for _, c in ipairs(cand) do
    if NOKEY[c.cat] then noKey[#noKey + 1] = { spell = c.spell, cat = c.cat }
    elseif not c.key then
      local pick
      for _, k in ipairs(PREF[c.cat] or {}) do if not used[k] and usable(k, petClass) and fits(k, c.cat) then pick = k; break end end
      if not pick then
        for _, tier in ipairs(TIERS[c.cat] or { 3, 4, 5 }) do
          for _, k in ipairs(ORDER) do if K.Tier(k) == tier and not used[k] and usable(k, petClass) and fits(k, c.cat) then pick = k; break end end
          if pick then break end
        end
      end
      if pick then used[pick] = c.spell; c.key = pick; ideas[c.spell] = pick else noKey[#noKey + 1] = { spell = c.spell, cat = c.cat, full = true } end
    end
    if c.key then ideas[c.spell] = c.key; out[#out + 1] = c end
  end
  table.sort(out, function(a, b) if K.SCORE[a.key] ~= K.SCORE[b.key] then return (K.SCORE[a.key] or 0) > (K.SCORE[b.key] or 0) end return a.spell < b.spell end)
  return out, noKey, later
end
function K.Fresh() local class = classTok(); if class then db().ideas[class] = {} end; K.Dirty() end

local WHERE = { "an easy key right next to W", "an easy key close to your fingers", "Shift plus an easy key", "Ctrl plus a key", "a far key" }
local WHY = {
  core = "is one of the buttons you press most, so it gets %s.", dot = "is something you keep up the whole fight, so it gets %s.",
  shortcd = "is used every fight, so it gets %s.", execute = "finishes enemies off, so it gets %s.", aoe = "hits many enemies at once. It gets %s.",
  burst = "is a big button you save for hard fights. It sits on %s so you don't press it by mistake.",
  interrupt = "stops an enemy spell. You need it fast, so it gets %s.", stun = "stops an enemy right away, so it gets %s.",
  cc = "takes one enemy out of the fight for a while. It goes on %s.",
  defensive = "saves you when things go wrong. Your safety buttons live together on Z and Shift, so it gets %s.",
  mobility = "moves you. Movement buttons live together on X, so it gets %s.", heal = "heals you. It gets %s, close to your other safety buttons.",
  taunt = "makes enemies hit you instead of your friends. Tanks need it fast, so it gets %s.", stance = "is a stance or form you switch to in fights, so it gets %s.",
  pet = "looks after your pet. It sits on %s, next to your pet's own keys (Ctrl+1 to Ctrl+4).", totem = "is a totem you drop in fights. Totems live together on %s.",
  aspect = "is set once and left on, so it goes on %s, never on your main keys.", utility = "is useful now and then, so it gets %s.",
  buff = "is a long buff you cast before fights. It doesn't need a fast key, so it goes on %s.", petsummon = "is cast before fights, out of combat, so it goes on %s.",
}
local NOWHY = { noncombat = "has no key: it is a mount, tracking, conjure, profession or out-of-combat spell. Click it from a bar.", passive = "is passive: nothing to press." }
function K.Why(e)
  if e.key then return ("%s %s"):format(e.spell, (WHY[e.cat] or "gets %s."):format(WHERE[K.Tier(e.key)] or "a key")) end
  return ("%s %s"):format(e.spell, NOWHY[e.cat] or "had no free key left that suits its job.")
end

-- ---------- window ----------
local win
local ROWS, RH = 16, 22
local TABS = { { "plan", "Plan" }, { "nokey", "No key" }, { "later", "Later" } }
local view, off = "plan", 0
local JOBNAME = { core = "Main", dot = "Damage over time", shortcd = "Short cooldown", execute = "Finisher", aoe = "Area damage", burst = "Big cooldown", interrupt = "Interrupt", stun = "Stun",
  cc = "Crowd control", defensive = "Defensive", mobility = "Movement", heal = "Heal", taunt = "Taunt", stance = "Stance or form", pet = "Pet", totem = "Totem", aspect = "Aspect or aura",
  utility = "Utility", buff = "Buff", petsummon = "Pet summon", noncombat = "Out of combat", passive = "Passive" }
function K.Lines()
  local plan, noKey, later = K.Build(); local lines = {}
  if view == "plan" then
    for _, e in ipairs(plan) do lines[#lines + 1] = { ("|cff9fd8ff%-9s|r %s"):format(K.Pretty(e.key), e.spell), (JOBNAME[e.cat] or e.cat) .. ": " .. K.Why(e), e } end
  elseif view == "nokey" then
    for _, e in ipairs(noKey) do lines[#lines + 1] = { e.spell, K.Why(e), e } end
  else
    if get("later") ~= false then for _, e in ipairs(later) do lines[#lines + 1] = { e.spell, "learned at level " .. e.level .. ". No key is held for it yet." } end end
  end
  return lines
end
function K.Paint()
  local f = win; if not (f and f:IsShown()) then return end
  local lines = K.Lines(); off = math.max(0, math.min(off, math.max(0, #lines - ROWS)))
  for _, b in ipairs(f.tabs) do b:SetSelected(b.key == view) end
  for i = 1, ROWS do local r, e = f.rows[i], lines[off + i]; if e then r:Show(); r.a:SetText(e[1]); r.b:SetText(e[2]); r.bg:SetAlpha((i % 2 == 0) and .05 or 0) else r:Hide() end end
  f.empty:SetShown(#lines == 0); f.empty:SetText(view == "later" and "Nothing left to learn that needs a key." or "Nothing to show yet.")
  local nh = 100 + math.max(math.min(#lines - off, ROWS), 5) * RH + 56      -- fit the height to the lines shown
  if f.fullH ~= nh then f.fullH = nh; if f.Apply then pcall(f.Apply, f) end end
  f.count:SetText(("%d-%d of %d"):format(#lines > 0 and off + 1 or 0, math.min(#lines, off + ROWS), #lines))
end
function K.Dirty() if win and win:IsShown() then K.Paint() end if K.Board then K.Board.Dirty() end end
function K.Open()
  if not win then
    local f = W.New({ key = "keys", title = "Keys", w = 640, h = 100 + ROWS * RH + 56 }); win = f; f.rows, f.tabs = {}, {}
    for i, t in ipairs(TABS) do
      local b = W.Button(f.body, t[2], function() view = t[1]; off = 0; K.Paint() end, 80, 20); b.key = t[1]; b:SetPoint("TOPLEFT", (i - 1) * 84, 0); f.tabs[i] = b
    end
    local function say(r, why) local t = ns.Keys.Write.Text(r, why); f.status:SetText(t or ""); K.Dirty() end
    local wr = W.Button(f.body, "Write plan", function() say(K.Write.Run()) end, 84, 20); wr:SetPoint("TOPRIGHT", -270, 0)
    W.Tip(wr, "Write plan", "Puts each spell on its key and removes the extra copies of a spell (keeps the one on its planned key). Needs \"Let Mentor change my keys\" on. Never in a fight; keys another command uses are kept.")
    local un = W.Button(f.body, "Undo", function() local n, why = K.Write.Undo(); say(nil, n and ("Undid " .. n .. " change(s).") or why) end, 64, 20); un:SetPoint("TOPRIGHT", -204, 0)
    W.Tip(un, "Undo", "Takes back the last Write plan.")
    local pb = W.Button(f.body, "Put back", function() local n, why = K.Write.PutBack(); say(nil, n and ("Put back " .. n .. " change(s).") or why) end, 66, 20); pb:SetPoint("TOPRIGHT", -134, 0)
    W.Tip(pb, "Put back", "Undoes every Write plan since you logged in, so the keys are as they were.")
    f.status = f.body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); f.status:SetPoint("BOTTOMRIGHT", -4, 6); f.status:SetWidth(380); f.status:SetJustifyH("RIGHT")
    local rx = W.Button(f.body, "Remove extras", function() local n, why = K.Write.RemoveExtras(); say(nil, n and ("Removed " .. n .. " extra copy(ies).") or why) end, 104, 20); rx:SetPoint("BOTTOMLEFT", 2, 28)
    W.Tip(rx, "Remove extras", "Finds a spell on more than one key and removes the extra copies, keeping the one on Mentor's planned key. Asks first (press twice). Undo puts them back. Never in a fight.")
    local kb = W.Button(f.body, "Key Bindings", function() local ok, why = K.Write.OpenBindings(); if not ok then say(nil, why) end end, 96, 20); kb:SetPoint("BOTTOMLEFT", 110, 28)
    W.Tip(kb, "Key Bindings", "Opens the game's own Key Bindings window.")
    local fresh = W.Button(f.body, "Make a fresh plan", function() K.Fresh() end, 128, 20); fresh:SetPoint("TOPRIGHT", -2, 0)
    W.Tip(fresh, "Make a fresh plan", "Forgets the ideas shown here and plans every spell again. Your real keys do not change: Mentor only suggests.")
    for i = 1, ROWS do
      local r = CreateFrame("Frame", nil, f.body); r:SetHeight(RH); r:SetPoint("TOPLEFT", 0, -28 - (i - 1) * RH); r:SetPoint("RIGHT", f.body, "RIGHT", -2, 0)
      r.bg = W.fill(r, "BACKGROUND", { 1, 1, 1 }, 0); r.bg:SetAllPoints()
      r.a = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); r.a:SetPoint("LEFT", 6, 0); r.a:SetWidth(190); r.a:SetJustifyH("LEFT"); r.a:SetWordWrap(false)
      r.b = r:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); r.b:SetPoint("LEFT", 202, 0); r.b:SetPoint("RIGHT", -4, 0); r.b:SetJustifyH("LEFT"); r.b:SetWordWrap(false)
      f.rows[i] = r
    end
    f.empty = f.body:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); f.empty:SetPoint("TOPLEFT", 8, -36)
    f.count = f.body:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); f.count:SetPoint("BOTTOMLEFT", 2, 6)
    local kb = W.Button(f.body, "Key picture", function() K.Board.Open() end, 90, 20); kb:SetPoint("BOTTOMLEFT", 110, 2)
    W.Tip(kb, "Key picture", "A keyboard drawn from your plan: what Mentor suggests for each key and what is on it now. Drop a spell on a key or right-click a key to clear it (needs \"Let Mentor change my keys\").")
    f:EnableMouseWheel(true); f:SetScript("OnMouseWheel", function(_, d) off = math.max(0, off - d * 3); K.Paint() end)
  end
  K.Forget(); win:Show(); K.Paint()
  -- the key picture opens beside the Keys window (setting: Open the key picture with this window)
  if ns.Settings.Get("keys", "withPicture") ~= false and K.Board and K.Board.Open then pcall(K.Board.Open) end
end

-- 5.0.796: a spell you just learned goes on its planned key by itself (settings: Change keys and New spells). Only the new spell is written.
-- The first look at a character only remembers what it knows; nothing is written then.
local function seenNow()
  local g = _G.UnitGUID and A.Safe(_G.UnitGUID, "player"); if type(g) ~= "string" then return nil end
  local list = K.Book(); if #list == 0 then return nil end
  local d = db(); d.seen = d.seen or {}
  local s = d.seen[g]
  if not s then s = {}; for _, nm in ipairs(list) do s[nm] = true end d.seen[g] = s; return s, {} end
  local new = {}
  for _, nm in ipairs(list) do if not s[nm] then new[#new + 1] = nm end end
  return s, new
end
K.autoLog = {}
local function note(t) K.autoLog[#K.autoLog + 1] = t; if #K.autoLog > 12 then table.remove(K.autoLog, 1) end end
function K.AutoNew()
  K.Forget()
  local s, new = seenNow(); if not s or #new == 0 then return end
  local can = get("auto") ~= false and K.Write and K.Write.Allowed()
  if not can then for _, nm in ipairs(new) do s[nm] = true end note(("learned %s: not written (%s)"):format(table.concat(new, ", "), get("auto") == false and "New spells is off" or "Change keys is off")); return end
  if A.InCombat() then K.autoWait = true; return end      -- written when the fight ends
  local only = {}; for _, nm in ipairs(new) do only[nm] = true; s[nm] = true end
  local r, why = K.Write.Run(only)
  if not r then note(("learned %s: not written (%s)"):format(table.concat(new, ", "), tostring(why))); return end
  local parts = {}
  for _, e in ipairs((K.Build())) do if only[e.spell] then parts[#parts + 1] = e.spell .. " on " .. K.Pretty(e.key) end end
  note(("learned %s: %d written, %d already there, %d kept, %d failed"):format(table.concat(new, ", "), r.written, r.same, #r.kept, r.failed))
  if r.written > 0 and #parts > 0 and ns.Say then ns.Say("Keys: " .. table.concat(parts, ", ") .. ". Undo in the Keys window.")
  elseif #r.kept > 0 and ns.Say then ns.Say("Keys: " .. table.concat(new, ", ") .. " was not put on a key (" .. table.concat(r.kept, ", ") .. " is used by something else). Open Keys to place it.") end
end
local active = false
function K.Apply()
  local on = ns.Modules.IsOn("keys")
  if on and not active then
    active = true
    for _, e in ipairs({ "SPELLS_CHANGED", "LEARNED_SPELL_IN_TAB", "PLAYER_LEVEL_UP" }) do ns.Ev.On(e, "keys", function() K.Forget(); ns.Ev.Coalesce("keysrefresh", 0.5, K.Dirty); ns.Ev.Coalesce("keysauto", 1.5, K.AutoNew) end) end
    ns.Ev.On("PLAYER_REGEN_ENABLED", "keys", function() if K.autoWait then K.autoWait = nil; ns.Ev.Coalesce("keysauto", 1, K.AutoNew) end end)
    ns.Sched.After(4, function() pcall(seenNow) end)      -- remember what this character knows now
  elseif not on and active then
    active = false
    for _, e in ipairs({ "SPELLS_CHANGED", "LEARNED_SPELL_IN_TAB", "PLAYER_LEVEL_UP", "PLAYER_REGEN_ENABLED" }) do ns.Ev.Off(e, "keys") end
  end
end
function K.OnLogin() K.Apply() end
function K.Status()
  local class = classTok() or "?"
  local plan, noKey, later = K.Build()
  local first = plan[1] and ("%s on %s"):format(plan[1].spell, K.Pretty(plan[1].key)) or "nothing"
  return ("keys: %s, class %s, goal %s, %d spells with a key, %d with no key, %d to learn later, easiest key: %s, spellbook entries read: %d"):format(active and "listening" or "off", class, K.Goal(class), #plan, #noKey, #later, first, #K.Book())
    .. ("\nnew spells: auto %s, change keys %s, waiting for the fight to end %s\n"):format(tostring(get("auto") ~= false), tostring(K.Write and K.Write.Allowed() or false), tostring(K.autoWait == true))
    .. (#K.autoLog > 0 and table.concat(K.autoLog, "\n") or "no new spell seen this session")
end
function K.Preview()
  ns.Preview.Show("keys", "Keys preview", function(p)
    p:Box(0, 0, 300, 74, .09, .09, .12, .96); p:Text(8, 6, "1   Shadow Bolt", .62, .85, 1, 280); p:Text(8, 26, "V   Spell Lock", .62, .85, 1, 280); p:Text(8, 46, "Z   Soul Link", .62, .85, 1, 280)
  end)
end
S.Define("keys", {
  { key = "useQE", default = true, kind = "check", label = "Use Q and E", tip = "Use Q and E for spells. Q and E strafe in the default game keys. With this on they can hold spells; with it off no idea is put on them." },
  { key = "panels", default = false, kind = "check", label = "Window keys", tip = "Allow window keys (B C H I J K L M N O P U Y). These open the bags, map, spellbook and so on. Off by default so a spell never takes them." },
  { key = "withPicture", default = true, kind = "check", label = "Picture", tip = "Open the key picture with this window. The Keys window opens together with the key picture (a keyboard showing what Mentor suggests for each key). Close either one on its own." },
  { key = "later", default = true, kind = "check", label = "Later spells", tip = "Show spells you learn later. The Later tab lists spells at levels you have not reached. No key is held for them." },
})
ns.Mark("Keys/Keys")

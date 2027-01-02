-- NextPress 2.0.0 - API: every game read goes through here. Each read answers true / false / nil,
-- where nil means "the game hides this right now" (a secret value on Retail/Forever, or no API in this version).
-- The engine decides per condition what an unknown answer means (RULES.md, rule 4).
local ns = AzerothMentor5NS
local NP = ns.NP
local A = {}
NP.API = A
local P, num, bool, secret = NP.P, NP.num, NP.bool, NP.secret
local GetTime = GetTime

-- ===== Spellbook: known names and name -> spell ID =====
local known, idOf, nameOf = {}, {}, {}
A.known = known
local function addSpell(name, id)
  if type(name) ~= "string" or name == "" or secret(name) then return end
  known[name] = true
  if id and not idOf[name] then idOf[name] = id end
  if id then nameOf[id] = name end
end
function A.ScanBook()
  wipe(known); wipe(idOf)
  if A.CostReset then A.CostReset() end   -- a new rank or talent changes what a spell costs
  if C_SpellBook and C_SpellBook.GetNumSpellBookSkillLines and Enum and Enum.SpellBookSpellBank then
    local n = P(C_SpellBook.GetNumSpellBookSkillLines) or 0
    for l = 1, n do
      local info = P(C_SpellBook.GetSpellBookSkillLineInfo, l)
      if info and not info.shouldHide then
        local off = info.itemIndexOffset or 0
        for i = off + 1, off + (info.numSpellBookItems or 0) do
          local it = P(C_SpellBook.GetSpellBookItemInfo, i, Enum.SpellBookSpellBank.Player)
          if it and it.name and not it.isPassive and not it.isOffSpec then addSpell(it.name, it.spellID or it.actionID) end
        end
      end
    end
  end
  if GetNumSpellTabs and GetSpellTabInfo then
    for t = 1, GetNumSpellTabs() do
      local _, _, off, cnt = GetSpellTabInfo(t)
      for i = (off or 0) + 1, (off or 0) + (cnt or 0) do
        local nm = (GetSpellBookItemName and P(GetSpellBookItemName, i, BOOKTYPE_SPELL or "spell")) or (GetSpellName and P(GetSpellName, i, BOOKTYPE_SPELL or "spell"))
        local id
        if GetSpellBookItemInfo then local _, sid = P(GetSpellBookItemInfo, i, BOOKTYPE_SPELL or "spell"); id = sid end
        addSpell(nm, id)
      end
    end
  end
  -- pet spells are not needed; talents that add buttons appear in the book on every version.
end

local function infoByName(name)
  if C_Spell and C_Spell.GetSpellInfo then
    local i = P(C_Spell.GetSpellInfo, name)
    if type(i) == "table" then return i.spellID, i.iconID, i.name end
  end
  if GetSpellInfo then
    local n, _, icon, _, _, _, id = P(GetSpellInfo, name)
    return id, icon, n
  end
end
-- spell ID for a spellbook name (override-aware on modern clients)
function A.ID(name)
  if type(name) == "number" then return name end
  local id = idOf[name]
  if not id then id = infoByName(name); if id then idOf[name] = id end end
  if id and C_Spell and C_Spell.GetOverrideSpell then local o = num(P(C_Spell.GetOverrideSpell, id)); if o and o ~= id then return o end end
  return id
end
function A.KnownNames() local t = {}; for n in pairs(known) do t[#t + 1] = n end; table.sort(t); return t end
function A.Known(name)
  if not name then return false end
  if known[name] then return true end
  local id = idOf[name]
  -- 5.0.268: look the ID up here too. It used to be filled only when something else asked for it first, so the first check of a spell said "not known"
  -- (Theory picked Demonology for an Affliction warlock, and the lab's rule list showed known spells as unknown)
  if not id and type(name) == "string" then id = infoByName(name); if id then idOf[name] = id end end
  if id and IsPlayerSpell then local k = P(IsPlayerSpell, id); if k then return true end end
  return false
end
function A.Name(id)
  if not id then return nil end
  if nameOf[id] then return nameOf[id] end
  if C_Spell and C_Spell.GetSpellName then local n = P(C_Spell.GetSpellName, id); if type(n) == "string" then return n end end
  if GetSpellInfo then local n = P(GetSpellInfo, id); if type(n) == "string" then return n end end
end
function A.Icon(name)
  if not name then return nil end
  local id = A.ID(name)
  if C_Spell and C_Spell.GetSpellTexture and (id or type(name) == "string") then
    local t = P(C_Spell.GetSpellTexture, id or name); if t then return t end
  end
  if GetSpellTexture then local t = P(GetSpellTexture, id or name); if t then return t end end
  local _, icon = infoByName(name); return icon
end

-- ===== Cooldowns =====
-- Ready? true / false / nil (unknown). The global cooldown alone counts as ready.
local function readyRawFn(name)
  local id = A.ID(name)
  if C_Spell and C_Spell.GetSpellCooldown and id then
    local ok, info = pcall(C_Spell.GetSpellCooldown, id)
    if not ok or type(info) ~= "table" then return nil end
    if bool(info.isOnGCD) == true then return true end
    local act = bool(info.isActive)
    if act ~= nil then return not act end                    -- 12.0.1+: never secret
    local s, d = num(info.startTime), num(info.duration)
    if not s or not d then return nil end
    if d == 0 or d <= 1.6 then return true end
    return (s + d - GetTime()) <= 0.3
  end
  if GetSpellCooldown then
    local s, d, en = P(GetSpellCooldown, id or name)
    s, d = num(s), num(d)
    if not s or not d then return nil end
    if en == 0 then return false end
    if d == 0 or d <= 1.6 then return true end
    return (s + d - GetTime()) <= 0.3
  end
end
-- Draw a cooldown swipe on a Cooldown frame (secret-safe: duration objects on modern clients).
function A.SetSwipe(cd, name)
  if not cd or not name then return end
  local id = A.ID(name)
  if C_Spell and C_Spell.GetSpellCooldownDuration and cd.SetCooldownFromDurationObject and id then
    local ok, obj = pcall(C_Spell.GetSpellCooldownDuration, id)
    if ok and obj then if pcall(cd.SetCooldownFromDurationObject, cd, obj) then return end end
  end
  local s, d
  if C_Spell and C_Spell.GetSpellCooldown and id then
    local ok, info = pcall(C_Spell.GetSpellCooldown, id)
    if ok and type(info) == "table" then s, d = num(info.startTime), num(info.duration) end
  elseif GetSpellCooldown then s, d = P(GetSpellCooldown, id or name); s, d = num(s), num(d) end
  if s and d and d > 0 then pcall(cd.SetCooldown, cd, s, d) else pcall(cd.Clear, cd) end
end

-- ===== Usable / range =====
-- AM-PERF: cooldown answers are reused for 0.25 s; casts and cooldown events clear them at once
local rdV, rdT, rdNil = {}, {}, {}
local readyRaw = readyRawFn
-- 5.0.187: every wand shot (and auto shot) puts a lock of about 1.5 s on all your spells that the game does not flag as the global cooldown. The icon used to flip
-- between your spell and Shoot on every shot (31 flips in one recorded 98 s fight). A spell that was ready just before the shot stays "ready" through that lock;
-- a spell on a real cooldown was not ready before it, so it stays not ready.
local lockAt, rdPre = -9, {}
local AUTO_REPEAT = { ["Shoot"] = true, ["Auto Shot"] = true }
-- 5.0.674: these say "no cast time" to an add-on but still need you to stand still: the wand, and every channelled spell
local STAND = { Shoot = true }
for n in ("Drain Soul|Drain Life|Drain Mana|Rain of Fire|Hellfire|Health Funnel|Mind Flay|Mind Control|Mind Vision|Mind Soothe|Arcane Missiles|Blizzard|Evocation|Volley|Hurricane|Tranquility|Penance|Eyes of the Beast|Ritual of Summoning|Fishing"):gmatch("[^|]+") do STAND[n] = true end
function A.NeedsStand(spell) return STAND[spell] == true end
local moveAt
-- on the move for a third of a second or more (a small step to turn does not flip the icon)
function A.OnTheMove() local sp = num(P(_G.GetUnitSpeed, "player")); if not (sp and sp > 0) then moveAt = nil; return false end local now = GetTime(); moveAt = moveAt or now; return now - moveAt >= .3 end
A.AUTO_REPEAT = AUTO_REPEAT
local LOCK = 1.7
function A.Ready(name)
  local t = GetTime()
  local at = rdT[name]
  if at and t - at < 0.25 and t >= at then if rdNil[name] then return nil end return rdV[name] end
  local r = readyRaw(name)
  if t - lockAt < LOCK and t >= lockAt then
    if r == false and rdPre[name] == true and not AUTO_REPEAT[name] then r = true end
  elseif r ~= nil then rdPre[name] = r end
  rdT[name] = t; rdV[name] = r; rdNil[name] = (r == nil) or nil
  return r
end
-- called for each of your own casts: the spell you cast starts its own cooldown (never papered over), an auto-repeat shot starts the short lock
function A.NoteLock(name)
  rdPre[name] = nil
  if AUTO_REPEAT[name] then lockAt = GetTime() end
end
-- is this auto-repeat spell (Shoot, Auto Shot) firing right now?
function A.Shooting(name)
  local id = A.ID(name)
  if C_Spell and C_Spell.IsAutoRepeatSpell and id then local ok, v = pcall(C_Spell.IsAutoRepeatSpell, id); if ok and not secret(v) then return v == true end end
  if IsAutoRepeatSpell then local ok, v = pcall(IsAutoRepeatSpell, id or name); if ok and not secret(v) then return v and true or false end end
  return false
end
function A.ReadyReset() for k in pairs(rdT) do rdT[k] = nil end; if NP.Health and NP.Health.ResetPick then NP.Health.ResetPick() end end
function A.Usable(name)
  local id = A.ID(name)
  if C_Spell and C_Spell.IsSpellUsable and id then
    local ok, u, noPower = pcall(C_Spell.IsSpellUsable, id)
    if ok then return bool(u), bool(noPower) end
    return nil
  end
  if IsUsableSpell then
    local ok, u, noPower = pcall(IsUsableSpell, id or name)
    if ok and not secret(u) then return u and true or false, (not secret(noPower)) and noPower and true or false end
  end
end
-- true when the spell is greyed out for lack of power: the usable flag first, then the spell's own cost against what you have (the action bar dims the same way)
function A.NoPower(name)
  if not name then return false end
  local u, np = A.Usable(name)
  if u == false and np then return true end
  local slot = A.slotByName and A.slotByName[name]   -- the action bar button's own answer, the one that dims it
  if slot and IsUsableAction then local ok2, u2, np2 = pcall(IsUsableAction, slot); if ok2 and not secret(np2) and np2 then return true end end
  local t, need = A.SpellCost(name)   -- AM-PERF: the cost is read once per spell (the game hands out a new table on every ask)
  if t and need then local have = num(P(UnitPower, "player", t)); if have and have < need then return true end end
  return false
end
-- name of the player's main power for "Out of mana" / "Not enough rage" text
function A.PowerWord()
  local t = NP.num(NP.P(UnitPowerType, "player"))
  return ({ [0] = "mana", [1] = "rage", [2] = "focus", [3] = "energy", [6] = "runic power" })[t or 0] or "power"
end
function A.InRange(name)
  local id = A.ID(name)
  local ok, r
  if C_Spell and C_Spell.IsSpellInRange and id then ok, r = pcall(C_Spell.IsSpellInRange, id, "target")
  elseif IsSpellInRange then ok, r = pcall(IsSpellInRange, name, "target") end
  if not ok or secret(r) or r == nil then return nil end
  return (r == true or r == 1)
end

-- "On next swing" spells (Raptor Strike, Heroic Strike, Maul, Cleave) always report in range, so they would be
-- suggested at 60 yards. Ask a real melee instant instead; if the player has none, use the duel distance (about 10 yd).
local SWING = { ["Raptor Strike"] = true, ["Heroic Strike"] = true, ["Maul"] = true, ["Cleave"] = true }
A.SWING = SWING
local MELEE_PROBES = { "Wing Clip", "Hamstring", "Rend", "Sinister Strike", "Mongoose Bite", "Counterattack", "Mortal Strike", "Bloodthirst", "Shield Slam", "Revenge", "Overpower", "Lacerate", "Claw", "Rake", "Stormstrike" }
function A.InMelee()
  for _, m in ipairs(MELEE_PROBES) do
    if A.Known(m) then local r = A.InRange(m); if r ~= nil then return r end end
  end
  if CheckInteractDistance then
    local ok, r = pcall(CheckInteractDistance, "target", 3)
    if ok and not secret(r) and r ~= nil then return r and true or false end
  end
  return nil
end

-- ===== Auras =====
-- Modern clients hide aura data in combat, so it is only trusted out of combat there.
function A.AurasReadable()
  if not NP.MODERN then return true end
  return not UnitAffectingCombat("player")
end
-- 2.3.3 buff memory: what your own buffs looked like the last time the game let us read them (out of combat on
-- Retail / Forever). In combat those clients hide auras, so a buff that was on when the fight started is still
-- known to be on (until it would expire) instead of being asked for again.
A.buffMem = {}
local rawAura
function A.Aura(unit, name, mineHarmful)
  local p, left, n = rawAura(unit, name, mineHarmful)
  if unit == "player" and not mineHarmful and p ~= nil then
    if p then
      local m = A.buffMem[name]; if not m then m = {}; A.buffMem[name] = m end   -- AM-PERF: one table per buff, reused
      m.exp = (left and left < 9000) and (GetTime() + left) or math.huge
    else A.buffMem[name] = false end
  end
  return p, left, n
end
-- seconds left of a remembered buff (any of the names), or nil
function A.BuffMemory(names)
  local now = GetTime()
  for _, nm in ipairs(names) do
    local m = A.buffMem[nm]
    if m and m.exp - now > 0 then return m.exp - now, nm end
  end
end
function A.ForgetBuffs() wipe(A.buffMem) end
-- present (true/false/nil), seconds left, stacks
rawAura = function(unit, name, mineHarmful)
  if not A.AurasReadable() then return nil end
  local filter = mineHarmful and "HARMFUL|PLAYER" or (unit == "player" and "HELPFUL" or "HARMFUL")
  if C_UnitAuras and C_UnitAuras.GetAuraDataBySpellName then
    local ok, d = pcall(C_UnitAuras.GetAuraDataBySpellName, unit, name, filter)
    if not ok then return nil end
    if d == nil then return false end
    if secret(d) or type(d) ~= "table" then return nil end
    local exp, cnt = num(d.expirationTime), num(d.applications)
    if exp == nil and d.expirationTime ~= nil then return nil end
    return true, (exp and exp > 0) and (exp - GetTime()) or 9999, cnt or 1
  end
  if AuraUtil and AuraUtil.FindAuraByName then
    local ok, n, _, cnt, _, _, exp = pcall(AuraUtil.FindAuraByName, name, unit, filter)
    if not ok then return nil end
    if not n then return false end
    exp = num(exp)
    return true, (exp and exp > 0) and (exp - GetTime()) or 9999, num(cnt) or 1
  end
  if UnitAura then
    for i = 1, 40 do
      local ok, n, _, cnt, _, _, exp = pcall(UnitAura, unit, i, filter)
      if not ok then return nil end
      if not n then break end
      if n == name then exp = num(exp); return true, (exp and exp > 0) and (exp - GetTime()) or 9999, num(cnt) or 1 end
    end
    return false
  end
end

local function scanAura(unit, name, filter)
  if not UnitAura then return nil end
  for i = 1, 40 do
    local ok, n = pcall(UnitAura, unit, i, filter)
    if not ok or NP.secret(n) then return nil end
    if not n then return false end
    if n == name then return true end
  end
  return false
end
-- your own buff/HoT on any unit (true/false/nil)
function A.MyHot(unit, name)
  if not A.AurasReadable() then return nil end
  if C_UnitAuras and C_UnitAuras.GetAuraDataBySpellName then
    local ok, d = pcall(C_UnitAuras.GetAuraDataBySpellName, unit, name, "HELPFUL|PLAYER")
    if not ok or (d ~= nil and NP.secret(d)) then return nil end
    return d ~= nil
  end
  if AuraUtil and AuraUtil.FindAuraByName then
    local ok, n = pcall(AuraUtil.FindAuraByName, name, unit, "HELPFUL|PLAYER")
    if not ok then return nil end
    return n ~= nil
  end
  return scanAura(unit, name, "HELPFUL|PLAYER")
end
function A.UnitDebuff(unit, name)
  if not A.AurasReadable() then return nil end
  if C_UnitAuras and C_UnitAuras.GetAuraDataBySpellName then
    local ok, d = pcall(C_UnitAuras.GetAuraDataBySpellName, unit, name, "HARMFUL")
    if not ok or (d ~= nil and NP.secret(d)) then return nil end
    return d ~= nil
  end
  if AuraUtil and AuraUtil.FindAuraByName then
    local ok, n = pcall(AuraUtil.FindAuraByName, name, unit, "HARMFUL")
    if not ok then return nil end
    return n ~= nil
  end
  return scanAura(unit, name, "HARMFUL")
end
-- range of a spell to any unit (true/false/nil)
function A.InRangeOf(name, unit)
  local id = A.ID(name)
  local ok, r
  if C_Spell and C_Spell.IsSpellInRange and id then ok, r = pcall(C_Spell.IsSpellInRange, id, unit)
  elseif IsSpellInRange then ok, r = pcall(IsSpellInRange, name, unit) end
  if not ok or NP.secret(r) or r == nil then return nil end
  return (r == true or r == 1)
end

-- ===== Power, combo points, health =====
local PT = { MANA = 0, RAGE = 1, FOCUS = 2, ENERGY = 3, COMBO = 4, RUNES = 5, RUNIC = 6, SHARDS = 7, ASTRAL = 8, HOLY = 9,
  MAELSTROM = 11, CHI = 12, INSANITY = 13, ARCANE = 16, FURY = 17, ESSENCE = 19 }
A.PT = PT
function A.Power(kind)
  local t = PT[kind] or kind
  local v = num(P(UnitPower, "player", t))
  if not v and NP.Sense and NP.Sense.on and (t == 1 or t == 3) and NP.Sense.kind == t then      -- 5.0.724: rage and energy from the 5% steps (never more than you have)
    local p, m = NP.Sense.Get("power"), num(P(UnitPowerMax, "player", t)); if p and m then return math.floor(p * m / 100) end
  end
  return v
end
-- ===== What a spell costs (read once; a miss is asked again after 30 s because spell data can arrive late) =====
local costT, costN, costAt = {}, {}, {}
function A.SpellCost(name)
  if not name then return nil end
  local at = costAt[name]
  if at and (costN[name] or GetTime() - at < 30) then return costT[name], costN[name] end
  costAt[name] = GetTime(); costT[name], costN[name] = nil, nil
  local id = A.ID(name)
  local fn = (C_Spell and C_Spell.GetSpellPowerCost) or GetSpellPowerCost
  if id and fn then
    local ok, t = pcall(fn, id)
    if ok and type(t) == "table" then
      for i = 1, 4 do
        local e = t[i]; if type(e) ~= "table" then break end
        local ty, co = num(e.type), num(e.cost)
        if ty and co and co > 0 then costT[name], costN[name] = ty, co; break end
      end
    end
  end
  return costT[name], costN[name]
end
-- 5.0.187: POWER BOUNDS. The game hides mana, rage and energy in a fight, but it still says whether each spell is usable and whether power is what is missing.
-- A usable spell that costs 30 means you have at least 30; one greyed out for power that costs 15 means you have less than 15. Up to 12 of your own spells with
-- different costs are asked (twice a second at most, and only when a rule needs a hidden number). Returns: at least, less than, cheapest cost, dearest cost.
local probes, pbAt, pbLo, pbHi, pbMin, pbMax = {}, {}, {}, {}, {}, {}
local function buildProbes(t)
  local names, costs, seen = {}, {}, {}
  for name in pairs(known) do
    local ty, co = A.SpellCost(name)
    if ty == t and co and not seen[co] then seen[co] = true; names[#names + 1] = name; costs[name] = co end
  end
  table.sort(names, function(a, b) if costs[a] ~= costs[b] then return costs[a] < costs[b] end return a < b end)
  local list = { n = 0 }
  local total = #names
  local keep = total > 12 and 12 or total
  for i = 1, keep do
    local idx = (keep == total) and i or (math.floor((i - 1) * (total - 1) / (keep - 1) + 0.5) + 1)   -- spread over the whole range, cheapest and dearest always in
    local nm = names[idx]
    list.n = list.n + 1; list[list.n] = nm; list[-list.n] = costs[nm]
  end
  probes[t] = list
  return list
end
function A.PowerBounds(kind)
  local t = PT[kind] or kind
  local now = GetTime()
  local at = pbAt[t]
  if at and now - at < 0.5 and now >= at then return pbLo[t], pbHi[t], pbMin[t], pbMax[t] end
  local list = probes[t] or buildProbes(t)
  local lo, hi
  for i = 1, list.n do
    local cost = list[-i]
    if (not lo or cost > lo) and (not hi or cost < hi) then   -- only a spell that could tighten the range is asked
      local u, np = A.Usable(list[i])
      if u == true then lo = cost elseif u == false and np == true then hi = cost end
    end
  end
  pbAt[t], pbLo[t], pbHi[t] = now, lo, hi
  pbMin[t], pbMax[t] = list[-1], list[-list.n]
  return lo, hi, pbMin[t], pbMax[t]
end
function A.CostReset() wipe(costT); wipe(costN); wipe(costAt); wipe(probes); wipe(pbAt) end
-- the three power conditions with a hidden number answered from the bounds: "min" (at least n), "spare" (n to spare), "below" (less than n).
-- true / false, or nil when even the bounds say nothing (the engine then uses its fixed answer for hidden values).
function A.PowerGuess(mode, kind, n)
  local lo, hi, mn, mx = A.PowerBounds(kind)
  if mode == "min" then
    if hi and hi <= n then return false end
    if lo and lo >= n then return true end
  elseif mode == "spare" then
    if hi and hi <= n then return false end
    if lo and (lo >= n or (mx and lo >= mx)) then return true end   -- no spell costs that much: being able to pay for your dearest one stands in for it
  elseif mode == "below" then
    if lo and lo >= n then return false end
    if hi and (hi <= n or (mn and hi <= mn)) then return true end   -- nothing is that cheap: not being able to pay for your cheapest one stands in for it
  end
  return nil
end
-- 4.6.240: the mana number is hidden in combat on Forever/Retail. The last readable value minus the cost of
-- the spells cast since is used as a stand-in, so "wand below 75% mana" fires after a few bolts and not only when empty.
local mBase, mMax, mT, mSpent = nil, nil, 0, 0
-- 5.0.723: what comes IN counts too. The estimate only ever went down, so after a Life Tap it still said "low": Life Tap was offered again and again, and the mana saver
-- kept your damage spells out. Now a Life Tap adds what its text says, and your own mana regeneration (read before the fight) is added while you cast and while you do not.
local mGain, mTick, mLast, regBase, regCast = 0, 0, 0, 0, 0
local function manaTick()
  local now = GetTime(); local dt = now - mTick; mTick = now
  if dt > 0 and dt < 30 then mGain = mGain + dt * ((now - mLast) > 5 and regBase or regCast) end      -- five seconds after your last mana spell the full regeneration starts
end
local function anchor(v, now) mBase, mSpent, mT, mGain, mTick = v, 0, now, 0, now end
local function manaSeen(v)
  anchor(v, GetTime())
  local m = num(P(UnitPowerMax, "player", 0)); if m and m > 0 then mMax = m end
  local ok, b, c = pcall(_G.GetManaRegen or _G.GetPowerRegen or error); b, c = ok and num(b), ok and num(c)
  if b and c and b >= 0 and c >= 0 then regBase, regCast = b, c end
end
-- the mana a spell gives you: from its own text ("Converts 140 health into 140 mana"); Life Tap has its ranks as a fallback while the text is not loaded
local TAP = { { 56, 424 }, { 46, 310 }, { 36, 220 }, { 26, 140 }, { 16, 75 }, { 1, 30 } }
local function manaGain(name, id)
  if name ~= "Life Tap" then return nil end
  local d = C_Spell and C_Spell.GetSpellDescription and P(C_Spell.GetSpellDescription, id)
  if type(d) == "string" and not secret(d) then
    local l = d:gsub(",", ""):lower(); local n = tonumber(l:match("into (%d+) mana") or l:match("(%d+) of your[^%.]-mana") or l:match("(%d+) mana")); if n and n > 0 then return n end
  end
  local lv = num(P(UnitLevel, "player")) or 1; for _, t in ipairs(TAP) do if lv >= t[1] then return t[2] end end
end
A.ManaGain = manaGain
function A.ManaNote(name)
  if not mBase or not mMax or not name then return end
  local id = A.ID(name); if not id then return end
  manaTick(); mLast = GetTime()
  local gain = manaGain(name, id); if gain then mGain = mGain + gain; return end
  local cost
  if C_Spell and C_Spell.GetSpellPowerCost then
    local ok, t = pcall(C_Spell.GetSpellPowerCost, id)
    if ok and type(t) == "table" then for _, c in ipairs(t) do if c.type == 0 and not secret(c.cost) then cost = c.cost end end end
  elseif GetSpellPowerCost then
    local ok, t = pcall(GetSpellPowerCost, id)
    if ok and type(t) == "table" then for _, c in ipairs(t) do if c.type == 0 and not secret(c.cost) then cost = c.cost end end end
  end
  if cost and cost > 0 then mSpent = mSpent + cost end
end
-- what one cast costs, as a percent of your full mana (nil when the game will not say); read once and kept for 30 seconds
local costMemo = {}
function A.ManaCostPct(name)
  local m = costMemo[name]; local t = GetTime()
  if m and t - m.t < 30 then return m.v end
  local v
  local id = mMax and A.ID(name)
  if id then
    local fn = (C_Spell and C_Spell.GetSpellPowerCost) or GetSpellPowerCost
    local ok, tbl = pcall(fn, id)
    if ok and type(tbl) == "table" then for _, c in ipairs(tbl) do if c.type == 0 and type(c.cost) == "number" and not secret(c.cost) and c.cost > 0 then v = c.cost / mMax * 100 end end end
  end
  costMemo[name] = { v = v, t = t }
  return v
end
-- AM-PERF: mana is asked for by several rules in one tick (and by the mana saver for every row); the game gives one answer per frame, so it is worked out once per frame
local mpT, mpV = -1, nil
local powerPct
function A.PowerPct(kind)
  local t = PT[kind] or kind
  if t ~= 0 then return powerPct(t) end
  local now = GetTime()
  if now == mpT then return mpV end
  local v = powerPct(0)
  mpT, mpV = now, v
  return v
end
powerPct = function(t)
  local out
  if UnitPowerPercent and NP.MODERN then
    local v = num(P(UnitPowerPercent, "player", t, false, CurveConstants and CurveConstants.ScaleTo100))
    if v then out = v <= 1 and v * 100 or v end
  end
  if not out then
    local p, m = num(P(UnitPower, "player", t)), num(P(UnitPowerMax, "player", t))
    if p and m and m > 0 then out = p / m * 100 end
  end
  if t == 0 then
    A.manaEstimated = nil
    if not out and NP.Sense and NP.Sense.on and not mMax then      -- 5.0.724: Forever hides your mana outside a fight too, so the estimate never had a number to start from; the 5% reading is that number
      local ex = NP.Sense.Pct("mana"); if ex then manaSeen(ex) end
    end
    if out then manaSeen(out)
    elseif mMax then
      -- hidden: the last reading minus what you spent since (plus Life Tap and regeneration since 5.0.723), pulled back inside what the usable spells prove
      local now = GetTime()
      manaTick(); local raw = mBase and mBase + (mGain - mSpent) / mMax * 100
      if raw and raw > 100 then anchor(100, now); raw = 100 end      -- a full bar holds no more
      local est = (raw and now - mT < 120) and math.max(0, raw) or nil
      local lo, hi = A.PowerBounds(0)
      local loP, hiP = lo and lo / mMax * 100, hi and hi / mMax * 100
      if hiP and (not est or est >= hiP) then est = loP and (loP + hiP) / 2 or hiP * 0.5; anchor(est, now)      -- a spell is greyed out for mana: you have less than it costs
      elseif loP and est and est < loP then est = hiP and (loP + hiP) / 2 or loP; anchor(est, now) end        -- you can still pay for a dearer spell than the estimate allows
      local ex = NP.Sense and NP.Sense.on and NP.Sense.Pct("mana")
      if ex then      -- 5.0.724: the reading corrects the estimate; inside the 5% step the estimate still says where you are
        if not est or est < ex - .5 or est >= ex + 4.5 then est = ex; anchor(est, now) end
      end
      if est then A.manaEstimated = true; return est end
    end
  end
  return out
end
-- 5.0.187: combo points hidden in a fight are counted from your own casts: a spell whose text awards combo points adds them, a finishing move spends them, a new
-- target starts at 0. Extra points from crits are not seen, so the count can run one low; it is only used while the real number is hidden.
local cpEst, cpKey, cpInfo = 0, nil, {}
local function comboInfo(name)
  local v = cpInfo[name]; if v ~= nil then return v end
  local id = A.ID(name)
  local d = id and C_Spell and C_Spell.GetSpellDescription and P(C_Spell.GetSpellDescription, id)
  if type(d) ~= "string" or d == "" then return 0 end   -- text not loaded yet: ask again next time
  local l = d:lower()
  v = 0
  if l:find("finishing move", 1, true) then v = -1
  else
    local n = l:match("awards? (%d+) combo point")
    if n then v = tonumber(n) or 1 elseif l:find("awards? %a+ combo point") then v = 1 end
  end
  cpInfo[name] = v
  return v
end
function A.NoteCombo(name)
  if num(P(UnitPowerType, "player")) ~= 3 then return end   -- energy users only (Rogue, Cat Form)
  local g = comboInfo(name)
  if g == 0 then return end
  local tk = A.TargetKey()
  if g > 0 then
    if cpKey ~= tk then cpEst = 0 end
    cpEst = cpEst + g; if cpEst > 5 then cpEst = 5 end
  else cpEst = 0 end
  cpKey = tk
end
function A.Combo()
  local v
  if not NP.MODERN and GetComboPoints then v = num(P(GetComboPoints, "player", "target")) else v = num(P(UnitPower, "player", PT.COMBO)) end
  if v then cpEst, cpKey = v, A.TargetKey(); A.comboEstimated = nil; return v end
  if cpKey == nil then return nil end             -- nothing counted yet: still unknown
  A.comboEstimated = true
  if cpKey ~= A.TargetKey() then return 0 end     -- combo points belong to the target you built them on
  return cpEst
end
local lastHP, lastHPt
-- 4.6.230: asked several times in one tick (the rules, the health icon). The game gives the same answer for the whole frame, so it is read once per frame: each read went through a protected call that makes garbage.
local hpT, hpMemo = -1, { player = false, target = false }
function A.HealthPct(unit, plain)
  unit = unit or "player"
  if not plain and NP.Sense and NP.Sense.on and (unit == "player" or unit == "target") then      -- 5.0.724: hidden in a fight, read in steps of 5%
    local v = A.HealthPct(unit, true); if v then return v end
    return NP.Sense.Pct(unit == "player" and "me" or "target")
  end
  local t = GetTime()
  if t ~= hpT then hpT = t; hpMemo.player, hpMemo.target = nil, nil end
  local memo = hpMemo[unit]
  if memo ~= nil then return memo or nil end
  local out
  if UnitHealthPercent and NP.MODERN then
    local v = num(P(UnitHealthPercent, unit, true, CurveConstants and CurveConstants.ScaleTo100))
    if v then out = v <= 1 and v * 100 or v end
  end
  if not out then
    local h, m = num(P(UnitHealth, unit)), num(P(UnitHealthMax, unit))
    if h and m and m > 0 then out = h / m * 100 end
  end
  if out and unit == "player" then lastHP, lastHPt = out, GetTime() end
  if unit == "player" or unit == "target" then hpMemo[unit] = out or false end
  return out
end
-- 5.0.500: how long the target has left, worked out from how fast its health has been falling over the last few seconds (nil until there is enough to go on).
-- Sampled only when asked (the rules ask while you fight), kept per target, started again when the target changes or heals.
local ttdKey, ttdS = nil, {}
function A.TTD()
  if NP.Sense and NP.Sense.on then local s = NP.Sense.TTD(); if s then return s end if A.HealthPct("target", true) == nil then return nil end end
  local h = A.HealthPct("target"); if not h then return nil end
  local k = A.TargetKey and A.TargetKey() or "t"
  local now = GetTime()
  if k ~= ttdKey then ttdKey, ttdS = k, {} end
  local last = ttdS[#ttdS]
  if last and h > last[2] + 1 then ttdS = {} end      -- it healed: start over
  if not last or now - last[1] >= 0.4 then ttdS[#ttdS + 1] = { now, h }; if #ttdS > 14 then table.remove(ttdS, 1) end end
  while #ttdS > 2 and now - ttdS[1][1] > 6 do table.remove(ttdS, 1) end
  local a, b = ttdS[1], ttdS[#ttdS]
  if not (a and b) or b[1] - a[1] < 1.5 or a[2] <= b[2] then return nil end
  local rate = (a[2] - b[2]) / (b[1] - a[1])      -- percent per second
  if rate <= 0 then return nil end
  return b[2] / rate
end
-- 5.0.684: how long your targets last from the moment you turn to them (the game hides their health): the last 15 alone and the last 15 in a group. LifeLeft guesses what is left of this one.
local lifeKey, lifeAt, lifeDone, lifeGrp
local function lifeList(grp) local db = NP.db; if not db then return nil end db.life = db.life or {}; local k = grp and "g" or "s"; db.life[k] = db.life[k] or {}; return db.life[k] end
function A.LifeNote(combat, enemy, grp)
  if not combat then lifeKey = nil; return end
  local now = GetTime(); local gone = P(UnitIsDead, "target") == true or P(UnitExists, "target") ~= true
  if lifeKey and not lifeDone and gone then
    lifeDone = true; local l, t = lifeList(lifeGrp), now - lifeAt
    if l and t >= 2 and t < 180 then table.insert(l, 1, math.floor(t + .5)); l[16] = nil end
  end
  if gone or enemy ~= true then return end
  local k = A.TargetKey(); if k ~= lifeKey then lifeKey, lifeAt, lifeDone, lifeGrp = k, now, false, grp end
end
function A.LifeLeft(grp)
  local l = lifeKey and not lifeDone and lifeList(grp); if not l or #l < 5 then return nil end
  local t = {}; for i = 1, #l do t[i] = l[i] end; table.sort(t); local mid = t[math.ceil(#t / 2)]
  return math.max(mid - (GetTime() - lifeAt), mid * .3)      -- it already outlived the usual: some time is still left
end
-- cast time of a spell in seconds (0 for instants), kept for 5 seconds because haste changes it
local ctC = {}
function A.CastTime(name)
  if not name then return nil end
  local now = GetTime(); local c = ctC[name]
  if c and now - c[2] < 5 then return c[1] end
  local ms
  if C_Spell and C_Spell.GetSpellInfo then local i = P(C_Spell.GetSpellInfo, name); if type(i) == "table" then ms = num(i.castTime) end end
  if not ms and GetSpellInfo then ms = num(select(4, P(GetSpellInfo, name))) end
  ctC[name] = { ms and ms / 1000 or nil, now }
  return ms and ms / 1000 or nil
end
-- the last health you could read (the game hides it in combat on Retail and Forever), if it is not older than maxAge seconds
function A.LastHealth(maxAge)
  if lastHP and lastHPt and GetTime() - lastHPt <= (maxAge or 60) then return lastHP end
end

-- ===== Target / state =====
function A.InCombat() return UnitAffectingCombat("player") and true or false end
-- true / false / nil
function A.EnemyTarget()
  local e = P(UnitExists, "target")
  if e == nil then return nil end
  if not e then return false end
  local c, d = P(UnitCanAttack, "player", "target"), P(UnitIsDead, "target")
  if c == nil then return nil end
  return (c and not d) and true or false
end
function A.FriendlyTarget()
  local e = P(UnitExists, "target"); if not e then return false end
  local f = P(UnitIsFriend, "player", "target"); if f == nil then return nil end
  return f and true or false
end
-- another enemy in the fight that lacks my damage-over-time, or whose damage-over-time is about to run out.
-- Reads the nameplates (the only other units an add-on can read). When the game hides the auras (in a fight on Forever) it uses your own cast timers instead:
-- every enemy you put the spell on is remembered (A.casts / A.castOld), so "does the other one have it" is answered without reading its auras.
-- Answered at most twice a second; false when there is nothing to switch to. Second result: a short note ("2 of 4 without it", "runs out in 3s").
local swAt, swKey, swOut, swInfo = 0, nil, false, nil
local function timersOthers(spell, dur, refresh)
  local now, cur = GetTime(), A.TargetKey()
  local have, soon = 0, 0
  local function one(c)
    if c and c.tkey ~= cur and dur then
      local left = dur - (now - (c.t or 0))
      if left > 0 then have = have + 1; if left <= refresh then soon = soon + 1 end end
    end
  end
  one(A.casts[spell])
  local o = A.castOld[spell]
  if o then for _, c in pairs(o) do one(c) end end
  return have, soon
end
function A.OtherNeedsDot(debuff, minHp, dur, spell)
  local now = GetTime()
  if swKey == debuff and now - swAt < 0.5 then return swOut, swInfo end
  swAt, swKey, swOut, swInfo = now, debuff, false, nil
  local track = NP.db and NP.db.rotation and NP.db.rotation.switchTrack ~= false
  local refresh = (NP.db and NP.db.rotation and NP.db.rotation.switchRefresh) or 3
  local elig, without, unknown, soonSeen = 0, 0, 0, 0
  for i = 1, 20 do
    local u = "nameplate" .. i
    if P(UnitExists, u) == true and P(UnitCanAttack, "player", u) == true and P(UnitIsDead, u) ~= true and P(UnitAffectingCombat, u) == true and P(UnitIsUnit, u, "target") ~= true then
      local h = A.HealthPct(u)
      if not h or h > (minHp or 30) then
        elig = elig + 1
        local has, left = A.Aura(u, debuff, true)
        if has == true then
          if track and left and left < 9000 and left <= refresh then soonSeen = soonSeen + 1 end
        elseif has == false then without = without + 1
        else unknown = unknown + 1 end
      end
    end
  end
  if elig == 0 then return false end
  if not track then
    if without + unknown > 0 then swOut = true end
    return swOut, nil
  end
  local have, soon = 0, 0
  if unknown > 0 and spell then have, soon = timersOthers(spell, dur, refresh) end
  local missing = without + math.max(0, unknown - have)
  local expiring = soonSeen + math.min(soon, math.min(have, unknown))
  if missing > 0 then
    swOut = true; swInfo = missing .. " of " .. elig .. " without it"
  elseif expiring > 0 then
    swOut = true; swInfo = "runs out in " .. refresh .. "s or less"
  end
  return swOut, swInfo
end
-- Per-target key for timers: the GUID when readable, otherwise a counter bumped on every target change.
A.targetSerial = 0
A.serialMax = 0
local tHist, tCur = {}, nil
-- Called when the target changes. A new target normally gets a new serial, so the timers of your damage-over-time were lost when you clicked away and back (the DoTs were asked for again).
-- A target you had in the last 45 seconds comes back with its old serial when it is the only one with that name and level.
function A.TargetChanged()
  local now = GetTime()
  if tCur then tCur.t = now; tHist[#tHist + 1] = tCur; tCur = nil end
  for i = #tHist, 1, -1 do if now - tHist[i].t > 45 then table.remove(tHist, i) end end
  while #tHist > 8 do table.remove(tHist, 1) end
  local ex = P(UnitExists, "target")
  if ex ~= true then A.serialMax = A.serialMax + 1; A.targetSerial = A.serialMax; return end
  local nm, lv = P(UnitName, "target"), P(UnitLevel, "target")
  if type(nm) ~= "string" or secret(nm) or type(lv) ~= "number" or secret(lv) then A.serialMax = A.serialMax + 1; A.targetSerial = A.serialMax; return end
  local hit, count = nil, 0
  for i, e in ipairs(tHist) do if e.name == nm and e.level == lv then hit, count = i, count + 1 end end
  if count == 1 then
    A.targetSerial = tHist[hit].serial; table.remove(tHist, hit)
  else A.serialMax = A.serialMax + 1; A.targetSerial = A.serialMax end
  tCur = { serial = A.targetSerial, name = nm, level = lv, t = now }
end
function A.TargetKey()
  -- Retail/Forever: the GUID can be readable out of combat and hidden in combat, which would split one target in two,
  -- so those versions always use the target-change counter.
  if NP.MODERN then return "t" .. A.targetSerial end
  local g = P(UnitGUID, "target")
  if type(g) == "string" then return g end
  return "t" .. A.targetSerial
end
function A.CreatureType() return P(UnitCreatureType, "target") end
function A.HasPet() local e = P(UnitExists, "pet"); return e end
function A.FormName()
  if not GetShapeshiftForm then return nil end
  local i = num(P(GetShapeshiftForm))
  if not i or i == 0 then return false end
  local _, active, _, sid = P(GetShapeshiftFormInfo, i)
  if sid then return A.Name(sid) end
  local _, n = P(GetShapeshiftFormInfo, i) -- very old signature returned (icon, name, active)
  return type(n) == "string" and n or nil
end
function A.MainHandImbued()
  if not GetWeaponEnchantInfo then return nil end
  local has = P(GetWeaponEnchantInfo)
  if has == nil then return nil end
  return has and true or false
end

-- ===== Procs (spell activation overlay glows) =====
local glow = {}
A.glow = glow
function A.Glowing(name)
  local id = A.ID(name)
  if id and glow[id] then return true end
  if id and C_SpellActivationOverlay and C_SpellActivationOverlay.IsSpellOverlayed then
    local v = P(C_SpellActivationOverlay.IsSpellOverlayed, id); if v ~= nil then return v and true or false end
  end
  if id and IsSpellOverlayed then local v = P(IsSpellOverlayed, id); if v ~= nil then return v and true or false end end
  if next(glow) ~= nil then return false end
  return nil -- never saw a glow event: unknown
end

-- ===== Blizzard's Assisted Combat pick (not on WoW Forever) =====

-- ===== Own casts (timers for buffs / debuffs when auras are hidden) =====
A.casts = {}
A.castOld = {}      -- per spell: the timers of your other targets (a damage-over-time on mob A is still known after you cast on mob B)
A.castReadable = nil -- true once a readable cast was seen, false if only secret ones
function A.RecordCast(name, guessed)
  if not name then return end
  local tk = A.TargetKey()
  local c = A.casts[name]
  local now = GetTime()
  if c and c.tkey ~= tk then      -- another target: keep the old one's timer, and pick up this target's own if you cast it here before
    A.castOld[name] = A.castOld[name] or {}; A.castOld[name][c.tkey] = c
    for k, o in pairs(A.castOld[name]) do if now - (o.t or 0) > 90 then A.castOld[name][k] = nil end end
    c = A.castOld[name][tk]; A.castOld[name][tk] = nil
    if c then A.casts[name] = c end
  end
  if c and c.tkey == tk and (now - c.t) < (c.window or 30) then c.n = (c.n or 1) + 1 else c = { n = 1 }; A.casts[name] = c end
  c.first = c.first or now
  c.t, c.tkey, c.guessed = now, tk, guessed
  if not guessed then A.ManaNote(name); A.NoteLock(name); A.NoteCombo(name) end
end
-- 5.0.187: the spell you are casting right now. A damage-over-time or buff with a cast time (Immolate) was asked for again while its own cast was still
-- running, because the timer only starts when the cast lands. Cleared when the cast stops for any reason; 4 s is the longest it is believed.
A.castName, A.castKey, A.castEnd = nil, nil, 0
function A.CastStart(spellID)
  local name = (spellID and not secret(spellID)) and A.Name(spellID) or nil
  A.castName = name
  if name then A.castKey, A.castEnd = A.TargetKey(), GetTime() + 4 end
end
function A.CastStop() A.castName = nil end
function A.Casting(name, perTarget)
  if A.castName ~= name then return false end
  if GetTime() >= A.castEnd then A.castName = nil; return false end
  return (not perTarget) or A.castKey == A.TargetKey()
end
function A.LastCast(name)
  local c = A.casts[name]
  if c and c.tkey ~= A.TargetKey() then local o = A.castOld[name]; o = o and o[A.TargetKey()]; if o then return o end end
  return c
end

-- "You must be behind your target": suppress behind-only rules for a few seconds.
A.notBehindUntil = 0

-- ===== Items =====
function A.FreeBagSlots()
  local get = (C_Container and C_Container.GetContainerNumFreeSlots) or GetContainerNumFreeSlots
  if not get then return nil end
  local total, seen = 0, false
  for bag = 0, (tonumber(_G.NUM_TOTAL_EQUIPPED_BAG_SLOTS) or 4) do
    local ok, n = pcall(get, bag)
    if ok and type(n) == "number" and not (issecretvalue and issecretvalue(n)) then total = total + n; seen = true end
  end
  if seen then return total end
end
function A.ItemCount(id)
  if C_Item and C_Item.GetItemCount then return num(P(C_Item.GetItemCount, id)) end
  if GetItemCount then return num(P(GetItemCount, id)) end
end
function A.ItemReady(id)
  local s, d, en
  if C_Container and C_Container.GetItemCooldown then s, d, en = P(C_Container.GetItemCooldown, id)
  elseif GetItemCooldown then s, d, en = P(GetItemCooldown, id) end
  s, d = num(s), num(d)
  if not s or not d then return nil end
  if en == 0 then return false end
  return d == 0 or (s + d - GetTime()) <= 0.3
end
function A.ItemIcon(id)
  if C_Item and C_Item.GetItemIconByID then local t = P(C_Item.GetItemIconByID, id); if t then return t end end
  if GetItemIcon then return P(GetItemIcon, id) end
end
function A.ItemName(id)
  if C_Item and C_Item.GetItemNameByID then local n = P(C_Item.GetItemNameByID, id); if n then return n end end
  if GetItemInfo then return (P(GetItemInfo, id)) end
end

-- ===== Keybinds =====
-- Built from the action bars: default bars, both bottom bars, both right bars, bars 5-7 (Retail),
-- the current page and the current stance/form bar. Spells inside macros are found too.
local keyByName, keyByItem = {}, {}
A.keyByName = keyByName
local function abbrev(k)
  if not k or secret(k) then return nil end
  if NP.db and NP.db.display and NP.db.display.keyAbbrev == false then return k end
  return (k:gsub("SHIFT%-", "S"):gsub("CTRL%-", "C"):gsub("ALT%-", "A"):gsub("META%-", "M"):gsub("MOUSEWHEELUP", "WU")
    :gsub("MOUSEWHEELDOWN", "WD"):gsub("BUTTON", "M"):gsub("NUMPAD", "N"):gsub("PLUS", "+"):gsub("MINUS", "-"))
end
local function commandFor(slot)
  local page = (GetActionBarPage and P(GetActionBarPage)) or 1
  local bonus = (GetBonusBarOffset and P(GetBonusBarOffset)) or 0
  if slot >= 25 and slot <= 36 then return "MULTIACTIONBAR3BUTTON" .. (slot - 24) end
  if slot >= 37 and slot <= 48 then return "MULTIACTIONBAR4BUTTON" .. (slot - 36) end
  if slot >= 49 and slot <= 60 then return "MULTIACTIONBAR2BUTTON" .. (slot - 48) end
  if slot >= 61 and slot <= 72 then return "MULTIACTIONBAR1BUTTON" .. (slot - 60) end
  if slot >= 145 and slot <= 156 then return "MULTIACTIONBAR5BUTTON" .. (slot - 144) end
  if slot >= 157 and slot <= 168 then return "MULTIACTIONBAR6BUTTON" .. (slot - 156) end
  if slot >= 169 and slot <= 180 then return "MULTIACTIONBAR7BUTTON" .. (slot - 168) end
  if slot >= 73 and slot <= 120 then
    if bonus > 0 and math.floor((slot - 1) / 12) - 5 == bonus and page == 1 then return "ACTIONBUTTON" .. (((slot - 1) % 12) + 1) end
    return nil
  end
  if slot >= 1 and slot <= 72 then
    if (bonus == 0 or page ~= 1) and slot >= (page - 1) * 12 + 1 and slot <= page * 12 then return "ACTIONBUTTON" .. (((slot - 1) % 12) + 1) end
  end
end
-- Bars from other add-ons (EllesmereUI, Bartender, ElvUI...) use their own binding names. Find their buttons by the action slot they hold,
-- then read the key from their "CLICK <button>:LeftButton" binding, or from the key text printed on the button.
-- AM-PERF: the scan walks every frame in the game, which took up to 300 ms in one go. It now runs in slices of about 3 ms in the background;
-- RebuildKeys uses the last finished result and asks for a refresh when it is old or was marked stale.
local custom, customAt
local scanning
local clock = debugprofilestop
local function scanOne(f, into)
  local ot = f.GetObjectType and P(f.GetObjectType, f)
  if ot ~= "CheckButton" and ot ~= "Button" then return end
  if f.IsForbidden and P(f.IsForbidden, f) then return end
  local act = rawget(f, "action"); if act == nil and f.GetAttribute then act = P(f.GetAttribute, f, "action") end
  if type(act) == "number" and not secret(act) and act >= 1 and act <= 180 and not into[act] then
    local nm = f.GetName and P(f.GetName, f)
    local key = nm and P(GetBindingKey, "CLICK " .. nm .. ":LeftButton")
    if key then into[act] = abbrev(key)
    else
      local hk = rawget(f, "HotKey") or rawget(f, "hotkey") or rawget(f, "Hotkey") or (nm and _G[nm .. "HotKey"])
      local t = hk and hk.GetText and P(hk.GetText, hk)
      if type(t) == "string" and t ~= "" and not secret(t) and t ~= _G.RANGE_INDICATOR then into[act] = t end
    end
  end
end
local function scanSlice(st)
  local t0 = clock and clock() or 0
  local n = 0
  while st.f and st.n < 80000 do
    st.n = st.n + 1; n = n + 1
    pcall(scanOne, st.f, st.map)
    st.f = EnumerateFrames(st.f)
    if clock and n % 100 == 0 and clock() - t0 > 3 then break end
  end
  if st.f and st.n < 80000 and C_Timer then C_Timer.After(0.03, function() scanSlice(st) end); return end
  custom, customAt, scanning = st.map, (GetTime and GetTime()) or 0, nil
  if A.RebuildKeys then A.RebuildKeys(true) end   -- the finished map is in; rebuild once with it
end
local function startScan()
  if scanning or not EnumerateFrames then return end
  scanning = true
  scanSlice({ map = {}, f = EnumerateFrames(), n = 0 })
end
function A.CustomSlotKey(slot)
  if not EnumerateFrames then return end
  if (not custom or ((GetTime and GetTime() or 0) - (customAt or 0)) > 120) and not scanning then startScan() end
  return custom and custom[slot]
end
local function macroNames(idx)
  local out = {}
  local ms = P(GetMacroSpell, idx)
  if type(ms) == "number" then local n = A.Name(ms); if n then out[#out + 1] = n end
  elseif type(ms) == "string" then out[#out + 1] = ms end
  local _, _, body = P(GetMacroInfo, idx)
  if type(body) == "string" then
    for line in body:gmatch("[^\r\n]+") do
      local sh = line:match("^%s*#show%a*%s+(.-)%s*$")   -- #showtooltip Hunter's Mark names the spell the macro stands for
      if sh and sh ~= "" then out[#out + 1] = (sh:gsub("%b[]", ""):gsub("^%s*!?", ""):gsub("%s+$", "")) end
      local cmd, rest = line:match("^%s*/(%a+)%s+(.*)$")
      if cmd and (cmd:lower() == "cast" or cmd:lower() == "use" or cmd:lower() == "castsequence") then
        rest = rest:gsub("%b[]", ""):gsub("reset=%S+", "")
        for part in rest:gmatch("[^;,]+") do
          part = part:gsub("^%s*!?", ""):gsub("%(.-%)", ""):gsub("%s+$", "")
          if part ~= "" then out[#out + 1] = part end
        end
      end
    end
  end
  return out
end
A.slotByName = {}; local slotByName = A.slotByName   -- the action bar slot each keyed spell sits in, so Mana can be read from the button itself
function A.RebuildKeys(fromScan)
  wipe(keyByName); wipe(keyByItem); wipe(slotByName)
  if not (HasAction and GetActionInfo) then return end
  for slot = 1, 180 do
    if P(HasAction, slot) then
      local cmd = commandFor(slot)
      local key = cmd and abbrev(P(GetBindingKey, cmd))
      if not key then key = A.CustomSlotKey(slot) end
      if key then
        local kind, id, sub = P(GetActionInfo, slot)
        local names = {}
        if kind == "spell" and id then
          names[#names + 1] = A.Name(id)
          if C_Spell and C_Spell.GetOverrideSpell then local o = num(P(C_Spell.GetOverrideSpell, id)); if o then names[#names + 1] = A.Name(o) end end
          if FindBaseSpellByID then local b = num(P(FindBaseSpellByID, id)); if b then names[#names + 1] = A.Name(b) end end
        elseif kind == "macro" then
          if sub == "spell" and type(id) == "number" then names[#names + 1] = A.Name(id) end
          if type(id) == "number" then for _, n in ipairs(macroNames(id)) do names[#names + 1] = n end end
        elseif kind == "item" and id then
          if not keyByItem[id] then keyByItem[id] = key end
        end
        for _, n in ipairs(names) do if type(n) == "string" and not keyByName[n] then keyByName[n] = key; slotByName[n] = slot end end
      end
    end
  end
end
function A.Key(name)
  if not name then return "" end
  local o = NP.db and NP.db.binds and NP.db.binds[name]
  if o and o ~= "" then return o end
  return keyByName[name] or ""
end
function A.ItemKey(id) return keyByItem[id] or "" end
ns.Mark("NextPress/API")

-- Rotation lab facts (4.6.121): what the game says about each spell, your gear and talents, and what your own fights measured.
-- Nothing here runs until something asks: no events are kept registered while idle (the Classic Era combat log is read only DURING a lab fight).
-- Consumers: Lab/Sim.lua and Lab/Optimize.lua (simulator and optimizer), DamageLab.lua (build stamp, Era damage source), the Debug probe.
-- All times in seconds. A fact the game will not tell is nil, never 0.
local ns = AzerothMentor5NS.L4
local F = {}
ns.LabFacts = F

local function secret(v) return ns.IsSecret and ns.IsSecret(v) or (type(_G.issecretvalue) == "function" and _G.issecretvalue(v) == true) end
local function num(v) if type(v) == "number" and not secret(v) then return v end end
local function pc(fn, ...) if type(fn) ~= "function" then return nil end local ok, a, b, c, d, e = pcall(fn, ...); if ok then return a, b, c, d, e end end

-- ---------------------------------------------------------------------------------------------------------------------
-- build stamp v2: flavor, class, spec, level, talent hash and points, gear hash. Everything a result depends on.
-- ---------------------------------------------------------------------------------------------------------------------
function F.TalentHash()
  local pts, hash = 0, 0
  if _G.C_ClassTalents and _G.C_Traits and _G.C_ClassTalents.GetActiveConfigID then   -- Retail: the active loadout's nodes (bounded: never loop over a table the game hands us)
    local cid = pc(_G.C_ClassTalents.GetActiveConfigID)
    local cfg = cid and pc(_G.C_Traits.GetConfigInfo, cid)
    local tree = type(cfg) == "table" and type(cfg.treeIDs) == "table" and cfg.treeIDs[1]
    local nodes = tree and pc(_G.C_Traits.GetTreeNodes, tree)
    if type(nodes) == "table" then
      for i = 1, math.min(#nodes, 400) do
        local ni = pc(_G.C_Traits.GetNodeInfo, cid, nodes[i])
        local r = type(ni) == "table" and num(ni.currentRank)
        if r and r > 0 then pts = pts + r; hash = (hash * 31 + (num(nodes[i]) or i) * 7 + r) % 1000003 end
      end
    end
    return pts, hash
  end
  local nt = num((pc(_G.GetNumTalentTabs))) or 0   -- Classic Era and Forever: the talent grid
  for t = 1, math.min(nt, 4) do
    local n = num((pc(_G.GetNumTalents, t))) or 0
    for i = 1, math.min(n, 40) do
      local rank = num((select(5, pc(_G.GetTalentInfo, t, i)))) or 0
      if rank > 0 then pts = pts + rank; hash = (hash * 31 + t * 97 + i * 13 + rank) % 1000003 end
    end
  end
  return pts, hash
end
function F.GearHash()
  local h, n = 0, 0
  for slot = 1, 19 do
    local link = pc(_G.GetInventoryItemLink, "player", slot)
    if type(link) == "string" and not secret(link) then
      local id = tonumber(link:match("item:(%d+)")) or 0
      h = (h * 31 + slot * 17 + id) % 1000003; n = n + 1
    end
  end
  return h, n
end
function F.BuildKey2(b)
  b = b or (ns.DamageLab and ns.DamageLab.Build and ns.DamageLab.Build()) or {}
  local cls = select(2, pc(_G.UnitClass, "player")) or "?"
  local flavor = (ns.Game and ns.Game.flavor) or (ns.Game and ns.Game.name) or "?"
  return ("%s/%s/%s/L%d/T%d/G%d"):format(tostring(flavor), tostring(cls), tostring(b.spec or 0), b.lv or 0, b.th or 0, b.gh or 0)
end

-- ---------------------------------------------------------------------------------------------------------------------
-- spell facts
-- ---------------------------------------------------------------------------------------------------------------------
local cache = {}
function F.Clear() cache = {} end

local function spellId(name)
  local sid = ns.SpellWatch and ns.SpellWatch.SpellId and ns.SpellWatch.SpellId(name)
  if sid then return sid end
  if _G.C_Spell and _G.C_Spell.GetSpellInfo then local i = pc(_G.C_Spell.GetSpellInfo, name); if type(i) == "table" and num(i.spellID) then return i.spellID end end
  if AzerothMentor5NS.Api.Old.GetSpellInfo then local _, _, _, _, _, _, id = pc(AzerothMentor5NS.Api.Old.GetSpellInfo, name); return num(id) end
end
local function description(id)
  local d
  if _G.C_Spell and _G.C_Spell.GetSpellDescription then d = pc(_G.C_Spell.GetSpellDescription, id) end
  if type(d) ~= "string" and _G.GetSpellDescription then d = pc(_G.GetSpellDescription, id) end
  if type(d) == "string" and d ~= "" and not secret(d) then return d end
end

F.CHANNELS = { ["Rain of Fire"] = true, ["Hellfire"] = true, ["Blizzard"] = true, ["Arcane Missiles"] = true, ["Mind Flay"] = true, ["Drain Life"] = true, ["Drain Soul"] = true,
  ["Hurricane"] = true, ["Volley"] = true, ["Starshards"] = true, ["Penance"] = true }
-- English tooltip templates (other languages fall back to the measured numbers only). Returns a table of what the text says.
function F.ParseText(d)
  if type(d) ~= "string" then return nil end
  local t = d:lower():gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub(",", "")
  local out = {}
  local lo, hi = t:match("(%d+)%s*to%s*(%d+)%s*[%a ]-damage")
  if lo then out.direct = (tonumber(lo) + tonumber(hi)) / 2 else local one = t:match("(%d+)%s+[%a ]-damage") ; if one then out.direct = tonumber(one) end end
  local total, secs = t:match("(%d+)%s+[%a ]-damage over (%d+%.?%d*) sec")
  if total then out.dot = { total = tonumber(total), dur = tonumber(secs) } end
  if out.dot and out.direct == out.dot.total then out.direct = nil end   -- "X damage over N sec" is the DoT only; counting it as a direct hit too would double it
  local ev = t:match("every (%d+%.?%d*) sec")
  if ev and out.dot then out.dot.tick = tonumber(ev) end
  local pct, bsecs = t:match("increas[%a ]-by (%d+)%%[%a ,]-for (%d+%.?%d*) sec")
  if pct then out.buff = { dur = tonumber(bsecs), dmgMult = 1 + tonumber(pct) / 100 } end
  if t:find("heal") and not out.direct then out.heal = true end
  local ch = t:match("(%d+) charges")
  if ch then out.charges = tonumber(ch) end
  local pr = t:match("(%d+)%% chance")
  if pr then out.proc = tonumber(pr) / 100 end
  -- combo points (Rogue, Cat Form): a builder awards them, a finishing move spends them all. Without this the simulator had no combo pool, so no finisher ever fired in it.
  if t:find("finishing move", 1, true) then out.finisher = true
  else local cp = t:match("awards? (%d+) combo point"); if cp then out.combo = tonumber(cp) elseif t:find("awards? %a+ combo point") then out.combo = 1 end end
  return out
end

-- what your own fights measured: damage per cast with its spread, from the lab's lifetime tally and the per-build facts
local function measured(name)
  local L = ns.db and ns.db.dmgLab
  if not L then return nil end
  local bk = L.facts and L.facts[F.BuildKey2()]
  local f = bk and bk[name]
  if f and f.n and f.n >= 3 then
    local mean = f.sx / f.n
    local var = math.max(0, f.sxx / f.n - mean * mean) * f.n / math.max(f.n - 1, 1)
    return mean, math.sqrt(var), f.n
  end
  local t = L.tally and L.tally[name]
  if t and (t.c or 0) >= 3 and (t.d or 0) > 0 then return t.d / t.c, nil, t.c end
end

F.Measured = measured   -- mean, sd, n of damage per cast from your fights (Lab/Theory compares it with the tooltip)

function F.Spell(name)
  if type(name) ~= "string" then return nil end
  if cache[name] then return cache[name] end
  local id = spellId(name)
  local out = { name = name, id = id, kind = "util", cast = 0, gcd = 1.5, cd = 0, costs = {} }
  if id then
    local info = _G.C_Spell and _G.C_Spell.GetSpellInfo and pc(_G.C_Spell.GetSpellInfo, id)
    if type(info) == "table" and num(info.castTime) then out.cast = info.castTime / 1000
    elseif AzerothMentor5NS.Api.Old.GetSpellInfo then local _, _, _, ct = pc(AzerothMentor5NS.Api.Old.GetSpellInfo, id); if num(ct) then out.cast = ct / 1000 end end
    if _G.GetSpellBaseCooldown then
      local cdms, gcdms = pc(_G.GetSpellBaseCooldown, id)
      if num(cdms) then out.cd = cdms / 1000 end
      if num(gcdms) and gcdms > 0 then out.gcd = gcdms / 1000 end
    end
    local pcf = (_G.C_Spell and _G.C_Spell.GetSpellPowerCost) or _G.GetSpellPowerCost
    local costs = pcf and pc(pcf, id)
    if type(costs) == "table" then
      for i = 1, 8 do
        local e = rawget(costs, i)
        if type(e) == "table" and num(rawget(e, "cost")) and rawget(e, "cost") > 0 then
          local pn = rawget(e, "name") or tostring(rawget(e, "type")); out.costs[tostring(pn):upper()] = e.cost
        end
      end
    end
    local txt = F.ParseText(description(id))
    if txt then
      out.prior = txt
      if txt.direct then out.dmg = txt.direct; out.kind = "direct" end
      if txt.dot then out.dot = txt.dot; out.kind = txt.direct and "direct" or "dot" end
      if txt.buff then out.buff = txt.buff; if not txt.direct and not txt.dot then out.kind = "buff" end end
      if txt.heal and out.kind == "util" then out.kind = "heal" end
      out.procChance = txt.proc; out.charges = txt.charges
      -- a channel (Rain of Fire, Mind Flay, Drain Life ...): the game has no flag for it, so the lab learns it when you channel the spell (recorder), with a short list to start from
      if txt.dot and (F.CHANNELS[name] or (ns.db and type(ns.db.chan) == "table" and ns.db.chan[name])) then out.channel = true end
      if txt.combo then out.gains = { COMBO = txt.combo } end
      if txt.finisher then out.spendAll = "COMBO" end
    end
  end
  -- 5.0 theory: the tooltip model with your talents and stats on it (Lab/Tooltip.lua + Lab/Theory.lua) is the PRIOR: source "tip", the lowest trust.
  -- It fills what the short reader above could not (weapon strikes, channels, combo points, "below 20% health", ticks) and is replaced by your own fights below.
  local tip
  do
    local TH = ns.LabTheory
    if id and TH and TH.Prior then local okT, t = pcall(TH.Prior, name); if okT and type(t) == "table" then tip = t end end
    if tip then
      out.tip, out.tipConf = tip, tip.conf
      if tip.conf ~= "low" or not out.dmg then out.dmg, out.sd = tip.dmg, tip.sd end
      if tip.dot then out.dot = tip.dot end
      if tip.channel then out.channel = true end
      if tip.buff and not out.buff then out.buff = tip.buff end
      if tip.gains then out.gains = tip.gains end
      if tip.spendAll then out.spendAll = tip.spendAll end
      if tip.litBelow then out.litBelow = tip.litBelow end
      if tip.aoe then out.aoe = true end
      if tip.nextMelee then out.gcd = 0; if (tip.cd or 0) > out.cd then out.cd = tip.cd end
      elseif out.cd == 0 and (tip.cd or 0) > 0 then out.cd = tip.cd end
      if next(out.costs) == nil then for k, v in pairs(tip.costs or {}) do out.costs[k] = v end end
      out.kind = (out.dmg and "direct") or (out.dot and "dot") or (out.buff and "buff") or (tip.heal and "heal") or out.kind
      out.tipDmg = (tip.dmg or 0) + (tip.dot and tip.dot.total or 0)
      if out.dmg or out.dot then out.src = "tip" end
    end
  end
  local mean, sd, n = measured(name)
  if mean and out.dot and (out.dot.total or 0) > 0 then
    -- 5.0.187: the meter's damage per cast of a damage-over-time spell already CONTAINS its ticks. It used to be stored as a direct hit on top of the tooltip's
    -- ticks, so the simulator counted every such spell about twice. Now the tooltip's shape (direct part and ticks) is kept and only scaled up when your
    -- fights measured more than the tooltip says (gear, talents); a lower measured number is mostly mobs dying before the last tick, which the simulator models itself.
    local direct = (out.dmg and out.kind == "direct") and out.dmg or 0
    local tipSum = direct + out.dot.total
    local d2 = {}; for k, v in pairs(out.dot) do d2[k] = v end   -- a copy: out.prior keeps what the tooltip said
    if mean > tipSum and tipSum > 0 then local k = mean / tipSum; direct = direct * k; d2.total = d2.total * k end
    out.dot = d2
    out.dmg = direct > 0 and direct or nil
    out.sd, out.n, out.measured, out.perCast = (direct > 0 and sd and tipSum > 0) and sd * direct / tipSum or nil, n, true, mean
    out.src = "measured"
  elseif mean then
    -- measured replaces the tooltip by sample count: a trusted tooltip number counts as 2 casts, a middling one as 1, a doubtful one as none
    local k = (tip and tip.dmg and tip.dmg > 0 and ((tip.conf == "high" and 2) or (tip.conf == "mid" and 1))) or 0
    out.dmg, out.sd, out.n, out.measured = (mean * n + (k > 0 and tip.dmg * k or 0)) / (n + k), sd, n, true
    out.src = "measured"
    if out.kind == "util" or out.kind == "heal" or out.kind == "buff" then out.kind = "direct" end
  end
  -- 4.6.123: the wand. It costs no mana, shoots on the ranged swing timer and does real damage per shot, so the simulator can weigh it against spells at any mana level.
  if (name == "Shoot" or id == 5019) and id then
    out.wand = true; out.known = true; out.costs = {}; out.cast = 0; out.cd = 0
    local spd = _G.UnitRangedDamage and num((pc(_G.UnitRangedDamage, "player")))
    out.gcd = (spd and spd >= 0.8 and spd <= 4) and spd or 1.5
    if out.kind == "util" or out.kind == "heal" then out.kind = "direct" end
    -- 5.0.187: the game's meter files a caster's wand damage under "Auto Shot" while the casts are counted under "Shoot", so the wand measured 0 damage per shot
    -- (404 shots, 0 damage in the saved data) and the simulator thought it was worthless. Damage per shot = that damage over your shots.
    local w = F.WandMeasured()
    if w then out.dmg, out.n, out.measured, out.src = w.per, w.shots, true, "measured"; out.dot = nil
    elseif _G.UnitRangedDamage then   -- no shots measured yet: the wand's own damage range from the character sheet (prior)
      local _, lo, hi = pc(_G.UnitRangedDamage, "player"); lo, hi = num(lo), num(hi)
      if lo and hi and hi > 0 then out.dmg, out.src, out.dot = (lo + hi) / 2, "tip", nil end
    end
  end
  cache[name] = out
  return out
end

-- the wand: { per = damage per shot, shots, total } from the lifetime tally, or nil. Casters only (a Hunter's Auto Shot is its own thing).
function F.WandClass()
  local cls = select(2, pc(_G.UnitClass, "player"))
  return cls == "MAGE" or cls == "PRIEST" or cls == "WARLOCK"
end
function F.WandMeasured()
  local L = ns.db and ns.db.dmgLab; local T = L and L.tally
  if not (T and F.WandClass()) then return nil end
  local wn = (ns.DamageLab and ns.DamageLab.WandName and ns.DamageLab.WandName()) or "Shoot"
  local s, a = T[wn], T["Auto Shot"]
  local shots = s and s.c or 0
  local total = (s and s.d or 0) + (a and a.d or 0)
  if shots >= 5 and total > 0 then return { per = total / shots, shots = shots, total = total } end
end

-- every spell of a rule list that the lab may model (bounded)

-- ---------------------------------------------------------------------------------------------------------------------
-- fight and player profile
-- ---------------------------------------------------------------------------------------------------------------------
function F.Fight()
  local L = ns.db and ns.db.dmgLab
  local ds, packs, n = {}, 0, 0
  local D = ns.DamageLab
  for _, r in ipairs((L and L.log) or {}) do   -- this class's fights only (the log can hold another class's rows from before the lab was split per character)
    local mine = true
    if D and D.Mine then local ok, m = pcall(D.Mine, r); if ok then mine = m and true or false end end
    if mine and not r.dummy and type(r.dur) == "number" and r.dur >= 3 and r.dur <= 300 then ds[#ds + 1] = r.dur; packs = packs + (r.pk0 or r.pk or 1); n = n + 1 end
  end
  local mean, sd = 20, 8
  if #ds >= 5 then
    local s = 0; for _, v in ipairs(ds) do s = s + v end mean = s / #ds
    local q = 0; for _, v in ipairs(ds) do q = q + (v - mean) ^ 2 end sd = math.sqrt(q / math.max(#ds - 1, 1))
  end
  local auto = 0   -- background damage per second: auto attacks, wand, pet (what the meter saw minus the lab spell's share is not separable, so this is the lifetime tally rate)
  local T = L and L.tally
  if T then
    -- 5.0.187: damage per fight it appeared in, over your average fight length. It used to divide the LIFETIME damage by the seconds of the last 300 logged fights
    -- only, so the background damage grew without end as you played. A caster's "Auto Shot" is the wand: the simulator casts that itself, so it is not background.
    local wand = F.WandClass()
    local per = 0
    for nm, t in pairs(T) do if (nm == "Attack" or (nm == "Auto Shot" and not wand)) and (t.f or 0) > 0 then per = per + (t.d or 0) / t.f end end
    if mean > 0 then auto = per / mean end
  end
  return { ttd = { mean = mean, sd = sd, n = #ds }, idle = 0.1, packs = n > 0 and packs / n or 1, auto = auto }
end
function F.Player()
  local cls = select(2, pc(_G.UnitClass, "player"))
  local lv = num((pc(_G.UnitLevel, "player"))) or 1
  local out = { class = cls, level = lv, power = {}, hasteMult = 1, drinkSecs = 18 }
  local mana = num((pc(_G.UnitPowerMax, "player", 0)))
  if mana and mana > 0 then
    -- mana regeneration: the mana call first (GetPowerRegen answers for the power you show now: rage in Bear Form), and the game's own while-casting rate when it gives one
    local mb, mc = pc(_G.GetManaRegen); mb, mc = num(mb), num(mc)
    local base = (mb and mb > 0 and mb) or ((num((pc(_G.UnitPowerType, "player"))) == 0) and num((pc(_G.GetPowerRegen)))) or mana / 100
    out.power.MANA = { max = mana, regen = base, regenCasting = (mc and mc >= 0 and mc <= base) and mc or base * 0.3 }
  end
  if cls == "ROGUE" or cls == "DRUID" then out.power.COMBO = { max = 5, start = 0 } end   -- combo points: built and spent by the spells' own facts (gains / spendAll)
  out.power.RAGE = { max = 100, perDamage = 0.01 }
  out.power.ENERGY = { max = 100, regen = 10 }
  out.power.FOCUS = { max = 100, regen = 5 }
  return out
end

-- ---------------------------------------------------------------------------------------------------------------------
-- per-build facts with spread, recorded from the lab's fights: n, sum and sum of squares of damage per cast, per spell, per build key
-- ---------------------------------------------------------------------------------------------------------------------
function F.Record(cur)
  local L = ns.db and ns.db.dmgLab; if not (L and cur and cur.dmg and cur.dmg.spells and cur.cc) then return end
  local bk = F.BuildKey2()
  L.facts = L.facts or {}
  L.factsAt = L.factsAt or {}
  if not L.facts[bk] then
    -- keep the 8 builds used most recently. The old loop meant to keep the 6 newest but removed whichever the table walk gave it (and skipped the first), so a build
    -- with dozens of measured fights could vanish while a one-fight build stayed: the damage-per-cast duels kept losing their casts.
    local keys = {}; for k in pairs(L.facts) do keys[#keys + 1] = k end
    table.sort(keys, function(a, b) local x, y = L.factsAt[a] or 0, L.factsAt[b] or 0; if x ~= y then return x < y end return a < b end)
    for i = 1, #keys - 7 do L.facts[keys[i]] = nil; L.factsAt[keys[i]] = nil end
    L.facts[bk] = {}
  end
  L.factsAt[bk] = (_G.time and _G.time()) or 0
  for k in pairs(L.factsAt) do if not L.facts[k] then L.factsAt[k] = nil end end
  local t = L.facts[bk]
  for nm, amt in pairs(cur.dmg.spells) do
    local c = tonumber(rawget(cur.cc, nm))
    if type(nm) == "string" and type(amt) == "number" and c and c > 0 then
      local x = amt / c
      local f = t[nm] or { n = 0, sx = 0, sxx = 0 }; t[nm] = f
      f.n = f.n + 1; f.sx = f.sx + x; f.sxx = f.sxx + x * x
    end
  end
  L.factsRev = (L.factsRev or 0) + 1
  cache = {}
end

-- ---------------------------------------------------------------------------------------------------------------------
-- Classic Era: no damage meter, so the combat log is read, but ONLY during a lab fight (registered at the pull, released afterwards)
-- ---------------------------------------------------------------------------------------------------------------------
local era = { active = false, spells = {}, total = 0, t0 = 0 }
local eraFrame
local DAMAGE_EVENTS = { SPELL_DAMAGE = true, RANGE_DAMAGE = true, SPELL_PERIODIC_DAMAGE = true, DAMAGE_SHIELD = true, SWING_DAMAGE = true }
function F.EraAvailable() return ns.Game and ns.Game.has and ns.Game.has("readsCombatLog") and type(_G.CombatLogGetCurrentEventInfo) == "function" and true or false end
local function eraOnEvent()
  if not era.active then return end
  local _, sub, _, src, _, _, _, _, _, _, _, a1, a2, _, a4, a5 = _G.CombatLogGetCurrentEventInfo()
  if not DAMAGE_EVENTS[sub] or src ~= era.me then return end
  local amount, name
  if sub == "SWING_DAMAGE" then amount, name = a1, "Attack" else amount, name = a4, a2 end
  if type(amount) ~= "number" then return end
  era.total = era.total + amount
  if type(name) == "string" then era.spells[name] = (era.spells[name] or 0) + amount end
end
function F.EraBegin()
  if not F.EraAvailable() then return end
  era.active, era.spells, era.total, era.t0 = true, {}, 0, _G.GetTime and _G.GetTime() or 0
  era.me = _G.UnitGUID and select(2, pcall(_G.UnitGUID, "player")) or nil
  era.me = era.me or (_G.UnitGUID and _G.UnitGUID("player"))
  if not eraFrame then eraFrame = _G.CreateFrame("Frame"); eraFrame:SetScript("OnEvent", eraOnEvent) end
  pcall(eraFrame.RegisterEvent, eraFrame, "COMBAT_LOG_EVENT_UNFILTERED")
end
function F.EraEnd(dur)
  if not era.active then return nil end
  era.active = false
  if eraFrame then pcall(eraFrame.UnregisterEvent, eraFrame, "COMBAT_LOG_EVENT_UNFILTERED") end
  if era.total <= 0 then return nil end
  return { from = "combatlog", done = era.total, dur = dur or ((_G.GetTime and _G.GetTime() or 0) - era.t0), spells = era.spells }
end

-- ---------------------------------------------------------------------------------------------------------------------
-- items (patch 9): on-use gear, potions, healthstones. Same shape as Spell(): the item's own use-spell gives cast, cooldown, buff, damage.
-- ---------------------------------------------------------------------------------------------------------------------
function F.Item(itemID)
  itemID = type(itemID) == "table" and itemID[1] or itemID
  if type(itemID) ~= "number" then return nil end
  local key = "item:" .. itemID
  if cache[key] then return cache[key] end
  local spellName, sid
  if _G.C_Item and _G.C_Item.GetItemSpell then spellName, sid = pc(_G.C_Item.GetItemSpell, itemID) end
  if not spellName and AzerothMentor5NS.Api.Old.GetItemSpell then spellName, sid = pc(AzerothMentor5NS.Api.Old.GetItemSpell, itemID) end
  local out
  if type(spellName) == "string" and not secret(spellName) then
    local base = F.Spell(spellName)
    out = {}; for k, v in pairs(base) do out[k] = v end
    out.name, out.item = "item:" .. itemID, itemID
    if num(sid) and _G.GetSpellBaseCooldown then local ms = pc(_G.GetSpellBaseCooldown, sid); if num(ms) and ms > 0 then out.cd = ms / 1000 end end
  end
  cache[key] = out or false
  return out
end
-- the on-use gear you wear (trinkets, rings, cloaks ...): [{ slot, id, spell, cd, kind }]
function F.OnUseGear()
  local out = {}
  for slot = 1, 19 do
    local id = num((pc(_G.GetInventoryItemID, "player", slot)))
    if id then
      local f = F.Item(id)
      if f and (f.cd or 0) >= 20 then out[#out + 1] = { slot = slot, id = id, spell = f.name, cd = f.cd, kind = f.kind } end
    end
  end
  return out
end

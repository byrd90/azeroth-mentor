-- Rotation Lab, tooltip reader (5.0): reads what a careful player reads. Every spell tooltip and every TAKEN talent is turned into a small model:
-- damage, healing, damage over time, cast time, cooldown, cost, range, combo points, buffs, "chance to", reactive conditions, and what talents change.
-- Nothing runs at load or while idle: a tooltip is read the first time something asks for that spell (never in a fight), and kept until your talents,
-- spells or level change. English text only: another language gives no model and the lab falls back to measured numbers, as before.
-- HONEST BY DESIGN: every parsed field carries a confidence ("high", "mid", "low"), and every sentence with a number or a rule word that no pattern
-- understood is KEPT (model.unparsed / T.Soon()) so unknown wording shows up as a "coming soon" list instead of being dropped.
-- Consumers: Lab/Theory.lua (theorycraft), Lab/Facts.lua (tooltip numbers as the lowest-trust prior). Reuses ns.LabFacts.ParseText as a second opinion.
local ns = AzerothMentor5NS.L4
local T = {}
ns.LabTip = T

local tonumber, type, pairs, ipairs, tostring = tonumber, type, pairs, ipairs, tostring
local function secret(v) return (ns.IsSecret and ns.IsSecret(v)) or (type(_G.issecretvalue) == "function" and _G.issecretvalue(v) == true) or false end
local function pc(fn, ...) if type(fn) ~= "function" then return nil end local ok, a, b, c, d, e, f = pcall(fn, ...); if ok then return a, b, c, d, e, f end end
local function str(v) if type(v) == "string" and not secret(v) and v ~= "" then return v end end
local function num(v) if type(v) == "number" and not secret(v) then return v end end

local SCHOOL = { fire = true, frost = true, shadow = true, arcane = true, nature = true, holy = true, physical = true }
local POWER = { mana = "MANA", rage = "RAGE", energy = "ENERGY", focus = "FOCUS", health = "HEALTH" }
T.SCHOOLS = SCHOOL

-- ---------------------------------------------------------------------------------------------------------------------
-- text helpers
-- ---------------------------------------------------------------------------------------------------------------------
function T.Clean(s)
  s = tostring(s or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|n", "\n"):gsub("\r", "")
  s = s:gsub("|T.-|t", ""):gsub("|A.-|a", "")
  for _ = 1, 2 do s = s:gsub("(%d),(%d%d%d)", "%1%2") end   -- 1,250 -> 1250
  return s
end
local function trim(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end
-- the first match of pat is blanked out of w (so a later, looser pattern cannot read the same number again); returns the new w and the captures
local function take(w, pat)
  local a, b, c1, c2, c3, c4 = w:find(pat)
  if not a then return w end
  return w:sub(1, a - 1) .. ("~"):rep(b - a + 1) .. w:sub(b + 1), c1, c2, c3, c4
end
local function secs(n, unit)
  n = tonumber(n); if not n then return nil end
  unit = unit or "sec"
  if unit:find("^min") then return n * 60 elseif unit:find("^h") then return n * 3600 end
  return n
end
local function sentences(text)
  local out = {}
  text = trim((text:gsub(":%s*\n", ". "):gsub("\n", " ")))
  if text == "" then return out end
  if not text:find("[%.!]$") then text = text .. "." end
  for s in (text .. " "):gmatch("(.-[%.!])%s+") do s = trim(s); if s ~= "" and s ~= "." then out[#out + 1] = s end end
  return out
end
T.Sentences = sentences
local WORDS = { "chance", "increas", "reduc", "damage", "%f[%a]heal", "only us", "must ", "cannot", "absorb", "restor", "combo", "threat", "extra attack", "cooldown", "critical" }
local function interesting(s)
  if s:find("%d") then return true end
  for i = 1, #WORDS do if s:find(WORDS[i]) then return true end end
  return false
end

-- ---------------------------------------------------------------------------------------------------------------------
-- header lines ("25 Mana", "30 yd range", "2 sec cast", "6 sec cooldown", "Requires Cat Form" ...). Returns true when the line was one.
-- ---------------------------------------------------------------------------------------------------------------------
local function header(m, l)
  local a, b = l:match("^rank (%d+)$"); if a then m.rank = tonumber(a); return true end
  a, b = l:match("^(%d+) (%a+)$")
  if a and POWER[b] then m.cost = { type = POWER[b], n = tonumber(a) }; m.conf.cost = "high"; return true end
  a = l:match("^([%d%.]+)%% of base mana$"); if a then m.costPct = tonumber(a); m.conf.cost = "low"; return true end
  a, b = l:match("^([%d%.]+) (%a+) cast$"); if a then m.cast = secs(a, b); m.conf.cast = "high"; return true end
  if l == "instant" or l == "instant cast" then m.cast = 0; m.instant = true; m.conf.cast = "high"; return true end
  if l == "channeled" then m.channel = true; m.cast = m.cast or 0; return true end
  a, b = l:match("^channeled %(([%d%.]+) (%a+) cast%)$"); if a then m.channel = true; m.cast = 0; m.channelDur = secs(a, b); return true end
  if l == "next melee" or l == "next attack" then m.nextMelee = true; m.cast = 0; return true end
  a, b = l:match("^([%d%.]+) (%a+) cooldown$"); if a then m.cd = secs(a, b); m.conf.cd = "high"; return true end
  a, b = l:match("^([%d%.]+) (%a+) recharge$"); if a then m.cd = secs(a, b); m.conf.cd = "mid"; return true end
  a = l:match("^(%d+) charges?$"); if a then m.charges = tonumber(a); return true end
  a, b = l:match("^(%d+)%-(%d+) yd range$"); if a then m.rangeMin, m.range = tonumber(a), tonumber(b); m.conf.range = "high"; return true end
  a = l:match("^(%d+) yd range$"); if a then m.range = tonumber(a); m.conf.range = "high"; return true end
  if l == "melee range" then m.melee = true; m.range = 5; m.conf.range = "high"; return true end
  if l == "unlimited range" then m.range = 100; return true end
  a = l:match("^requires (.+)$"); if a then m.requires = m.requires or {}; m.requires[#m.requires + 1] = a; return true end
  if l == "passive" then m.passive = true; return true end
  if l:find("^reagents?:") or l:find("^tools?:") or l:find("^talent$") or l:find("^racial") then return true end
  return false
end

-- one "N points: ..." line of a finishing move
local function comboLine(m, l)
  local n, rest = l:match("^%s*(%d)%s*points?%s*:%s*(.-)%.?%s*$")
  if not n then return false end
  n = tonumber(n); m.perPoint = m.perPoint or {}
  local p = {}
  local a, b = rest:match("(%d+)%s*%-%s*(%d+) damage"); if not a then a, b = rest:match("(%d+) to (%d+) damage") end
  if a then p.min, p.max = tonumber(a), tonumber(b)
  else
    local t, d = rest:match("(%d+) damage over ([%d%.]+) sec")
    if t then p.dot, p.dur = tonumber(t), tonumber(d)
    else
      local one = rest:match("(%d+) damage"); local s = rest:match("([%d%.]+) sec")
      if one then p.min, p.max = tonumber(one), tonumber(one) elseif s then p.secs = tonumber(s) else return false end
    end
  end
  m.perPoint[n] = p; m.finisher = true
  return true
end

-- ---------------------------------------------------------------------------------------------------------------------
-- one description sentence (lower case). Returns true when at least one pattern understood something in it.
-- ---------------------------------------------------------------------------------------------------------------------
local function school(m, w) if w and SCHOOL[w] then m.school = m.school or w end end
local function sentence(m, s)
  local hit = false
  local w = s
  local a, b, c, d
  -- healing first: "heals ... for 42 to 51", "of 45 damage over 15 sec", "for 32 over 12 sec"
  if s:find("%f[%a]heals?%f[%A]") or s:find("%f[%a]healing [%a ]-for %d") then
    w, a, b = take(w, "(%d+) to (%d+)")
    if a then m.heal = { min = tonumber(a), max = tonumber(b) }; m.conf.heal = "high"; hit = true end
    w, a, b = take(w, "(%d+) d?a?m?a?g?e? ?over ([%d%.]+) sec")
    if a then m.hot = { total = tonumber(a), dur = tonumber(b) }; m.conf.hot = "high"; hit = true end
    c = w:match("every ([%d%.]+) sec"); if c and m.hot then m.hot.tick = tonumber(c) end
    if not m.heal and not m.hot then
      a = s:match("for (%d+)%f[^%d%%]")
      if a and not s:find("for " .. a .. " sec") and not s:find("for " .. a .. " min") then m.heal = { min = tonumber(a), max = tonumber(a) }; m.conf.heal = "mid"; hit = true end
    end
    if hit then m.conf.heal = m.conf.heal or "high" end
    return hit or false
  end
  if s:find("absorb") then a = s:match("absorb%a* (%d+)"); if a then m.absorb = tonumber(a); return true end end
  -- execute style: extra resource turned into damage
  w, a = take(w, "each extra point of rage into (%d+) additional damage"); if a then m.execPerRage = tonumber(a); hit = true end
  -- damage over time
  w, a, b, c = take(w, "(%d+)%s+(%a*)%s*damage over ([%d%.]+) sec")
  if a then m.dot = { total = tonumber(a), dur = tonumber(c) }; school(m, b); m.conf.dot = "high"; hit = true end
  if not m.dot then
    w, a, b, c = take(w, "(%d+)%s+(%a*)%s*damage each second for ([%d%.]+) sec")
    if not a then w, a, b, c = take(w, "(%d+)%s+(%a*)%s*damage every second for ([%d%.]+) sec") end
    if a then m.dot = { total = tonumber(a) * tonumber(c), dur = tonumber(c), tick = 1 }; school(m, b); m.conf.dot = "mid"; hit = true
    else
      w, a, b, c = take(w, "(%d+)%s+(%a*)%s*damage every ([%d%.]+) sec")
      if a then
        local dur = tonumber(w:match("for ([%d%.]+) sec") or w:match("lasts ([%d%.]+) sec") or s:match("over ([%d%.]+) sec"))
        m.dot = { tick = tonumber(c), per = tonumber(a) }; school(m, b); hit = true
        if dur then m.dot.dur = dur; m.dot.total = tonumber(a) * math.floor(dur / tonumber(c) + 1e-6); m.conf.dot = "mid" else m.pendingTick = true; m.conf.dot = "low" end
      end
    end
  end
  c = w:match("every ([%d%.]+) sec"); if c and m.dot and not m.dot.tick then m.dot.tick = tonumber(c) end
  -- weapon based
  w, a = take(w, "weapon damage plus (%d+)"); if a then m.weapon = { plus = tonumber(a), pct = 1, kind = "melee" }; hit = true end
  if not a then w, a = take(w, "ranged damage plus (%d+)"); if a then m.weapon = { plus = tonumber(a), pct = 1, kind = "ranged" }; hit = true end end
  if not a then w, a = take(w, "(%d+) damage in addition to"); if a then m.weapon = { plus = tonumber(a), pct = 1, kind = "melee" }; hit = true end end
  if not a then w, a = take(w, "increases melee damage by (%d+)"); if a then m.weapon = { plus = tonumber(a), pct = 0, kind = "melee", next = true }; m.nextMelee = true; hit = true end end
  if not a then w, a = take(w, "increases ranged damage by (%d+)"); if a then m.weapon = { plus = tonumber(a), pct = 1, kind = "ranged" }; hit = true end end
  if not a then
    w, a = take(w, "(%d+)%% of y?o?u?r? ?weapon damage"); if not a then w, a = take(w, "(%d+)%% weapon damage") end
    if a then m.weapon = { plus = 0, pct = tonumber(a) / 100, kind = "melee" }; hit = true end
  end
  if not m.weapon and w:find("weapon damage") then m.weapon = { plus = 0, pct = 1, kind = "melee" }; hit = true end
  if m.weapon and (s:find("%f[%a]shot%f[%A]") or s:find("ranged")) then m.weapon.kind = "ranged" end
  w, a = take(w, "(%d+)%% of y?o?u?r? ?attack power"); if a then m.apPct = tonumber(a) / 100; m.conf.ap = "mid"; hit = true end
  if m.weapon then m.conf.direct = "mid" end
  -- direct damage: "92 to 104 Shadow damage", "6-10 damage", "125 damage"
  w, a, b, c = take(w, "(%d+) to (%d+)%s+(%a*)%s*damage")
  if not a then w, a, b, c = take(w, "(%d+)%s*%-%s*(%d+)%s+(%a*)%s*damage") end
  if a then m.direct = { min = tonumber(a), max = tonumber(b) }; school(m, c); m.conf.direct = "high"; hit = true
  else
    w, a, c = take(w, "(%d+)%s+(%a*)%s*damage")
    if a and c ~= "taken" then
      if m.weapon and (c == "additional" or c == "extra" or c == "bonus") and m.weapon.plus == 0 then m.weapon.plus = tonumber(a)
      elseif not m.direct then m.direct = { min = tonumber(a), max = tonumber(a) }; school(m, c); m.conf.direct = m.conf.direct or "high" end
      hit = true
      if w:find("(%d+)%s+(%a*)%s*damage") then m.conf.direct = "low" end   -- a second loose number: which one is the hit is a guess
    end
  end
  -- combo points
  if s:find("finishing move", 1, true) then m.finisher = true; hit = true end
  a = s:match("awards? (%d+) combo point"); if a then m.combo = tonumber(a); hit = true elseif s:find("awards? %a+ combo point") then m.combo = 1; hit = true end
  -- reactive conditions
  a = s:match("less than (%d+)%% health") or s:match("below (%d+)%% health") or s:match("(%d+)%% or less health") or s:match("(%d+)%% health or less")
  if a then m.reactive = m.reactive or {}; m.reactive.below = tonumber(a); m.conf.reactive = "high"; hit = true end
  a = s:match("only use?able after (.-)%.?$") or s:match("must follow an? (.-)%.?$") or s:match("after you (%a+)") or s:match("after the target (%a+)")
  if a then m.reactive = m.reactive or {}; m.reactive.after = a; m.conf.reactive = m.conf.reactive or "mid"; hit = true end
  if s:find("must be behind") or s:find("from behind") then m.behind = true; hit = true end
  if s:find("only one %a+ per") then m.exclusive = s:match("only one (%a+) per"); hit = true end
  -- chance, extra attacks, stacks, charges, threat
  a, b = s:match("(%d+)%% chance (.-)%.?$"); if a then m.proc = { chance = tonumber(a) / 100, text = b }; m.conf.proc = "mid"; hit = true end
  do
    local WN = { one = 1, two = 2, three = 3, four = 4 }
    local p0 = s:gsub("extra attack power", "~"):gsub("additional attack power", "~")
    a = p0:match("(%w+) extra attacks?") or p0:match("(%w+) additional attacks?")
    local nA = a and (tonumber(a) or WN[a] or ((a == "an" or a == "a") and 1))
    if nA then m.extraAttacks = nA; hit = true end
  end
  if s:find("per combo point") then hit = true end
  if s:find("cannot be blocked") or s:find("cannot be dodged") or s:find("cannot be parried") or s:find("cannot be resisted") then m.unavoidable = true; hit = true end
  a = s:match("stacks? up to (%d+) times") or s:match("applied up to (%d+) times"); if a then m.maxStack = tonumber(a); hit = true end
  a = s:match("(%d+) charges"); if a then m.charges = m.charges or tonumber(a); hit = true end
  if s:find("amount of threat") or s:find("%f[%a]taunts?%f[%A]") then m.threat = true; hit = true end
  a = s:match("(%d+) %a* ?threat"); if a then m.threat = tonumber(a); hit = true end
  -- area
  a = s:match("up to (%d+) %a* ?targets") or s:match("up to (%d+) %a* ?enemies") or s:match("hitting (%d+) targets")
  if a then m.aoe = true; m.maxTargets = tonumber(a); hit = true
  elseif s:find("all %a* ?enemies") or s:find("enemies within") or s:find("area of effect") or s:find("selected area") or s:find("all targets") or s:find("enemies in ") or s:find("nearby enemies") then m.aoe = true; hit = true end
  -- "increases X by N%" (a buff on you, or a debuff on the target), and how long it lasts
  a, b = w:match("increas%a+ (.-) by (%d+)%%")
  if a then
    local e = { what = a, pct = tonumber(b) }
    m.effects = m.effects or {}; m.effects[#m.effects + 1] = e; m.pendingEffect = e; hit = true
  else
    a, b = w:match("increas%a+ (.-) by (%d+)%f[^%d%%]")
    if a then m.effects = m.effects or {}; m.effects[#m.effects + 1] = { what = a, flat = tonumber(b) }; m.pendingEffect = m.effects[#m.effects]; hit = true end
  end
  a, b = w:match("for ([%d%.]+) (%a+)%f[%A]"); if not (a and (b:find("^sec") or b:find("^min") or b:find("^hour"))) then a, b = w:match("lasts ([%d%.]+) (%a+)") end
  if a and (b:find("^sec") or b:find("^min") or b:find("^hour")) then
    m.dur = secs(a, b); m.conf.dur = "mid"; hit = true
    if m.pendingTick and m.dot and m.dot.per then m.dot.dur = m.dur; m.dot.total = m.dot.per * math.floor(m.dur / m.dot.tick + 1e-6); m.pendingTick = nil; m.conf.dot = "mid" end
  end
  for _, k in ipairs({ "stun", "slow", "root", "immobiliz", "silenc", "fear", "disorient", "incapacitat", "interrupt", "daze", "sleep" }) do if s:find(k) then m.cc = k; hit = true; break end end
  return hit
end

-- ---------------------------------------------------------------------------------------------------------------------
-- T.ParseSpell(name, lines) -> model.   lines: the tooltip's text lines (left and right texts, in order), or just the description.
-- ---------------------------------------------------------------------------------------------------------------------
function T.ParseSpell(name, lines)
  if type(lines) == "string" then lines = { lines } end
  local m = { name = name, lname = tostring(name or ""):lower(), conf = {}, unparsed = {}, flavor = 0 }
  local desc = {}
  for i, raw in ipairs(lines or {}) do
    if type(raw) == "string" then
      for line in (T.Clean(raw) .. "\n"):gmatch("(.-)\n") do
        local l = trim(line):lower()
        if l == "" or (i == 1 and l == m.lname) then -- the title
        elseif header(m, l) then
        elseif comboLine(m, l) then
        else desc[#desc + 1] = trim(line) end
      end
    end
  end
  m.text = table.concat(desc, "\n")
  local any = false
  for _, s in ipairs(sentences(m.text)) do
    local ok, hit = pcall(sentence, m, s:lower())
    if ok and hit then any = true
    elseif interesting(s:lower()) then m.unparsed[#m.unparsed + 1] = s
    else m.flavor = m.flavor + 1 end
  end
  m.pendingTick = nil
  -- finishing move: the top row of its table is the full-points value
  if m.perPoint then
    local top = 0; for n in pairs(m.perPoint) do if n > top then top = n end end
    local p = m.perPoint[top]; m.maxPoints = top
    if p.min then m.direct = { min = p.min, max = p.max }; m.conf.direct = "high" end
    if p.dot then m.dot = { total = p.dot, dur = p.dur }; m.conf.dot = "high" end
    if p.secs then m.dur = p.secs end
  end
  -- a buff or debuff: the last "increases X by N%" with a duration
  for _, e in ipairs(m.effects or {}) do
    if e.pct and m.dur then
      local what = e.what
      m.buff = m.buff or { dur = m.dur }
      if what:find("damage taken") or what:find("damage dealt to") or what:find("damage done to") then m.buff.dmgMult = 1 + e.pct / 100; m.buff.target = true
      elseif what:find("attack speed") or what:find("casting speed") or what:find("haste") then m.buff.hasteMult = 1 + e.pct / 100
      elseif what:find("damage") then m.buff.dmgMult = 1 + e.pct / 100 end
      m.conf.buff = "mid"
    elseif e.flat and e.what:find("attack power") then m.buff = m.buff or { dur = m.dur }; m.buff.ap = e.flat; m.conf.buff = "mid" end
  end
  m.pendingEffect = nil
  if m.dot and m.direct and m.dot.total == m.direct.min and m.direct.min == m.direct.max and not m.perPoint then m.direct = nil end
  -- second opinion from the lab's older reader (ns.LabFacts.ParseText): a disagreement lowers the confidence, and it adds charges / chance it found
  local LF = ns.LabFacts
  if LF and LF.ParseText and m.text ~= "" then
    local ok, old = pcall(LF.ParseText, m.text)
    if ok and type(old) == "table" then
      if old.direct and m.direct and not m.weapon and math.abs(old.direct - (m.direct.min + m.direct.max) / 2) > 0.5 then m.conf.direct = "low"; m.disagree = old.direct end
      if old.charges and not m.charges then m.charges = old.charges end
      if LF.CHANNELS and LF.CHANNELS[name] and m.dot then m.channel = true end
    end
  end
  if m.channel and m.dot and not m.channelDur then m.channelDur = m.dot.dur end
  if not m.school and (m.weapon or (m.cost and (m.cost.type == "RAGE" or m.cost.type == "ENERGY")) or m.melee) then m.school = "physical" end
  m.kind = (m.direct or m.weapon) and "direct" or m.dot and "dot" or (m.heal or m.hot) and "heal" or m.buff and "buff" or "util"
  if not any and m.kind == "util" and m.text ~= "" and #m.unparsed == 0 and not m.passive then m.unparsed[1] = m.text:gsub("\n", " ") end
  return m
end

-- the average of what the tooltip says, without stats: direct hit, weapon bonus only (the weapon swing itself needs the character sheet)

-- ---------------------------------------------------------------------------------------------------------------------
-- talents: text -> modifiers on named spells or spell classes
--   mod = { field = "dmg"|"crit"|"critbonus"|"cd"|"cost"|"dur"|"cast"|"range"|"hit", op = "mul"|"add", v, part = "direct"|"dot"|nil,
--           targets = { { kind = "name"|"school"|"all"|"dot"|"heal"|"instant"|"melee"|"ranged", key } }, from = talent name, conf }
-- T.ParseTalent(name, rank, maxRank, text, shown) -> mods, unparsed.   shown = the text already shows the value for the rank you have.
-- ---------------------------------------------------------------------------------------------------------------------
local CLASSWORD = { ["damage over time"] = "dot", periodic = "dot", healing = "heal", ["instant cast"] = "instant", instant = "instant", melee = "melee", ["melee weapons"] = "melee",
  ranged = "ranged", ["ranged weapons"] = "ranged", all = "all", offensive = "all", damaging = "all", [""] = "all", damage = "all", spell = "all", ["all spells"] = "all" }
local function targets(t)
  local out = {}
  t = (" " .. t .. " "):gsub(" and ", ", "):gsub(" or ", ", ")
  for piece in (t .. ","):gmatch("([^,]*),") do
    local p = trim(piece)
    for _ = 1, 2 do p = p:gsub(" spells?$", ""):gsub(" abilit%a+$", ""):gsub(" attacks?$", ""):gsub(" totems?$", " totem"):gsub("^all ", ""):gsub("^your ", "") end
    p = trim(p)
    if p ~= "" or #out == 0 then
      if SCHOOL[p] then out[#out + 1] = { kind = "school", key = p }
      elseif CLASSWORD[p] then out[#out + 1] = { kind = CLASSWORD[p], key = p }
      else out[#out + 1] = { kind = "name", key = p } end
    end
  end
  return out
end
T.Targets = targets
local function norm(s)
  s = s:lower():gsub("decreases", "reduces"):gsub("lowers", "reduces"):gsub("improves", "increases"):gsub("casting time", "cast time"):gsub(" or life drained", "")
  s = s:gsub("damage dealt", "damage done"):gsub("damage caused", "damage done"):gsub("damage done by your", "damage of your"):gsub("damage done with your", "damage of your")
  s = s:gsub("damage you deal with", "damage of your"):gsub("damage and critical strike chance done by", "damage and critical strike chance of")
  return s
end
function T.ParseTalent(name, rank, maxRank, text, shown)
  local mods, un = {}, {}
  rank, maxRank = tonumber(rank) or 1, tonumber(maxRank) or 1
  text = T.Clean(text or "")
  local perRank = text:lower():find("per rank") or text:lower():find("per point") or text:lower():find("per talent point")
  local scale, conf = 1, "high"
  if perRank then scale = rank elseif not shown and maxRank > 1 then scale = rank; conf = "low" end   -- text without a rank: taken as the first rank's value, times your rank (a guess, marked)
  local function add(field, op, v, tstr, part, c)
    v = tonumber(v); if not v then return end
    mods[#mods + 1] = { field = field, op = op, v = v * scale, part = part, targets = targets(tstr), from = name, conf = c or conf, rank = rank }
  end
  for _, raw in ipairs(sentences(text)) do
    local s = norm(raw)
    local hit = false
    local a, b, c
    a, b = s:match("increases the damage and critical strike chance of your (.-) by ([%d%.]+)%%")
    if a then add("dmg", "mul", b, a); add("crit", "add", b, a); hit = true end
    if not hit then
      c, a, b = s:match("increases the (%a+) damage of your (.-) by ([%d%.]+)%%")
      if a then add("dmg", "mul", b, a, (c == "initial" or c == "direct") and "direct" or ((c == "bleed" or c == "periodic") and "dot") or nil); hit = true end
    end
    if not hit then a, b = s:match("increases the damage of your (.-) by ([%d%.]+)%%"); if a then add("dmg", "mul", b, a); hit = true end end
    if not hit then a, b = s:match("increases your (.-) damage by ([%d%.]+)%%"); if a and not a:find("critical") then add("dmg", "mul", b, a); hit = true end end
    if not hit then
      a, b = s:match("increases the critical strike damage bonus of your (.-) by ([%d%.]+)%%")
      if a then add("critbonus", "mul", b, a); hit = true end
    end
    if not hit then
      a, b = s:match("increases the critical strike chance of your (.-) by ([%d%.]+)%%")
      if not a then a, b = s:match("increases your chance to get a critical strike with (.-) by ([%d%.]+)%%") end
      if not a then a, b = s:match("increases your critical strike chance with (.-) by ([%d%.]+)%%") end
      if a then add("crit", "add", b, a); hit = true end
    end
    if not hit then
      a, b, c = s:match("reduces the cooldown of your (.-) by ([%d%.]+) ?(%%?%a*)")
      if a then if c:sub(1, 1) == "%" then add("cd", "mul", -tonumber(b), a) else add("cd", "add", -(secs(b, c ~= "" and c or "sec") or 0), a) end hit = true end
    end
    if not hit then
      a, b, c = s:match("reduces the %a+ cost of your (.-) by ([%d%.]+)(%%?)")
      if not a then a, b, c = s:match("reduces the cost of your (.-) by ([%d%.]+)(%%?)") end
      if a then add("cost", c == "%" and "mul" or "add", -tonumber(b), a); hit = true end
    end
    if not hit then a, b = s:match("increases the duration of your (.-) by ([%d%.]+) sec"); if a then add("dur", "add", b, a); hit = true end end
    if not hit then
      local e1, e2
      e1, e2, a, b = s:find("reduces the cast time of your (.-) by ([%d%.]+) sec")
      if a then
        add("cast", "add", -tonumber(b), a); hit = true
        for a2, b2 in s:sub(e2 + 1):gmatch("and your (.-) by ([%d%.]+) sec") do add("cast", "add", -tonumber(b2), a2) end
      end
    end
    if not hit then a, b = s:match("increases the range of your (.-) by (%d+)"); if a then add("range", "add", b, a); hit = true end end
    if not hit then a, b = s:match("increases your chance to hit with (.-) by ([%d%.]+)%%"); if a then add("hit", "add", b, a); hit = true end end
    if not hit and interesting(s) then un[#un + 1] = raw end
  end
  return mods, un
end

-- does a talent modifier apply to this spell model?  tree = the spellbook tab the spell sits in (lower case), when known
function T.Applies(mod, m)
  for _, t in ipairs(mod.targets) do
    local k = t.kind
    if k == "all" then return true
    elseif k == "school" then if m.school == t.key then return true end
    elseif k == "dot" then if m.dot then return true end
    elseif k == "heal" then if m.heal or m.hot then return true end
    elseif k == "instant" then if m.cast == 0 and not m.channel then return true end
    elseif k == "melee" then if m.melee or (m.weapon and m.weapon.kind == "melee") or (m.cost and (m.cost.type == "RAGE" or m.cost.type == "ENERGY")) then return true end
    elseif k == "ranged" then if m.weapon and m.weapon.kind == "ranged" then return true end
    elseif k == "name" then
      local key = t.key
      if m.lname == key or m.lname == key:gsub("s$", "") then return true end
      if m.tree and m.tree == key then return true end
      local word = key:gsub("s$", "")   -- "shocks" -> Flame Shock, "curses" -> Curse of Agony
      if #word >= 4 and not word:find(" ") and m.lname:find("%f[%a]" .. word:gsub("%p", "%%%0") .. "%f[%A]") then return true end
    end
  end
  return false
end
local function copy(t) if type(t) ~= "table" then return t end local o = {}; for k, v in pairs(t) do o[k] = copy(v) end return o end
T.Copy = copy
-- T.Apply(model, mods) -> a copy with the talents on it (model.talents lists what was applied)
local ACTIVATED = { ["Demonic Sacrifice"] = true }      -- 5.0.566: a talent you switch on by giving something up (the pet): its effect is not part of a normal fight with the pet out
function T.Apply(base, mods)
  local m
  for _, mod in ipairs(mods or {}) do
    if not ACTIVATED[mod.from] and T.Applies(mod, base) then
      m = m or copy(base); m.talents = m.talents or {}
      local f, v = mod.field, mod.v
      if f == "dmg" then
        local k = 1 + v / 100
        if mod.part ~= "dot" then
          if m.direct then m.direct.min, m.direct.max = m.direct.min * k, m.direct.max * k end
          if m.weapon and mod.part ~= "direct" then m.weaponMult = (m.weaponMult or 1) * k end
          if m.heal and m.kind == "heal" then m.heal.min, m.heal.max = m.heal.min * k, m.heal.max * k end
        end
        if mod.part ~= "direct" and m.dot and m.dot.total then m.dot.total = m.dot.total * k end
      elseif f == "crit" then m.critAdd = (m.critAdd or 0) + v
      elseif f == "critbonus" then m.critBonus = (m.critBonus or 1) * (1 + v / 100)
      elseif f == "hit" then m.hitAdd = (m.hitAdd or 0) + v
      elseif f == "cd" then if m.cd then m.cd = math.max(0, mod.op == "mul" and m.cd * (1 + v / 100) or m.cd + v) end
      elseif f == "cost" then if m.cost then m.cost.n = math.max(0, mod.op == "mul" and m.cost.n * (1 + v / 100) or m.cost.n + v) end
      elseif f == "cast" then if m.cast and m.cast > 0 then m.cast = math.max(0, m.cast + v) end
      elseif f == "dur" then
        if m.dot and m.dot.dur and m.dot.total then local d0 = m.dot.dur; m.dot.dur = d0 + v; m.dot.total = m.dot.total * m.dot.dur / d0 end
        if m.dur then m.dur = m.dur + v end
        if m.buff and m.buff.dur then m.buff.dur = m.buff.dur + v end
      elseif f == "range" then if m.range then m.range = m.range + v end end
      m.talents[#m.talents + 1] = ("%s (rank %d): %s %s%s%s"):format(tostring(mod.from), mod.rank or 1, f, (v >= 0 and "+" or ""), tostring(v), (mod.op == "mul" or f == "crit" or f == "hit") and "%" or "")
      if mod.conf == "low" then m.conf.talent = "low" end
    end
  end
  return m or base
end

-- ---------------------------------------------------------------------------------------------------------------------
-- reading the game (never in a fight; a hidden or missing text gives nil and is asked again later)
-- ---------------------------------------------------------------------------------------------------------------------
local scan
local function inFight() return _G.InCombatLockdown and pc(_G.InCombatLockdown) == true end
local function infoLines(d)
  if type(d) ~= "table" or type(d.lines) ~= "table" then return nil end
  local out = {}
  for i = 1, math.min(#d.lines, 40) do
    local ln = d.lines[i]
    if type(ln) == "table" then
      if ln.leftText == nil and _G.TooltipUtil and _G.TooltipUtil.SurfaceArgs then pcall(_G.TooltipUtil.SurfaceArgs, ln) end
      local l, r = ln.leftText, ln.rightText
      if secret(l) or secret(r) then return nil end
      if str(l) then out[#out + 1] = l end
      if str(r) then out[#out + 1] = r end
    end
  end
  return #out > 0 and out or nil
end
local function tipLines(setter, ...)
  if not _G.CreateFrame then return nil end
  if not scan then local ok, f = pcall(_G.CreateFrame, "GameTooltip", "AzerothMentor5LabTip", nil, "GameTooltipTemplate"); scan = ok and f or false end
  if not scan or type(scan[setter]) ~= "function" then return nil end
  pcall(scan.SetOwner, scan, _G.WorldFrame or _G.UIParent, "ANCHOR_NONE"); pcall(scan.ClearLines, scan)
  if not pcall(scan[setter], scan, ...) then return nil end
  local out = {}
  local n = num((pc(scan.NumLines, scan))) or 0
  for i = 1, math.min(n, 40) do
    for _, side in ipairs({ "TextLeft", "TextRight" }) do
      local fs = _G["AzerothMentor5LabTip" .. side .. i]
      local tx = fs and pc(fs.GetText, fs)
      if secret(tx) then pcall(scan.Hide, scan); return nil end
      if str(tx) and (side == "TextLeft" or pc(fs.IsShown, fs)) then out[#out + 1] = tx end
    end
  end
  pcall(scan.Hide, scan)
  return #out > 0 and out or nil
end
-- T.Lines(id, name) -> lines, source ("info" = the game's tooltip data, "tip" = a hidden tooltip, "desc" = the description only)
function T.Lines(id, name)
  if not id or inFight() then return nil end
  local CI = _G.C_TooltipInfo
  if CI and CI.GetSpellByID then local l = infoLines(pc(CI.GetSpellByID, id)); if l then return l, "info" end end
  local l = tipLines("SetSpellByID", id); if l then return l, "tip" end
  local d = _G.C_Spell and _G.C_Spell.GetSpellDescription and pc(_G.C_Spell.GetSpellDescription, id)
  if not str(d) and _G.GetSpellDescription then d = pc(_G.GetSpellDescription, id) end
  if str(d) then return { tostring(name or ""), d }, "desc" end
end

local function spellId(name)
  local sid = ns.SpellWatch and ns.SpellWatch.SpellId and ns.SpellWatch.SpellId(name)
  if sid then return sid end
  local n = AzerothMentor5NS.NP; if n and n.API and n.API.ID then return num((pc(n.API.ID, name))) end
end
-- which spellbook tab each spell sits in (talent texts say "your Destruction spells"); built once per scan
local function trees()
  local out = {}
  local SB = _G.C_SpellBook
  if SB and SB.GetNumSpellBookSkillLines and _G.Enum and _G.Enum.SpellBookSpellBank then
    for l = 1, math.min(num((pc(SB.GetNumSpellBookSkillLines))) or 0, 12) do
      local info = pc(SB.GetSpellBookSkillLineInfo, l)
      if type(info) == "table" and str(info.name) then
        local off = num(info.itemIndexOffset) or 0
        for i = off + 1, off + math.min(num(info.numSpellBookItems) or 0, 200) do
          local it = pc(SB.GetSpellBookItemInfo, i, _G.Enum.SpellBookSpellBank.Player)
          if type(it) == "table" and str(it.name) then out[it.name] = info.name:lower() end
        end
      end
    end
  elseif _G.GetNumSpellTabs and _G.GetSpellTabInfo then
    for t = 1, math.min(num((pc(_G.GetNumSpellTabs))) or 0, 12) do
      local tn, _, off, cnt = pc(_G.GetSpellTabInfo, t)
      for i = (num(off) or 0) + 1, (num(off) or 0) + math.min(num(cnt) or 0, 200) do
        local nm = _G.GetSpellBookItemName and pc(_G.GetSpellBookItemName, i, "spell")
        if str(nm) and str(tn) then out[nm] = tn:lower() end
      end
    end
  end
  return out
end

-- your talents with their text: { { name, rank, max, text, shown } }
function T.ReadTalents()
  local out = {}
  if inFight() then return nil end
  local CT, TR, CI = _G.C_ClassTalents, _G.C_Traits, _G.C_TooltipInfo
  if CT and TR and CT.GetActiveConfigID then
    local cid = num((pc(CT.GetActiveConfigID)))
    local cfg = cid and pc(TR.GetConfigInfo, cid)
    if type(cfg) == "table" and type(cfg.treeIDs) == "table" then
      for ti = 1, math.min(#cfg.treeIDs, 6) do
        local nodes = pc(TR.GetTreeNodes, cfg.treeIDs[ti])
        if type(nodes) == "table" then
          for i = 1, math.min(#nodes, 400) do
            local ni = pc(TR.GetNodeInfo, cid, nodes[i])
            local rank = type(ni) == "table" and num(ni.currentRank) or 0
            if rank > 0 and type(ni.entryIDs) == "table" then
              local eid = (type(ni.activeEntry) == "table" and num(ni.activeEntry.entryID)) or num(ni.entryIDs[1])
              local ei = eid and pc(TR.GetEntryInfo, cid, eid)
              local di = type(ei) == "table" and num(ei.definitionID) and pc(TR.GetDefinitionInfo, ei.definitionID)
              if type(di) == "table" then
                local sid = num(di.spellID)
                local nm = str(di.overrideName) or (sid and _G.C_Spell and _G.C_Spell.GetSpellName and str((pc(_G.C_Spell.GetSpellName, sid))))
                local text, shown
                local l = CI and CI.GetTraitEntry and infoLines(pc(CI.GetTraitEntry, eid, rank))
                if l then table.remove(l, 1); text, shown = table.concat(l, "\n"), true end
                if not text then text = str(di.overrideDescription) or (sid and _G.C_Spell and _G.C_Spell.GetSpellDescription and str((pc(_G.C_Spell.GetSpellDescription, sid)))); shown = false end
                if nm and text then out[#out + 1] = { name = nm, rank = rank, max = num(ni.maxRanks) or rank, text = text, shown = shown } end
              end
            end
          end
        end
      end
    end
    if #out > 0 then return out, "traits" end
  end
  for t = 1, math.min(num((pc(_G.GetNumTalentTabs))) or 0, 4) do   -- Classic talent grid
    for i = 1, math.min(num((pc(_G.GetNumTalents, t))) or 0, 40) do
      local nm, _, _, _, rank, maxRank = pc(_G.GetTalentInfo, t, i)
      rank = num(rank) or 0
      if str(nm) and rank > 0 then
        local l = tipLines("SetTalent", t, i)
        if l then
          local keep = {}
          for j = 2, #l do
            local low = l[j]:lower()
            if low:find("^next rank") then break end
            if not (low:find("^rank %d") or low:find("^requires") or low:find("^click to") or low:find("^learn")) then keep[#keep + 1] = l[j] end
          end
          if #keep > 0 then out[#out + 1] = { name = nm, rank = rank, max = num(maxRank) or rank, text = table.concat(keep, "\n"), shown = true } end
        end
      end
    end
  end
  return out, "grid"
end

-- ---------------------------------------------------------------------------------------------------------------------
-- the cache: models per spell name, talent modifiers once, both dropped by T.Invalidate()
-- ---------------------------------------------------------------------------------------------------------------------
local models, raws, mods, talentSoon, talentList, treeOf, talentSrc = {}, {}, nil, nil, nil, nil, nil
T.rev = 0
function T.Invalidate() models, raws, mods, talentSoon, talentList, treeOf = {}, {}, nil, nil, nil, nil; T.rev = T.rev + 1 end
function T.Mods()
  if mods then return mods, talentList end
  local list, src = T.ReadTalents()
  if not list then return {}, {} end   -- in a fight: not cached, asked again later
  local all, soon = {}, {}
  for _, t in ipairs(list) do
    local ok, ms, un = pcall(T.ParseTalent, t.name, t.rank, t.max, t.text, t.shown)
    if ok then
      for _, x in ipairs(ms) do all[#all + 1] = x end
      for _, u in ipairs(un) do soon[#soon + 1] = { from = t.name, kind = "talent", text = u } end
      t.mods = #ms
    end
  end
  mods, talentSoon, talentList, talentSrc = all, soon, list, src
  return mods, talentList
end
-- T.Raw(name) -> the model as the tooltip reads (no talents), T.Model(name) -> with your talents on it. nil when there is no text to read (yet).
function T.Raw(name)
  if type(name) ~= "string" then return nil end
  local r = raws[name]
  if r ~= nil then return r or nil end
  local id = spellId(name)
  local lines, src = T.Lines(id, name)
  if not lines then if not inFight() and id == nil then raws[name] = false end return nil end
  local ok, m = pcall(T.ParseSpell, name, lines)
  if not ok or type(m) ~= "table" then raws[name] = false; return nil end
  m.id, m.src = id, src
  treeOf = treeOf or trees()
  m.tree = treeOf[name]
  raws[name] = m
  return m
end
function T.Model(name)
  local m = models[name]
  if m ~= nil then return m or nil end
  local raw = T.Raw(name)
  if not raw then return nil end
  local ms = T.Mods()
  if mods == nil then return raw end   -- talents not readable right now: the plain tooltip, not cached
  local ok, out = pcall(T.Apply, raw, ms)
  m = ok and out or raw
  models[name] = m
  return m
end
function T.Cached() return models end
-- test hook and offline tool: put a tooltip (lines) and talents in by hand

-- the "coming soon" list: every sentence no pattern understood, and every talent modifier that found no spell to change
function T.Soon()
  local out = {}
  local names = {}; for nm in pairs(raws) do names[#names + 1] = nm end; table.sort(names)
  for _, nm in ipairs(names) do
    local m = raws[nm]
    if m then for _, u in ipairs(m.unparsed or {}) do out[#out + 1] = { from = nm, kind = "spell", text = u } end end
  end
  for _, u in ipairs(talentSoon or {}) do out[#out + 1] = u end
  for _, mod in ipairs(mods or {}) do
    local used = false
    for _, m in pairs(raws) do if m and T.Applies(mod, m) then used = true; break end end
    if not used and mod.field ~= "range" and mod.field ~= "hit" then
      local t = {}; for _, x in ipairs(mod.targets) do t[#t + 1] = x.key end
      out[#out + 1] = { from = mod.from, kind = "talent", text = ("%s %s on \"%s\": no spell you know matches that name"):format(mod.field, tostring(mod.v), table.concat(t, ", ")) }
    end
  end
  return out
end
function T.Status() return ("tooltip models %d, talents %s (%s), revision %d"):format((function() local n = 0; for _, m in pairs(raws) do if m then n = n + 1 end end return n end)(), talentList and #talentList or "not read", tostring(talentSrc or "-"), T.rev) end

AzerothMentor5NS.Mark("Lab/Tooltip")

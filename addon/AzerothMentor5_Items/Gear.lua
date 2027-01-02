local ns = AzerothMentor5NS   -- ported from 4.6 Gear.lua (the stat reader and the compare logic are kept as they were), moved onto the 5.0 core
-- Gear advisor: scores every item with stat values for your class and goal, compares it with what you wear and with the rest of your bags,
-- and says whether it is an upgrade. Written for Mentor; the stat values are in Data/Weights.lua.
local G = {}
ns.Gear = G
local D = ns.Data

-- ---------- reading an item's stats from its tooltip ----------
local STATNAME = { strength = "STR", agility = "AGI", stamina = "STA", intellect = "INT", spirit = "SPI" }
local SCHOOL = { fire = "SPF", frost = "SPFR", shadow = "SPS", arcane = "SPA", nature = "SPN", holy = "SPH", magical = "SP" }
-- Forever gives ratings, the same at every level: this many for 1 percent (defense: for 1 skill point)
local RATING = { crit = 14, hit = 10, spellcrit = 14, spellhit = 10, haste = 10, exp = 10, dodge = 12, parry = 15, block = 5, defense = 1.5 }
-- 5.0.834: "+14 Critical Strike", "+5 Hit", "+20 Haste", "+10 Expertise", "+12 Dodge": how Forever writes them on an item. None of these lines were read before, so the stats counted for nothing.
local SEC = { ["critical strike"] = { "CRIT", "crit" }, ["crit"] = { "CRIT", "crit" }, ["critical hit"] = { "CRIT", "crit" }, ["hit"] = { "HIT", "hit" }, ["haste"] = { "HASTE", "haste" }, ["expertise"] = { "EXP", "exp" },
  ["dodge"] = { "DODGE", "dodge" }, ["parry"] = { "PARRY", "parry" }, ["block"] = { "BLOCK", "block" }, ["shield block"] = { "BLOCK", "block" }, ["defense"] = { "DEF", "defense" },
  ["spell critical strike"] = { "SCRIT", "spellcrit" }, ["spell hit"] = { "SHIT", "spellhit" }, ["spell haste"] = { "HASTE", "haste" } }
-- the same stats as the game's own item data names them, for a wording no pattern knows
local MODKEY = { CRIT = { "ITEM_MOD_CRIT_RATING", "crit" }, HIT = { "ITEM_MOD_HIT_RATING", "hit" }, HASTE = { "ITEM_MOD_HASTE_RATING", "haste" }, EXP = { "ITEM_MOD_EXPERTISE_RATING", "exp" }, DODGE = { "ITEM_MOD_DODGE_RATING", "dodge" }, PARRY = { "ITEM_MOD_PARRY_RATING", "parry" } }
local function isRed(r, g, b) return r and g and b and r > .85 and g < .3 and b < .3 end

local function add(t, k, n) n = tonumber(n); if n and n ~= 0 then t[k] = (t[k] or 0) + n end end

-- lines = { { text, rtext, red } ... } read from the tooltip. Returns stats and a report about requirements.
function G.ParseLines(lines, equipLoc)
  local st, info = {}, { red = {}, unparsed = 0 }
  local ranged = equipLoc == "INVTYPE_RANGED" or equipLoc == "INVTYPE_RANGEDRIGHT" or equipLoc == "INVTYPE_THROWN"
  local inSet = false
  for i, ln in ipairs(lines) do
    local raw = (ln.text or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    local t = raw:lower():gsub("^%s+", ""):gsub("%s+$", "")
    -- other addons add notes to stat lines ("+5 Intellect #5", "+2 Stamina (more health)"): drop them so the stat still reads (4.6.128)
    if t:sub(1, 1) ~= "(" then t = t:gsub("%s+#%d+$", ""):gsub("%s*%b()$", ""):gsub("%s+$", "") end
    if ln.red and i > 1 then
      local rt = (ln.rtext or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
      local c = ((rt == "" or rt:lower() == raw:lower()) and raw or (raw .. " " .. rt)):gsub("^%s+", "")   -- "Thrown" on both sides is one word
      local lvl = t:match("^requires level (%d+)")
      if lvl then info.reqLevel = tonumber(lvl) else info.red[#info.red + 1] = c end
    end
    local lvl = t:match("^requires level (%d+)"); if lvl then info.reqLevel = info.reqLevel or tonumber(lvl) end
    if t:find("^set:") or t:find("^%(%d/%d%)") or t:find("%(%d+%) set:") then inSet = true end
    if i > 1 and not t:find("^set:") and not inSet then
      local handled = false
      local n
      n = t:match("^(%d+) armor$") or t:match("^%+(%d+) armor$")
      if n then add(st, "ARMOR", n); handled = true end
      if not handled then n = t:match("^(%d+) block$"); if n then add(st, "BLOCKVAL", n); handled = true end end
      if not handled then
        n = t:match("%(([%d%.]+) damage per second%)")
        if n then add(st, ranged and "RDPS" or "DPS", n); handled = true end
      end
      if not handled then
        local v, name = t:match("^%+(%d+) (%a+)$")
        if v then
          if STATNAME[name] then add(st, STATNAME[name], v); handled = true
          elseif name == "health" then add(st, "HP", v); handled = true
          elseif name == "mana" then add(st, "MANA", v); handled = true
          elseif name == "defense" then add(st, "DEF", v); handled = true
          end
        end
      end
      if not handled then
        n = t:match("^%+(%d+) all resistances$"); if n then add(st, "RES", n * 5); handled = true end
        if not handled then n = t:match("^%+(%d+) %a+ resistance$"); if n then add(st, "RES", n); handled = true end end
        if not handled then n = t:match("^%+(%d+) attack power$"); if n then add(st, "AP", n); handled = true end end
        if not handled then      -- a stat by its name, with or without the word rating, as points or as percent
          local v3, pc, nm = t:match("^%+(%d+%.?%d*)(%%?) (%a[%a ]*)$"); nm = nm and nm:gsub(" rating$", ""):gsub(" chance$", ""); local e3 = nm and SEC[nm]
          if e3 and not (nm == "defense" and not t:find("rating", 1, true)) then add(st, e3[1], pc == "%" and v3 or v3 / RATING[e3[2]]); handled = true
          elseif nm == "spell power" and pc == "" then add(st, "SP", v3); add(st, "HEAL", v3); handled = true
          elseif nm == "ranged attack power" and pc == "" then add(st, "RAP", v3); handled = true
          elseif nm == "block value" and pc == "" then add(st, "BLOCKVAL", v3); handled = true end
        end
        if not handled then n = t:match("^%+(%d+) spell damage$"); if n then add(st, "SP", n); handled = true end end
        if not handled then n = t:match("^%+(%d+) healing spells$") or t:match("^%+(%d+) healing$"); if n then add(st, "HEAL", n); handled = true end end
        if not handled then n = t:match("^%+(%d+) mana per 5 sec"); if n then add(st, "MP5", n); handled = true end end
        if not handled then local v2, sc = t:match("^%+(%d+) (%a+) spell damage$"); if v2 and SCHOOL[sc] then add(st, SCHOOL[sc], v2); handled = true end end
      end
      if not handled then
        local e = t:match("^equip: (.+)$")
        if e then
          if e:find("when fighting", 1, true) or e:find("against ", 1, true) and not e:find("block", 1, true) then handled = true   -- conditional bonuses are not counted
          else
            local m
            m = e:match("increases ranged attack power by (%d+)"); if m then add(st, "RAP", m); handled = true end
            if not handled then m = e:match("increases attack power by (%d+) in cat"); if m then add(st, "FAP", m); handled = true end end
            if not handled then m = e:match("increases attack power by (%d+)"); if m then add(st, "AP", m); handled = true end end
            if not handled then m = e:match("increases damage and healing done by magical spells and effects by up to (%d+)"); if m then add(st, "SP", m); add(st, "HEAL", m); handled = true end end
            if not handled then m = e:match("increases healing done by spells and effects by up to (%d+)"); if m then add(st, "HEAL", m); handled = true end end
            if not handled then local h2, d2 = e:match("increases healing done by up to (%d+) and damage done by up to (%d+) for all magical spells and effects"); if h2 then add(st, "HEAL", h2); add(st, "SP", d2); handled = true end end
            if not handled then
              local sc; sc, m = e:match("increases damage done by (%a+) spells and effects by up to (%d+)")
              if sc and SCHOOL[sc] then add(st, SCHOOL[sc], m); handled = true end
            end
            if not handled then local kd, pv = e:match("chance to get a (critical strike) with all spells and attacks by (%d+%.?%d*)%%"); if not kd then kd, pv = e:match("chance to (hit) with all spells and attacks by (%d+%.?%d*)%%") end
              if kd then add(st, SEC[kd][1], pv); handled = true end end
            if not handled then local nm, v4 = e:match("^%a+ y?o?u?r? ?(%a[%a ]-) rating by (%d+)"); local e4 = nm and SEC[nm]; if e4 then add(st, e4[1], v4 / RATING[e4[2]]); handled = true end end
            if not handled then m = e:match("increases your attack speed by (%d+)%%") or e:match("increases your casting speed by (%d+)%%") or e:match("attack and casting speed by (%d+)%%"); if m then add(st, "HASTE", m); handled = true end end
            if not handled then m = e:match("restores (%d+) mana per 5 sec"); if m then add(st, "MP5", m); handled = true end end
            if not handled then m = e:match("restores (%d+) health per 5 sec"); if m then add(st, "HP", m); handled = true end end
            if not handled then m = e:match("critical strike with spells by (%d+%.?%d*)%%"); if m then add(st, "SCRIT", m); handled = true end end
            if not handled then m = e:match("critical strike by (%d+%.?%d*)%%"); if m then add(st, "CRIT", m); handled = true end end
            if not handled then m = e:match("chance to hit with spells by (%d+%.?%d*)%%"); if m then add(st, "SHIT", m); handled = true end end
            if not handled then m = e:match("chance to hit by (%d+%.?%d*)%%"); if m then add(st, "HIT", m); handled = true end end
            if not handled then m = e:match("chance to dodge an attack by (%d+%.?%d*)%%"); if m then add(st, "DODGE", m); handled = true end end
            if not handled then m = e:match("chance to parry an attack by (%d+%.?%d*)%%"); if m then add(st, "PARRY", m); handled = true end end
            if not handled then m = e:match("chance to block attacks with a shield by (%d+%.?%d*)%%"); if m then add(st, "BLOCK", m); handled = true end end
            if not handled then m = e:match("block value of your shield by (%d+)"); if m then add(st, "BLOCKVAL", m); handled = true end end
            if not handled then m = e:match("increased defense %+?(%d+)") or e:match("increases defense rating by (%d+)") or e:match("increases your defense skill by (%d+)"); if m then add(st, "DEF", e:find("rating", 1, true) and (m / RATING.defense) or m); handled = true end end
            -- rating style
            if not handled then m = e:match("improves critical strike rating by (%d+)") or e:match("improves your critical strike rating by (%d+)"); if m then add(st, "CRIT", m / RATING.crit); handled = true end end
            if not handled then m = e:match("improves hit rating by (%d+)") or e:match("improves your hit rating by (%d+)"); if m then add(st, "HIT", m / RATING.hit); handled = true end end
            if not handled then m = e:match("improves spell critical strike rating by (%d+)"); if m then add(st, "SCRIT", m / RATING.spellcrit); handled = true end end
            if not handled then m = e:match("improves spell hit rating by (%d+)"); if m then add(st, "SHIT", m / RATING.spellhit); handled = true end end
            if not handled then m = e:match("improves dodge rating by (%d+)"); if m then add(st, "DODGE", m / RATING.dodge); handled = true end end
            if not handled then m = e:match("improves parry rating by (%d+)"); if m then add(st, "PARRY", m / RATING.parry); handled = true end end
            if not handled then m = e:match("improves your shield block rating by (%d+)") or e:match("improves block rating by (%d+)"); if m then add(st, "BLOCK", m / RATING.block); handled = true end end
            if not handled then info.unparsed = info.unparsed + 1; info.unp = info.unp or {}; if #info.unp < 4 then info.unp[#info.unp + 1] = e end end
          end
        end
      end
    end
  end
  return st, info
end

-- the game's tooltip for an item link, read once and kept; red text is how the game says "you cannot use this"
local tip
local cache = {}
local function scanTip()
  if tip then return tip end
  if not CreateFrame then return nil end
  local ok, t = pcall(CreateFrame, "GameTooltip", "MentorGearScan", nil, "GameTooltipTemplate")
  if not ok or not t then return nil end
  tip = t; return tip
end
local function baseHyperlink(link)
  if type(link) == "number" then return "item:" .. link end
  local h = type(link) == "string" and link:match("(item:[%-%d:]*)")
  if not h then return nil end
  return (h:gsub("^item:(%d+):(%-?%d*)", "item:%1:0"))   -- take the enchant off: it does not move with the item
end
local function readLines(h)
  local t = scanTip(); if not t then return nil end
  pcall(t.SetOwner, t, UIParent, "ANCHOR_NONE"); pcall(t.ClearLines, t)
  if not pcall(t.SetHyperlink, t, h) then return nil end
  local n = tonumber((ns.Api.Safe(t.NumLines, t))) or 0
  if n < 2 then return nil end
  local lines = {}
  for i = 1, n do
    local l, r = _G["MentorGearScanTextLeft" .. i], _G["MentorGearScanTextRight" .. i]
    local lt = l and l.GetText and ns.Api.Safe(l.GetText, l); local rt = r and r.GetText and ns.Api.Safe(r.GetText, r)
    local red = false
    if l and l.GetTextColor and lt and lt ~= "" then local a, b, c = ns.Api.Safe(l.GetTextColor, l); red = isRed(a, b, c) end
    if not red and r and r.GetTextColor and rt and rt ~= "" then local a, b, c = ns.Api.Safe(r.GetTextColor, r); red = isRed(a, b, c) end
    lines[#lines + 1] = { text = type(lt) == "string" and lt or "", rtext = type(rt) == "string" and rt or nil, red = red }
  end
  pcall(t.Hide, t)
  return lines
end
function G.ClearCache() cache = {}; G.dirty = true end

local function equipLocOf(link)
  local fn = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
  if not fn then return nil end
  local id, _, _, loc, _, classID, subID = ns.Api.Safe(fn, link)
  return loc, classID, subID, id
end

-- returns stats table, info table  (nil, "pending" while the game has not loaded the item yet)
function G.Read(link)
  local h = baseHyperlink(link); if not h then return nil, "nolink" end
  local c = cache[h]
  if c then return c.stats, c.info end
  local loc, classID = equipLocOf(h)
  local lines = readLines(h)
  if not lines then
    if C_Item and C_Item.RequestLoadItemDataByID then local id = tonumber(h:match("item:(%d+)")); if id then pcall(C_Item.RequestLoadItemDataByID, id) end end
    return nil, "pending"
  end
  local st, info = G.ParseLines(lines, loc)
  do      -- what no line gave: ask the item's own data
    local f = (_G.C_Item and _G.C_Item.GetItemStats) or _G.GetItemStats; local d = f and ns.Api.Safe(f, h)
    if type(d) == "table" then
      for k, e in pairs(MODKEY) do
        if st[k] == nil and not (k == "CRIT" and st.SCRIT) and not (k == "HIT" and st.SHIT) then local v = tonumber(d[e[1] .. "_SHORT"]) or tonumber(d[e[1]]); if v and v > 0 then st[k] = v / RATING[e[2]] end end
      end
    end
  end
  -- weapons: damage per second can also be missing for ranged/caster items; that is fine, it just scores 0
  cache[h] = { stats = st, info = info }
  return st, info
end

-- ---------- which stat values to use ----------
local function db()   -- saved per player: goal and stat-weight overrides (tables), next to the declared settings
  AzerothMentor5DB = AzerothMentor5DB or {}; AzerothMentor5DB.m = AzerothMentor5DB.m or {}
  local g = AzerothMentor5DB.m.gearData or {}; AzerothMentor5DB.m.gearData = g
  g.goal = g.goal or {}; g.w = g.w or {}
  return g
end
G.db = db
-- which job each talent tree does (Forever has three trees per class). Feral counts as damage; pick Tank by hand for a bear.
G.TREE_ROLE = {
  WARRIOR = { "DPS", "DPS", "TANK" }, PALADIN = { "HEAL", "TANK", "DPS" }, HUNTER = { "DPS", "DPS", "DPS" }, ROGUE = { "DPS", "DPS", "DPS" },
  PRIEST = { "HEAL", "HEAL", "DPS" }, SHAMAN = { "DPS", "DPS", "HEAL" }, MAGE = { "DPS", "DPS", "DPS" }, WARLOCK = { "DPS", "DPS", "DPS" }, DRUID = { "DPS", "DPS", "HEAL" },
}
-- points per tree of the character you are playing: { p1, p2, p3 }, top tree index (nil when nothing is spent or the game will not say)
function G.MyTrees()
  local n = tonumber((ns.Api.Safe(_G.GetNumTalentTabs))) or 0; if n < 1 or not _G.GetTalentTabInfo then return nil end
  local pts, best, bi, total = {}, 0, nil, 0
  for i = 1, math.min(n, 3) do
    local _, _, p = ns.Api.Safe(_G.GetTalentTabInfo, i)
    if type(p) ~= "number" then p = select(5, ns.Api.Safe(_G.GetTalentTabInfo, i)) end
    p = tonumber(p) or 0; pts[i] = p; total = total + p
    if p > best then best = p; bi = i end
  end
  if total < 1 then return nil end
  return pts, bi
end
-- 5.0.834: trees whose damage wants other stats than the class default. A Balance druid was given a cat's values, an Elemental shaman Enhancement's, a Fire or Arcane mage Frost's
local TREE_SET = { DRUID = { "DPS", "SOLO" }, SHAMAN = { "DPS", "SOLO" }, MAGE = { "ARCANE", "DPS", "SOLO" }, WARRIOR = { "SOLO", "DPS" }, WARLOCK = { "SOLO", "DPS", "DPS" }, PRIEST = { [3] = "DPS" } }
local FROM = { WARRIOR = 40, PRIEST = 50, WARLOCK = 40 }      -- and from which level it is worth the difference
function G.TalentGoal(class, bi, level)
  local t = G.TREE_ROLE[class or ""]; local r = t and bi and t[bi]
  local own = r == "DPS" and TREE_SET[class] and TREE_SET[class][bi]
  if own then return (tonumber(level) or tonumber(ns.State.Player().level) or 60) >= (FROM[class] or 10) and own or nil end
  if r == "DPS" then return nil end   -- damage trees keep the class default (Solo while levelling); only Tank and Heal trees change the job
  return r
end
local tgCache = { t = -99 }
local function myTalentGoal(class)
  local now = (_G.GetTime and _G.GetTime()) or 0
  if now - tgCache.t > 30 or tgCache.class ~= class then
    tgCache.t = now; tgCache.class = class
    local _, bi = G.MyTrees(); tgCache.goal = G.TalentGoal(class, bi)
  end
  return tgCache.goal
end
function G.Goal(class)
  local g = db()
  local def = D and rawget(D, "classes") and D.classes[class]
  local pick = ns.Settings.Get("gear", "goal")
  if pick == "DPS" and (class == "DRUID" or class == "SHAMAN") and ns.State.Player().classKey == class and myTalentGoal(class) == "SOLO" then return "SOLO" end      -- "Damage" for a cat or an Enhancement shaman: their own set, not the caster's
  if pick and pick ~= "auto" then return pick end
  if g and g.goal[class] then return g.goal[class] end
  if ns.State.Player().classKey == class then local t = myTalentGoal(class); if t then return t end end   -- your own talents pick your job
  return (def and def.defaultGoal) or "SOLO"
end
-- play styles: multipliers on the stat values. Balanced changes nothing.
G.STYLES = {
  safe = { STA = 1.6, ARMOR = 1.6, DEF = 1.4, DODGE = 1.3, PARRY = 1.3, BLOCK = 1.3, HP = 1.6 },
  burst = { CRIT = 1.4, SCRIT = 1.4, HASTE = 1.2, HIT = 1.1, SHIT = 1.1, AP = 1.15, RAP = 1.15, FAP = 1.15, SP = 1.15, SPF = 1.15, SPFR = 1.15, SPS = 1.15, SPA = 1.15, SPN = 1.15, SPH = 1.15, DPS = 1.15, RDPS = 1.15, STA = .7, ARMOR = .7 },
  endure = { MP5 = 2.0, SPI = 1.6, INT = 1.2, MANA = 1.5, STA = 1.1 },
}
-- the active weights: { stat = value }, plus the class and goal they belong to
function G.Weights(class, goalArg, level)      -- level: whose gear it is (yours when left out)
  local P = ns.State.Player()
  class = class or P.classKey
  local goal = goalArg or G.Goal(class)
  local base = D and D.WeightsFor and D.WeightsFor(class, goal, level or P.level)
  if type(base) ~= "table" then return nil, class, goal end
  local w = {}; for k, v in pairs(base) do w[k] = v end
  -- Armor is a real (small) gain for every class. Without this a cloak with only armor scored 0 for casters and was never an upgrade,
  -- while Pawn rightly counted 9 armor over 5. It is tiny, so any real stat still wins.
  if w.ARMOR == nil then w.ARMOR = .015 end
  -- play style: one setting that leans every class's stat values (the same multipliers for all classes)
  local mul = G.STYLES[ns.Settings.Get("gear", "style") or "balanced"]
  if mul then for k, f in pairs(mul) do if w[k] then w[k] = w[k] * f end end end
  local g = db(); local ov = g and g.w[class .. ":" .. goal]
  if ov then for k, v in pairs(ov) do w[k] = v end end
  return w, class, goal
end
function G.Score(stats, w)
  if not stats or not w then return 0 end
  local s = 0
  for k, v in pairs(stats) do local x = w[k]; if x then s = s + v * x end end
  return s
end

-- 5.0.829 is this item made for this class at all? Every class gives armor a tiny value, so a cloth belt with only spell power and intellect "beat" a Rogue's belt by its armor ("+26% better stats").
-- REF: what a point of a stat is worth to the class it is made for. An item fits when this class gets at least a fifth of that out of it. Stamina, armor, weapon damage and (5.0.834) Crit, Hit and Haste, which serve weapons and spells alike, fit everybody and do not count either way.
local REF = { STR = 1, AGI = 1, AP = .5, RAP = .5, FAP = .5, EXP = 2, INT = .5, SPI = .4, SP = 1, SPF = 1, SPFR = 1, SPS = 1, SPA = 1, SPN = 1, SPH = 1, HEAL = .6, MP5 = 1, SCRIT = 1.2, SHIT = 2.2, MANA = .02,
  DEF = 1.5, DODGE = 2, PARRY = 2, BLOCK = 1.5, BLOCKVAL = .25 }
function G.Fits(stats, w)
  if not stats or not w then return true end
  if (stats.DPS and (w.DPS or 0) >= 1.5) or (stats.RDPS and (w.RDPS or 0) >= 1.5) then return true end      -- 5.0.834: a weapon is for whoever hits with it, whatever else is on it
  local all, mine = 0, 0
  for k, v in pairs(stats) do local r = REF[k]; if r and type(v) == "number" and v > 0 then all = all + v * r; mine = mine + v * math.min(w[k] or 0, r * 2) end end
  return all <= 0 or mine >= all * .2
end
local function noArmor(st, w) local s = 0; for k, v in pairs(st or {}) do if k ~= "ARMOR" and w[k] then s = s + v * w[k] end end return s end

-- ---------- what goes where ----------
local SLOTS = {
  INVTYPE_HEAD = { 1 }, INVTYPE_NECK = { 2 }, INVTYPE_SHOULDER = { 3 }, INVTYPE_CHEST = { 5 }, INVTYPE_ROBE = { 5 }, INVTYPE_WAIST = { 6 }, INVTYPE_LEGS = { 7 },
  INVTYPE_FEET = { 8 }, INVTYPE_WRIST = { 9 }, INVTYPE_HAND = { 10 }, INVTYPE_FINGER = { 11, 12 }, INVTYPE_CLOAK = { 15 },
  INVTYPE_WEAPON = { 16, 17 }, INVTYPE_2HWEAPON = { 16 }, INVTYPE_WEAPONMAINHAND = { 16 }, INVTYPE_WEAPONOFFHAND = { 17 }, INVTYPE_SHIELD = { 17 }, INVTYPE_HOLDABLE = { 17 },
  INVTYPE_RANGED = { 18 }, INVTYPE_RANGEDRIGHT = { 18 }, INVTYPE_THROWN = { 18 },
}
local SKIP = { INVTYPE_TRINKET = "Trinkets work by their special effects, which a stat score can't judge. Compare them yourself.", INVTYPE_RELIC = "Relics work by their special effect. Compare them yourself." }
local DUALWIELD = { WARRIOR = true, ROGUE = true, HUNTER = true }   -- shamans cannot dual-wield on Forever (ForeverDB)
-- true / false / nil (nil = the game would not say). Only the real Dual Wield spell counts: no goal, level table or class guess grants it.
local function canDualWield(class)
  if DUALWIELD[class] ~= true then return false end
  local known
  if _G.IsPlayerSpell then known = ns.Api.Safe(_G.IsPlayerSpell, 674) end
  if known == nil and _G.IsSpellKnown then known = ns.Api.Safe(_G.IsSpellKnown, 674) end
  if known == true or known == false then return known end
  return nil
end

-- weapon and armor skills each class can learn (classic rules), with the spell that marks "you have it"
G.SKILLS = {
  { "1H Axes", 196, "WARRIOR PALADIN HUNTER ROGUE SHAMAN" }, { "2H Axes", 197, "WARRIOR PALADIN HUNTER" },
  { "1H Maces", 198, "WARRIOR PALADIN ROGUE PRIEST SHAMAN DRUID" }, { "2H Maces", 199, "WARRIOR PALADIN DRUID" },
  { "1H Swords", 201, "WARRIOR PALADIN HUNTER ROGUE MAGE WARLOCK" }, { "2H Swords", 202, "WARRIOR PALADIN HUNTER" },
  { "Daggers", 1180, "WARRIOR HUNTER ROGUE PRIEST MAGE WARLOCK SHAMAN DRUID" }, { "Fist Weapons", 15590, "WARRIOR HUNTER ROGUE SHAMAN DRUID" },
  { "Polearms", 200, "WARRIOR PALADIN HUNTER DRUID" }, { "Staves", 227, "WARRIOR HUNTER PRIEST MAGE WARLOCK SHAMAN DRUID" },
  { "Bows", 264, "WARRIOR HUNTER ROGUE" }, { "Crossbows", 5011, "WARRIOR HUNTER ROGUE" }, { "Guns", 266, "WARRIOR HUNTER ROGUE" },
  { "Thrown", 2567, "WARRIOR HUNTER ROGUE" }, { "Wands", 5009, "PRIEST MAGE WARLOCK" },
  { "Shield", 9116, "WARRIOR PALADIN SHAMAN" }, { "Dual Wield", 674, "WARRIOR HUNTER ROGUE" },
}
local function groupOf(loc)
  if loc == "INVTYPE_WEAPON" or loc == "INVTYPE_WEAPONMAINHAND" then return "W1H" end
  if loc == "INVTYPE_SHIELD" or loc == "INVTYPE_HOLDABLE" or loc == "INVTYPE_WEAPONOFFHAND" then return "OH" end
  if loc == "INVTYPE_2HWEAPON" then return "W2H" end
  if loc == "INVTYPE_ROBE" then return "INVTYPE_CHEST" end
  if loc == "INVTYPE_RANGEDRIGHT" or loc == "INVTYPE_THROWN" then return "INVTYPE_RANGED" end
  return loc
end

local function sc(x) x = x or 0; if math.abs(x) < 10 then return ("%.1f"):format(x) end return tostring(math.floor(x + .5)) end
local function nameOf(link)
  local fn = (C_Item and C_Item.GetItemInfo) or GetItemInfo
  local n = fn and ns.Api.Safe(fn, link)
  return type(n) == "string" and n or "your item"
end
local function isTwoHand(link) local loc = equipLocOf(link); return loc == "INVTYPE_2HWEAPON" end

-- score of what is worn in a slot: returns score, link  |  nil = empty  |  false = not loaded yet
local function worn(slot, w)
  local link = _G.GetInventoryItemLink and ns.Api.Safe(_G.GetInventoryItemLink, "player", slot)
  if not link then return nil end
  local st = G.Read(link)
  if not st then return false end
  return G.Score(st, w), link
end

-- Compare one item with what you wear. Returns a table:
--   kind: upgrade | empty | equal | downgrade | later | cant | skip | pending | none
--   pct, score, vs (worn score), vsLink, slot, text
local function vsName(c) return nameOf(c.vsLink or "") .. (c.vsLink2 and (" + " .. nameOf(c.vsLink2)) or "") end
function G.Compare(link, opts)
  opts = opts or {}
  local P = ns.State.Player()
  local loc, classID = equipLocOf(link)
  if not loc or loc == "" or (classID ~= 2 and classID ~= 4) then return { kind = "none" } end
  if SKIP[loc] then return { kind = "skip", text = SKIP[loc] } end
  local slots = SLOTS[loc]; if not slots then return { kind = "none" } end
  local w, class = G.Weights(P.classKey)
  if not w then return { kind = "none" } end
  local st, info = G.Read(link)
  if not st then return { kind = "pending" } end
  if type(info) ~= "table" then return { kind = "pending" } end
  -- can you use it?
  local level = tonumber(P.level) or 1
  if info.red and info.red[1] then
    local why = info.red[1]
    local lw = why:lower()
    if (lw:find("plate", 1, true) or lw:find("mail", 1, true)) and level < 40 and (class == "WARRIOR" or class == "PALADIN" or class == "HUNTER" or class == "SHAMAN") then
      return { kind = "later", text = ("%s needs a skill your trainer teaches at level 40. Keep it for then."):format(why), score = G.Score(st, w) }
    end
    -- a weapon type your class CAN learn but you haven't yet: say so (a weapon trainer teaches it) instead of "can't use"
    local WK = { staff = "Staves", ["staves"] = "Staves", sword = nil, polearm = "Polearms", dagger = "Daggers", fist = "Fist Weapons", axe = nil, mace = nil, bow = "Bows", crossbow = "Crossbows", gun = "Guns", thrown = "Thrown", wand = "Wands" }
    local want
    for k, v in pairs(WK) do if v and lw:find(k, 1, true) then want = v; break end end
    if not want then
      local two = lw:find("two-hand", 1, true) ~= nil
      local n = (lw:find("axe", 1, true) and "Axes") or (lw:find("mace", 1, true) and "Maces") or (lw:find("sword", 1, true) and "Swords")
      if n then want = (two and "2H " or "1H ") .. n end
    end
    if want and class then
      for _, e in ipairs(G.SKILLS) do
        if e[1] == want and (" " .. e[3] .. " "):find(" " .. class .. " ", 1, true) then
          return { kind = "later", text = ("You haven't learned %s yet. Your class can: a weapon trainer teaches it. Keep it for then."):format(want), score = G.Score(st, w) }
        end
      end
    end
    return { kind = "cant", text = ("You can't use this (%s)."):format(why) }
  end
  if info.reqLevel and info.reqLevel > level then
    return { kind = "later", text = ("Needs level %d. Keep it if it will be good for you then."):format(info.reqLevel), req = info.reqLevel, score = G.Score(st, w) }
  end
  local score = G.Score(st, w)
  if score <= 0 then return { kind = "downgrade", score = score, pct = -100, text = "It is not an upgrade for your class." } end
  -- the slots it can fill and what is there now
  local mh, oh = 16, 17
  local mhLink = _G.GetInventoryItemLink and ns.Api.Safe(_G.GetInventoryItemLink, "player", mh)
  local mhTwo = mhLink and isTwoHand(mhLink)
  local old, oldLink, slotUsed, oldLink2
  if loc == "INVTYPE_2HWEAPON" then
    local a, al = worn(mh, w); local b, bl = worn(oh, w)
    if a == false or b == false then return { kind = "pending" } end
    if a == nil and b == nil then return { kind = "empty", score = score, slot = mh, text = "Empty slot." } end
    old = (a or 0) + (b or 0); oldLink = al or bl; slotUsed = mh
    if b then oldLink = al end
    if a and b then oldLink2 = bl end   -- a two-hander replaces BOTH hands: say so
  elseif loc == "INVTYPE_SHIELD" or loc == "INVTYPE_HOLDABLE" or loc == "INVTYPE_WEAPONOFFHAND" then
    if mhTwo then return { kind = "skip", text = "You wield a two-handed weapon, so there is no off-hand to compare." } end
    if loc == "INVTYPE_WEAPONOFFHAND" then
      local cdw = canDualWield(class)
      if cdw == false then return { kind = "cant", text = "You have not learned Dual Wield, so a second weapon can't go in the off-hand." } end
      if cdw == nil then return { kind = "skip", text = "The game would not say whether you know Dual Wield, so Mentor is not comparing off-hand weapons." } end
    end
    local a, al = worn(oh, w); if a == false then return { kind = "pending" } end
    if a == nil then return { kind = "empty", score = score, slot = oh, text = "Empty slot." } end
    old, oldLink, slotUsed = a, al, oh
  elseif loc == "INVTYPE_WEAPON" or loc == "INVTYPE_WEAPONMAINHAND" then
    if mhTwo then return { kind = "skip", text = "You wield a two-handed weapon. A one-hander is a different style, so Mentor doesn't compare them." } end
    local a, al = worn(mh, w); if a == false then return { kind = "pending" } end
    local dw = loc == "INVTYPE_WEAPON" and canDualWield(class) == true
    local b, bl
    if dw then b, bl = worn(oh, w); if b == false then return { kind = "pending" } end
      -- a shield or held item in the off-hand is not a second weapon: then only the main hand is compared
      local ohLoc = _G.GetInventoryItemLink and select(1, equipLocOf(ns.Api.Safe(_G.GetInventoryItemLink, "player", oh) or 0))
      if ohLoc == "INVTYPE_SHIELD" or ohLoc == "INVTYPE_HOLDABLE" then dw = false; b, bl = nil, nil end
    end
    if a == nil then return { kind = "empty", score = score, slot = mh, text = "Empty slot." } end
    if dw then
      if b == nil then return { kind = "empty", score = score, slot = oh, text = "Empty off-hand: you can dual wield this." } end
      if b < a then old, oldLink, slotUsed = b, bl, oh else old, oldLink, slotUsed = a, al, mh end
    else old, oldLink, slotUsed = a, al, mh end
  elseif loc == "INVTYPE_FINGER" then
    local a, al = worn(11, w); local b, bl = worn(12, w)
    if a == false or b == false then return { kind = "pending" } end
    if a == nil or b == nil then return { kind = "empty", score = score, slot = a == nil and 11 or 12, text = "Empty ring slot." } end
    if b < a then old, oldLink, slotUsed = b, bl, 12 else old, oldLink, slotUsed = a, al, 11 end
  else
    local s = slots[1]
    local a, al = worn(s, w); if a == false then return { kind = "pending" } end
    if a == nil then return { kind = "empty", score = score, slot = s, text = "Empty slot." } end
    old, oldLink, slotUsed = a, al, s
  end
  local pct
  if old <= 0 then pct = 100 else pct = (score - old) / old * 100 end
  local kind = pct >= 1 and "upgrade" or (pct > -1 and "equal" or "downgrade")
  -- 5.0.829: made for another class, and only its armor is better: not an upgrade
  if kind == "upgrade" and oldLink and not oldLink2 and not G.Fits(st, w) then
    local okO, os = pcall(G.Read, oldLink)
    if okO and type(os) == "table" and noArmor(st, w) <= noArmor(os, w) + 1e-6 then return { kind = "downgrade", score = score, pct = -100, slot = slotUsed, link = link, text = "Only its armor is better: its stats are for another class." } end
  end
  local res = { kind = kind, pct = pct, score = score, vs = old, vsLink = oldLink, vsLink2 = oldLink2, slot = slotUsed, link = link }
  -- 4.6.28: a small gain that also gives something up is a close call, not a clear upgrade
  if kind == "upgrade" and pct < (tonumber(ns.Settings.Get("gear", "close")) or G.CLOSE) and oldLink and not oldLink2 then
    local okR, oldSt = pcall(G.Read, oldLink)
    if okR and type(oldSt) == "table" then
      local nSt = G.Read(link)
      if type(nSt) == "table" then
        for k, wt in pairs(w) do
          if wt > 0 and (oldSt[k] or 0) - (nSt[k] or 0) > 1e-6 then res.close = true; break end
        end
      end
    end
  end
  return res
end
G.CLOSE = 15   -- the "close" setting overrides this   -- under this many percent better, and it costs a stat you value: call it a close call

-- ---------- your bags, ranked against each other ----------
-- G.bagRes["bag:slot"] = compare result; among bag items that compete for the same slot only the best one stays an upgrade.
G.bagRes = {}
function G.Rebuild()
  local res, groups = {}, {}
  local P = ns.State.Player()
  local w, class = G.Weights(P.classKey)
  if not w then G.bagRes = res; return end
  for _, rec in ipairs(ns.State.Items()) do
    if rec.link and rec.bag and rec.slot then
      local c = G.Compare(rec.link)
      c.link = rec.link; c.bag, c.slot = rec.bag, rec.slot      -- 5.0.592: where it sits, so the Equip card can put it on
      res[rec.bag .. ":" .. rec.slot] = c
      if c.kind == "upgrade" or c.kind == "empty" then
        local loc = equipLocOf(rec.link)
        local g = groupOf(loc)
        groups[g] = groups[g] or {}
        table.insert(groups[g], c)
      end
    end
  end
  -- the best candidate takes the slot; with two slots (rings, dual wield) the second best may take the second slot
  for g, list in pairs(groups) do
    table.sort(list, function(a, b) return (a.score or 0) > (b.score or 0) end)
    local nslots = (g == "INVTYPE_FINGER") and 2 or (g == "W1H" and canDualWield(class) == true) and 2 or 1
    -- worn scores of the competing slots, weakest first (empty counts as the weakest)
    local slotList = (g == "INVTYPE_FINGER") and { 11, 12 } or (g == "W1H" and nslots == 2) and { 16, 17 } or nil
    local floor = {}
    if slotList then for _, s in ipairs(slotList) do local a = worn(s, w); floor[#floor + 1] = a == nil and -1e9 or (a or 0) end; table.sort(floor) end
    for i, c in ipairs(list) do
      if slotList then
        local f = floor[i]
        if i > nslots then
          c.kind = "beaten"; c.beatenBy = list[1].link; c.text = "Better than what you wear, but other items in your bags are better still."
        elseif f and f > -1e9 and (c.score or 0) < f * 1.01 then
          c.kind = "equal"; c.text = "Not better than what you wear in your second slot."
        end
      elseif i > 1 then
        c.kind = "beaten"; c.beatenBy = list[1].link
        c.text = ("Better than what you wear, but %s in your bags is better still."):format(nameOf(list[1].link))
      end
    end
  end
  G.bagRes = res
  G.dirty = false
end
function G.Result(link, bag, slot)
  if bag and slot then local r = G.bagRes[bag .. ":" .. slot]; if r then return r end end
  return G.Compare(link)
end
-- list of bag upgrades, best percentage first
function G.Upgrades()
  local out = {}
  for key, c in pairs(G.bagRes) do if c.kind == "upgrade" or c.kind == "empty" then out[#out + 1] = c end end
  table.sort(out, function(a, b) local pa, pb = a.kind == "empty" and 1e9 or (a.pct or 0), b.kind == "empty" and 1e9 or (b.pct or 0); return pa > pb end)
  return out
end

-- the sentence for an item
function G.Text(c)
  if not c then return nil end
  if c.kind == "upgrade" and c.close then local tt = G.TradeText and G.TradeText(c); if tt then return tt end; c.close = nil end
  if c.kind == "upgrade" then return ("Upgrade: +%d%% over %s (score %s vs %s)."):format(math.floor(c.pct + .5), vsName(c), sc(c.score), sc(c.vs)) end
  if c.kind == "empty" then return "Fills an empty slot. Wear it." end
  if c.kind == "downgrade" then return c.vs and ("%d%% worse than %s (score %s vs %s)."):format(math.floor(-c.pct + .5), vsName(c), sc(c.score), sc(c.vs)) or c.text end
  if c.kind == "equal" then return c.vs and ("About the same as %s (score %s vs %s)."):format(vsName(c), sc(c.score), sc(c.vs)) end
  return c.text
end



-- ---------- 5.0 additions: reason line, colour, tooltip provider, the upgrades window ----------
local STATNAMES = { STR = "Strength", AGI = "Agility", STA = "Stamina", INT = "Intellect", SPI = "Spirit", ARMOR = "armor", AP = "attack power", RAP = "ranged attack power", SP = "spell power", HEAL = "healing",
  CRIT = "crit", HIT = "hit", SCRIT = "spell crit", SHIT = "spell hit", HASTE = "haste", EXP = "expertise", FAP = "feral attack power", MP5 = "mana per 5", DEF = "defense", DODGE = "dodge", PARRY = "parry", BLOCK = "block", DPS = "weapon damage", RDPS = "ranged damage", HP = "health" }
-- what each stat is worth to you right now, for the Stats page: { name, value, per } biggest first. Ratings are shown for the points that make 1 percent.
function G.Worth()
  local w, class, goal = G.Weights(); if not w then return nil end
  local RP = { CRIT = "crit", HIT = "hit", HASTE = "haste", EXP = "exp", DODGE = "dodge", PARRY = "parry" }
  local out = {}
  for _, k in ipairs({ "STR", "AGI", "INT", "SPI", "STA", "AP", "RAP", "SP", "HEAL", "MP5", "CRIT", "HIT", "HASTE", "EXP", "DEF", "DODGE", "PARRY", "DPS", "RDPS" }) do
    local v = tonumber(w[k]) or 0
    if RP[k] then v = v / RATING[RP[k]] * 10 elseif k == "DPS" or k == "RDPS" then v = v else v = v * 10 end      -- ten points of everything, one of weapon damage
    if v >= .6 and not (k == "AP" and class == "HUNTER") then out[#out + 1] = { STATNAMES[k]:gsub("^%l", string.upper), v, (k == "DPS" or k == "RDPS") and 1 or 10 } end
  end
  table.sort(out, function(a, b) return a[2] > b[2] end)
  return out, class, goal
end
-- the three stats that moved the score most, as text: "+6 Agility, +2 crit, -4 Stamina"
function G.Why(link, c)
  local st = G.Read(link); local w = G.Weights(); if type(st) ~= "table" or not w then return nil end
  local old = c and c.vsLink and G.Read(c.vsLink); if type(old) ~= "table" then old = {} end
  local d = {}
  for k, wt in pairs(w) do local diff = (st[k] or 0) - (old[k] or 0); if diff ~= 0 and wt > 0 then d[#d + 1] = { k = k, diff = diff, val = math.abs(diff * wt) } end end
  table.sort(d, function(a, b) return a.val > b.val end)
  local out = {}
  for i = 1, math.min(3, #d) do local x = d[i]; out[#out + 1] = ("%s%s %s"):format(x.diff > 0 and "+" or "", sc(x.diff), STATNAMES[x.k] or x.k:lower()) end
  if #out == 0 then return nil end
  return table.concat(out, ", ")
end
function G.UpgradeRGB()
  local m = ns.Settings.Get("gear", "color")
  if m == "class" then local c = _G.RAID_CLASS_COLORS and _G.RAID_CLASS_COLORS[ns.State.Player().classKey]; if c then return c.r, c.g, c.b end end
  if m == "gold" then return 1, .82, 0 end
  return .3, 1, .4
end
local function colourFor(c)
  if c.kind == "upgrade" and c.close then return 1, .7, .35 end
  if c.kind == "upgrade" or c.kind == "empty" then return G.UpgradeRGB() end
  if c.kind == "cant" then return 1, .3, .3 end      -- 5.0.722: "You can't use this" in red, like the game's own line
  return .7, .7, .7   -- not an upgrade, can't use, later: dim detail under the verdict line (the verdict line carries the colour)
end
-- one answer for a link: the ranked bag answer if it is in your bags, else a fresh compare
function G.Line(link)
  if type(link) ~= "string" or not link:find("item:", 1, true) then return nil end
  if ns.Api.Old.IsEquippedItem and ns.Api.Safe(ns.Api.Old.IsEquippedItem, link) == true then return nil end
  if G.dirty then G.Rebuild() end
  local c; for _, r in pairs(G.bagRes) do if r.link == link then c = r; break end end
  c = c or G.Compare(link)
  if not c or c.kind == "none" or c.kind == "pending" then return nil end
  local text = G.Text(c); if not text then return nil end
  if c.kind == "equal" and c.vs then text = ("NOT an upgrade: same as your %s (score %s vs %s)."):format(vsName(c), sc(c.score), sc(c.vs))
  elseif c.kind == "downgrade" and c.vs then text = ("NOT an upgrade: %d%% worse than your %s (score %s vs %s)."):format(math.floor(-c.pct + .5), vsName(c), sc(c.score), sc(c.vs)) end
  return c, text
end
-- ---------- set bonuses and the second slot (5.0.729) ----------
-- What a swap does to a set: the piece you take off may switch a bonus off, the new one may switch one on. Read from the game's own set lines. A bonus that is on no longer says how many pieces
-- it needs, so that number is remembered from the times it was seen off ("(3) Set: ..."); not known = "may lose".
local function setId(link) local fn = (_G.C_Item and _G.C_Item.GetItemInfo) or ns.Api.Old.GetItemInfo; if not (fn and link) then return nil end local v = select(16, ns.Api.Safe(fn, link)); return type(v) == "number" and v > 0 and v or nil end
local function setPat(g, d) local s = type(g) == "string" and g or d; s = s:gsub("%%%d?%$?s", "\1"):gsub("%%%d?%$?d", "\2"):gsub("([%^%$%(%)%%%.%[%]%*%+%-%?])", "%%%1"):gsub("\1", "(.+)"):gsub("\2", "(%%d+)"); return "^%s*" .. s .. "%s*$" end
local ON, OFF, HEAD
function G.SetOf(link)      -- { id, name, have, total, on = { text, ... }, off = { { n, text }, ... } } or nil
  local id = setId(link); if not id then return nil end
  local h = baseHyperlink(link); local lines = h and readLines(h); if type(lines) ~= "table" then return nil end
  if not ON then ON, OFF, HEAD = setPat(_G.ITEM_SET_BONUS, "Set: %s"), setPat(_G.ITEM_SET_BONUS_GRAY, "(%d) Set: %s"), setPat(_G.ITEM_SET_NAME, "%s (%d/%d)") end
  local o = { id = id, on = {}, off = {} }
  local d = db(); d.sets = d.sets or {}
  for _, l in ipairs(lines) do
    local t = type(l) == "table" and (l.text or l[1]) or l
    if type(t) == "string" and not ns.Api.IsSecret(t) then
      t = t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
      local n, txt = t:match(OFF)
      if n then n = tonumber(n); o.off[#o.off + 1] = { n, txt }; d.sets[id] = d.sets[id] or {}; d.sets[id][txt] = n
      else
        txt = t:match(ON); if txt then o.on[#o.on + 1] = txt end
        local nm, a, b = t:match(HEAD); if nm and not o.name then o.name, o.have, o.total = nm, tonumber(a), tonumber(b) end
      end
    end
  end
  return o.name and o or nil
end
function G.SetLines(link, c)      -- { { text, r, g, b }, ... }
  local out, mine = {}, G.SetOf(link)
  local gone = {}
  for _, old in ipairs({ c.vsLink or false, c.vsLink2 or false }) do
    local s = old and G.SetOf(old)
    if s and s.id ~= (mine and mine.id) and not gone[s.id] and #s.on > 0 then
      gone[s.id] = true
      local known, lost, unk = db().sets[s.id] or {}, {}, false
      local left = s.have - ((c.vsLink2 and setId(c.vsLink2) == setId(c.vsLink)) and 2 or 1)
      for _, t in ipairs(s.on) do if known[t] then if known[t] > left then lost[#lost + 1] = t end else unk = true end end
      if #lost > 0 then out[#out + 1] = { ("Breaks %s (%d to %d worn). You lose: %s"):format(s.name, s.have, left, table.concat(lost, "; ")), 1, .55, .3 }
      elseif unk then out[#out + 1] = { ("%s: %d to %d worn. You may lose: %s"):format(s.name, s.have, left, table.concat(s.on, "; ")), 1, .7, .35 } end
    end
  end
  if mine and mine.have then
    local swap = (c.vsLink and setId(c.vsLink) == mine.id and 1 or 0) + (c.vsLink2 and setId(c.vsLink2) == mine.id and 1 or 0)
    local now = mine.have + 1 - swap
    if now > mine.have then for _, b in ipairs(mine.off) do if b[1] == now then out[#out + 1] = { ("Completes %s (%d): %s"):format(mine.name, now, b[2]), .4, 1, .5 } end end end
  end
  return out
end
-- rings and one-handers go in either of two slots: the gain against each of them ("over Ring A +12%, over Ring B -3%")
function G.BothText(link, c)
  if not (c and c.score and c.vsLink) or c.vsLink2 then return nil end
  local loc = equipLocOf(link); local a, b
  if loc == "INVTYPE_FINGER" then a, b = 11, 12 elseif loc == "INVTYPE_WEAPON" and canDualWield(ns.State.Player().classKey) == true then a, b = 16, 17 else return nil end
  local w = G.Weights(ns.State.Player().classKey); if not w then return nil end
  local t = {}
  for _, s in ipairs({ a, b }) do
    local v, l = worn(s, w); if not (v and l) then return nil end
    if s == 17 then local ol = equipLocOf(l); if ol == "INVTYPE_SHIELD" or ol == "INVTYPE_HOLDABLE" then return nil end end
    t[#t + 1] = ("%s %+d%%"):format(nameOf(l), v > 0 and math.floor((c.score - v) / v * 100 + .5) or 100)
  end
  return "Over " .. table.concat(t, ", over ")
end
G.runs = 0
ns.Tips.Add("item", "gear", function(tt, data, out)
  G.runs = G.runs + 1
  local link = data and data.link; G.lastLink = link
  if not ns.Modules.IsOn("gear") then G.last = "Arrows is not on: " .. ns.Modules.StatusText("gear"); return end
  if not ns.Settings.Get("gear", "tip") then G.last = "the setting Upgrade line in item tooltips is off"; return end
  local c, text = G.Line(link)
  if not c then
    if type(link) ~= "string" then G.last = "the tooltip gave no item link (" .. tostring(link) .. ")"
    elseif ns.Api.Old.IsEquippedItem and ns.Api.Safe(ns.Api.Old.IsEquippedItem, link) == true then G.last = "this item is one you are wearing, so there is nothing to compare it with"
    else local cc = G.Compare(link); G.last = "no line: Compare says " .. tostring(cc and cc.kind) .. ((cc and cc.text) and (" - " .. cc.text) or "") end
    return
  end
  if tt and ns.Tips.Shows("upgrade", tt) then G.last = "another addon's tooltip line already says 'upgrade', so Mentor stays quiet"; return end        -- another addon already says it
  local r, g, b = colourFor(c)
  ns.Tips.Line(out, ((c.kind == "upgrade" or c.kind == "empty") and "Mentor: " or "") .. text, nil, r, g, b)
  G.last = "shown: " .. text
  if ns.Settings.Get("gear", "both") ~= false then local okb, bt = pcall(G.BothText, link, c); if okb and bt then ns.Tips.Line(out, bt, nil, .75, .77, .85) end end
  if ns.Settings.Get("gear", "sets") ~= false then local oks, sl = pcall(G.SetLines, link, c); if oks then for _, l in ipairs(sl) do ns.Tips.Line(out, l[1], nil, l[2], l[3], l[4]) end end end
  if ns.Settings.Get("gear", "why") then
    local why = G.Why(link, c)
    if why then
      if _G.IsShiftKeyDown and _G.IsShiftKeyDown() then ns.Tips.Line(out, "Why: " .. why, nil, .75, .75, .75) else ns.Tips.Small(out, "Hold Shift for the reason", .5, .5, .55) end
    end
  end
end, 20)
-- Gear check: why an item has (or has no) upgrade line. Hover the item first, then run it (Dev tools > Debug tools > Gear check): it reads the last item the tooltip saw.
function G.PartyLine() return ns.PartyGear and ns.PartyGear.Status() or "Party gear: not loaded" end
function G.Check()
  local P = ns.State.Player()
  local L = { "Gear check  " .. tostring(ns.version) }
  L[#L + 1] = "Arrows: " .. ns.Modules.StatusText("gear")
  L[#L + 1] = ("Pawn loaded: %s   Detect Pawn: %s   handled by another addon: %s"):format(tostring(ns.Api.AddonLoaded("Pawn")), tostring(ns.Modules.DetectOn("gear")), tostring(ns.Modules.Other("gear") or "no"))
  L[#L + 1] = ("Upgrade line setting: %s   Why line: %s   item tooltip hook installed: %s   times the gear line was worked out: %d"):format(tostring(ns.Settings.Get("gear", "tip")), tostring(ns.Settings.Get("gear", "why")), tostring(ns.Tips.Hooked("item")), G.runs)
  L[#L + 1] = G.PartyLine()
  local w, class, goal = G.Weights(P.classKey)
  local n = 0; if w then for _ in pairs(w) do n = n + 1 end end
  L[#L + 1] = ("Class %s, goal %s, play style %s, stat values: %s"):format(tostring(class), tostring(goal), tostring(ns.Settings.Get("gear", "style")), w and (n .. " stats") or "NONE (no weights for this class and goal, so nothing can be scored)")
  local errs = {}; for _, e in ipairs(ns.errors or {}) do local x = tostring(e):lower(); if x:find("gear", 1, true) or x:find("tooltip item", 1, true) then errs[#errs + 1] = tostring(e) end end
  L[#L + 1] = "Errors about gear or item tooltips: " .. (#errs == 0 and "none" or (#errs .. ", newest: " .. errs[#errs]:sub(1, 300)))
  L[#L + 1] = ""
  local link = G.lastLink
  L[#L + 1] = "Last item the tooltip saw: " .. tostring(link)
  L[#L + 1] = "What happened: " .. tostring(G.last or "(the gear line has not run since login: hover an item first)")
  if type(link) == "string" then
    local loc, classID = equipLocOf(link)
    L[#L + 1] = ("Slot type: %s   item class: %s"):format(tostring(loc), tostring(classID))
    local st, info = G.Read(link)
    if type(st) == "table" then
      local t = {}; for k, v in pairs(st) do t[#t + 1] = k .. "=" .. sc(v) end; table.sort(t)
      L[#L + 1] = "Stats read: " .. (#t > 0 and table.concat(t, " ") or "(none)")
      if type(info) == "table" then
        L[#L + 1] = ("Needs level: %s   red lines (cannot use): %s   unparsed lines: %s"):format(tostring(info.reqLevel), info.red and #info.red > 0 and table.concat(info.red, "; ") or "none", tostring(info.unparsed))
        if info.unp then L[#L + 1] = "Unparsed: " .. table.concat(info.unp, " | ") end
      end
    else L[#L + 1] = "Stats read: NOTHING (" .. tostring(info) .. "): the game has not given the item's tooltip text to the scan" end
    local okc, c = pcall(G.Compare, link)
    if not okc then L[#L + 1] = "Compare ERROR: " .. tostring(c)
    else
      L[#L + 1] = ("Compare: %s   %s"):format(tostring(c and c.kind), tostring(c and (c.text or (c.pct and ("%+.0f%% over " .. vsName(c))) or "")))
      local okl, lc, lt = pcall(G.Line, link)
      L[#L + 1] = okl and ("Line it would show: " .. tostring(lt or "(none)")) or ("Line ERROR: " .. tostring(lc))
    end
  end
  return table.concat(L, "\n")
end
ns.State.OnChange("bags", "gear", function() G.dirty = true end)
ns.Ev.On("PLAYER_EQUIPMENT_CHANGED", "gear", function() G.dirty = true end)      -- 5.0.738: the list was only made again when a bag changed, and could be read in the moment before the new piece counted as worn
ns.State.OnChange("player", "gear", function() G.ClearCache() end)
ns.State.OnChange("spells", "gear", function() G.dirty = true end)

-- one upgrade as text: the link, the gain, what it replaces and why (the lines you switched off in the window options stay off)
function G.RowText(c)
  local why = ns.Window.LineOn("upgrades", "why") and G.Why(c.link, c)
  local vs = ns.Window.LineOn("upgrades", "vs") and c.vsLink and ("  vs " .. nameOf(c.vsLink))
  return (c.link or "?") .. "  " .. (c.kind == "empty" and "|cff80e680empty slot|r" or ("|cff80e680+" .. math.floor((c.pct or 0) + .5) .. "%|r")) .. (vs or "") .. (why and ("\n|cff9a9a9a" .. why .. "|r") or "")
end
-- the same list as one block of text for the feature page (so the page shows the upgrades when it opens)
function G.PageText()
  G.Rebuild()
  local list = G.Upgrades()
  if #list == 0 then return "No upgrades in your bags right now." end
  local t = {}
  for i = 1, math.min(#list, 6) do t[#t + 1] = G.RowText(list[i]) end
  if #list > 6 then t[#t + 1] = ("|cff9a9a9a+ %d more (Upgrades in bags)|r"):format(#list - 6) end
  return table.concat(t, "\n")
end
-- the window: every upgrade in your bags, best first
function G.ShowUpgrades()
  local f = G.win
  if not f then
    f = ns.Window.New({ key = "upgrades", title = "Upgrades in your bags", w = 380, h = 280 })
    f.rows = {}
    f.none = ns.Window.text(f.body, "GameFontHighlightSmall", "dim"); f.none:SetPoint("TOPLEFT", 0, 0)
    f.lineTypes = { { key = "why", label = "Reason" }, { key = "vs", label = "Compared with" } }
    G.win = f
  end
  G.Rebuild()
  local list = G.Upgrades()
  f.none:SetText(#list == 0 and "No upgrades in your bags right now." or ""); f.none:Show()
  for i, c in ipairs(list) do
    local r = f.rows[i]
    if not r then
      r = {}; r.t = ns.Window.text(f.body, "GameFontHighlightSmall", "text"); r.t:SetJustifyH("LEFT"); r.t:SetWidth(360); f.rows[i] = r
    end
    r.t:ClearAllPoints(); r.t:SetPoint("TOPLEFT", 0, -(i - 1) * 32)
    local why = ns.Window.LineOn("upgrades", "why") and G.Why(c.link, c)
    local vs = ns.Window.LineOn("upgrades", "vs") and c.vsLink and ("  vs " .. nameOf(c.vsLink))
    r.t:SetText(G.RowText(c)); r.t:Show()
  end
  for i = #list + 1, #f.rows do f.rows[i].t:Hide() end
  f.fullH = math.max(80, 40 + #list * 32); f:Apply(); f:Show(); f:Raise()
end
ns.Settings.Define("gear", {
  { key = "tip", default = true, kind = "check", label = "Upgrade line", tip = "Upgrade line in item tooltips. Says whether an item is an upgrade for you, and over what.", tab = "Tooltip" },
  { key = "why", default = true, kind = "check", label = "Reason on Shift", tip = "Hold Shift on the tooltip to see which stats made the difference.", tab = "Tooltip" },
  { key = "sets", default = true, kind = "check", label = "Sets", tip = "Set bonuses. The tooltip says which bonus you would lose by taking off a set piece, and which one a new piece switches on.", tab = "Tooltip" },
  { key = "both", default = true, kind = "check", label = "Both", tip = "Both slots. A ring (or a one-hander when you dual wield) is compared with both that you wear, not only the weaker one.", tab = "Tooltip" },
  { key = "color", default = "green", kind = "choice", label = "Upgrade colour", tip = "The colour of the upgrade line and the bag arrow.", choices = { { "green", "Green" }, { "class", "Class" }, { "gold", "Gold" } }, tab = "Tooltip" },
  { key = "close", default = 15, kind = "slider", min = 5, max = 40, step = 5, label = "Close call", tip = "Close call under (%). A gain smaller than this that also gives up a stat you value is called a close call.", tab = "Scoring" },
  { key = "enchTips", default = true, kind = "check", label = "Enchants", tip = "Me > Character suggests an enchant for each piece you wear, for your job, stats and level. Hover a slot for the materials, the skill and what you can do yourself.", tab = "Scoring" },
  { key = "goal", default = "auto", kind = "choice", label = "Stat values for", tip = "Which job the stat weights are for. Auto follows your role.", choices = { { "auto", "Auto" }, { "SOLO", "Solo" }, { "DPS", "Damage" }, { "TANK", "Tank" }, { "HEAL", "Heal" } }, tab = "Scoring" },
  { key = "style", default = "balanced", kind = "choice", label = "Play style", tip = "Leans the stat values for every class: Safe favours health, armor and avoiding hits; Burst favours crit, hit and damage; Long fights favours mana regeneration so you drink less. Balanced leaves them as they are.", choices = { { "balanced", "Balanced" }, { "safe", "Safe" }, { "burst", "Burst" }, { "endure", "Long fights" } }, tab = "Scoring" },
  { key = "arrows", default = true, kind = "check", label = "Bag arrows", tip = "Upgrade arrow on bag items. A coloured arrow on the item icon inside your bags when it beats what you wear.", tab = "Bags" },
  { key = "arrowSize", default = 20, kind = "slider", min = 12, max = 44, step = 2, label = "Arrow size", tip = "How big the upgrade arrow is on a bag item. The preview shows it.", tab = "Bags" },
})
ns.Settings.OnChange("gear", "gearstyle", function() G.ClearCache(); if ns.Dock and ns.Dock.Refresh then pcall(ns.Dock.Refresh) end end)
ns.Mark("Items/Gear")

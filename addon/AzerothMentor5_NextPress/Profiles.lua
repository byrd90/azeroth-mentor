-- NextPress 2.0.0 - Profiles: saved settings, one rotation profile per class and spec (per game version),
-- spec detection, and the plain-text rotation format used by the editor, import and export.
local ns = AzerothMentor5NS
local NP = ns.NP
local Pr = {}
NP.Profiles = Pr
local API = NP.API

-- ===== Defaults (account-wide) =====
Pr.DEFAULTS = {
  schema = 1,
  display = {
    locked = false, scale = 1, alpha = 1, point = { "CENTER", "UIParent", "CENTER", 0, -160 },
    iconSize = 60, nextSize = 40, queueCount = 2, queueSize = 32, defSize = 46, spacing = 6,
    showNext = true, showQueue = true, showKey = true, showLabel = true, showSwipe = true, moveMark = true, showBorder = true, showDef = true, oorTint = true, oorText = true, hideEmpty = true, showOpener = true, classBorder = true, oomTint = true, oomText = true, showAttack = true,
    showNextKey = true, showQueueKey = true, keyAbbrev = true,
    keyFont = 20, nextKeyFont = 13, labelFont = 12, defFont = 12, infoFont = 11, badgeFont = 12, holdFont = 20, badgeSize = 40, oocAlpha = 1,
    font = "Friz Quadrata", outline = "OUTLINE", keyPos = "BOTTOMRIGHT",
    grow = "RIGHT", defSide = "LEFT", showWhen = "combat",   -- 3.62 (new profiles): the icon shows in fights only -- always | combat | target
    colors = {
      key = { 1, 1, 1 }, label = { 1, 0.82, 0 }, nextKey = { 0.85, 0.85, 0.85 }, border = { 0.2, 0.8, 1 },
      cdBorder = { 1, 0.45, 0.1 }, defBorder = { 1, 0.2, 0.2 }, healBorder = { 0.3, 1, 0.4 }, defText = { 1, 0.4, 0.4 }, aoe = { 1, 0.6, 0 }, oor = { 1, 0.25, 0.25 }, oom = { 0.45, 0.5, 1 },
      nextBorder = { 0.2, 0.8, 1 }, info = { 0.6, 1, 0.4 }, badge = { 1, 0.6, 0 }, badgeRed = { 1, 0.3, 0.3 }, hold = { 1, 0.9, 0 },
      burstDemo = { 1, 0.2, 0.8 }, burstUnholy = { 0.5, 1, 0.2 }, healInfo = { 0.8, 0.8, 0.8 },
    },
  },
  rotation = { pet = "auto", useCDs = true, blizzard = true, sound = false, legacy = true },
  health = { enabled = true, emergency = 35, heal = 60, sound = false, onlyCombat = false },   -- 3.62 (new profiles): sounds start off
  heal = { scale = 1, alpha = 1, enabled = true, emergency = 35, big = 60, small = 90, self = true, party = true, target = true, focus = true, onlyCombat = false,
    size = 30, font = 12, rows = 5, point = { "CENTER", "UIParent", "CENTER", 260, -160 }, showHp = true },
  minimap = { hide = false, angle = 215 },
  binds = {},
  rotations = {}, defensives = {}, heals = {}, bugs = {},
}

local function fill(dst, src)
  for k, v in pairs(src) do
    if dst[k] == nil then dst[k] = NP.copy(v)
    elseif type(v) == "table" and type(dst[k]) == "table" and k ~= "point" and #v == 0 then fill(dst[k], v) end
  end
end
function Pr.Init()
  local m = AzerothMentor5DB.m or {}; AzerothMentor5DB.m = m
  m.np = type(m.np) == "table" and m.np or {}
  m.npChar = type(m.npChar) == "table" and m.npChar or {}
  local who = (_G.UnitGUID and UnitGUID("player")) or "me"
  m.npChar[who] = type(m.npChar[who]) == "table" and m.npChar[who] or {}
  fill(m.np, Pr.DEFAULTS)
  NP.db = m.np
  NP.char = m.npChar[who]
  NP.char.spec = type(NP.char.spec) == "table" and NP.char.spec or {}
  NP.char.aoe = NP.char.aoe and true or false
  -- version-separated stores (rule 1)
  NP.db.rotations[NP.FLAVOR] = NP.db.rotations[NP.FLAVOR] or {}
  NP.db.defensives[NP.FLAVOR] = NP.db.defensives[NP.FLAVOR] or {}
  NP.db.heals[NP.FLAVOR] = NP.db.heals[NP.FLAVOR] or {}
end
function Pr.ResetDisplay()
  NP.db.display = NP.copy(Pr.DEFAULTS.display)
end

-- ===== Class / spec =====
function Pr.Class() local _, c = UnitClass("player"); return c end
function Pr.ClassData() return NP.DATA[Pr.Class()] end
function Pr.Specs() local d = Pr.ClassData(); return d and d.specs or {} end
function Pr.SpecByKey(key) for _, s in ipairs(Pr.Specs()) do if s.key == key then return s end end end

local function inForm(list)
  local f = API.FormName()
  if not f then return false end
  for _, n in ipairs(list) do if n == f then return true end end
  return false
end

function Pr.DetectSpecKey()
  local specs = Pr.Specs()
  if #specs == 0 then return nil end
  -- druid forms first, then stance, then signature spells.
  local formNow = API.FormName()
  for _, s in ipairs(specs) do if s.form and inForm(s.form) then return s.key end end
  local function eligible(s) return not s.form and (not s.noForm or not formNow or formNow == "Moonkin Form") end
  for _, s in ipairs(specs) do if eligible(s) and s.stance and formNow == s.stance then return s.key end end
  for _, s in ipairs(specs) do if eligible(s) and s.test and (API.Known(s.test) or (s.test2 and API.Known(s.test2))) then return s.key end end
  for i = #specs, 1, -1 do if eligible(specs[i]) and not specs[i].test then return specs[i].key end end
  return specs[#specs].key
end
function Pr.Override() return NP.char.spec[NP.FLAVOR] end
function Pr.SetOverride(key) NP.char.spec[NP.FLAVOR] = (key ~= "auto") and key or nil end
function Pr.ActiveSpecKey()
  local o = Pr.Override()
  if o and Pr.SpecByKey(o) then return o end
  return Pr.DetectSpecKey()
end
function Pr.ActiveSpec() return Pr.SpecByKey(Pr.ActiveSpecKey()) end
function Pr.ActiveSpecName() local s = Pr.ActiveSpec(); return s and s.name or "none" end

-- ===== Rotation lists =====
local function store()
  local r = NP.db.rotations[NP.FLAVOR]
  local c = Pr.Class()
  r[c] = r[c] or {}
  return r[c]
end
function Pr.DefaultRules(key) local s = Pr.SpecByKey(key); return s and s.rules or {} end
function Pr.IsCustom(key) return store()[key] ~= nil end
function Pr.Rules(key)
  key = key or Pr.ActiveSpecKey()
  return store()[key] or Pr.DefaultRules(key)
end
-- 4.6.121: what the engine actually runs. Order: a list under test by the rotation lab (this fight only) > your own list > a list the lab proved for your build > the theory list you applied > the guide.
function Pr.RulesLive(key)
  key = key or Pr.ActiveSpecKey()
  local L = API.labList
  if L and L.key == key and L.rules then return L.rules end
  if not store()[key] then
    local V = NP.LabVersions
    if V and V.Active then local ok, v = pcall(V.Active, key); if ok and v then return v end end
    -- 5.0 theory: the SUGGESTED list worked out from your tooltips, talents and stats (Rotation Lab > Theory > Apply, or by itself when the guide list holds
    -- no spell you know). Lowest of the three: your own list and a list proven in your fights both win over it.
    local T = NP.LabTheory
    if T and T.Active then local ok, v = pcall(T.Active, key); if ok and v then return v end end
  end
  return Pr.Rules(key)
end
function Pr.EditRules(key)
  key = key or Pr.ActiveSpecKey()
  local st = store()
  if not st[key] then st[key] = NP.copy(Pr.DefaultRules(key)) end
  return st[key]
end
function Pr.SetRules(key, list) store()[key] = list; if NP.Engine then NP.Engine.Invalidate() end end
function Pr.ResetRules(key) store()[key] = nil; if NP.Engine then NP.Engine.Invalidate() end end

local function dstore()
  local r = NP.db.defensives[NP.FLAVOR]
  return r
end
function Pr.DefaultDefensives() local d = Pr.ClassData(); return d and d.defensives or {} end
function Pr.Defensives() return dstore()[Pr.Class()] or Pr.DefaultDefensives() end
function Pr.EditDefensives()
  local st = dstore(); local c = Pr.Class()
  if not st[c] then st[c] = NP.copy(Pr.DefaultDefensives()) end
  return st[c]
end
function Pr.SetDefensives(list) dstore()[Pr.Class()] = list end
function Pr.ResetDefensives() dstore()[Pr.Class()] = nil end
function Pr.IsCustomDefensives() return dstore()[Pr.Class()] ~= nil end

-- heal lists (rows with tier e = emergency, b = big heal, s = top-off), per version and class (rule 1)
function Pr.DefaultHeals() local d = Pr.ClassData(); return d and d.heals or {} end
function Pr.Heals() return NP.db.heals[NP.FLAVOR][Pr.Class()] or Pr.DefaultHeals() end
function Pr.EditHeals()
  local st = NP.db.heals[NP.FLAVOR]; local c = Pr.Class()
  if not st[c] then st[c] = NP.copy(Pr.DefaultHeals()) end
  return st[c]
end
function Pr.SetHeals(list) NP.db.heals[NP.FLAVOR][Pr.Class()] = list end
function Pr.ResetHeals() NP.db.heals[NP.FLAVOR][Pr.Class()] = nil end

-- ===== Text format =====
-- One rule per line:  Spell Name ; key=value ; flag ; key=value
--   flags (no value): cd aoe st proc react behind imbue off
--   pairs: pmin/spare/pbelow=RAGE:30   creature=Undead,Demon   item=5512,5511
--   Lines starting with -- are comments.  Example:  Rend ; debuff=Rend ; dur=21 ; refresh=2 ; tAbove=30
Pr.KEY_ORDER = { "item", "cd", "aoe", "st", "combat", "self", "buff", "debuff", "debuffAny", "hot", "dur", "refresh", "stack", "maxStack", "need", "late", "before", "needBuff",
  "noSelfDebuff", "noTargetDebuff", "pmin", "spare", "pbelow", "manaBelow", "manaAbove", "cpMin", "cpMax", "exec", "tAbove", "hpBelow", "hpAbove", "heal",
  "proc", "react", "behind", "creature", "imbue", "pet", "form", "orBuff", "notKnown", "needKnown", "minLevel", "maxLevel", "needHot", "tooClose", "tier", "packMin", "off", "note" }
local FLAGS = { cd = true, aoe = true, st = true, proc = true, react = true, behind = true, imbue = true, off = true, debuffAny = true, self = true }
local PAIRS = { pmin = true, spare = true, pbelow = true }
local LISTS = { creature = true, item = true, form = true, needHot = true, tooClose = true, orBuff = true }
local BOOLS = { combat = true, pet = true }

local function val2txt(k, v)
  if PAIRS[k] and type(v) == "table" then return tostring(v[1]) .. ":" .. tostring(v[2]) end
  if type(v) == "table" then local t = {}; for i, x in ipairs(v) do t[i] = tostring(x) end; return table.concat(t, ",") end
  return tostring(v)
end
function Pr.RuleToLine(r)
  local parts = { r.spell or (r.item and "item") or "?" }
  for _, k in ipairs(Pr.KEY_ORDER) do
    local v = r[k]
    if v ~= nil and not (k == "item" and r.spell) then
      if FLAGS[k] then if v then parts[#parts + 1] = k end
      else parts[#parts + 1] = k .. "=" .. val2txt(k, v) end
    end
  end
  return table.concat(parts, " ; ")
end
function Pr.ToText(list, header)
  local out = {}
  if header then out[#out + 1] = "-- " .. header end
  out[#out + 1] = "-- one rule per line: Spell ; key=value ; flag   (see RULES.md for every key)"
  for _, r in ipairs(list) do out[#out + 1] = Pr.RuleToLine(r) end
  return table.concat(out, "\n")
end
local function trim(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end
function Pr.LineToRule(line)
  line = trim(line)
  if line == "" or line:sub(1, 2) == "--" then return nil end
  local r, first = {}, true
  for part in (line .. ";"):gmatch("([^;]*);") do
    part = trim(part)
    if first then
      first = false
      if part ~= "item" then r.spell = part end
    elseif part ~= "" then
      local k, v = part:match("^([%w]+)%s*=%s*(.-)$")
      if not k then
        if FLAGS[part] then r[part] = true else error("unknown flag '" .. part .. "' in: " .. line) end
      elseif PAIRS[k] then
        local t, n = v:match("^(%a+)%s*:%s*(%d+)$")
        if not t then error(k .. " needs TYPE:number (e.g. RAGE:30) in: " .. line) end
        r[k] = { t:upper(), tonumber(n) }
      elseif LISTS[k] then
        local t = {}
        for x in v:gmatch("[^,]+") do x = trim(x); t[#t + 1] = tonumber(x) or x end
        r[k] = (k == "item" and #t == 1) and t[1] or t
      elseif BOOLS[k] then r[k] = (v == "true")
      elseif FLAGS[k] then r[k] = (v ~= "false")
      else r[k] = tonumber(v) or v end
    end
  end
  if not r.spell and not r.item then error("line has no spell name: " .. line) end
  return r
end
function Pr.FromText(text)
  local list = {}
  for line in (text .. "\n"):gmatch("([^\n]*)\n") do
    local r = Pr.LineToRule(line)
    if r then list[#list + 1] = r end
  end
  return list
end

-- Short human summary used in the rotation list.
function Pr.Summary(r)
  local s = {}
  local function add(x) s[#s + 1] = x end
  if r.spell == "@blizzard" then return "Blizzard's Assisted Combat pick" end
  if r.cd then add("cooldown") end
  if r.aoe then add("AoE only") end
  if r.st then add("single target only") end
  if r.combat == false then add("out of combat") elseif r.combat == true then add("in combat") end
  if r.buff then add("keep buff " .. r.buff) end
  if r.debuff then add("keep " .. r.debuff .. (r.stack and (" x" .. r.stack) or "")) end
  if r.hot then add("HoT " .. r.hot) end
  if r.maxStack then add("ramp to " .. r.maxStack) end
  if r.need then add("needs " .. r.need) end
  if r.needBuff then add("needs buff " .. r.needBuff) end
  if r.pmin then add(r.pmin[1]:lower() .. " >= " .. r.pmin[2]) end
  if r.spare then add(r.spare[1]:lower() .. " spare >= " .. r.spare[2]) end
  if r.pbelow then add(r.pbelow[1]:lower() .. " < " .. r.pbelow[2]) end
  if r.manaBelow then add("mana < " .. r.manaBelow .. "%") end
  if r.manaAbove then add("mana > " .. r.manaAbove .. "%") end
  if r.cpMin then add(r.cpMin .. "+ combo") end
  if r.cpMax then add("<= " .. r.cpMax .. " combo") end
  if r.exec then add("target < " .. r.exec .. "%") end
  if r.tAbove then add("target > " .. r.tAbove .. "%") end
  if r.hpBelow then add("you < " .. r.hpBelow .. "%") end
  if r.hpAbove then add("you > " .. r.hpAbove .. "%") end
  if r.heal then add("heal target < " .. r.heal .. "%") end
  if r.proc then add("on proc glow") end
  if r.react then add("when it lights up") end
  if r.behind then add("from behind") end
  if r.creature then add(table.concat(r.creature, "/") .. " only") end
  if r.imbue then add("weapon imbue missing") end
  if r.tier then add(({ e = "emergency", h = "heal", b = "big heal", s = "top-off", p = "too many enemies", m = "mana out" })[r.tier] or r.tier) end
  if r.hot then add("skip if your " .. r.hot .. " is on them") end
  if r.needHot then add("needs a HoT on them") end
  return table.concat(s, ", ")
end
ns.Mark("NextPress/Profiles")

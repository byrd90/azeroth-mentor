-- Gear stat values, written for Mentor (not taken from any other addon).
-- A weight says how much one point of a stat is worth next to one point of the main stat (1.0). Percent stats (crit, hit, haste, expertise, dodge...) are per 1 percent.
-- Stat keys: STR AGI STA INT SPI ARMOR AP RAP FAP CRIT HIT HASTE EXP SCRIT SHIT SP SPF(fire) SPFR(frost) SPS(shadow) SPA(arcane) SPN(nature) SPH(holy)
--            HEAL MP5 DEF DODGE PARRY BLOCK BLOCKVAL DPS RDPS RES HP MANA
-- Each class has a weight set per goal: SOLO / DPS / TANK / HEAL / SURV / ARCANE (the same goals as My Class > Talents).
-- 5.0.834: gone over for Forever. Checked against three independent public sources (two of them simulators) in January 2027, then rounded to values of Mentor's own. What changed there since Classic:
--   one Hit and one Crit stat serve weapons and spells alike; Haste and Expertise are on gear; Retribution and Enhancement live partly on spell power, and talents turn Intellect into damage for Paladins,
--   Enhancement, Hunters and Arcane; a cat's and a bear's weapon counts; healers run on Intellect, Spirit and mana per 5.
-- The percent stats below are their worth at 60. They grow with your damage, so below 60 they count for less (scale). AGIPER / INTPER: the Agility for 1% crit, the Intellect for 1% spell crit: that part of
-- the stat is added by the same scale.
local ns = AzerothMentor5NS
ns.Data = ns.Data or {}
local D = ns.Data
local W = {}
D.WEIGHTS = W

local function merge(base, extra) local o = {}; for k, v in pairs(base) do o[k] = v end; for k, v in pairs(extra or {}) do o[k] = v end return o end

-- building blocks
local MELEE  = { STR = 1.0, AGI = .08, AGIPER = 20, STA = .30, AP = .48, CRIT = 16, HIT = 13, HASTE = 9, EXP = 9, DPS = 7.5, ARMOR = .015 }
local ROGUE  = { AGI = .57, AGIPER = 29, STR = .53, STA = .25, AP = .52, CRIT = 12, HIT = 7, HASTE = 7, EXP = 6, DPS = 4.3, RDPS = .1 }
local HUNTER = { AGI = .70, AGIPER = 53, STR = .05, STA = .30, INT = .35, AP = .33, RAP = .33, CRIT = 12.5, HIT = 11, HASTE = 8, RDPS = 4.5, DPS = .2, MP5 = .25, ARMOR = .01 }
local TANK   = { STA = 1.0, ARMOR = .040, DEF = 1.6, DODGE = 3.5, PARRY = 3.8, BLOCK = 2.0, BLOCKVAL = .25, STR = .70, AGI = .70, AP = .25, CRIT = 5, HIT = 6, EXP = 6, HASTE = 3, DPS = 2.5, HP = .1 }
local CASTER = { SP = 1.0, INT = .22, INTPER = 60, SPI = .08, STA = .25, SCRIT = 10.5, SHIT = 10, HASTE = 8, MP5 = .50, RDPS = .3, MANA = .02, HP = .1 }
local HEALER = { HEAL = 1.0, INT = 1.8, SPI = .80, STA = .15, MP5 = 2.4, SCRIT = 14, HASTE = 5, SP = 0, MANA = .05, HP = .05 }

W.WARRIOR = {
  SOLO = merge(MELEE, {}),                                                                  -- Arms, or a two-hander while levelling
  DPS  = merge(MELEE, { CRIT = 17, HIT = 10, HASTE = 8.5, DPS = 4.5, ARMOR = .01 }),         -- Fury with two weapons
  TANK = merge(TANK, {}),
}
W.PALADIN = {
  SOLO = merge(MELEE, { CRIT = 16, HIT = 15, HASTE = 15, DPS = 6.3, SP = .80, SPH = .75, INT = .35, MP5 = .30, HEAL = .05 }),      -- Retribution: every Holy hit grows with spell power
  HEAL = merge(HEALER, { INT = 2.4, SPI = .50, MP5 = 2.6, SCRIT = 26, ARMOR = .01 }),        -- crits give the mana back
  TANK = merge(TANK, { SP = .90, SPH = .90, INT = .25, STR = .60, CRIT = 4, DPS = 2.0 }),
}
W.HUNTER = {
  SOLO = merge(HUNTER, {}),
  DPS  = merge(HUNTER, { RDPS = 3.6, STA = .20 }),
  SURV = merge(HUNTER, { RDPS = 2.6, DPS = 3.2, STR = .22, INT = .40, EXP = 4, HIT = 9 }),      -- shoots and hits
}
W.ROGUE = {
  SOLO = merge(ROGUE, {}),
  DPS  = merge(ROGUE, { CRIT = 13, DPS = 4.0, STA = .15 }),
}
W.PRIEST = {
  SOLO = merge(CASTER, { SPS = .95, SPH = .30, HEAL = .25, INT = .30, SPI = .35, STA = .30, MP5 = .60, RDPS = .9, SCRIT = 11 }),      -- levelling: Spirit and the wand
  HEAL = merge(HEALER, { SPI = 1.5, MP5 = 2.9, SCRIT = 11 }),
  DPS  = merge(CASTER, { SPS = 1.0, INT = .20, SPI = .05, SCRIT = 13, SHIT = 12 }),
}
W.SHAMAN = {
  SOLO = merge(MELEE, { CRIT = 15, HIT = 13, HASTE = 12, DPS = 6.6, SP = .65, SPN = .45, SPF = .20, INT = .50, MP5 = .35, STA = .35, HEAL = .05 }),      -- Enhancement: Intellect becomes attack power
  HEAL = merge(HEALER, { INT = 2.0, SPI = .60, SCRIT = 16, ARMOR = .01 }),
  DPS  = merge(CASTER, { SPN = .90, SPF = .30, INT = .15, SPI = .02, SCRIT = 10, SHIT = 11.5 }),
}
W.MAGE = {
  SOLO   = merge(CASTER, { SPFR = .90, SPA = .15, INT = .25, SPI = .12, SCRIT = 9, SHIT = 12, RDPS = .8 }),      -- Frost
  DPS    = merge(CASTER, { SPF = .90, SCRIT = 11.5, SHIT = 12, INT = .25 }),                                     -- Fire
  ARCANE = merge(CASTER, { SPA = .60, SPF = .40, INT = .95, SPI = .50, MP5 = 1.0, SCRIT = 11.5, SHIT = 14 }),    -- Intellect feeds Arcane Blast
}
W.WARLOCK = {
  SOLO = merge(CASTER, { SPS = .95, SPF = .30, STA = .40, INT = .30, SPI = .12, SHIT = 8, RDPS = .8 }),         -- Affliction; Life Tap likes Stamina and a little Spirit
  DPS  = merge(CASTER, { SPS = .80, SPF = .80, STA = .30, INT = .32, SPI = .12, SCRIT = 10, SHIT = 8 }),
  TANK = merge(CASTER, { SP = .70, STA = .90, INT = .25, SPI = .05 }),
}
W.DRUID = {
  SOLO = { STR = .95, AGI = .55, AGIPER = 20, STA = .25, INT = .05, AP = .41, FAP = .41, CRIT = 11.5, HIT = 5.5, HASTE = 4.5, EXP = 5, DPS = 2.9, MP5 = .10, ARMOR = .01 },      -- Cat
  HEAL = merge(HEALER, { INT = 1.7, SPI = 1.8, MP5 = 1.9, SCRIT = 10 }),
  TANK = { STA = 1.0, AGI = .85, STR = .80, ARMOR = .06, DODGE = 3.5, DEF = 1.2, AP = .35, FAP = .35, HIT = 5, CRIT = 4, EXP = 5, HASTE = 2, DPS = 3.0, HP = .1 },                 -- Bear
  DPS  = merge(CASTER, { SPA = .65, SPN = .40, INT = .12, SPI = .05, SCRIT = 9, SHIT = 9 }),                     -- Balance
}

-- how much of a percent stat's worth at 60 counts at your level: a crit doubles a hit, and the hits are small while you level. 20: 12%, 30: 13%, 40: 30%, 50: 58%, 60: all
local PCT = { "CRIT", "HIT", "SCRIT", "SHIT", "HASTE", "EXP" }
function D.Scale(level) level = tonumber(level) or 60; return math.max(.12, math.min(1, (level / 60) ^ 3)) end
-- the finished values for a class, a goal and a level (a new table each time; the sets above stay as they are)
function D.WeightsFor(class, goal, level)
  local c = W[class]; if not c then return nil end
  local b = c[goal] or c.SOLO or c.DPS or select(2, next(c)); if type(b) ~= "table" then return nil end
  local w, k = {}, D.Scale(level); for key, v in pairs(b) do w[key] = v end
  for _, key in ipairs(PCT) do if w[key] then w[key] = w[key] * k end end
  if w.AGIPER then w.AGI = (w.AGI or 0) + (w.CRIT or 0) / w.AGIPER end
  if w.INTPER then w.INT = (w.INT or 0) + (w.SCRIT or 0) / w.INTPER end
  w.AGIPER, w.INTPER = nil, nil
  -- one Crit and one Hit stat: what an item simply calls Critical Strike or Hit is worth the same to a caster as "with spells"
  w.CRIT = w.CRIT or w.SCRIT; w.HIT = w.HIT or w.SHIT
  return w
end
ns.Mark("Items/Weights")
AzerothMentor5NS.disk = "5.0.837"      -- the version of these files (Core/Lazy.lua: Disk)

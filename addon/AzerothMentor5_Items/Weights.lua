-- Gear stat values, written for Mentor (not taken from any other addon).
-- A weight says how much one point of a stat is worth next to one point of the main stat (1.0). Percent stats (crit, hit, dodge...) are per 1 percent.
-- Stat keys: STR AGI STA INT SPI ARMOR AP RAP FAP CRIT HIT SCRIT SHIT SP SPF(fire) SPFR(frost) SPS(shadow) SPA(arcane) SPN(nature) SPH(holy)
--            HEAL MP5 DEF DODGE PARRY BLOCK BLOCKVAL DPS RDPS RES HP MANA
-- Each class has a weight set per goal: SOLO / DPS / TANK / HEAL / SURV / ARCANE (the same goals as My Class > Talents).
local ns = AzerothMentor5NS
ns.Data = ns.Data or {}
local D = ns.Data
local W = {}
D.WEIGHTS = W

local function merge(base, extra) local o = {}; for k, v in pairs(base) do o[k] = v end; for k, v in pairs(extra or {}) do o[k] = v end return o end

-- building blocks
local MELEE2H = { STR = 1.0, AGI = .55, STA = .30, AP = .50, CRIT = 2.2, HIT = 2.5, DPS = 4.0, ARMOR = .015 }
local MELEEDW = { STR = 1.0, AGI = .75, STA = .30, AP = .50, CRIT = 2.4, HIT = 3.0, DPS = 3.0, ARMOR = .01 }
local ROGUE   = { AGI = .90, STR = .50, STA = .25, AP = .50, CRIT = 2.2, HIT = 3.0, DPS = 3.5, RDPS = .2 }
local HUNTER  = { AGI = 1.0, STR = .10, STA = .30, INT = .30, AP = .50, RAP = .50, CRIT = 2.0, HIT = 2.3, RDPS = 7.0, DPS = .3, MP5 = .25, ARMOR = .01 }
local TANK    = { STA = 1.0, ARMOR = .040, DEF = 1.8, DODGE = 2.5, PARRY = 2.2, BLOCK = 1.8, BLOCKVAL = .25, STR = .45, AGI = .60, AP = .08, CRIT = .5, HIT = .8, DPS = .6, HP = .1 }
local CASTER  = { SP = 1.0, INT = .45, SPI = .12, STA = .25, SCRIT = 1.2, SHIT = 2.2, MP5 = .55, RDPS = .4, MANA = .02, HP = .1 }
local HEALER  = { HEAL = 1.0, INT = .55, SPI = .40, STA = .18, MP5 = 1.1, SCRIT = .7, SP = 0, MANA = .02, HP = .08 }

W.WARRIOR = {
  SOLO = merge(MELEE2H, {}),
  DPS  = merge(MELEEDW, {}),
  TANK = merge(TANK, { DPS = .5 }),
}
W.PALADIN = {
  SOLO = merge(MELEE2H, { INT = .25, MP5 = .15, SP = .05, HEAL = .1 }),
  HEAL = merge(HEALER, { INT = .70, SPI = 0, ARMOR = .01, SCRIT = .8 }),
  TANK = merge(TANK, { SPH = .3, SP = .3, INT = .1, DPS = .4 }),
}
W.HUNTER = {
  SOLO = merge(HUNTER, {}),
  DPS  = merge(HUNTER, { RDPS = 8.0, INT = .25, STA = .20 }),
  SURV = merge(HUNTER, { STA = .45, AGI = 1.0, RDPS = 6.0 }),
}
W.ROGUE = {
  SOLO = merge(ROGUE, {}),
  DPS  = merge(ROGUE, { DPS = 3.0 }),
}
W.PRIEST = {
  SOLO = merge(CASTER, { SPS = 1.0, SPH = .3, HEAL = .3, INT = .40, SPI = .35, STA = .30, MP5 = .6 }),
  HEAL = merge(HEALER, { SPI = .65 }),
  DPS  = merge(CASTER, { SPS = 1.0, SPI = .25, INT = .35, MP5 = .45 }),
}
W.SHAMAN = {
  SOLO = merge(MELEE2H, { AGI = .60, STA = .35, INT = .20, MP5 = .25, SP = .05, HEAL = .1, DPS = 3.5, ARMOR = .015 }),
  HEAL = merge(HEALER, { SPI = .05, SCRIT = .6, ARMOR = .01 }),
  DPS  = merge(CASTER, { SPN = 1.0, SPI = .05, INT = .40, SCRIT = 1.4 }),
}
W.MAGE = {
  SOLO   = merge(CASTER, { SPFR = 1.0 }),
  DPS    = merge(CASTER, { SPF = 1.0, SCRIT = 1.5 }),
  ARCANE = merge(CASTER, { SPA = 1.0, INT = .55, SPI = .20, MP5 = .7 }),
}
W.WARLOCK = {
  SOLO = merge(CASTER, { SPS = 1.0, STA = .45, INT = .30, SPI = .05, MP5 = .30 }),
  DPS  = merge(CASTER, { SPS = 1.0, SPF = .85, STA = .45, INT = .30, SPI = .05, MP5 = .30 }),
  TANK = merge(CASTER, { SP = .7, STA = .80, INT = .30, SPI = .05 }),
}
W.DRUID = {
  SOLO = { STR = 1.0, AGI = .90, STA = .25, INT = .10, AP = .50, FAP = .50, CRIT = 2.2, HIT = 2.5, DPS = .5, MP5 = .10, ARMOR = .01 },
  HEAL = merge(HEALER, { SPI = .50, INT = .55 }),
  TANK = { STA = 1.0, AGI = .80, STR = .30, ARMOR = .06, DODGE = 2.5, DEF = .9, FAP = .30, AP = .10, HIT = .5, CRIT = .4, HP = .1 },
  DPS  = merge(CASTER, { SPN = 1.0, SPA = 1.0, INT = .45, SPI = .15, MP5 = .50 }),
}

-- every class falls back to the first available set when a goal is missing
function D.WeightsFor(class, goal)
  local c = W[class]; if not c then return nil end
  return c[goal] or c.SOLO or c.DPS or select(2, next(c))
end
ns.Mark("Items/Weights")
AzerothMentor5NS.disk = "5.0.807"      -- the version of these files (Core/Lazy.lua: Disk)

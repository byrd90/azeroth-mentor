-- GENERATED from the 4.6 Data/DeSeed.lua (datasrc) | starting estimate, your own disenchants take over
-- Disenchant starting table (4.6.128): what disenchanting gives, by quality and item level, by item level (5 to 65).
-- Source: checked in January 2027 against several WoW Forever tables (they agree), with the Forever change for green weapons of item level 21-30.
-- 5.0.841: also checked item by item against ForeverDB (each item's own disenchant list, 12,000 items): the same except green weapons 21-30 (its list is still the Classic one there) and shields and held items
-- (Classic's server gave them the weapon list; Forever's own rule has one list for all armor). Blue items 56-60: always a Large Brilliant Shard; 61 and up: 1 in 100 is a Nexus Crystal.
-- These are a STARTING estimate. Mentor blends them with what you (and the data you share) actually see: your own disenchants take over bit by bit.
-- DS.src holds observations merged from shared data by tools/gen_deseed.lua; DS.obs is their sum: obs["q:bracket:kind"] = { n = disenchants seen, m = { [matId] = total } }.
local ns = AzerothMentor5NS
local DS = {}; ns.DeSeed = DS
DS.names = { [10940] = "Strange Dust", [11083] = "Soul Dust", [11137] = "Vision Dust", [11176] = "Dream Dust", [16204] = "Illusion Dust",
  [10938] = "Lesser Magic Essence", [10939] = "Greater Magic Essence", [10998] = "Lesser Astral Essence", [11082] = "Greater Astral Essence",
  [11134] = "Lesser Mystic Essence", [11135] = "Greater Mystic Essence", [11174] = "Lesser Nether Essence", [11175] = "Greater Nether Essence",
  [16202] = "Lesser Eternal Essence", [16203] = "Greater Eternal Essence",
  [10978] = "Small Glimmering Shard", [11084] = "Large Glimmering Shard", [11138] = "Small Glowing Shard", [11139] = "Large Glowing Shard",
  [11177] = "Small Radiant Shard", [11178] = "Large Radiant Shard", [14343] = "Small Brilliant Shard", [14344] = "Large Brilliant Shard", [20725] = "Nexus Crystal" }
-- a row: { lo, hi, { itemID, chance, min, max }, ... }  (chance 0..1, counts per disenchant)
local function R(t, lo, hi, ...) t[#t + 1] = { lo = lo, hi = hi, ... } end
local A, W, RARE, EPIC = {}, {}, {}, {}
-- uncommon armor: mostly dust
R(A, 5, 15,  { 10940, .80, 1, 2 }, { 10938, .20, 1, 2 })
R(A, 16, 20, { 10940, .75, 2, 3 }, { 10939, .20, 1, 2 }, { 10978, .05, 1, 1 })
R(A, 21, 25, { 10940, .75, 4, 6 }, { 10998, .15, 1, 2 }, { 10978, .10, 1, 1 })
R(A, 26, 30, { 11083, .75, 1, 2 }, { 11082, .20, 1, 2 }, { 11084, .05, 1, 1 })
R(A, 31, 35, { 11083, .75, 2, 5 }, { 11134, .20, 1, 2 }, { 11138, .05, 1, 1 })
R(A, 36, 40, { 11137, .75, 1, 2 }, { 11135, .20, 1, 2 }, { 11139, .05, 1, 1 })
R(A, 41, 45, { 11137, .75, 2, 5 }, { 11174, .20, 1, 2 }, { 11177, .05, 1, 1 })
R(A, 46, 50, { 11176, .75, 1, 2 }, { 11175, .20, 1, 2 }, { 11178, .05, 1, 1 })
R(A, 51, 55, { 11176, .75, 2, 5 }, { 16202, .20, 1, 2 }, { 14343, .05, 1, 1 })
R(A, 56, 60, { 16204, .75, 1, 2 }, { 16203, .20, 1, 2 }, { 14344, .05, 1, 1 })
R(A, 61, 99, { 16204, .75, 2, 5 }, { 16203, .20, 2, 3 }, { 14344, .05, 1, 1 })
-- uncommon weapons: mostly essence
R(W, 5, 15,  { 10940, .20, 1, 2 }, { 10938, .80, 1, 2 })
R(W, 16, 20, { 10940, .20, 2, 3 }, { 10939, .75, 1, 2 }, { 10978, .05, 1, 1 })
R(W, 21, 25, { 10940, .15, 4, 6 }, { 10939, .75, 1, 2 }, { 10978, .10, 1, 1 })      -- 5.0.723: on Forever these two rows give Greater Magic Essence (DisenchantBuddy and PrettyTooltip agree)
R(W, 26, 30, { 11083, .20, 1, 2 }, { 10939, .75, 1, 2 }, { 11084, .05, 1, 1 })
R(W, 31, 35, { 11083, .20, 2, 5 }, { 11134, .75, 1, 2 }, { 11138, .05, 1, 1 })
R(W, 36, 40, { 11137, .20, 1, 2 }, { 11135, .75, 1, 2 }, { 11139, .05, 1, 1 })
R(W, 41, 45, { 11137, .20, 2, 5 }, { 11174, .75, 1, 2 }, { 11177, .05, 1, 1 })
R(W, 46, 50, { 11176, .20, 1, 2 }, { 11175, .75, 1, 2 }, { 11178, .05, 1, 1 })
R(W, 51, 55, { 11176, .22, 2, 5 }, { 16202, .75, 1, 2 }, { 14343, .03, 1, 1 })
R(W, 56, 60, { 16204, .22, 1, 2 }, { 16203, .75, 1, 2 }, { 14344, .03, 1, 1 })
R(W, 61, 99, { 16204, .22, 2, 5 }, { 16203, .75, 2, 3 }, { 14344, .03, 1, 1 })
-- rare: one shard (armor and weapons alike)
R(RARE, 1, 25,  { 10978, 1, 1, 1 })
R(RARE, 26, 30, { 11084, 1, 1, 1 })
R(RARE, 31, 35, { 11138, 1, 1, 1 })
R(RARE, 36, 40, { 11139, 1, 1, 1 })
R(RARE, 41, 45, { 11177, 1, 1, 1 })
R(RARE, 46, 50, { 11178, 1, 1, 1 })
R(RARE, 51, 55, { 14343, 1, 1, 1 })
R(RARE, 56, 60, { 14344, 1, 1, 1 })
R(RARE, 61, 99, { 14344, .99, 1, 1 }, { 20725, .01, 1, 1 })
-- epic: shards, then Nexus Crystals
R(EPIC, 40, 45, { 11177, 1, 2, 4 })
R(EPIC, 46, 50, { 11178, 1, 2, 4 })
R(EPIC, 51, 55, { 14343, 1, 2, 4 })
R(EPIC, 56, 60, { 20725, 1, 1, 1 })
R(EPIC, 61, 99, { 20725, 1, 1, 2 })      -- 5.0.723: raid pieces
DS.A, DS.W, DS.RARE, DS.EPIC = A, W, RARE, EPIC
-- OBS-BEGIN (written by tools/gen_deseed.lua: one entry per shared export, so merging the same person twice replaces instead of doubling)
DS.src = {}
-- OBS-END
DS.obs = {}
for _, per in pairs(DS.src) do
  for k, e in pairs(per) do
    local o = DS.obs[k] or { n = 0, m = {} }; DS.obs[k] = o
    o.n = o.n + (e.n or 0)
    for id, c in pairs(e.m or {}) do o.m[id] = (o.m[id] or 0) + c end
  end
end
-- the row for an item (quality 2..4, kind "A"/"W", item level) or nil when the table does not cover it
function DS.Row(q, kind, ilvl)
  local list = (q == 2 and (kind == "W" and W or A)) or (q == 3 and RARE) or (q == 4 and EPIC) or nil
  if not list then return nil end
  ilvl = tonumber(ilvl) or 0
  for _, r in ipairs(list) do if ilvl >= r.lo and ilvl <= r.hi then return r end end
  return nil
end
-- where a material comes from when disenchanting: the best row that holds it, as words ("green armor, item level 16-20 (75%)")
function DS.From(mat)
  local best
  for _, set in ipairs({ { A, "green armor" }, { W, "green weapons" }, { RARE, "blue items" }, { EPIC, "epic items" } }) do
    for _, r in ipairs(set[1]) do
      for _, e in ipairs(r) do if e[1] == mat and (not best or e[2] > best.c) then best = { c = e[2], t = ("%s, item level %d-%d (%d%%)"):format(set[2], r.lo, r.hi, math.floor(e[2] * 100 + .5)) } end end
    end
  end
  return best and best.t or nil
end
-- expected number of each material per disenchant: { [itemID] = count }
function DS.Expected(row)
  local out = {}
  for _, e in ipairs(row or {}) do out[e[1]] = (out[e[1]] or 0) + e[2] * (e[3] + e[4]) / 2 end
  return out
end
-- "Strange Dust 2-3 (75%), Greater Magic Essence 1-2 (20%)"
function DS.Text(row)
  local t = {}
  for _, e in ipairs(row or {}) do
    local nm = DS.names[e[1]] or ("item " .. e[1])
    local qty = e[3] == e[4] and tostring(e[3]) or (e[3] .. "-" .. e[4])
    local pct = e[2] >= 1 and "always" or (("%g"):format(math.floor(e[2] * 1000 + .5) / 10) .. "%")
    t[#t + 1] = ("%s %s (%s)"):format(qty .. "x", nm, pct)
  end
  return table.concat(t, ", ")
end
ns.Mark("Extras/DeSeed")

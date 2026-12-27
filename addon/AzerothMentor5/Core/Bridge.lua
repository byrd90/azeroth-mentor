-- Core/Bridge: tells Azeroth Mentor 4.6 (when it is installed beside this one) which jobs 5.0 does now, so 4.6 can ASK the player whether to turn its own copy off
-- and nothing is done twice. 4.6 reads _G.AzerothMentor5API.Owns(key). A job counts only when its module is ON and its setting is on, so a module that is "coming soon"
-- never claims anything. The settings of a module that has not loaded yet are read from the saved variables with the same defaults the module declares
-- (a smoke check compares the two, so they cannot drift apart).
local _, ns = ...
local B = {}
ns.Bridge = B

-- key (the name 4.6 uses) -> { module, setting, wanted value }  (setting nil = the module being on is enough)
B.JOBS = {
  upgrades  = { "gear", "arrows", true },  sellicon = { "items", "sellIcon", true }, geartips = { "gear", "tip", true }, itemtips = { "items", "tooltip", true },
  rollhint  = { "gear", "roll", true },    altitems = { "items", "altCard", true }, buyplan  = { "vendor", "card", true }, questbuy = { "vendor", "questBuy", true },
  lootcard  = { "loot", "card", true },    questglow = { "world", "glow", true },   sell     = { "items", "autoSell", "junk" },
  mailcard  = { "mail", "card", true }, mail = { "mail", "panel", true }, trainer = { "trainer", "badges", true }, fishing = { "fishing", "button", true }, enemyalert = { "alerts" },
}
-- the defaults each body declares (kept here because the body may not be loaded yet)
B.DEFAULTS = { gear = { arrows = true, tip = true, roll = true }, items = { sellIcon = true, tooltip = true, altCard = true, autoSell = "off" }, vendor = { card = true, questBuy = true }, loot = { card = true }, world = { glow = true },
  mail = { card = true, panel = true }, trainer = { badges = true }, fishing = { button = false } }

-- 4.6 FILES that 5.0 has fully replaced: file id (see tools/retire_ids.txt in the 4.6 source) -> the jobs that must ALL be done by 5.0 (module on, setting on).
-- 4.6 is frozen: it asks Retires(id) at load and skips a retired file, so adding a line here is all it takes to switch off a 4.6 file. Only list a file whose
-- every feature 5.0 does; a file that does more than 5.0 yet stays out of this list (its jobs above are handled by the 4.6 job guards instead).
B.FILES = {
  ["Coach.lua"] = { "coach" }, ["LootRoll.lua"] = { "rollwin" }, ["LootWin.lua"] = { "loot" }, ["HunterPets.lua"] = { "tames" }, ["Gems.lua"] = { "gems" }, ["AutoAsk.lua"] = { "autoask" }, ["Crafts.lua"] = { "crafts" }, ["Improve.lua"] = { "improve" }, ["MobWhy.lua"] = { "mobwhy" },
  ["Extras.lua"] = { "smallhelp" }, ["Custom.lua"] = { "custom" }, ["Legacy.lua"] = { "legacy" }, ["Inventory.lua"] = { "account" }, ["UpgradeSrc.lua"] = { "dropup" },
  ["QuestGlow.lua"] = { "questglow" }, ["BuyPlan.lua"] = { "buyplan" }, ["AltItems.lua"] = { "altitems" }, ["EnemyAlert.lua"] = { "enemyalert" }, ["Mail.lua"] = { "mailcard" }, ["NextPress"] = { "nextpress" }, ["Lab"] = { "lab" }, ["Healing.lua"] = { "heal" }, ["Boosts.lua"] = { "boosts" }, ["UpgradeSrc.lua"] = { "dropup" }, ["RollTrack.lua"] = { "rolltrack" }, ["Track.lua"] = { "track" }, ["Prices.lua"] = { "prices" }, ["DotHint.lua"] = { "dothint" }, ["ManaAlert.lua"] = { "manaalert" },
}
local function saved(module, key)
  local m = AzerothMentor5DB and AzerothMentor5DB.m; local t = m and m[module]
  local v = t and t[key]
  if v == nil then local d = B.DEFAULTS[module]; v = d and d[key] end
  return v
end
function B.Owns(key)
  local j = B.JOBS[key]; if not j then local okm, on = pcall(ns.Modules.IsOn, key); return okm and on == true and ns.Modules.Get(key) ~= nil end   -- a module key (nextpress, lab) with no 4.6 job guard: the module being on is enough
  local ok, on = pcall(ns.Modules.IsOn, j[1]); if not (ok and on) then return false end
  if j[2] == nil then return true end
  return saved(j[1], j[2]) == j[3]
end
-- true when every job that replaces this 4.6 file is done by 5.0 now
function B.Retires(id)
  local jobs = B.FILES[id]; if not jobs then return false end
  for _, j in ipairs(jobs) do if not B.Owns(j) then return false end end
  return true
end
function B.Report()
  local L = {}
  for k in pairs(B.JOBS) do L[#L + 1] = k .. "=" .. (B.Owns(k) and "yes" or "no") end
  table.sort(L); return table.concat(L, ", ")
end
_G.AzerothMentor5API = { Owns = B.Owns, Retires = B.Retires, version = function() return ns.version end }
ns.Mark("Core/Bridge")

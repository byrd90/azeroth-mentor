-- Bags/Sort: which kind of item each bag slot holds, for the compact bags. Reads the shared bag cache (ns.State.Items) and the instant item type
-- (C_Item.GetItemInfoInstant classID / subClassID); no tooltip scans, no quest-log reads (Verdict.lua does those for the Bag review, which is too slow here).
-- First match wins, in this order: keep -> quest -> junk -> mana potions -> drinks -> healing -> bandages -> food -> potions and buffs -> reagents -> ammo
--   -> professions (trade goods, recipes, gems) -> bags -> gear -> other.
-- Advice only: nothing here uses, moves, sells or deletes anything.
local ns = AzerothMentor5NS
local B = {}
ns.Bags = B
local A = ns.Api

-- one colour per kind, each a Prism area colour from the mock-up CSS (the chip, the 8 % tile tint and the 20 % outline all come from it):
--   #A6BAD6 slate, #F0D27A gold value, #EF8B7B combat red, #7FB2F7 blue, #F48CBA pink, #D5D8E4 soft, #4FC3B0 teal, #B5B0A6 stone, #B9A2F2 purple,
--   #E9B949 gold, #F0A05A Bags orange, #93D27E green, #D99A63 ore, #A2A7BA dim, #BFC3CF grey. Icons are the fallback when the kind's top item has none.
local I = "Interface\\Icons\\"
B.CATS = {
  { key = "drink",     label = "Drinks",            c = { 0.651, 0.729, 0.839 },  icon = I .. "INV_Drink_07",            tip = "Water and other drinks: sit and drink to get mana back." },
  { key = "food",      label = "Food",              c = { 0.941, 0.824, 0.478 },  icon = I .. "INV_Misc_Food_15",        tip = "Food: sit and eat to get health back. Some foods also give Well Fed." },
  { key = "heal",      label = "Healing potions",   c = { 0.937, 0.545, 0.482 },  icon = I .. "INV_Potion_51",           tip = "Healing potions and Healthstones: health back right away, also in combat." },
  { key = "manapot",   label = "Mana potions",      c = { 0.498, 0.698, 0.969 },  icon = I .. "INV_Potion_76",           tip = "Mana potions and mana gems: mana back right away, also in combat." },
  { key = "potion",    label = "Potions and buffs", c = { 0.957, 0.549, 0.729 },  icon = I .. "INV_Potion_93",           tip = "Other potions, elixirs, flasks, scrolls, weapon oils, sharpening stones and poisons." },
  { key = "bandage",   label = "Bandages",          c = { 0.835, 0.847, 0.894 },  icon = I .. "INV_Misc_Bandage_15",     tip = "Bandages: First Aid, health back over a few seconds." },
  { key = "reagent",   label = "Reagents",          c = { 0.31, 0.765, 0.69 },  icon = I .. "INV_Misc_Dust_02",        tip = "Class reagents your spells use: Soul Shards, candles, powders, runes, seeds, the Ankh." },
  { key = "ammo",      label = "Ammo",              c = { 0.71, 0.69, 0.651 },  icon = I .. "INV_Ammo_Arrow_02",       tip = "Arrows and bullets." },
  { key = "prof",      label = "Professions",       c = { 0.725, 0.635, 0.949 },  icon = I .. "INV_Fabric_Linen_01",     tip = "Crafting materials, recipes and gems, sorted by kind (cloth, herbs, metal and stone...)." },
  { key = "quest",     label = "Quest items",       c = { 0.914, 0.725, 0.286 },  icon = I .. "INV_Misc_Note_02",        tip = "Items the game marks as quest items." },
  { key = "gear",      label = "Gear",              c = { 0.941, 0.627, 0.353 },  icon = I .. "INV_Chest_Chain",         tip = "Weapons and armour you are not wearing." },
  { key = "keep",      label = "Keys and keepers",  c = { 0.576, 0.824, 0.494 },  icon = I .. "INV_Misc_Rune_01",        tip = "Your Hearthstone, keys, profession tools and items you set to Always keep in the Bag review." },
  { key = "container", label = "Bags",              c = { 0.851, 0.604, 0.388 },  icon = I .. "INV_Misc_Bag_08",         tip = "Empty bags and quivers you carry." },
  { key = "junk",      label = "Junk",              c = { 0.635, 0.655, 0.729 },  icon = I .. "INV_Misc_Bone_01",        tip = "Gray items, and items you set to Always sell in the Bag review. Nothing is sold for you." },
  { key = "other",     label = "Other",             c = { 0.749, 0.765, 0.812 },  icon = I .. "INV_Misc_QuestionMark",   tip = "Everything that fits none of the kinds above." },
}
B.CatIndex = {}
for i, c in ipairs(B.CATS) do B.CatIndex[c.key] = i end

-- the same name lists the Mana drink macro uses (Helpers/ManaDrink.lua), so "a drink" means the same thing in both places
local DRINK = { "Water", "Juice", "Nectar", "Milk", "Dew", "Refreshment", "Mana Biscuit", "Tea" }
local MANAPOT = { "Mana Potion", "Mageblood", "Restore Mana", "Mana Agate", "Mana Jade", "Mana Citrine", "Mana Ruby", "Mana Emerald", "Mana Sapphire", "Mana Gem" }
local HEAL = { "Healing Potion", "Healthstone", "Healing Draught", "Whipper Root Tuber", "Night Dragon's Breath", "Rejuvenation Potion" }
local BUFF = { "Potion", "Elixir", "Flask", "Draught", "Scroll of", "Oil", "Sharpening Stone", "Weightstone", "Poison", "Juju", "Lure" }
local TOOLS = { "Fishing Pole", "Mining Pick", "Skinning Knife", "Blacksmith Hammer", "Arclight Spanner", "Gnomish Army Knife" }   -- as Verdict.lua
-- class reagents (item IDs): Soul Shard, Ankh, Arcane Powder, Runes of Teleportation / Portals, Light Feather, druid seeds and berries, candles, symbols, powders, fish
local REAGENT = { [6265] = true, [17030] = true, [17020] = true, [17031] = true, [17032] = true, [17056] = true, [17026] = true, [17021] = true, [17028] = true, [17029] = true,
  [17033] = true, [21177] = true, [5140] = true, [5530] = true, [17058] = true, [17057] = true, [16583] = true, [17034] = true, [17035] = true, [17036] = true, [17037] = true,
  [17038] = true, [22147] = true }
local KEEP = { [6948] = true }    -- Hearthstone

local function has(name, list) for _, p in ipairs(list) do if name:find(p, 1, true) then return true end end return false end
local function word(name, list) for _, p in ipairs(list) do if name:find("%f[%a]" .. p .. "%f[%A]") then return true end end return false end
local function spellOf(id)
  local f = (_G.C_Item and _G.C_Item.GetItemSpell) or ns.Api.Old.GetItemSpell
  return A.Str((A.Safe(f, id)))
end
-- Bag review's own Always keep / Always sell list (read straight from the saved table so the Items folder does not have to load)
local function override(id)
  if ns.Items and rawget(ns.Items, "Override") then return ns.Items.Override(id) end
  local d = AzerothMentor5DB and AzerothMentor5DB.m and AzerothMentor5DB.m.itemsData and AzerothMentor5DB.m.itemsData.keep
  local v = d and id and d[id]
  if v == true or v == "keep" then return "keep" elseif v == "sell" then return "sell" end
end

-- the kind of one bag record; returns cat key, profession sub-group label (or nil)
function B.KindOf(rec)
  local id = rec.id
  local _, _, _, loc, _, cid, sid = A.ItemFast(rec.link or id)
  cid, sid = A.Num(cid), A.Num(sid)
  local name = A.Str(rec.name) or (type(rec.link) == "string" and rec.link:match("%[(.-)%]")) or ""
  local q = A.Num(rec.quality)
  local ov = override(id)
  if KEEP[id] or ov == "keep" or cid == 13 or (cid == 2 and sid == 20) or has(name, TOOLS) then return "keep" end
  if cid == 12 then return "quest" end
  if q == 0 or ov == "sell" then return "junk" end
  if cid == 0 then
    local sp = spellOf(id) or ""
    if has(name, MANAPOT) or sp == "Restore Mana" then return "manapot" end
    if word(name, DRINK) or sp == "Drink" or sp:find("Refreshment", 1, true) then return "drink" end
    if has(name, HEAL) or sp:find("Healing Potion", 1, true) or sp:find("Healthstone", 1, true) then return "heal" end
    if name:find("Bandage", 1, true) or sp == "First Aid" or sid == 7 then return "bandage" end
    if sp == "Food" or sid == 5 then return "food" end
    if REAGENT[id] then return "reagent" end
    if has(name, BUFF) or sid == 1 or sid == 2 or sid == 3 or sid == 4 or sid == 6 then return "potion" end
    return "other"
  end
  if REAGENT[id] or cid == 5 or (cid == 15 and sid == 1) then return "reagent" end
  if cid == 6 then return "ammo" end
  if cid == 7 or cid == 9 or cid == 3 then
    local sub
    if cid == 9 then sub = "Recipes" elseif cid == 3 then sub = "Gems" else
      local f = (_G.C_Item and _G.C_Item.GetItemSubClassInfo) or _G.GetItemSubClassInfo
      sub = A.Str((A.Safe(f, 7, sid or 0)))
      if not sub or sub == "" then sub = "Trade goods" end
    end
    return "prof", sub
  end
  if cid == 1 or cid == 11 then return "container" end
  if (cid == 2 or cid == 4) and type(loc) == "string" and loc ~= "" then return "gear" end
  return "other"
end

-- B.Scan() -> list of shown kinds { key, label, c, tip, total, icon, items = { { id, link, name, icon, count, slots = { {bag, slot, count} }, sub } } }
-- cached until the bags change (ns.State marks the cache dirty; B.dirty is set by the OnChange in Bags.lua)
B.dirty = true
local function S(k) return ns.Settings.Get("bags", k) end
function B.Scan()
  if B.cats and not B.dirty then return B.cats end
  local split = S("profSplit")
  local byKey, missing = {}, false
  for _, rec in ipairs(ns.State.Items()) do
    if rec.id then
      local info = A.ItemInfo(rec.link)
      if not info then missing = true end
      local r = { id = rec.id, link = rec.link, quality = rec.quality, name = info and info.name }
      local key, sub = B.KindOf(r)
      local ck = (key == "prof" and split and sub) and ("prof:" .. sub) or key
      local cat = byKey[ck]
      if not cat then
        local d = B.CATS[B.CatIndex[key]]
        cat = { key = ck, base = key, label = (ck ~= key) and sub or d.label, c = d.c, tip = d.tip, defIcon = d.icon, total = 0, items = {}, byId = {} }
        byKey[ck] = cat
      end
      local cnt = A.Num(rec.count) or 1
      local it = cat.byId[rec.id]
      if not it then
        it = { id = rec.id, link = rec.link, name = r.name or (type(rec.link) == "string" and rec.link:match("%[(.-)%]")) or "?", icon = rec.icon or (info and info.icon), count = 0, slots = {}, sub = sub, quality = A.Num(rec.quality) }
        cat.byId[rec.id] = it; cat.items[#cat.items + 1] = it
      end
      it.count = it.count + cnt; it.slots[#it.slots + 1] = { bag = rec.bag, slot = rec.slot, count = cnt }
      cat.total = cat.total + cnt
    end
  end
  local out = {}
  for _, cat in pairs(byKey) do
    if S("show_" .. cat.base) ~= false then
      table.sort(cat.items, function(a, b) if (a.sub or "") ~= (b.sub or "") then return (a.sub or "") < (b.sub or "") end return a.name < b.name end)
      local top; for _, it in ipairs(cat.items) do if not top or it.count > top.count then top = it end end   -- the icon: the item you carry most of
      cat.icon = (top and top.icon) or cat.defIcon
      out[#out + 1] = cat
    end
  end
  table.sort(out, function(a, b) local ia, ib = B.CatIndex[a.base], B.CatIndex[b.base]; if ia ~= ib then return ia < ib end return a.label < b.label end)
  B.cats, B.dirty = out, false
  -- items the game has not loaded yet sort by type only; look again once it has sent them (a few tries, then leave it)
  if missing and (B.retry or 0) < 3 then B.retry = (B.retry or 0) + 1; ns.Sched.After(1.5, function() B.dirty = true; if B.Redraw then B.Redraw() end end) elseif not missing then B.retry = 0 end
  return out
end
function B.Find(key) for _, c in ipairs(B.Scan()) do if c.key == key then return c end end end
ns.Mark("Bags/Sort")
AzerothMentor5NS.disk = "5.0.760"      -- the version of these files (Core/Lazy.lua: Disk)

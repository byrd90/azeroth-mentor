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
  { key = "heal",      label = "Healing",   c = { 0.937, 0.545, 0.482 },  icon = I .. "INV_Potion_51",           tip = "Healing potions and Healthstones: health back right away, also in combat." },
  { key = "manapot",   label = "Mana",      c = { 0.498, 0.698, 0.969 },  icon = I .. "INV_Potion_76",           tip = "Mana potions and mana gems: mana back right away, also in combat." },
  { key = "potion",    label = "Buffs", c = { 0.957, 0.549, 0.729 },  icon = I .. "INV_Potion_93",           tip = "Other potions, elixirs, flasks, scrolls, weapon oils, sharpening stones and poisons." },
  { key = "bandage",   label = "Bandages",          c = { 0.835, 0.847, 0.894 },  icon = I .. "INV_Misc_Bandage_15",     tip = "Bandages: First Aid, health back over a few seconds." },
  { key = "reagent",   label = "Reagents",          c = { 0.31, 0.765, 0.69 },  icon = I .. "INV_Misc_Dust_02",        tip = "Class reagents your spells use: Soul Shards, candles, powders, runes, seeds, the Ankh." },
  { key = "ammo",      label = "Ammo",              c = { 0.71, 0.69, 0.651 },  icon = I .. "INV_Ammo_Arrow_02",       tip = "Arrows and bullets." },
  { key = "prof",      label = "Professions",       c = { 0.725, 0.635, 0.949 },  icon = I .. "INV_Fabric_Linen_01",     tip = "Crafting materials, recipes and gems, sorted by kind (cloth, herbs, metal and stone...)." },
  { key = "quest",     label = "Quest",       c = { 0.914, 0.725, 0.286 },  icon = I .. "INV_Misc_Note_02",        tip = "Items the game marks as quest items." },
  { key = "gear",      label = "Gear",              c = { 0.941, 0.627, 0.353 },  icon = I .. "INV_Chest_Chain",         tip = "Weapons and armour you are not wearing." },
  { key = "keep",      label = "Keys",  c = { 0.576, 0.824, 0.494 },  icon = I .. "INV_Misc_Rune_01",        tip = "Your Hearthstone, keys, profession tools and items you set to Always keep in the Bag review." },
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

-- ====================================================================================================================================================
-- 5.0.843 Smart bags: every item in a section (Quest, Gear, Use, Craft, Alts, Keep, Sell) and in a group that says what to do with it next ("Turn in", "Working", "Wear",
-- "Tailoring", an alt's name, "Auction"...). The judging is what Mentor already has: Verdict (Bag review), QuestItems, Alts, Disenchant. Judged once per item and remembered
-- until something it depends on changes; a few at a time, so opening the bags never waits for it.
-- ====================================================================================================================================================
B.SECS = {
  { key = "quest", label = "Quest", c = { 1, .80, .25 }, icon = I .. "INV_Misc_Note_02", tip = "Quest items, by where the quest stands on this character." },
  { key = "gear",  label = "Gear",  c = { .98, .60, .32 }, icon = I .. "INV_Chest_Chain", tip = "Gear for you: to wear now, later, or to disenchant." },
  { key = "use",   label = "Use",   c = { .42, .74, 1 }, icon = I .. "INV_Potion_51", tip = "Food, drink, potions and everything else you can use." },
  { key = "craft", label = "Craft", c = { .74, .62, 1 }, icon = I .. "INV_Fabric_Linen_01", tip = "Materials and recipes for your professions." },
  { key = "alts",  label = "Alts",  c = { .38, .86, .78 }, icon = I .. "INV_Letter_15", tip = "Good for another of your characters. At a mailbox one click puts them on a letter." },
  { key = "keep",  label = "Keep",  c = { .56, .86, .48 }, icon = I .. "INV_Misc_Key_03", tip = "Reagents, tools, keys and everything you locked." },
  { key = "sell",  label = "Sell",  c = { .95, .48, .42 }, icon = I .. "INV_Misc_Coin_01", tip = "No use for you. Auction, vendor or junk." },
}
B.SecIndex = {}; for i, s in ipairs(B.SECS) do B.SecIndex[s.key] = i end
-- group key -> order, label, what it means, what one click can do there
local GR = {
  ["quest.turnin"]  = { 1, "Turn in", "The quest is ready. Bring it to its giver.", c = { .40, .95, .45 } },
  ["quest.working"] = { 2, "Working", "For a quest you are on.", c = { .45, .78, 1 } },
  ["quest.start"]   = { 3, "Starts", "Right-click: it starts a quest.", c = { 1, .85, .2 } },
  ["quest.next"]    = { 4, "Next", "You can take its quest now. The tooltip says from whom.", c = { 1, .7, .3 } },
  ["quest.later"]   = { 5, "Later", "Its quest opens at a higher level.", c = { .65, .68, .8 } },
  ["quest.vendor"]  = { 7, "Done: vendor", "Its quest is done here and nobody else needs it. A vendor pays for it.", act = "sell", c = { .95, .55, .4 } },
  ["quest.spare"]   = { 8, "Done: auction", "Its quest is done here and none of your characters needs it, but it can be traded.", c = { .95, .8, .35 } },
  ["quest.toss"]    = { 9, "Done: delete", "Its quest is done here, it is bound to you and sells for nothing.", act = "toss", c = { .85, .4, .4 } },
  ["quest.unsure"]  = { 10, "Unsure", "No quest Mentor knows asks for it. Keep it until you are sure.", c = { .6, .62, .7 } },
  ["gear.wear"]     = { 1, "Wear", "Better than what you wear now.", c = { .40, .95, .45 } },
  ["gear.bag"]      = { 2, "Bag", "Bigger than a bag you use now.", c = { .40, .95, .45 } },
  ["gear.set"]      = { 2.5, "Sets", "Part of a gear set you saved. Mentor never offers it for sale.", c = { .5, .75, 1 } },
  ["gear.later"]    = { 3, "Later", "You can use it at a higher level.", c = { .65, .68, .8 } },
  ["gear.de"]       = { 4, "Disenchant", "The materials are worth more than the item.", c = { .78, .55, 1 } },
  ["gear.spare"]    = { 5, "Spare", "Gear with no clear use." },
  ["use.drink"] = { 1, "Drinks" }, ["use.food"] = { 2, "Food" }, ["use.heal"] = { 3, "Healing" }, ["use.manapot"] = { 4, "Mana" }, ["use.bandage"] = { 5, "Bandages" }, ["use.potion"] = { 6, "Buffs" },
  ["use.later"] = { 8, "Later", "You can use it at a higher level.", c = { .65, .68, .8 } }, ["use.other"] = { 7, "Other" },
  ["craft.recipes"] = { 90, "Recipes" },
  ["keep.locked"] = { 1, "Locked", "You locked these: never sold, mailed or disenchanted by Mentor." }, ["keep.reagent"] = { 2, "Reagents" }, ["keep.ammo"] = { 3, "Ammo" }, ["keep.keys"] = { 3.5, "Keys", "On your keyring." }, ["keep.keep"] = { 4, "Tools" },
  ["keep.collect"] = { 5, "Collect", "New for your collection, or rare." }, ["keep.container"] = { 6, "Bags" }, ["keep.wait"] = { 9, "Loading", "The game has not sent these items yet." },
  ["alts.other"] = { 90, "Others", "Only a class you do not play can use these." },
  ["sell.ah"] = { 1, "Auction", "Worth more at the Auction House than at a vendor.", c = { 1, .82, .3 } }, ["sell.vendor"] = { 2, "Vendor", "No use found. A vendor buys them.", act = "sell" },
  ["sell.junk"] = { 3, "Junk", "Gray items.", act = "sell", c = { .62, .64, .7 } },
}
-- an alt as a group: its name (its class when two of them share a name), in its class colour
local function altGroup(g)
  local al = AzerothMentor5DB and AzerothMentor5DB.alts or {}; local r = al[g]; if type(r) ~= "table" then return nil end
  local same = false; for k, x in pairs(al) do if k ~= g and type(x) == "table" and x.name == r.name then same = true end end
  local key = r.classKey or ""; local cls = _G.LOCALIZED_CLASS_NAMES_MALE and _G.LOCALIZED_CLASS_NAMES_MALE[key] or r.class or key
  local rc = _G.RAID_CLASS_COLORS and _G.RAID_CLASS_COLORS[key]
  return { label = same and cls or r.name or cls, name = r.name, c = rc and { rc.r, rc.g, rc.b } or nil, icon = key ~= "" and (I .. "ClassIcon_" .. key:sub(1, 1) .. key:sub(2):lower()) or nil, lv = tonumber(r.level), cls = cls }
end
local function pins() AzerothMentor5DB.m = AzerothMentor5DB.m or {}; local d = AzerothMentor5DB.m.bagPins; if type(d) ~= "table" then d = {}; AzerothMentor5DB.m.bagPins = d end return d end
B.Pins = pins
-- key -> { sec, key, label, tip, act, c, icon, g, order }
function B.Group(key)
  local sec, k = key:match("^(%a+)%.(.+)$"); local d = GR[key]
  local o = { key = key, sec = sec, order = d and d[1] or 50, label = d and d[2] or k, tip = d and d[3], act = d and d.act, c = d and d.c }
  local g = k and k:match("^@(.+)$")
  if g then local a = altGroup(g); if a then o.label, o.c, o.icon, o.g, o.name = (sec == "quest" and "Done: " or "") .. a.label, a.c, a.icon, g, a.name; o.order = sec == "quest" and 6 or 10; o.act = "mail"
    o.tip = (sec == "quest" and "Its quest is done here. %s can still do it." or "Good for %s."):format(("%s (%s%s)"):format(a.name or "?", a.cls or "?", a.lv and (" " .. a.lv) or "")) end end
  return o
end

-- the items of the gear sets you saved in the game: id -> set name. Only the plain id list is asked for: the call that says where the pieces are can crash this game version.
local sets
function B.Sets()
  if sets then return sets end
  sets = {}; local C = _G.C_EquipmentSet; local ids = C and C.GetEquipmentSetIDs and A.Safe(C.GetEquipmentSetIDs)
  for _, s in ipairs(type(ids) == "table" and ids or {}) do local nm = A.Str((A.Safe(C.GetEquipmentSetInfo, s))) or "Set"; local l = A.Safe(C.GetItemIDs, s); for _, id in pairs(type(l) == "table" and l or {}) do id = A.Num(id); if id and id > 1 then sets[id] = nm end end end
  return sets
end
-- where one bag record belongs -> group key, { text, quest, n, m, lv, ilvl }
local function place(rec, log)
  local info = A.ItemInfo(rec.link)
  if not info then return "keep.wait", { wait = true } end
  local p = pins()[rec.id]; if type(p) == "string" and p:find("%.") then return p, { text = "You put it here.", pin = true } end
  if rec.bag == -1 then return "keep.keys", {} end
  local set = B.Sets()[rec.id]; if set then return "gear.set", { text = "Set: " .. set, ilvl = info.ilvl } end
  local IT, V = ns.Items, ns.Verdict
  local ov = IT and IT.Override and IT.Override(rec.id)
  local v = V.Classify(rec, info); local g, why = v.group, v.reason
  if ov ~= "keep" and ov ~= "sell" and ns.QuestItems then
    local st = ns.QuestItems.State(rec, info, v.bound, log)
    if st then return "quest." .. (st.k == "alt" and ("@" .. tostring(st.g)) or st.k), { text = st.text, quest = st.quest, n = st.n, m = st.m, lv = st.lv, q = true } end
  end
  local x = { text = why }
  if ov == "keep" then return "keep.locked", x elseif ov == "sell" then return (rec.quality == 0) and "sell.junk" or "sell.vendor", x end
  local gear = (info.classID == 2 or info.classID == 4) and (info.loc or "") ~= ""
  if gear then x.ilvl = info.ilvl end
  local kind, sub = B.KindOf({ id = rec.id, link = rec.link, quality = rec.quality, name = info.name })
  if gear and kind ~= "keep" then
    if g == "upgrade" then return "gear.wear", x end
    if g == "later" then x.lv = info.minLevel; return "gear.later", x end
    if v.bound == false and ns.Alts and ns.Alts.Upgrades then local u, ag = ns.Alts.Upgrades(rec.link); if u and ag then x.text = u[1]; return "alts.@" .. ag, x end end
    if g == "collect" or g == "collector" then return "keep.collect", x end
    if ns.Modules.IsOn("disenchant") and ns.Disenchant and ns.Disenchant.Reason then local ok, r = pcall(ns.Disenchant.Reason, rec.link); if ok and r then x.text = "Worth more as Enchanting materials."; return "gear.de", x end end
    if g == "alt" then return V.altOf[rec.id] and ("alts.@" .. V.altOf[rec.id]) or "alts.other", x end
    if g == "ah" then return "sell.ah", x elseif g == "vendor" then return "sell.vendor", x elseif g == "junk" then return "sell.junk", x end
    return "gear.spare", x
  end
  if kind == "keep" then return "keep.keep", x end
  if g == "upgrade" then return "gear.bag", x end
  if g == "alt" then
    local to = V.altOf[rec.id]
    if not to and ns.Wanted and ns.Wanted.Needs then local n = ns.Wanted.Needs(rec.id, info.name)[1]; to = n and n.g end
    if not to and kind == "container" then return "keep.container", x end
    return to and ("alts.@" .. to) or "alts.other", x
  end
  if kind == "reagent" and g ~= "junk" then return "keep.reagent", x end
  if g == "ah" then return "sell.ah", x elseif g == "junk" then return "sell.junk", x elseif g == "vendor" then return "sell.vendor", x end
  if g == "later" then x.lv = info.minLevel; return "use.later", x end
  if g == "collect" or g == "collector" then return kind == "prof" and "craft.recipes" or "keep.collect", x end
  if kind == "prof" then
    if info.classID == 9 then return "craft.recipes", x end
    local job = V.USERS[info.subID or -1] and type(why) == "string" and why:match("for your ([%a ]+)%.$"); return "craft." .. (job or sub or "Materials"), x
  end
  if GR["use." .. kind] then return "use." .. kind, x end
  if GR["keep." .. kind] then return "keep." .. kind, x end
  return "use.other", x
end

-- what was judged: link -> { key, info }. Forget("quest") after the quest log changes, Forget() when your gear, level or settings change
local known = {}
function B.Forget(what, id)
  if not what and not id then sets = nil end
  for k, e in pairs(known) do if not what and not id or what == "quest" and (e.q or e.cls12) or id and e.id == id then known[k] = nil end end
end
-- B.SmartScan(budget ms) -> list of sections { sec, groups = { { g, items = { rec, x } } }, n }, pending (true when some items still wait for their turn)
function B.SmartScan(budget)
  local clock = _G.debugprofilestop; local t0 = clock and clock() or 0
  local recs, log, pending = ns.State.Items(), nil, false
  local by, secs = {}, {}
  if S("smKeys") ~= false then      -- the keyring is a bag of its own: read with the others, only here
    local all; A.EachBagSlot(function(bag, slot, i) if not all then all = {}; for k, r in ipairs(recs) do all[k] = r end end all[#all + 1] = { bag = bag, slot = slot, id = i.id, link = i.link, count = i.count or 1, quality = i.quality, icon = i.icon, noValue = i.noValue } end, -1)
    recs = all or recs
  end
  for _, rec in ipairs(recs) do if rec.id then
    local e = known[rec.link or rec.id]
    if not e or e.wait then
      if clock and budget and clock() - t0 > budget then pending = true; e = e or { key = "keep.wait", x = {} }
      else
        log = log or (ns.Verdict.LogQuests and ns.Verdict.LogQuests()) or {}
        local ok, key, x = pcall(place, rec, log); if not ok then ns.Err("smart bags", key); key, x = "use.other", {} end
        local _, _, _, _, _, cid = A.ItemFast(rec.link or rec.id)
        e = { key = key, x = x or {}, id = rec.id, wait = x and x.wait, q = x and x.q, cls12 = cid == 12 }
        known[rec.link or rec.id] = e
        if e.wait then B.waiting = true end
      end
    end
    local grp = by[e.key]; if not grp then grp = { g = B.Group(e.key), items = {} }; by[e.key] = grp end
    grp.items[#grp.items + 1] = { rec = rec, x = e.x }
  end end
  for _, grp in pairs(by) do
    local i = B.SecIndex[grp.g.sec] or #B.SECS; local s = secs[i]; if not s then s = { sec = B.SECS[i], groups = {}, n = 0 }; secs[i] = s end
    s.groups[#s.groups + 1] = grp; s.n = s.n + #grp.items
    table.sort(grp.items, function(a, b) local qa, qb = A.Num(a.rec.quality) or 1, A.Num(b.rec.quality) or 1; if qa ~= qb then return qa > qb end if a.rec.id ~= b.rec.id then return a.rec.id < b.rec.id end if a.rec.bag ~= b.rec.bag then return a.rec.bag < b.rec.bag end return a.rec.slot < b.rec.slot end)
  end
  local out = {}
  for i = 1, #B.SECS do local s = secs[i]; if s then table.sort(s.groups, function(a, b) if a.g.order ~= b.g.order then return a.g.order < b.g.order end return a.g.label < b.g.label end); out[#out + 1] = s end end
  return out, pending
end
ns.Mark("Bags/Sort")
AzerothMentor5NS.disk = "5.0.845"      -- the version of these files (Core/Lazy.lua: Disk)

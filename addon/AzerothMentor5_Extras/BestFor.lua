-- Best for you (ported from the 4.6 BestFor): for your level and class, the best food, drink, potions, bandages and ammo you can use, and the biggest bags worth getting. Each row says
-- where to get it, whether it is soulbound or tradable, and which of your other characters could use it. Item names, bind type and required level come from the game; Mentor only supplies
-- which items to look at. Nothing runs idle: the window reads a few dozen items when you open it. Spare bags in other characters' bank or mail come from Account items (when that module is on). The vendor name, zone and price for a bag come from the vendor lookup. Not ported: the armor you carry that an alt could wear is limited to the loose gear Mentor already remembers.
local ns = AzerothMentor5NS
local B = {}
ns.BestFor = B
local S, A = ns.Settings, ns.Api
local I = "Interface\\Icons\\"
local MANA = { DRUID = 1, HUNTER = 1, MAGE = 1, PALADIN = 1, PRIEST = 1, SHAMAN = 1, WARLOCK = 1 }
local AMMO = { HUNTER = 1, ROGUE = 1, WARRIOR = 1 }
-- { itemID, level you can use it at }; the game's own required level is used too when it is higher
local KINDS = {
  { key = "drink", label = "Drink", icon = I .. "INV_Drink_10", who = MANA, where = "Food and drink vendors in any town, and innkeepers.", list = { { 159, 1 }, { 1179, 5 }, { 1205, 15 }, { 1708, 25 }, { 1645, 35 }, { 8766, 45 } } },
  { key = "food", label = "Food", icon = I .. "INV_Misc_Food_11", where = "Food vendors in any town.", list = { { 4540, 1 }, { 4541, 5 }, { 4542, 15 }, { 4544, 25 }, { 4601, 35 }, { 8950, 45 } } },
  { key = "heal", label = "Healing potion", icon = I .. "INV_Potion_54", where = "Alchemists, some vendors, the Auction House.", list = { { 118, 1 }, { 858, 3 }, { 929, 12 }, { 1710, 21 }, { 3928, 35 }, { 13446, 45 } } },
  { key = "mana", label = "Mana potion", icon = I .. "INV_Potion_76", who = MANA, where = "Alchemists, some vendors, the Auction House.", list = { { 2455, 5 }, { 3385, 14 }, { 3827, 22 }, { 6149, 31 }, { 13443, 41 }, { 13444, 49 } } },
  { key = "bandage", label = "Bandage", icon = I .. "INV_Misc_Bandage_15", where = "First Aiders, some vendors, the Auction House.", list = { { 1251, 1 }, { 2581, 8 }, { 3530, 16 }, { 3531, 24 }, { 6450, 32 }, { 6451, 40 }, { 8544, 48 }, { 8545, 52 }, { 14529, 56 }, { 14530, 60 } } },
  { key = "arrows", label = "Arrows", icon = I .. "INV_Ammo_Arrow_02", who = { HUNTER = 1 }, where = "Ammo and weapon vendors.", list = { { 2512, 1 }, { 2515, 10 }, { 3030, 25 }, { 11285, 40 } } },
  { key = "bullets", label = "Bullets", icon = I .. "INV_Ammo_Bullet_01", who = AMMO, where = "Ammo and weapon vendors.", list = { { 2516, 1 }, { 2519, 10 }, { 3033, 25 }, { 11284, 40 } } },
}
-- ordinary (all-purpose) bags; the game says what each really is, and anything that is not an ordinary bag is dropped
local BAGS = { 4496, 4497, 4498, 4499, 4500, 805, 828, 1470, 4238, 4240, 4241, 4245, 5762, 5763, 5764, 5765, 14046, 14155, 14156 }
B.KINDS, B.BAGS = KINDS, BAGS
local CLASSNAME = { WARRIOR = "Warrior", PALADIN = "Paladin", HUNTER = "Hunter", ROGUE = "Rogue", PRIEST = "Priest", SHAMAN = "Shaman", MAGE = "Mage", WARLOCK = "Warlock", DRUID = "Druid" }
local BIND = { [0] = "Tradable", [1] = "Soulbound when picked up", [2] = "Binds when equipped", [3] = "Binds when used", [4] = "Quest item" }
local function classKey() local P = ns.State and ns.State.Player and ns.State.Player() or {}; return P.classKey, tonumber(P.level) or 1 end

local function info(id)
  local ok, name, link, q, _, minLevel, _, _, _, loc, tex, _, cid, sid, bind = pcall(ns.Api.Old.GetItemInfo or (_G.C_Item and _G.C_Item.GetItemInfo), id)
  if not ok or type(name) ~= "string" or A.IsSecret(name) then
    if _G.C_Item and _G.C_Item.RequestLoadItemDataByID then pcall(_G.C_Item.RequestLoadItemDataByID, id) end
    return nil
  end
  return { id = id, name = name, link = link, q = tonumber(q) or 1, minLevel = tonumber(minLevel) or 0, tex = tex, loc = loc, cid = cid, sid = sid, bind = tonumber(bind) or 0 }
end
function B.BindText(i) return BIND[i and i.bind or 0] or "Tradable" end
function B.Passable(i) return i and i.bind ~= 1 and i.bind ~= 4 end
function B.BestOf(list, level)
  local best
  for _, e in ipairs(list or {}) do
    local id, req = e[1], e[2] or 1
    local i = info(id)
    if i and i.minLevel > req then req = i.minLevel end
    if req <= level and (not best or req >= best.req) then best = { id = id, req = req, info = i } end
  end
  return best
end

-- ---------- other characters (from the Alts records) ----------
local function alts()
  local out, me = {}, ns.Alts and ns.Alts.Me and ns.Alts.Me()
  for g, r in pairs(AzerothMentor5DB.alts or {}) do
    if g ~= me and type(r) == "table" and r.name then out[#out + 1] = { guid = g, name = r.name, class = r.classKey, level = tonumber(r.level) or 1, bagSize = r.bagSize, rec = r } end
  end
  table.sort(out, function(a, b) return a.name < b.name end)
  return out
end
B.Alts = alts
local function who(a) return ns.Api.ClassText(("%s (level %d%s)"):format(a.name, a.level, a.class and (" " .. (CLASSNAME[a.class] or a.class)) or ""), a.class) end
local function namesOf(list, max)
  local t = {}
  for i, a in ipairs(list) do if i <= (max or 3) then t[#t + 1] = who(a) end end
  if #list > (max or 3) then t[#t + 1] = ("+%d more"):format(#list - (max or 3)) end
  return table.concat(t, ", ")
end
function B.AltsFor(kind, req)
  local out = {}
  for _, a in ipairs(alts()) do if a.level >= (req or 1) and (not kind.who or (a.class and kind.who[a.class])) then out[#out + 1] = a end end
  return out
end
local function bestArmor(class, level)
  if class == "MAGE" or class == "PRIEST" or class == "WARLOCK" then return 1 end
  if class == "DRUID" or class == "ROGUE" then return 2 end
  if class == "HUNTER" or class == "SHAMAN" then return level >= 40 and 3 or 2 end
  if class == "WARRIOR" or class == "PALADIN" then return level >= 40 and 4 or 3 end
  return 1
end
function B.AltsForArmor(i)
  local out = {}
  if not (i and i.cid == 4 and i.loc and i.loc ~= "") then return out end
  for _, a in ipairs(alts()) do
    if a.level >= (i.minLevel or 0) and (i.sid == 0 or i.loc == "INVTYPE_CLOAK" or i.sid == bestArmor(a.class, a.level)) and i.sid ~= 6 then out[#out + 1] = a end
  end
  return out
end

-- ---------- bags ----------
local slotCache = {}
local function slotsOf(id)
  if slotCache[id] ~= nil then return slotCache[id] or nil end
  local lines = A.ScanTooltip and A.ScanTooltip("hyperlink", "item:" .. id)
  if not lines then return nil end   -- not loaded yet: ask again next time
  for _, l in ipairs(lines) do local t = l.text or l[1]; local n = type(t) == "string" and t:match("(%d+)%s*[Ss]lot"); if n then slotCache[id] = tonumber(n); return slotCache[id] end end
  slotCache[id] = false
  return nil
end
local function smallest(sz) local m = 99; for _, n in ipairs(sz or {}) do if n < m then m = n end end return m end
function B.EquippedBags()
  local out = {}
  local C = _G.C_Container
  local ns_, toinv = (C and C.GetContainerNumSlots) or _G.GetContainerNumSlots, (C and C.ContainerIDToInventoryID) or _G.ContainerIDToInventoryID
  if not (ns_ and toinv) then return out end
  for bag = 1, tonumber(_G.NUM_BAG_SLOTS) or 4 do out[#out + 1] = { bag = bag, slots = tonumber(A.Safe(ns_, bag)) or 0 } end
  table.sort(out, function(a, b) return a.slots < b.slots end)
  return out
end
local function money(c)
  c = tonumber(c) or 0
  if c >= 10000 then return ("%dg %ds"):format(math.floor(c / 10000), math.floor(c % 10000 / 100)) elseif c >= 100 then return ("%ds"):format(math.floor(c / 100)) end
  return c .. "c"
end
-- the vendor that sells a bag (nearest first, from the vendor lookup): "Vendor <name>, <zone>, <price>" or nil
local function vendorOf(id)
  local V = ns.Vendors; if not (V and V.For) then return nil end
  local ok, list = pcall(V.For, id, 1)
  local v = ok and type(list) == "table" and list[1]
  if not v then return nil end
  return ("Vendor %s%s%s"):format(tostring(v.name or "?"), v.zone and (" in " .. tostring(v.zone)) or "", (tonumber(v.price) or 0) > 0 and (", " .. money(v.price)) or "")
end
function B.BagList()
  local mine = B.EquippedBags(); local floor = mine[1] and mine[1].slots or 0
  local out, pending = {}, false
  for _, id in ipairs(BAGS) do
    local i = info(id)
    if not i then pending = true
    elseif i.cid == 1 and (i.sid == 0 or i.sid == nil) then
      local n = slotsOf(id)
      if n and n > floor then out[#out + 1] = { info = i, slots = n, where = vendorOf(id) or (i.bind == 1 and "A quest reward or drop" or "Made by Tailoring, or the Auction House") } end
    end
  end
  if ns.Inv and ns.Inv.SpareBags and ns.Modules.IsOn("account") then   -- a spare bag already sitting in another character's bank or mail
    for _, sp in ipairs(ns.Inv.SpareBags()) do
      local i = info(sp.id)
      if not i then pending = true elseif i.cid == 1 and (i.sid == 0 or i.sid == nil) then
        local n = slotsOf(sp.id)
        if n and n > floor then out[#out + 1] = { info = i, slots = n, where = "Spare in " .. sp.who .. "'s " .. sp.where .. " (not bound)" } end
      end
    end
  end
  table.sort(out, function(a, b) if a.slots ~= b.slots then return a.slots > b.slots end return a.info.name < b.info.name end)
  while #out > 6 do table.remove(out) end
  return out, pending, floor
end
function B.GearForAlts()
  local out = {}
  local g = ns.Alts and ns.Alts.Me and ns.Alts.Me(); local r = g and AzerothMentor5DB.alts and AzerothMentor5DB.alts[g]
  if not (r and r.gear) then return out end
  for id in pairs(r.gear) do
    local i = info(tonumber(id) or 0)
    if i and i.cid == 4 and B.Passable(i) and #out < 40 then local w = B.AltsForArmor(i); if #w > 0 then out[#out + 1] = { info = i, alts = w } end end
  end
  table.sort(out, function(a, b) return (a.info.q or 0) > (b.info.q or 0) end)
  while #out > 10 do table.remove(out) end
  return out
end

-- ---------- item tooltip: "your alt could use this" ----------
ns.Tips.Add("item", "bestfor", function(tt, data, out)
  if not (ns.Modules.IsOn("bestfor") and S.Get("bestfor", "tip")) or out.altShown then return end
  local link = data and data.link or data and data.hyperlink
  local id = tonumber(tostring(link or ""):match("item:(%d+)")); if not id then return end
  local i = info(id); if not (i and B.Passable(i)) then return end
  local list
  if i.cid == 1 and (i.sid == 0 or i.sid == nil) then
    local n = slotsOf(id); if not n then return end
    list = {}; for _, a in ipairs(alts()) do if a.bagSize and smallest(a.bagSize) < n then list[#list + 1] = a end end
  elseif i.cid == 4 then list = B.AltsForArmor(i) end
  if list and #list > 0 then ns.Tips.Line(out, namesOf(list, 2) .. " could use this" .. (i.bind == 2 and " (it binds when equipped)" or "") .. ".", nil, .6, .85, 1) end
end)

-- ---------- the window ----------
local win
-- what you can MAKE for your class: from the recipes Mentor has read (open each profession window once), the best food, potions, elixirs and bandages that your level can use
local MADE = { { 5, "Food", I .. "INV_Misc_Food_11" }, { 1, "Potion", I .. "INV_Potion_54" }, { 2, "Elixir or flask", I .. "INV_Potion_97" }, { 3, "Elixir or flask", I .. "INV_Potion_97" }, { 7, "Bandage", I .. "INV_Misc_Bandage_15" } }
local function missingText(r)
  local lack = {}
  for _, rg in ipairs(r.reagents or {}) do
    local h = A.ItemCount and A.ItemCount(rg[1]) or 0
    if h < rg[2] then local it = info(rg[1]); lack[#lack + 1] = ("%d %s"):format(rg[2] - h, it and it.name or ("item " .. rg[1])) end
  end
  return #lack > 0 and table.concat(lack, ", ") or nil
end
function B.MadeRows(class, level)
  local list, pending = {}, false
  if not (ns.Crafts and ns.Crafts.Recipes) and ns.Load then ns.Load("extras") end
  local C = ns.Crafts
  local rec = C and C.Recipes and C.Recipes() or {}
  list[#list + 1] = { a = ("The best you can make at level %d as a %s"):format(level, CLASSNAME[class] or tostring(class)), head = true }
  if #rec == 0 then list[#list + 1] = { a = "Open each of your profession windows once (Cooking, Alchemy, First Aid) so Mentor can read what you know." }; return list, false end
  local groups, order = {}, {}
  for _, m in ipairs(MADE) do
    local key = m[2]
    if not groups[key] then groups[key] = { label = key, icon = m[3], subs = {}, best = {} }; order[#order + 1] = key end
    groups[key].subs[m[1]] = true
  end
  for _, r in ipairs(rec) do
    local i = info(r.it)
    if not i then pending = true
    elseif tonumber(i.cid) == 0 or i.cid == "Consumable" then
      for _, key in ipairs(order) do
        local g = groups[key]
        if g.subs[tonumber(i.sid)] and i.minLevel <= level then g.best[#g.best + 1] = { r = r, i = i } end
      end
    end
  end
  local any = false
  for _, key in ipairs(order) do
    local g = groups[key]
    table.sort(g.best, function(x, y) if x.i.minLevel ~= y.i.minLevel then return x.i.minLevel > y.i.minLevel end return x.i.name < y.i.name end)
    for n = 1, math.min(3, #g.best) do
      local e = g.best[n]; any = true
      local lack = missingText(e.r)
      list[#list + 1] = { a = (n == 1 and (g.label .. ": ") or "      ") .. e.i.name, b = e.r.n > 0 and ("can make " .. e.r.n .. " now") or ("needs " .. (lack or "materials")), icon = e.i.tex or g.icon, link = e.i.link or ("item:" .. e.i.id),
        tip = { e.i.name, e.r.prof .. ": " .. e.r.name .. (e.i.minLevel > 0 and ("  (level " .. e.i.minLevel .. ")") or ""), e.r.n > 0 and ("You have the materials for " .. e.r.n .. ".") or ("Missing: " .. (lack or "materials")) } }
    end
  end
  if not any then list[#list + 1] = { a = pending and "Loading item information from the game..." or "None of the recipes you know make food, potions, elixirs or bandages that fit your level yet." } end
  return list, pending
end
function B.Rows(tab)
  local class, level = classKey(); local list = {}
  local pending = false
  if tab == "supplies" then
    list[#list + 1] = { a = ("The best of each you can use at level %d as a %s"):format(level, CLASSNAME[class] or tostring(class)), head = true }
    for _, k in ipairs(KINDS) do
      if not k.who or (class and k.who[class]) then
        local best = B.BestOf(k.list, level)
        if best and best.info then
          local i = best.info; local al = B.AltsFor(k, best.req)
          list[#list + 1] = { a = k.label .. ": " .. i.name, b = B.BindText(i) .. (#al > 0 and ("  +" .. #al .. " alt" .. (#al == 1 and "" or "s")) or ""), icon = i.tex or k.icon, link = i.link or ("item:" .. i.id),
            tip = { i.name, k.where, B.BindText(i) .. (B.Passable(i) and ": you can hand it to your other characters." or ": it stays with this character."), #al > 0 and ("Other characters that could use it: " .. namesOf(al, 4) .. ".") or nil } }
        else pending = true end
      end
    end
  elseif tab == "made" then
    local ml, mp = B.MadeRows(class, level); list = ml; pending = mp
  elseif tab == "bags" then
    local bl, bp, floor = B.BagList(); pending = bp
    if #bl == 0 then list[#list + 1] = { a = bp and "Loading bag information from the game..." or ("Nothing bigger than your smallest bag (%d slots) in Mentor's list."):format(floor), head = true } end
    for _, b in ipairs(bl) do
      local al = {}
      for _, a in ipairs(alts()) do if a.bagSize and smallest(a.bagSize) < b.slots then al[#al + 1] = a end end
      list[#list + 1] = { a = ("%s (%d slots)"):format(b.info.name, b.slots), b = B.BindText(b.info), icon = b.info.tex, link = b.info.link or ("item:" .. b.info.id),
        tip = { b.info.name, b.where, #al > 0 and ("Smaller bags on: " .. namesOf(al, 4) .. ".") or nil } }
    end
  else
    local gl = B.GearForAlts()
    list[#list + 1] = { a = "Armor you carry that an alt could wear (they could wear it, not necessarily an upgrade)", head = true }
    for _, e in ipairs(gl) do list[#list + 1] = { a = e.info.name, b = e.alts[1].name .. (#e.alts > 1 and (" +" .. (#e.alts - 1)) or ""), icon = e.info.tex, link = e.info.link, tip = { e.info.name, "Who could wear it: " .. namesOf(e.alts, 5) .. (e.info.bind == 2 and ". It binds when equipped, so hand it over before anyone wears it." or ".") } } end
    if #gl == 0 then list[#list + 1] = { a = "Nothing right now. Log in on your other characters once so Mentor knows their class, level and bags." } end
  end
  if pending and not B.retry then B.retry = true; ns.Sched.After(2, function() B.retry = nil; if win and win:IsShown() then B.Paint() end end) end
  return list
end
local TABNAME = { supplies = "Consumables", made = "Craftable", bags = "Bags", alts = "Alts could wear" }
function B.Paint()
  if not win then return end
  local list = B.Rows(win.tab or "supplies")
  -- 5.0.782: a banner: how many picks this tab holds
  local n, g = ns.LineWin.Count(list)
  ns.LineWin.Banner(win, { icon = "Interface\\Icons\\INV_Potion_54", a = n .. (n == 1 and " pick" or " picks"), b = TABNAME[win.tab or "supplies"] or "",
    chips = { { "Groups", tostring(g), { .45, .8, 1 }, { "Groups", "How many groups this tab is split into." } } }, tint = { .5, .85, .6 } })
  win:Set(list, 0)
end
function B.Open()
  if not ns.Modules.IsOn("bestfor") then return end
  if not win then
    win = ns.LineWin.New({ key = "bestfor", title = "Supplies", w = 580, rows = 13, aw = 300, headH = 100, empty = "Nothing to show.",
      tabs = { { "supplies", "Consumables" }, { "made", "Craftable" }, { "bags", "Bags" }, { "alts", "Alts could wear" } }, onTab = function(k) win.tab = k; B.Paint() end })
    win:HookScript("OnShow", B.Paint)
  end
  win:Show(); win:Raise(); B.Paint()
end
function B.Report()
  local class, level = classKey(); local n = #alts(); local sup = 0
  for _, k in ipairs(KINDS) do if not k.who or k.who[class] then local b = B.BestOf(k.list, level); if b then sup = sup + 1 end end end
  return ("Best for you | module %s | class %s level %d | consumables found %d of %d | other characters known %d (with bag sizes %d) | tooltip line %s"):format(ns.Modules.StatusText("bestfor"), tostring(class), level, sup, #KINDS, n, (function() local c = 0 for _, a in ipairs(alts()) do if a.bagSize then c = c + 1 end end return c end)(), tostring(S.Get("bestfor", "tip")))
end
function B.Preview() ns.Preview.Show("bestfor", "Supplies preview", function(p) p:Box(0, 0, 320, 66, .09, .09, .12, .96); p:Text(8, 6, "Drink: Refreshing Spring Water", 1, 1, 1); p:Text(8, 26, "Food: Tough Hunk of Bread   +2 alts", .9, .9, .9); p:Text(8, 44, "Healing potion: Lesser Healing Potion", .9, .9, .9) end) end
S.Define("bestfor", { { key = "tip", default = true, kind = "check", label = "Alt tip", tip = "Item tooltips: say which of my other characters could use an item. Adds a line to bag and armor tooltips naming the alts that could use it (a smaller bag, or the right armor type and level)." } })
ns.Mark("Extras/BestFor")

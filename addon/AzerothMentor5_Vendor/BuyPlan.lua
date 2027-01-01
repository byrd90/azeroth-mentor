-- BuyPlan: when a vendor opens, a card lists what is worth buying THERE for you right now: a bigger bag, ammo for your ranged weapon, food and drink for your level,
-- class reagents. It only suggests; it never buys. Nothing runs until a vendor opens. Card: right-click to snooze.
local ns = AzerothMentor5NS
local B = {}
ns.BuyPlan = B
local S, A = ns.Settings, ns.Api
local REAGENTS = {
  PALADIN = { { "Symbol of Divinity", 10 } }, SHAMAN = { { "Ankh", 5 } }, PRIEST = { { "Sacred Candle", 10 }, { "Holy Candle", 10 } },
  MAGE = { { "Rune of Teleportation", 4 }, { "Rune of Portals", 4 }, { "Arcane Powder", 10 } }, ROGUE = { { "Flash Powder", 10 } },
  DRUID = { { "Maple Seed", 4 }, { "Stranglethorn Seed", 4 } },
}
local MANA = { MAGE = 1, PRIEST = 1, WARLOCK = 1, DRUID = 1, SHAMAN = 1, PALADIN = 1, HUNTER = 1 }

local function merchantLines(i)
  local out = {}
  local TI = _G.C_TooltipInfo
  if TI and TI.GetMerchantItem then
    local d = A.Safe(TI.GetMerchantItem, i)
    if type(d) == "table" and type(d.lines) == "table" then for _, l in ipairs(d.lines) do if type(l.leftText) == "string" then out[#out + 1] = l.leftText end end end
  end
  return out
end
local function price(i)
  local MF = _G.C_MerchantFrame; local mi = MF and MF.GetItemInfo and A.Safe(MF.GetItemInfo, i)
  local p, q
  if type(mi) == "table" then p, q = mi.price, mi.stackCount
  elseif ns.Api.Old.GetMerchantItemInfo then local _, _, p2, q2 = A.Safe(ns.Api.Old.GetMerchantItemInfo, i); p, q = p2, q2 end
  return A.Num(p) or 0, math.max(1, A.Num(q) or 1)
end
local function smallestBag()
  local C, best = _G.C_Container
  for bag = 1, 4 do
    local n = A.Num(C and C.GetContainerNumSlots and A.Safe(C.GetContainerNumSlots, bag)) or 0
    if best == nil or n < best then best = n end
  end
  return best or 0
end
local function coins(c) return A.Money(c, "colour") end

-- the lines for the open vendor: { text, group }
function B.Build()
  local out = {}
  local p = ns.State.Player(); local class, level = p.classKey, p.level or 1
  local have = A.Num(A.Safe(_G.GetMoney)) or 0
  local num = A.Num(A.Safe(_G.GetMerchantNumItems)) or 0
  local bestBag, smallest = nil, smallestBag()
  local ammoWant
  if S.Get("vendor", "ammo") and class == "HUNTER" then
    local rl = A.Safe(_G.GetInventoryItemLink, "player", 18); local r = rl and A.ItemInfo(rl)
    local sub = r and r.sub; if type(sub) == "string" then ammoWant = (sub:find("Gun") and 3) or ((sub:find("Bow") or sub:find("Crossbow")) and 2) or nil end
  end
  local ammoHave, foodHave = 0, 0
  for _, rec in ipairs(ns.State.Items()) do
    local info = A.ItemInfo(rec.link)
    if info then
      if ammoWant and info.classID == 6 and info.subID == ammoWant then ammoHave = ammoHave + (rec.count or 1) end
      if info.classID == 0 and info.subID == 5 and info.minLevel >= level - 15 then foodHave = foodHave + (rec.count or 1) end
    end
  end
  local cand = {}
  local gearOn = S.Get("vendor", "gear") ~= false and ns.Modules.IsOn("gear") and ns.Modules.Load("gear") and ns.Gear and ns.Gear.Compare
  local gearList, gearWait = {}, false
  local minPct = tonumber(S.Get("vendor", "gearmin")) or 10
  for i = 1, math.min(num, 120) do
    local link = A.Safe(_G.GetMerchantItemLink, i)
    local r = type(link) == "string" and A.ItemInfo(link)
    if not r and gearOn and type(link) == "string" then gearWait = true end      -- item data still loading: look again once
    if r then
      local pr, q = price(i); local unit = pr / q
      if gearOn and (r.classID == 2 or r.classID == 4) and (r.minLevel or 0) <= level then      -- weapons and armour this vendor sells: an upgrade over what you wear (the same answer as the item tooltip)
        local ok, c = pcall(ns.Gear.Compare, link)
        if ok and type(c) == "table" then
          if c.kind == "pending" then gearWait = true
          elseif (c.kind == "upgrade" and not c.close and (c.pct or 0) >= minPct) or c.kind == "empty" then gearList[#gearList + 1] = { link = link, name = r.name, price = pr, pct = c.kind == "empty" and 1e9 or c.pct, empty = c.kind == "empty", c = c } end
        end
      end
      if S.Get("vendor", "bags") and r.classID == 1 then
        local slots
        for _, t in ipairs(merchantLines(i)) do local s = t:match("(%d+)%s+[Ss]lot"); if s then slots = tonumber(s); break end end
        if slots and slots > smallest and pr <= have * 0.6 and (not bestBag or slots > bestBag.slots) then bestBag = { name = r.name, slots = slots, price = pr } end
      elseif ammoWant and r.classID == 6 and r.subID == ammoWant and r.minLevel <= level and (not cand.ammo or r.minLevel > cand.ammo.minL) then cand.ammo = { name = r.name, minL = r.minLevel, unit = unit }
      elseif S.Get("vendor", "food") and r.classID == 0 and r.subID == 5 and r.minLevel <= level and r.minLevel >= level - 15 then
        local txt = table.concat(merchantLines(i), " "):lower()
        local key = txt:find("mana", 1, true) and "drink" or (txt:find("health", 1, true) and "food" or nil)
        if key and (not cand[key] or r.minLevel > cand[key].minL) then cand[key] = { name = r.name, minL = r.minLevel, unit = unit } end
      end
      if S.Get("vendor", "reagents") and REAGENTS[class] then
        for _, rg in ipairs(REAGENTS[class]) do
          if r.name == rg[1] then
            local n = A.ItemCount(link)
            if n < rg[2] then out[#out + 1] = { group = "reagent", text = ("%s: you have %d. Buy %d (%s each)."):format(r.name, n, rg[2] - n, coins(math.floor(unit))) } end
          end
        end
      end
    end
  end
  if gearWait and not B.retried then B.retried = true; ns.Sched.After(1.5, function() B.Show() end) end
  table.sort(gearList, function(a, b) if a.pct ~= b.pct then return a.pct > b.pct end return a.price < b.price end)
  for k = 1, math.min(#gearList, tonumber(S.Get("vendor", "gearmax")) or 4) do
    local e = gearList[k]
    local why = e.c and ns.Gear.Why and ns.Gear.Why(e.link, e.c)
    local afford = e.price <= have
    local gt = ns.Gear.Text and ns.Gear.Text(e.c)
    out[#out + 1] = { group = "gear", tipt = { e.name, gt or "Better than what you wear.", "Hover the item in the vendor window to see it in full." }, text = ("Gear: %s %s for %s%s%s"):format(e.link, e.empty and "fills an empty slot" or ("|cff60d060+" .. math.floor(e.pct + .5) .. "%|r"), coins(e.price), afford and "" or " |cffff8060(save up)|r", why and ("  " .. why) or "") }
  end
  if bestBag then out[#out + 1] = { group = "bag", text = ("Bag: %s has %d slots (your smallest has %d). %s"):format(bestBag.name, bestBag.slots, smallest, coins(bestBag.price)) } end
  if cand.ammo and ammoHave < 400 then out[#out + 1] = { group = "ammo", text = ("Ammo: you have %d. %s (%s each)."):format(ammoHave, cand.ammo.name, coins(math.floor(cand.ammo.unit))) } end
  if cand.drink and MANA[class] and foodHave < 20 then out[#out + 1] = { group = "food", text = ("Drink: %s (%s each). You carry %d food and drink."):format(cand.drink.name, coins(math.floor(cand.drink.unit)), foodHave) } end
  if cand.food and foodHave < 20 then out[#out + 1] = { group = "food", text = ("Food: %s (%s each). You carry %d food and drink."):format(cand.food.name, coins(math.floor(cand.food.unit)), foodHave) } end
  return out
end

local function atVendor() local mf = _G.MerchantFrame; return mf and mf.IsShown and mf:IsShown() == true end
function B.Sample()      -- the card away from a vendor: made-up lines, so the button always shows something
  local rows = { { type = "food", text = "Drink: Refreshing Spring Water (1s each). You carry 4 food and drink." }, { type = "bag", text = "Bag: Small Brown Pouch has 6 slots (your smallest has 4). 3s" }, { type = "gear", text = "Gear: a better chest piece than the one you wear, for 40s." } }
  ns.Dock.Show("buyplan", { title = "Shopping (sample)", icon = "Interface\\Icons\\INV_Misc_Coin_01", w = 340, rows = rows,
    tip = "A sample. At a vendor this card shows what is worth buying there for you right now. Mentor only suggests; it never buys anything.",
    lineTypes = { { key = "bag", label = "Bigger bag" }, { key = "ammo", label = "Ammo" }, { key = "food", label = "Food and drink" }, { key = "reagent", label = "Reagents" }, { key = "gear", label = "Gear" } } })
end
function B.Show(manual)
  if manual and not atVendor() then return B.Sample() end
  if not (ns.Modules.IsOn("vendor") and S.Get("vendor", "card")) or ns.Api.InCombat() then return end
  local ok, lines = pcall(B.Build)
  if not ok or #lines == 0 then
    if manual then ns.Dock.Show("buyplan", { title = "Shopping", icon = "Interface\\Icons\\INV_Misc_Coin_01", w = 340, rows = { { type = "food", text = "Nothing here is worth buying for you right now." } }, tip = "Mentor only suggests; it never buys anything." }); return 0 end
    ns.Dock.Hide("buyplan"); return #(ok and lines or {})
  end
  B.retried = nil
  local rows = {}; for i, l in ipairs(lines) do rows[i] = { type = l.group, text = l.text, tip = l.tipt } end
  ns.Dock.Show("buyplan", { title = "Shopping", icon = "Interface\\Icons\\INV_Misc_Coin_01", w = 340, rows = rows,
    tip = "What is worth buying at this vendor for you right now. Mentor only suggests; it never buys anything.",
    lineTypes = { { key = "bag", label = "Bigger bag" }, { key = "ammo", label = "Ammo" }, { key = "food", label = "Food and drink" }, { key = "reagent", label = "Reagents" }, { key = "gear", label = "Gear" } } })
  return #lines
end
function B.OnEvent(e)
  if e == "MERCHANT_SHOW" then ns.Sched.After(0.5, B.Show) elseif e == "MERCHANT_CLOSED" then ns.Dock.Hide("buyplan") end
end
S.Define("vendor", {
  { key = "card", default = true, kind = "check", label = "Shopping card", tip = "Shopping card at vendors. A card with what is worth buying here. It only suggests. Right-click to snooze.", tab = "Shopping" },
  { key = "bags", default = true, kind = "check", label = "Bigger bags", tip = "A bag with more slots than your smallest one, if you can afford it.", tab = "Shopping" },
  { key = "ammo", default = true, kind = "check", label = "Ammo (hunters)", tip = "Arrows or bullets for your ranged weapon when you carry fewer than 400.", tab = "Shopping" },
  { key = "food", default = true, kind = "check", label = "Food and drink", tip = "The best food and drink your level can use when you carry fewer than 20.", tab = "Shopping" },
  { key = "gear", default = true, kind = "check", label = "Gear upgrades", tip = "Weapons and armour this vendor sells that beat what you wear (the same comparison as the item tooltip), best first, with the price and whether you can afford it. Needs the Gear upgrades module.", tab = "Shopping" },
  { key = "gearmin", default = 10, kind = "slider", min = 5, max = 40, step = 5, label = "Gear: at least (%)", tip = "How much better than what you wear an item must be to be listed. An empty slot is always listed.", tab = "Shopping" },
  { key = "gearmax", default = 4, kind = "slider", min = 1, max = 8, step = 1, label = "Gear: most lines", tip = "How many gear lines the card shows.", tab = "Shopping" },
  { key = "reagents", default = true, kind = "check", label = "Class reagents", tip = "Candles, symbols, ankhs, runes when you are running low.", tab = "Shopping" },
})
ns.Mark("Vendor/BuyPlan")
AzerothMentor5NS.disk = "5.0.812"      -- the version of these files (Core/Lazy.lua: Disk)

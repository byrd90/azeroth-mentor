-- LootWin (ported from the 4.6 LootWin): the left-behind loot pop-up. A snapshot of every loot slot when the loot window opens, LOOT_SLOT_CLEARED marks what you took,
-- LOOT_CLOSED turns the rest into "left behind" rows with the reason (bags full, can't carry more, not picked up). A left-behind quest item goes to the top with a gold tag.
-- The same item from several corpses becomes one row with the counts added up; the corpse names and zone are in its tooltip. Click a row to remove it.
-- Choices: what it shows (only what you left, only quest items, plus the loot you just took, plus your loot history) and when it pops up (when you leave something,
-- when you leave a quest item, every time you loot, never), "only the latest kills", and an optional close timer. Mentor only shows things: it never loots, deletes, sells or whispers for you.
-- The extra events (slots cleared, loot closed, bag errors, new fight, zone change) are listened to only while a loot window is open or something is left behind.
local ns = AzerothMentor5NS
local Lw = {}
ns.LootWin = Lw
local S, A = ns.Settings, ns.Api
local function opt(k) return S.Get("loot", k) end
local ICON = "Interface\\Icons\\INV_Misc_Bag_07"
local EXPIRE, MAXLEFT = 300, 30          -- seconds: about when a corpse despawns; rows kept
local function now() return A.Now() end
local function str(v) return type(v) == "string" and v ~= "" and not A.IsSecret(v) end
local function P(f, ...) return A.Safe(f, ...) end

local open                -- the loot window that is open now: { slots = {[i] = snap}, full, maxed, guids, money0, got, split }
local left = {}           -- left-behind rows
local lastLoot = { items = {}, at = 0 }   -- what you took from the most recent loot window
local trip, lootedSince = 0, false
local lastClose
local win, autoShown, holdUntil, closeToken, closeAt, closeTotal = nil, false, 0, 0, 0, 10
local kept = false   -- the window is staying open after the loot window closed
-- 5.0.512 "Until I change zone": everything you loot in this zone collects in one growing list, the card stays open for it, and a zone change clears it and closes the card
local zoneItems = {}
local function zoneOn() return opt("zoneStay") == true end
local zoneClear
Lw.left = left

-- ---------- reading the loot slots ----------
local function itemIdOf(link) return type(link) == "string" and tonumber(link:match("item:(%d+)")) or nil end
local function classOf(id)
  if not id then return nil end
  local fn = (_G.C_Item and C_Item.GetItemInfoInstant) or ns.Api.Old.GetItemInfoInstant; if not fn then return nil end
  local _, _, _, _, _, classID = P(fn, id); return tonumber(classID)
end
local function readSlot(i)
  if _G.LootSlotHasItem and P(_G.LootSlotHasItem, i) == false then return nil end
  -- Forever and Retail give 10 values (isQuestItem, questID, isActive, isCoin); Era may give only the first 6
  local tex, name, qty, currencyID, quality, locked, isQuestItem, questID, isActive, isCoin = P(_G.GetLootSlotInfo, i)
  if not (tex or name) then return nil end
  local st = _G.GetLootSlotType and tonumber((P(_G.GetLootSlotType, i)))
  local money = isCoin == true or st == 2
  local link = (not money) and _G.GetLootSlotLink and P(_G.GetLootSlotLink, i) or nil
  link = type(link) == "string" and link or nil
  local guid = _G.GetLootSourceInfo and P(_G.GetLootSourceInfo, i)
  return { slot = i, icon = tex, name = str(name) and name or nil, qty = tonumber(qty) or 1, currencyID = currencyID, quality = tonumber(quality), locked = locked == true,
    isQuestItem = isQuestItem == true, questID = tonumber(questID), money = money, currency = (currencyID ~= nil) or st == 3, link = link, id = itemIdOf(link), guid = str(guid) and guid or nil }
end
local function snapshot()
  if not (_G.GetNumLootItems and _G.GetLootSlotInfo) then return end
  local n = tonumber((P(_G.GetNumLootItems))) or 0; if n <= 0 then return end
  if not open then open = { slots = {}, guids = {}, money0 = _G.GetMoney and tonumber((P(_G.GetMoney))) or nil, got = 0 } end
  for i = 1, n do
    if not (open.slots[i] and open.slots[i].taken) then
      local s = readSlot(i)
      if s then open.slots[i] = s; if s.guid then open.guids[s.guid] = true end end
    end
  end
  -- you came back to the same corpse: its old "left behind" rows are read again when this loot closes
  for k = #left, 1, -1 do local e = left[k]; if e.guid and open.guids[e.guid] then table.remove(left, k) end end
end

-- ---------- the Items card: what is in the loot window right now, and take it from here ----------
local iwin
local function itemsOn() return opt("items") == true end
local function stayOn() return opt("items") == true and opt("stay") ~= false end   -- the window is only closed by its timer or by you, never because nothing is left behind
local function takeSlot(i)
  if _G.LootSlot then local ok, e = pcall(_G.LootSlot, i); if not ok then ns.Err("lootwin take", e) end end
  -- the game decides: a full bag refuses the item and the slot stays. A moment later, a slot that is still there with no free bag space is shown as "Inventory full" (never as looted)
  ns.Sched.After(.4, function() if open and open.slots[i] and not open.slots[i].taken and Lw.FreeSlots() == 0 then open.full = true; if Lw.Shown() then Lw.Refresh() end end end)
end
-- when full: the cheapest thing in the bags that can go (never quest items, rare or better, or upgrades). Click once to arm, click again within a few seconds to delete it.
local armed
local function cheapest()
  if not (ns.Load and ns.Load("helpers") and ns.Supply and ns.Supply.Clear) then return nil end
  local ok, _, list = pcall(ns.Supply.Clear); if ok and type(list) == "table" then return list[1] end
end
local function deleteIt(c)
  local C = _G.C_Container
  local cur = C and C.GetContainerItemLink and P(C.GetContainerItemLink, c.bag, c.slot) or (_G.GetContainerItemLink and P(_G.GetContainerItemLink, c.bag, c.slot))
  if cur ~= c.link then return false end       -- the slot changed since the row was drawn
  local pick = (C and C.PickupContainerItem) or _G.PickupContainerItem
  if not (pick and _G.DeleteCursorItem) then return false end
  if _G.ClearCursor then pcall(_G.ClearCursor) end
  pcall(pick, c.bag, c.slot); pcall(_G.DeleteCursorItem)
  return true
end
local function bagFull() return open ~= nil and (open.full == true or Lw.FreeSlots() == 0) end
-- ---------- one-word notes and the hover tip (stats, and what you gain or lose if you replace what you wear) ----------
local NOTE = { upgrade = { "Upgrade", "55ee55" }, empty = { "Upgrade", "55ee55" }, equal = { "Same", "e6d980" }, downgrade = { "Worse", "ff7766" }, later = { "Later", "f2cc4d" }, cant = { "Can't use", "ff7766" } }
local STATFALL = { STR = "Strength", AGI = "Agility", STA = "Stamina", INT = "Intellect", SPI = "Spirit", ARMOR = "Armor" }
local function gearOf()
  if opt("note") == false and opt("tipcmp") == false then return nil end
  local G = ns.Gear
  if not G and ns.Load then pcall(ns.Load, "items"); G = ns.Gear end
  return G
end
local function judge(link)
  local G = gearOf(); if not (G and G.Compare and type(link) == "string") then return nil end
  local ok, c = pcall(G.Compare, link)
  return (ok and type(c) == "table" and c.kind ~= "pending") and c or nil
end
local slotsMemo = {}
local function bagSlots(link)   -- "10 slot" for a bag: the slot count is on its tooltip line ("10 Slot Bag")
  if type(link) ~= "string" then return nil end
  local v = slotsMemo[link]; if v ~= nil then return v or nil end
  local n
  local cls = _G.C_Item and _G.C_Item.GetItemInfoInstant and select(6, pcall(_G.C_Item.GetItemInfoInstant, link))
  if cls == 1 or cls == nil then
    local T = _G.C_TooltipInfo
    local d = T and T.GetHyperlink and select(2, pcall(T.GetHyperlink, link))
    if type(d) == "table" and type(d.lines) == "table" then
      for _, l in ipairs(d.lines) do local m = type(l.leftText) == "string" and l.leftText:match("^(%d+) Slot"); if m then n = tonumber(m); break end end
    end
  end
  slotsMemo[link] = n or false
  return n
end
local function noteOf(s, c, q)
  if s.money then return nil end
  if q then return "Quest", "ffd100" end
  local bs = bagSlots(s.link); if bs then return bs .. " slot", "6fd0ff" end
  if c then
    if c.kind == "upgrade" and c.close then return "Close call", "ffb359" end
    local n = NOTE[c.kind]; if n then return n[1], n[2] end
  end
  if (tonumber(s.quality) or 1) == 0 then return "Junk", "9d9d9d" end
end
-- one word about an item (Upgrade, Junk, 6 slot, Quest...), for the Last loot card
function Lw.Note(link)
  if type(link) ~= "string" then return nil end
  local q = _G.C_Item and _G.C_Item.GetItemQualityByID and select(2, pcall(_G.C_Item.GetItemQualityByID, link))
  local ok, c = pcall(judge, link)
  return noteOf({ money = false, quality = type(q) == "number" and q or nil, link = link }, ok and c or nil, nil)
end
local function nm(v) v = tonumber(v) or 0; if math.abs(v - math.floor(v + .5)) < .05 then return tostring(math.floor(v + .5)) end return ("%.1f"):format(v) end
local function statLabel(k) local G = ns.Gear; local t = G and G.STATLABEL; return (t and t[k]) or STATFALL[k] or k end
local function nameOf(link) return type(link) == "string" and link:match("%[(.-)%]") or nil end
-- lines: the item, its stats ("+20 Stamina, +10 Intellect"), and the change if it replaces what you wear
local function tipFor(title, link, c, extra)
  local lines = { title }
  local G = ns.Gear
  local st = (G and G.Read and type(link) == "string") and G.Read(link) or nil
  if type(st) == "table" then
    local ks = {}; for k, v in pairs(st) do if type(v) == "number" and v ~= 0 then ks[#ks + 1] = k end end
    table.sort(ks, function(a, b) if st[a] ~= st[b] then return st[a] > st[b] end return a < b end)
    local o = {}; for i = 1, math.min(6, #ks) do o[i] = ("+%s %s"):format(nm(st[ks[i]]), statLabel(ks[i])) end
    if #o > 0 then lines[#lines + 1] = table.concat(o, ", ") end
  end
  if c and opt("tipcmp") ~= false then
    if c.kind == "empty" then lines[#lines + 1] = "If you equip it: it fills an empty slot."
    elseif c.vsLink and G and G.Read then
      local old = G.Read(c.vsLink); local old2 = c.vsLink2 and G.Read(c.vsLink2) or nil
      if type(old) == "table" then
        local tot = {}; for k, v in pairs(old) do if type(v) == "number" then tot[k] = v end end
        if type(old2) == "table" then for k, v in pairs(old2) do if type(v) == "number" then tot[k] = (tot[k] or 0) + v end end end
        local nw = type(st) == "table" and st or {}
        local seen, ks = {}, {}
        for k, v in pairs(nw) do if type(v) == "number" and not seen[k] then seen[k] = true; ks[#ks + 1] = k end end
        for k in pairs(tot) do if not seen[k] then seen[k] = true; ks[#ks + 1] = k end end
        local d = {}
        for _, k in ipairs(ks) do local x = (nw[k] or 0) - (tot[k] or 0); if math.abs(x) >= .05 then d[#d + 1] = { k = k, x = x } end end
        table.sort(d, function(a, b) return math.abs(a.x) > math.abs(b.x) end)
        local o = {}
        for i = 1, math.min(5, #d) do o[i] = (d[i].x > 0 and "|cff55ee55+" or "|cffff6655") .. nm(d[i].x) .. "|r " .. statLabel(d[i].k) end
        lines[#lines + 1] = ("If you replace %s: %s"):format(nameOf(c.vsLink) or "what you wear", #o > 0 and table.concat(o, ", ") or "no change in stats")
      end
    end
  end
  if extra then lines[#lines + 1] = extra end
  return lines
end
-- what a vendor pays for the stack, as "2g 1c" (nothing for items that cannot be sold)
function Lw.VendorValue(link, qty)
  if type(link) ~= "string" then return nil end
  local fn = (_G.C_Item and _G.C_Item.GetItemInfo) or ns.Api.Old.GetItemInfo; if not fn then return nil end
  local ok, a, b, c, d, e, f, g, h, i, j, price = pcall(fn, link)
  if not ok then return nil end
  if type(a) == "table" then price = a.sellPrice end
  price = tonumber(price) or 0
  if price <= 0 then return nil end
  local total = price * math.max(1, tonumber(qty) or 1)
  local gold, silver, copper = math.floor(total / 10000), math.floor(total / 100) % 100, total % 100
  local o = {}
  if gold > 0 then o[#o + 1] = "|cffffd100" .. gold .. "g|r" end
  if silver > 0 then o[#o + 1] = "|cffc7c7cf" .. silver .. "s|r" end
  if copper > 0 or #o == 0 then o[#o + 1] = "|cffeda55f" .. copper .. "c|r" end
  return table.concat(o, " ")
end
local function liveRows()
  local L = {}
  if not open then return L end
  local list = {}
  for _, s in pairs(open.slots) do if not s.taken and not s.locked then list[#list + 1] = s end end
  table.sort(list, function(a, b) return (a.slot or 0) < (b.slot or 0) end)
  for _, s in ipairs(list) do
    local text
    if s.money then text = tostring(s.name or "Coins"):gsub("%s*\n%s*", " ") else text = s.link and (s.link:gsub("|H.-|h(%[.-%])|h", "%1")) or s.name or "Item" end
    local q = (not s.money) and Lw.QuestOf and Lw.QuestOf(s) or false
    local qty = (not s.money and (s.qty or 1) > 1) and ("  x" .. s.qty) or ""
    local slot = s.slot
    local c = (not s.money) and s.link and judge(s.link) or nil
    local word, hex = nil, nil
    if opt("note") ~= false then word, hex = noteOf(s, c, q) end
    local row = { a = text .. qty .. ((q and not word) and "  |cffffd100Quest item|r" or ""), b = (function() local parts = {}; if word then parts[#parts + 1] = "|cff" .. hex .. word .. "|r" end; local vv = (opt("value") ~= false) and (not s.money) and Lw.VendorValue(s.link, s.qty); if vv then parts[#parts + 1] = vv end; if #parts == 0 then return "|cff80e680click to loot|r" end return table.concat(parts, "  ") end)(), icon = s.icon or "Interface\\Icons\\INV_Misc_QuestionMark", link = (not s.money) and s.link or nil,
      tip = { "Click this row to loot it." }, click = function() takeSlot(slot) end }
    if row.link then row.short = true; row.tip = tipFor(row.link, row.link, c, "|cff9a9a9aClick to loot. Hold Shift for the full tooltip.|r") end
    L[#L + 1] = row
  end
  return L
end
function Lw.LootAll()
  if not open then return end
  local n = (_G.GetNumLootItems and tonumber((P(_G.GetNumLootItems)))) or 0
  for i = n, 1, -1 do local s = open.slots[i]; if s and not s.taken and not s.locked then takeSlot(i) end end
end
function Lw.ItemsRefresh()
  if not itemsOn() then if iwin and iwin:IsShown() then iwin:Hide() end return end
  if opt("combine") ~= false then   -- the same window as the left-behind list
    if iwin and iwin:IsShown() then iwin:Hide() end
    if open and not (win and win:IsShown()) then autoShown = true; Lw.Show(true) else Lw.Refresh() end
    return
  end
  local rows = liveRows()
  if open and #rows > 0 then
    if not iwin then iwin = ns.LineWin.New({ key = "lootitems", compact = true, title = "Items", w = 340, rows = 8, grow = 2, aw = 210, empty = "Nothing to loot.", foot = { { "Loot all", function() Lw.LootAll() end } } }) end
    iwin:Set(rows, 0); iwin:Show(); iwin:Raise()
  elseif iwin and iwin:IsShown() then iwin:Hide() end
end

-- ---------- is it for a quest? ----------
local function onQuest(qid)
  qid = tonumber(qid); if not qid then return false end
  local QL = _G.C_QuestLog
  if QL and QL.IsOnQuest then return P(QL.IsOnQuest, qid) == true end
  if QL and QL.GetLogIndexForQuestID then return (tonumber((P(QL.GetLogIndexForQuestID, qid))) or 0) > 0 end
  return false
end
function Lw.QuestOf(s)
  if s.isQuestItem or (s.questID and s.questID > 0) then return true, s.questID end   -- the game says so
  if s.money or s.currency then return false end
  if classOf(s.id) == 12 then return true end                                          -- a Quest-type item
  if s.id and ns.DG then                                                               -- Mentor's quest item list (Forever)
    local ok, Q = pcall(ns.DG, "QUESTS")
    local refs = ok and type(Q) == "table" and type(Q.i) == "table" and Q.i[s.id]
    if type(refs) == "table" then for _, r in ipairs(refs) do if type(r) == "table" and (r[2] == "t" or r[2] == "r") and onQuest(r[1]) then return true, r[1] end end end
  end
  if ns.QuestBuy and ns.QuestBuy.Wanted and s.name then                                -- your quest log still asks for it
    local ok, w = pcall(ns.QuestBuy.Wanted); if ok and type(w) == "table" and w[s.name] then return true end
  end
  return false
end

-- free slots in normal bags only (a quiver or soul bag with room does not help a cloth drop)
function Lw.FreeSlots()
  local fn = (_G.C_Container and C_Container.GetContainerNumFreeSlots) or _G.GetContainerNumFreeSlots; if not fn then return nil end
  local free, any = 0, false
  for b = 0, (tonumber(_G.NUM_TOTAL_EQUIPPED_BAG_SLOTS) or 4) do local n, kind = P(fn, b); n = tonumber(n); if n then any = true; if (tonumber(kind) or 0) == 0 then free = free + n end end end
  return any and free or nil
end
local function zoneText()
  local z = _G.GetRealZoneText and P(_G.GetRealZoneText); local sz = _G.GetSubZoneText and P(_G.GetSubZoneText)
  z = str(z) and z or nil; sz = str(sz) and sz or nil
  if z and sz and sz ~= z then return sz .. ", " .. z end
  return z or sz
end
local function copperOf(text, qty)
  if type(text) ~= "string" then return tonumber(qty) or 0 end
  local function w(g, d) return type(g) == "string" and g or d end
  local g = tonumber(text:match("(%d+)%s*" .. w(_G.GOLD, "Gold"))) or 0
  local si = tonumber(text:match("(%d+)%s*" .. w(_G.SILVER, "Silver"))) or 0
  local c = tonumber(text:match("(%d+)%s*" .. w(_G.COPPER, "Copper"))) or 0
  local t = g * 10000 + si * 100 + c
  if t == 0 then t = tonumber(qty) or 0 end
  return t
end

-- ---------- the list ----------
local function prune() local t, ch = now(), false; for k = #left, 1, -1 do if t - (left[k].at or 0) > EXPIRE then table.remove(left, k); ch = true end end return ch end
local function sortLeft() table.sort(left, function(a, b) if (a.quest and true or false) ~= (b.quest and true or false) then return a.quest and true or false end return (a.at or 0) > (b.at or 0) end) end
function Lw.QuestLeft() for _, e in ipairs(left) do if e.quest and not e.owned then return true end end return false end   -- 5.0.512: a quest item you already carry (Unique, can't carry more) is still listed as left behind, but it never blinks, never holds the card open and never says "quest item left!"
local function showMode() local m = opt("show"); return (m == "quest" or m == "last" or m == "all") and m or "left" end
local function whenMode() local m = opt("when"); return (m == "quest" or m == "always" or m == "never") and m or "left" end
local function questOnly() return showMode() == "quest" or whenMode() == "quest" end
local function relevantLeft() if not questOnly() then return #left end local n = 0; for _, e in ipairs(left) do if e.quest then n = n + 1 end end return n end

-- a "trip" is the kills you loot together. A new fight that starts after you looted begins the next trip; by default the left-behind rows of earlier trips drop off
local function newFight()
  if not lootedSince then return end
  lootedSince = false; trip = trip + 1
  if opt("trip") ~= false then
    local ch = false
    for k = #left, 1, -1 do if (left[k].trip or 0) < trip then table.remove(left, k); ch = true end end
    if ch then Lw.Refresh() end
  end
end
local listening
local function listen(on)
  if on == listening then return end
  listening = on
  if on then
    ns.Ev.On("PLAYER_REGEN_DISABLED", "lootwin", newFight)
    ns.Ev.On("ZONE_CHANGED_NEW_AREA", "lootwin", function() if #left > 0 then Lw.Clear() end end)       -- the corpses are far away now
  else ns.Ev.Off("PLAYER_REGEN_DISABLED", "lootwin"); ns.Ev.Off("ZONE_CHANGED_NEW_AREA", "lootwin") end
end

-- merge rows: the same item from several corpses becomes one row with the counts added up; all coins become one "Coins" row; quest items stay on top
local REASON_RANK = { ["Bags full"] = 1, ["Can't carry more"] = 2, ["Not picked up"] = 3 }
local function whereText(e) local t = {}; if e.src then t[#t + 1] = e.src end; if e.zone then t[#t + 1] = e.zone end; local okc, r = pcall(table.concat, t, ", "); return okc and r or "" end
function Lw.Merge(list)
  local out, by = {}, {}
  for _, e in ipairs(list or {}) do
    local key = (e.kind == "gold") and "coins" or (e.id and ("i" .. e.id)) or ("n" .. tostring(e.name))
    local g = by[key]
    if not g then g = { key = key, kind = e.kind, id = e.id, link = e.link, name = e.name, icon = e.icon, color = e.color, quality = e.quality, qty = 0, copper = 0, members = {}, srcs = {}, srcSeen = {}, at = e.at or e.t or 0 }; by[key] = g; out[#out + 1] = g end
    g.members[#g.members + 1] = e
    if e.kind == "gold" then g.copper = g.copper + (tonumber(e.copper) or 0) else g.qty = g.qty + (tonumber(e.qty) or 1) end
    if e.quest then g.quest = true end
    if e.reason and (not g.reason or (REASON_RANK[e.reason] or 9) < (REASON_RANK[g.reason] or 9)) then g.reason = e.reason end
    local w = whereText(e); if w ~= "" and not g.srcSeen[w] then g.srcSeen[w] = true; g.srcs[#g.srcs + 1] = w end
    if (e.at or e.t or 0) > g.at then g.at = e.at or e.t end
  end
  table.sort(out, function(a, b)
    if (a.quest and true or false) ~= (b.quest and true or false) then return a.quest and true or false end
    if (a.kind == "gold") ~= (b.kind == "gold") then return b.kind == "gold" end   -- coins last
    return (a.at or 0) > (b.at or 0)
  end)
  return out
end
-- 5.0.675: the coin line looks like the money you got: a gold, silver or copper coin and the word in that metal's colour
local function metal(c) c = tonumber(c) or 0; if c >= 10000 then return "ffd100", "Interface\\Icons\\INV_Misc_Coin_01" elseif c >= 100 then return "c7c7cf", "Interface\\Icons\\INV_Misc_Coin_03" end return "eda55f", "Interface\\Icons\\INV_Misc_Coin_05" end
local function coinIcon(c)
  local f = (_G.C_CurrencyInfo and _G.C_CurrencyInfo.GetCoinIcon) or _G.GetCoinIcon      -- the game's own picture for this much money
  local t = f and A.Safe(f, math.floor(tonumber(c) or 0)); if t and t ~= 0 and t ~= "" then return t end
  local _, ic = metal(c); return ic
end
Lw.CoinIcon, Lw.CoinColour = coinIcon, function(c) return (metal(c)) end
local function groupText(g)
  if g.kind == "gold" then return "|cff" .. metal(g.copper) .. "Coins:|r " .. A.Money(g.copper, "colour") end
  local nm = g.link or (g.color and ("|c" .. g.color .. tostring(g.name) .. "|r") or tostring(g.name))
  if (g.qty or 1) > 1 then nm = nm .. " x" .. g.qty end
  return nm
end
function Lw.Clear(k)
  if type(k) == "table" and k.members then
    local drop = {}; for _, e in ipairs(k.members) do drop[e] = true end
    for i = #left, 1, -1 do if drop[left[i]] then table.remove(left, i) end end
  else for i = #left, 1, -1 do left[i] = nil end end
  if #left == 0 then listen(false) end
  Lw.Refresh()
end
function Lw.ClearShown()
  if kept or (zoneOn() and #zoneItems > 0) then   -- the window stayed open after looting: Clear empties the Just looted list too, and closes the window
    lastLoot.items = {}; for i = #zoneItems, 1, -1 do zoneItems[i] = nil end
    if showMode() == "quest" then for i = #left, 1, -1 do if left[i].quest then table.remove(left, i) end end else for i = #left, 1, -1 do left[i] = nil end end
    if #left == 0 then listen(false) end
    return Lw.Hide()
  end
  if showMode() ~= "quest" then return Lw.Clear() end
  for i = #left, 1, -1 do if left[i].quest then table.remove(left, i) end end
  if #left == 0 then listen(false) end
  Lw.Refresh()
end

-- ---------- closing a loot window ----------
local function closeLoot()
  local o = open; open = nil
  if not o then return end
  -- coins: in a party they are split, so nothing is "left behind". Any money you received while the window was open means they were taken.
  local m1 = _G.GetMoney and tonumber((P(_G.GetMoney))) or nil
  local rise = (o.money0 and m1 and m1 > o.money0) and (m1 - o.money0) or 0
  local gotCoin = math.max(o.got or 0, rise)
  local coinTook = false
  local reasonFull = o.full or Lw.FreeSlots() == 0
  local src = ns.LootCard and ns.LootCard.Source and ns.LootCard.Source() or nil
  local zone = zoneText()
  local added, questAdded = 0, false
  local took = {}
  for _, s in pairs(o.slots) do
    local color = s.link and s.link:match("|c(%x%x%x%x%x%x%x%x)") or nil
    if s.money and (s.taken or gotCoin > 0 or o.split) then
      if not coinTook then
        coinTook = true
        local c = (gotCoin > 0) and gotCoin or copperOf(s.name, s.qty)
        took[#took + 1] = { at = -(s.slot or 0), slot = s.slot, name = s.name or "Coins", icon = s.icon, qty = 1, kind = "gold", src = src, copper = c, split = o.split or nil }
      end
    elseif s.taken then
      took[#took + 1] = { at = -(s.slot or 0), slot = s.slot, id = s.id, link = s.link, name = s.name or "Item", icon = s.icon, qty = s.qty, color = color, quality = s.quality, kind = s.money and "gold" or "item", src = src, copper = s.money and copperOf(s.name, s.qty) or nil }
    elseif not s.locked then   -- locked = someone else's roll or loot: not yours to leave behind
      local reason
      if s.money then reason = "Not picked up" elseif reasonFull then reason = "Bags full" elseif o.maxed then reason = "Can't carry more" else reason = "Not picked up" end
      local q, qid = false, nil
      if not s.money then q, qid = Lw.QuestOf(s) end
      local owned = (q and reason == "Can't carry more") or nil
      left[#left + 1] = { id = s.id, link = s.link, name = s.name or "Item", icon = s.icon, qty = s.qty, color = color, quality = s.quality, kind = s.money and "gold" or "item", reason = reason,
        src = src, zone = zone, guid = s.guid, at = now(), trip = trip, quest = q or nil, owned = owned, questID = qid, copper = s.money and copperOf(s.name, s.qty) or nil }
      added = added + 1; if q and not owned then questAdded = true end
    end
  end
  lootedSince = true
  lastClose = { at = now(), coinLeft = (not coinTook) and true or false }
  table.sort(took, function(x, y) return (x.slot or 0) < (y.slot or 0) end)
  if #took > 0 then lastLoot.items, lastLoot.at, lastLoot.src = took, now(), src end
  if zoneOn() and #took > 0 then
    for _, t in ipairs(took) do local c = {}; for k, v in pairs(t) do c[k] = v end; zoneItems[#zoneItems + 1] = c end
    while #zoneItems > 60 do table.remove(zoneItems, 1) end
    ns.Ev.On("ZONE_CHANGED_NEW_AREA", "lootzone", function() zoneClear() end)
  end
  while #left > MAXLEFT do table.remove(left) end
  sortLeft()
  if #left > 0 then listen(true) end
  local when, qOnly = whenMode(), questOnly()
  local trigger = (zoneOn() and #took > 0) or (when == "always" and (added > 0 or #took > 0)) or ((when == "left" or when == "quest") and (qOnly and questAdded or (not qOnly and added > 0)))
  if (opt("left") ~= false and when ~= "never" or zoneOn()) and trigger and not (win and win:IsShown()) then
    autoShown = true
    if when == "always" and relevantLeft() == 0 then holdUntil = now() + (tonumber(opt("closeSecs")) or 10); ns.Sched.After((tonumber(opt("closeSecs")) or 10) + .1, function() Lw.Refresh() end) end
    Lw.Show(true)
  elseif autoShown and when == "always" and added == 0 and #took > 0 then
    holdUntil = now() + (tonumber(opt("closeSecs")) or 10); ns.Sched.After((tonumber(opt("closeSecs")) or 10) + .1, function() Lw.Refresh() end)
  end
  if added > 0 and win and win:IsShown() then Lw.ArmClose() end   -- new left-behind items restart the close timer
  Lw.Refresh()
end
-- money you received while a loot window is open marks the coins as taken. A message that comes a moment after the window closed takes the coin rows from that window
-- back off the list: shared coins were never left behind.
function Lw.OnMoney(copper, split)
  copper = tonumber(copper) or 0; if copper <= 0 then return end
  if open then open.got = (open.got or 0) + copper; if split then open.split = true end; return end
  local lc = lastClose
  if lc and lc.coinLeft and now() - (lc.at or 0) <= 5 then
    local removed = false
    for k = #left, 1, -1 do local e = left[k]; if e.kind == "gold" and (e.at or 0) >= (lc.at or 0) - .01 then table.remove(left, k); removed = true end end
    lc.coinLeft = false
    if removed then
      table.insert(lastLoot.items, { at = 0, name = "Coins", qty = 1, kind = "gold", src = lastLoot.src, copper = copper, split = split or nil, icon = "Interface\\Icons\\INV_Misc_Coin_01" })
      lastLoot.at = now()
      if zoneOn() then zoneItems[#zoneItems + 1] = { at = 0, name = "Coins", qty = 1, kind = "gold", src = lastLoot.src, copper = copper, split = split or nil, icon = "Interface\\Icons\\INV_Misc_Coin_01" } end
      if relevantLeft() == 0 and autoShown and whenMode() ~= "always" and not stayOn() and win and win:IsShown() then Lw.Hide() end
      Lw.Refresh()
    end
  end
end
-- something you looted later (you came back with room) leaves the list
function Lw.OnLooted(link)
  local id = itemIdOf(link); if not id then return end
  for k, x in ipairs(left) do if x.id == id then table.remove(left, k); break end end
  if #left == 0 then listen(false) end
  if win and win:IsShown() then Lw.Refresh() end
end

-- ---------- the window ----------
local function recent()   -- your loot history (the Last loot card's log)
  local out = {}
  local d = AzerothMentor5DB.m and AzerothMentor5DB.m.lootData
  for _, e in ipairs(d and d.log or {}) do
    if #out >= 20 then break end
    if e.copper then out[#out + 1] = { kind = "gold", copper = e.copper, name = "Coins", src = e.from, at = e.t or 0 }
    else out[#out + 1] = { kind = "item", link = e.link, id = itemIdOf(e.link), name = (e.link and e.link:match("%[(.-)%]")) or "Item", qty = e.count or 1, src = e.from, at = e.t or 0 } end
  end
  return out
end
local function groupTip(g, left_)
  local t = {}
  if left_ then t[#t + 1] = (g.quest and "Quest item. " or "") .. tostring(g.reason) .. "." end
  for i, w in ipairs(g.srcs) do if i > 6 then t[#t + 1] = "and " .. (#g.srcs - 6) .. " more places"; break end t[#t + 1] = "From: " .. w end
  if left_ then t[#t + 1] = (g.reason == "Bags full" and "Make room in your bags, then loot it again before the corpse is gone." or "Loot it again before the corpse is gone.") .. " Click this row to remove it." end
  return t
end
-- ---------- rolls: what is being rolled for right now, and the latest /roll round ----------
local CHOICE = { need = "Need", greed = "Greed", pass = "Pass", de = "Disenchant", tm = "Transmog" }
local function activeRolls()
  if opt("rolls") == false then return {} end
  local LR = ns.RollWin
  return (LR and LR.Active and LR.Active()) or {}
end
local function rollCount() return #activeRolls() end
local function rollRows()
  local L = {}
  local act = activeRolls()
  if #act > 0 then
    L[#L + 1] = { head = true, a = "Rolling now (" .. #act .. ")" }
    local LR = ns.RollWin
    for _, r in ipairs(act) do
      local link = r.link
      local text = link and (link:gsub("|H.-|h(%[.-%])|h", "%1")) or (r.rinfo and r.rinfo.name) or "Item"
      local c = link and judge(link) or nil
      local word = c and NOTE[c.kind] and (c.kind == "upgrade" and c.close and "Close call" or NOTE[c.kind][1]) or nil
      local status
      if r.done then
        status = r.noWinner and "|cff999999Everyone passed|r" or (r.winner and ((r.winner == "You") and "|cffffd24aYou won!|r" or ("|cffffd24a" .. r.winner .. " won|r"))) or "|cffffd24aRoll over|r"
      elseif r.chosen then status = "|cff9ad0ffYou: " .. (CHOICE[r.chosen] or tostring(r.chosen)) .. "|r"
      else
        local left = (r.t0 and r.total) and math.max(0, math.floor(r.total / 1000 - (A.Now() - r.t0) + .5)) or nil
        status = "|cffffd24aChoose now" .. (left and (" (" .. left .. "s)") or "") .. "|r"
      end
      local lines = tipFor(text, link, c)
      if LR and LR.OthersText then local ot = LR.OthersText(r); if type(ot) == "string" and ot ~= "" then for ln in ot:gmatch("[^\n]+") do lines[#lines + 1] = ln end end end
      L[#L + 1] = { a = text .. (word and ("  |cff9a9a9a" .. word .. "|r") or ""), b = status, icon = r.rinfo and r.rinfo.texture or nil, link = link, short = true, tip = lines }
    end
  end
  if opt("rollcmd") ~= false then
    local RT = ns.RollTrack
    local rr = RT and RT.Rows and RT.Rows()
    if type(rr) == "table" and #rr > 0 then for _, x in ipairs(rr) do L[#L + 1] = x end end
  end
  return L
end
function Lw.RollChanged()
  if not ns.Modules.IsOn("loot") then return end
  if win and win:IsShown() then Lw.Refresh(); return end
  if rollCount() > 0 then autoShown = true; Lw.Show(true) end
end
-- what a left-behind item is worth, so you can decide what to make room for: why it was left, the vendor price and the Auction House price when one is known
local function leftWorth(g)
  local t = { (g.reason == "Bags full" and "|cffff6a5f" or "|cffffb04a") .. tostring(g.reason) .. "|r" }
  if g.kind ~= "gold" and g.link then
    local vv = Lw.VendorValue(g.link, g.qty); if vv then t[#t + 1] = "|cffa0a0a0Vendor|r " .. vv end
    local ah = ns.Verdict and ns.Verdict.AH and ns.Verdict.AH(g.link)
    if ah and ah > 0 then t[#t + 1] = "|cff6fb7ffAH|r " .. A.Money(ah * math.max(1, tonumber(g.qty) or 1), "colour") end
  end
  return table.concat(t, "  ")
end
function Lw.Rows()
  local L, mode = {}, showMode()
  for _, r in ipairs(rollRows()) do L[#L + 1] = r end
  if itemsOn() and opt("combine") ~= false and open then
    local lr = liveRows()
    if #lr > 0 and bagFull() then L[#L + 1] = { head = true, a = "|cffff5040Inventory full|r", tip = { "Inventory full", "Your bags have no free slot, so items that do not stack onto one you already carry stay in the corpse. Sell or delete something, then click the item again." } }
      local c = cheapest()
      if c then
        local mine = armed and armed.bag == c.bag and armed.slot == c.slot and armed.link == c.link
        local worth = ns.Api.Money(c.value, "colour")
        L[#L + 1] = { a = (mine and "|cffff5040Click again to delete: |r" or "Delete: ") .. c.name .. (c.count > 1 and (" x" .. c.count) or ""), b = worth, icon = c.icon,
          tip = { "Cheapest item in your bags", c.name .. (c.count > 1 and (" x" .. c.count) or "") .. ", worth " .. worth .. " to a vendor.", "Click once, then click again within 5 seconds to delete it for good. Quest items, rare or better items and upgrades are never offered." },
          click = function()
            if mine then armed = nil; deleteIt(c); ns.Sched.After(.5, function() if open then open.full = nil end; if Lw.Shown() then Lw.Refresh() end end)
            else armed = c; ns.Sched.After(5, function() if armed == c then armed = nil; if Lw.Shown() then Lw.Refresh() end end end) end
            if Lw.Shown() then Lw.Refresh() end
          end }
      end
    end
    L[#L + 1] = { head = true, a = "In this loot" .. (#lr > 0 and (" (" .. #lr .. ")") or "") }
    if #lr == 0 then L[#L + 1] = { a = "Everything is looted." } end
    for _, r in ipairs(lr) do L[#L + 1] = r end
  end
  local top, label
  if zoneOn() and #zoneItems > 0 and not open and mode ~= "all" then top, label = Lw.Merge(zoneItems), "Looted here (until you change zone)"
  elseif kept and not open and mode ~= "last" and mode ~= "all" then top, label = Lw.Merge(lastLoot.items), "Just looted" elseif mode == "last" then top, label = Lw.Merge(lastLoot.items), "Just looted" elseif mode == "all" then top, label = Lw.Merge(recent()), "You looted" end
  if top then
    L[#L + 1] = { head = true, a = label }
    if #top == 0 then L[#L + 1] = { a = "Nothing looted yet." } end
    for _, g in ipairs(top) do
      local tip = groupTip(g, false)
      local isCoin = g.kind == "gold"
      local row = { a = groupText(g):gsub("|H.-|h(%[.-%])|h", "%1"), icon = isCoin and coinIcon(g.copper) or g.icon, link = (not isCoin) and g.link or nil, tip = #tip > 0 and tip or nil }
      if not isCoin then   -- the same one-word note, vendor value and hover tip as the rows of an open loot window (coins already show their amount, so they get none)
        local c = g.link and judge(g.link) or nil
        local parts = {}
        if opt("note") ~= false then local word, hex = noteOf({ money = false, quality = g.quality, link = g.link }, c, g.quest); if word then parts[#parts + 1] = "|cff" .. hex .. word .. "|r" end end
        if opt("value") ~= false then local vv = Lw.VendorValue(g.link, g.qty); if vv then parts[#parts + 1] = vv end end
        if #parts > 0 then row.b = table.concat(parts, "  ") end
        if g.link and opt("tipcmp") ~= false then row.short = true; row.tip = tipFor(g.link, g.link, c, nil) end
      end
      L[#L + 1] = row
    end
  end
  local G = Lw.Merge(left)
  if mode == "quest" then local Q = {}; for _, g in ipairs(G) do if g.quest then Q[#Q + 1] = g end end G = Q end
  if #G > 0 then L[#L + 1] = { head = true, a = "|cffff8a5f" .. (mode == "quest" and "Quest items left behind" or "Left behind") .. " (" .. #G .. ")|r" } end   -- only when something was left, in a warning colour
  for _, g in ipairs(G) do
    local grp = g
    local tip = groupTip(g, true)
    L[#L + 1] = { a = groupText(g):gsub("|H.-|h(%[.-%])|h", "%1") .. (g.quest and "  |cffffd100Quest item|r" or ""), b = leftWorth(g),
      icon = g.kind == "gold" and coinIcon(g.copper) or g.icon or "Interface\\Icons\\INV_Misc_QuestionMark", link = g.kind ~= "gold" and g.link or nil, tip = tip,
      click = function() Lw.Clear(grp) end }
  end
  return L
end
function Lw.Refresh()
  if not (win and win:IsShown()) then prune(); return end
  prune()
  if autoShown and relevantLeft() == 0 and now() >= holdUntil and not stayOn() and rollCount() == 0 and not (open and itemsOn()) then autoShown = false; win:Hide(); return end   -- it opened itself; nothing left behind now
  win:Set(Lw.Rows(), 0)
  -- fit the width to the text: the label column is as wide as the longest item name, the window as wide as its longest row (the title bar never gets narrower than its buttons)
  local mx, mb, mh = 0, 0, 0
  for _, r in ipairs(win.rows) do
    local e = r.e
    if e and r:IsShown() then
      local x = e.icon and 24 or 6; local w = x + (tonumber(r.a:GetStringWidth()) or 0)
      if e.head or not e.b then mh = math.max(mh, w) else mx = math.max(mx, w); mb = math.max(mb, tonumber(r.b:GetStringWidth()) or 0) end
    end
  end
  if mx > 0 then win.aw = mx + 6 end
  win.wantW = math.max(win.fb and win.fb:IsShown() and 230 or 200, mh + 24, mx > 0 and (mx + 14 + mb + 24) or 0)
  win.fitW = win.fitW or function(s) return s.wantW end
  win:Paint(); win:Apply()
  if win.footBtns and win.footBtns[1] then win.footBtns[1]:SetShown(itemsOn() and open ~= nil) end   -- Loot all only while a loot window is open
  local ql = Lw.QuestLeft()
  win:SetTitleText(ql and "Loot  (quest item left!)" or (bagFull() and "Loot  (bags full)" or "Loot"))
  Lw.Pulse(ql and opt("blink") ~= false)
  if #left > 0 and not Lw.ticking then Lw.ticking = true; ns.Sched.After(30, function() Lw.ticking = nil; if prune() then Lw.Refresh() end; if #left > 0 and win and win:IsShown() then Lw.Refresh() end end) end
end
-- the close timer: one timer at a time (a token cancels older ones); paused while the mouse is over the window; never while a quest item is listed (unless turned off)
local function held() local o = ns.Window and ns.Window.opt; return (win and win:IsMouseOver()) or (o and o.win == win and o:IsShown()) or false end   -- the mouse is on the window, or its options (cogwheel) are open
local function closeCheck(tok)
  if tok ~= closeToken or not (win and win:IsShown()) or not opt("close") then return end
  if held() then ns.Sched.After(1, function() closeCheck(tok) end); closeAt = now() + 1; return end
  if rollCount() > 0 then ns.Sched.After(2, function() closeCheck(tok) end); closeAt = now() + 2; return end   -- never close while something is being rolled for
  if open and itemsOn() and #liveRows() > 0 then ns.Sched.After(2, function() closeCheck(tok) end); closeAt = now() + 2; return end   -- 5.0.535: never close while the loot window is open and something in it is still not taken (bags full, waiting for you to make room)
  local wait = closeAt - now()
  if wait > .05 then ns.Sched.After(wait, function() closeCheck(tok) end); return end
  if opt("keepQuest") ~= false and Lw.QuestLeft() then return end
  if zoneOn() and #zoneItems > 0 then return end
  autoShown = false; holdUntil = 0; kept = false; win:SetScript("OnUpdate", nil); win:Hide()
end
-- the countdown beside the buttons in the title bar: how long until the window closes by itself (paused while the mouse is on it, while you roll, or while a quest item is left)
function Lw.Tick()
  local cd = win and win.cd; if not cd then return end
  if win:IsShown() and held() then closeAt = now() + (closeTotal or 10) end   -- the mouse is on the window or its cogwheel menu is open: the countdown starts over, the window stays
  if win.bar then
    if not (win:IsShown() and opt("close")) then win.bar:Hide()
    else
      local frac = math.max(0, math.min(1, (closeAt - now()) / math.max(1, closeTotal or 1)))
      local w = tonumber(win.head:GetWidth()) or 300
      win.bar:ClearAllPoints(); win.bar:SetPoint("BOTTOMLEFT", win.head, "BOTTOMLEFT", 0, 0); win.bar:SetSize(math.max(1, w * frac), 3)
      if frac < .3 then win.bar:SetColorTexture(1, .45, .3, .95) else win.bar:SetColorTexture(.35, .8, .5, .95) end
      win.bar:Show()
    end
  end
  if not (win:IsShown() and opt("close")) then cd:SetText(""); return end
  local lb = win.HeadLeft and win.HeadLeft() or win.opt; if win.cdAt ~= lb then win.cdAt = lb; cd:ClearAllPoints(); cd:SetPoint("RIGHT", lb, "LEFT", -8, 0) end      -- left of the last button in the title bar, whichever that is
  local left = math.ceil(closeAt - now())
  local txt = ""
  if held() then txt = "paused"
  elseif rollCount() > 0 then txt = "rolling"
  elseif zoneOn() and #zoneItems > 0 then txt = "until zone change"
  elseif opt("keepQuest") ~= false and Lw.QuestLeft() then txt = "stays"
  elseif left > 0 then txt = "closes in " .. left .. "s" end
  cd:SetText(txt)
end
function Lw.ArmClose()
  closeToken = closeToken + 1
  if not (win and win:IsShown() and opt("close")) then return end
  local secs = math.max(1, math.min(120, tonumber(opt("closeSecs")) or 10))
  closeAt = now() + secs; closeTotal = secs
  local tok = closeToken
  ns.Sched.After(secs, function() closeCheck(tok) end)
  Lw.Tick()
  local acc = 0   -- the bar moves every frame (a smooth countdown); this script exists only while the window waits to close and is removed when it stops
  win:SetScript("OnUpdate", function(s, el)
    acc = acc + el
    if tok ~= closeToken or not (s:IsShown() and opt("close")) then s:SetScript("OnUpdate", nil); return end
    if acc >= (closeAt - now() > 0 and .02 or .25) then acc = 0; Lw.Tick() end
  end)
end
-- 5.0.491: a quest item left behind makes the card blink (a glowing orange frame and a warm title), so it is not missed. An animation, no OnUpdate; it exists only while a quest item is left
function Lw.Pulse(on)
  if not win then return end
  if on and not win.pulse then
    local f = CreateFrame("Frame", nil, win); f:SetAllPoints(win); f:EnableMouse(false); f:SetFrameLevel(win:GetFrameLevel() + 20)
    local function edge(a, b, w, h) local t = f:CreateTexture(nil, "OVERLAY"); t:SetColorTexture(1, .55, .15, 1); t:SetPoint(a, f, a, 0, 0); if b then t:SetPoint(b, f, b, 0, 0) end; t:SetSize(w, h); return t end
    f.e = { edge("TOPLEFT", "TOPRIGHT", 1, 3), edge("BOTTOMLEFT", "BOTTOMRIGHT", 1, 3), edge("TOPLEFT", "BOTTOMLEFT", 3, 1), edge("TOPRIGHT", "BOTTOMRIGHT", 3, 1) }
    f.glow = f:CreateTexture(nil, "BACKGROUND"); f.glow:SetAllPoints(f); f.glow:SetColorTexture(1, .45, .1, .16)
    local ag = f:CreateAnimationGroup(); ag:SetLooping("BOUNCE")
    local an = ag:CreateAnimation("Alpha"); an:SetFromAlpha(1); an:SetToAlpha(.15); an:SetDuration(.55); an:SetSmoothing("IN_OUT")
    f.ag = ag; win.pulse = f
  end
  local f = win.pulse; if not f then return end
  if on then f:Show(); if f.ag and not f.ag:IsPlaying() then f.ag:Play() end
    if win.title and win.title.SetTextColor then if not win.titleRGB then win.titleRGB = { win.title:GetTextColor() } end; win.title:SetTextColor(1, .62, .2) end
  else if f.ag and f.ag:IsPlaying() then f.ag:Stop() end; f:Hide(); if win.titleRGB and win.title then win.title:SetTextColor(unpack(win.titleRGB)); win.titleRGB = nil end end
end
function Lw.Show(auto)
  if not win then
    win = ns.LineWin.New({ key = "lootwin", title = "Loot", w = 280, rows = 9, grow = 1, rh = 16, over = 30, compact = true, aw = 190, empty = "Nothing to show.",
      foot = { { "Loot all", function() Lw.LootAll() end }, { "Clear", function() Lw.ClearShown() end } } })
    win.bar = win.head:CreateTexture(nil, "OVERLAY"); win.bar:Hide()
    win.cd = win.head:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); win.cd:SetPoint("RIGHT", win.opt, "LEFT", -10, 0); ns.Theme.Text(win.cd, "dim")
    win.SetTitleText = function(s, t) if s.title and s.title.SetText then s.title:SetText(t) end end
  end
  closeToken = closeToken + 1
  if not auto then autoShown = false end
  win:Show(); win:Raise(); Lw.Refresh(); Lw.ArmClose()
end
zoneClear = function()
  ns.Ev.Off("ZONE_CHANGED_NEW_AREA", "lootzone")
  if #zoneItems == 0 then return end
  for i = #zoneItems, 1, -1 do zoneItems[i] = nil end
  if win and win:IsShown() then if #left > 0 then Lw.Refresh() else Lw.Hide() end end
end
function Lw.Hide() if win then win:SetScript("OnUpdate", nil) end kept = false; autoShown = false; holdUntil = 0; closeToken = closeToken + 1; if win then win:Hide() end end
function Lw.Shown() return win and win:IsShown() or false end
function Lw.Toggle() if win and win:IsShown() then Lw.Hide() else Lw.Show() end end

-- ---------- events ----------
local function fullMsg(msg)
  if not str(msg) then return nil end
  if type(_G.ERR_INV_FULL) == "string" and msg == _G.ERR_INV_FULL then return "full" end
  if type(_G.ERR_ITEM_MAX_COUNT) == "string" and msg == _G.ERR_ITEM_MAX_COUNT then return "max" end
  return nil
end
local function watching(on)
  if on then
    ns.Ev.On("LOOT_SLOT_CLEARED", "lootwin", function(_, i) i = tonumber(i); if open and i and open.slots[i] then open.slots[i].taken = true; if itemsOn() then Lw.ItemsRefresh() end end end)
    ns.Ev.On("LOOT_SLOT_CHANGED", "lootwin", function(_, i) i = tonumber(i); if open and i and not (open.slots[i] and open.slots[i].taken) then local s = readSlot(i); if s then open.slots[i] = s; if itemsOn() then Lw.ItemsRefresh() end end end end)
    ns.Ev.On("UI_ERROR_MESSAGE", "lootwin", function(_, a, b) if open then local k = fullMsg(b) or fullMsg(a); if k == "full" then open.full = true elseif k == "max" then open.maxed = true end; if k and Lw.Shown() then Lw.Refresh() end end end)
    ns.Ev.On("BAG_UPDATE_DELAYED", "lootwin", function()   -- 5.0.535: you made room (deleted, sold, moved something): the full warning goes away and a click on the item loots it
      ns.Ev.Coalesce("lootwinbags", .3, function() if open and open.full and Lw.FreeSlots() > 0 then open.full = nil; if Lw.Shown() then Lw.Refresh() end end end)
    end)
    ns.Ev.On("LOOT_CLOSED", "lootwin", function()
      watching(false)
      local ok, err = pcall(closeLoot); if not ok then ns.Err("lootwin close", err) end
      if itemsOn() and opt("stay") ~= false and win and win:IsShown() then   -- stay open after looking: the window keeps showing what you took until the close timer runs out (or for good when the timer is off)
        kept = true; holdUntil = now() + math.max(1, tonumber(opt("closeSecs")) or 10)
        if not opt("close") then autoShown = false end
        Lw.ArmClose()
      end
      if itemsOn() then pcall(Lw.ItemsRefresh) end
    end)
  else for _, e in ipairs({ "LOOT_SLOT_CLEARED", "LOOT_SLOT_CHANGED", "UI_ERROR_MESSAGE", "LOOT_CLOSED", "BAG_UPDATE_DELAYED" }) do ns.Ev.Off(e, "lootwin") end end
end
-- "Replace the game's loot window": the default loot frame is made invisible and click-through while Mentor's Items card is on. It is never hidden with Hide(), because the game closes the loot when that frame hides.
local hid, hooked
local function replaceGame(on)
  local f = _G.LootFrame; if not f then return end
  if on then
    if not hid then hid = { a = f:GetAlpha(), s = f:GetScale() } end
    pcall(function() f:SetAlpha(0); f:SetScale(.01) end)
    if not hooked and f.HookScript then hooked = true; f:HookScript("OnShow", function(fr) if hid then pcall(function() fr:SetAlpha(0); fr:SetScale(.01) end) end end) end
  elseif hid then
    pcall(function() f:SetAlpha(hid.a or 1); f:SetScale(hid.s or 1) end); hid = nil
  end
end
function Lw.OnOpened()
  replaceGame(itemsOn() and opt("replace") == true)
  if opt("left") == false and not itemsOn() then return end
  pcall(snapshot)
  if open then watching(true); if itemsOn() then pcall(Lw.ItemsRefresh) end end
end
-- Lw.Test: a made-up leftover so the window can be seen without a corpse
function Lw.Example()
  left[#left + 1] = { name = "Linen Cloth", link = "|cffffffff|Hitem:2589::::::::1:::::::|h[Linen Cloth]|h|r", id = 2589, qty = 3, icon = "Interface\\Icons\\INV_Fabric_Linen_01", reason = "Bags full", src = "Defias Thug", zone = "Elwynn Forest", at = now(), trip = trip }
  left[#left + 1] = { name = "Crate of Mage Robes", id = 0, qty = 1, icon = "Interface\\Icons\\INV_Misc_Bag_10", reason = "Not picked up", quest = true, src = "Chest", zone = "Elwynn Forest", at = now(), trip = trip }
  sortLeft(); listen(true); Lw.Show()
end
function Lw.Report()
  local q = 0; for _, e in ipairs(left) do if e.quest then q = q + 1 end end
  return ("Loot pop-up: left-behind %s, shows %s, pops up %s\nRows left behind %d (quest %d), trip %d, only latest kills %s\nStay open %s, kept %s, close timer %s (%ss, keep for quest %s)\nLoot window open now: %s, listening to fights %s\nFree bag slots: %s"):format(
    opt("left") == false and "off" or "on", showMode(), whenMode(), #left, q, trip, opt("trip") == false and "no" or "yes", stayOn() and "on" or "off", kept and "yes" or "no", opt("close") and "on" or "off", tostring(opt("closeSecs")), opt("keepQuest") == false and "no" or "yes",
    open and "yes" or "no", listening and "yes" or "no", tostring(Lw.FreeSlots()))
end

ns.Mark("Vendor/LootWin")

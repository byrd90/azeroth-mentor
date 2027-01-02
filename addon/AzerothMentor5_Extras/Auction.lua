-- Auction list (Auctionator style): "Best for you" shopping lists for your level, read from the prices Mentor scan kept. Upgrades = gear for sale that beats what you wear;
-- Supplies = the best food, drink, potions and bandages for your level; Flasks = flasks, elixirs and potions on the Auction House you can use; Enchants = worn items with no enchant.
-- Nothing runs idle: the lists are built when the window opens, from the scan store (no Auction House queries here). Clicking a row puts its name in the Auction House search box.
local ns = AzerothMentor5NS
local U = {}
ns.Auction = U
local S, A = ns.Settings, ns.Api
local win
local I = "Interface\\Icons\\"
local TABS = { { "up", "Upgrades" }, { "sup", "Supplies" }, { "flask", "Flasks" }, { "ench", "Enchants" }, { "deal", "Deals" } }
local ENCH = { { 5, "Chest" }, { 7, "Legs" }, { 8, "Feet" }, { 9, "Wrist" }, { 10, "Hands" }, { 15, "Back" }, { 16, "Main hand" }, { 17, "Off hand" } }
local FLASKSUB = { [1] = "Potion", [2] = "Elixir", [3] = "Flask" }

local function level() return tonumber(_G.UnitLevel and _G.UnitLevel("player")) or 1 end
local function store() local m = _G.AzerothMentor5DB and _G.AzerothMentor5DB.m; return m and m.ahScan end
local function priceOf(id) local P = ns.Prices; local c = P and P.Own and P.Own(id); if c and c > 0 then return c end end
local function money(c) return A.Money and A.Money(c, "colour") or tostring(c) end
local function scanIds()
  local s = store(); local t = {}
  if s and s.p then for id in pairs(s.p) do t[#t + 1] = id end end
  table.sort(t)
  return t
end
-- put a name into the Auction House search box (the retail-style window or the older one); quiet when it is closed
function U.Search(name)
  if type(name) ~= "string" or name == "" then return false end
  local AH = _G.AuctionHouseFrame
  if AH and AH.SearchBar and AH.SearchBar.SearchBox then
    pcall(AH.SearchBar.SearchBox.SetText, AH.SearchBar.SearchBox, name)
    if AH.SearchBar.StartSearch then pcall(AH.SearchBar.StartSearch, AH.SearchBar) elseif AH.SearchBar.SearchButton and AH.SearchBar.SearchButton.Click then pcall(AH.SearchBar.SearchButton.Click, AH.SearchBar.SearchButton) end
    return true
  end
  if _G.BrowseName and _G.BrowseName.SetText then
    pcall(_G.BrowseName.SetText, _G.BrowseName, name)
    if _G.AuctionFrameBrowse_Search then pcall(_G.AuctionFrameBrowse_Search) end
    return true
  end
  return false
end
-- what a consumable does, from its own "Use:" tooltip line (e.g. "Restores 2000 health over 20 sec"); numbers in gold. Read only for the few rows shown, then remembered.
local scanTip, effects = nil, {}
local function effectOf(link)
  if type(link) ~= "string" then return nil end
  local id = tonumber(link:match("item:(%d+)")); if not id then return nil end
  if effects[id] ~= nil then return effects[id] or nil end
  if not scanTip and _G.CreateFrame then
    local ok, t = pcall(CreateFrame, "GameTooltip", "AM5AuctionScanTip", nil, "GameTooltipTemplate")
    if ok and t then scanTip = t; t:SetOwner(_G.UIParent, "ANCHOR_NONE") end
  end
  if not scanTip then return nil end
  scanTip:ClearLines(); scanTip:SetOwner(_G.UIParent, "ANCHOR_NONE")
  if not pcall(scanTip.SetHyperlink, scanTip, "item:" .. id) then return nil end
  local res
  for n = 2, scanTip:NumLines() do
    local fs = _G["AM5AuctionScanTipTextLeft" .. n]; local t = fs and fs.GetText and fs:GetText()
    if type(t) == "string" and not A.IsSecret(t) then
      local u = t:match("^Use:%s*(.+)")
      if u then res = u; break end
    end
  end
  if not res then if scanTip:NumLines() > 1 then effects[id] = false end return nil end      -- loaded but no Use line: remember that
  res = res:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
  if #res > 78 then res = res:sub(1, 76) .. "..." end
  res = res:gsub("(%d[%d,%.]*)", "|cffffd24d%1|r")
  effects[id] = res
  return res
end
local STATNAMES = { STR = "Strength", AGI = "Agility", STA = "Stamina", INT = "Intellect", SPI = "Spirit", ARMOR = "Armor", AP = "Attack power", RAP = "Ranged attack power", SP = "Spell power", HEAL = "Healing", CRIT = "Crit", HIT = "Hit", SCRIT = "Spell crit", SHIT = "Spell hit", HASTE = "Haste", EXP = "Expertise", MP5 = "Mana per 5", DEF = "Defense", DODGE = "Dodge", PARRY = "Parry", BLOCK = "Block", DPS = "Weapon damage", RDPS = "Ranged damage", HP = "Health" }
-- every stat that changes against what you wear: tip lines, green for more and red for less
local function statLines(link, c)
  local G = ns.Gear; if not (G and G.Read) then return {} end
  local ok, st = pcall(G.Read, link); if not ok or type(st) ~= "table" then return {} end
  local old = {}
  if c and c.vsLink then local ok2, o = pcall(G.Read, c.vsLink); if ok2 and type(o) == "table" then old = o end end
  local keys, d = {}, {}
  for k, v in pairs(st) do keys[k] = true end
  for k in pairs(old) do keys[k] = true end
  for k in pairs(keys) do local diff = (tonumber(st[k]) or 0) - (tonumber(old[k]) or 0); if math.abs(diff) > 1e-6 then d[#d + 1] = { k = k, diff = diff } end end
  table.sort(d, function(a, b) return math.abs(a.diff) > math.abs(b.diff) end)
  local out = {}
  for _, x in ipairs(d) do
    local v = math.floor(x.diff * 10 + (x.diff > 0 and .5 or -.5)) / 10
    out[#out + 1] = (x.diff > 0 and "|cff55ff66+" or "|cffff6655") .. v .. "|r " .. (STATNAMES[x.k] or x.k:lower())
  end
  local short = {}
  for n, x in ipairs(d) do
    if n > 4 then break end
    local v = math.floor(x.diff * 10 + (x.diff > 0 and .5 or -.5)) / 10
    short[#short + 1] = (x.diff > 0 and "|cff55ff66+" or "|cffff6655") .. v .. "|r " .. (x.k:upper() == x.k and #x.k <= 5 and x.k or (STATNAMES[x.k] or x.k):sub(1, 6))
  end
  return out, table.concat(short, "  ")
end
local function row(i, extra, tip, c)
  local p = priceOf(i.id)
  local stats
  local t = { p and ("Auction price: " .. money(p) .. " each (last scan)") or "Not seen in your last scan." }
  if c then
    local G = ns.Gear
    local txt = G and G.Text and G.Text(c); if txt then t[#t + 1] = txt end
    if c.vsLink then t[#t + 1] = "Replaces: " .. (c.vsLink:match("%[(.-)%]") or "what you wear") .. (c.vsLink2 and (" + " .. (c.vsLink2:match("%[(.-)%]") or "")) or "") end
    local sl, sum = statLines(i.link, c); stats = sum
    if #sl > 0 then t[#t + 1] = "Compared with what you wear:"; for _, l in ipairs(sl) do t[#t + 1] = "  " .. l end end
  elseif tip then t[#t + 1] = tip end
  local fx = (not c) and effectOf(i.link) or nil
  if fx then stats = fx end
  t[#t + 1] = "Click: search for it at the Auction House."
  return { a = i.name .. (extra and ("  " .. extra) or "") .. (stats and stats ~= "" and ("   " .. stats) or ""), b = p and money(p) or "no price", icon = i.icon, link = i.link, short = false,
    tip = t, click = function() if not U.Search(i.name) then if ns.Say then ns.Say("Open the Auction House first, then click again.") end end end }
end

-- the two scan-based tabs are built a few items per tick (a scan can hold thousands of items; doing it all at once froze the game). The finished list is kept until the next scan or level.
local job, cache = nil, {}
local FLASKSUB_ORDER = { 3, 2, 1 }
local function consider(tab, id, lvl, st)
  local i = A.ItemInfo(id)
  if not i then
    if st.asked < 25 and _G.C_Item and _G.C_Item.RequestLoadItemDataByID then st.asked = st.asked + 1; pcall(_G.C_Item.RequestLoadItemDataByID, id) end
    st.pending = st.pending + 1; return 0
  end
  i.id = id          -- ItemInfo carries no id; the price lookup needs it
  if tab == "up" then
    if (i.classID == 2 or i.classID == 4) and i.quality >= 2 and i.minLevel <= lvl and i.minLevel >= math.max(1, lvl - 30) and ns.Gear and ns.Gear.Compare then
      local c = ns.Gear.Compare(i.link)
      if c and (c.kind == "upgrade" or c.kind == "empty") then st.out[#st.out + 1] = { i = i, c = c, p = priceOf(id) or 0 } end
      return 3                      -- a comparison costs about three plain lookups
    end
  else
    if i.classID == 0 and FLASKSUB[i.subID or -1] and i.minLevel <= lvl and i.minLevel >= math.max(1, lvl - 25) then
      local l = st.out[i.subID]; l[#l + 1] = { i = i, p = priceOf(id) or 0 }
    end
  end
  return 1
end
local function finish(tab, st, lvl)
  local list = {}
  if tab == "up" then
    table.sort(st.out, function(a, b) local x, y = tonumber(a.c.pct) or 0, tonumber(b.c.pct) or 0; if x ~= y then return x > y end return a.p < b.p end)
    list[1] = { a = ("Upgrades for you at level %d (gear on the Auction House that beats what you wear)"):format(lvl), head = true }
    for n, e in ipairs(st.out) do
      if n > 60 then break end
      local lab = e.c.kind == "empty" and "empty slot" or (("+%d%%"):format(math.floor(tonumber(e.c.pct) or 0)))
      list[#list + 1] = row(e.i, lab, nil, e.c)
    end
    if #st.out == 0 then list[#list + 1] = { a = st.pending > 0 and "Some items are still loading from the game. Reopen this tab in a moment." or "Nothing in your last scan beats what you wear." } end
  else
    for _, sub in ipairs(FLASKSUB_ORDER) do
      local l = st.out[sub]
      table.sort(l, function(a, b) if a.i.minLevel ~= b.i.minLevel then return a.i.minLevel > b.i.minLevel end return a.p < b.p end)
      list[#list + 1] = { a = FLASKSUB[sub] .. "s you can use at level " .. lvl, head = true }
      for n, e in ipairs(l) do if n > 12 then break end list[#list + 1] = row(e.i, "level " .. e.i.minLevel, FLASKSUB[sub]) end
      if #l == 0 then list[#list + 1] = { a = "None in your last scan." } end
    end
  end
  return list
end
local function tick()
  local j = job; if not j then return end
  if not (win and win:IsShown() and (win.tab or "up") == j.tab) then job = nil; return end      -- left the tab or closed: stop
  local budget = 24
  while budget > 0 and j.pos <= #j.ids do
    budget = budget - consider(j.tab, j.ids[j.pos], j.lvl, j.st); j.pos = j.pos + 1
  end
  if j.pos > #j.ids then
    cache[j.tab] = { key = j.key, list = finish(j.tab, j.st, j.lvl) }; job = nil
    win:Set(cache[j.tab].list, 0)
  else
    win:Set({ { a = ("Looking through your scan: %d of %d items..."):format(j.pos - 1, #j.ids), head = true } }, 0)
    ns.Sched.After(0.03, tick)
  end
end
local function scanTab(tab, lvl)
  local s = store()
  local key = (s and s.t or 0) .. ":" .. lvl
  local c = cache[tab]; if c and c.key == key then return c.list end
  if job and job.tab == tab and job.key == key then return nil end
  local ids = scanIds()
  if #ids == 0 then return { { a = "No prices yet. Open the Auction House and press Mentor scan (bottom right).", head = true } } end
  local out = tab == "up" and {} or { [1] = {}, [2] = {}, [3] = {} }
  job = { tab = tab, ids = ids, pos = 1, lvl = lvl, key = key, st = { out = out, pending = 0, asked = 0 } }
  ns.Sched.After(0.03, tick)
  return nil
end

local function supplies(list, lvl)
  local B = ns.BestFor; if not (B and B.KINDS) then list[#list + 1] = { a = "Best for you is not available." }; return false end
  local P = ns.State and ns.State.Player and ns.State.Player() or {}
  list[#list + 1] = { a = ("Best for you at level %d, with the Auction House price"):format(lvl), head = true }
  local pending = false
  for _, k in ipairs(B.KINDS) do
    if not k.who or (P.classKey and k.who[P.classKey]) then
      local best = B.BestOf(k.list, lvl)
      if best and best.info then
        local i = best.info
        local r = row({ id = best.id, name = i.name, icon = i.tex or k.icon, link = i.link }, nil, k.label .. ": " .. (k.where or ""))
        r.a = k.label .. ": " .. i.name
        list[#list + 1] = r
      else pending = true end
    end
  end
  return pending
end

local function enchants(list, lvl)
  list[#list + 1] = { a = "Worn items with no enchant", head = true }
  local n = 0
  for _, e in ipairs(ENCH) do
    local link = _G.GetInventoryItemLink and A.Safe(_G.GetInventoryItemLink, "player", e[1])
    if type(link) == "string" then
      local ench = tonumber(link:match("item:%d+:(%d*)")) or 0
      if ench == 0 then
        n = n + 1
        local i = A.ItemInfo(link)
        list[#list + 1] = { a = e[2] .. ": " .. (i and i.name or "item"), b = "no enchant", icon = i and i.icon, link = link, short = true,
          tip = { e[2], "Nothing enchanted here.", "Coming soon: which enchant fits your level and where to buy the scroll or formula." } }
      end
    end
  end
  if n == 0 then list[#list + 1] = { a = "Every enchantable slot you wear has an enchant." } end
  list[#list + 1] = { a = "Coming soon: the best enchant for your level, with its Auction House price", b = "soon", icon = I .. "Trade_Engraving" }
  return false
end

-- 5.0.600 Deals: what the advisor found worth buying, as rows you can act on. A click searches the Auction House for it; nothing is bought for you.
local function deals(list)
  local AD, PR = ns.AHAdvisor, ns.Prices
  if not (AD and AD.Find and PR and PR.Count and PR.Count() > 0) then list[#list + 1] = { a = "Scan the Auction House once (Scan AH below), then come back.", head = true }; return end
  local f = AD.Find()
  local function trend(id)
    local pct = PR.Trend and PR.Trend(id); if not pct then return "" end
    pct = math.floor(pct + (pct >= 0 and .5 or -.5))
    if pct == 0 then return "  |cff8c8c99steady|r" end
    return pct > 0 and ("  |cffff9040up " .. pct .. "%|r") or ("  |cff66b3ffdown " .. (-pct) .. "%|r")
  end
  local function add(title, src, mk)
    if #src == 0 then return end
    list[#list + 1] = { a = title, head = true }
    for i = 1, math.min(12, #src) do
      local e = src[i]; local info = A.ItemInfo(e.id); local name = info and info.name
      local b, tip = mk(e)
      list[#list + 1] = { a = name or ("item " .. e.id), b = b .. trend(e.id), icon = info and info.icon, link = "item:" .. e.id, short = true,
        tip = { name or "Item", tip, "Click: search the Auction House for it. Check the listing before you buy: someone may have taken it since your scan." },
        click = function() if not (name and U.Search(name)) then if ns.Say then ns.Say("Open the Auction House first, then click again.") end end end }
    end
  end
  add("Buy to vendor (sure profit)", f.vendor or {}, function(e) return "|cff60d060+" .. A.Money(e.gain) .. "|r  |cffa8adb8buy " .. A.Money(e.price) .. ", vendor " .. A.Money(e.sell) .. "|r", "Listed for less than a vendor pays. Buy it and sell it to any vendor." end)
  add("Below its usual price", f.usual or {}, function(e) return "|cff60d060+" .. A.Money(e.gain) .. "|r  |cffa8adb8now " .. A.Money(e.price) .. ", usually " .. A.Money(e.avg) .. "|r", "Cheaper than in your earlier scans. The gain assumes you relist at the usual price, after the 5% cut. A guess, not a promise." end)
  if #list == 0 then list[#list + 1] = { a = "No deals in your last scan. Scan again later, or raise Most per item in the Auction advisor settings.", head = true } end
  if f.more then list[#list + 1] = { a = "Still checking vendor prices... press Rescan in a moment." } end
end

function U.Rows(tab, quiet)
  local list, lvl = {}, level()
  if tab == "deal" then deals(list)
  elseif tab == "sup" then if supplies(list, lvl) and not U.retry then U.retry = true; ns.Sched.After(2, function() U.retry = nil; if win and win:IsShown() and win.tab == "sup" then U.Paint() end end) end elseif tab == "ench" then enchants(list, lvl)
  else
    local l = scanTab(tab, lvl)
    if not l then return { { a = "Looking through your scan...", head = true } } end
    return l
  end
  return list
end
-- Rescan: forget the finished lists and read the scan again (after you changed gear, leveled, or want a fresh look)
function U.Refresh() cache = {}; job = nil; U.retry = nil; if win then U.Paint() end end
-- Scan AH: the Mentor price scan, when the Auction House window is open
function U.ScanAH()
  local open = (_G.AuctionHouseFrame and _G.AuctionHouseFrame:IsShown()) or (_G.AuctionFrame and _G.AuctionFrame:IsShown())
  if not open then if ns.Say then ns.Say("Open the Auction House first, then press Scan AH.") end return end
  if ns.Prices and ns.Prices.Start then ns.Prices.Start() end
end
function U.Paint()
  if not win then return end
  local list = U.Rows(win.tab or "up")
  -- 5.0.782: a banner: how many finds this tab holds
  local n, g = ns.LineWin.Count(list); local nm = "Upgrades"; for _, t in ipairs(TABS) do if t[1] == (win.tab or "up") then nm = t[2] end end
  local busy = n == 0 and #list == 1 and list[1].head      -- still reading the scan: no count yet
  win:Set(list, 0)
  ns.LineWin.Banner(win, { icon = "Interface\\Icons\\INV_Misc_Coin_01", a = busy and nm or (n .. (n == 1 and " find" or " finds")), b = busy and "Reading your last auction scan" or (nm .. " from your last auction scan"),
    chips = busy and {} or { { "Groups", tostring(g), { .45, .8, 1 }, { "Groups", "How many groups this tab is split into." } } }, tint = { 1, .82, .3 } })
end
function U.Open()
  if not ns.Modules.IsOn("auction") then return end
  if not win then
    win = ns.LineWin.New({ key = "auction", title = "Auction list", w = 600, rows = 16, grow = 4, headH = 100, fit = true, minW = 420, over = 40, rh = 22, aw = 360, empty = "Nothing to show.", tabs = TABS, onTab = function(k) win.tab = k; U.Paint() end,
      foot = { { "Rescan", function() U.Refresh() end }, { "Scan AH", function() U.ScanAH() end } } })
    win:HookScript("OnShow", U.Paint)
  end
  win:Show(); win:Raise(); U.Paint()
end
-- a small button on the Auction House window
local btn
local function makeButton()
  local parent = _G.AuctionHouseFrame or _G.AuctionFrame; if not parent or btn then return end
  btn = CreateFrame("Button", "AM5AuctionListButton", parent, "UIPanelButtonTemplate")
  btn:SetSize(110, 22); btn:SetText("Auction list")
  local anchor = _G.AM5ScanButton
  if anchor then btn:SetPoint("RIGHT", anchor, "LEFT", -6, 0) else btn:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", -150, 8) end
  if btn.SetFrameLevel and parent.GetFrameLevel then btn:SetFrameLevel((parent:GetFrameLevel() or 1) + 20) end
  btn:SetScript("OnClick", function() U.Open() end)
  btn:SetScript("OnEnter", function(s) GameTooltip:SetOwner(s, "ANCHOR_TOP"); GameTooltip:SetText("Auction list", 1, 1, 1); GameTooltip:AddLine("Upgrades, supplies, flasks and enchants for your level, with prices from your last scan.", .8, .85, .95, true); GameTooltip:Show() end)
  btn:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

-- ---------- Quick sell (5.0.599) ----------
-- Put an item in the Auction House sell slot and a small card beside the window shows what your last scan knows about it and a price to list it for.
-- "Use" writes that price into the price boxes. It never posts: you press Create Auction yourself. Hidden while Auctionator or TSM is running (they have their own).
local qs
local function qget(k) return S.Get("auction", k) end
local function qsWanted() return ns.Modules.IsOn("auction") and qget("quick") ~= false and not (qget("quickDetect") ~= false and ns.Prices and ns.Prices.HasOther and ns.Prices.HasOther()) end
local function sellItem()      -- id, name, icon, count in the sell slot, or nil
  if _G.GetAuctionSellItemInfo then
    local name, tex, count, _, _, _, _, _, _, id = A.Safe(_G.GetAuctionSellItemInfo)
    if type(name) == "string" and name ~= "" then return tonumber(id), name, tex, tonumber(count) or 1 end
    return nil
  end
  local AH = _G.AuctionHouseFrame
  for _, k in ipairs({ "ItemSellFrame", "CommoditiesSellFrame" }) do
    local fr = AH and AH[k]
    if fr and fr.IsShown and A.Yes(fr.IsShown, fr) and fr.GetItem then
      local loc = A.Safe(fr.GetItem, fr)
      local id = loc and _G.C_Item and _G.C_Item.GetItemID and A.Safe(_G.C_Item.GetItemID, loc)
      if tonumber(id) then local name, _, _, _, _, _, _, _, _, tex = A.Safe(ns.Api.Old.GetItemInfo, id); return tonumber(id), name or ("item " .. id), tex, 1, fr end
    end
  end
end
local function qsPrice(id, name)   -- each: lowest seen, age, vendor, suggested, note
  local low, age = nil, nil
  if ns.Prices and ns.Prices.Own then low, age = ns.Prices.Own(id) end
  local vs = tonumber((select(11, A.Safe(ns.Api.Old.GetItemInfo, id)))) or 0
  if not low then return nil, nil, vs end
  local post, note
  if ns.AHAdvisor and ns.AHAdvisor.PostAt then
    local h = ns.AHAdvisor.History and name and ns.AHAdvisor.History(name)
    post, note = ns.AHAdvisor.PostAt(low, vs, h)
  else post = math.max(1, low - math.max(1, math.floor(low * .01))) end
  return low, age, vs, post, note
end
local function qsUse()
  if not (qs and qs.post and qs.count) then return end
  local each = qs.post
  if qs.retail and qs.retail.PriceInput and qs.retail.PriceInput.SetAmount then pcall(qs.retail.PriceInput.SetAmount, qs.retail.PriceInput, each); return end
  if not (_G.MoneyInputFrame_SetCopper and _G.BuyoutPrice and _G.StartPrice) then ns.Say("The price boxes were not found."); return end
  local perUnit = _G.AuctionFrameAuctions and _G.AuctionFrameAuctions.priceType == 1
  local buy = perUnit and each or each * qs.count
  pcall(_G.MoneyInputFrame_SetCopper, _G.BuyoutPrice, buy)
  pcall(_G.MoneyInputFrame_SetCopper, _G.StartPrice, math.max(1, math.floor(buy * .95)))
end
local function qsBuild()
  local parent = _G.AuctionHouseFrame or _G.AuctionFrame; if not parent or qs then return end
  qs = CreateFrame("Frame", "AM5QuickSell", parent)
  qs:SetSize(230, 132); qs:SetPoint("TOPLEFT", parent, "TOPRIGHT", 4, -12); qs:SetFrameStrata("HIGH"); qs:EnableMouse(true)
  local bg = qs:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints(qs); bg:SetColorTexture(.07, .07, .1, .95)
  local top = qs:CreateTexture(nil, "BORDER"); top:SetPoint("TOPLEFT"); top:SetPoint("TOPRIGHT"); top:SetHeight(2)
  local r, g2, b = 1, .82, 0; if ns.Theme and ns.Theme.C then local ok, a1, a2, a3 = pcall(ns.Theme.C, "accent"); if ok and a1 then r, g2, b = a1, a2, a3 end end
  top:SetColorTexture(r, g2, b, 1)
  qs.icon = qs:CreateTexture(nil, "ARTWORK"); qs.icon:SetSize(26, 26); qs.icon:SetPoint("TOPLEFT", 8, -10); qs.icon:SetTexCoord(.07, .93, .07, .93)
  qs.title = qs:CreateFontString(nil, "OVERLAY", "GameFontNormal"); qs.title:SetPoint("TOPLEFT", qs.icon, "TOPRIGHT", 6, -1); qs.title:SetPoint("RIGHT", -8, 0); qs.title:SetJustifyH("LEFT"); qs.title:SetWordWrap(false)
  qs.sub = qs:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); qs.sub:SetPoint("TOPLEFT", qs.title, "BOTTOMLEFT", 0, -2); qs.sub:SetText("Sell")
  qs.l = {}
  for i = 1, 4 do
    local a = qs:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); a:SetPoint("TOPLEFT", 10, -30 - i * 15); a:SetWidth(70); a:SetJustifyH("LEFT")
    local v = qs:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); v:SetPoint("TOPLEFT", 82, -30 - i * 15); v:SetWidth(140); v:SetJustifyH("LEFT"); v:SetWordWrap(false)
    qs.l[i] = { a, v }
  end
  -- 5.0.601: price history, one bar per earlier scan (oldest left, newest right and brighter)
  qs.bars = {}
  for i = 1, 8 do local t = qs:CreateTexture(nil, "ARTWORK"); t:SetColorTexture(r, g2, b, .45); t:SetWidth(9); t:Hide(); qs.bars[i] = t end
  qs.trend = qs:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); qs.trend:SetJustifyH("LEFT"); qs.trend:SetWordWrap(false)
  qs.btn = CreateFrame("Button", nil, qs, "UIPanelButtonTemplate"); qs.btn:SetSize(64, 20); qs.btn:SetPoint("BOTTOMRIGHT", -8, 8); qs.btn:SetText("Use")
  qs.btn:SetScript("OnClick", qsUse)
  qs.btn:SetScript("OnEnter", function(s2) GameTooltip:SetOwner(s2, "ANCHOR_TOP"); GameTooltip:SetText("Use", 1, 1, 1); GameTooltip:AddLine("Writes the suggested price into the price boxes. Nothing is posted: you press Create Auction yourself.", .8, .85, .95, true); GameTooltip:Show() end)
  qs.btn:SetScript("OnLeave", function() GameTooltip:Hide() end)
  qs:SetScript("OnEnter", function(s2) GameTooltip:SetOwner(s2, "ANCHOR_RIGHT"); GameTooltip:SetText("Sell", 1, 1, 1); GameTooltip:AddLine("What your last Mentor scan knows about the item in the sell slot. Lowest is the cheapest listing seen. Suggest is a little under it (your Undercut setting), and never so low that a vendor would pay more.", .8, .85, .95, true); if qs.note then GameTooltip:AddLine(qs.note, 1, .82, 0, true) end; GameTooltip:AddLine("Right-click to hide it until you pick another item.", .6, .6, .7, true); GameTooltip:Show() end)
  qs:SetScript("OnLeave", function() GameTooltip:Hide() end)
  qs:SetScript("OnMouseUp", function(_, b2) if b2 == "RightButton" then qs.snoozed = qs.id; qs:Hide() end end)
  qs:Hide()
end
function U.QuickSell()
  if not qsWanted() then if qs then qs:Hide() end return end
  pcall(qsBuild); if not qs then return end
  local id, name, tex, count, retail = sellItem()
  if not id then qs.id = nil; qs.snoozed = nil; qs:Hide(); return end
  if qs.snoozed == id then return end
  local low, age, vs, post, note = qsPrice(id, name)
  qs.id, qs.count, qs.post, qs.note, qs.retail = id, count or 1, post, note, retail
  qs.icon:SetTexture(tex); qs.title:SetText(name .. ((count or 1) > 1 and ("  x" .. count) or ""))
  local function line(i, a, v) qs.l[i][1]:SetText(a or ""); qs.l[i][2]:SetText(v or "") end
  if low then
    line(1, "Lowest", A.Money(low) .. "  |cff8c8c99" .. (ns.Prices.AgeText and ns.Prices.AgeText(age) or "") .. "|r")
    line(2, "Suggest", "|cff66e666" .. A.Money(post) .. "|r" .. ((count or 1) > 1 and ("  |cff8c8c99stack " .. A.Money(post * count) .. "|r") or ""))
    line(3, "Vendor", vs > 0 and A.Money(vs) or "none")
    line(4, "After cut", A.Money(math.floor(post * .95)) .. (vs > 0 and ("  |cff8c8c99+" .. A.Money(math.max(0, math.floor(post * .95) - vs)) .. " over vendor|r") or ""))
    qs.btn:Show()
  else
    line(1, "Lowest", "not in your scans"); line(2, "Vendor", vs > 0 and A.Money(vs) or "none"); line(3, "", "Press Mentor scan first."); line(4, "", "")
    qs.btn:Hide()
  end
  -- the chart: under the four lines, only with two or more scans of this item
  local H = 132
  for _, t in ipairs(qs.bars) do t:Hide() end
  qs.trend:SetText(""); qs.trend:ClearAllPoints()
  if low and qget("quickChart") ~= false and ns.Prices.History then
    local h = ns.Prices.History(id)
    local top = 0; for _, e in ipairs(h) do if (e[2] or 0) > top then top = e[2] end end
    if #h >= 2 and top > 0 then
      local n = math.min(8, #h); local first = #h - n + 1
      for i = 1, n do
        local e = h[first + i - 1]; local t = qs.bars[i]
        t:ClearAllPoints(); t:SetPoint("BOTTOMLEFT", qs, "TOPLEFT", 10 + (i - 1) * 12, -134)
        t:SetHeight(math.max(2, math.floor((e[2] or 0) / top * 28 + .5))); t:SetAlpha(i == n and 1 or .55); t:Show()
      end
      local pct, span = ns.Prices.Trend(id)
      local txt = ""
      if pct then
        local d = math.floor((tonumber(span) or 0) / 86400 + .5)
        local over = d >= 1 and (" over " .. d .. (d == 1 and " day" or " days")) or " today"
        local p2 = math.floor(math.abs(pct) + .5)
        txt = (p2 == 0 and "steady" or (pct > 0 and ("|cffff9040up " .. p2 .. "%|r") or ("|cff66b3ffdown " .. p2 .. "%|r"))) .. over
      end
      qs.trend:SetPoint("BOTTOMLEFT", qs, "TOPLEFT", 14 + n * 12, -134); qs.trend:SetText(txt .. "  |cff8c8c99" .. #h .. " scans|r")
      H = 132 + 34
    else
      qs.trend:SetPoint("TOPLEFT", qs, "TOPLEFT", 10, -106); qs.trend:SetText("One scan so far: the chart needs two.")
      H = 132 + 20
    end
  end
  qs:SetHeight(H)
  qs:Show()
end
local qsOn
local function qsListen()
  if qsOn then return end
  qsOn = true
  ns.Ev.On("NEW_AUCTION_UPDATE", "quicksell", function() U.QuickSell() end)
  ns.Ev.On("AUCTION_HOUSE_CLOSED", "quicksell", function() qsOn = nil; ns.Ev.Off("NEW_AUCTION_UPDATE", "quicksell"); ns.Ev.Off("AUCTION_HOUSE_CLOSED", "quicksell"); if qs then qs.snoozed = nil; qs:Hide() end end)
  local AH = _G.AuctionHouseFrame      -- the newer window has no event for the sell slot: follow its own "item set" calls
  if AH and not U.qsHooked and _G.hooksecurefunc then
    U.qsHooked = true
    for _, k in ipairs({ "ItemSellFrame", "CommoditiesSellFrame" }) do local fr = AH[k]; if fr and fr.SetItem then pcall(_G.hooksecurefunc, fr, "SetItem", function() if qsOn then U.QuickSell() end end) end end
  end
end
function U.OnEvent(ev) if ev == "AUCTION_HOUSE_SHOW" and ns.Modules.IsOn("auction") then pcall(makeButton); if qsWanted() then qsListen(); U.QuickSell() end end end
function U.Report()
  local s = store(); local n = 0; if s and s.p then for _ in pairs(s.p) do n = n + 1 end end
  local cu, cf = cache.up, cache.flask; local up, fl = cu and cu.list or {}, cf and cf.list or {}
  return ("Auction list | module %s | level %d | scan prices %d | upgrade rows %s | flask rows %s | window %s | Auction House search box %s"):format(ns.Modules.StatusText("auction"), level(), n, cu and (#up - 1) or "not built", cf and #fl or "not built", win and "built" or "not opened", (_G.AuctionHouseFrame and "retail style") or (_G.BrowseName and "classic style") or "not open") .. ("\nQuick sell | on %s | other price addon %s | card %s | item in slot %s | listening %s"):format(tostring(qget("quick") ~= false), tostring(ns.Prices and ns.Prices.HasOther and ns.Prices.HasOther() or false), qs and (qs:IsShown() and "showing" or "built") or "not built", tostring(qs and qs.id or "none"), tostring(qsOn or false))
end
function U.Preview() ns.Preview.Show("auction", "Auction list preview", function(p) p:Box(0, 0, 320, qget("quick") ~= false and 122 or 66, .09, .09, .12, .96); p:Text(8, 6, "Upgrades   Supplies   Flasks   Enchants   Deals", 1, 1, 1); p:Text(8, 26, "Flask of Titans            45g", .8, .9, .8); p:Text(8, 44, "Click a row to search for it", .6, .6, .7)
  if qget("quick") ~= false then p:Text(8, 66, "Sell: Mageweave Cloth x20", 1, .82, 0); p:Text(8, 84, "Lowest 4s 20c   Suggest 4s 15c", .8, .9, .8); p:Text(8, 102, "[Use] writes the price, you post", .6, .6, .7)
    if qget("quickChart") ~= false then for i = 1, 6 do local hh = ({ 10, 14, 12, 18, 16, 22 })[i]; p:Box(222 + i * 12, 110 - hh, 9, hh, 1, .82, 0, i == 6 and 1 or .5) end end end end)
end
S.Define("auction", {
  { key = "quick", default = true, kind = "check", label = "Sell", tip = "A small card beside the Auction House when you put an item in the sell slot: the lowest price from your last scan, a price to list it for, and a Use button that writes it into the price boxes. It never posts for you.", tab = "Sell", preview = true },
  { key = "quickChart", default = true, kind = "check", label = "Chart", tip = "A small bar chart of the item's price in your earlier scans on the Sell card, with how far it moved. Needs two or more scans.", tab = "Sell", preview = true },
  { key = "quickDetect", default = true, kind = "check", label = "Detect", tip = "Hide the Sell card while Auctionator or TSM is running: they bring their own.", tab = "Sell" },
})
ns.Mark("Extras/Auction")

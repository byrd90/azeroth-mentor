-- Profession overlays (ported from the 4.6 ProfGuide overlays, read from the real 4.6 code):
--  * at a vendor: a small tag on each item you still need for a profession ("Buy 12" green, "Enough" grey) and a "Buy here for your professions" window with where it is sold.
--  * on the profession window (or a profession trainer): a tag beside the recipe to make now ("MAKE NOW x44"), the next one ("LATER"), crafts a later step uses ("KEEP"),
--    and what to do with the copies ("SELL" or "ON GEAR" for an enchant).
-- Tags never take the mouse. Advice only: nothing is bought, crafted or learned for you. The module wakes on the window opening, and the 2.5 s refresh runs only while
-- one of those windows is open. The side panel beside the profession window shows train / where / make / missing (not the 4.6 KEEP, SELL, NEXT and TOTAL lines: the recipe tags and the Professions window cover those). Not ported: the "make the bolt first" tag.
local ns = AzerothMentor5NS
local P = ns.Professions
local S, A, W = ns.Settings, ns.Api, ns.Window
local O = {}
ns.ProfOverlays = O
local KEYS = { "TAILORING", "ENCHANTING", "ALCHEMY", "BLACKSMITHING", "ENGINEERING", "LEATHERWORKING", "COOKING", "FIRSTAID", "MINING", "HERBALISM", "SKINNING", "FISHING" }
local FRAMES = { "ProfessionsFrame", "TradeSkillFrame", "CraftFrame", "ClassTrainerFrame" }
local function secret(v) return A.IsSecret and A.IsSecret(v) end
local function str(v) return type(v) == "string" and v ~= "" and not secret(v) end
local function on(k) return S.Get("professions", k) ~= false end
S.Define("professions", {
  { key = "pageStats", default = true, kind = "check", label = "Numbers", tip = "The four small numbers on top of the Professions page: Skills, Points, Recipes and Ready.", tab = "Page" },
  { key = "pageNext", default = true, kind = "check", label = "Next", tip = "The Next list under your professions: what to train, craft or get now, and how much of it you have.", tab = "Page" },
  { key = "sidePanel", default = true, kind = "check", label = "Side panel", tip = "Side panel beside the profession window. A small window beside the game's profession (or profession trainer) window with what to do next for that profession: what to train and where, what to make and how many, and what you are missing with the vendor price. Advice only.", tab = "Windows" },
  { key = "vendorTags", default = true, kind = "check", label = "Buy tags at vendors", tip = "A small tag on each item a vendor sells that your professions still need: Buy 12 (green) or Enough (grey). It never buys anything.", tab = "Overlays" },
  { key = "vendorWin", default = true, kind = "check", label = "Buy window", tip = "Buy-here window at vendors. A small window beside the vendor listing what is sold there that your professions need, with where else it is sold.", tab = "Overlays" },
  { key = "cookTip", default = true, kind = "check", label = "Use line", tip = "Profession use line in item tooltips. On a material your professions use: which recipe it is for (Cooking and the other professions you have), whether it still gives skill-ups, and how many you carry.", tab = "Overlays" },
  { key = "gainTip", default = true, kind = "check", label = "Reagent sources", tip = "Where reagents come from. On the tooltip of a reagent one of your recipes uses: the vendor and its price, the mobs that drop it, what it disenchants from, and the Auction House price. Only what is known is shown.", tab = "Overlays" },
  { key = "recipeTags", default = true, kind = "check", label = "Recipe tags", tip = "Tags on the recipe list. Beside a recipe in your profession window: MAKE NOW and how many, LATER, KEEP (a later step uses it), SELL or ON GEAR (an enchant).", tab = "Overlays" },
})

-- ---- item tooltip: which recipe (in a profession you have) uses this material ----
local haveAt, haveList
local SKILLUP = { "orange: best skill-ups", "yellow: good skill-ups", "green: slow skill-ups", "grey: no skill-ups" }
-- how an item is gained, as lines: vendor and price, drops, disenchanting, the Auction House (only what is known; nothing is guessed)
function O.GainLines(id, noAH)      -- noAH: the price rows of the tooltip say it already
  local got = {}
  local V = ns.Vendors
  local v = V and V.Available and V.Available() and V.For(id, 1)[1]
  if v then got[#got + 1] = ("Vendor: %s, %s%s"):format(v.name or "?", v.zone or "?", (tonumber(v.price) or 0) > 0 and (", " .. A.Money(v.price, "icons")) or "") end
  local drops = ns.Track and ns.Track.Sources and ns.Track.Sources(id) or {}
  if #drops > 0 then
    local t = {}; for i = 1, math.min(2, #drops) do t[#t + 1] = ("%s %d%%"):format(drops[i][1] or "?", drops[i][2] or 0) end
    got[#got + 1] = "Drops: " .. table.concat(t, ", ")
  elseif ns.FDB and ns.FDB.Ready and ns.FDB.Ready() then
    local fs = ns.FDB.Sources(id); table.sort(fs or {}, function(a, b) return a.chance > b.chance end)
    local t = {}; for i = 1, math.min(2, #(fs or {})) do local n = ns.FDB.Npc(fs[i].npc); if n then t[#t + 1] = ("%s %d%%"):format(n, math.floor(fs[i].chance * 100 + .5)) end end
    if #t > 0 then got[#got + 1] = "Drops: " .. table.concat(t, ", ") end
  end
  local de = ns.DeSeed and ns.DeSeed.From and ns.DeSeed.From(id)
  if de then got[#got + 1] = "Disenchant: " .. de end
  local ah = ns.Prices and ns.Prices.Own and ns.Prices.Own(id)
  if ah and ah > 0 and noAH then if #got == 0 then got[1] = "Auction House" end
  elseif ah and ah > 0 then got[#got + 1] = "Auction House: about " .. A.Money(ah, "icons") end
  if #got == 0 then got[1] = "Not known where it comes from yet" end
  return got
end
-- who has it: every character's bags, bank and mail (from Account items)
function O.OwnedLines(id)
  local out = {}
  local I = ns.Inv
  if I and I.Count then
    local ok, total, list = pcall(I.Count, id)
    if ok and type(list) == "table" then
      for _, r in ipairs(list) do
        local p = {}
        if (r.bags or 0) > 0 then p[#p + 1] = "bags " .. r.bags end
        if (r.bank or 0) > 0 then p[#p + 1] = "bank " .. r.bank end
        if (r.mail or 0) > 0 then p[#p + 1] = "mail " .. r.mail end
        out[#out + 1] = ("%s%s: %s"):format(r.name or "?", r.me and " (this one)" or "", table.concat(p, ", "))
      end
    end
  end
  if #out == 0 then local n = A.ItemCount(id) or 0; out[1] = n > 0 and ("You have " .. n .. " in your bags") or "None owned" end
  return out
end
-- short "where it is": bags, bank, mail on this character and totals on alts
function O.HaveWhere(id)
  local I = ns.Inv
  if not (I and I.Count and id) then return nil end
  local ok, _, list = pcall(I.Count, id)
  if not (ok and type(list) == "table") then return nil end
  local p = {}
  for _, r in ipairs(list) do
    if r.me then
      if (r.bags or 0) > 0 then p[#p + 1] = "bags " .. r.bags end
      if (r.bank or 0) > 0 then p[#p + 1] = "bank " .. r.bank end
      if (r.mail or 0) > 0 then p[#p + 1] = "mail " .. r.mail end
    else
      local t = (r.bags or 0) + (r.bank or 0) + (r.mail or 0)
      if t > 0 then p[#p + 1] = (r.name or "alt") .. " " .. t end
    end
  end
  return #p > 0 and table.concat(p, ", ") or nil
end
-- the recipe in the open profession window of the modern game: { id, learned, can (how many your materials allow), enchant, why }, or nil when the window is not that kind
local idByName = {}
function O.Recipe(name, sp)
  local T = _G.C_TradeSkillUI; if not (name and T and T.GetRecipeInfo and T.CraftRecipe) then return nil end
  local function look(id) local i = A.Safe(T.GetRecipeInfo, id); if type(i) == "table" and type(i.name) == "string" and not A.IsSecret(i.name) and (i.name == name or id == sp) then return i end end
  local id = idByName[name] or sp; local info = id and look(id)
  if not info then
    for _, x in ipairs(A.Safe(T.GetAllRecipeIDs) or {}) do local i = look(x); if i then id, info = x, i; if i.learned == true then break end end end
  end
  if not info then return nil end
  idByName[name] = id
  local can = A.Num(info.numAvailable); if (not can or can < 1) and T.GetCraftableCount then can = A.Num(A.Safe(T.GetCraftableCount, id)) or can end
  local sch = T.GetRecipeSchematic and A.Safe(T.GetRecipeSchematic, id, false); local E = _G.Enum and _G.Enum.TradeskillRecipeType
  return { id = id, learned = info.learned ~= false, can = can, enchant = info.isEnchantingRecipe == true or (type(sch) == "table" and E and E.Enchant ~= nil and sch.recipeType == E.Enchant) or false, why = type(info.disabledReason) == "string" and not A.IsSecret(info.disabledReason) and info.disabledReason ~= "" and info.disabledReason or nil }
end
-- craft the recipe by name in the open profession window (count = number to make)
function O.Craft(name, count, sp)
  if not name then return end
  count = math.max(1, math.floor(tonumber(count) or 1))
  -- 5.0.707: this game crafts through C_TradeSkillUI; the old calls below do not exist here, so the buttons did nothing
  local T, r = _G.C_TradeSkillUI, O.Recipe(name, sp); O.lastCraft = { name = name, count = count, r = r }
  if r then
    if not r.learned then ns.Say("You have not learned " .. name .. " yet."); return end
    if r.can and r.can < 1 then ns.Say("You are missing materials for " .. name .. "."); return end
    if r.can and count > r.can then count = r.can end
    if count > 999 then count = 999 end
    if T.OpenRecipe then pcall(T.OpenRecipe, r.id) end      -- the game's window shows the same recipe
    if r.enchant then count = 1 end      -- an enchant needs an item: the game hands you the cursor, or you pick the item in its window
    local ok, e = pcall(T.CraftRecipe, r.id, count); O.lastCraft.ok, O.lastCraft.err, O.lastCraft.n = ok, not ok and tostring(e) or nil, count
    if not ok then ns.Say("The game refused " .. name .. ". Use the button in its own window.")
    elseif r.enchant then ns.Sched.After(.3, function()
      if A.Yes(_G.SpellIsTargeting) then ns.Say("Click the item to enchant.") elseif not A.Safe(_G.UnitCastingInfo, "player") then ns.Say("Pick the item in the game's window (Select item), then press Enchant there.") end end) end
    return
  end
  local n = A.Num(A.Safe(_G.GetNumTradeSkills)) or 0
  for i = 1, n do
    local nm, typ, avail = A.Safe(_G.GetTradeSkillInfo, i)
    if nm == name and typ ~= "header" then
      if _G.SelectTradeSkill then pcall(_G.SelectTradeSkill, i) end
      local can = tonumber(avail) or 0
      if count > can and can > 0 then count = can end
      if can == 0 then if ns.Say then ns.Say("You are missing materials for " .. name .. ".") end return end
      pcall(_G.DoTradeSkill, i, count); return
    end
  end
  local c = A.Num(A.Safe(_G.GetNumCrafts)) or 0
  for i = 1, c do
    local nm, _, typ = A.Safe(_G.GetCraftInfo, i)
    if nm == name or (type(nm) == "string" and nm:find(name, 1, true)) then
      if _G.SelectCraft then pcall(_G.SelectCraft, i) end
      pcall(_G.DoCraft, i); return
    end
  end
  if ns.Say then ns.Say(name .. " is not in the open profession window.") end
end
-- the item's own tooltip, then who has it and how to get it
function O.ItemTip(owner, id, name, need)
  if not (GameTooltip and id) then return end
  O.tipOwner = owner      -- this tooltip lists how to get it below, so the Gained lines stay out of it
  GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
  local ok = pcall(GameTooltip.SetHyperlink, GameTooltip, "item:" .. id)
  if not ok then GameTooltip:SetText(tostring(name or "Item"), 1, 1, 1) end
  GameTooltip:AddLine(" ")
  local own = O.OwnedLines(id)
  if need then GameTooltip:AddDoubleLine("Needed: " .. need, #own == 1 and own[1] or " ", 1, .82, 0, .85, .85, .85) end
  if #own > 1 or not need then GameTooltip:AddLine("Where it is", .6, .85, 1); for _, l in ipairs(own) do GameTooltip:AddLine("  " .. l, .85, .85, .85, true) end end
  GameTooltip:AddLine("How to get it", .6, .85, 1)
  local sh = _G.IsShiftKeyDown and _G.IsShiftKeyDown()
  for _, l in ipairs(O.GainLines(id, ns.ItemTip and ns.ItemTip.PricesOn and ns.ItemTip.PricesOn())) do if not (sh and l:find("^Drops: ")) then GameTooltip:AddLine("  " .. l, .85, .85, .85, true) end end
  GameTooltip:Show()
end
ns.Tips.Add("item", "profuse", function(tt, data, out)
  if not on("cookTip") or not ns.Modules.IsOn("professions") then return end
  local link = data and data.link; if type(link) ~= "string" then return end
  local id = tonumber(link:match("item:(%d+)")); if not id or not P.Available() then return end
  local now = _G.GetTime and _G.GetTime() or 0
  if not haveList or not haveAt or now - haveAt > 10 then haveList, haveAt = P.Have(), now end
  local lines, isRe = {}, false
  for _, h in ipairs(haveList) do
    local g = ns.ProfData and ns.ProfData[h.key]
    for _, st in ipairs(g and g.steps or {}) do
      for _, r in ipairs(st.re or {}) do
        if r[3] == id then isRe = true end
        if r[3] == id and #lines < 2 then
          local how
          if h.rank < (st.f or 0) then how = ("from skill %d (you %d)"):format(st.f, h.rank)
          else how = SKILLUP[(h.rank < (st.y or 0)) and 1 or (h.rank < (st.gn or 0)) and 2 or (h.rank < (st.gr or 0)) and 3 or 4] end
          lines[#lines + 1] = ("%s: %s, %s (%d in bags, %d each)"):format(h.name, st.r or "recipe", how, A.ItemCount(id) or 0, r[2] or 1)
        end
      end
    end
  end
  for _, l in ipairs(lines) do ns.Tips.Line(out, "Mentor: " .. l, nil, .95, .8, .45) end
  -- how a reagent is gained: vendor and price, drops, disenchanting, the Auction House (only what is known; nothing is guessed)
  if isRe and on("gainTip") and not (tt and O.tipOwner and tt.GetOwner and A.Safe(tt.GetOwner, tt) == O.tipOwner) then
    local short = ns.Modules.IsOn("worth") and S.Get("worth", "fdbShort") ~= false      -- "Dropped by 94, sold by 30" says it already
    for _, l in ipairs(O.GainLines(id)) do if not (short and (l:find("^Drops: ") or l:find("^Auction House"))) then ns.Tips.Line(out, "Gained: " .. l, nil, .6, .85, .95) end end
  end
end, 25)

-- ---- what your professions still need, over every profession you have ----
local allCache, allAt
function P.AllNeeds()
  local now = _G.GetTime and _G.GetTime() or 0
  if allCache and allAt and now - allAt < 1 then return allCache end
  local out = {}
  if P.Available() then
    for _, h in ipairs(P.Have()) do
      if h.rank < 300 then
        for _, e in ipairs(P.Needs(h.key, h.rank, h.max, true)) do
          local o = out[e.name]
          if o then o.need = o.need + e.need; o.lack = o.lack + e.lack; if e.lack > 0 then o.profs[#o.profs + 1] = h.name end else out[e.name] = { name = e.name, need = e.need, lack = e.lack, have = e.have, vendor = e.vendor, prof = h.name, profs = { h.name } } end
        end
      end
    end
  end
  allCache, allAt = out, now
  return out
end

-- ---- vendor ----
local function merchantName(i)
  local link = A.Safe(_G.GetMerchantItemLink, i)
  if str(link) then return link:match("%[(.-)%]"), tonumber(link:match("item:(%d+)")) end
end
local tags, win, rows = {}, nil, {}
local function hideVendor()
  for _, o in pairs(tags) do o:Hide() end
  if win then win:Hide() end
end
local function coins(c) return (A.Money and A.Money(c, "colour")) or tostring(c) end
-- how many a click would buy and what it costs: price and bundle size come from the vendor's own listing
local function listing(i)
  local price, batch, stock
  if ns.Api.Old.GetMerchantItemInfo then local _, _, p, q, n = A.Safe(ns.Api.Old.GetMerchantItemInfo, i); price, batch, stock = tonumber(p), tonumber(q), tonumber(n) end
  if (not price) and _G.C_MerchantFrame and _G.C_MerchantFrame.GetItemInfo then local d = A.Safe(_G.C_MerchantFrame.GetItemInfo, i); if type(d) == "table" then price, batch, stock = tonumber(d.price), tonumber(d.stackCount), tonumber(d.numAvailable) end end
  return price or 0, math.max(1, batch or 1), stock
end
function O.BuyCount(it)
  if not (it and it.i and it.e) then return nil end
  local lack = tonumber(it.e.lack) or 0; if lack <= 0 then return nil end
  local price, batch, stock = listing(it.i)
  local buys = math.ceil(lack / batch)                       -- price is per bundle
  if stock and stock >= 0 and buys > stock then buys = stock end      -- a limited item: no more than the vendor has
  if buys <= 0 then return nil end
  return buys * batch, price * buys, buys, batch
end
function O.BuyExact(it)
  if not (_G.BuyMerchantItem and _G.MerchantFrame and _G.MerchantFrame.IsShown and _G.MerchantFrame:IsShown()) then return false, "Open the vendor window first." end
  local n, cost, buys, batch = O.BuyCount(it); if not n then return false, "The vendor has none left." end
  local link = A.Safe(_G.GetMerchantItemLink, it.i)
  if not (str(link) and link:find(it.name, 1, true)) then return false, "The vendor's list changed. Point at the row again." end      -- the row must still be that item
  local money = tonumber(A.Safe(_G.GetMoney)) or 0
  if cost > money then return false, ("%d %s costs %s and you have %s."):format(n, it.name, coins(cost), coins(money)) end
  if batch > 1 then for _ = 1, math.min(buys, 60) do pcall(_G.BuyMerchantItem, it.i, 1) end
  else
    local max = tonumber(_G.GetMerchantItemMaxStack and A.Safe(_G.GetMerchantItemMaxStack, it.i)) or 1; if max < 1 then max = 1 end
    local left, guard = n, 0
    while left > 0 and guard < 60 do local q = math.min(left, max); pcall(_G.BuyMerchantItem, it.i, q); left = left - q; guard = guard + 1 end
  end
  ns.Say(("Bought %d %s for %s."):format(n, it.name, coins(cost)))
  return true
end
local function paintWin(items, vname)
  if not win then
    win = W.New({ key = "profbuy", title = "Buy here for your professions", w = 350, h = 120 })
    win:SetScript("OnHide", function() end)
  end
  for _, r in ipairs(rows) do r:Hide() end
  local y = 0
  for k, it in ipairs(items) do
    if k > 8 then break end
    local r = rows[k]
    if not r then
      r = CreateFrame("Button", nil, win.body); r:SetSize(326, 22)
      r.icon = r:CreateTexture(nil, "ARTWORK"); r.icon:SetSize(20, 20); r.icon:SetPoint("LEFT", 0, 0)
      r.text = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); r.text:SetPoint("LEFT", r.icon, "RIGHT", 6, 0); r.text:SetWidth(298); r.text:SetJustifyH("LEFT"); r.text:SetWordWrap(false)
      r:SetScript("OnLeave", function() if _G.GameTooltip then GameTooltip:Hide() end end)
      r:SetScript("OnEnter", function(s)
        if not (_G.GameTooltip and s.it) then return end
        local e = s.it.e
        GameTooltip:SetOwner(s, "ANCHOR_LEFT"); GameTooltip:AddLine(s.it.name, 1, 1, 1)
        GameTooltip:AddLine(e.recipe and ("Buy this: it teaches your next " .. tostring(e.prof) .. " step.") or ("Buy %d (need %d, have %d) for your %s."):format(e.lack, e.need, tonumber(e.have) or 0, e.prof), .4, 1, .4, true)
        GameTooltip:AddLine("Sold by: " .. (s.vname or "this vendor"), .85, .85, .85)
        local sv = ns.Vendors and ns.Vendors.Available() and ns.Vendors.For(s.it.name, 4)
        if sv and #sv > 0 then
          local shown
          for _, v in ipairs(sv) do if v.name ~= s.vname then if not shown then GameTooltip:AddLine("Also sold by:", .7, .85, 1); shown = true end GameTooltip:AddLine("  " .. ns.Vendors.Line(v), .8, .8, .8, true) end end
        end
        if e.vendor then GameTooltip:AddLine("Price: " .. coins(e.vendor) .. " each", .85, .85, .85) end
        if not e.recipe and e.lack > 0 then local n, cost = O.BuyCount(s.it); if n then GameTooltip:AddLine(("Click: buy %d%s."):format(n, cost and (" for " .. coins(cost)) or ""), .4, 1, .4, true) end end
        GameTooltip:Show()
      end)
      -- 5.0.791: a click buys exactly what is still missing (bundles round up to whole bundles)
      r:SetScript("OnClick", function(s)
        local it = s.it; if not it or it.e.recipe or (it.e.lack or 0) <= 0 then return end
        local done, why = O.BuyExact(it)
        if not done and why then ns.Say(why) end
        if _G.GameTooltip then GameTooltip:Hide() end
      end)
      rows[k] = r
    end
    r.it, r.vname = it, vname
    local tex
    local link = A.Safe(_G.GetMerchantItemLink, it.i)
    if str(link) and ns.Api.Old.GetItemInfoInstant then tex = select(5, A.Safe(ns.Api.Old.GetItemInfoInstant, link)) end
    if not tex and ns.Api.Old.GetMerchantItemInfo then tex = select(2, A.Safe(ns.Api.Old.GetMerchantItemInfo, it.i)) end      -- the vendor listing's own icon when the item is not known to the client yet
    r.icon:SetTexture(tex or "Interface\\Icons\\INV_Misc_QuestionMark")
    local pl = {}; for _, pn in ipairs(it.e.profs or { it.e.prof }) do local dup; for _, q in ipairs(pl) do if q == pn then dup = true end end if not dup and pn then pl[#pl + 1] = pn end end
    r.text:SetText(("%s%s|r  %s  |cff9aa0b0for %s|r"):format(it.e.lack > 0 and "|cff66ff66" or "|cffa8adb8", it.e.recipe and "Buy recipe" or (it.e.lack > 0 and ("Buy " .. it.e.lack) or "Enough"), it.name, #pl > 0 and table.concat(pl, ", ") or "your professions"))
    r:ClearAllPoints(); r:SetPoint("TOPLEFT", 0, -y); r:Show(); y = y + 24
  end
  win.fullH = math.max(80, 44 + y + 10); win:Apply(); win:Show()
end
function O.PaintVendor()
  local mf = _G.MerchantFrame
  if not (mf and mf.IsShown and mf:IsShown() == true) or not (on("vendorTags") or on("vendorWin")) or not ns.Modules.IsOn("professions") then hideVendor(); return end
  local need = P.AllNeeds()
  -- 5.0.426: the recipe, pattern or formula the current step wants, when this vendor sells it
  do
    local sold = {}
    local n0 = A.Num(A.Safe(_G.GetMerchantNumItems)) or 0
    for i = 1, math.min(n0, 150) do local nm = merchantName(i); if nm then sold[nm] = true end end
    for _, h in ipairs(P.Have()) do
      local cur = P.Current(h.key, h.rank, h.max)
      if cur and cur.learn ~= "auto" and cur.learn ~= "trainer" and cur.r then
        local known = cur.sp and (_G.IsPlayerSpell and A.Safe(_G.IsPlayerSpell, cur.sp) or (_G.IsSpellKnown and A.Safe(_G.IsSpellKnown, cur.sp)))
        if known ~= true then
          for _, pre in ipairs({ "Recipe: ", "Pattern: ", "Formula: " }) do
            local nm = pre .. cur.r
            if sold[nm] and not need[nm] then need[nm] = { lack = 1, need = 1, have = 0, prof = h.name, recipe = true } end
          end
        end
      end
    end
  end
  if not next(need) then hideVendor(); return end
  local per, page = tonumber(_G.MERCHANT_ITEMS_PER_PAGE) or 10, tonumber(mf.page) or 1
  local count = A.Num(A.Safe(_G.GetMerchantNumItems)) or 0
  local items, seen = {}, {}
  for i = 1, math.min(count, 150) do
    local name = merchantName(i)
    if name and need[name] and need[name].lack > 0 and not seen[name] then seen[name] = true; items[#items + 1] = { i = i, name = name, e = need[name] } end
  end
  for _, o in pairs(tags) do o:Hide() end
  if on("vendorTags") then
    for i = 1, per do
      local btn = _G["MerchantItem" .. i .. "ItemButton"] or _G["MerchantItem" .. i]
      if btn and btn.IsShown and btn:IsShown() == true then
        local name = merchantName((page - 1) * per + i); local e = name and need[name]
        if e then
          local o = tags[i]
          if not o then
            o = CreateFrame("Frame", nil, UIParent); o:EnableMouse(false); o:SetFrameStrata("DIALOG"); o:SetSize(48, 13)
            o.bg = o:CreateTexture(nil, "BACKGROUND"); o.bg:SetAllPoints(); o.bg:SetColorTexture(0, 0, 0, .75)
            o.fs = o:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall"); o.fs:SetPoint("CENTER"); tags[i] = o
          end
          o.fs:SetText(e.recipe and "Learn" or (e.lack > 0 and ("Buy " .. e.lack) or "Enough")); o.fs:SetTextColor(e.lack > 0 and .4 or .6, e.lack > 0 and 1 or .8, e.lack > 0 and .4 or .6)
          o:SetFrameLevel((btn:GetFrameLevel() or 1) + 8); o:ClearAllPoints(); o:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -3, 3); o:Show()
        end
      end
    end
  end
  if on("vendorWin") and #items > 0 then
    local vname = A.Safe(_G.UnitName, "npc")
    paintWin(items, str(vname) and vname or nil)
    if win and mf.GetRight and not win.am5Placed then win.am5Placed = true; win:ClearAllPoints(); win:SetPoint("TOPLEFT", mf, "TOPRIGHT", 6, 0) end
  elseif win then win:Hide() end
end

-- ---- profession window ----
local marks = {}
local out, budget = {}, { n = 0 }
local function plain(t)
  t = t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", "")
  return (t:gsub("%s*%[%d+%]%s*$", ""):gsub("%s*%(%d+%)%s*$", ""):gsub("^%s+", ""):gsub("%s+$", ""))
end
local function collect(f, depth)
  if depth > 9 or budget.n <= 0 then return end
  local rg = { f:GetRegions() }
  for i = 1, #rg do
    local r = rg[i]; budget.n = budget.n - 1
    if r.GetObjectType and r:GetObjectType() == "FontString" and r.IsVisible and r:IsVisible() then out[#out + 1] = r end
  end
  local ch = { f:GetChildren() }
  for i = 1, #ch do local c = ch[i]; if c.IsShown and c:IsShown() then collect(c, depth + 1) end end
end
local function openFrame() for _, n in ipairs(FRAMES) do local f = _G[n]; if f and f.IsShown and f:IsShown() then return f end end end
local function openKey(f, texts)
  local D = ns.ProfData
  do   -- the game's "Professions" overview page lists every profession at once: no single profession is open
    local hasTitle, seen, n = false, {}, 0
    for _, r in ipairs(texts) do
      local t = r:GetText()
      if str(t) then
        if t == "Professions" then hasTitle = true end
        for _, k in ipairs(KEYS) do if D[k] and t == D[k].name and not seen[k] then seen[k] = true; n = n + 1 end end
      end
    end
    if hasTitle and n >= 2 then return nil end
  end
  local name
  if f and f.GetName and f:GetName() == "ClassTrainerFrame" and _G.GetTrainerServiceSkillLine then local n = A.Safe(_G.GetTrainerServiceSkillLine, 1); if str(n) then name = n end end
  local T = _G.C_TradeSkillUI
  if T and T.GetBaseProfessionInfo then local p = A.Safe(T.GetBaseProfessionInfo); if type(p) == "table" and str(p.professionName) then name = p.professionName end end
  if not name and _G.GetTradeSkillLine then local n = A.Safe(_G.GetTradeSkillLine); if str(n) then name = n end end
  if not name and _G.GetCraftDisplaySkillLine then local n = A.Safe(_G.GetCraftDisplaySkillLine); if str(n) then name = n end end
  for _, k in ipairs(KEYS) do if name and D[k] and name:find(D[k].name, 1, true) then return k end end
  for _, r in ipairs(texts) do local t = r:GetText(); if str(t) then for _, k in ipairs(KEYS) do if D[k] and t == D[k].name then return k end end end end
end
local function newMark()
  local m = CreateFrame("Frame", nil, UIParent); m:EnableMouse(false); m:SetFrameStrata("DIALOG"); m:SetSize(10, 14)
  m.fs = m:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall"); m.fs:SetPoint("LEFT"); return m
end
local function hideMarks(from) for i = from, #marks do marks[i]:Hide() end end
-- what each recipe in the open window gets: { [recipe name] = "MAKE NOW x44 KEEP" ... }
function O.Labels(key, skill, maxRank, trainer)
  local D = ns.ProfData; local label = {}
  local step, idx = P.Current(key, skill, maxRank)
  if not step or step.train then return label end
  local all = D[key].steps or {}
  local function add(n, t) label[n] = label[n] and (label[n] .. "  " .. t) or t end
  add(step.r, trainer and "LEARN THIS" or ("MAKE NOW x" .. P.Remaining(step, skill)))
  if step.alt then add(step.alt, "ALT") end
  local nx; for i = (idx or 0) + 1, #all do if not all[i].train then nx = all[i]; break end end
  if nx then add(nx.r, "LATER") end
  local later = {}
  for i = (idx or 0) + 1, #all do local st = all[i]; if st and not st.train and st.re then for _, r in ipairs(st.re) do later[r[1]] = true end end end
  for _, e in ipairs(P.Needs(key, skill, maxRank)) do
    if e.bolt and e.lack > 0 then add(e.name, "MAKE 1ST x" .. e.lack) end
  end
  if later[step.r] then add(step.r, "KEEP")
  elseif step.n ~= 1 then add(step.r, step.r:find("^Enchant ") and "ON GEAR" or "SELL") end
  return label
end
function O.PaintTrade()
  local f = openFrame()
  O.curKey = nil
  if not f or not (on("recipeTags") or on("sidePanel")) or not ns.Modules.IsOn("professions") then hideMarks(1); return end
  for i = #out, 1, -1 do out[i] = nil end
  budget.n = 1800; collect(f, 0)
  local key = openKey(f, out)
  if not key or not P.Available() then hideMarks(1); return end
  local skill, maxRank = P.Skill(key)
  if not skill then hideMarks(1); return end
  O.curKey, O.curFrame = key, f
  if not on("recipeTags") then hideMarks(1); return end
  local label = O.Labels(key, skill, maxRank, f.GetName and f:GetName() == "ClassTrainerFrame")
  local top, bot = f.GetTop and f:GetTop(), f.GetBottom and f:GetBottom()
  local used, seen = 0, {}
  local fl, fr = f.GetLeft and f:GetLeft(), f.GetRight and f:GetRight()
  for _, r in ipairs(out) do
    local t = r:GetText()
    local lab = str(t) and label[plain(t)]
    if lab and not seen[plain(t)] then
      local rt, rb = r:GetTop(), r:GetBottom()
      local rl = r.GetLeft and r:GetLeft()
      -- only the recipe list on the left: the same name is also the big title of the detail pane (right side), which must not get a second tag
      local listSide = not (fl and fr and rl) or rl < fl + (fr - fl) * 0.5
      if listSide and rt and rb and top and bot and rt <= top and rb >= bot then
        seen[plain(t)] = true
        used = used + 1
        local m = marks[used]; if not m then m = newMark(); marks[used] = m end
        local col = lab:find("^MAKE") and { .4, 1, .4 } or lab == "LATER" and { 1, .8, .2 } or { .5, .8, 1 }
        m.fs:SetText(lab); m.fs:SetTextColor(col[1], col[2], col[3])
        -- 5.0.415: long recipe names leave no room: shorten the tag, then keep only its first word, so it never sits on the name
        local nameW, rowW = tonumber(r:GetStringWidth()) or 0, (r.GetParent and r:GetParent() and tonumber(r:GetParent():GetWidth())) or 0
        if rowW > 150 and nameW + (tonumber(m.fs:GetStringWidth()) or 0) + 16 > rowW then
          local short = lab:gsub("MAKE NOW", "NOW"):gsub("MAKE 1ST", "1ST"):gsub("ON GEAR", "GEAR")
          m.fs:SetText(short)
          if nameW + (tonumber(m.fs:GetStringWidth()) or 0) + 16 > rowW then m.fs:SetText(short:match("^%S+"):sub(1, 1)) end
        end
        -- 5.0.408: the game draws the "[3]" count after the name, so the tag sits at the right edge of the row (never on the name or the count)
        local par = r.GetParent and r:GetParent(); local pw = par and par.GetWidth and tonumber(par:GetWidth()) or 0
        m:ClearAllPoints()
        m.fs:ClearAllPoints()
        if par and pw > 150 then m:SetPoint("RIGHT", par, "RIGHT", -6, 0); m.fs:SetPoint("RIGHT", m, "RIGHT", 0, 0)
        else m:SetPoint("LEFT", r, "LEFT", math.min((tonumber(r:GetStringWidth()) or 0) + 40, 260), 0); m.fs:SetPoint("LEFT", m, "LEFT", 0, 0) end
        m:Show()
      end
    end
  end
  hideMarks(used + 1)
end

-- ---- the side panel (ported from the 4.6 ProfGuide panel): a small window beside the game's profession window with what to do next for the profession that is open ----
local sideWin
local function money2(c) return (A.Money and A.Money(c, "colour")) or tostring(c) end
local RANKS = { "Apprentice", "Journeyman", "Expert", "Artisan", "Master" }
-- where a recipe you do not know yet is learned: the trainer for your skill, or where its pattern / formula comes from
function O.LearnLine(key, step, skill, sure)
  if not step or step.learn == "auto" then return nil end
  if not sure and _G.C_TradeSkillUI and step.sp then local i = A.Safe(_G.C_TradeSkillUI.GetRecipeInfo, step.sp); if type(i) == "table" and i.learned == true then return nil end end      -- the game says you know it
  local known = step.sp and (_G.IsPlayerSpell and A.Safe(_G.IsPlayerSpell, step.sp) or (_G.IsSpellKnown and A.Safe(_G.IsSpellKnown, step.sp)))
  if known == true and not sure then return nil end
  if step.learn == "trainer" then
    local rank = RANKS[math.min(#RANKS, math.floor(((step.f or skill or 1)) / 75) + 1)]
    local zone = A.Str and A.Str(A.Safe(_G.GetZoneText)) or nil
    local tr = P.Trainers(key, rank); local pick = tr[1]
    for _, t in ipairs(tr) do if t.zone == zone then pick = t; break end end
    if pick then return ("%s trainer: %s, %s%s"):format(rank, pick.name, pick.zone or "?", (pick.where and pick.where ~= "") and (" " .. pick.where) or ""), function() P.LeadTrainer(pick) end end
    return rank .. " trainer"
  end
  for _, pre in ipairs({ "Formula: ", "Pattern: ", "Recipe: " }) do
    local v = ns.Vendors and ns.Vendors.Available and ns.Vendors.Available() and ns.Vendors.For(pre .. step.r, 1)[1]
    if v then
      return ("buy the %s from %s, %s"):format(pre:gsub(": ", ""):lower(), v.name or "?", v.zone or "?"), function()
        if ns.Vendors and ns.Vendors.Open then pcall(ns.Vendors.Open, v) end
        if not (ns.Places and ns.Places.Lead) then ns.Load("world") end
        if ns.Places and ns.Places.Lead and v.map and v.x and v.y then ns.Places.Lead({ label = v.name, map = v.map, get = function() return v.x, v.y end }) elseif ns.Say then ns.Say("No map position for " .. tostring(v.name) .. ".") end
      end
    end
  end
  return "found as a pattern or formula: dropped, quest reward or sold by a vendor (not known where yet)"
end
-- where to get one reagent, in a few words: the nearest vendor with its zone, or how it is usually found
function O.WhereLine(e)
  local v = ns.Vendors and ns.Vendors.Available and ns.Vendors.Available() and ns.Vendors.For(e.name, 1)[1]
  if v then return ("vendor %s, %s"):format(v.name or "?", v.zone or "?") end
  return P.SrcShort(e)
end
function O.IconOf(id) local f = (_G.C_Item and _G.C_Item.GetItemIconByID) or ns.Api.Old.GetItemIcon; local ok, t = pcall(f, id); return ok and t or nil end
-- 5.0.815 the panel as cards: each profession has its own colour
local TINT = { COOKING = { 1, .6, .25 }, FISHING = { .3, .7, 1 }, FIRSTAID = { .95, .35, .35 }, ALCHEMY = { .35, .85, .6 }, BLACKSMITHING = { .65, .72, .85 }, ENCHANTING = { .72, .5, 1 }, ENGINEERING = { 1, .8, .3 }, LEATHERWORKING = { .85, .6, .38 }, TAILORING = { .95, .55, .8 }, MINING = { .9, .58, .4 }, SMELTING = { .9, .58, .4 }, HERBALISM = { .5, .85, .35 }, SKINNING = { .8, .65, .5 } }
local RED, GREEN, GOLD, BLUE = { 1, .5, .38 }, { .4, .9, .45 }, { 1, .8, .25 }, { .55, .8, 1 }
local LOn = function(k) return W.LineOn("professions", k) end
local function vendorGo(v)
  return v and function()
    if ns.Vendors.Open then pcall(ns.Vendors.Open, v) end
    if not (ns.Places and ns.Places.Lead) then ns.Load("world") end
    if ns.Places and ns.Places.Lead and v.map and v.x and v.y then ns.Places.Lead({ label = v.name, map = v.map, get = function() return v.x, v.y end }) end
  end or nil
end
local function up1(t) return type(t) == "string" and t:sub(1, 1):upper() .. t:sub(2) or t end
local function stepIcon(st) return st and ((st.it and O.IconOf(st.it)) or (st.sp and A.SpellIcon(st.sp))) or nil end
-- the card for a rank to train: who or what teaches it, where, and a click that leads there
local function trainCard(key, st, now)
  local T = P.Teacher and P.Teacher(key, st); local n = T and T.list and T.list[1]; local lv = tonumber(st.lvl) or 0
  local tag = T and (T.how == "book" and "BUY" or T.how == "quest" and "QUEST") or "TRAIN"
  return { k = "line", tag = tag, col = RED, hot = now, a = (tag ~= "TRAIN" and T.item) or tostring(st.train), b = n and ("%s, %s%s"):format(tostring(n.name), (n.zone and n.zone ~= "None" and n.zone or "a trainer"), n.place and (", " .. n.place) or n.listedAs and (" (a " .. n.listedAs .. " trainer)") or "") or "At a trainer",
    r = now and "Now" or lv > 0 and ("Level " .. lv) or nil, go = n and function() P.LeadTrainer(n) end or nil,
    tip = ("%s%s. Until then your skill stops at the cap.%s"):format(tag ~= "TRAIN" and ("Teaches " .. tostring(st.train)) or "The next rank of this profession", lv > 0 and (", needs level " .. lv) or "", n and " Click: an arrow leads you there." or "") }
end
-- what the panel shows, in order. Every kind of line keeps its own switch
function O.SideCards(key)
  local skill, maxRank = P.Skill(key); if not skill then return nil end
  maxRank = tonumber(maxRank) or 75
  local C, H = {}, { skill = skill, max = maxRank }
  local cur, idx = P.Current(key, skill, maxRank); H.cur = cur
  local nt = P.NextTrain and P.NextTrain(key, maxRank)
  if not cur then H.a, H.b = "Done", "Maxed for this rank"; H.done = true; return C, H end
  if cur.train then
    H.a, H.b = "Train", tostring(cur.train); if LOn("trainer") then C[1] = trainCard(key, cur, true) end
    return C, H
  end
  if LOn("step") then
    local n = P.Remaining(cur, skill); H.a = cur.r:find("^Enchant ") and ("Cast " .. n) or ("Make " .. n); H.b = (cur.r:gsub("^Enchant ", "")); H.c = ("%d-%d"):format(math.max(skill, cur.f or skill), cur.t or skill)
  else H.a, H.b = "Skill " .. skill, "" end
  H.icon = stepIcon(cur); H.item = cur.it
  if LOn("chance") and cur.y and cur.gn and cur.gr and cur.gr > cur.y and skill < maxRank then H.chance = cur end
  -- the next rank can be learned before the cap is reached: then it comes first, or the skill-ups stop
  if nt and LOn("trainer") then
    local lv = tonumber(A.Safe(_G.UnitLevel, "player")) or 0
    if skill >= (tonumber(nt.need) or nt.at) and lv >= (tonumber(nt.lvl) or 0) then C[#C + 1] = trainCard(key, nt, true); H.warn = "Train now"
    elseif maxRank - skill <= 15 then C[#C + 1] = trainCard(key, nt, false) end
  end
  if LOn("source") then
    local ll, go = O.LearnLine(key, cur, skill)
    if ll then C[#C + 1] = { k = "line", tag = "LEARN", col = RED, a = cur.r, b = up1(ll), go = go, tip = "You do not know this recipe yet." .. (go and " Click: an arrow leads you there." or "") } end
  end
  if LOn("legacy") and ns.ProfLegacy then
    for _, l in ipairs(ns.ProfLegacy.Lines(key, skill)) do
      local a1 = tostring(l.a):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""); local b1 = l.b and tostring(l.b):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "") or nil
      C[#C + 1] = { k = "line", tag = l.act and "DO" or "LEGACY", col = l.act and GREEN or GOLD, a = up1((a1:gsub("^Legacy%s*", ""):gsub("^Do:%s*", ""))), b = up1(b1), tips = l.tip }
    end
  end
  local needs = P.Needs(key, skill, maxRank)
  if LOn("mats") and #needs > 0 then
    local first = true
    for _, e in ipairs(needs) do
      local have, lack = tonumber(e.have) or 0, tonumber(e.lack) or 0
      if lack > 0 or have > 0 then
        if first then C[#C + 1] = { k = "head", a = "Materials" }; first = false end
        local v = lack > 0 and ns.Vendors and ns.Vendors.Available and ns.Vendors.Available() and ns.Vendors.For(e.name, 1)[1] or nil
        local hw = have > 0 and O.HaveWhere(e.id) or nil
        C[#C + 1] = { k = "mat", icon = e.id and O.IconOf(e.id), item = e.id, name = e.name, need = e.need, have = have, lack = lack, a = e.name, go = vendorGo(v),
          b = lack > 0 and LOn("source") and ((e.vendor and (money2(e.vendor) .. "  ") or "") .. up1((tostring(O.WhereLine(e) or ""):gsub("^[Vv]endor ", "")))) or up1(hw), r = ("%d / %d"):format(math.min(have, e.need or have), e.need or have) }
      end
    end
  end
  if str(cur.note) and LOn("step") and not P.RecipeDone(cur) then 
    local note = cur.note; for _, e in ipairs(C) do if e.tag == "LEARN" then note = note:gsub("^Buy Recipe: .-%)%.?%s*", "") end end      -- the Learn card says where to buy it
    if note == "Cooking Fire" then note = "Needs a cooking fire" end
    if note ~= "" then C[#C + 1] = { k = "line", tag = "NOTE", col = GOLD, a = note } end
  end
  if LOn("keep") then
    local keep, sell = P.Keep(key, idx, cur, needs)
    if #keep > 0 then C[#C + 1] = { k = "line", tag = "KEEP", col = GOLD, a = table.concat(keep, ", "), tip = "Later steps use these: do not sell them." }
    elseif sell then local en = cur.r:find("^Enchant "); C[#C + 1] = { k = "line", tag = en and "GEAR" or "SELL", col = BLUE, a = en and "Put it on gear" or "Sell or wear what you make" } end
  end
  local nx = LOn("next") and P.Next(key, idx) or nil
  local tot = LOn("total") and P.Total(key, skill, maxRank) or {}
  if nx or #tot > 0 then C[#C + 1] = { k = "head", a = "After this" } end
  if nx then C[#C + 1] = { k = "mat", icon = stepIcon(nx), item = nx.it, name = nx.r, a = nx.r, b = nx.f and nx.t and ("Skill %d to %d"):format(nx.f, nx.t) or nil, r = (tonumber(nx.n) or 0) > 1 and ("x" .. P.Remaining(nx, nx.f)) or nil, plain = true } end
  if #tot > 0 then C[#C + 1] = { k = "grid", list = tot } end
  return C, H
end
local function fstr(f, tpl, just) local t = f:CreateFontString(nil, "OVERLAY", tpl or "GameFontHighlightSmall"); t:SetJustifyH(just or "LEFT"); t:SetWordWrap(false); return t end
local function cut(t) if t.SetTexCoord then t:SetTexCoord(.07, .93, .07, .93) end return t end
local function offTip() if GameTooltip then GameTooltip:Hide() end end
local function spark(f) local t = f:CreateTexture(nil, "OVERLAY", nil, 6); t:SetTexture("Interface\\CastingBar\\UI-CastingBar-Spark"); if t.SetBlendMode then t:SetBlendMode("ADD") end return t end
local function makeHero(par)
  local h = CreateFrame("Button", nil, par); h:SetHeight(106)
  h.bg = W.RTex(h, "BACKGROUND", 0, "card"); h.bg:SetAllPoints()
  h.wash = h:CreateTexture(nil, "BACKGROUND", nil, 2); h.wash:SetPoint("TOPLEFT", 3, -3); h.wash:SetPoint("BOTTOMRIGHT", -3, 3)
  h.top = h:CreateTexture(nil, "ARTWORK"); h.top:SetPoint("TOPLEFT", 8, 0); h.top:SetPoint("TOPRIGHT", -8, 0); h.top:SetHeight(2)
  h.ring = {}; for i, sz in ipairs({ 62, 52 }) do local t = W.RTex(h, "BORDER", i, "knob"); t:SetSize(sz, sz); t:SetPoint("CENTER", h, "TOPLEFT", 38, -36); h.ring[i] = t end
  h.ic = cut(h:CreateTexture(nil, "OVERLAY")); h.ic:SetSize(38, 38); h.ic:SetPoint("CENTER", h, "TOPLEFT", 38, -36)
  h.a = fstr(h, "GameFontNormalLarge"); h.a:SetPoint("TOPLEFT", 76, -10); h.b = fstr(h); h.b:SetPoint("TOPLEFT", 76, -31); h.c = fstr(h, "GameFontDisableSmall"); h.b:SetWordWrap(true); h.b:SetJustifyV("TOP"); h.c:SetPoint("BOTTOMLEFT", h.a, "BOTTOMRIGHT", 8, 1)
  h.chip = W.RTex(h, "BORDER", 2, "card"); h.chip:SetSize(66, 42); h.chip:SetPoint("TOPRIGHT", -8, -10)
  h.ce = h:CreateTexture(nil, "ARTWORK"); h.ce:SetHeight(2); h.ce:SetPoint("TOPLEFT", h, "TOPRIGHT", -68, -10); h.ce:SetPoint("TOPRIGHT", -14, -10)
  h.cv = fstr(h, "GameFontNormalLarge", "CENTER"); h.cv:SetPoint("TOP", h, "TOPRIGHT", -41, -17); h.cl = fstr(h, "GameFontDisableSmall", "CENTER"); h.cl:SetPoint("TOP", h, "TOPRIGHT", -41, -36); h.cl:SetText("Skill-up")
  h.track = W.RTex(h, "BORDER", 3, "card"); h.track:SetHeight(10); h.track:SetPoint("BOTTOMLEFT", 8, 8); h.track:SetPoint("BOTTOMRIGHT", -8, 8)
  h.fill = h:CreateTexture(nil, "ARTWORK", nil, 5); h.fill:SetHeight(6); h.fill:SetPoint("LEFT", h.track, "LEFT", 2, 0); h.spark = spark(h); h.spark:SetSize(16, 24); h.spark:SetPoint("CENTER", h.fill, "RIGHT", 0, 0)
  h.sl = fstr(h); h.sl:SetPoint("BOTTOMLEFT", 10, 20); h.sr = fstr(h, nil, "RIGHT"); h.sr:SetPoint("BOTTOMRIGHT", -10, 20)
  h:SetScript("OnEnter", function(s) if s.item then O.ItemTip(s, s.item, s.iname, nil) end end); h:SetScript("OnLeave", offTip)
  return h
end
-- the skill-up bar: orange, yellow, green, grey, with a lit marker at your skill
local function makeZones(par)
  local z = CreateFrame("Frame", nil, par); z:SetHeight(30); z.seg, z.lab = {}, {}
  for k = 1, 4 do z.seg[k] = z:CreateTexture(nil, "ARTWORK"); z.seg[k]:SetHeight(9) end
  z.gl = z:CreateTexture(nil, "ARTWORK", nil, 3); z.gl:SetHeight(4)
  for k = 1, 3 do z.lab[k] = fstr(z, "GameFontDisableSmall", "CENTER") end
  z.glow = spark(z); z.glow:SetSize(22, 32); z.mark = z:CreateTexture(nil, "OVERLAY", nil, 7); z.mark:SetColorTexture(1, 1, 1, 1); z.mark:SetSize(2, 15)
  z:EnableMouse(true); z:SetScript("OnEnter", function(s) if GameTooltip and s.tipText then GameTooltip:SetOwner(s, "ANCHOR_RIGHT"); GameTooltip:SetText(s.tipText, 1, 1, 1, 1, true); GameTooltip:Show() end end); z:SetScript("OnLeave", offTip)
  return z
end
local ZC = { { 1, .5, .25 }, { 1, .82, .1 }, { .35, .8, .35 }, { .5, .5, .54 } }
local function makeCard(par)
  local r = CreateFrame("Button", nil, par)
  r.bg = W.RTex(r, "BACKGROUND", 0, "card"); r.bg:SetAllPoints(); r.wash = r:CreateTexture(nil, "BACKGROUND", nil, 2); r.wash:SetPoint("TOPLEFT", 3, -3); r.wash:SetPoint("BOTTOMRIGHT", -3, 3)
  r.bar = r:CreateTexture(nil, "ARTWORK"); r.bar:SetWidth(3); r.bar:SetPoint("TOPLEFT", 0, -7); r.bar:SetPoint("BOTTOMLEFT", 0, 7)
  r.hl = r:CreateTexture(nil, "HIGHLIGHT"); r.hl:SetAllPoints(); r.hl:SetColorTexture(1, 1, 1, .07)
  r.ie = W.RTex(r, "BORDER", 1, "chip"); r.ie:SetSize(30, 30); r.ie:SetPoint("LEFT", 8, 0); r.ic = cut(r:CreateTexture(nil, "ARTWORK")); r.ic:SetSize(26, 26); r.ic:SetPoint("CENTER", r.ie, "CENTER")
  r.tg = W.RTex(r, "BORDER", 1, "chip"); r.tg:SetHeight(16); r.tt = fstr(r, nil, "CENTER"); r.tt:SetPoint("CENTER", r.tg, "CENTER", 0, 0)
  r.a = fstr(r); r.b = fstr(r, "GameFontDisableSmall"); r.r = fstr(r, nil, "RIGHT"); r.r2 = fstr(r, "GameFontDisableSmall", "RIGHT")
  r.tk = r:CreateTexture(nil, "ARTWORK"); r.tk:SetHeight(3); r.tk:SetColorTexture(0, 0, 0, .45); r.fl = r:CreateTexture(nil, "ARTWORK", nil, 3); r.fl:SetHeight(3); r.fl:SetPoint("LEFT", r.tk, "LEFT")
  r.ln = r:CreateTexture(nil, "ARTWORK"); r.ln:SetHeight(2)
  r:SetScript("OnClick", function(s) if s.go then pcall(s.go) end end)
  r:SetScript("OnEnter", function(s)
    if s.item then O.ItemTip(s, s.item, s.iname, s.need); return end
    if not GameTooltip or not (s.tip or s.full) then return end
    GameTooltip:SetOwner(s, "ANCHOR_RIGHT"); GameTooltip:SetText(s.full or "", 1, 1, 1, 1, true); for _, l in ipairs(type(s.tip) == "table" and s.tip or { s.tip }) do GameTooltip:AddLine(tostring(l), .8, .8, .8, true) end GameTooltip:Show()
  end)
  r:SetScript("OnLeave", offTip)
  return r
end
function O.PaintSide()
  local key, f = O.curKey, O.curFrame
  if not (key and f and on("sidePanel") and ns.Modules.IsOn("professions") and P.Available()) then if sideWin then sideWin:Hide() end return end
  local cards, H = O.SideCards(key); if not cards then if sideWin then sideWin:Hide() end return end
  local sk, smax = H.skill, H.max
  if not sideWin then
    sideWin = W.New({ key = "profside", title = "Professions: next", w = 310, h = 120 })
    sideWin.ico = sideWin.head:CreateTexture(nil, "ARTWORK"); sideWin.ico:SetSize(18, 18); sideWin.ico:SetPoint("LEFT", 6, 0); sideWin.ico:SetTexCoord(.07, .93, .07, .93)
    sideWin.title:ClearAllPoints(); sideWin.title:SetPoint("LEFT", sideWin.ico, "RIGHT", 6, 0)
    sideWin.hero = makeHero(sideWin.body); sideWin.hero:SetPoint("TOPLEFT", 4, -2); sideWin.zones = makeZones(sideWin.body); sideWin.cards, sideWin.tiles = {}, {}
  end
  local g = ns.ProfData and ns.ProfData[key]; local icon = P.Icon and P.Icon(key) or "Interface\\Icons\\INV_Misc_QuestionMark"
  sideWin.title:SetText(g and g.name or key); sideWin.ico:SetTexture(icon)
  local BW = math.max(200, (tonumber(sideWin.body:GetWidth()) or 308) - 8); local c = TINT[key] or { ns.Theme.C("accent") }
  local pr, pg, pb = ns.Theme.C("panel"); local cr, cg, cb = ns.Theme.C("btn")
  -- the banner: what to make, how likely a skill-up is, and how far to the cap
  local h = sideWin.hero; h:SetWidth(BW); h.bg:SetColorTexture(pr * .8 + c[1] * .1, pg * .8 + c[2] * .1, pb * .8 + c[3] * .1)
  W.Grad(h.wash, "H", c[1], c[2], c[3], .30, c[1], c[2], c[3], .02); W.Grad(h.top, "H", c[1], c[2], c[3], 1, c[1], c[2], c[3], 0)
  for i, t in ipairs(h.ring) do t:SetColorTexture(c[1], c[2], c[3], i == 1 and .16 or .32) end
  h.ic:SetTexture(H.icon or icon); h.item, h.iname = H.item, H.b
  h.a:SetText(H.a or ""); h.a:SetTextColor(1, 1, 1); h.b:SetText(H.b or ""); h.b:SetTextColor(math.min(1, c[1] * .6 + .4), math.min(1, c[2] * .6 + .4), math.min(1, c[3] * .6 + .4)); h.c:SetText(H.c or ""); h.c:SetTextColor(ns.Theme.C("dim"))
  local ch = H.chance; local tw = BW - 84 - (ch and 76 or 0); h.a:SetWidth(0); h.b:SetWidth(tw); h.c:SetWidth(0)
  local pc, zc = 0, ZC[4]
  if ch then pc = sk < ch.y and 100 or math.max(0, math.min(100, math.floor((ch.gr - sk) / (ch.gr - ch.y) * 100 * (ns.ProfLegacy and ns.ProfLegacy.Mult() or 1) + .5))); zc = sk < ch.y and ZC[1] or sk < ch.gn and ZC[2] or pc > 0 and ZC[3] or ZC[4]; h.cv:SetText(pc .. "%"); h.cv:SetTextColor(zc[1], zc[2], zc[3]); h.chip:SetColorTexture(0, 0, 0, .32); h.ce:SetColorTexture(zc[1], zc[2], zc[3], 1) end
  for _, t in ipairs({ h.chip, h.ce, h.cv, h.cl }) do t:SetShown(ch ~= nil) end
  local p = math.min(1, sk / math.max(1, smax)); h.track:SetColorTexture(0, 0, 0, .42); h.fill:SetWidth(math.max(2, (BW - 20) * p))
  W.Grad(h.fill, "H", c[1] * .55, c[2] * .55, c[3] * .55, 1, math.min(1, c[1] * 1.1), math.min(1, c[2] * 1.1), math.min(1, c[3] * 1.1), 1)
  h.sl:SetText(("Skill %d / %d"):format(sk, smax)); h.sr:SetText(H.warn or H.done and "Maxed" or (sk >= smax and "At the cap" or (smax - sk) .. " to the cap")); if H.done then h.sr:SetTextColor(GREEN[1], GREEN[2], GREEN[3]) elseif H.warn or sk >= smax then h.sr:SetTextColor(RED[1], RED[2], RED[3]) else h.sr:SetTextColor(ns.Theme.C("dim")) end
  local yy = 114
  local z = sideWin.zones
  if ch then
    local w = BW - 8; local lo = math.max(0, ch.y - (ch.gn - ch.y)); local hi = ch.gr + (ch.gn - ch.y) * .5; local span = math.max(1, hi - lo)
    local function X(v) return math.max(0, math.min(w, (v - lo) / span * w)) end
    local pts = { lo, ch.y, ch.gn, ch.gr, hi }
    z:ClearAllPoints(); z:SetPoint("TOPLEFT", sideWin.body, "TOPLEFT", 8, -yy); z:SetWidth(w); z:Show()
    for k = 1, 4 do local t, q = z.seg[k], ZC[k]; t:ClearAllPoints(); t:SetPoint("TOPLEFT", z, "TOPLEFT", X(pts[k]), -3); t:SetWidth(math.max(1, X(pts[k + 1]) - X(pts[k]) - (k < 4 and 1 or 0))); W.Grad(t, "V", q[1] * .55, q[2] * .55, q[3] * .55, 1, q[1], q[2], q[3], 1) end
    z.gl:ClearAllPoints(); z.gl:SetPoint("TOPLEFT", 0, -3); z.gl:SetWidth(w); W.Grad(z.gl, "V", 1, 1, 1, .02, 1, 1, 1, .22)
    z.mark:ClearAllPoints(); z.mark:SetPoint("TOPLEFT", X(sk) - 1, 0); z.glow:ClearAllPoints(); z.glow:SetPoint("CENTER", z.mark, "CENTER")
    for k, v in ipairs({ ch.y, ch.gn, ch.gr }) do local l, q = z.lab[k], ZC[k + 1]; l:ClearAllPoints(); l:SetPoint("TOP", z, "TOPLEFT", X(v), -16); l:SetText(v); l:SetTextColor(q[1], q[2], q[3]) end
    z.tipText = "The chance that one craft of " .. ch.r .. " raises your skill at skill " .. sk .. ": orange 100%, yellow and green fall toward 0% at grey (" .. ch.gr .. ")."
    yy = yy + 34
  else z:Hide() end
  local nc, ng = 0, 0
  for _, e in ipairs(cards) do
    if e.k == "grid" then
      local sz, per = 32, math.max(1, math.floor((BW + 4) / 36))
      for i, m in ipairs(e.list) do
        ng = ng + 1; local t = sideWin.tiles[ng]
        if not t then
          t = CreateFrame("Button", nil, sideWin.body); t:SetSize(sz, sz); t.e = W.RTex(t, "BACKGROUND", 0, "chip"); t.e:SetAllPoints(); t.ic = cut(t:CreateTexture(nil, "ARTWORK")); t.ic:SetPoint("TOPLEFT", 2, -2); t.ic:SetPoint("BOTTOMRIGHT", -2, 2)
          t.n = t:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall"); t.n:SetPoint("BOTTOMRIGHT", -2, 2); t:SetScript("OnEnter", function(s) if s.item then O.ItemTip(s, s.item, s.iname, s.need) elseif GameTooltip then GameTooltip:SetOwner(s, "ANCHOR_RIGHT"); GameTooltip:SetText(s.iname, 1, 1, 1); GameTooltip:AddLine("You need " .. tostring(s.need) .. " to the end of this rank.", .8, .8, .8, true); GameTooltip:Show() end end); t:SetScript("OnLeave", offTip)
          sideWin.tiles[ng] = t
        end
        local ok = (tonumber(m.have) or 0) >= m.need; local q = ok and GREEN or c
        t.item, t.iname, t.need = m.id, m.name, m.need; t.ic:SetTexture(m.id and O.IconOf(m.id) or "Interface\\Icons\\INV_Misc_QuestionMark"); t.ic:SetAlpha(ok and .55 or 1); t.e:SetColorTexture(q[1] * .8, q[2] * .8, q[3] * .8, ok and 1 or .7)
        t.n:SetText(m.need); t.n:SetTextColor(ok and GREEN[1] or 1, ok and GREEN[2] or 1, ok and GREEN[3] or 1)
        t:ClearAllPoints(); t:SetPoint("TOPLEFT", sideWin.body, "TOPLEFT", 4 + ((i - 1) % per) * 36, -yy - math.floor((i - 1) / per) * 36); t:Show()
      end
      yy = yy + math.ceil(#e.list / per) * 36 + 2
    else
      nc = nc + 1; local r = sideWin.cards[nc]; if not r then r = makeCard(sideWin.body); sideWin.cards[nc] = r end
      local head, mat = e.k == "head", e.k == "mat"; local q = e.col or c
      r.go, r.item, r.iname, r.need, r.tip, r.full = e.go, e.item, e.name, e.need, e.tips or e.tip, not mat and not head and e.a or nil
      r:EnableMouse(not head); r:ClearAllPoints(); r:SetPoint("TOPLEFT", sideWin.body, "TOPLEFT", 4, -yy); r:SetWidth(BW)
      for _, t in ipairs({ r.bg, r.wash, r.bar, r.hl }) do t:SetShown(not head) end
      r.ie:SetShown(mat); r.ic:SetShown(mat); r.tg:SetShown(e.k == "line"); r.tt:SetShown(e.k == "line"); r.ln:SetShown(head)
      r.b:SetShown(not head and e.b ~= nil); r.r:SetShown(not head and e.r ~= nil); r.r2:SetShown(mat and e.r2 ~= nil)
      local bar = mat and not e.plain and (tonumber(e.need) or 0) > 0; r.tk:SetShown(bar); r.fl:SetShown(bar and e.have > 0)
      r.a:ClearAllPoints(); r.b:ClearAllPoints(); r.r:ClearAllPoints(); r.r2:ClearAllPoints(); r.a:SetWordWrap(false)
      local hgt
      if head then
        hgt = 18; r.a:SetWidth(0); r.a:SetPoint("LEFT", 2, 0); r.a:SetText(tostring(e.a):upper()); r.a:SetTextColor(c[1], c[2], c[3]); r.ln:ClearAllPoints(); r.ln:SetPoint("LEFT", r.a, "RIGHT", 8, 0); r.ln:SetPoint("RIGHT", -2, 0); W.Grad(r.ln, "H", c[1], c[2], c[3], .8, c[1], c[2], c[3], 0)
      else
        r.bg:SetColorTexture(cr * .9 + q[1] * .07, cg * .9 + q[2] * .07, cb * .9 + q[3] * .07); W.Grad(r.wash, "H", q[1], q[2], q[3], e.hot and .34 or .16, q[1], q[2], q[3], 0); r.bar:SetColorTexture(q[1], q[2], q[3], .95)
        local rw = 0
        r.r:SetText(e.r or ""); r.r2:SetText(e.r2 or ""); if e.r then rw = math.max(tonumber(r.r:GetStringWidth()) or 0, e.r2 and tonumber(r.r2:GetStringWidth()) or 0) + 10 end
        r.a:SetTextColor(ns.Theme.C("text")); r.a:SetText(e.a or ""); r.b:SetText(e.b or ""); do local dr, dg, db = ns.Theme.C("dim"); r.b:SetTextColor(dr, dg, db); r.r2:SetTextColor(dr, dg, db) end
        if mat then
          hgt = 42; local full = not e.plain and (e.lack or 0) <= 0; local m = full and GREEN or e.plain and c or RED
          r.ic:SetTexture(e.icon or "Interface\\Icons\\INV_Misc_QuestionMark"); r.ie:SetColorTexture(q[1] * .7, q[2] * .7, q[3] * .7, .9)
          r.a:SetPoint("TOPLEFT", 46, e.b and -6 or -14); r.b:SetPoint("TOPLEFT", 46, -20); r.a:SetWidth(BW - 54 - rw); r.b:SetWidth(BW - 54 - (e.r2 and rw or 0)); r.b:SetWordWrap(false)
          r.r:SetPoint("TOPRIGHT", -8, (e.b or e.r2) and -6 or -14); r.r2:SetPoint("TOPRIGHT", -8, -20); r.r:SetTextColor(m[1], m[2], m[3])
          if bar then r.tk:ClearAllPoints(); r.tk:SetPoint("BOTTOMLEFT", 46, 4); r.tk:SetWidth(BW - 54); r.fl:SetWidth(math.max(1, (BW - 54) * math.min(1, e.have / e.need))); W.Grad(r.fl, "H", m[1] * .6, m[2] * .6, m[3] * .6, 1, m[1], m[2], m[3], 1) end
        else
          r.tt:SetText(e.tag); r.tt:SetTextColor(q[1], q[2], q[3]); local tgw = math.max(46, (tonumber(r.tt:GetStringWidth()) or 30) + 12); r.tg:SetWidth(tgw); r.tg:SetColorTexture(q[1] * .28, q[2] * .28, q[3] * .28, 1)
          r.tg:ClearAllPoints(); r.tg:SetPoint("TOPLEFT", 8, -6); local lx = tgw + 15
          r.a:SetWordWrap(e.b == nil); r.a:SetPoint("TOPLEFT", lx, -7); r.a:SetWidth(BW - lx - 8 - rw); r.b:SetPoint("TOPLEFT", lx, -22); r.b:SetWidth(BW - lx - 8); r.b:SetWordWrap(true); r.b:SetJustifyV("TOP")
          r.r:SetPoint("TOPRIGHT", -8, -7); r.r:SetTextColor(q[1], q[2], q[3])
          hgt = e.b and 28 + math.max((tonumber(r.b:GetStringWidth()) or 0) > (BW - lx - 8) * .93 and 26 or 12, math.ceil(tonumber(r.b:GetStringHeight()) or 12)) or math.max(28, math.ceil(tonumber(r.a:GetStringHeight()) or 12) + 14)
        end
      end
      r:SetHeight(hgt); r:Show(); yy = yy + hgt + 4
    end
  end
  for i = nc + 1, #sideWin.cards do sideWin.cards[i]:Hide() end; for i = ng + 1, #sideWin.tiles do sideWin.tiles[i]:Hide() end
  sideWin.rowsH = yy - 24
  do   -- Create / Create all / Create the guide's amount: act on the recipe the guide wants now
    local g = ns.ProfData and ns.ProfData[key]
    local cur = P.Current(key, tonumber(sk) or 0, tonumber(smax) or 75)
    sideWin.cb = sideWin.cb or {}; local rinfo, unl
    local defs = {
      { "Create", function(c) return 1 end, "Make one." },
      { "All", function(c) return 9999 end, "Make as many as your materials allow." },
      { "Guide", function(c) return c.guide or 1 end, "Make the amount the guide says you need for this step." },
    }
    for i, d in ipairs(defs) do
      local b = sideWin.cb[i]
      if not b then
        b = W.Button(sideWin.body, d[1], function(self) if self.learn then pcall(self.learn) elseif self.rec then O.Craft(self.rec, self.cnt(), self.sp) end end, 92, 20)
        b:SetScript("OnEnter", function(self) if GameTooltip then GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:SetText(self.rec and ("Create: " .. self.rec) or "Create", 1, 1, 1); if not self.note or not self.learn then GameTooltip:AddLine(d[3], .8, .8, .8, true) end if self.note then GameTooltip:AddLine(self.note, 1, .55, .45, true) end GameTooltip:Show() end end)
        b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
        sideWin.cb[i] = b
      end
      b.rec = cur and not cur.train and cur.r or nil
      local guide = cur and not cur.train and P.Remaining(cur, tonumber(sk) or 0) or 1
      b.cnt = function() return d[2]({ guide = guide }) end
      -- not learned: one Learn button that leads to the trainer or seller. No materials: the buttons are dim and say so.
      b.sp = b.rec and cur.sp or nil; b.learn, b.note = nil, nil; local hide = false
      if i == 1 then
        rinfo = b.rec and O.Recipe(b.rec, cur.sp) or false; unl = nil
        if rinfo and not rinfo.learned or (b.rec and not rinfo and O.LearnLine(key, cur, tonumber(sk))) then local ll, go = O.LearnLine(key, cur, tonumber(sk), true); unl = { ll or "Not learned yet.", go } end
      end
      if unl then b.note = "You do not know this recipe yet: " .. unl[1]; b.learn = unl[2] or function() ns.Say("You have not learned " .. tostring(cur.r) .. " yet. " .. unl[1]) end; hide = i > 1
      elseif rinfo and rinfo.can and rinfo.can < 1 then b.note = "You are missing materials for this."
      elseif rinfo and rinfo.enchant then b.note = "One press enchants one item. Pick the item it goes on." end
      if rinfo and rinfo.enchant and i > 1 then hide = true end
      b:SetAlpha(not unl and b.note and not (rinfo and rinfo.enchant and (rinfo.can or 1) > 0) and .5 or 1)
      b.text:SetText(unl and "Learn" or rinfo and rinfo.enchant and "Enchant" or i == 3 and ("Guide x" .. guide) or d[1])
      b:ClearAllPoints(); b:SetPoint("TOPLEFT", sideWin.body, "TOPLEFT", 4 + (i - 1) * 98, -(sideWin.rowsH + 30))
      b:SetSelected((unl and i == 1) or (i == 3 and not b.note) or false)      -- the one to press is lit
      if b.rec and not hide then b:Show() else b:Hide() end
    end
    if cur and not cur.train then sideWin.rowsH = sideWin.rowsH + 26 end
  end
  sideWin.fullH = math.max(80, 64 + (sideWin.rowsH or 40)); sideWin:Apply()
  if not W.cfg("profside").point and f.GetRight then   -- no place of its own yet: sit beside the game's window (past the profession tabs on the right, or on the left near the screen edge)
    sideWin:ClearAllPoints()
    local right, sw = f:GetRight() or 0, tonumber(UIParent:GetWidth()) or 1920
    if right + 320 > sw then sideWin:SetPoint("TOPRIGHT", f, "TOPLEFT", -6, 0) else sideWin:SetPoint("TOPLEFT", f, "TOPRIGHT", (f.GetName and f:GetName() == "ClassTrainerFrame") and 6 or 66, 0) end
  end
  sideWin:Show()
end

-- ---- wake and sleep: events and the refresh run only while one of these windows is open ----
local active = false
local function anyOpen() local mf = _G.MerchantFrame; return openFrame() ~= nil or (mf and mf.IsShown and mf:IsShown() == true) or false end
function O.Refresh()
  allCache = nil
  if not anyOpen() then O.Stop(); return end
  pcall(O.PaintTrade); pcall(O.PaintSide); pcall(O.PaintVendor)
end
function O.Stop()
  if active then
    active = false
    for _, e in ipairs({ "MERCHANT_UPDATE", "MERCHANT_CLOSED", "TRADE_SKILL_UPDATE", "TRADE_SKILL_CLOSE", "CRAFT_CLOSE", "TRAINER_CLOSED", "BAG_UPDATE_DELAYED", "SKILL_LINES_CHANGED" }) do ns.Ev.Off(e, "profoverlay") end
    ns.Sched.Stop("profoverlay")
  end
  hideMarks(1); hideVendor(); if sideWin then sideWin:Hide() end
end
function O.Start()
  if active then return end
  active = true
  for _, e in ipairs({ "MERCHANT_UPDATE", "TRADE_SKILL_UPDATE", "BAG_UPDATE_DELAYED", "SKILL_LINES_CHANGED" }) do ns.Ev.On(e, "profoverlay", function() ns.Ev.Coalesce("profoverlay", .3, O.Refresh) end) end
  for _, e in ipairs({ "MERCHANT_CLOSED", "TRADE_SKILL_CLOSE", "CRAFT_CLOSE", "TRAINER_CLOSED" }) do ns.Ev.On(e, "profoverlay", function() ns.Ev.Coalesce("profoverlay", .3, O.Refresh) end) end
  -- the recipe list scrolls without an event: look again every 2.5 s, only while a window is open
  ns.Sched.Every("profoverlay", 2.5, O.Refresh, anyOpen)
end
function P.OnEvent(ev)
  if not ns.Modules.IsOn("professions") then return end
  if ev == "MERCHANT_SHOW" and not on("vendorTags") and not on("vendorWin") then return end
  O.Start(); ns.Ev.Coalesce("profoverlay", .3, O.Refresh)
end
function O.Report()
  local n = 0; for _, m in ipairs(marks) do if m:IsShown() then n = n + 1 end end
  local t = 0; for _, o in pairs(tags) do if o:IsShown() then t = t + 1 end end
  local needs = 0; for _ in pairs(P.AllNeeds()) do needs = needs + 1 end
  local lc = O.lastCraft; local cr = lc and ("\nLast craft button: %s x%s | recipe %s, learned %s, can make %s, enchant %s | sent %s %s"):format(tostring(lc.name), tostring(lc.n or lc.count), tostring(lc.r and lc.r.id), tostring(lc.r and lc.r.learned), tostring(lc.r and lc.r.can), tostring(lc.r and lc.r.enchant), tostring(lc.ok), tostring(lc.err or "")) or "\nLast craft button: none pressed yet"
  return ("Profession overlays: %s | trade window open %s | recipe tags showing %d | vendor open %s | buy tags showing %d | items your professions still need %d | refresh %s"):format(
    ns.Modules.IsOn("professions") and "on" or "off", openFrame() and (openFrame():GetName() or "yes") or "no", n, (_G.MerchantFrame and _G.MerchantFrame:IsShown()) and "yes" or "no", t, needs, active and "running" or "asleep") .. cr
end
ns.Mark("Professions/Overlays")

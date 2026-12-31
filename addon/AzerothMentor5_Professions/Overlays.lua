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
  if need then GameTooltip:AddLine("Needed: " .. need, 1, .82, 0) end
  GameTooltip:AddLine("Where it is", .6, .85, 1)
  for _, l in ipairs(O.OwnedLines(id)) do GameTooltip:AddLine("  " .. l, .85, .85, .85, true) end
  GameTooltip:AddLine("How to get it", .6, .85, 1)
  for _, l in ipairs(O.GainLines(id, ns.ItemTip and ns.ItemTip.PricesOn and ns.ItemTip.PricesOn())) do GameTooltip:AddLine("  " .. l, .85, .85, .85, true) end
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
    for _, l in ipairs(O.GainLines(id)) do ns.Tips.Line(out, "Gained: " .. l, nil, .6, .85, .95) end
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
function O.SideText(key)
  local skill, maxRank = P.Skill(key); if not skill then return nil end
  local g = ns.ProfData and ns.ProfData[key]
  local L, X = {}, {}      -- 5.0.419: the Skill line is now a bar above the text; X[i] = { icon, go, tip } for line i (5.0.421)
  local cur = P.Current(key, skill, maxRank)
  if not cur then L[#L + 1] = "   |cff66ff66Maxed for this rank|r"
  elseif cur.train then
    if W.LineOn("professions", "trainer") then
      local lvTxt = (tonumber(cur.lvl) or 0) > 0 and (", needs level " .. cur.lvl) or ""
      local T = P.Teacher and P.Teacher(key, cur)
      if T and T.how ~= "trainer" and T.list[1] then      -- a book or a quest on Forever, not a trainer
        local n = T.list[1]
        L[#L + 1] = ("   |cffff8866%s:|r %s |cffcccccc(%s for %s%s)|r"):format(T.how == "book" and "BUY" or "QUEST", T.item, T.how == "book" and "the book" or "the quest", cur.train, lvTxt)
        L[#L + 1] = ("   |cffff8866WHERE:|r %s, %s%s"):format(n.name, n.zone or "?", n.place and (", " .. n.place) or "")
      else
        L[#L + 1] = ("   |cffff8866TRAIN:|r %s |cffcccccc(trainer%s)|r"):format(cur.train, lvTxt)
        local ts = T and T.list
        if ts and ts[1] then L[#L + 1] = ("   |cffff8866WHERE:|r %s, %s%s |cff66aaff(click: lead me)|r"):format(ts[1].name, ts[1].zone or "?", ts[1].listedAs and (" (a " .. ts[1].listedAs .. " trainer)") or ""); local t1 = ts[1]; X[#L] = { go = function() P.LeadTrainer(t1) end, tip = "Click: an arrow leads you to the trainer." } end
      end
    end
  else
    if W.LineOn("professions", "step") then L[#L + 1] = ("   |cff66ff66MAKE:|r %s x%d |cffcccccc(skill %d to %d)|r"):format(cur.r, P.Remaining(cur, skill), math.max(skill, cur.f or skill), cur.t or skill) end
    if W.LineOn("professions", "legacy") and ns.ProfLegacy then for _, l in ipairs(ns.ProfLegacy.Lines(key, skill)) do L[#L + 1] = "   " .. l.a .. (l.b and ("  " .. l.b) or "") end end
    if W.LineOn("professions", "source") then
      local ll, go = O.LearnLine(key, cur, skill)
      if ll then L[#L + 1] = "      |cffff8866LEARN:|r |cffa8adb8" .. ll .. "|r" .. (go and " |cff66aaff(click: lead me)|r" or ""); if go then X[#L] = { go = go, tip = "Click: an arrow leads you there." } end end
    end
    if W.LineOn("professions", "mats") then
      local srcOn = W.LineOn("professions", "source")
      for _, e in ipairs(P.Needs(key, skill, maxRank)) do
        local have = tonumber(e.have) or 0
        if (e.lack or 0) > 0 then
          local vv = ns.Vendors and ns.Vendors.Available and ns.Vendors.Available() and ns.Vendors.For(e.name, 1)[1]
          X[#L + 1] = { icon = e.id and O.IconOf(e.id), item = e.id, name = e.name, need = e.need, go = vv and function()
            if ns.Vendors.Open then pcall(ns.Vendors.Open, vv) end
            if not (ns.Places and ns.Places.Lead) then ns.Load("world") end
            if ns.Places and ns.Places.Lead and vv.map and vv.x and vv.y then ns.Places.Lead({ label = vv.name, map = vv.map, get = function() return vv.x, vv.y end }) end
          end or nil }
          L[#L + 1] = ("      |cffff8866NEED|r %s |cffff8866x%d more|r%s%s%s"):format(e.name, e.lack, have > 0 and (" |cff9aa0b0(you have " .. have .. " of " .. (e.need or have + e.lack) .. (O.HaveWhere(e.id) and (": " .. O.HaveWhere(e.id)) or "") .. ")|r") or "", e.vendor and ("  |cffa8adb8" .. money2(e.vendor) .. " each|r") or "", srcOn and ("\n         |cffa8adb8" .. O.WhereLine(e) .. "|r") or "")
        elseif have > 0 then X[#L + 1] = { icon = e.id and O.IconOf(e.id), item = e.id, name = e.name, need = e.need }; L[#L + 1] = ("      |cff66ff66HAVE|r %s |cff66ff66%d of %d|r%s"):format(e.name, have, e.need or have, (function() local w = O.HaveWhere(e.id); return w and ("\n         |cffa8adb8" .. w .. "|r") or "" end)()) end
      end
    end
    if str(cur.note) and W.LineOn("professions", "step") and not P.RecipeDone(cur) then L[#L + 1] = "      |cffffcc66" .. cur.note .. "|r" end
    local needs = P.Needs(key, skill, maxRank)
    local _, idx = P.Current(key, skill, maxRank)
    if W.LineOn("professions", "keep") then
      local keep, sell = P.Keep(key, idx, cur, needs)
      if #keep > 0 then L[#L + 1] = "   |cffffcc33KEEP:|r " .. table.concat(keep, ", ")
      elseif sell then L[#L + 1] = cur.r:find("^Enchant ") and "   |cff9ad0ffON GEAR:|r put it on gear" or "   |cff9ad0ffSELL or wear|r what you make" end
    end
    if W.LineOn("professions", "next") then local nx = P.Next(key, idx); if nx then L[#L + 1] = "   |cffffcc33NEXT:|r " .. nx.r end end
    if W.LineOn("professions", "total") then
      local t = {}
      for _, e in ipairs(P.Total(key, skill, maxRank)) do t[#t + 1] = ("%d %s"):format(e.need, e.name) end
      if #t > 0 then L[#L + 1] = "   |cffffcc33TOTAL:|r " .. table.concat(t, ", ") end
    end
  end
  return table.concat(L, "\n"), skill, maxRank or 75, L, X
end
function O.PaintSide()
  local key, f = O.curKey, O.curFrame
  if not (key and f and on("sidePanel") and ns.Modules.IsOn("professions") and P.Available()) then if sideWin then sideWin:Hide() end return end
  local text, sk, smax, lines, extra = O.SideText(key); if not text then if sideWin then sideWin:Hide() end return end
  local chanceCur   -- 5.0.484/486: the craft the guide wants now, for the skill-up bar under the Skill bar
  if W.LineOn("professions", "chance") then
    local c0 = P.Current(key, tonumber(sk) or 0, tonumber(smax) or 75)
    if c0 and not c0.train and c0.y and c0.gn and c0.gr and c0.gr > c0.y and (tonumber(sk) or 0) < (tonumber(smax) or 0) then chanceCur = c0 end
  end
  if not sideWin then
    sideWin = W.New({ key = "profside", title = "Professions: next", w = 310, h = 120 })
    sideWin.barBg = sideWin.body:CreateTexture(nil, "BACKGROUND"); sideWin.barBg:SetPoint("TOPLEFT", 2, -2); sideWin.barBg:SetPoint("TOPRIGHT", -2, -2); sideWin.barBg:SetHeight(14); sideWin.barBg:SetColorTexture(.05, .05, .08, 1)
    sideWin.barFill = sideWin.body:CreateTexture(nil, "ARTWORK"); sideWin.barFill:SetPoint("TOPLEFT", sideWin.barBg, "TOPLEFT", 0, 0); sideWin.barFill:SetHeight(14); sideWin.barFill:SetColorTexture(.35, .5, .95, .9)
    sideWin.barTxt = sideWin.body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); sideWin.barTxt:SetPoint("CENTER", sideWin.barBg, "CENTER", 0, 0)
    sideWin.txt = sideWin.body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); sideWin.txt:SetPoint("TOPLEFT", 4, -24); sideWin.txt:SetWidth(290); sideWin.txt:SetSpacing(3); sideWin.txt:SetJustifyH("LEFT"); sideWin.txt:SetJustifyV("TOP")
    sideWin.ico = sideWin.head:CreateTexture(nil, "ARTWORK"); sideWin.ico:SetSize(18, 18); sideWin.ico:SetPoint("LEFT", 6, 0); sideWin.ico:SetTexCoord(.07, .93, .07, .93)
    sideWin.title:ClearAllPoints(); sideWin.title:SetPoint("LEFT", sideWin.ico, "RIGHT", 6, 0)
  end
  do   -- the title is the profession that is open, with its icon
    local g = ns.ProfData and ns.ProfData[key]
    sideWin.title:SetText(g and g.name or key)
    sideWin.ico:SetTexture(P.Icon and P.Icon(key) or "Interface\\Icons\\INV_Misc_QuestionMark")
  end
  -- 5.0.421: one row per line: an icon for a reagent, and a click that leads you to the vendor or trainer
  sideWin.txt:Hide()
  sideWin.rows = sideWin.rows or {}
  local yy = 24
  do   -- the skill-up bar, in the style of the profession window: orange, yellow, green, grey, a marker at your skill, the chance on the right
    local sb = sideWin.sup
    if not sb then
      sb = CreateFrame("Frame", nil, sideWin.body); sb:SetHeight(36); sideWin.sup = sb
      sb.you = sb:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); sb.you:SetPoint("TOPLEFT", 2, 0)
      sb.pct = sb:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); sb.pct:SetPoint("TOPRIGHT", -2, 0)
      sb.seg = {}
      for k, c in ipairs({ { .85, .5, .3 }, { .9, .8, .1 }, { .3, .75, .3 }, { .5, .5, .5 } }) do local t = sb:CreateTexture(nil, "ARTWORK"); t:SetColorTexture(c[1], c[2], c[3], 1); t:SetHeight(7); sb.seg[k] = t end
      sb.mark = sb:CreateTexture(nil, "OVERLAY"); sb.mark:SetColorTexture(1, 1, 1, 1); sb.mark:SetSize(2, 13)
      sb.lab = {}; for k = 1, 3 do sb.lab[k] = sb:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall") end
      sb:EnableMouse(true)
      sb:SetScript("OnEnter", function(self) if GameTooltip and self.tipText then GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); GameTooltip:SetText(self.tipText, 1, 1, 1, 1, true); GameTooltip:Show() end end)
      sb:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    end
    if chanceCur then
      local c, skl = chanceCur, tonumber(sk) or 0
      local pc = skl < c.y and 100 or math.max(0, math.min(100, math.floor((c.gr - skl) / (c.gr - c.y) * 100 * (ns.ProfLegacy and ns.ProfLegacy.Mult() or 1) + .5)))
      local col = skl < c.y and "ff8040" or (skl < c.gn and "ffd100" or (pc > 0 and "66dd66" or "909090"))
      local w = (tonumber(sideWin.body:GetWidth()) or 300) - 12
      local lo = math.max(0, c.y - (c.gn - c.y)); local hi = c.gr + (c.gn - c.y) * .5; local span = math.max(1, hi - lo)
      local function X(v) return math.max(0, math.min(w, (v - lo) / span * w)) end
      local pts = { lo, c.y, c.gn, c.gr, hi }
      sb:ClearAllPoints(); sb:SetPoint("TOPLEFT", sideWin.body, "TOPLEFT", 6, -24); sb:SetWidth(w); sb:Show()
      for k = 1, 4 do local t = sb.seg[k]; t:ClearAllPoints(); t:SetPoint("TOPLEFT", sb, "TOPLEFT", X(pts[k]), -14); t:SetWidth(math.max(1, X(pts[k + 1]) - X(pts[k]))) end
      sb.mark:ClearAllPoints(); sb.mark:SetPoint("TOPLEFT", sb, "TOPLEFT", X(skl) - 1, -11)
      for k, v in ipairs({ c.y, c.gn, c.gr }) do local f = sb.lab[k]; f:ClearAllPoints(); f:SetPoint("TOP", sb, "TOPLEFT", X(v), -24); f:SetText(v) end
      sb.you:SetText("You: " .. skl .. "  |cffa8adb8" .. c.r .. "|r"); sb.pct:SetText(("|cff%s%d%% chance|r"):format(col, pc))
      sb.tipText = "The chance that one craft of " .. c.r .. " raises your skill at skill " .. skl .. ": orange 100%, yellow and green fall toward 0% at grey (" .. c.gr .. ")."
      yy = yy + 40
    else sb:Hide() end
  end
  for i, line in ipairs(lines or {}) do
    local r = sideWin.rows[i]
    if not r then
      r = CreateFrame("Button", nil, sideWin.body); r:SetWidth(296)
      r.ic = r:CreateTexture(nil, "ARTWORK"); r.ic:SetSize(16, 16); r.ic:SetTexCoord(.07, .93, .07, .93)
      r.fs = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); r.fs:SetJustifyH("LEFT"); r.fs:SetJustifyV("TOP"); r.fs:SetSpacing(2)
      r.hl = r:CreateTexture(nil, "HIGHLIGHT"); r.hl:SetAllPoints(); r.hl:SetColorTexture(1, 1, 1, .08)
      r:SetScript("OnClick", function(self) if self.go then pcall(self.go) end end)
      r:SetScript("OnEnter", function(self) if self.item then O.ItemTip(self, self.item, self.iname, self.need) elseif self.tipText and GameTooltip then GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); GameTooltip:SetText(self.tipText, 1, 1, 1, 1, true); GameTooltip:Show() end end)
      r:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
      sideWin.rows[i] = r
    end
    local x = extra and extra[i] or {}
    local clean = line:gsub("^%s+", "")
    local indent = math.min(14, #(line:match("^%s*")) * 2)
    r.go, r.tipText, r.item, r.iname, r.need = x.go, x.tip, x.item, x.name, x.need
    r:EnableMouse(x.go ~= nil or x.item ~= nil or x.tip ~= nil)
    r.ic:ClearAllPoints(); r.fs:ClearAllPoints()
    local left = indent
    if x.icon then r.ic:SetTexture(x.icon); r.ic:SetPoint("TOPLEFT", r, "TOPLEFT", indent, -1); r.ic:Show(); left = indent + 20 else r.ic:Hide() end
    r.fs:SetPoint("TOPLEFT", r, "TOPLEFT", left, 0); r.fs:SetWidth(296 - left); r.fs:SetText(clean)
    local h = math.max(x.icon and 18 or 0, tonumber(r.fs:GetStringHeight()) or 12) + 4
    r:SetHeight(h); r:ClearAllPoints(); r:SetPoint("TOPLEFT", sideWin.body, "TOPLEFT", 4, -yy); r:Show()
    yy = yy + h
  end
  for i = #(lines or {}) + 1, #sideWin.rows do sideWin.rows[i]:Hide() end
  sideWin.rowsH = yy - 24
  do
    local bw = (tonumber(sideWin.body:GetWidth()) or 300) - 4
    sideWin.barFill:SetWidth(math.max(1, bw * math.min(1, (tonumber(sk) or 0) / math.max(1, tonumber(smax) or 1))))
    sideWin.barTxt:SetText(("Skill %d / %d"):format(tonumber(sk) or 0, tonumber(smax) or 0))
  end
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

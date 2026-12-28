-- Overlay: the coin, the upgrade arrow and the disenchant tint drawn on bag items. One pass over the bag buttons that are on screen, only when a bag opens or the bags change.
-- Nothing runs while no bag is open. Marks sit on a small holder per button that is created the first time that button needs a mark.
--   upgrade arrow (Gear module, setting gear.arrows)  -> items in the "Upgrade for you" group
--   coin (Items module, setting items.sellIcon)        -> Junk (bright), Vendor (dim), Check the AH (green)
--   disenchant tint (Gear module, setting gear.deMark) -> while the Disenchant spell waits for an item: blue = can be disenchanted, red = can not (ported from 4.6.154)
-- Bag windows that are not Blizzard's (Forever's own inventory, EllesmereUI, Bagnon, ElvUI ...): ported from the 4.6 bag pass. Mentor looks once at every frame for visible
-- slot buttons (in small slices, never a hitch), remembers the frames that hold them, and learns a new one the moment you hover a bag item.
local ns = AzerothMentor5NS
local I, S, A = ns.Items, ns.Settings, ns.Api
local ARROW, COIN = "Interface\\AddOns\\AzerothMentor5_Items\\arrow", "Interface\\Icons\\INV_Misc_Coin_01"

S.Define("gear", {
  { key = "deMark", default = true, kind = "check", label = "Disenchant tint", tip = "Tint bag items while Disenchant waits. When you click Disenchant (or Prospecting, Milling) and the game waits for an item: blue = it can be done to that item, red = it can not, amber = it is on your Disenchant ignore list.", tab = "Bags" },
  { key = "bindBadge", default = true, kind = "check", label = "Bind badge", tip = "BoE / SB badge on bag items. A tiny BoE (green: not bound yet, can be sold or traded), BoU (blue) or SB (red: soulbound gear) in the top left corner of each bag item.", tab = "Bags" },
  { key = "petBook", default = true, kind = "check", label = "Pet books", tip = "Demon icon on Grimoires. Every Grimoire has the same picture: a small Imp, Voidwalker, Succubus or Felhunter in the corner shows which demon learns it.", tab = "Bags" },
})

local function num(v) return type(v) == "number" and v or nil end
local function secret(v) return A.IsSecret(v) end
local function visible(f)
  if type(f.IsVisible) ~= "function" then return false end
  local v = f:IsVisible(); if secret(v) then return false end
  return v == true
end

-- ---------- finding the buttons ----------
local parents = setmetatable({}, { __mode = "k" })   -- frames known to hold bag slot buttons (not Blizzard's)
local function isSlotButton(f)
  if type(f.GetObjectType) ~= "function" then return false end
  local t = f:GetObjectType()
  if t == "Button" or t == "ItemButton" or t == "CheckButton" then return true end
  return t == "Frame" and (type(f.GetBagID) == "function" or type(f.GetSlotAndBagID) == "function" or (type(rawget(f, "bagID")) == "number" and type(rawget(f, "slotID")) == "number"))
end
local function gslot(btn)   -- the bag and slot a button stands for, whoever drew it
  local bag, slot
  if type(btn.GetBagID) == "function" then bag = A.Safe(btn.GetBagID, btn) end
  if bag == nil then bag = rawget(btn, "bagID") or rawget(btn, "bag") or rawget(btn, "bagId") end
  if bag == nil and type(btn.GetParent) == "function" then local p = btn:GetParent(); if p and type(p.GetID) == "function" then bag = A.Safe(p.GetID, p) end end
  if type(btn.GetSlotAndBagID) == "function" then local sl, bg = A.Safe(btn.GetSlotAndBagID, btn); if type(sl) == "number" and type(bg) == "number" then return bg, sl end end
  if type(btn.GetID) == "function" then slot = A.Safe(btn.GetID, btn) end
  if slot == nil or slot == 0 then slot = rawget(btn, "slotID") or rawget(btn, "slot") or rawget(btn, "slotId") end
  if type(bag) == "number" and type(slot) == "number" and bag >= 0 and bag <= 12 and slot >= 1 and slot <= 200 then return bag, slot end
end
-- an action bar, pet bar, dialog button or loot button also has an ID and a parent: never a bag slot
local NOTBAG = { "^ChatFrame", "^GeneralDock", "^FloatingChat", "^ChatConfig", "^ActionButton", "^MultiBar", "^PetAction", "^Stance", "^Possess", "^StaticPopup", "^GroupLoot", "^MasterLoot", "^Gossip", "^PVEFrame", "^LFG", "^LFD", "^Popup", "^GameMenu", "^Trade", "^Mail", "^QuestFrame", "^QuestInfo", "^Merchant", "^LootButton", "^Shapeshift", "^OverrideAction", "^ExtraAction", "^MultiCast", "^BT4", "^Dominos", "^ElvUI_Bar", "^ElvUIBar", "^MainMenuBar", "^MainActionBar", "^PetBar", "^StanceBar", "^Bar%d", "^LAB10", "Bartender", "Dominos", "ActionBar" }
local function nameBad(f)
  local nm = type(f.GetName) == "function" and f:GetName()
  if type(nm) ~= "string" then return false end
  for _, p in ipairs(NOTBAG) do if nm:find(p) then return true end end
  return false
end
local function notBag(f, bag, slot)
  local q, hops = f, 0
  while q and hops < 5 do
    if nameBad(q) then return true end
    q = type(q.GetParent) == "function" and q:GetParent() or nil; hops = hops + 1
  end
  local isItemBtn = type(f.GetBagID) == "function" or type(f.GetSlotAndBagID) == "function"
  if type(f.GetText) == "function" then local tx = A.Safe(f.GetText, f); if type(tx) == "string" and not secret(tx) and tx ~= "" then return true end end
  if not isItemBtn and (rawget(f, "action") ~= nil or rawget(f, "buttonType") ~= nil or rawget(f, "HotKey") ~= nil or rawget(f, "commandName") ~= nil or f.PetActionButton ~= nil) then return true end
  -- the picture on the button has to be the item in that bag slot (an empty slot shows no picture)
  local ic = f.icon or f.Icon or (type(f.GetName) == "function" and f:GetName() and _G[f:GetName() .. "IconTexture"])
  if type(ic) == "table" and type(ic.GetTexture) == "function" then
    local tex = ic:GetTexture()
    if type(tex) == "number" and not secret(tex) then
      local info = _G.C_Container and _G.C_Container.GetContainerItemInfo and A.Safe(_G.C_Container.GetContainerItemInfo, bag, slot)
      local want = type(info) == "table" and (info.iconFileID or info.iconFileId) or nil
      if type(want) == "number" and want ~= tex then return true end
      if want == nil and info == nil then return true end
    end
  end
  return false
end

local function eachButton(fn)
  local seen, n = {}, 0
  local frames = { _G.ContainerFrameCombinedBags }
  for i = 1, 13 do frames[#frames + 1] = _G["ContainerFrame" .. i] end
  for _, f in ipairs(frames) do
    if type(f) == "table" and f.IsShown and f:IsShown() == true then
      if f.EnumerateValidItems then
        local ok, iter, a, b = pcall(f.EnumerateValidItems, f)
        if ok and type(iter) == "function" then for _, btn in iter, a, b do n = n + 1; seen[btn] = true; fn(btn, f) end end
      elseif f.GetName and type(f:GetName()) == "string" then
        for j = 1, 40 do local btn = _G[f:GetName() .. "Item" .. j]; if btn and btn.IsShown and btn:IsShown() == true then n = n + 1; seen[btn] = true; fn(btn, f) end end
      end
    end
  end
  local nb = n
  -- the other bag windows: the frames learned so far
  for p in pairs(parents) do
    if visible(p) and type(p.GetChildren) == "function" then
      local kids = { p:GetChildren() }
      for i = 1, math.min(#kids, 400) do
        local k = kids[i]
        if not seen[k] and visible(k) and isSlotButton(k) then
          local bag, slot = gslot(k)
          if bag and not notBag(k, bag, slot) then n = n + 1; seen[k] = true; fn(k, p, bag, slot) end
        end
      end
    end
  end
  return n, nb
end
local function slotOf(btn, f)
  local bag = btn.GetBagID and num(btn:GetBagID()) or (f.GetID and num(f:GetID()))
  local slot = btn.GetID and num(btn:GetID())
  return bag, slot
end

-- one look at every frame, in slices of about 3 ms, for visible slot buttons: their parents are the other bag windows
local scanning, lastScan
local function scanSlice(f, found, t0)
  local clock = _G.debugprofilestop
  local n = 0
  while f and n < 12000 do
    n = n + 1
    local ok = pcall(function()
      if isSlotButton(f) and visible(f) then
        local bag, slot = gslot(f)
        if bag and not nameBad(f) and not notBag(f, bag, slot) then local p = f:GetParent(); if p then found[p] = true end end
      end
    end)
    f = _G.EnumerateFrames(f)
    if clock and n % 100 == 0 and clock() - t0 > 3 then break end
  end
  if f and _G.C_Timer then _G.C_Timer.After(0.02, function() scanSlice(f, found, clock and clock() or 0) end); return end
  scanning = nil
  local got = false
  for p in pairs(found) do if not parents[p] then parents[p] = true; got = true end end
  if got then ns.Ev.Coalesce("bagpaint2", 0.05, I.PaintBags) end
end
local function discover(force)
  if scanning or type(_G.EnumerateFrames) ~= "function" then return end
  local now = A.Now()
  if lastScan and now - lastScan < (force and 3 or 20) then return end
  lastScan = now; scanning = true
  scanSlice(_G.EnumerateFrames(), {}, _G.debugprofilestop and _G.debugprofilestop() or 0)
end
I.BagWindows = function() local n = 0; for _ in pairs(parents) do n = n + 1 end return n end

-- ---------- the marks ----------
I.arrowSize = function() return math.max(12, math.min(44, tonumber(S.Get("gear", "arrowSize")) or 20)) end
local function noMouse(fr) if fr.EnableMouse then fr:EnableMouse(false) end end
-- a keep item while Disenchant waits: this frame takes the CLICK only, so the item's own tooltip still shows
local function takeClick(fr)
  if fr.SetMouseClickEnabled and fr.SetMouseMotionEnabled then fr:SetMouseClickEnabled(true); fr:SetMouseMotionEnabled(false)
  elseif fr.EnableMouse then fr:EnableMouse(true) end
end
local function holder(btn)
  local h = btn.AM5Mark
  if not h then
    local ok, fr = pcall(_G.CreateFrame, "Frame", nil, btn)   -- a small frame above the button, so another addon's art can not cover the mark
    if not (ok and fr) then return nil end
    fr:SetAllPoints(btn); pcall(fr.SetFrameLevel, fr, (tonumber(type(btn.GetFrameLevel) == "function" and btn:GetFrameLevel() or 1) or 1) + 25)
    h = { f = fr }
    local h = h
    -- 5.0.302: while Disenchant waits, a keep item is covered by this frame (mouse on): the click never reaches the item, so nothing is cast and nothing protected is needed
    fr:SetScript("OnMouseUp", function(_, mb)
      local bag, slot = gslot(btn); if not (bag and slot) then return end
      local link = (_G.C_Container and _G.C_Container.GetContainerItemLink and A.Safe(_G.C_Container.GetContainerItemLink, bag, slot)) or (_G.GetContainerItemLink and A.Safe(_G.GetContainerItemLink, bag, slot))
      if type(link) ~= "string" or secret(link) then return end
      if h and h.guard then      -- a locked item while a vendor, the mail or the auction house is open: the click stops here
        if mb == "LeftButton" and _G.IsAltKeyDown and IsAltKeyDown() then I.ToggleLock(link) else ns.Say(link .. " is locked. Alt+left-click it to unlock.") end
        return
      end
      if not ns.Disenchant and ns.Load then ns.Load("extras") end
      local D = ns.Disenchant; if D and D.Guard then D.Guard(link) end
    end)
    noMouse(fr)      -- 5.0.660: AFTER the handler. Attaching a mouse handler turns a frame's mouse on, so a freshly marked item (SB, BoE, coin, arrow) could not be hovered or clicked until the bags were painted again
    h.arrow = fr:CreateTexture(nil, "OVERLAY", nil, 6); h.arrow:SetTexture(ARROW)
    h.coin = fr:CreateTexture(nil, "OVERLAY", nil, 6); h.coin:SetTexture(COIN); h.coin:SetSize(14, 14); h.coin:SetPoint("BOTTOMRIGHT", fr, "BOTTOMRIGHT", -2, 2)
    h.de = fr:CreateTexture(nil, "OVERLAY", nil, 5); h.de:SetAllPoints(); h.de:Hide()
    h.det = fr:CreateFontString(nil, "OVERLAY"); h.det:SetFont("Fonts\\FRIZQT__.TTF", 10, "OUTLINE"); h.det:SetPoint("BOTTOMRIGHT", fr, "BOTTOMRIGHT", -2, 2); h.det:Hide()
    h.bind = fr:CreateFontString(nil, "OVERLAY"); h.bind:SetFont("Fonts\\FRIZQT__.TTF", 9, "OUTLINE"); h.bind:SetPoint("TOPLEFT", fr, "TOPLEFT", 2, -2); h.bind:Hide()
    h.petbg = fr:CreateTexture(nil, "OVERLAY", nil, 5); h.petbg:SetColorTexture(0, 0, 0, 1); h.petbg:Hide()
    h.pet = fr:CreateTexture(nil, "OVERLAY", nil, 6); h.pet:SetTexCoord(.08, .92, .08, .92); h.pet:Hide()
    h.lock = fr:CreateTexture(nil, "OVERLAY", nil, 7); h.lock:SetTexture("Interface\\Buttons\\LockButton-Locked-Up"); h.lock:SetTexCoord(.2, .8, .2, .8); h.lock:SetSize(14, 14); h.lock:SetPoint("TOPLEFT", fr, "TOPLEFT", 1, -1); h.lock:Hide()
    btn.AM5Mark = h
  end
  return h
end

-- the disenchant tint: while the spell is waiting for an item (it is "targeting"), every bag item shows whether it can be used on
local deOn
local function deTargeting()
  if not (ns.Modules.IsOn("gear") and S.Get("gear", "deMark")) then return false end
  if not (_G.SpellIsTargeting and _G.SpellIsTargeting()) then return false end
  local cur = (_G.C_Spell and _G.C_Spell.IsCurrentSpell) or _G.IsCurrentSpell
  if not cur then return false end
  for _, sp in ipairs({ { 13262, "de" }, { 31252, "prospect" }, { 51005, "mill" } }) do
    local ok, v = pcall(cur, sp[1]); if ok and v == true then return sp[2] end
  end
  return false
end
local function deMark(bag, slot)
  if not (deOn and bag and slot) then return nil end
  local link = (_G.C_Container and _G.C_Container.GetContainerItemLink and A.Safe(_G.C_Container.GetContainerItemLink, bag, slot)) or (_G.GetContainerItemLink and A.Safe(_G.GetContainerItemLink, bag, slot))
  if type(link) ~= "string" or secret(link) then return nil end
  if deOn == "prospect" or deOn == "mill" then
    local it = A.ItemInfo(link:match("(item:[%-%d:]+)") or link)
    local info = _G.C_Container and _G.C_Container.GetContainerItemInfo and A.Safe(_G.C_Container.GetContainerItemInfo, bag, slot)
    local cnt = type(info) == "table" and tonumber(info.stackCount) or 0
    local want = (deOn == "prospect") and 7 or 9
    return (it and it.classID == 7 and it.subID == want and cnt >= 5) and "yes" or "no"
  end
  if not ns.Disenchant and ns.Load then ns.Load("extras") end
  local D = ns.Disenchant
  if not (D and D.Can) then return nil end
  local lid = tonumber(link:match("item:(%d+)")); if lid and I.Locked(lid) and D.Can(link) then return "keep" end
  if D.IsIgnored and D.IsIgnored(link) then return "ign" end      -- on your ignore list: its own colour, not the red of "can not"
  if D.Keep and D.Keep(link) and not (D.Allowed and D.Allowed(link)) then return "keep" end      -- an upgrade or an empty slot: never offered, stopped if you try
  return D.Can(link) and "yes" or "no"
end
local function deFor(h, mark)
  if not h then return end
  if not mark then h.de:Hide(); h.det:Hide(); return end
  if mark == "yes" then h.de:SetColorTexture(.1, .45, 1, .5); h.det:SetText(deOn == "prospect" and "PR" or (deOn == "mill" and "MI" or "DE")); h.det:SetTextColor(.7, .9, 1)
  elseif mark == "keep" then h.de:SetColorTexture(.2, .8, .2, .55); h.det:SetText("KP"); h.det:SetTextColor(.8, 1, .8)
  elseif mark == "ign" then h.de:SetColorTexture(.75, .5, .1, .5); h.det:SetText("IG"); h.det:SetTextColor(1, .9, .6)
  else h.de:SetColorTexture(1, .1, .1, .5); h.det:SetText("X"); h.det:SetTextColor(1, .75, .75) end
  h.de:Show(); h.det:Show()
end

-- binding badge (ported from the 4.6 Gear): BoE (not bound yet: can be sold or traded), BoU, or SB (soulbound gear)
local function bindMark(bag, slot)
  local info = _G.C_Container and _G.C_Container.GetContainerItemInfo and A.Safe(_G.C_Container.GetContainerItemInfo, bag, slot)
  if type(info) ~= "table" then return nil end
  local link = info.hyperlink; if type(link) ~= "string" or secret(link) then return nil end
  local cid, _, bt = select(12, A.Safe((_G.C_Item and _G.C_Item.GetItemInfo) or ns.Api.Old.GetItemInfo, link))
  if info.isBound == true then return (cid == 2 or cid == 4) and "SB" or nil end
  if bt == 2 then return "BoE" elseif bt == 3 then return "BoU" end
end
local BINDRGB = { BoE = { .35, 1, .45 }, BoU = { .5, .85, 1 }, SB = { 1, .45, .4 } }
local marked = {}
-- a bag addon's search or sorting hands a button to another item without the bags changing: the marks of the old item stayed on it (a fish with the BoE and arrow of a sword).
-- Each foreign button's picture is watched once: when it changes, its marks go at once and the bags are painted again a moment later.
local watched = setmetatable({}, { __mode = "k" })
local function watch(btn)
  if watched[btn] or not _G.hooksecurefunc then return end
  local ic = btn.icon or btn.Icon or (type(btn.GetName) == "function" and btn:GetName() and _G[btn:GetName() .. "IconTexture"])
  if type(ic) ~= "table" or type(ic.SetTexture) ~= "function" then return end
  watched[btn] = true
  local last = type(ic.GetTexture) == "function" and ic:GetTexture() or nil
  local function changed()
    local t = ic:GetTexture(); if secret(t) then return end
    if t ~= last then
      last = t; local h = btn.AM5Mark
      if type(h) == "table" and h.f then h.arrow:Hide(); h.coin:Hide(); h.bind:Hide(); h.pet:Hide(); h.petbg:Hide() end
      ns.Ev.Coalesce("bagpaint2", 0.05, I.PaintBags)
    end
  end
  pcall(_G.hooksecurefunc, ic, "SetTexture", changed)
  if type(btn.HookScript) == "function" then pcall(btn.HookScript, btn, "OnShow", function() ns.Ev.Coalesce("bagpaint2", 0.05, I.PaintBags) end) end      -- the same picture on another item still gets a fresh look
end
function I.PaintBags()
  for _, h in ipairs(marked) do h.arrow:Hide(); h.coin:Hide(); h.de:Hide(); h.det:Hide(); h.bind:Hide(); h.pet:Hide(); h.petbg:Hide(); h.lock:Hide(); h.guard = nil; noMouse(h.f) end
  marked = {}
  local wantArrow = ns.Modules.IsOn("gear") and S.Get("gear", "arrows")
  local wantCoin = ns.Modules.IsOn("items") and S.Get("items", "sellIcon")
  local wantBind = ns.Modules.IsOn("gear") and S.Get("gear", "bindBadge")
  local wantPet = ns.Modules.IsOn("gear") and S.Get("gear", "petBook") ~= false
  local wantLock = S.Get("items", "lock") ~= false; if wantLock then wantLock = false; for _, v in pairs((AzerothMentor5DB.m and AzerothMentor5DB.m.itemsData and AzerothMentor5DB.m.itemsData.keep) or {}) do if v == true or v == "keep" then wantLock = true; break end end end
  local guard = wantLock and I.ShopOpen()
  if not (wantArrow or wantCoin or wantBind or wantPet or wantLock or deOn) then return 0 end
  local by = {}
  for _, e in ipairs(I.Entries()) do by[e.rec.bag .. ":" .. e.rec.slot] = e end
  local n = 0
  local buttons, blizz = eachButton(function(btn, f, bag, slot)
    if not (bag and slot) then bag, slot = slotOf(btn, f) else watch(btn) end      -- a slot given by the scan = another addon's button
    if not (bag and slot) then return end
    local e = by[bag .. ":" .. slot]
    local g = e and e.group
    local h
    if wantArrow and g == "upgrade" then
      h = holder(btn); if not h then return end
      local sz = I.arrowSize()
      h.arrow:ClearAllPoints(); h.arrow:SetPoint("TOPRIGHT", h.f, "TOPRIGHT", 0, 0); h.arrow:SetSize(sz, sz)
      h.arrow:SetVertexColor(ns.Gear.UpgradeRGB()); h.arrow:Show(); marked[#marked + 1] = h; n = n + 1
    end
    if wantCoin and (g == "junk" or g == "vendor" or g == "ah") then
      h = h or holder(btn); if not h then return end
      if g == "ah" then h.coin:SetVertexColor(.4, 1, .4); h.coin:SetAlpha(1) else h.coin:SetVertexColor(1, 1, 1); h.coin:SetAlpha(g == "junk" and 1 or .6) end
      h.coin:Show(); marked[#marked + 1] = h; n = n + 1
    end
    if wantBind then
      local bm = bindMark(bag, slot)
      if bm then h = h or holder(btn); if h then local c = BINDRGB[bm]; h.bind:SetText(bm); h.bind:SetTextColor(c[1], c[2], c[3]); h.bind:Show(); marked[#marked + 1] = h; n = n + 1 end end
    end
    local _, picon = nil, nil; if wantPet and e and e.info then _, picon = A.PetBook(e.info.name) end
    if picon then
      h = h or holder(btn); if not h then return end
      local z = math.max(12, math.floor((tonumber(btn:GetWidth()) or 37) * .46))
      h.pet:ClearAllPoints(); h.pet:SetPoint("BOTTOMLEFT", h.f, "BOTTOMLEFT", 2, 2); h.pet:SetSize(z, z); h.pet:SetTexture(picon); h.pet:Show()
      h.petbg:ClearAllPoints(); h.petbg:SetPoint("TOPLEFT", h.pet, -1, 1); h.petbg:SetPoint("BOTTOMRIGHT", h.pet, 1, -1); h.petbg:Show(); marked[#marked + 1] = h; n = n + 1
    end
    if wantLock and e and I.Locked(e.rec.id) then
      h = h or holder(btn); if not h then return end
      if S.Get("items", "lockIcon") ~= false then
        h.lock:ClearAllPoints(); if h.bind:IsShown() then h.lock:SetPoint("LEFT", h.f, "LEFT", 1, 0) else h.lock:SetPoint("TOPLEFT", h.f, "TOPLEFT", 1, -1) end; h.lock:Show()
      end
      if guard then h.guard = true; takeClick(h.f) end
      marked[#marked + 1] = h; n = n + 1
    end
    if deOn then
      local m = deMark(bag, slot)
      if m then h = h or holder(btn); if h then deFor(h, m); if m == "keep" then takeClick(h.f) elseif not h.guard then noMouse(h.f) end; if not h.listed then h.listed = true end; marked[#marked + 1] = h end end
    end
  end)
  if (blizz or 0) == 0 then discover() end   -- no Blizzard bag on screen: a bag add-on window (it can be made of several frames, one per section: the scan finds them all)
  I.lastPaint = n
  return n
end

-- ---------- Lock: the click and the places where a locked item is guarded ----------
local function shown(n) local f = _G[n]; return type(f) == "table" and f.IsShown and f:IsShown() == true end
local function ahOpen() return shown("AuctionHouseFrame") or shown("AuctionFrame") end
function I.ShopOpen() return shown("MerchantFrame") or shown("MailFrame") or ahOpen() end
local function mouseSlot()      -- the bag slot under the mouse: its item link
  local f; if _G.GetMouseFoci then local t = A.Safe(_G.GetMouseFoci); f = type(t) == "table" and t[1] elseif _G.GetMouseFocus then f = A.Safe(_G.GetMouseFocus) end
  if type(f) ~= "table" then return nil end
  local bag, slot
  if type(f.GetParent) == "function" and type(f:GetParent()) == "table" and rawget(f:GetParent(), "AM5Mark") and rawget(f:GetParent(), "AM5Mark").f == f then f = f:GetParent() end
  if type(rawget(f, "bag")) == "number" and type(rawget(f, "slot")) == "number" then bag, slot = f.bag, f.slot elseif isSlotButton(f) then bag, slot = gslot(f); if bag and notBag(f, bag, slot) then return nil end end
  if not (bag and slot) then return nil end
  local l = (_G.C_Container and _G.C_Container.GetContainerItemLink and A.Safe(_G.C_Container.GetContainerItemLink, bag, slot)) or (_G.GetContainerItemLink and A.Safe(_G.GetContainerItemLink, bag, slot))
  if type(l) == "string" and not secret(l) then return l end
end
function I.LockUnderMouse() local l = mouseSlot(); if not l then ns.Say("Point at an item in your bags first."); return false end return I.ToggleLock(l) end
if _G.hooksecurefunc and type(_G.HandleModifiedItemClick) == "function" then
  pcall(_G.hooksecurefunc, "HandleModifiedItemClick", function(link)
    if S.Get("items", "lock") == false or not ns.Modules.IsOn("items") then return end
    if not (_G.IsAltKeyDown and IsAltKeyDown()) or (_G.IsShiftKeyDown and IsShiftKeyDown()) or (_G.IsControlKeyDown and IsControlKeyDown()) then return end
    if _G.GetMouseButtonClicked and GetMouseButtonClicked() == "RightButton" then return end
    if ahOpen() then return end      -- auction addons use Alt+click to search
    local l = mouseSlot(); if l and type(link) == "string" and l:match("item:(%d+)") == link:match("item:(%d+)") then I.ToggleLock(l) end
  end)
end
do
  local function again() ns.Ev.Coalesce("bagpaint2", .05, I.PaintBags); if ns.Loaded.bags and ns.Bags.Redraw then ns.Bags.Redraw() end end
  local hooked = {}
  local function watchShops()
    for _, n in ipairs({ "MerchantFrame", "MailFrame", "AuctionHouseFrame", "AuctionFrame" }) do local f = _G[n]; if type(f) == "table" and f.HookScript and not hooked[n] then hooked[n] = true; f:HookScript("OnHide", again); f:HookScript("OnShow", again) end end
    again()
  end
  for _, e in ipairs({ "MERCHANT_SHOW", "MAIL_SHOW", "AUCTION_HOUSE_SHOW" }) do ns.Ev.On(e, "itemlock", function() ns.Sched.After(.1, watchShops) end) end
end

-- ---------- when to paint ----------
local function repaint() ns.Ev.Coalesce("bagpaint2", 0.05, I.PaintBags) end
local function later() for _, d in ipairs({ 0.1, 0.5, 1.2 }) do ns.Sched.After(d, repaint) end end   -- bag add-ons fill their slots a moment after they show
ns.State.OnChange("bags", "overlay", function() ns.Ev.Coalesce("bagpaint2", 0.1, I.PaintBags) end)
S.OnChange("gear", "overlay", repaint)
S.OnChange("items", "overlay", repaint)
if _G.hooksecurefunc then
  for _, fn in ipairs({ "OpenAllBags", "ToggleAllBags", "ToggleBackpack", "OpenBag", "ToggleBag" }) do if type(_G[fn]) == "function" then pcall(_G.hooksecurefunc, fn, later) end end
end
-- hovering a bag item teaches Mentor which frame is the bag window
local TDP, E = _G.TooltipDataProcessor, _G.Enum and _G.Enum.TooltipDataType
if TDP and TDP.AddTooltipPostCall and E and E.Item then
  TDP.AddTooltipPostCall(E.Item, function(tt)
    if tt ~= _G.GameTooltip or type(tt.GetOwner) ~= "function" then return end
    local o = A.Safe(tt.GetOwner, tt)
    if type(o) ~= "table" or not isSlotButton(o) or type(o.GetParent) ~= "function" then return end
    local p = o:GetParent(); if not p or parents[p] then return end
    local bag, slot = gslot(o)
    if bag and not notBag(o, bag, slot) then parents[p] = true; repaint(); discover(true) end   -- one section known: find the other sections too
  end)
end
-- the disenchant watch: events register the first time bags are painted, never at login; each does one cheap check
local deWatch
local function deCheck()
  local now = deTargeting() or false
  if now == (deOn or false) then return end
  deOn = now or nil
  if deOn then discover(true) end
  repaint(); ns.Sched.After(0.15, repaint)
end
function I.DEWatch()
  if deWatch then return end; deWatch = true
  for _, e in ipairs({ "CURSOR_CHANGED", "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_INTERRUPTED" }) do
    ns.Ev.On(e, "deoverlay", function(ev, unit)
      if ev ~= "CURSOR_CHANGED" and unit ~= "player" then return end
      deCheck(); if ev ~= "CURSOR_CHANGED" then ns.Sched.After(0.1, deCheck) end
    end)
  end
end
ns.Sched.After(5, function() I.DEWatch() end)
function I.OverlayStatus() return ("arrows=%s coin=%s disenchant tint=%s | other bag windows known: %d | disenchant targeting now: %s"):format(tostring(S.Get("gear", "arrows")), tostring(S.Get("items", "sellIcon")), tostring(S.Get("gear", "deMark")), I.BagWindows(), tostring(deOn)) end
ns.Mark("Items/Overlay")

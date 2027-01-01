-- Stack buying (new in 5.0): hold a key and click an item at a vendor to buy a whole stack at once, with no quantity box. Alt-click by default (Ctrl or off in settings).
-- The vendor's own Shift-click quantity box still works. An item tooltip at a vendor says what the click will do. It only runs when YOU click; nothing is bought by itself.
-- Items the vendor sells in bundles (5 arrows at a time) are bought bundle by bundle until a stack is reached. The game refuses what you cannot afford or fit.
local ns = AzerothMentor5NS
local SB = {}
ns.StackBuy = SB
local S, A = ns.Settings, ns.Api

S.Define("vendor", {
  { key = "stackKey", default = "alt", kind = "choice", label = "Buy stack", tip = "Buy a whole stack with a click. Hold this key and click an item at a vendor to buy a full stack at once (no quantity box). Shift-click still opens the game's quantity box.", tab = "Stacks",
    choices = { { "alt", "Alt-click" }, { "ctrl", "Ctrl-click" }, { "off", "Off" } } },
  { key = "stackTip", default = true, kind = "check", label = "Stack tip", tip = "Say it on the vendor item tooltip. Adds one line to an item at a vendor: what the stack click will buy and what it costs.", tab = "Stacks" },
})
local function held()
  local k = S.Get("vendor", "stackKey")
  if k == "alt" then return _G.IsAltKeyDown and _G.IsAltKeyDown() == true
  elseif k == "ctrl" then return _G.IsControlKeyDown and _G.IsControlKeyDown() == true end
  return false
end
local function on() return ns.Modules.IsOn("vendor") and S.Get("vendor", "stackKey") ~= "off" end

-- what a stack click would buy for merchant slot i: { link, stack, bundle, calls, per, price }
function SB.Plan(i)
  local link = A.Str(A.Safe(_G.GetMerchantItemLink, i)); if not link then return nil end
  local _, _, price, bundle, avail = A.Safe(ns.Api.Old.GetMerchantItemInfo, i)
  price, bundle = A.Num(price) or 0, math.max(1, A.Num(bundle) or 1)
  avail = A.Num(avail)
  local stack = (A.ItemInfo(link) or {}).stack or 1      -- 5.0.754: nil while the game loads the item (it is asked for): no line this time, the next hover has it
  if stack <= 1 then return nil end   -- not a stackable item: the normal click is enough
  local want = stack
  if avail and avail >= 0 then want = math.min(want, avail * bundle) end
  local units = math.max(1, math.floor(want / bundle))   -- purchases of one bundle each
  local maxStack = tonumber(A.Safe(_G.GetMerchantItemMaxStack, i)) or 1
  return { link = link, stack = stack, bundle = bundle, units = units, items = units * bundle, price = price, total = price * units, maxStack = maxStack }
end
local function coins(c) return ns.Api.Old.GetCoinTextureString and ns.Api.Old.GetCoinTextureString(c) or (tostring(c) .. "c") end

function SB.Buy(i)
  local p = SB.Plan(i); if not p then return false end
  if _G.GetMoney and _G.GetMoney() < p.price then ns.Say("Not enough gold for that."); return false end
  local left = p.units
  -- one call may carry up to the game's per-call maximum when bundles are 1; otherwise one call per bundle
  if p.bundle == 1 then
    while left > 0 do local q = math.min(left, math.max(1, p.maxStack)); pcall(_G.BuyMerchantItem, i, q); left = left - q end
  else
    for _ = 1, math.min(left, 40) do pcall(_G.BuyMerchantItem, i, 1) end
  end
  ns.Say(("Bought %d x %s (%s)."):format(p.items, p.link, coins(p.total)))
  return true
end

local hooked
local function hook()
  if hooked or not _G.hooksecurefunc then return end
  hooked = true
  if _G.MerchantItemButton_OnModifiedClick then
    _G.hooksecurefunc("MerchantItemButton_OnModifiedClick", function(self, button)
      if not on() or button ~= "LeftButton" or not held() then return end
      if _G.IsShiftKeyDown and _G.IsShiftKeyDown() then return end
      local id = self and self.GetID and self:GetID(); if id then pcall(SB.Buy, id) end
    end)
  end
end
ns.Ev.On("MERCHANT_SHOW", "stackbuy", hook)
hook()

-- tooltip line on a vendor item
ns.Tips.Add("item", "stackbuy", function(tt, data, out)
  if not (on() and S.Get("vendor", "stackTip")) then return end
  local owner = tt and tt.GetOwner and tt:GetOwner(); local nm = owner and owner.GetName and owner:GetName()
  if type(nm) ~= "string" or not nm:find("^MerchantItem%d+ItemButton") then return end
  local id = owner.GetID and owner:GetID(); local p = id and SB.Plan(id); if not p then return end
  ns.Tips.Line(out, ("Mentor: %s-click buys %d for %s."):format(S.Get("vendor", "stackKey") == "ctrl" and "Ctrl" or "Alt", p.items, coins(p.total)), nil, .6, .85, 1)
end)

function SB.Report()
  local L = { "Stack buying check", ("Vendor module on: %s. Key: %s. Hook installed: %s. Vendor window open: %s"):format(tostring(ns.Modules.IsOn("vendor")), tostring(S.Get("vendor", "stackKey")), tostring(hooked or false), tostring(_G.MerchantFrame and _G.MerchantFrame:IsShown() or false)) }
  if _G.MerchantFrame and _G.MerchantFrame:IsShown() and _G.GetMerchantNumItems then
    for i = 1, math.min(tonumber(_G.GetMerchantNumItems()) or 0, 12) do
      local p = SB.Plan(i)
      L[#L + 1] = p and ("slot %d: %s  stack %d, bundle %d, would buy %d for %s (max per call %d)"):format(i, p.link, p.stack, p.bundle, p.items, coins(p.total), p.maxStack) or ("slot %d: not a stack item"):format(i)
    end
  else L[#L + 1] = "Open a vendor and run this again to see what each item would buy." end
  return table.concat(L, "\n")
end

-- QuestBuy: driven only by your quest log. When a quest still needs an item, the matching item at a vendor gets a green border and "Quest: buy N",
-- and the vendor is remembered for that item so its tooltip can say what it sells for your quests. Nothing shows for quests you do not have.
-- The coin over a remembered (or seed-data) vendor's nameplate is drawn only while its setting is on; it listens to nameplate and quest events only then.
local ns = AzerothMentor5NS
local Q = {}
ns.QuestBuy = Q
local S, A = ns.Settings, ns.Api
local function db() AzerothMentor5DB.m = AzerothMentor5DB.m or {}; local d = AzerothMentor5DB.m.questBuy or {}; AzerothMentor5DB.m.questBuy = d; d.vendors = d.vendors or {}; return d end

-- items the quest log still needs: name -> { need, quest }
function Q.Wanted()
  local out = {}
  local QL = _G.C_QuestLog
  local function take(title, text, kind, done)
    if done or kind ~= "item" or type(text) ~= "string" then return end
    local name, have, need = text:match("^(.-):%s*(%d+)%s*/%s*(%d+)")
    have, need = tonumber(have), tonumber(need)
    if name and have and need and have < need then out[name] = { need = need - have, quest = title } end
  end
  if QL and QL.GetNumQuestLogEntries and QL.GetInfo and QL.GetQuestObjectives then
    for i = 1, math.min(A.Num(A.Safe(QL.GetNumQuestLogEntries)) or 0, 60) do
      local info = A.Safe(QL.GetInfo, i)
      if type(info) == "table" and not info.isHeader and info.questID then
        for _, o in ipairs(A.Safe(QL.GetQuestObjectives, info.questID) or {}) do take(info.title, o.text, o.type, o.finished) end
      end
    end
  end
  return out
end
function Q.NpcOf(guid)
  if type(guid) ~= "string" or A.IsSecret(guid) then return nil end
  local kind, _, _, _, _, id = strsplit("-", guid)
  if kind == "Creature" then return tonumber(id) end
end
-- vendors that sell something a quest still needs: npc id -> true (remembered first, then the seed data)
local vcache, vcacheT
function Q.VendorsNow()
  if vcache and A.Now() - vcacheT < 2 then return vcache end
  local out = {}; vcache, vcacheT = out, A.Now()
  local want = Q.Wanted(); if not next(want) then return out end
  for item, v in pairs(db().vendors) do if want[item] and v.npc then out[v.npc] = true end end
  if ns.Vendors and ns.Vendors.Available() then
    for item in pairs(want) do
      if not db().vendors[item] then for _, sv in ipairs(ns.Vendors.For(item, 3)) do if sv.npc then out[sv.npc] = true end end end
    end
  end
  return out
end
local coins = {}
local function coin(unit)
  local P = _G.C_NamePlate; local plate = P and P.GetNamePlateForUnit and A.Safe(P.GetNamePlateForUnit, unit); if not plate then return end
  local npc = Q.NpcOf(A.Safe(_G.UnitGUID, unit))
  local f = coins[plate]
  if not (npc and Q.VendorsNow()[npc]) then if f then f:Hide() end return end
  if not f then
    f = CreateFrame("Frame", nil, plate); f:SetSize(22, 22)
    f.tex = f:CreateTexture(nil, "ARTWORK"); f.tex:SetAllPoints(); f.tex:SetTexture("Interface\\Icons\\INV_Misc_Coin_01")
    coins[plate] = f
  end
  local lift = (ns.NpcIcons and ns.NpcIcons.RowHeight and ns.NpcIcons.RowHeight(plate)) or 0
  f:ClearAllPoints(); f:SetPoint("BOTTOM", plate, "TOP", 0, 4 + lift); f:Show()
end
local function redraw()
  for _, f in pairs(coins) do f:Hide() end
  if not (ns.Modules.IsOn("vendor") and S.Get("vendor", "questCoin")) then return end
  local L = _G.C_NamePlate and A.Safe(_G.C_NamePlate.GetNamePlates)
  if type(L) == "table" then for _, pl in ipairs(L) do local u = pl.namePlateUnitToken or (pl.UnitFrame and pl.UnitFrame.unit); if type(u) == "string" then coin(u) end end end
end
function Q.CoinListen()
  local on = ns.Modules.IsOn("vendor") and S.Get("vendor", "questCoin")
  if on then
    ns.Ev.On("NAME_PLATE_UNIT_ADDED", "questcoin", function(_, unit) if next(db().vendors) or next(Q.Wanted()) then coin(unit) end end)
    ns.Ev.On("NAME_PLATE_UNIT_REMOVED", "questcoin", function(_, unit)
      local P = _G.C_NamePlate; local plate = P and A.Safe(P.GetNamePlateForUnit, unit); if plate and coins[plate] then coins[plate]:Hide() end
    end)
    local function again() vcache = nil; ns.Ev.Coalesce("questcoin", 1, redraw) end
    ns.Ev.On("QUEST_LOG_UPDATE", "questcoin", again); ns.Ev.On("BAG_UPDATE_DELAYED", "questcoin", again)
    redraw()
  else
    ns.Ev.Off("NAME_PLATE_UNIT_ADDED", "questcoin"); ns.Ev.Off("NAME_PLATE_UNIT_REMOVED", "questcoin")
    ns.Ev.Off("QUEST_LOG_UPDATE", "questcoin"); ns.Ev.Off("BAG_UPDATE_DELAYED", "questcoin")
    for _, f in pairs(coins) do f:Hide() end
  end
end
local marks = {}
local function mark(btn)
  local m = marks[btn]
  if not m then
    m = CreateFrame("Frame", nil, btn); m:SetAllPoints()
    m.edge = m:CreateTexture(nil, "OVERLAY"); m.edge:SetAllPoints(); m.edge:SetColorTexture(.2, 1, .3, .22)
    m.t = m:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall"); m.t:SetPoint("BOTTOM", btn, "TOP", 0, 1); m.t:SetTextColor(.3, 1, .4)
    marks[btn] = m
  end
  return m
end
function Q.Paint()
  for _, m in pairs(marks) do m:Hide() end
  if not (ns.Modules.IsOn("vendor") and S.Get("vendor", "questBuy")) then return 0 end
  local mf = _G.MerchantFrame; if not (mf and mf.IsShown and mf:IsShown() == true) then return 0 end
  local want = Q.Wanted(); if not next(want) then return 0 end
  local per, page, n = tonumber(_G.MERCHANT_ITEMS_PER_PAGE) or 10, tonumber(mf.page) or 1, 0
  local vname = A.Safe(_G.UnitName, "npc")
  for i = 1, per do
    local btn = _G["MerchantItem" .. i .. "ItemButton"]
    if btn and btn.IsShown and btn:IsShown() == true then
      local link = A.Safe(_G.GetMerchantItemLink, (page - 1) * per + i)
      local info = type(link) == "string" and A.ItemInfo(link)
      local w = info and want[info.name]
      if w then
        local m = mark(btn); m:Show(); m.t:SetText("Quest: buy " .. w.need); n = n + 1
        db().vendors[info.name] = { name = type(vname) == "string" and vname or "vendor", quest = w.quest, npc = Q.NpcOf(A.Safe(_G.UnitGUID, "npc")) }
      end
    end
  end
  return n
end
function Q.OnEvent(e) ns.Sched.After(0.2, Q.Paint) end
if _G.MerchantFrame_Update and _G.hooksecurefunc then pcall(_G.hooksecurefunc, "MerchantFrame_Update", function() ns.Ev.Coalesce("questbuy", 0.1, Q.Paint) end) end
-- tooltip on a vendor you opened before: what it sells for your quests
ns.Tips.Add("unit", "questbuy", function(tt, data, out)
  if not (ns.Modules.IsOn("vendor") and S.Get("vendor", "questBuy")) then return end
  local name = _G.UnitName and A.Safe(_G.UnitName, "mouseover"); if type(name) ~= "string" then return end
  local want = Q.Wanted(); if not next(want) then return end
  for item, v in pairs(db().vendors) do if v.name == name and want[item] then ns.Tips.Line(out, ("Mentor: sells %s (%d) for %s"):format(item, want[item].need, tostring(want[item].quest)), nil, .3, 1, .4) end end
end, 60)
ns.Tips.Want("unit", "vendor")      -- the unit tooltip hook is installed only once this body is loaded (the first vendor you open)
S.Define("vendor", { { key = "lookup", default = true, kind = "check", label = "Quest vendors", tip = "Vendor lookups for quest items. A tooltip line and a Where to buy card: who sells an item a quest in your log still needs, nearest first. Vendors you open yourself are remembered and win over the seed list.", tab = "Quests" }, { key = "questBuy", default = true, kind = "check", label = "Quest buys at vendors", tip = "Marks the item a quest in your log still needs, and remembers which vendor sold it.", tab = "Quests" },
  { key = "questCoin", default = false, kind = "check", label = "Coin mark", tip = "Coin over quest vendors' nameplates. A small coin above the nameplate of a vendor that sells something a quest in your log still needs (vendors you opened before, plus the vendor data). Listens to nameplate and quest events only while this is on.", tab = "Quests" } })
S.OnChange("vendor", "questcoin", function(key) if key == "questCoin" then Q.CoinListen() end end)
if S.Get("vendor", "questCoin") then Q.CoinListen() end
ns.Mark("Vendor/QuestBuy")

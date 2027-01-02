-- QuestPick: when a quest offers a choice of rewards, a card lists each one next to the others: can you use it, how much better than what you wear, what it sells for, and which one to take.
-- Click a line to take that reward (the same quest calls the default quest window and DialogueUI use).
local ns = AzerothMentor5NS
local QP = {}
ns.QuestPick = QP
local S, A = ns.Settings, ns.Api
local function get(k) return S.Get("gear", k) end
local tries = 0
local function info(link)
  local gi = _G.C_Item and _G.C_Item.GetItemInfo or ns.Api.Old.GetItemInfo
  local r = {}; if gi then r = { A.Safe(gi, link) } end
  return r
end
QP.why = "not tried yet"
function QP.Rows()
  local n = A.Num(A.Safe(_G.GetNumQuestChoices)) or 0
  if n < 2 then QP.why = "the quest offers " .. n .. " reward choice(s); the card needs 2 or more"; return nil end
  if not _G.GetQuestItemLink then QP.why = "this client has no GetQuestItemLink"; return nil end
  local G = ns.Gear; if not (G and G.Compare) then QP.why = "Gear is not loaded"; return nil end
  local list, pending = {}, false
  for i = 1, n do
    local link = A.Safe(_G.GetQuestItemLink, "choice", i)
    local name, tex, cnt = A.Safe(_G.GetQuestItemInfo, "choice", i)
    if type(link) ~= "string" then pending = true else
      local c = G.Compare(link) or {}
      if c.kind == "pending" then pending = true end
      local gi = ns.Api.Old.GetItemInfo or (_G.C_Item and _G.C_Item.GetItemInfo)
      local price = gi and select(11, A.Safe(gi, link)) or nil
      price = (tonumber(price) or 0) * (tonumber(cnt) or 1)
      local score = (c.kind == "empty" and 1000) or (c.kind == "upgrade" and (tonumber(c.pct) or 0)) or nil
      list[#list + 1] = { i = i, link = link, name = name or link, tex = tex, c = c, price = price, score = score, cnt = tonumber(cnt) or 1 }
    end
  end
  return list, pending
end
local function verdict(e)
  local k = e.c.kind
  if k == "empty" then return "|cff40ff60New slot|r"
  elseif k == "upgrade" then return ("|cff40ff60Upgrade +%d%%|r"):format(math.floor((tonumber(e.c.pct) or 0) + .5))
  elseif k == "cant" then return "|cffff5050Can't use|r"
  elseif k == "later" then return "|cffffb040Later|r"
  elseif k == "downgrade" then return "|cffff8060Not better|r"
  elseif k == "skip" then return "|cff9a9a9aNot compared|r" end
  return "|cff9a9a9a-|r"
end
-- a click on a reward line takes that reward and hands the quest in (the same as clicking it and pressing Complete in the quest window)
function QP.Take(i)
  if A.InCombat() or not i then return end
  if type(_G.GetQuestReward) == "function" then pcall(_G.GetQuestReward, i) end
end
-- ---------- bag space and the cheapest item that can go (5.0.323) ----------
function QP.FreeSlots()
  local fn = (_G.C_Container and _G.C_Container.GetContainerNumFreeSlots) or _G.GetContainerNumFreeSlots; if not fn then return nil end
  local free, any = 0, false
  for b = 0, (tonumber(_G.NUM_TOTAL_EQUIPPED_BAG_SLOTS) or 4) do local ok, n, kind = pcall(fn, b); n = ok and tonumber(n) or nil; if n then any = true; if (tonumber(kind) or 0) == 0 then free = free + n end end end
  return any and free or nil
end
function QP.Cheapest()
  if not (ns.Load and ns.Load("helpers") and ns.Supply and ns.Supply.Clear) then return nil end
  local ok, _, list = pcall(ns.Supply.Clear); if ok and type(list) == "table" then return list[1] end
end
function QP.Delete(c)
  local C = _G.C_Container
  local okL, cur = pcall((C and C.GetContainerItemLink) or _G.GetContainerItemLink, c.bag, c.slot)
  if not okL or cur ~= c.link then return false end      -- the slot changed since the row was drawn
  local pick = (C and C.PickupContainerItem) or _G.PickupContainerItem
  if not (pick and _G.DeleteCursorItem) then return false end
  if _G.ClearCursor then pcall(_G.ClearCursor) end
  pcall(pick, c.bag, c.slot); pcall(_G.DeleteCursorItem)
  return true
end
function QP.Show()
  if not (ns.Modules.IsOn("gear") and get("qpick") ~= false) then QP.why = "Arrows or the Quest reward card setting is off"; return end
  if A.InCombat() then QP.why = "in combat"; return end
  local list, pending = QP.Rows()
  if (pending or not list or #list < 2) and tries < 6 then tries = tries + 1; ns.Sched.After(0.6, QP.Show) end      -- item data can arrive late: try again before giving up
  if not list or #list < 2 then QP.why = QP.why ~= "not tried yet" and QP.why or "the reward items were not known yet"; ns.Dock.Remove("questpick"); return end
  QP.why = "shown (" .. #list .. " rewards)"
  local best, bestScore = nil, 0
  for _, e in ipairs(list) do if e.score and e.score > bestScore then best, bestScore = e, e.score end end
  local why
  if best then why = best.c.kind == "empty" and "fills an empty slot" or ("%d%% better than what you wear"):format(math.floor((tonumber(best.c.pct) or 0) + .5))
  else
    local top = 0
    for _, e in ipairs(list) do if e.price > top then best, top = e, e.price end end
    if best and top > 0 then why = "no upgrade here: sells for the most" else best = nil end
  end
  local rows = {}
  for _, e in ipairs(list) do
    local parts = { e.name }
    if get("qp_verdict") ~= false then parts[#parts + 1] = verdict(e) end
    if get("qp_price") ~= false and e.price > 0 then parts[#parts + 1] = "|cffb0b0b0sells " .. A.Money(e.price, "colour") .. "|r" end
    if best and e == best then parts[#parts + 1] = "|cffffd060<- take this|r" end
    rows[#rows + 1] = { type = "pick", text = table.concat(parts, "   "), icon = get("qp_icon") ~= false and e.tex or nil, link = e.link, click = function() QP.Take(e.i) end, clickTip = "Click: take " .. tostring(e.name) .. " and hand the quest in." }
  end
  if best then table.insert(rows, 1, { type = "best", text = "|cffffd060Best:|r " .. best.name .. " (" .. why .. ")", icon = get("qp_icon") ~= false and best.tex or nil, click = function() QP.Take(best.i) end, clickTip = "Click: take " .. tostring(best.name) .. " and hand the quest in." }) end
  -- 5.0.323: no free bag slot: the reward would not fit. Offer the cheapest thing that can go (same rule as the loot window: never quest items, rare or better, or upgrades); click once to arm, again within 5 seconds to delete
  if get("qp_delete") ~= false and QP.FreeSlots() == 0 then
    local c = QP.Cheapest()
    rows[#rows + 1] = { type = "pick", text = "|cffff5040Bags full|r" .. (c and "" or "   |cffb0b0b0nothing safe to delete: sell something|r"), icon = "Interface\\Icons\\INV_Misc_Bag_08" }
    if c then
      local mine = QP.armed and QP.armed.bag == c.bag and QP.armed.slot == c.slot and QP.armed.link == c.link
      rows[#rows + 1] = { type = "pick", text = (mine and "|cffff5040Click again to delete:|r " or "Delete: ") .. c.name .. (c.count > 1 and (" x" .. c.count) or "") .. "   |cffb0b0b0worth " .. A.Money(c.value, "colour") .. "|r", icon = c.icon,
        link = c.link, clickTip = "Cheapest item in your bags. Click once, then again within 5 seconds, to delete it for good so the reward fits. Quest items, rare or better items and upgrades are never offered.",
        click = function()
          if mine then QP.armed = nil; QP.Delete(c); ns.Sched.After(.5, QP.Show)
          else QP.armed = c; ns.Sched.After(5, function() if QP.armed == c then QP.armed = nil; QP.Show() end end); QP.Show() end
        end }
    end
  end
  ns.Dock.Show("questpick", { force = true, title = "Rewards", icon = "Interface\\Icons\\INV_Misc_Note_02", w = 430, rows = rows, tip = "Compares your quest reward choices with what you wear. Click a line to take that reward and hand the quest in. Right-click to snooze." })
end
local hooked
function QP.OnEvent(ev)
  if ev == "QUEST_FINISHED" then ns.Dock.Remove("questpick"); return end      -- the quest window closed (also when another quest window, like DialogueUI, replaces the default one)
  if ev ~= "QUEST_COMPLETE" then return end
  tries = 0; ns.Sched.After(0.3, QP.Show)
  local qf = _G.QuestFrame      -- the card goes when the quest window closes (no extra event needed)
  if not hooked then
    hooked = true
    local function gone() ns.Dock.Remove("questpick") end      -- the card closes and leaves no tile in the dock: it only exists while the choice is open
    if qf and qf.HookScript then pcall(qf.HookScript, qf, "OnHide", gone) end
    if _G.hooksecurefunc then
      if type(_G.GetQuestReward) == "function" then pcall(_G.hooksecurefunc, "GetQuestReward", gone) end        -- the quest is handed in (button or automatic)
      if type(_G.QuestInfoItem_OnClick) == "function" then pcall(_G.hooksecurefunc, "QuestInfoItem_OnClick", gone) end   -- a reward is picked
    end
  end
end
function QP.Report()
  local nq = A.Safe(_G.GetNumQuestChoices)
  return ("Quest reward card\nLast try: %s\nChoices the quest window reports now: %s\nQuest window open: %s\nArrows on: %s, Quest reward card setting: %s"):format(
    tostring(QP.why), tostring(nq), tostring(_G.QuestFrame and _G.QuestFrame.IsShown and _G.QuestFrame:IsShown()), tostring(ns.Modules.IsOn("gear")), tostring(get("qpick") ~= false))
end
function QP.Example()
  ns.Dock.Show("questpick", { force = true, title = "Rewards", icon = "Interface\\Icons\\INV_Misc_Note_02", w = 430, rows = {
    { type = "best", text = "|cffffd060Best:|r Rune-Etched Ring (14% better than what you wear)", icon = "Interface\\Icons\\INV_Jewelry_Ring_06" },
    { type = "pick", text = "Golem War Cloak   |cffff8060Not better|r   |cffb0b0b0sells 20s|r", icon = "Interface\\Icons\\INV_Misc_Cape_08" },
    { type = "pick", text = "Rune-Etched Ring   |cff40ff60Upgrade +14%|r   |cffb0b0b0sells 12s|r   |cffffd060<- take this|r", icon = "Interface\\Icons\\INV_Jewelry_Ring_06" },
    { type = "pick", text = "Giantstone Medallion   |cffff5050Can't use|r   |cffb0b0b0sells 16s|r", icon = "Interface\\Icons\\INV_Jewelry_Necklace_07" } } })
end
S.Define("gear", {
  { key = "qpick", default = true, kind = "check", label = "Quest reward card", tip = "When a quest offers a choice of rewards, a card compares them: can you use it, how much better than what you wear, what it sells for, and which one to take. It never picks for you.", tab = "Quests" },
  { key = "qp_icon", default = true, kind = "check", label = "Line: item icon", tip = "Shows each reward's picture on the card.", tab = "Quests" },
  { key = "qp_verdict", default = true, kind = "check", label = "Line: verdict", tip = "Shows Upgrade, Can't use, Later or Not better for each reward.", tab = "Quests" },
  { key = "qp_delete", default = true, kind = "check", label = "Delete line", tip = "Line: delete when bags are full. When your bags have no free slot, the card offers the cheapest item that can go (never quest items, rare or better, or upgrades). Click once, then again within 5 seconds, to delete it so the reward fits.", tab = "Quests" },
  { key = "qp_price", default = true, kind = "check", label = "Line: sell price", tip = "Shows what each reward sells for at a vendor.", tab = "Quests" },
})
ns.Mark("Items/QuestPick")

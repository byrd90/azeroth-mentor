-- Qol: four things Mentor can do by itself at vendors, invites and quest givers. Every one is OFF until you switch it on, says what it did,
-- and Shift skips it. Events are registered only for the switches that are on (nothing listens otherwise).
local ns = AzerothMentor5NS
local Q = {}
ns.Qol = Q
local S, A = ns.Settings, ns.Api
local function say(t) if ns.Say then ns.Say(t) end end
local function get(k) return S.Get("qol", k) == true end
local function shift() return A.Yes(_G.IsShiftKeyDown) end
local C = _G.C_Container
local function nSlots(b) local n = (C and C.GetContainerNumSlots and A.Safe(C.GetContainerNumSlots, b)) or A.Safe(_G.GetContainerNumSlots, b); return tonumber(n) or 0 end
local function slotInfo(b, s)   -- quality, link, count
  if C and C.GetContainerItemInfo then local i = A.Safe(C.GetContainerItemInfo, b, s); if type(i) == "table" then return i.quality, i.hyperlink, i.stackCount or 1, i.hasNoValue end return end
  if _G.GetContainerItemInfo then local _, n, _, q, _, _, l, _, nv = A.Safe(_G.GetContainerItemInfo, b, s); return q, l, n or 1, nv end
end
local function useItem(b, s) if C and C.UseContainerItem then C.UseContainerItem(b, s) elseif _G.UseContainerItem then _G.UseContainerItem(b, s) end end
local function money(c) return A.Money and A.Money(c) or (tostring(c) .. "c") end

function Q.Junk()
  local out, total = {}, 0
  for b = 0, tonumber(_G.NUM_TOTAL_EQUIPPED_BAG_SLOTS) or tonumber(_G.NUM_BAG_SLOTS) or 4 do
    for s = 1, math.min(nSlots(b), 40) do
      local q, link, count, nv = slotInfo(b, s)
      if q == 0 and type(link) == "string" and not nv then
        local price = tonumber((select(11, A.Safe(ns.Api.Old.GetItemInfo, link)))) or 0
        if price > 0 then out[#out + 1] = { b, s, link, price * (count or 1) }; total = total + price * (count or 1) end
      end
    end
  end
  return out, total
end
local function merchantOpen() return _G.MerchantFrame and _G.MerchantFrame.IsShown and _G.MerchantFrame:IsShown() end
function Q.Sell(auto)
  local list, total = Q.Junk()
  if #list == 0 then if not auto then say("No grey junk to sell.") end return end
  local i, sold = 0, 0
  local function step()
    if not merchantOpen() then if sold > 0 then say(("Sold %d junk item%s (the vendor closed)."):format(sold, sold == 1 and "" or "s")) end return end
    local n = 0
    while i < #list and n < 6 do
      i = i + 1; n = n + 1; local e = list[i]
      local q, link = slotInfo(e[1], e[2])
      if q == 0 and link == e[3] then useItem(e[1], e[2]); sold = sold + 1 end      -- only the same grey item, never anything else
    end
    if i < #list then ns.Sched.After(0.15, step) else say(("Sold %d junk item%s for %s."):format(sold, sold == 1 and "" or "s", money(total))) end
  end
  step()
end
function Q.Repair()
  if not (A.Yes(_G.CanMerchantRepair)) then return end
  local cost, can = A.Safe(_G.GetRepairAllCost)
  cost = tonumber(cost) or 0
  if cost <= 0 then return end
  if cost > (tonumber((A.Safe(_G.GetMoney))) or 0) then say("Your gear needs " .. money(cost) .. " of repairs; you do not have enough gold.") return end
  pcall(_G.RepairAllItems, false)
  say("Repaired your gear for " .. money(cost) .. ".")
end

local btn
local function button()
  local mf = _G.MerchantFrame; if not mf then return end
  if not btn then
    btn = CreateFrame("Button", nil, mf, "UIPanelButtonTemplate")
    btn:SetSize(150, 22); btn:SetPoint("TOPLEFT", mf, "BOTTOMLEFT", 8, 2)
    btn:SetScript("OnClick", function() Q.Sell(false) end)
    btn:SetScript("OnEnter", function(s)
      if not _G.GameTooltip then return end
      local l, t = Q.Junk(); GameTooltip:SetOwner(s, "ANCHOR_RIGHT"); GameTooltip:AddLine("Sell grey junk", 1, 1, 1)
      GameTooltip:AddLine(#l .. " item" .. (#l == 1 and "" or "s") .. " worth " .. money(t) .. ". Grey items only.", .8, .8, .8, true); GameTooltip:Show()
    end)
    btn:SetScript("OnLeave", function() if _G.GameTooltip then GameTooltip:Hide() end end)
  end
  local l = Q.Junk(); btn:SetText(#l > 0 and ("Sell junk (" .. #l .. ")") or "No junk to sell"); btn:SetEnabled(#l > 0); btn:Show()
end
local function onMerchant()
  if get("button") then button() elseif btn then btn:Hide() end
  if shift() then return end
  if get("repair") then Q.Repair() end
  if get("sell") then Q.Sell(true) end
end

-- ---- party invites (ported from the 4.6 QoL): a friend (character or Battle.net) or a name on your list is accepted when you are not in a group; Shift skips it.
-- Anyone else gets the normal invite window with an "Always accept" button that puts them on the list (Settings > Screen > Helpers > Always accept invites from).
local function lc(n) return type(n) == "string" and n:lower() or "" end
local function bnetTagOf(name, guid)
  local B = _G.C_BattleNet
  if guid and B and B.GetAccountInfoByGUID then
    local t = A.Safe(B.GetAccountInfoByGUID, guid)
    if type(t) == "table" and type(t.battleTag) == "string" then return t.battleTag end
  end
  if type(name) == "string" and B and B.GetFriendAccountInfo and _G.BNGetNumFriends then
    local short = lc(name:match("^([^%-]+)") or name)
    local n = tonumber(A.Safe(_G.BNGetNumFriends)) or 0
    for i = 1, math.min(n, 200) do
      local t = A.Safe(B.GetFriendAccountInfo, i)
      local g = type(t) == "table" and t.gameAccountInfo
      if type(g) == "table" and type(g.characterName) == "string" and lc(g.characterName) == short and type(t.battleTag) == "string" then return t.battleTag end
    end
  end
end
local function isFriend(name, guid)
  if guid and _G.C_FriendList and _G.C_FriendList.IsFriend and A.Yes(_G.C_FriendList.IsFriend, guid) then return true end
  if guid and _G.C_BattleNet and _G.C_BattleNet.GetAccountInfoByGUID and type(A.Safe(_G.C_BattleNet.GetAccountInfoByGUID, guid)) == "table" then return true end
  if type(name) == "string" and name ~= "" and _G.C_FriendList and _G.C_FriendList.GetFriendInfo then
    if type(A.Safe(_G.C_FriendList.GetFriendInfo, name:match("^([^%-]+)") or name)) == "table" then return true end
  end
  return false
end
local function listed(name, tag)
  local raw = S.Get("qol", "inviteNames"); if type(raw) ~= "string" or raw == "" then return false end
  local full = lc(name); local short = lc(type(name) == "string" and name:match("^([^%-]+)") or name)
  for tok in raw:gmatch("[^,;\n]+") do
    tok = lc((tok:gsub("^%s+", ""):gsub("%s+$", "")))
    if tok ~= "" and (tok == full or tok == short or (tag and tok == lc(tag))) then return true end
  end
  return false
end
local function addName(n)
  if type(n) ~= "string" or n == "" then return end
  local raw = S.Get("qol", "inviteNames"); raw = type(raw) == "string" and raw or ""
  S.Set("qol", "inviteNames", raw == "" and n or (raw .. ", " .. n))
end
local lastInv, invB
local function hideBtns() if invB then invB.c:Hide(); invB.t:Hide() end end
local function acceptNow() pcall(_G.AcceptGroup); if _G.StaticPopup_Hide then pcall(_G.StaticPopup_Hide, "PARTY_INVITE") end end
local function showBtns()
  local pop; for i = 1, 4 do local p = _G["StaticPopup" .. i]; if p and p.IsShown and p:IsShown() == true and p.which == "PARTY_INVITE" then pop = p end end
  local inv = lastInv; if not (pop and inv) then return end
  if not invB then
    local W = ns.Window
    invB = { c = W.Button(_G.UIParent, "", function() local i = lastInv; if i then addName(i.name); say(tostring(i.name) .. " is on your always-accept list."); acceptNow() end hideBtns() end, 300, 22),
             t = W.Button(_G.UIParent, "", function() local i = lastInv; if i and i.tag then addName(i.tag); say("Battle.net account " .. i.tag .. " is on your always-accept list."); acceptNow() end hideBtns() end, 300, 22) }
    invB.c:SetFrameStrata("DIALOG"); invB.t:SetFrameStrata("DIALOG")
  end
  invB.c:SetLabel("Always accept from " .. tostring(inv.name)); invB.c:ClearAllPoints(); invB.c:SetPoint("TOP", pop, "BOTTOM", 0, -4); invB.c:Show()
  if inv.tag then invB.t:SetLabel("Always accept from Battle.net: " .. inv.tag); invB.t:ClearAllPoints(); invB.t:SetPoint("TOP", invB.c, "BOTTOM", 0, -3); invB.t:Show() else invB.t:Hide() end
  if pop.HookScript and not pop.am5InvHook then pop.am5InvHook = true; pop:HookScript("OnHide", hideBtns) end
end
local function onInvite(_, name, ...)
  if shift() or not get("invite") then return end
  if (tonumber(A.Safe(_G.GetNumGroupMembers)) or 0) > 1 then return end
  local guid; for i = 1, select("#", ...) do local v = select(i, ...); if type(v) == "string" and v:find("^Player%-") then guid = v end end
  local tag = bnetTagOf(name, guid)
  local fr = isFriend(name, guid)
  if fr or listed(name, tag) then
    acceptNow(); say("Accepted a party invite from " .. tostring(name) .. (fr and " (friend)." or " (your always-accept list)."))
  else
    lastInv = { name = name, tag = tag }; ns.Sched.After(.1, showBtns)
  end
end

local function onQuest(ev)
  if shift() or not get("quests") then return end
  if ev == "QUEST_DETAIL" then pcall(_G.AcceptQuest); say("Accepted a quest.")
  elseif ev == "QUEST_PROGRESS" then if A.Yes(_G.IsQuestCompletable) then pcall(_G.CompleteQuest) end
  elseif ev == "QUEST_COMPLETE" then
    local n = tonumber((A.Safe(_G.GetNumQuestChoices))) or 0
    if n <= 1 then pcall(_G.GetQuestReward, n == 1 and 1 or nil); say("Turned in a quest.")
    else say("A quest reward is waiting: you choose it. Mentor stopped here.") end
  end
end

-- ---- Train All (ported from the 4.6 QoL): a button on the trainer window that learns everything you can afford, bottom row first so the rows keep their numbers ----
local TU = _G.C_Trainer
local trainBtn
function Q.TrainList()
  local out, total = {}, 0
  local n = tonumber((A.Safe((TU and TU.GetNumTrainerServices) or _G.GetNumTrainerServices))) or 0
  for i = 1, math.min(n, 200) do
    local sv = ns.Trainer and ns.Trainer.Service and ns.Trainer.Service(i)
    if sv and sv.kind == "available" then out[#out + 1] = { i, sv.name, sv.cost or 0 }; total = total + (sv.cost or 0) end
  end
  return out, total
end
function Q.TrainAll()
  local list = Q.TrainList()
  local buy = (TU and TU.BuyTrainerService) or _G.BuyTrainerService
  local have, bought, spent = tonumber(A.Safe(_G.GetMoney)) or 0, 0, 0
  for k = #list, 1, -1 do
    local e = list[k]
    if e[3] <= have - spent then pcall(buy, e[1]); bought = bought + 1; spent = spent + e[3] end
  end
  say(bought > 0 and ("Learned %d from the trainer for %s."):format(bought, money(spent)) or "Nothing to learn that you can afford.")
end
-- 5.0.485: the Train button lights up: green when the selected skill can be learned and you have the money, red with a $ when you cannot pay, plain when nothing is selected
local tintTex, tintTxt
local function trainTint()
  local b = _G.ClassTrainerTrainButton or _G.ClassTrainerFrameTrainButton; if not b then return end
  if not tintTex then
    tintTex = b:CreateTexture(nil, "OVERLAY"); tintTex:SetPoint("TOPLEFT", 3, -3); tintTex:SetPoint("BOTTOMRIGHT", -3, 3)
    tintTxt = b:CreateFontString(nil, "OVERLAY", "GameFontNormal"); tintTxt:SetPoint("RIGHT", b, "RIGHT", -8, 0)
  end
  if not get("trainTint") then tintTex:Hide(); tintTxt:Hide(); return end
  local i = tonumber(A.Safe((TU and TU.GetSelectedIndex) or _G.GetTrainerSelectionIndex)) or 0
  local sv = i > 0 and ns.Trainer and ns.Trainer.Service and ns.Trainer.Service(i)
  if not sv or sv.kind ~= "available" then tintTex:Hide(); tintTxt:Hide(); return end
  local ok = (tonumber(A.Safe(_G.GetMoney)) or 0) >= (sv.cost or 0)
  if ok then tintTex:SetColorTexture(.1, .8, .2, .35); tintTxt:Hide() else tintTex:SetColorTexture(.9, .1, .1, .4); tintTxt:SetText("|cffff4040$|r"); tintTxt:Show() end
  tintTex:Show()
end
Q.TrainTint = trainTint
local tintHooked
local function onTrainer()
  ns.Sched.After(0.2, function()
    local tf = _G.ClassTrainerFrame or _G.TrainerFrame; if not tf then return end
    if not trainBtn and get("trainBtn") then
      trainBtn = CreateFrame("Button", "AM5TrainAll", tf, "UIPanelButtonTemplate"); trainBtn:SetSize(96, 22); trainBtn:SetText("Train All")
      local anchor = _G.ClassTrainerTrainButton or _G.ClassTrainerFrameTrainButton
      if anchor then trainBtn:SetPoint("RIGHT", anchor, "LEFT", -6, 0) else trainBtn:SetPoint("BOTTOMLEFT", tf, "BOTTOMLEFT", 80, 8) end
      trainBtn:SetScript("OnClick", function() Q.TrainAll() end)
      trainBtn:SetScript("OnEnter", function(b)
        if not _G.GameTooltip then return end
        local l, t = Q.TrainList()
        GameTooltip:SetOwner(b, "ANCHOR_RIGHT"); GameTooltip:AddLine("Train All", 1, 1, 1)
        GameTooltip:AddLine(#l > 0 and ("Learns " .. #l .. " available skill" .. (#l == 1 and "" or "s") .. " for " .. money(t) .. ", as far as your money goes.") or "Nothing available to learn right now.", .8, .8, .8, true)
        GameTooltip:Show()
      end)
      trainBtn:SetScript("OnLeave", function() if _G.GameTooltip then GameTooltip:Hide() end end)
    end
    if trainBtn then if get("trainBtn") then trainBtn:SetParent(tf); trainBtn:Show() else trainBtn:Hide() end end
    if not tintHooked then
      tintHooked = true
      ns.Ev.On("TRAINER_UPDATE", "qoltint", function() trainTint() end)
      ns.Ev.On("PLAYER_MONEY", "qoltint", function() if tf:IsShown() then trainTint() end end)
      if _G.hooksecurefunc then
        if _G.SelectTrainerService then pcall(_G.hooksecurefunc, "SelectTrainerService", function() ns.Sched.After(0, trainTint) end) end
        if TU and TU.SetSelection then pcall(_G.hooksecurefunc, TU, "SetSelection", function() ns.Sched.After(0, trainTint) end) end
      end
    end
    trainTint()
  end)
end
-- ---- bag counter (ported): a small card with the free slots, red at 3 or fewer, yellow at 8 or fewer ----
function Q.BagCount() local used, total, free = ns.State.Bags(); return free or (total - used), total end
local function paintBags()
  if not get("bagCounter") then ns.Dock.Hide("bagslots"); return end
  local free, total = Q.BagCount()
  local col = free <= 3 and "|cffff5555" or free <= 8 and "|cffffcc33" or "|cff66ff66"
  ns.Dock.Show("bagslots", { icon = "Interface\\Icons\\INV_Misc_Bag_08", title = "Bags", rows = { { type = "free", text = col .. free .. " free|r of " .. total } }, tip = "How many bag slots are free. Red at 3 or fewer, yellow at 8 or fewer.", lineTypes = { { key = "free", label = "Free slots" } } })
end
local function onBags() ns.Ev.Coalesce("qolbags", 0.5, paintBags) end

-- loot (ported from the 4.6 QoL): Default = the game decides; Faster = when the game's own auto loot opens a window, take everything in it at once; Always = take everything from every loot window.
-- Stands back when Shift is held, or when EllesmereUI's quick loot or Polestar's fast loot is on (they already do it).
local function otherLoot()
  local A2 = ns.Api
  if A2.AddonLoaded("EllesmereUIQoL") then local db = _G.EllesmereUIDB; if type(db) ~= "table" or db.quickLoot then return "EllesmereUIQoL" end end
  if A2.AddonLoaded("Polestar") then
    local db = _G.PolestarDB; local q = type(db) == "table" and type(db.settings) == "table" and db.settings.qol
    local v = type(q) == "table" and q.fastLoot or nil
    if v == nil then v = not A2.AddonLoaded("EllesmereUIQoL") end
    if v then return "Polestar" end
  end
end
Q.OtherLoot = otherLoot
local function onLoot(_, auto)
  local m = S.Get("qol", "loot"); if m ~= "faster" and m ~= "always" then return end
  if shift() or otherLoot() then return end
  if m == "faster" and not (auto == 1 or auto == true) then return end
  local n = tonumber(A.Safe(_G.GetNumLootItems)) or 0
  for i = math.min(n, 40), 1, -1 do pcall(_G.LootSlot, i) end   -- a slot another addon already took simply does nothing
end

-- 5.0.571 (from Leatrix Plus, the most used quality-of-life addon): turn down duel requests from people who are not friends or guild, and accept a resurrection by itself
local function inMyGuild(name)
  local g1 = _G.GetGuildInfo and A.Safe(_G.GetGuildInfo, "player")
  if type(g1) ~= "string" or A.IsSecret(g1) or g1 == "" then return false end
  for i = 1, (tonumber(A.Safe(_G.GetNumGuildMembers)) or 0) do
    local n = A.Safe(_G.GetGuildRosterInfo, i)
    if type(n) == "string" and not A.IsSecret(n) and lc(n:match("^([^%-]+)") or n) == lc(type(name) == "string" and (name:match("^([^%-]+)") or name) or "") then return true end
    if i >= 300 then break end
  end
  return false
end
local function onDuel(_, name)
  if shift() or not get("duels") then return end
  if isFriend(name) or inMyGuild(name) then return end
  pcall(_G.CancelDuel); if _G.StaticPopup_Hide then pcall(_G.StaticPopup_Hide, "DUEL_REQUESTED") end
  say("Turned down a duel request from " .. tostring(name) .. ".")
end
local function onRes(_, name)
  if shift() or not get("res") or A.InCombat() then return end
  if A.Yes(_G.UnitAffectingCombat, "player") then return end
  pcall(_G.AcceptResurrect); if _G.StaticPopup_Hide then pcall(_G.StaticPopup_Hide, "RESURRECT_NO_SICKNESS"); pcall(_G.StaticPopup_Hide, "RESURRECT") end
  say("Accepted the resurrection from " .. tostring(name) .. ".")
end
local function onSummon(_, name)
  if shift() or not get("summon") or A.InCombat() then return end
  if A.Yes(_G.UnitAffectingCombat, "player") then return end
  local C = _G.C_SummonInfo
  if C and C.ConfirmSummon then pcall(C.ConfirmSummon) elseif _G.ConfirmSummon then pcall(_G.ConfirmSummon) else return end
  if _G.StaticPopup_Hide then pcall(_G.StaticPopup_Hide, "CONFIRM_SUMMON") end
  say("Accepted the summon" .. (type(name) == "string" and not A.IsSecret(name) and (" from " .. name) or "") .. ".")
end
local function onGuildInv(_, name)
  if shift() or not get("guildInv") then return end
  if isFriend(name) then return end
  pcall(_G.DeclineGuild); if _G.StaticPopup_Hide then pcall(_G.StaticPopup_Hide, "GUILD_INVITE") end
  say("Turned down a guild invite from " .. tostring(name) .. ".")
end
local function onTrade(_, name)
  if shift() or not get("trades") then return end
  if isFriend(name) or inMyGuild(name) then return end
  pcall(_G.CancelTrade); if _G.StaticPopup_Hide then pcall(_G.StaticPopup_Hide, "TRADE") end
  say("Turned down a trade request from " .. tostring(name) .. ".")
end
local function onDismount(_, _, msg)   -- 5.0.581: a spell or action refused because you are mounted gets you off the mount (Leatrix-style)
  if shift() or not get("dismount") or type(msg) ~= "string" then return end
  local hit = (_G.ERR_NOT_WHILE_MOUNTED and msg == _G.ERR_NOT_WHILE_MOUNTED) or (_G.SPELL_FAILED_NOT_MOUNTED and msg == _G.SPELL_FAILED_NOT_MOUNTED) or (_G.SPELL_FAILED_NOT_SHAPESHIFT and false)
  if not hit or not (_G.IsMounted and _G.IsMounted()) then return end
  if _G.InCombatLockdown and _G.InCombatLockdown() then return end
  pcall(_G.Dismount)
end
local function onCinematic(ev)   -- 5.0.582: skip in-game cinematics and movies (hold Shift while one starts to watch it)
  if shift() or not get("cinematics") then return end
  if ev == "PLAY_MOVIE" then
    if _G.MovieFrame and _G.MovieFrame.Hide then pcall(_G.MovieFrame.Hide, _G.MovieFrame) end
    if _G.GameMovieFinished then pcall(_G.GameMovieFinished) end
  else
    if _G.CinematicFrame_CancelCinematic then pcall(_G.CinematicFrame_CancelCinematic)
    elseif _G.StopCinematic then pcall(_G.StopCinematic) end
  end
  say("Skipped a cinematic.")
end
local function onDeadPvp()   -- 5.0.585: release the spirit by itself in a battleground (Shift held at death skips it)
  if shift() or not get("pvpRelease") then return end
  local inst = _G.IsInInstance and select(2, A.Safe(_G.IsInInstance))
  if inst ~= "pvp" then return end
  if _G.HasSoulstone and A.Yes(_G.HasSoulstone) then return end   -- a soulstone or self-resurrection waiting: keep the choice
  if ns.Sched and ns.Sched.After then ns.Sched.After(0.5, function() if _G.UnitIsDeadOrGhost and A.Yes(_G.UnitIsDead, "player") then pcall(_G.RepopMe) end end) end
end
local bagsOpened
local function onBagsOpen()   -- 5.0.589: open all bags at a vendor and close them again after (bags you had open already stay as they were)
  if not get("openBags") then return end
  local open = false
  for i = 0, 4 do local f = _G["ContainerFrame" .. (i + 1)]; if f and A.Yes(f.IsShown, f) then open = true end end
  if not open and _G.OpenAllBags then pcall(_G.OpenAllBags); bagsOpened = true end
end
local function onBagsClose()
  if bagsOpened and _G.CloseAllBags then pcall(_G.CloseAllBags) end
  bagsOpened = nil
end
-- 5.0.637: a screenshot when you gain a level (a moment after, so the level-up text is on it)
local function onLevelShot()
  if not get("levelShot") or not _G.Screenshot then return end
  ns.Sched.After(1.2, function() pcall(_G.Screenshot); say("Level up: screenshot saved to the game's Screenshots folder.") end)
end
-- 5.0.637: destroying a good item makes you type DELETE. With this on Mentor types the word; the item is only destroyed when you press Yes yourself.
local delHooked
local function applyEasyDelete()
  if delHooked or not get("easyDelete") or not _G.hooksecurefunc or not _G.StaticPopup_Show then return end
  delHooked = true
  pcall(_G.hooksecurefunc, "StaticPopup_Show", function(which)
    if not (get("easyDelete") and ns.Modules.IsOn("qol")) or shift() then return end
    if which ~= "DELETE_GOOD_ITEM" and which ~= "DELETE_GOOD_QUEST_ITEM" then return end
    local word = _G.DELETE_ITEM_CONFIRM_STRING; if type(word) ~= "string" then return end
    for i = 1, 4 do
      local f = _G["StaticPopup" .. i]
      if f and f.which == which and A.Yes(f.IsShown, f) then
        local eb = f.editBox or _G["StaticPopup" .. i .. "EditBox"] or (f.GetEditBox and A.Safe(f.GetEditBox, f))
        if eb and eb.SetText then pcall(eb.SetText, eb, word); if eb.HighlightText then pcall(eb.HighlightText, eb) end end
        local b1 = f.button1 or _G["StaticPopup" .. i .. "Button1"]; if b1 and b1.Enable then pcall(b1.Enable, b1) end
      end
    end
  end)
end
-- ---------- Quest key (5.0.718): Space does the next step while a quest or talk window is open ----------
-- Accept, Continue and Complete, and in a talk window the finished quest first, then a new one, then the only thing there is to say. With a reward to choose, Space never chooses:
-- press its number (or click it), then Space. The key is borrowed only while there is a step to do and never in a fight, so Space jumps the rest of the time. Your saved keys are not touched.
local KQ = { stage = nil }
Q.Key = KQ
local kf, kNext, kNum, lastPress
local KBTN = { detail = { "QuestFrameAcceptButton" }, progress = { "QuestFrameCompleteButton" }, reward = { "QuestFrameCompleteQuestButton" } }
function KQ.Other()      -- an addon that does this already
  if get("questKeyDetect") == false then return nil end
  if KQ.other == nil then
    KQ.other = false; local C = _G.C_AddOns or {}; local num, info = C.GetNumAddOns or _G.GetNumAddOns, C.GetAddOnInfo or _G.GetAddOnInfo
    for i = 1, tonumber((A.Safe(num))) or 0 do
      local n = A.Safe(info, i); local l = type(n) == "string" and n:lower() or ""
      if (l:find("^dialogueui") or l:find("^dialogkey") or l:find("^spacetoaccept") or l == "immersion") and A.AddonLoaded(n) then KQ.other = n; break end
    end
  end
  return KQ.other or nil
end
local function choices() return tonumber((A.Safe(_G.GetNumQuestChoices))) or 0 end
local function chosen() local q = _G.QuestInfoFrame; local c = KQ.pick or (type(q) == "table" and tonumber(q.itemChoice)) or 0; return c >= 1 and c <= choices() and c or nil end
-- the step Space would do now: a function and its name, or nil when there is none (then Space stays Jump)
function KQ.Step()
  local st = KQ.stage
  if st == "detail" then
    if A.Yes(_G.QuestFlagsPVP) then return nil end      -- the game asks about PvP first: that one is yours to click
    if A.Yes(_G.QuestGetAutoAccept) then return function() if _G.AcknowledgeAutoAcceptQuest then _G.AcknowledgeAutoAcceptQuest() elseif _G.CloseQuest then _G.CloseQuest() end end, "Close" end
    return _G.AcceptQuest, "Accept"
  elseif st == "progress" then if A.Yes(_G.IsQuestCompletable) then return _G.CompleteQuest, "Continue" end
  elseif st == "reward" then
    if (tonumber((A.Safe(_G.GetQuestMoneyToGet))) or 0) > 0 then return nil end      -- costs money: click it yourself
    local n = choices(); if n <= 1 then return function() _G.GetQuestReward(n == 1 and 1 or nil) end, "Complete" end
    local c = chosen(); if c then return function() _G.GetQuestReward(c) end, "Complete" end
    return function() say(("Pick a reward first: press 1 to %d, then Space."):format(n)) end, "Pick"
  elseif st == "gossip" then
    local G = _G.C_GossipInfo; if type(G) ~= "table" then return nil end
    local act, av, op = A.Safe(G.GetActiveQuests) or {}, A.Safe(G.GetAvailableQuests) or {}, A.Safe(G.GetOptions) or {}
    if type(act) ~= "table" or type(av) ~= "table" or type(op) ~= "table" then return nil end
    for _, q in ipairs(act) do if q.isComplete == true and q.questID then return function() G.SelectActiveQuest(q.questID) end, "Turn in" end end
    if av[1] and av[1].questID then return function() G.SelectAvailableQuest(av[1].questID) end, "New quest" end
    if #act == 0 and #op == 1 and op[1].gossipOptionID then return function() G.SelectOption(op[1].gossipOptionID) end, "Talk" end
  elseif st == "greeting" then
    for i = 1, tonumber((A.Safe(_G.GetNumActiveQuests))) or 0 do local _, done = A.Safe(_G.GetActiveTitle, i); if done == true or done == 1 then return function() _G.SelectActiveQuest(i) end, "Turn in" end end
    if (tonumber((A.Safe(_G.GetNumAvailableQuests))) or 0) > 0 then return function() _G.SelectAvailableQuest(1) end, "New quest" end
  end
end
local function keyName() local k = get("questKeyBind"); k = type(k) == "string" and k:gsub("%s", ""):upper() or ""; return k ~= "" and k or "SPACE" end
local DOES = { detail = "to accept", progress = "to continue", reward = "to turn in" }
local function hintText()
  local k = keyName(); k = k == "SPACE" and "Space bar" or (k:sub(1, 1) .. k:sub(2):lower())
  local n = KQ.stage == "reward" and choices() or 0
  if n > 1 then return ("1-%d picks, %s %s"):format(math.min(9, n), k, DOES.reward) end
  return k .. " " .. (DOES[KQ.stage] or "")
end
local function hint(on)      -- the key's name, small, on the button it presses
  for st, l in pairs(KBTN) do for _, n in ipairs(l) do
    local b = _G[n]
    if type(b) == "table" and b.CreateFontString then
      if on and st == KQ.stage and get("questKeyHint") ~= false then
        if not b.am5key then b.am5key = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); b.am5key:SetPoint("BOTTOM", b, "TOP", 0, 1) end
        b.am5key:SetText(hintText()); b.am5key:Show()
      elseif b.am5key then b.am5key:Hide() end
    end
  end end
end
function KQ.Clear() if kf and KQ.held and not A.InCombat() then pcall(_G.ClearOverrideBindings, kf) end KQ.held = nil; hint(false) end
function KQ.Refresh()
  if A.InCombat() then return end
  KQ.Clear()
  if not KQ.stage or get("questKey") == false or not ns.Modules.IsOn("qol") or KQ.Other() then return end
  local fn = KQ.Step(); if not fn then return end
  if not kf then
    kf = CreateFrame("Frame", "AM5QuestKeyFrame", _G.UIParent)
    kNext = CreateFrame("Button", "AM5QuestKeyNext", kf); kNext:RegisterForClicks("AnyDown")
    kNext:SetScript("OnClick", function()
      local t = A.Now(); if lastPress and t - lastPress < .25 then return end lastPress = t      -- one press, one step
      local f, name = KQ.Step(); KQ.did = name; if f then local ok, e = pcall(f); if not ok then ns.Err("quest key", e) end end
    end)
    kNum = {}
    for i = 1, 9 do local b = CreateFrame("Button", "AM5QuestKeyPick" .. i, kf); b:RegisterForClicks("AnyDown"); kNum[i] = b
      b:SetScript("OnClick", function()
        if KQ.stage ~= "reward" or i > choices() then return end
        KQ.pick = i; local r = _G["QuestInfoRewardsFrameQuestInfoItem" .. i] or _G["QuestInfoItem" .. i]; if type(r) == "table" and r.Click and A.Yes(r.IsVisible, r) then pcall(r.Click, r) end
        say(("Reward %d picked. Space hands the quest in."):format(i))
      end) end
  end
  if not _G.SetOverrideBindingClick then return end
  KQ.held = pcall(_G.SetOverrideBindingClick, kf, true, keyName(), "AM5QuestKeyNext")
  if KQ.stage == "reward" and choices() > 1 then for i = 1, math.min(9, choices()) do pcall(_G.SetOverrideBindingClick, kf, true, tostring(i), "AM5QuestKeyPick" .. i) end end
  hint(true)
end
local KEV = { GOSSIP_SHOW = "gossip", QUEST_GREETING = "greeting", QUEST_DETAIL = "detail", QUEST_PROGRESS = "progress", QUEST_COMPLETE = "reward" }
local function onKey(ev)
  if KEV[ev] then KQ.stage = KEV[ev]; KQ.pick = nil; KQ.Refresh()
  elseif ev == "GOSSIP_CLOSED" then if KQ.stage == "gossip" then KQ.stage = nil; KQ.Clear() end      -- a quest page may already be open
  elseif ev == "QUEST_FINISHED" then if KQ.stage ~= "gossip" then KQ.stage = nil; KQ.Clear() end
  elseif ev == "PLAYER_REGEN_DISABLED" then KQ.Clear()      -- just before the game locks its keys: Space jumps again
  else KQ.Refresh() end      -- the fight is over, or the item data arrived
end
local KALL = { "GOSSIP_SHOW", "QUEST_GREETING", "QUEST_DETAIL", "QUEST_PROGRESS", "QUEST_COMPLETE", "GOSSIP_CLOSED", "QUEST_FINISHED", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED" }
function KQ.Apply()
  local want = get("questKey") ~= false and ns.Modules.IsOn("qol")
  if want and not KQ.on then KQ.on = true; for _, e in ipairs(KALL) do ns.Ev.On(e, "questkey", onKey) end
  elseif not want and KQ.on then KQ.on = nil; for _, e in ipairs(KALL) do ns.Ev.Off(e, "questkey") end KQ.Clear() end
end
function KQ.Report()
  local _, nm = KQ.Step()
  return ("Quest key: %s, key %s, other addon %s, window %s, next step %s, key borrowed %s, last step %s"):format(get("questKey") ~= false and "on" or "off", keyName(), tostring(KQ.Other()), tostring(KQ.stage), tostring(nm), tostring(KQ.held == true), tostring(KQ.did))
end

local WANT = { { "PLAYER_LEVEL_UP", onLevelShot, { "levelShot" } }, { "MERCHANT_SHOW", onBagsOpen, { "openBags" } }, { "MERCHANT_CLOSED", onBagsClose, { "openBags" } }, { "PLAYER_DEAD", onDeadPvp, { "pvpRelease" } }, { "CINEMATIC_START", onCinematic, { "cinematics" } }, { "PLAY_MOVIE", onCinematic, { "cinematics" } }, { "UI_ERROR_MESSAGE", onDismount, { "dismount" } }, { "TRADE_REQUEST", onTrade, { "trades" } }, { "CONFIRM_SUMMON", onSummon, { "summon" } }, { "GUILD_INVITE_REQUEST", onGuildInv, { "guildInv" } }, { "DUEL_REQUESTED", onDuel, { "duels" } }, { "RESURRECT_REQUEST", onRes, { "res" } }, { "MERCHANT_SHOW", onMerchant, { "button", "repair", "sell" } }, { "PARTY_INVITE_REQUEST", onInvite, { "invite" } }, { "PARTY_INVITE_CANCEL", function() hideBtns() end, { "invite" } },
  { "TRAINER_SHOW", onTrainer, { "trainBtn", "trainTint" } }, { "LOOT_READY", onLoot, { "loot" } }, { "BAG_UPDATE_DELAYED", onBags, { "bagCounter" } },
  { "QUEST_DETAIL", onQuest, { "quests" } }, { "QUEST_PROGRESS", onQuest, { "quests" } }, { "QUEST_COMPLETE", onQuest, { "quests" } } }
local active = {}
local function applyErrors()   -- 5.0.584: hide the red error text in the middle of the screen (Mentor itself still hears the errors)
  local f = _G.UIErrorsFrame; if not (f and f.RegisterEvent) then return end
  if get("hideErrors") and ns.Modules.IsOn("qol") then pcall(f.UnregisterEvent, f, "UI_ERROR_MESSAGE") else pcall(f.RegisterEvent, f, "UI_ERROR_MESSAGE") end
end
local zoneEv = { "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "ZONE_CHANGED_NEW_AREA" }
local function applyZoneText()   -- 5.0.588: hide the big zone name that appears when you enter a new area
  local fr = { _G.ZoneTextFrame, _G.SubZoneTextFrame }
  local hide = get("hideZone") and ns.Modules.IsOn("qol")
  for _, f in ipairs(fr) do
    if f and f.UnregisterEvent then
      for _, e in ipairs(zoneEv) do pcall(hide and f.UnregisterEvent or f.RegisterEvent, f, e) end
      if hide and f.Hide then pcall(f.Hide, f) end
    end
  end
end
local bgWas
local function applyBgSound()   -- 5.0.586: keep game sound playing while the window is in the background (the game's own sound setting, put back when the switch goes off)
  if not (_G.SetCVar and _G.GetCVar) then return end
  if get("bgSound") and ns.Modules.IsOn("qol") then
    if bgWas == nil then bgWas = _G.GetCVar("Sound_EnableSoundWhenGameIsInBG") or "0" end
    pcall(_G.SetCVar, "Sound_EnableSoundWhenGameIsInBG", "1")
  elseif bgWas ~= nil then pcall(_G.SetCVar, "Sound_EnableSoundWhenGameIsInBG", bgWas); bgWas = nil end
end
-- 5.0.645: cooldown numbers on buttons, using the game's own setting (no frames of Mentor's, nothing running). Left alone when an add-on that
-- draws cooldown numbers itself is loaded, so the numbers never show twice. The game's setting is put back when the switch goes off.
local CD_ADDONS = { "OmniCC", "tullaCC", "ElvUI", "EllesmereUI", "CooldownCount", "ncCooldown" }
local cdWas
function Q.CooldownOwner()
  for _, a in ipairs(CD_ADDONS) do if A.AddonLoaded(a) then return a end end
end
local function applyCooldowns()
  if not (_G.SetCVar and _G.GetCVar) then return end
  local cur = A.Safe(_G.GetCVar, "countdownForCooldowns"); if cur == nil then Q.cdState = "this game has no such setting"; return end
  local want = get("cdNumbers") and ns.Modules.IsOn("qol")
  local owner = want and get("cdDetect") ~= false and Q.CooldownOwner() or nil
  if want and not owner then
    if cdWas == nil then cdWas = tostring(cur) end
    pcall(_G.SetCVar, "countdownForCooldowns", "1"); Q.cdState = "on (the game draws them)"
  else
    if cdWas ~= nil then pcall(_G.SetCVar, "countdownForCooldowns", cdWas); cdWas = nil end
    Q.cdState = owner and ("left to " .. owner) or "off"
  end
end
-- 5.0.648: three more of the game's own settings as plain switches. Each is set while its switch is on and put back when it goes off;
-- a setting this game does not have is left alone and named in the check report.
local GAME_SET = { { "lootMouse", "lootUnderMouse", "Loot window at the mouse" }, { "questFast", "instantQuestText", "Quest text at once" }, { "selfCast", "autoSelfCast", "Self cast" } }
local setWas = {}
local function applyGameSets()
  if not (_G.SetCVar and _G.GetCVar) then return end
  Q.setState = Q.setState or {}
  for _, g in ipairs(GAME_SET) do
    local key, cv = g[1], g[2]
    local cur = A.Safe(_G.GetCVar, cv)
    if cur == nil then Q.setState[key] = "not in this game"
    elseif get(key) and ns.Modules.IsOn("qol") then
      if setWas[key] == nil then setWas[key] = tostring(cur) end
      pcall(_G.SetCVar, cv, "1"); Q.setState[key] = "on"
    else
      if setWas[key] ~= nil then pcall(_G.SetCVar, cv, setWas[key]); setWas[key] = nil end
      Q.setState[key] = "off"
    end
  end
end
local zoomWas
local function applyZoom()   -- 5.0.583: farther camera zoom (the game's own setting, put back when the switch goes off)
  if not (_G.SetCVar and _G.GetCVar) then return end
  if get("zoom") and ns.Modules.IsOn("qol") then
    if not zoomWas then zoomWas = _G.GetCVar("cameraDistanceMaxZoomFactor") end
    pcall(_G.SetCVar, "cameraDistanceMaxZoomFactor", tonumber(S.Get("qol", "zoomFar")) or 2.6)
  elseif zoomWas then pcall(_G.SetCVar, "cameraDistanceMaxZoomFactor", zoomWas); zoomWas = nil end
end
-- ---------- 5.0.804: open the things you carry (clams, crates, bags of loot) all at once ----------
-- A dock card lists what in your bags says "<Right Click to Open>" (never a locked box). Click a line to open all of that item, or Open all for everything. With Auto on they are opened
-- by themselves a moment after they land in your bags. One item at a time, each after the one before is looted; never in a fight, at a vendor, the bank, the mailbox, the Auction House
-- or in a trade, and it stops when your bags are full.
local OP = {}; Q.Open = OP
local opKnown, opRun, opBlocked = {}, nil, false
local OPEN_OTHER = { "OpenSesame", "Open-Sesame", "OpenAll", "AutoOpen", "AutoOpenItems" }
function OP.Other() if S.Get("qol", "openDetect") == false then return nil end for _, n in ipairs(OPEN_OTHER) do if A.AddonLoaded(n) then return n end end end
local function opLines(b, s)
  local TI = _G.C_TooltipInfo
  if TI and TI.GetBagItem then
    local d = A.Safe(TI.GetBagItem, b, s)
    if type(d) == "table" and type(d.lines) == "table" then local o = {}; for _, l in ipairs(d.lines) do if type(l) == "table" then o[#o + 1] = l.leftText end end return o end
  end
  if not OP.tt then local ok, t = pcall(CreateFrame, "GameTooltip", "AM5OpenScan", nil, "GameTooltipTemplate"); if not ok or not t then return {} end OP.tt = t end
  local tt = OP.tt; pcall(tt.SetOwner, tt, _G.WorldFrame or _G.UIParent, "ANCHOR_NONE"); pcall(tt.ClearLines, tt); pcall(tt.SetBagItem, tt, b, s)
  local o = {}; for i = 1, tonumber(A.Safe(tt.NumLines, tt)) or 0 do local fs = _G["AM5OpenScanTextLeft" .. i]; o[#o + 1] = fs and fs.GetText and fs:GetText() or nil end
  return o
end
local function opCan(b, s, id)
  if opKnown[id] ~= nil then return opKnown[id] end
  local word, lock = _G.ITEM_OPENABLE or "<Right Click to Open>", _G.LOCKED or "Locked"
  local L = opLines(b, s); if #L == 0 then return false end      -- the tooltip is not there yet: asked again next time
  local can, locked = false, false
  for _, t in ipairs(L) do if type(t) == "string" and not A.IsSecret(t) then if t:find(word, 1, true) then can = true elseif t == lock then locked = true end end end
  opKnown[id] = can and not locked
  return opKnown[id]
end
-- { { id, name, icon, n, slots = { { bag, slot } } } }, most first
function OP.List()
  local by, out = {}, {}
  for b = 0, (tonumber(_G.NUM_TOTAL_EQUIPPED_BAG_SLOTS) or 4) do
    for s = 1, nSlots(b) do
      local _, link, count = slotInfo(b, s)
      local id = type(link) == "string" and tonumber(link:match("item:(%d+)"))
      if id and opCan(b, s, id) then
        local e = by[id]
        if not e then local i = A.ItemInfo(link); e = { id = id, name = link:match("%[(.-)%]") or ("item " .. id), icon = (i and i.icon) or (ns.Api.Old.GetItemIcon and A.Safe(ns.Api.Old.GetItemIcon, id)) or "Interface\\Icons\\INV_Misc_Bag_08", n = 0, slots = {} }; by[id] = e; out[#out + 1] = e end
        e.n = e.n + (tonumber(count) or 1); e.slots[#e.slots + 1] = { b, s }
      end
    end
  end
  table.sort(out, function(a, c) if a.n ~= c.n then return a.n > c.n end return a.name < c.name end)
  return out
end
local function shown(n) local f = _G[n]; return f and f.IsShown and f:IsShown() end
-- why nothing may be opened right now, or nil
function OP.Busy()
  if A.InCombat() then return "you are in a fight" end
  if A.Yes(_G.UnitIsDeadOrGhost, "player") then return "you are dead" end
  if merchantOpen() then return "a vendor is open" end
  if shown("MailFrame") then return "the mailbox is open" end
  if shown("BankFrame") then return "the bank is open" end
  if shown("TradeFrame") then return "a trade is open" end
  if shown("AuctionFrame") or shown("AuctionHouseFrame") then return "the Auction House is open" end
  if _G.UnitCastingInfo and A.Safe(_G.UnitCastingInfo, "player") then return "you are casting" end
  local free = Q.BagCount(); if (tonumber(free) or 0) < 1 then return "your bags are full" end
end
local function lootLeft() return tonumber(A.Safe(_G.GetNumLootItems)) or 0 end
function OP.Run(only, quiet)
  if opRun then return end
  local why = OP.Busy(); if why then if not quiet then say("Not opened: " .. why .. ".") end return end
  if opBlocked then if not quiet then say("The game does not let an addon open items here. Open them by hand.") end return end
  opRun = { n = 0, wait = 0, quiet = quiet }
  local function done(msg)
    local r = opRun; opRun = nil; ns.Ev.Off("ADDON_ACTION_BLOCKED", "qolopen"); ns.Ev.Off("ADDON_ACTION_FORBIDDEN", "qolopen")
    if r and (r.n > 0 or msg) and not (r.quiet and r.n == 0) then say(("Opened %d%s"):format(r.n, msg and (". Stopped: " .. msg .. ".") or ".")) end
    ns.Ev.Coalesce("qolopen", 1, OP.Check)
  end
  local function blocked(_, addon) if type(addon) == "string" and addon:find("^AzerothMentor5") and opRun then opBlocked = true; done("the game does not let an addon open items here, open them by hand") end end
  ns.Ev.On("ADDON_ACTION_BLOCKED", "qolopen", blocked); ns.Ev.On("ADDON_ACTION_FORBIDDEN", "qolopen", blocked)
  local function step()
    if not opRun then return end
    if lootLeft() > 0 then      -- what the last one held is still on the loot window: take it (the game's auto loot is off), then go on
      opRun.wait = opRun.wait + 1
      if opRun.wait > 6 then return done("something stayed on the loot window (bags full?)") end
      for i = math.min(lootLeft(), 40), 1, -1 do pcall(_G.LootSlot, i) end
      ns.Sched.After(.35, step); return
    end
    opRun.wait = 0
    local busy = OP.Busy(); if busy then return done(busy) end
    if opRun.n >= 80 then return done("80 at a time") end
    for _, e in ipairs(OP.List()) do
      if not only or e.id == only then
        local sl = e.slots[1]
        if sl then opRun.n = opRun.n + 1; pcall(useItem, sl[1], sl[2]); ns.Sched.After(.55, step); return end
      end
    end
    done()
  end
  step()
end
function OP.Check()
  if opRun then return end
  if not ns.Modules.IsOn("qol") or OP.Other() then pcall(ns.Dock.Hide, "openall"); return end
  if A.InCombat() then return end
  local list = OP.List()
  if #list > 0 and get("openAuto") and not opBlocked and not OP.Busy() and (tonumber((Q.BagCount())) or 0) >= 2 then OP.Run(nil, true); return end
  if #list == 0 or S.Get("qol", "openCard") == false then pcall(ns.Dock.Hide, "openall"); return end
  local rows, total = {}, 0
  for i, e in ipairs(list) do
    total = total + e.n
    if i <= 8 then local id = e.id; rows[#rows + 1] = { type = "item", icon = e.icon, text = e.name .. "  |cffffffffx" .. e.n .. "|r", click = function() OP.Run(id) end, clickTip = "Click: open all of these, one after the other." } end
  end
  if opBlocked then rows[#rows + 1] = { type = "note", text = "|cffff8a5fThe game does not let an addon open items here.|r" } end
  ns.Dock.Show("openall", { icon = list[1].icon, title = "Open", w = 260, rows = rows, badge = total, buttons = { { "Open all", function() OP.Run() end } },
    tip = "Things in your bags that open (clams, crates, bags of loot). Click a line to open all of that item, or Open all. Right-click to snooze.", lineTypes = { { key = "item", label = "Items" }, { key = "note", label = "Notes" } } })
end
function OP.Status()
  local t = {}; for _, e in ipairs(OP.List()) do t[#t + 1] = e.name .. " x" .. e.n end
  return ("Open: card %s, auto %s, another addon does it: %s, blocked by the game: %s, busy: %s, running: %s | openable now: %s"):format(tostring(S.Get("qol", "openCard") ~= false), tostring(get("openAuto")), tostring(OP.Other() or "no"), tostring(opBlocked), tostring(OP.Busy() or "no"), tostring(opRun ~= nil), #t > 0 and table.concat(t, ", ") or "nothing")
end
function Q.Apply()
  KQ.Apply()
  do      -- the opener listens on its own name, so it never takes the bag counter's place
    local want = ns.Modules.IsOn("qol") and (S.Get("qol", "openCard") ~= false or get("openAuto"))
    if want and not Q.openOn then Q.openOn = true; local go = function() ns.Ev.Coalesce("qolopen", 1.2, OP.Check) end; ns.Ev.On("BAG_UPDATE_DELAYED", "qolopen", go); ns.Ev.On("PLAYER_REGEN_ENABLED", "qolopen", go); go()
    elseif not want and Q.openOn then Q.openOn = nil; ns.Ev.Off("BAG_UPDATE_DELAYED", "qolopen"); ns.Ev.Off("PLAYER_REGEN_ENABLED", "qolopen"); pcall(ns.Dock.Hide, "openall")
    elseif want then ns.Ev.Coalesce("qolopen", 1.2, OP.Check) end
  end
  applyZoom(); applyErrors(); applyBgSound(); applyZoneText(); applyEasyDelete(); applyCooldowns(); applyGameSets()
  for _, w in ipairs(WANT) do
    local want = false
    if ns.Modules.IsOn("qol") then for _, k in ipairs(w[3]) do if get(k) or (k == "loot" and (S.Get("qol", "loot") == "faster" or S.Get("qol", "loot") == "always")) then want = true end end end
    if want and not active[w[1]] then ns.Ev.On(w[1], "qol", w[2]); active[w[1]] = true
    elseif not want and active[w[1]] then ns.Ev.Off(w[1], "qol"); active[w[1]] = nil end
  end
  if get("bagCounter") and ns.Modules.IsOn("qol") then onBags() else pcall(ns.Dock.Hide, "bagslots") end
end
function Q.OnLogin() S.OnChange("qol", "qol", Q.Apply); Q.Apply() end
function Q.Count() local n = 0 for _ in pairs(active) do n = n + 1 end return n end
function Q.Status()
  local on = {}
  for _, k in ipairs({ "button", "sell", "repair", "invite", "quests", "trainBtn", "bagCounter", "duels", "res", "summon", "guildInv", "trades", "dismount", "cinematics", "zoom", "hideErrors", "pvpRelease", "bgSound", "hideZone", "openBags", "cdNumbers", "lootMouse", "questFast", "selfCast", "easyDelete", "levelShot" }) do if get(k) then on[#on + 1] = k end end
  local l, t = Q.Junk()
  return KQ.Report() .. "\n" .. OP.Status() .. "\n" .. ("qol switches on: %s; listening to %d events; junk now %d (%s)\nCooldown numbers: %s\nGame settings: %s"):format(#on > 0 and table.concat(on, ", ") or "none", Q.Count(), #l, money(t), tostring(Q.cdState or "not checked"),
    (function() local o = {}; for _, g in ipairs(GAME_SET) do o[#o + 1] = g[3] .. " " .. tostring(Q.setState and Q.setState[g[1]] or "not checked") end return table.concat(o, "; ") end)())
end
function Q.Preview()   -- live: what each switch does for you right now (the junk count and value come from your bags)
  ns.Preview.Show("qol", "Quality of life preview", function(p)
    local function on(k) return S.Get("qol", k) == true end
    local lines = {}
    local function add(isOn, text) lines[#lines + 1] = { isOn, text } end
    local junk, val = 0, 0
    if ns.Load("items") and ns.Items and ns.Items.Entries then for _, e in ipairs(ns.Items.Entries()) do if e.group == "junk" then junk = junk + 1; val = val + (e.value or 0) end end end
    add(on("sell"), on("sell") and ("Sells junk at a vendor: %d item%s in your bags now, %s"):format(junk, junk == 1 and "" or "s", ns.Api.Money(val)) or "Sell grey junk by itself: off")
    add(on("button"), on("button") and "Sell-junk button under the vendor window" or "Sell-junk button: off")
    add(on("repair"), on("repair") and "Repairs your gear at a vendor that repairs" or "Repair by itself: off")
    local names = tostring(S.Get("qol", "inviteNames") or ""); local nn = 0; for _ in names:gmatch("[^,%s]+") do nn = nn + 1 end
    add(on("invite"), on("invite") and ("Accepts party invites from friends%s"):format(nn > 0 and (" and " .. nn .. " listed name" .. (nn == 1 and "" or "s")) or "") or "Accept party invites: off")
    add(on("trades"), on("trades") and "Turns down trade requests from people who are not friends or in your guild" or "Turn down trades: off")
    add(on("dismount"), on("dismount") and "Gets you off your mount when an action says you are mounted" or "Dismount for actions: off")
    add(on("cinematics"), on("cinematics") and "Skips cinematics and movies as they start" or "Skip cinematics: off")
    add(on("zoom"), on("zoom") and "Camera zooms out farther than the game's normal limit" or "Farther camera zoom: off")
    add(on("hideErrors"), on("hideErrors") and "Hides the red error text in the middle of the screen" or "Hide error text: off")
    add(on("pvpRelease"), on("pvpRelease") and "Releases your spirit by itself when you die in a battleground" or "Release in battlegrounds: off")
    do local own = Q.CooldownOwner()
      add(on("cdNumbers"), on("cdNumbers") and ((own and S.Get("qol", "cdDetect") ~= false) and ("Cooldown numbers: left to " .. own .. " (it draws them)") or "Cooldown numbers on your buttons (the game draws them)") or "Cooldown numbers: off") end
    add(on("lootMouse"), on("lootMouse") and "The loot window opens at your mouse" or "Loot at mouse: off")
    add(on("questFast"), on("questFast") and "Quest text appears at once instead of scrolling in" or "Quest text at once: off")
    add(on("selfCast"), on("selfCast") and "A helpful spell lands on you when you have no friendly target" or "Self cast: off")
    add(on("easyDelete"), on("easyDelete") and "Types DELETE for you when you destroy a good item (you still press Yes)" or "Easy delete: off")
    add(on("levelShot"), on("levelShot") and "Takes a screenshot when you gain a level" or "Level screenshot: off")
    add(on("bgSound"), on("bgSound") and "Game sound keeps playing when the window is in the background" or "Sound in background: off")
    add(on("hideZone"), on("hideZone") and "Hides the big zone name when you enter a new area" or "Hide zone name: off")
    add(on("openBags"), on("openBags") and "Opens your bags when you open a vendor and closes them after" or "Open bags at vendors: off")
    add(on("summon"), on("summon") and "Accepts a summon by itself when you are not in a fight" or "Accept summons: off")
    add(on("guildInv"), on("guildInv") and "Turns down guild invites from people who are not friends" or "Turn down guild invites: off")
    add(on("duels"), on("duels") and "Turns down duels from people who are not friends or in your guild" or "Turn down duels: off")
    add(on("res"), on("res") and "Accepts a resurrection by itself when you are not in a fight" or "Accept resurrections: off")
    add(on("quests"), on("quests") and "Accepts and turns in quests (stops at reward choices)" or "Accept and turn in quests: off")
    add(on("trainBtn"), on("trainBtn") and "Train All button on the trainer window" or "Train All button: off")
    add(on("bagCounter"), on("bagCounter") and "Free bag slots card" or "Free bag slots card: off")
    local lm = tostring(S.Get("qol", "loot") or "off"); add(lm ~= "off", "Looting: " .. (lm == "off" and "the game decides" or lm))
    p:Box(0, 0, 360, 12 + #lines * 18 + 16, .09, .09, .12, .96)
    for i, l in ipairs(lines) do p:Text(8, 6 + (i - 1) * 18, l[2], l[1] and .5 or .6, l[1] and .95 or .6, l[1] and .6 or .65, 344) end
    p:Text(8, 8 + #lines * 18, "Hold Shift at a vendor to skip.", .6, .6, .7, 344)
  end)
end
S.Define("qol", {
  { key = "loot", default = "off", kind = "choice", label = "Looting", tip = "Default: the game decides. Faster: when the game's own auto loot opens a window, Mentor takes everything in it at once. Always: Mentor takes everything from every loot window you open. Shift skips it, and it stands back when another addon (EllesmereUI quick loot, Polestar fast loot) already does it.", choices = { { "off", "Default" }, { "faster", "Faster" }, { "always", "Always" } }, tab = "Shops" },
  { key = "trainBtn", default = true, kind = "check", label = "Train All", tip = "Train All button on the trainer window. A button next to Train on the trainer window that learns everything you can afford, bottom row first. Nothing is learned until you press it.", tab = "Shops" },
  { key = "trainTint", default = true, kind = "check", label = "Train button colour", tip = "The Train button lights up green when the skill you picked can be learned and you have the money, red with a $ when you cannot pay, and stays plain when nothing is picked.", tab = "Shops" },
  { key = "bagCounter", default = false, kind = "check", label = "Free bag slots card", tip = "A small card with how many bag slots are free: red at 3 or fewer, yellow at 8 or fewer. Off by default.", tab = "Shops" },
  { key = "openCard", default = true, kind = "check", label = "Open card", tip = "A dock card for the things in your bags that open (clams, crates, bags of loot; never a locked box). Click a line to open all of that item, or Open all for everything.", tab = "Open" },
  { key = "openAuto", default = false, kind = "check", label = "Auto open", tip = "Open them by themselves a moment after they land in your bags, and say how many were opened. Never in a fight, at a vendor, the bank, the mailbox, the Auction House or in a trade, and only with two bag slots free.", tab = "Open" },
  { key = "openDetect", default = true, kind = "check", label = "Detect", tip = "Let another addon win. On: when an addon that already opens items for you is loaded, Mentor's card and Auto open stay off.", tab = "Open" },
  { key = "button", default = false, kind = "check", label = "Sell junk", tip = "Sell-junk button on the vendor window. Adds a button under the vendor window. Press it to sell your grey items. Nothing sells until you press it.", tab = "Shops" },
  { key = "sell", default = false, kind = "check", label = "Auto-sell junk", tip = "Sell grey junk by itself. When you open a vendor, Mentor sells your grey (junk) items and says what it sold. Only grey items. Hold Shift to skip.", tab = "Shops" },
  { key = "repair", default = false, kind = "check", label = "Auto-repair", tip = "Repair my gear by itself. When you open a vendor that repairs, Mentor repairs everything with your own gold and says the cost. Hold Shift to skip.", tab = "Shops" },
  { key = "trades", default = false, kind = "check", label = "Turn down trades", tip = "A trade request from someone who is not a friend or in your guild is turned down at once, and Mentor says who asked. Hold Shift when it arrives to see it. Off by default.", tab = "Requests" },
  { key = "dismount", default = false, kind = "check", label = "Dismount", tip = "Dismount for actions. When a spell or action is refused because you are mounted, Mentor gets you off the mount so the next press works. Not in a fight. Hold Shift to skip it. Off by default.", tab = "Play" },
  { key = "cinematics", default = false, kind = "check", label = "Skip cinematics", tip = "In-game cinematics and movies are skipped as they start, and Mentor says so. Hold Shift when one starts to watch it. Off by default.", tab = "Game" },
  { key = "zoom", default = false, kind = "check", label = "Farther zoom", tip = "The camera can zoom out farther than the game's normal limit (the game's own camera setting, changed while this is on and put back when you turn it off). Off by default.", tab = "Game" },
  { key = "zoomFar", default = 2.6, kind = "slider", min = 1.5, max = 3.4, step = 0.1, label = "Zoom distance", tip = "How far the camera may zoom out when Farther zoom is on. The game's normal limit is about 1.9.", tab = "Game" },
  { key = "hideErrors", default = false, kind = "check", label = "Hide errors", tip = "Hides the red error text in the middle of the screen (Out of range, Not enough mana, and so on). Off by default.", tab = "Game" },
  { key = "pvpRelease", default = false, kind = "check", label = "PvP release", tip = "Release in battlegrounds. When you die in a battleground, your spirit is released by itself. Not when a soulstone is waiting. Hold Shift as you die to skip it. Off by default.", tab = "Play" },
  { key = "bgSound", default = false, kind = "check", label = "Sound in background", tip = "Game sound keeps playing while the game window is behind another window (the game's own sound setting, put back when you turn this off). Off by default.", tab = "Game" },
  { key = "hideZone", default = false, kind = "check", label = "Hide zone name", tip = "Hides the big zone and area name that fades in when you enter somewhere new. Off by default.", tab = "Game" },
  { key = "cdNumbers", default = false, kind = "check", label = "Cooldowns", tip = "Shows the seconds left on your action buttons while an ability is on cooldown, using the game's own setting (put back when you turn this off). Off by default.", tab = "Game" },
  { key = "cdDetect", default = true, kind = "check", label = "Detect", tip = "When an add-on that draws cooldown numbers itself is loaded (OmniCC, tullaCC, ElvUI, EllesmereUI), Mentor leaves the numbers to it so they never show twice.", tab = "Game" },
  { key = "lootMouse", default = false, kind = "check", label = "Loot at mouse", tip = "The loot window opens where your mouse is instead of at its fixed spot (the game's own setting, put back when you turn this off). Off by default.", tab = "Play" },
  { key = "questFast", default = false, kind = "check", label = "Fast quest text", tip = "Quest text appears all at once instead of scrolling in (the game's own setting, put back when you turn this off). Off by default.", tab = "Play" },
  { key = "selfCast", default = false, kind = "check", label = "Self cast", tip = "A helpful spell is cast on you when you have no friendly target (the game's own setting, put back when you turn this off). Off by default.", tab = "Play" },
  { key = "easyDelete", default = false, kind = "check", label = "Easy delete", tip = "Destroying a good item makes you type DELETE. With this on Mentor types the word for you; nothing is destroyed until you press Yes yourself. Hold Shift to type it yourself. Off by default.", tab = "Play" },
  { key = "levelShot", default = false, kind = "check", label = "Level screenshot", tip = "Takes a screenshot a moment after you gain a level and says so. It is saved in the game's Screenshots folder. Off by default.", tab = "Play" },
  { key = "openBags", default = false, kind = "check", label = "Open bags", tip = "Open bags at vendors. Your bags open when you talk to a vendor and close again when you walk away. Bags that were already open stay open. Off by default.", tab = "Shops" },
  { key = "summon", default = false, kind = "check", label = "Accept summons", tip = "A summon from a warlock or a meeting stone is accepted by itself when you are not in a fight, and Mentor says who summoned you. Hold Shift to see the normal window. Off by default.", tab = "Requests" },
  { key = "guildInv", default = false, kind = "check", label = "Block guilds", tip = "Turn down guild invites. A guild invite from someone who is not a friend is turned down at once, and Mentor says who asked. Hold Shift when it arrives to see it. Off by default.", tab = "Requests" },
  { key = "duels", default = false, kind = "check", label = "Turn down duels", tip = "A duel request from someone who is not a friend or in your guild is turned down at once, and Mentor says who asked. Hold Shift when the request comes to see it. Off by default.", tab = "Requests" },
  { key = "res", default = false, kind = "check", label = "Accept res", tip = "Accept resurrections. A resurrection offered by another player is accepted by itself when you are not in a fight, and Mentor says who raised you. Hold Shift to see the normal window. Off by default.", tab = "Requests" },
  { key = "invite", default = false, kind = "check", label = "Party invites", tip = "Accept party invites from friends. If a friend (character or Battle.net) or someone on your list below invites you and you are not in a group, Mentor accepts. Everyone else gets the normal invite window with an Always accept button. Hold Shift to skip.", tab = "Requests" },
  { key = "inviteNames", default = "", kind = "input", label = "Always accept", tip = "Always accept invites from. Character names (Tam or Tam-Realm) or BattleTags (name#1234), separated by commas. The Always accept button on an invite window adds to this. Needs Accept party invites from friends on.", tab = "Requests" },
  { key = "questKey", default = true, kind = "check", label = "Quest key", tip = "Space does the next step while a quest or talk window is open: accept, continue, complete, or open the finished quest. With a reward to choose, press its number first, then Space. It never picks a reward for you, and in a fight Space jumps as always.", tab = "Requests" },
  { key = "questKeyBind", default = "SPACE", kind = "input", label = "Key", tip = "The key for the next quest step, for example SPACE, F or SHIFT-SPACE. It is only borrowed while the window is open; your saved keys are not changed.", tab = "Requests" },
  { key = "questKeyHint", default = true, kind = "check", label = "Hint", tip = "The key's name, small, above the quest button it presses.", tab = "Requests" },
  { key = "questKeyDetect", default = true, kind = "check", label = "Detect", tip = "Leave the key to DialogueUI, DialogKey, SpaceToAccept or Immersion while one of them is on.", tab = "Requests" },
  { key = "quests", default = false, kind = "check", label = "Auto quests", tip = "Accept and turn in quests. Accepts quests and turns them in when there is no reward to choose. If you must choose, it stops and tells you. Hold Shift to skip.", tab = "Requests" },
})
ns.Mark("Helpers/Qol")

-- declared here so the settings list and search show it without loading the Addon manager window (AddonMgr.lua declares it too)
S.Define("addons", {
  { key = "autoApply", default = false, kind = "check", label = "Match set", tip = "Apply the matching set at login and on spec change. Off by default. On: Mentor switches your addons to the set tied to your spec (Sets per spec) at login and when you change spec. You still press Reload, and nothing happens in a fight. Takes effect from the next login.", tab = "Sets" }, { key = "warn", default = true, kind = "check", label = "Addon warning", tip = "Warn before turning off an addon others need. Asks for a second click and names the addons that need it, because turning it off turns them off too.", tab = "Addons" } })

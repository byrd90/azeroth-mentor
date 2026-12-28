-- Roll: Need/Greed advice on loot roll frames, the upgrade arrow on vendor and loot-window items, and the optional party-chat line for an upgrade.
-- Advice only: Mentor never rolls for you. Nothing runs until a roll starts, a vendor opens or a loot window opens.
local ns = AzerothMentor5NS
local R = {}
ns.Rolls = R
local S = ns.Settings
local ARROW = "Interface\\AddOns\\AzerothMentor5_Items\\arrow"

local function rgb(c)
  if c.kind == "upgrade" and c.close then return 1, .7, .35 end
  return ns.Gear.UpgradeRGB()
end
-- text + colour for one link, or nil when the game has not told us enough yet
function R.Advice(link)
  local c = type(link) == "string" and ns.Gear.Compare(link) or nil
  if c and c.kind == "pending" then return nil end
  if c and c.kind == "upgrade" and c.close then return "Mentor: close call, see the tooltip", 1, .7, .35 end
  if c and (c.kind == "upgrade" or c.kind == "empty") then local r, g, b = ns.Gear.UpgradeRGB(); return "Mentor: Need", r, g, b end
  if c and c.kind == "cant" then return "Mentor: you can't use this, Greed", 1, .45, .4 end
  if c and c.kind == "later" then return "Mentor: later level, Greed", .95, .8, .3 end
  return "Mentor: Greed", .7, .7, .7
end
local function hint(fr, link)
  local txt, r, g, b = R.Advice(link); if not txt then return end
  local h = rawget(fr, "AM5Roll")
  if not h then
    h = CreateFrame("Frame", nil, fr); h:SetAllPoints(fr)
    h.fs = h:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall"); h.fs:SetPoint("BOTTOMLEFT", h, "TOPLEFT", 4, 1)
    fr.AM5Roll = h
  end
  h.fs:SetText(txt); h.fs:SetTextColor(r, g, b); h:Show()
end
local function mark(btn, link)
  if type(btn) ~= "table" or not link then if btn and btn.AM5Up then btn.AM5Up:Hide() end return false end
  local c = ns.Gear.Compare(link)
  local up = c and (c.kind == "upgrade" or c.kind == "empty")
  if up then
    if not btn.AM5Up then btn.AM5Up = btn:CreateTexture(nil, "OVERLAY", nil, 6); btn.AM5Up:SetTexture(ARROW); btn.AM5Up:SetPoint("TOPRIGHT", btn, "TOPRIGHT", 0, 0) end
    local sz = ns.Items.arrowSize(); btn.AM5Up:SetSize(sz, sz); btn.AM5Up:SetVertexColor(ns.Gear.UpgradeRGB()); btn.AM5Up:Show()
  elseif btn.AM5Up then btn.AM5Up:Hide() end
  return up and true or false
end

-- vendor items and loot window items get the arrow; roll frames get the Need/Greed line
function R.Paint()
  if not (ns.Modules.IsOn("gear") and S.Get("gear", "arrows")) then return end
  local info = { merchant = 0, loot = 0 }; R.last = info
  local mf = _G.MerchantFrame
  if mf and mf.IsShown and mf:IsShown() == true and _G.GetMerchantItemLink then
    local per, page = tonumber(_G.MERCHANT_ITEMS_PER_PAGE) or 10, tonumber(mf.page) or 1
    for i = 1, per do
      local btn = _G["MerchantItem" .. i .. "ItemButton"]
      if btn and btn.IsVisible and btn:IsVisible() == true then if mark(btn, ns.Api.Safe(_G.GetMerchantItemLink, (page - 1) * per + i)) then info.merchant = info.merchant + 1 end
      elseif btn and btn.AM5Up then btn.AM5Up:Hide() end
    end
  end
  if S.Get("gear", "roll") and _G.GetLootRollItemLink then
    for i = 1, 4 do
      local fr, icon = _G["GroupLootFrame" .. i], _G["GroupLootFrame" .. i .. "IconFrame"]
      if fr and icon and fr.IsShown and fr:IsShown() == true and tonumber(fr.rollID) then
        local link = ns.Api.Safe(_G.GetLootRollItemLink, fr.rollID)
        if mark(icon, link) then info.loot = info.loot + 1 end
        hint(fr, link)
      else
        if icon and icon.AM5Up then icon.AM5Up:Hide() end
        if fr and rawget(fr, "AM5Roll") then fr.AM5Roll:Hide() end
      end
    end
  end
  local lf = _G.LootFrame
  if lf and lf.IsShown and lf:IsShown() == true and _G.GetLootSlotLink then
    for i = 1, 8 do local btn = _G["LootButton" .. i]; if btn and btn.IsShown and btn:IsShown() == true and mark(btn, ns.Api.Safe(_G.GetLootSlotLink, tonumber(btn.slot) or i)) then info.loot = info.loot + 1 end end
  end
end

-- one place that posts the line: the right channel (a group made by the finder is INSTANCE_CHAT, not PARTY; a raid is RAID) and whichever send function this client has
local lastSend = "not tried"
local lastOthers = "not tried"
local function say(msg)
  local A_ = ns.Api
  local inInst = A_.Safe(_G.IsInGroup, 2) == true     -- LE_PARTY_CATEGORY_INSTANCE
  local chan = A_.Safe(_G.IsInRaid) == true and "RAID" or (inInst and "INSTANCE_CHAT" or "PARTY")
  local fn = (_G.C_ChatInfo and _G.C_ChatInfo.SendChatMessage) or ns.Api.Old.SendChatMessage
  if not fn then lastSend = "no send function in this client"; return false end
  local ok, err = pcall(fn, msg, chan)
  lastSend = ok and ("sent to " .. chan) or ("failed on " .. chan .. ": " .. tostring(err))
  return ok
end
function R.Report()
  local P = ns.Party
  local pgs = (ns.PartyGear and ns.PartyGear.Status) and select(2, pcall(ns.PartyGear.Status)) or "party gear not loaded"
  return ("Party upgrade line\n" .. (tostring(pgs):gsub("%%", "%%%%")) .. "\nSay upgrades in party chat: %s\nIn a group: %s (finder group: %s, raid: %s)\nSend function: %s\nLast roll (for you): %s\nLast roll (for others in the group): %s\nOther Mentor users decide who speaks: %s"):format(
    S.Get("gear", "party") and "on" or "OFF", tostring(ns.Api.Safe(_G.IsInGroup)), tostring(ns.Api.Safe(_G.IsInGroup, 2)), tostring(ns.Api.Safe(_G.IsInRaid)),
    (_G.C_ChatInfo and _G.C_ChatInfo.SendChatMessage) and "C_ChatInfo" or (ns.Api.Old.SendChatMessage and "SendChatMessage" or "none"), lastSend, lastOthers,
    (P and P.ShouldSpeak) and (function() local ok, sp, why = pcall(P.ShouldSpeak); local u = {}; if P.Users then local o2, l = pcall(P.Users); if o2 and type(l) == "table" then for _, x in ipairs(l) do u[#u + 1] = ("%s %s%s"):format(tostring(x.name), tostring(x.v), x.says ~= true and " (party line off or older version)" or "") end end end; return tostring(sp) .. " (" .. tostring(why) .. "); Mentor users: " .. (#u > 0 and table.concat(u, ", ") or "none") end)() or "not loaded")
end
-- the optional party line: says it once per item when something rolled on is an upgrade for you
local said = {}
local function partyLine(link)
  if not S.Get("gear", "party") then lastSend = "Say upgrades in party chat is off"; return end
  if not (_G.IsInGroup and ns.Api.Safe(_G.IsInGroup) == true) then lastSend = "not in a group"; return end
  if type(link) ~= "string" then lastSend = "no item link for the roll"; return end
  local c = ns.Gear.Compare(link)
  if not c or c.kind == "pending" then lastSend = "item data not loaded yet"; return "retry" end   -- 5.0.247: "pending" (the game has not loaded the item or your worn gear) used to count as "not an upgrade" and was never tried again
  if not ((c.kind == "upgrade" or c.kind == "empty") and not c.close) then lastSend = "not an upgrade for you (" .. tostring(c.kind) .. ")"; return end
  local id = link:match("item:(%d+)"); if not id or said[id] then return end
  local P = ns.Party
  if P and P.ShouldSpeak then local ok, speak = pcall(P.ShouldSpeak, id); if ok and speak == false then lastSend = "another Mentor user speaks"; return end end   -- another Mentor user in the group posts this one
  if say("[Azeroth Mentor] " .. link .. " is an upgrade for me.") then said[id] = true end
end
-- a roll that would upgrade someone else in the group: a card, and one chat line when party chat is on
local function partyOthers(link)
  if type(link) ~= "string" then return end
  if not ns.PartyGear then lastOthers = "party gear not loaded"; return end
  local ups = ns.PartyGear.Card(link)
  if not ups then lastOthers = "nobody in the group gains from it (or Mentor has not inspected them yet, or the card was already shown)"; return end
  if not S.Get("gear", "party") then lastOthers = "would upgrade " .. #ups .. " member(s) but Say upgrades in party chat is off"; return end
  local id = link:match("item:(%d+)"); if not id or said["o" .. id] then return end
  local P = ns.Party
  if P and P.ShouldSpeak then local ok, speak = pcall(P.ShouldSpeak, id); if ok and speak == false then lastOthers = "another Mentor user speaks"; return end end
  local bw = ns.PartyGear.Best and ns.PartyGear.Best(link)
  local nmOnly = {}; for i = 1, math.min(3, #ups) do nmOnly[i] = (ups[i]:gsub(":.*$", "")) end
  if say("[Azeroth Mentor] " .. link .. " would be an upgrade for " .. table.concat(nmOnly, ", ") .. "." .. ((bw and #ups > 1) and (" Best for " .. bw .. " (stats).") or "")) then said["o" .. id] = true; lastOthers = "posted: " .. table.concat(ups, "; ") else lastOthers = "send failed: " .. lastSend end
end
function R.OnEvent(e, a)
  if e == "START_LOOT_ROLL" and _G.GetLootRollItemLink then
    local rid = ns.Api.Num(a)
    local function go(try)      -- item data can arrive a moment after the roll starts: try again a few times
      local l = rid and ns.Api.Safe(_G.GetLootRollItemLink, rid)
      if not l then lastSend = "no item link for the roll"; if try < 4 then ns.Sched.After(1, function() go(try + 1) end) end return end
      local r1 = partyLine(l); partyOthers(l)
      if r1 == "retry" and try < 8 then ns.Sched.After(1.5, function() go(try + 1) end) end
    end
    go(1)
  end
  ns.Sched.After(0.15, function() R.Paint() end)
end
if _G.MerchantFrame_Update and _G.hooksecurefunc then pcall(_G.hooksecurefunc, "MerchantFrame_Update", function() ns.Ev.Coalesce("rollpaint", 0.1, R.Paint) end) end

S.Define("gear", {
  { key = "roll", default = true, kind = "check", label = "Roll advice", tip = "Need / Greed advice on loot rolls. Shows what Mentor would roll. It never rolls for you.", tab = "Loot" },
  { key = "partyUp", default = true, kind = "check", label = "Party upgrades", tip = "Party upgrades: who could use an item. Mentor looks at what your group wears (one member at a time, never in a fight, only when they are close) so an item tooltip and a loot roll can say who in your group would gain from it. Does nothing outside a group.", tab = "Loot" },
  { key = "partyCard", default = true, kind = "check", label = "Party pop-up", tip = "Party upgrade pop-up on rolls. A small card when a roll would improve what someone in your group wears. Right-click to snooze it.", tab = "Loot" },
  { key = "party", default = false, kind = "check", label = "Party chat", tip = "Say upgrades in party chat. Posts one line in party chat when a roll item is an upgrade for you. Off until you turn it on.", tab = "Loot" },
})
ns.Mark("Items/Roll")

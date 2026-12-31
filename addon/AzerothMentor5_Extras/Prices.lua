-- Auction House prices. Mentor reads TSM / Auctionator when they are installed (Verdict). When none is, a "Mentor scan" button on the game's own Auction House window records
-- the lowest buyout of EVERY item on the Auction House (not only items you carried) and keeps the last KEEP scans as history, so a price can be compared with earlier ones.
-- Not ported: 4.6 also remembered the cheapest 1500 pieces of gear for its gear shopping list; 5.0 has no such list yet.
local ns = AzerothMentor5NS
local P = {}
ns.Prices = P
local S, A = ns.Settings, ns.Api
local KEEP, CHUNK, STALE = 8, 1500, 3 * 86400
local function get(k) return S.Get("prices", k) end
local function store()
  AzerothMentor5DB.m = AzerothMentor5DB.m or {}
  local s = AzerothMentor5DB.m.ahScan
  if not s then s = { t = 0, n = 0, seq = 0, p = {}, h = {}, times = {}, w = {} }; AzerothMentor5DB.m.ahScan = s end
  return s
end
local function now() return _G.time and _G.time() or 0 end

-- items worth pricing: anything the item verdicts asked about
function P.Watch(id)
  -- kept for the callers that still announce items; every item is recorded now, so there is nothing to add
end
-- own price: copper per item and how old it is (seconds), or nil
function P.Own(id)
  local s = store(); id = tonumber(id); local p = id and s.p[id]
  if not p then return nil end
  local last = 0; for q in pairs(s.h and s.h[id] or {}) do if q > last then last = q end end
  local t = s.times and s.times[last] or s.t or 0
  return p, now() - t
end
-- earlier scans of one item: list of { seconds ago, copper } oldest first, at most KEEP entries; items not listed in a scan are skipped
function P.History(id)
  local s = store(); id = tonumber(id); local h = id and s.h and s.h[id]; local out = {}
  if not h then return out end
  local qs = {}; for q in pairs(h) do qs[#qs + 1] = q end; table.sort(qs)
  for _, q in ipairs(qs) do out[#out + 1] = { now() - (s.times[q] or 0), h[q] } end
  return out
end
-- how the newest price compares with the oldest kept one: percent change, or nil with fewer than 2 scans
function P.Trend(id)
  local h = P.History(id); if #h < 2 or not (h[1][2] > 0) then return nil end
  return (h[#h][2] - h[1][2]) / h[1][2] * 100, h[1][1]
end
function P.All() return store().p end
function P.Count() local s = store(); local n = 0; for _ in pairs(s.p) do n = n + 1 end return n end
function P.AgeText(sec)
  sec = tonumber(sec) or 0
  if sec < 3600 then return "under an hour ago" elseif sec < 86400 then return ("%d hours ago"):format(sec / 3600) end
  return ("%d days ago"):format(sec / 86400)
end
function P.Stale(sec) return (tonumber(sec) or 0) > STALE end
function P.HasOther() return (_G.Auctionator and _G.Auctionator.API and true) or (_G.TSM_API and true) or false end

-- ---------- scanning ----------
local scan, btn   -- scan = { i, best, wait } while running
local tabPanel, paintPanel
local function setBtn(t) if btn and btn.SetText then btn:SetText(t) end; if tabPanel and tabPanel.scanBtn then tabPanel.scanBtn:SetText(t == "Mentor scan" and "Scan the Auction House" or t); if paintPanel then paintPanel() end end end
local function finish()
  if not scan then return end
  local s = store()
  local n = 0
  s.seq = (s.seq or 0) + 1; local q = s.seq
  s.times[q] = now(); s.t = now()
  s.h = s.h or {}
  for id, c in pairs(scan.best) do s.p[id] = c; local h = s.h[id]; if not h then h = {}; s.h[id] = h end h[q] = c; n = n + 1 end
  -- forget scans older than KEEP, and items not seen in any kept scan
  local cut = q - KEEP
  for k in pairs(s.times) do if k <= cut then s.times[k] = nil end end
  for id, h in pairs(s.h) do
    for k in pairs(h) do if k <= cut then h[k] = nil end end
    if next(h) == nil then s.h[id] = nil; s.p[id] = nil end
  end
  s.n = n; s.w = nil
  scan = nil
  setBtn("Mentor scan")
  if ns.Say then ns.Say(("Auction House scan done: %d items priced. The last %d scans are kept as history."):format(n, KEEP)) end
  s.from = nil; if P.Share then ns.Sched.After(2, P.Share.Offer) end
end
local function chunk(getRow, total)
  if not scan then return end
  local stop = math.min(scan.i + CHUNK, total)
  for i = scan.i + 1, stop do
    local id, cost, count = getRow(i)
    id, cost, count = tonumber(id), tonumber(cost), tonumber(count)
    if id and cost and cost > 0 then
      local unit = cost / math.max(count or 1, 1)
      local b = scan.best[id]; if not b or unit < b then scan.best[id] = math.floor(unit) end
    end
  end
  scan.i = stop
  setBtn(("Scanning %d%%"):format(total > 0 and stop / total * 100 or 100))
  if stop >= total then finish() else ns.Sched.After(0, function() chunk(getRow, total) end) end
end
local function startClassic()
  local can, all = A.Safe(_G.CanSendAuctionQuery)
  if not (can and all) then if ns.Say then ns.Say("The full Auction House scan can only be used about every 15 minutes. Try again later.") end return end
  scan = { i = 0, best = {}, wait = true }
  setBtn("Waiting for the game...")
  pcall(_G.QueryAuctionItems, "", nil, nil, 0, false, 0, true, false, nil)   -- getAll
end
local function onClassicList()
  if not (scan and scan.wait) then return end
  scan.wait = nil
  local n = A.Num(A.Safe(_G.GetNumAuctionItems, "list")) or 0
  chunk(function(i) local _, _, count, _, _, _, _, _, _, buyout, _, _, _, _, _, _, itemId = _G.GetAuctionItemInfo("list", i); return itemId, buyout, count end, n)
end
local function startRetail()
  local AH = _G.C_AuctionHouse
  scan = { i = 0, best = {}, wait = true }
  setBtn("Waiting for the game...")
  pcall(AH.ReplicateItems)
end
local function onRetailList()
  if not (scan and scan.wait) then return end
  scan.wait = nil
  local AH = _G.C_AuctionHouse
  local n = A.Num(A.Safe(AH.GetNumReplicateItems)) or 0
  chunk(function(i) local _, _, count, _, _, _, _, _, _, buyout, _, _, _, _, _, _, itemId = AH.GetReplicateItemInfo(i); return itemId, buyout, count end, n)
end
function P.Start()
  if scan or not ns.Modules.IsOn("prices") then return end
  if _G.C_AuctionHouse and _G.C_AuctionHouse.ReplicateItems then startRetail()
  elseif _G.QueryAuctionItems then startClassic() end
end

-- the button: only when no other price add-on is installed (they have their own), unless you turned it on
local function wanted()
  local w = get("button")
  if w == "on" then return true elseif w == "off" then return false end
  return not P.HasOther()
end
-- the Mentor tab on the game's Auction House window (Classic-style frame): scan button, what the last scans hold, and the history that is kept
function paintPanel()
  local f = tabPanel; if not (f and f:IsShown()) then return end
  local st = store(); local L = {}
  local nScans = 0; for _ in pairs(st.times or {}) do nScans = nScans + 1 end
  L[#L + 1] = ("Items priced: |cffffffff%d|r"):format(P.Count())
  L[#L + 1] = ("Last scan: |cffffffff%s|r"):format((st.t or 0) > 0 and P.AgeText(now() - st.t) or "never")
  L[#L + 1] = ("Scans kept as history: |cffffffff%d|r of %d"):format(nScans, KEEP)
  local qs = {}; for q in pairs(st.times or {}) do qs[#qs + 1] = q end; table.sort(qs, function(a, b) return a > b end)
  for i, q in ipairs(qs) do if i <= 8 then L[#L + 1] = ("   scan %d: %s"):format(q, P.AgeText(now() - (st.times[q] or 0))) end end
  L[#L + 1] = ""
  L[#L + 1] = "Price addon found: " .. (P.HasOther() and "|cffffd060yes (Auctionator or TSM)|r. Mentor reads their prices and keeps its own scan too." or "no. Mentor's own scan is the price source.")
  L[#L + 1] = "The full scan reads every listing once and is limited by the game to about once every 15 minutes."
  f.info:SetText(table.concat(L, "\n"))
  if f.sold then local AD = ns.AHAdvisor; f.sold:SetText(AD and AD.SoldLines and table.concat(AD.SoldLines(14), "\n") or "") end
end
function P.PaintTab() if tabPanel and tabPanel:IsShown() then pcall(paintPanel) end end
local function makeTab()
  if tabPanel or not get("tab") then return end
  local AF = _G.AuctionFrame; if not (AF and _G.AuctionFrameTab1 and _G.PanelTemplates_SetNumTabs) then return end
  local n = tonumber(AF.numTabs) or 3
  if _G["AuctionFrameTab" .. (n + 1)] then return end
  local id = n + 1
  local tab = CreateFrame("Button", "AuctionFrameTab" .. id, AF, "AuctionTabTemplate")
  tab:SetID(id); tab:SetText("Mentor"); tab:SetPoint("LEFT", _G["AuctionFrameTab" .. n], "RIGHT", -8, 0)
  _G.PanelTemplates_SetNumTabs(AF, id); if _G.PanelTemplates_EnableTab then _G.PanelTemplates_EnableTab(AF, id) end
  local f = CreateFrame("Frame", "AM5AuctionPanel", AF); f:SetPoint("TOPLEFT", AF, "TOPLEFT", 18, -72); f:SetPoint("BOTTOMRIGHT", AF, "BOTTOMRIGHT", -12, 38); f:Hide()
  f.bg = f:CreateTexture(nil, "BACKGROUND"); f.bg:SetAllPoints(); f.bg:SetColorTexture(.05, .05, .07, .95)
  f.title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge"); f.title:SetPoint("TOPLEFT", 14, -12); f.title:SetText("Azeroth Mentor: Auction House")
  f.scanBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate"); f.scanBtn:SetSize(190, 24); f.scanBtn:SetPoint("TOPLEFT", 14, -42); f.scanBtn:SetText("Scan the Auction House")
  f.scanBtn:SetScript("OnClick", function() P.Start() end)
  f.scanBtn:SetScript("OnEnter", function(self) GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); GameTooltip:AddLine("Mentor price scan", 1, 1, 1); GameTooltip:AddLine("Records the lowest buyout of every item and keeps the last scans as history, so an item tooltip can say whether a price is high or low.", .8, .8, .8, true); GameTooltip:Show() end)
  f.scanBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
  f.info = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight"); f.info:SetPoint("TOPLEFT", 14, -80); f.info:SetJustifyH("LEFT"); f.info:SetWidth(380)
  -- 5.0.801: the Sold tracker, on the right half of the tab
  f.soldBar = f:CreateTexture(nil, "ARTWORK"); f.soldBar:SetPoint("TOPLEFT", 412, -14); f.soldBar:SetSize(3, 18); f.soldBar:SetColorTexture(1, .82, .3, 1)
  f.soldWash = f:CreateTexture(nil, "BORDER"); f.soldWash:SetPoint("TOPLEFT", 415, -14); f.soldWash:SetSize(300, 18); f.soldWash:SetColorTexture(1, 1, 1, 1); pcall(function() ns.Window.Grad(f.soldWash, "H", 1, .82, .3, .25, 1, .82, .3, 0) end)
  f.soldT = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge"); f.soldT:SetPoint("TOPLEFT", 422, -14); f.soldT:SetText("Sold")
  f.sold = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight"); f.sold:SetPoint("TOPLEFT", 414, -42); f.sold:SetJustifyH("LEFT"); f.sold:SetWidth(380); if f.sold.SetSpacing then f.sold:SetSpacing(3) end
  f:SetScript("OnShow", paintPanel)
  tabPanel = f
  _G.hooksecurefunc("AuctionFrameTab_OnClick", function(self) if self:GetID() == id then f:Show() else f:Hide() end end)
  AF:HookScript("OnHide", function() f:Hide() end)
end
local function makeButton()
  if btn or not wanted() or tabPanel then return end
  local parent = _G.AuctionHouseFrame or _G.AuctionFrame; if not parent then return end
  btn = CreateFrame("Button", "AM5ScanButton", parent, "UIPanelButtonTemplate")
  btn:SetSize(120, 22); btn:SetText("Mentor scan")
  btn:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", -24, 8); if btn.SetFrameLevel and parent.GetFrameLevel then btn:SetFrameLevel((parent:GetFrameLevel() or 1) + 20) end   -- bottom bar: the top-right sat under the Browse Search button and could not be clicked
  btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  btn:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOM"); GameTooltip:AddLine("Mentor price scan", 1, 1, 1)
    GameTooltip:AddLine("Reads the Auction House once and keeps the lowest price for items you have carried, so Mentor can say whether to sell, vendor or keep. Stores a few hundred numbers.", .8, .8, .8, true)
    local s = store(); if s.t and s.t > 0 then GameTooltip:AddLine(("Last scan: %s (%d items)"):format(P.AgeText(now() - s.t), s.n or 0), .6, .8, .6) end
    GameTooltip:AddLine("Right-click to hide this button.", .6, .6, .6)
    GameTooltip:Show()
  end)
  btn:SetScript("OnLeave", function() GameTooltip:Hide() end)
  btn:SetScript("OnClick", function(_, b) if b == "RightButton" then S.Set("prices", "button", "off"); btn:Hide(); if ns.Say then ns.Say("Scan button hidden. Prices > Scan button brings it back.") end else P.Start() end end)
end
function P.Summary()
  local s = store(); local ns_ = 0; for _ in pairs(s.times or {}) do ns_ = ns_ + 1 end
  return ("Prices | module %s | own scan: %d items priced, %d scans kept, last %s | other price addon: %s"):format(ns.Modules.StatusText("prices"), P.Count(), ns_, (s.t or 0) > 0 and P.AgeText(now() - s.t) or "never", tostring(P.HasOther()))
end
function P.Report() return P.Summary() .. (P.Share and ("\n" .. P.Share.Status()) or "") end
function P.Preview()
  ns.Preview.Show("prices", "Mentor scan preview", function(p) p:Box(0, 0, 200, 34, .09, .09, .12, .96); p:Text(10, 8, "Mentor scan", 1, 1, 1); p:Text(110, 8, "Last: 2 hours ago", .6, .8, .6) end)
end
S.Define("prices", {
  { key = "tab", default = true, kind = "check", label = "Mentor tab", tip = "Mentor tab on the Auction House window. A tab next to the game's own tabs with the scan button, what the scans hold and the history that is kept.", tab = "Auction House" },
  { key = "button", default = "auto", kind = "choice", label = "Scan button", tip = "Scan button on the Auction House window. Auto: shown only when no price addon (Auctionator, TSM) is installed. On: always. Off: never.", choices = { { "auto", "Auto" }, { "on", "On" }, { "off", "Off" } }, tab = "Scan", preview = true },
})
S.OnChange("prices", "prices", function() if btn then if wanted() then btn:Show() else btn:Hide() end elseif wanted() and (_G.AuctionHouseFrame or _G.AuctionFrame) then pcall(makeButton) end end)
ns.Ev.On("AUCTION_HOUSE_SHOW", "prices", function() if not ns.Modules.IsOn("prices") then return end pcall(makeTab); pcall(makeButton); if btn and wanted() then btn:Show() end end)
ns.Ev.On("AUCTION_ITEM_LIST_UPDATE", "prices", function() if scan then pcall(onClassicList) end end)
ns.Ev.On("REPLICATE_ITEM_LIST_UPDATE", "prices", function() if scan then pcall(onRetailList) end end)
ns.Ev.On("AUCTION_HOUSE_CLOSED", "prices", function() if scan then scan = nil; setBtn("Mentor scan") end end)
-- ---------- 5.0.801: share scans with Mentor users in your group ----------
-- When your scan is newer than a group member's, Mentor tells the group it has one ("A"). A member whose own scan is over an hour older asks for it ("W"), and it is sent once to the
-- whole group in small pieces ("D", one a second, never in a fight), then "E". Only prices from the same realm and faction are taken, only from someone in your group, and only when newer.
-- A scan you were sent is kept like one of your own (it counts as one of the kept scans). Settings: Share (send mine) and Take (accept theirs). Nothing is sent to anyone outside your group.
do
  local SH = {}; P.Share = SH
  local PRE, PER, GAP = "AM5AH", 232, 1.1
  local regd, sending, sentAt, offered, pend, log = false, nil, {}, {}, nil, {}
  local function note(t) log[#log + 1] = t; if #log > 10 then table.remove(log, 1) end end
  local D36 = "0123456789abcdefghijklmnopqrstuvwxyz"
  local function b36(n) n = math.floor(tonumber(n) or 0); if n <= 0 then return "0" end local t = ""; while n > 0 do local r = n % 36; t = D36:sub(r + 1, r + 1) .. t; n = (n - r) / 36 end return t end
  local function u36(s) return type(s) == "string" and s:match("^[0-9a-z]+$") and tonumber(s, 36) or nil end
  local function short(n) return type(n) == "string" and not A.IsSecret(n) and (n:gsub("%-.*$", "")) or nil end
  local function me() return short(A.Safe(_G.UnitName, "player")) end
  local function home()
    local r = (_G.GetNormalizedRealmName and A.Safe(_G.GetNormalizedRealmName)) or (_G.GetRealmName and A.Safe(_G.GetRealmName)) or ""
    local f = A.Safe(_G.UnitFactionGroup, "player") or ""
    return (tostring(r) .. "/" .. tostring(f)):gsub("[|%s]", "")
  end
  local function inGroup() return A.Yes(_G.IsInGroup) end
  local function chan() if A.Yes(_G.IsInRaid) then return "RAID" end return "PARTY" end
  local function grouped(name)
    if not name then return false end
    local n = A.Yes(_G.IsInRaid) and 40 or 4; local p = n == 40 and "raid" or "party"
    for i = 1, n do if short(A.Safe(_G.UnitName, p .. i)) == name then return true end end
    return false
  end
  local function on(k) return ns.Modules.IsOn("prices") and get(k) ~= false end
  local function send(text)
    local f = (_G.C_ChatInfo and _G.C_ChatInfo.SendAddonMessage) or _G.SendAddonMessage; if not f or not inGroup() then return false end
    if not regd then regd = true; local r = (_G.C_ChatInfo and _G.C_ChatInfo.RegisterAddonMessagePrefix) or _G.RegisterAddonMessagePrefix; if r then pcall(r, PRE) end end
    return pcall(f, PRE, text, chan())
  end
  -- tell the group what I have (at most once per scan every five minutes)
  function SH.Offer()
    if not (on("share") and inGroup()) then return end
    local s = store(); local t = tonumber(s.t) or 0
    if t <= 0 or now() - t > STALE or (s.n or 0) < 20 then return end
    if offered[t] and now() - offered[t] < 300 then return end
    offered[t] = now(); send(("A|%s|%s|%s"):format(b36(t), b36(s.n or 0), home()))
  end
  local function pump()
    local j = sending; if not j then return end
    if not inGroup() or not on("share") then sending = nil; note("sending stopped: no group, or Share switched off"); return end
    if A.InCombat() then ns.Sched.After(3, pump); return end
    local parts, len = {}, 0
    while j.i <= #j.ids do
      local id = j.ids[j.i]; local piece = b36(id) .. ":" .. b36(j.p[id] or 0)
      if len + #piece + 1 > PER then break end
      parts[#parts + 1] = piece; len = len + #piece + 1; j.i = j.i + 1
    end
    if #parts > 0 then send("D|" .. j.t36 .. "|" .. table.concat(parts, ",")); ns.Sched.After(GAP, pump)
    else send(("E|%s|%s"):format(j.t36, b36(#j.ids))); sentAt[j.t] = now(); note(("sent %d prices to the group"):format(#j.ids)); sending = nil end
  end
  local function startSend(t)
    if sending or not on("share") then return end
    local s = store(); if (tonumber(s.t) or 0) ~= t then return end
    if sentAt[t] and now() - sentAt[t] < 600 then return end      -- this scan went out to the group a moment ago
    local ids = {}; for id, c in pairs(s.p) do if type(id) == "number" and type(c) == "number" and c > 0 then ids[#ids + 1] = id end end
    table.sort(ids)
    sending = { t = t, t36 = b36(t), ids = ids, p = s.p, i = 1 }
    if ns.Say then ns.Say(("Sharing your Auction House scan (%d prices) with Mentor users in your group. Switch it off: Auction House scan settings, Share."):format(#ids)) end
    pump()
  end
  -- a finished transfer becomes a kept scan
  local function merge(j)
    local s = store(); local n = 0
    s.seq = (s.seq or 0) + 1; local q = s.seq
    s.times[q] = j.t; s.t = j.t; s.h = s.h or {}
    for id, c in pairs(j.buf) do s.p[id] = c; local h = s.h[id]; if not h then h = {}; s.h[id] = h end h[q] = c; n = n + 1 end
    local cut = q - KEEP
    for k in pairs(s.times) do if k <= cut then s.times[k] = nil end end
    for id, h in pairs(s.h) do for k in pairs(h) do if k <= cut then h[k] = nil end end if next(h) == nil then s.h[id] = nil; s.p[id] = nil end end
    s.n = n; s.from = j.from; s.fromAt = now()
    note(("took %d prices from %s (scanned %s)"):format(n, j.from, P.AgeText(now() - j.t)))
    if ns.Say then ns.Say(("Auction House prices from %s: %d items, scanned %s. Switch it off: Auction House scan settings, Take."):format(j.from, n, P.AgeText(now() - j.t))) end
    if paintPanel then pcall(paintPanel) end
  end
  local function wantable(t) return t and t <= now() + 300 and now() - t <= STALE and t > (tonumber(store().t) or 0) + 3600 end
  function SH.OnMsg(_, prefix, text, _, sender)
    if prefix ~= PRE or type(text) ~= "string" or A.IsSecret(text) then return end
    local from = short(sender); if not from or from == me() then return end
    local tag, a, b, c = strsplit("|", text)
    local t = u36(a)
    if tag == "A" then
      if not (on("take") and c == home() and grouped(from) and wantable(t)) then return end
      if pend and pend.t >= t then return end
      pend = { from = from, t = t, buf = {}, n = 0, at = now(), asked = false }
      ns.Sched.After(.5 + ((tonumber(tostring(A.Safe(_G.UnitGUID, "player")):match("(%x)$") or "0", 16) or 0) / 8), function()
        if pend and pend.t == t and not pend.asked then pend.asked = true; send(("W|%s|%s"):format(from, a)) end
      end)
    elseif tag == "W" then
      if pend and u36(b) == pend.t then pend.asked = true end      -- somebody already asked for the one I wait for: it comes to the whole group
      if a == me() and grouped(from) then startSend(u36(b) or -1) end
    elseif tag == "D" then
      if not (on("take") and grouped(from) and wantable(t)) then return end
      if not pend or pend.t ~= t then if pend and pend.t > t then return end pend = { from = from, t = t, buf = {}, n = 0, at = now(), asked = true } end
      if pend.from ~= from or pend.n > 40000 then return end
      for i36, c36 in (b or ""):gmatch("([0-9a-z]+):([0-9a-z]+)") do
        local id, cop = u36(i36), u36(c36)
        if id and cop and id > 0 and id < 1e7 and cop > 0 and cop < 1e10 and not pend.buf[id] then pend.buf[id] = cop; pend.n = pend.n + 1 end
      end
      pend.at = now()
    elseif tag == "E" then
      if not pend or pend.t ~= t or pend.from ~= from then return end
      local total = u36(b) or 0; local j = pend; pend = nil
      if j.n >= 20 and j.n >= total * .9 and wantable(j.t) then merge(j) else note(("a scan from %s came in incomplete (%d of %d) and was not used"):format(from, j.n, total)) end
    end
  end
  function SH.Status()
    local s = store()
    return ("share: send mine %s, take theirs %s, home %s | sending now: %s | waiting for: %s | last scan came from: %s\n%s"):format(tostring(get("share") ~= false), tostring(get("take") ~= false), home(),
      sending and (("%d of %d"):format(sending.i - 1, #sending.ids)) or "no", pend and (pend.from .. " (" .. pend.n .. " prices so far)") or "nobody", tostring(s.from or "your own scan"), #log > 0 and table.concat(log, "\n") or "nothing shared this session")
  end
  ns.Ev.On("CHAT_MSG_ADDON", "ahshare", SH.OnMsg)
  ns.Ev.On("GROUP_ROSTER_UPDATE", "ahshare", function() ns.Ev.Coalesce("ahshare", 6, SH.Offer) end)
  ns.Ev.On("PLAYER_ENTERING_WORLD", "ahshare", function() if not regd then regd = true; local r = (_G.C_ChatInfo and _G.C_ChatInfo.RegisterAddonMessagePrefix) or _G.RegisterAddonMessagePrefix; if r then pcall(r, PRE) end end ns.Ev.Coalesce("ahshare", 10, SH.Offer) end)
  S.Define("prices", {
    { key = "share", default = true, kind = "check", label = "Share", tip = "Send my scan to Mentor users in my group when theirs is over an hour older. It goes out once, in small pieces, never in a fight, and only to your group.", tab = "Share" },
    { key = "take", default = true, kind = "check", label = "Take", tip = "Accept a newer scan from a Mentor user in my group. Only from your realm and faction, only when it is over an hour newer than yours. It is kept like one of your own scans.", tab = "Share" },
  })
end
ns.Mark("Extras/Prices")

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
end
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
  f.info = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight"); f.info:SetPoint("TOPLEFT", 14, -80); f.info:SetJustifyH("LEFT"); f.info:SetWidth(520)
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
function P.Report() return P.Summary() end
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
ns.Mark("Extras/Prices")

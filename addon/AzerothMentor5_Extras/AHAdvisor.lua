-- Auction House advisor: reads Mentor's own scans (Prices) and tells you what looks worth buying, what to sell and what to craft for profit. Advice only: it never buys, posts or cancels anything.
--   Buy to vendor  : listed for clearly less than a vendor pays (a near-certain profit, small but safe)
--   Below usual    : listed well under its price in earlier scans (needs at least 3 scans)
--   Sell now       : in your bags and worth more at the Auction House (less its 5% cut) than at a vendor
--   Craft to sell  : the best of Craft profit
-- Nothing runs until the page opens; items are looked up in small batches so the page never stalls.
local ns = AzerothMentor5NS
local AD = {}
ns.AHAdvisor = AD
local S, A = ns.Settings, ns.Api
local function get(k) return S.Get("ahadvisor", k) end
local function money(c) return A.Money(c, "colour") end
local CUT = .95
local BUDGET = { g1 = 10000, g10 = 100000, g100 = 1000000, any = 1e12 }
local QCOL = { [0] = "|cff9d9d9d", [1] = "|cffffffff", [2] = "|cff1eff00", [3] = "|cff0070dd", [4] = "|cffa335ee", [5] = "|cffff8000" }
local vend, pos = {}, nil   -- vend[id] = vendor sell price (false = unknown), pos = where the batch scan stopped
local function P() return ns.Prices end

local function nameOf(id, info) return (info and info.name) or ("item " .. id) end
local function row(id, info, left, right, tip)
  return { icon = info and info.icon, a = (QCOL[info and info.quality or 1] or "") .. nameOf(id, info) .. "|r", b = right, link = "item:" .. id, tip = tip }
end

-- one batch of items checked against the vendor price; returns how many are still unknown
local function batch()
  local pr = P(); if not (pr and pr.All) then return 0 end
  local all = pr.All(); local cap = BUDGET[get("budget")] or BUDGET.g10
  local n, left = 0, 0
  local k = pos
  while true do
    local id, price = next(all, k)
    if not id then pos = nil; break end
    k = id
    if vend[id] == nil and price <= cap then
      local info = A.ItemInfo(id)
      if info then vend[id] = info.sell or 0 else left = left + 1 end
      n = n + 1
      if n >= 300 then pos = id; break end
    end
  end
  return left, pos ~= nil
end


-- ---------- sales history: read from the Auction House invoices and expiry mails when you open your mailbox ----------
-- AzerothMentor5DB.m.ahSales = { items = { [name] = { sold, net, bought, spent, expired, last } }, seen = { [key] = time } }
local CAPI, CAPS = 300, 400
local function sales() AzerothMentor5DB.m = AzerothMentor5DB.m or {}; local d = AzerothMentor5DB.m.ahSales or {}; AzerothMentor5DB.m.ahSales = d; d.items = d.items or {}; d.seen = d.seen or {}; return d end
local function entry(d, name)
  local e = d.items[name]
  if not e then
    local n = 0; for _ in pairs(d.items) do n = n + 1 end
    if n >= CAPI then return nil end
    e = { sold = 0, net = 0, bought = 0, spent = 0, expired = 0, last = 0 }; d.items[name] = e
  end
  return e
end
local function patternOf(fmt) if type(fmt) ~= "string" then return nil end return "^" .. fmt:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0"):gsub("%%%%s", "(.+)") end
function AD.ReadMail()
  if not get("history") then return end
  local n = A.Num(A.Safe(_G.GetInboxNumItems)) or 0; if n < 1 then return end
  local d = sales(); local t = _G.time and _G.time() or 0
  local expPat = patternOf(_G.AUCTION_EXPIRED_MAIL_SUBJECT)
  for i = 1, math.min(n, 50) do
    local ok, _, _, _, subject, _, _, days = pcall(_G.GetInboxHeaderInfo, i)
    days = ok and A.Num(days) or nil
    local stamp = math.floor((t + (days or 0) * 86400) / 300)
    local okI, kind, name, _, bid, buyout, _, consignment, _, _, _, _, count = pcall(_G.GetInboxInvoiceInfo, i)
    name = okI and A.Str(name) or nil
    if name and (kind == "seller" or kind == "buyer") then
      local key = kind .. "|" .. name .. "|" .. tostring(A.Num(buyout) or A.Num(bid) or 0) .. "|" .. stamp
      if not d.seen[key] then
        d.seen[key] = t
        local e = entry(d, name)
        if e then
          local price = math.max(A.Num(bid) or 0, A.Num(buyout) or 0)
          if kind == "seller" then e.sold = e.sold + (A.Num(count) or 1); e.net = e.net + math.max(0, price - (A.Num(consignment) or 0))
            -- 5.0.801, the Sold tracker: one line per sale, with when it sold (a sale mail lives 30 days, so its days left say when) and when you first saw its mail
            d.log = d.log or {}; local when = t - math.max(0, 30 - (days or 30)) * 86400
            d.log[#d.log + 1] = { t = math.floor(when), name = name, n = A.Num(count) or 1, net = math.max(0, price - (A.Num(consignment) or 0)), r = t }
            while #d.log > 250 do table.remove(d.log, 1) end
            for k, fnd in ipairs(d.found or {}) do if fnd.name == name then table.remove(d.found, k); break end end      -- its "buyer found" line is no longer waiting
          else e.bought = e.bought + (A.Num(count) or 1); e.spent = e.spent + price end
          e.last = t
        end
      end
    elseif expPat and A.Str(subject) then
      local nm = A.Str(subject):match(expPat)
      if nm then
        local key = "exp|" .. nm .. "|" .. stamp
        if not d.seen[key] then d.seen[key] = t; local e = entry(d, nm); if e then e.expired = e.expired + 1; e.last = t end end
      end
    end
  end
  -- forget keys older than 60 days (a mail never lives longer than 30)
  local cnt = 0; for k, v in pairs(d.seen) do cnt = cnt + 1; if t - v > 60 * 86400 then d.seen[k] = nil end end
  if cnt > CAPS then for k in pairs(d.seen) do d.seen[k] = nil; cnt = cnt - 1; if cnt <= CAPS then break end end end
end
function AD.OnEvent(ev) if ev == "MAIL_INBOX_UPDATE" then ns.Ev.Coalesce("ahmail", 1, function() AD.ReadMail(); if ns.Prices and ns.Prices.PaintTab then ns.Prices.PaintTab() end end) end end
-- ---------- Sold tracker (5.0.801): this session, today, 7 days, all time ----------
-- Two things tell of a sale: the game's "A buyer has been found" line the moment it sells (the name only; the money is in the mail an hour later), and the sale mail itself (what you got).
-- A session is from when you log in until you have been gone 15 minutes. Nothing here posts, cancels or collects anything.
local function tnow() return _G.time and _G.time() or 0 end
local function sess()
  local d = sales(); local t = tnow()
  if not d.s0 or t - (d.alive or 0) > 900 then d.s0 = t end
  d.alive = t; d.found = d.found or {}; d.log = d.log or {}
  return d
end
local soldPat
function AD.OnSystem(_, msg)
  if type(msg) ~= "string" or A.IsSecret(msg) then return end
  soldPat = soldPat or patternOf(_G.ERR_AUCTION_SOLD_S or "A buyer has been found for your auction of %s.")
  local nm = soldPat and msg:match(soldPat); if not nm then return end
  if not get("history") then return end
  local d = sess(); d.found[#d.found + 1] = { t = tnow(), name = nm }
  while #d.found > 100 do table.remove(d.found, 1) end
  if ns.Prices and ns.Prices.PaintTab then ns.Prices.PaintTab() end
end
function AD.Sold()
  local d = sess(); local t = tnow()
  local dt = _G.date and _G.date("*t", t); local midnight = dt and (t - (dt.hour * 3600 + dt.min * 60 + dt.sec)) or (t - 86400)
  for k = #d.found, 1, -1 do if t - d.found[k].t > 3 * 86400 then table.remove(d.found, k) end end      -- a sale whose mail never came by (taken on another character's visit, or returned)
  local function span(from, byRead)
    local o = { n = 0, net = 0, wait = 0 }
    for _, e in ipairs(d.log) do if (byRead and e.r or e.t) >= from then o.n = o.n + (e.n or 1); o.net = o.net + (e.net or 0) end end
    for _, e in ipairs(d.found) do if e.t >= from then o.wait = o.wait + 1 end end
    return o
  end
  local all = AD.Results()
  local recent = {}
  for _, e in ipairs(d.found) do recent[#recent + 1] = { t = e.t, name = e.name, wait = true } end
  for _, e in ipairs(d.log) do recent[#recent + 1] = { t = e.t, name = e.name, n = e.n, net = e.net } end
  table.sort(recent, function(a, b) return a.t > b.t end)
  return { session = span(d.s0, true), today = span(midnight), week = span(t - 7 * 86400), all = { n = all.sold, net = all.net, wait = #d.found }, recent = recent, since = d.s0 }
end
local function agoText(sec) if sec < 90 then return "just now" elseif sec < 3600 then return math.floor(sec / 60) .. "m ago" elseif sec < 86400 then return math.floor(sec / 3600) .. "h ago" end return math.floor(sec / 86400) .. "d ago" end
function AD.SoldLines(max)
  local r = AD.Sold(); local L, t = {}, tnow()
  local function line(label, o)
    return ("|cffffd24d%s|r   |cffffffff%d|r sold   %s%s"):format(label, o.n, o.net > 0 and money(o.net) or "|cff8c919b-|r", o.wait > 0 and ("   |cff8c919b+ " .. o.wait .. " in the mail|r") or "")
  end
  L[#L + 1] = line("Session", r.session); L[#L + 1] = line("Today", r.today); L[#L + 1] = line("7 days", r.week); L[#L + 1] = line("All time", r.all)
  L[#L + 1] = ""
  if #r.recent == 0 then L[#L + 1] = "|cff8c919bNo sales seen yet. A sale shows the moment the game says a buyer was found; the money shows after you open the mail.|r" end
  for i, e in ipairs(r.recent) do
    if i > (max or 12) then L[#L + 1] = ("|cff8c919b+ %d more|r"):format(#r.recent - (max or 12)); break end
    L[#L + 1] = ("|cff8c919b%s|r  %s%s   %s"):format(agoText(t - e.t), e.name, (e.n or 1) > 1 and (" x" .. e.n) or "", e.wait and "|cff8c919bin the mail|r" or money(e.net or 0))
  end
  return L
end
function AD.SoldText() local L = { "Sold tracker" }; for _, l in ipairs(AD.SoldLines(40)) do L[#L + 1] = (l:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", "")) end return table.concat(L, "\n") end
ns.Ev.On("CHAT_MSG_SYSTEM", "ahsold", AD.OnSystem)
ns.Ev.On("PLAYER_LOGOUT", "ahsold", function() local d = sales(); d.alive = tnow() end)
ns.Ev.On("PLAYER_ENTERING_WORLD", "ahsold", function() sess() end)
-- totals and the best sellers, for the page
function AD.Results()
  local d = sales(); local sold, net, bought, spent, exp = 0, 0, 0, 0, 0
  local list = {}
  for name, e in pairs(d.items) do
    sold = sold + e.sold; net = net + e.net; bought = bought + e.bought; spent = spent + e.spent; exp = exp + e.expired
    if e.sold > 0 then list[#list + 1] = { name = name, sold = e.sold, net = e.net, expired = e.expired, each = math.floor(e.net / e.sold) } end
  end
  table.sort(list, function(a, b) if a.net ~= b.net then return a.net > b.net end return a.name < b.name end)
  return { sold = sold, net = net, bought = bought, spent = spent, expired = exp, top = list }
end
function AD.History(name) local d = sales(); return d.items[name] end

-- Post at: a price to list one for. A little under the lowest listing (your Undercut setting), a bit lower again when it expired on you before,
-- and never so low that the 5% cut leaves you less than a vendor pays. Returns price, note.
function AD.PostAt(ah, vs, h)
  local mode = get("undercut") or "p1"
  local cut = (mode == "c1") and 1 or (mode == "p5") and math.floor(ah * 0.05) or math.floor(ah * 0.01)
  if cut < 1 then cut = 1 end
  local price, note = ah - cut, nil
  if h and h.expired and h.expired > (h.sold or 0) then price = price - math.floor(ah * 0.03); note = "lower: it expired on you before" end
  local floor = math.ceil(vs / 0.95)
  if price <= floor then price = floor; note = "vendor floor: below this the vendor pays more" end
  if price < 1 then price = 1 end
  return price, note
end

function AD.Find()
  local pr = P(); local out = { vendor = {}, usual = {}, sell = {}, scans = 0 }
  if not (pr and pr.All) then return out end
  local all = pr.All()
  local cap = BUDGET[get("budget")] or BUDGET.g10
  local more = false
  if get("vendor") then local _, m = batch(); more = m end
  out.more = more
  local minGain = ({ any = 1, s10 = 1000, g1 = 10000 })[get("min")] or 1
  for id, price in pairs(all) do
    if price <= cap then
      local sell = vend[id]
      if get("vendor") and sell and sell > price and sell - price >= minGain then
        out.vendor[#out.vendor + 1] = { id = id, price = price, gain = sell - price, sell = sell }
      end
      if get("usual") then
        local h = pr.History(id)
        if #h >= 3 then
          local sum, n = 0, 0
          for i = 1, #h - 1 do sum = sum + h[i][2]; n = n + 1 end
          local avg = sum / n
          local now_ = h[#h][2]
          if avg > 0 and now_ <= avg * .75 then
            local gain = math.floor(avg * CUT - now_)
            if gain >= minGain then out.usual[#out.usual + 1] = { id = id, price = now_, avg = math.floor(avg), gain = gain, pct = (1 - now_ / avg) * 100 } end
          end
        end
      end
    end
  end
  if get("sell") then
    A.EachBagSlot(function(_, _, it)
      local id = tonumber(it.id) or tonumber(tostring(it.link):match("item:(%d+)")); if not id then return end
      local ah = all[id]; if not ah then return end
      local info = A.ItemInfo(id); local vs = info and info.sell or 0
      local net = math.floor(ah * CUT)
      if net > vs and (net - vs) * (it.count or 1) >= minGain and not it.noValue and info and info.bind ~= "pickup" then
        local e = out.sellBy and out.sellBy[id]
        out.sellBy = out.sellBy or {}
        if e then e.count = e.count + (it.count or 1) else
          e = { id = id, count = it.count or 1, ah = ah, net = net, vs = vs }; out.sellBy[id] = e; out.sell[#out.sell + 1] = e end
      end
    end)
  end
  table.sort(out.vendor, function(a, b) return a.gain > b.gain end)
  table.sort(out.usual, function(a, b) return a.gain > b.gain end)
  table.sort(out.sell, function(a, b) return (a.net - a.vs) * a.count > (b.net - b.vs) * b.count end)
  return out
end

local function ago()
  local pr = P(); local st = AzerothMentor5DB.m and AzerothMentor5DB.m.ahScan
  if not (st and (st.t or 0) > 0) then return nil end
  return pr.AgeText(_G.time() - st.t), pr.Stale(_G.time() - st.t)
end

function AD.Rows()
  local rows = {}
  local pr = P()
  local age, stale = nil, false
  if pr and pr.AgeText then age, stale = ago() end
  if not age then
    rows[1] = { a = "Scan the Auction House once, then come back.", dim = true, tip = { "Auction House advisor", "Open the Auction House and press Mentor scan (or use the Mentor tab). The advisor works from those scans. It never buys or sells for you." } }
    return rows
  end
  local f = AD.Find()
  local budget = get("budget")
  rows[#rows + 1] = { head = true, a = "Last scan " .. age .. (stale and " (old: scan again for real prices)" or "") }
  local function add(title, list, max, mk)
    if #list == 0 then return end
    rows[#rows + 1] = { head = true, a = title }
    for i = 1, math.min(max, #list) do rows[#rows + 1] = mk(list[i]) end
  end
  add("Buy to vendor (sure profit)", f.vendor, 8, function(e)
    local info = A.ItemInfo(e.id)
    return row(e.id, info, nil, "|cff60d060+" .. money(e.gain) .. "|r  |cffa8adb8buy " .. money(e.price) .. ", vendor pays " .. money(e.sell) .. "|r",
      { nameOf(e.id, info), "Listed for less than a vendor pays. Buy it, sell it to any vendor. Check the listing first: someone may have just bought it." })
  end)
  add("Below its usual price", f.usual, 8, function(e)
    local info = A.ItemInfo(e.id)
    return row(e.id, info, nil, "|cff60d060+" .. money(e.gain) .. "|r  |cffa8adb8now " .. money(e.price) .. ", usually " .. money(e.avg) .. " (" .. math.floor(e.pct) .. "% less)|r",
      { nameOf(e.id, info), "Cheaper than in your earlier scans. The profit assumes you relist at the usual price (after the 5% cut). Prices can stay low, so it is a guess, not a promise." })
  end)
  add("Sell now (worth more at the Auction House)", f.sell, 8, function(e)
    local info = A.ItemInfo(e.id)
    local h = info and info.name and AD.History(info.name)
    local note = ""
    if h and h.sold > 0 then note = "  |cff60d060sold " .. h.sold .. " before|r"
    elseif h and h.expired > 0 then note = "  |cffff9040expired " .. h.expired .. "x before|r" end
    local post, pnote
    if get("postat") then post, pnote = AD.PostAt(e.ah, e.vs, h) end
    return row(e.id, info, nil, "|cff60d060+" .. money((e.net - e.vs) * e.count) .. "|r  |cffa8adb8" .. e.count .. " x, lowest " .. money(e.ah) .. ", vendor " .. money(e.vs) .. "|r" .. (post and ("  |cff66b3ffpost at " .. money(post) .. "|r") or "") .. note,
      { nameOf(e.id, info), "You carry " .. e.count .. ". After the 5% cut the Auction House beats the vendor.", post and ("Post at " .. money(post) .. " each: just under the lowest listing" .. (pnote and (" (" .. pnote .. ")") or "") .. ".") or "Undercut the lowest listing a little to sell.", h and ("Your history: sold " .. h.sold .. ", earned " .. money(h.net) .. ", expired " .. h.expired .. ".") or "No history for this item yet." })
  end)
  if get("history") then
    local r = AD.Results()
    if r.sold > 0 or r.bought > 0 or r.expired > 0 then
      rows[#rows + 1] = { head = true, a = "Your results" }
      rows[#rows + 1] = { a = ("Sold %d, earned %s after cuts"):format(r.sold, money(r.net)), b = ("bought %d for %s, %d expired"):format(r.bought, money(r.spent), r.expired),
        tip = { "Your results", "Read from the invoices and expiry mails in your mailbox, once each, when you open it. Items that expired are worth pricing lower or skipping." } }
      for i = 1, math.min(5, #r.top) do
        local e = r.top[i]
        rows[#rows + 1] = { a = e.name, b = "|cff60d060" .. money(e.net) .. "|r  |cffa8adb8" .. e.sold .. " sold, " .. money(e.each) .. " each" .. (e.expired > 0 and (", " .. e.expired .. " expired") or "") .. "|r",
          tip = { e.name, "Your best sellers by what you kept after the Auction House cut." } }
      end
    end
  end
  if get("craft") and ns.Profit and ns.Profit.List then
    local list = ns.Profit.List()
    local top = {}
    for _, e in ipairs(list) do if e.profit > 0 and #top < 5 then top[#top + 1] = e end end
    if #top > 0 then
      rows[#rows + 1] = { head = true, a = "Craft to sell" }
      for _, e in ipairs(top) do
        rows[#rows + 1] = { icon = e.icon, a = (QCOL[e.quality] or "") .. e.name .. "|r", b = "|cff60d060+" .. money(e.profit) .. "|r  |cffa8adb8sells " .. money(e.value) .. ", mats " .. money(e.cost) .. "|r", link = "item:" .. e.it,
          tip = { e.name, "From your recipes (Craft profit has the full list and the materials)." } }
      end
    end
  end
  if #rows == 1 then rows[#rows + 1] = { a = "Nothing stands out right now. Scan again later, or raise the most-per-item limit.", dim = true, tip = { "Auction House advisor", "Settings > most per item and smallest gain change what counts." } } end
  if f.more then rows[#rows + 1] = { a = "Still checking vendor prices... open the page again.", dim = true, tip = { "Auction House advisor", "Vendor prices are looked up in small batches so the game never stalls." } } end
  return rows
end
ns.PageRows = ns.PageRows or {}
ns.PageRows.ahadvisor = AD.Rows
function AD.Report()
  local out = {}
  for _, r in ipairs(AD.Rows()) do out[#out + 1] = (r.a or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "") .. "  " .. ((r.b or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
  return table.concat(out, "\n")
end
function AD.Preview()
  ns.Preview.Show("ahadvisor", "Auction House advisor preview", function(p)
    p:Box(0, 0, 380, 64, .09, .09, .12, .96)
    p:Text(8, 6, "Buy to vendor", 1, .82, 0, 170)
    p:Text(8, 24, "Linen Cloth", 1, 1, 1, 170); p:Text(190, 24, "+ 4s   buy 8s, vendor 12s", .4, .9, .4, 186)
    p:Text(8, 42, "Sell now: Mageweave Bolt", 1, 1, 1, 170); p:Text(190, 42, "+ 1g 10s", .4, .9, .4, 186)
  end)
end
S.Define("ahadvisor", {
  { key = "vendor", default = true, kind = "check", label = "Buy to vendor", tip = "Items listed for less than a vendor pays: a small but near-certain profit.", preview = true },
  { key = "usual", default = true, kind = "check", label = "Below usual", tip = "Items listed well under their price in your earlier scans (needs 3 or more scans).", preview = true },
  { key = "sell", default = true, kind = "check", label = "Sell now", tip = "Items in your bags that sell for more at the Auction House than to a vendor (soulbound items are skipped).", preview = true },
  { key = "craft", default = true, kind = "check", label = "Craft to sell", tip = "Your best recipes from Craft profit.", preview = true },
  { key = "history", default = true, kind = "check", label = "Sales history", tip = "Remember what you sold, bought and let expire, read from your Auction House mails when you open the mailbox. Shows your results and marks items that sold or expired before.", preview = true },
  { key = "postat", default = true, kind = "check", label = "Post at", tip = "Show a price to list each Sell now item for: just under the lowest listing, lower if it expired on you before, never below what a vendor would pay.", preview = true },
  { key = "undercut", default = "p1", kind = "choice", label = "Undercut", tip = "How far under the lowest listing the Post at price goes.", choices = { { "c1", "1c" }, { "p1", "1%" }, { "p5", "5%" } }, preview = true },
  { key = "budget", default = "g10", kind = "choice", label = "Most per item", tip = "Ignore items that cost more than this to buy. Start small and grow it as your gold grows.", choices = { { "g1", "1g" }, { "g10", "10g" }, { "g100", "100g" }, { "any", "Any" } }, preview = true },
  { key = "min", default = "s10", kind = "choice", label = "Smallest gain", tip = "Hide deals that earn less than this.", choices = { { "any", "Any" }, { "s10", "10s" }, { "g1", "1g" } }, preview = true },
})
ns.Mark("Extras/AHAdvisor")

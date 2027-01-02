-- MailInbox: Mentor's own inbox in place of the game's. One row per letter (picture, sender, subject, days left, gold), filters, search, sort, a read pane, and
-- take / return / delete finished. The game's mailbox is only made invisible and moved under this window, so every mail call keeps working; it comes back on its Send tab
-- and when the setting is off. Nothing is sent, taken or deleted until you press something. Events: none of its own (Mail.lua repaints it).
local ns = AzerothMentor5NS
local MI = {}
ns.MailInbox = MI
local S, A, W = ns.Settings, ns.Api, ns.Window
local I = "Interface\\Icons\\"
local ROWS, RH = 12, 25
local win, open
local view = { filter = "all", sort = "kind", query = "", rev = false, off = 0, sel = {}, read = nil, showDone = false, arm = nil }
local FILTERS = {
  { "all", "All", function() return true end, "Every letter." },
  { "sold", "Sold", function(L) return L.kind == "sold" end, "Auction House sales." },
  { "won", "Bought", function(L) return L.kind == "won" end, "Auctions you won." },
  { "returned", "Expired", function(L) return L.kind == "returned" end, "Returned and expired auctions." },
  { "gold", "Gold", function(L) return L.money > 0 end, "Letters with gold." },
  { "items", "Items", function(L) return #L.items > 0 end, "Letters with items." },
  { "reag", "Reagents", function(L) for _, it in ipairs(L.items) do if ns.Mail.ItemKind and ns.Mail.ItemKind(it.link) == "reag" then return true end end return false end, "Letters with trade goods and profession materials: cloth (wool, linen), ore, herbs, leather, fish, parts, reagents." },
  { "upgrade", "Upgrades", function(L) return L.kind == "upgrade" end, "Items better than what you wear." },
}
local SORTNAME = { kind = "Type", days = "Time left", gold = "Gold", sender = "Sender" }
local function say(t) if ns.Say then ns.Say(t) end end
local function mf() return _G.MailFrame end
function MI.On() return ns.Modules.IsOn("mail") and S.Get("mail", "replace") ~= false end
local function mny(c)      -- gold, silver and copper with the game's coin pictures; a part that is zero is left out
  c = math.floor(tonumber(c) or 0)
  local g, sv, k = math.floor(c / 10000), math.floor(c / 100) % 100, c % 100
  local t = {}
  if g > 0 then t[#t + 1] = g .. "|TInterface\\MoneyFrame\\UI-GoldIcon:0:0:2:0|t" end
  if sv > 0 then t[#t + 1] = sv .. "|TInterface\\MoneyFrame\\UI-SilverIcon:0:0:2:0|t" end
  if k > 0 or #t == 0 then t[#t + 1] = k .. "|TInterface\\MoneyFrame\\UI-CopperIcon:0:0:2:0|t" end
  return table.concat(t, " ")
end
local function filterFn(k) for _, f in ipairs(FILTERS) do if f[1] == k then return f[3] end end return FILTERS[1][3] end
local function matches(L, q)
  if q == "" then return true end
  local hay = (L.sender .. " " .. L.subject .. " " .. ns.Mail.KIND[L.kind][1]):lower()
  for _, it in ipairs(L.items) do hay = hay .. " " .. it.name:lower() end
  for w in q:gmatch("%S+") do if not hay:find(w, 1, true) then return false end end
  return true
end
function MI.View()
  local out, ff, q = {}, filterFn(view.filter), (view.query or ""):lower()
  for _, L in ipairs(ns.Mail.Read()) do if ff(L) and matches(L, q) and (view.showDone or not L.done or q ~= "") then out[#out + 1] = L end end
  local s, K = view.sort, ns.Mail.KIND
  table.sort(out, function(a, b)
    if a.done ~= b.done then return not a.done end
    if s == "days" then if a.days ~= b.days then return a.days < b.days end
    elseif s == "gold" then if a.money ~= b.money then return a.money > b.money end
    elseif s == "sender" then if a.sender ~= b.sender then return a.sender:lower() < b.sender:lower() end
    else local x, y = K[a.kind][3], K[b.kind][3]; if x ~= y then return x < y end; if a.days ~= b.days then return a.days < b.days end end
    return a.i < b.i
  end)
  if view.rev then
    local live, fin = {}, {}
    for _, L in ipairs(out) do if L.done then fin[#fin + 1] = L else live[#live + 1] = L end end
    for i = 1, math.floor(#live / 2) do live[i], live[#live - i + 1] = live[#live - i + 1], live[i] end
    out = live; for _, L in ipairs(fin) do out[#out + 1] = L end
  end
  return out
end
-- ---------- taking the game's frame out of the way, and giving it back ----------
local function giveBack()
  local m = mf(); if not (m and m.am5Taken) then return end
  m.am5Taken = nil; pcall(m.SetAlpha, m, 1)
  if _G.UpdateUIPanelPositions then pcall(_G.UpdateUIPanelPositions, m) end    -- back to the game's own place
end
local function takeOver()
  local m = mf(); if not (m and win and MI.On()) then return end
  m.am5Taken = true; pcall(m.SetAlpha, m, 0)
  pcall(function() m:ClearAllPoints(); m:SetPoint("TOPLEFT", win, "TOPLEFT", 0, 0); m:SetFrameStrata("MEDIUM") end)   -- invisible, under this window, so it never blocks clicks elsewhere
end
local releasing
function MI.Release() releasing = true; giveBack(); if win then win:Hide() end; releasing = nil end
function MI.Close() open = nil; view.sel, view.read, view.arm = {}, nil, nil; giveBack(); if win then win:Hide() end end
function MI.Open()
  if not MI.On() then return end
  MI.Sweep(); open = true; MI.Build(); view.tab = "inbox"; win:Show(); takeOver(); MI.Paint()
end
local hooked
function MI.Hook()
  if hooked then return end
  local t1, t2 = _G.MailFrameTab1, _G.MailFrameTab2
  if not (t1 and t2 and t1.HookScript) then return end
  hooked = true
  t1:HookScript("OnClick", function() if open and MI.On() then MI.Tab("inbox") end end)
  t2:HookScript("OnClick", function() if open and MI.On() then MI.Tab("send") end end)
  if mf() and mf().HookScript then mf():HookScript("OnHide", function() MI.Close() end) end
end
-- ---------- actions ----------
local function readOne(L)
  local body = _G.GetInboxText and A.Safe(_G.GetInboxText, L.i)
  view.read = { key = L.key, from = L.sender, subject = L.subject, text = type(body) == "string" and body or "" }
  MI.Paint()
end
local function takeOne(L) ns.Mail.TakeAll(function(x) return x.key == L.key end); MI.Paint() end
local function returnOne(L)
  if A.InCombat() or not _G.ReturnInboxItem then return end
  if L.cod > 0 or (L.money == 0 and #L.items == 0) then say("Nothing to return."); return end
  pcall(_G.ReturnInboxItem, L.i); say("Returned to " .. L.sender .. ".")
  ns.Sched.After(0.5, MI.Paint)
end
local function nSel() local n = 0; for _ in pairs(view.sel) do n = n + 1 end return n end
local function takeShown()
  if ns.Mail.Running() then return ns.Mail.TakeAll() end
  local keep = {}
  if nSel() > 0 then keep = view.sel else for _, L in ipairs(MI.View()) do keep[L.key] = true end end
  ns.Mail.TakeAll(function(L) return keep[L.key] end)
end
local function quick(kind)
  local mine, all = {}, true
  for _, L in ipairs(ns.Mail.Read()) do if L.kind == kind and (L.money > 0 or #L.items > 0) and L.cod == 0 then mine[#mine + 1] = L; if not view.sel[L.key] then all = false end end end
  if #mine == 0 then say("Nothing like that in the mailbox."); return end
  for _, L in ipairs(mine) do view.sel[L.key] = (not all) or nil end
  MI.Paint()
end
local function deleteDone()
  local n = 0; for _, L in ipairs(ns.Mail.Read()) do if L.done then n = n + 1 end end
  if n == 0 then say("No finished letters."); return end
  if not view.arm then view.arm = true; MI.Paint(); ns.Sched.After(4, function() view.arm = nil; MI.Paint() end); return end
  view.arm = nil
  local left = 80
  local function nextOne()
    left = left - 1
    if left <= 0 or A.InCombat() or not (mf() and mf():IsShown()) then return MI.Paint() end
    for _, L in ipairs(ns.Mail.Read()) do
      if L.done and _G.DeleteInboxItem then pcall(_G.DeleteInboxItem, L.i); return ns.Sched.After(0.45, nextOne) end
    end
    say("Mail: finished letters deleted."); MI.Paint()
  end
  nextOne()
end
local function qColour(it)   -- the item's quality colour: { r, g, b }, or nil when unknown
  local q = it.q
  if not q and it.link then local info = A.ItemInfo(it.link); q = info and info.quality end
  local c = q and _G.ITEM_QUALITY_COLORS and _G.ITEM_QUALITY_COLORS[q]
  if c and type(c.r) == "number" then return c.r, c.g, c.b end
end
local pick
-- a tooltip for a letter row sits inside the mail window's own list, just under the row (above it for the lower rows), so it never covers the opened letter's contents beside the window or the letter text below the list
local function tipAway(s)
  local ok = pcall(function()
    local inset = s:GetParent()
    local top, ih = inset and inset:GetTop(), inset and inset:GetHeight()
    local y = s:GetTop()
    GameTooltip:SetOwner(s, "ANCHOR_NONE"); GameTooltip:ClearAllPoints()
    if top and ih and y and (top - y) > ih * 0.5 then GameTooltip:SetPoint("BOTTOMLEFT", s, "TOPLEFT", 40, 2)
    else GameTooltip:SetPoint("TOPLEFT", s, "BOTTOMLEFT", 40, -2) end
  end)
  if not ok then GameTooltip:SetOwner(s, "ANCHOR_RIGHT") end
end
local function rowTip(s)
  local L = s.L; if not (GameTooltip and L) then return end
  local k = ns.Mail.KIND[L.kind]
  tipAway(s); GameTooltip:SetText(L.subject ~= "" and L.subject or "Letter", 1, .82, 0)
  GameTooltip:AddLine("From " .. L.sender, .8, .8, .85)
  GameTooltip:AddLine(k[1] .. (L.kind == "upgrade" and ": one of the items is better than what you wear." or ""), .7, .75, .85)
  if L.money > 0 then GameTooltip:AddLine("Gold: " .. mny(L.money), 1, .82, .2) end
  for _, it in ipairs(L.items) do local cr, cg, cb = qColour(it); GameTooltip:AddLine(it.count .. "x " .. it.name, cr or .9, cg or .9, cb or .95) end
  GameTooltip:AddLine(("%s left before it goes back or is deleted."):format(L.days >= 1 and (math.floor(L.days) .. " day" .. (math.floor(L.days) == 1 and "" or "s")) or "Less than a day"), .6, .62, .68, true)
  GameTooltip:AddLine(S.Get("mail", "clickTake") == false and "Click: select and read. Click the picture: take it. Right-click: return to sender." or "Click: open the letter and see its attachments. Right-click: collect everything in it. Shift-click: select. Ctrl-click: read only.", .45, .8, 1, true)
  GameTooltip:Show()
end
-- ---------- the opened letter (click a letter) ----------
-- Every attachment on its own line with a Take button, the gold with its own button, Return to sender, and Take all. Cash on delivery letters only show what
-- is asked: nothing is paid from here.
local PICKMAX = 12
local swept
function MI.Sweep() if swept then return end swept = true; local ui = AzerothMentor5DB and AzerothMentor5DB.ui      -- and those leftovers go (only names with a | in them: sender|subject|days; no window has one)
  if type(ui) == "table" then for k in pairs(ui) do if type(k) == "string" and k:match("|.*|%-?%d+%.%d%d$") then ui[k] = nil end end end
end
local pickPlace   -- defined below the paint code
local function pickFind()
  if not pick then return nil end
  for _, x in ipairs(ns.Mail.Read()) do if x.key == pick.letter then return x end end
end
local function pickPaint()
  local f = pick; if not (f and f:IsShown()) then return end
  local L = pickFind()
  if not L or (L.money == 0 and #L.items == 0) then f.head:SetText("Nothing left in this letter."); for _, r in ipairs(f.rows) do r:Hide() end; f.gold:Hide(); f.take:Hide(); f.ret:Hide(); f.fullH = 90; f:Apply(); pickPlace(); return end
  f.head:SetText(("From %s%s"):format(L.sender, L.subject ~= "" and ("  -  " .. L.subject) or ""))
  local cod = L.cod > 0
  local y = 28
  for i = 1, PICKMAX do
    local r, it = f.rows[i], L.items[i]
    if it then
      r:ClearAllPoints(); r:SetPoint("TOPLEFT", 0, -y); y = y + 24
      r.tex:SetTexture(it.tex); r.n:SetText(it.count > 1 and it.count or ""); r.txt:SetText(it.name)
      local cr, cg, cb = qColour(it)
      if cr then r.txt:SetTextColor(cr, cg, cb); r.edge:SetColorTexture(cr, cg, cb, 1) else r.txt:SetTextColor(1, 1, 1); r.edge:SetColorTexture(0, 0, 0, 1) end
      r.it, r.L = it, L; r.btn:SetShown(not cod); r:Show()
    else r:Hide() end
  end
  if L.money > 0 and not cod then f.gold:ClearAllPoints(); f.gold:SetPoint("TOPLEFT", 0, -y); y = y + 26; f.gold.t:SetText("Gold: " .. mny(L.money)); f.gold.L = L; f.gold:Show() else f.gold:Hide() end
  if cod then f.head:SetText(f.head:GetText() .. "  (cash on delivery: " .. mny(L.cod) .. ")") end
  f.take:ClearAllPoints(); f.take:SetPoint("TOPLEFT", 0, -(y + 4)); f.take:SetShown(not cod)
  f.ret:ClearAllPoints(); f.ret:SetPoint("LEFT", f.take, "RIGHT", 6, 0); f.ret:SetShown(not cod)
  f.fullH = y + 4 + 26 + 40; f:Apply(); pickPlace()
end
local FLIP = { ["right-down"] = "left-down", ["left-down"] = "right-down", ["right-up"] = "left-up", ["left-up"] = "right-up", below = "above", above = "below" }
local placing
-- put the contents window where the setting says, next to the mailbox window. Plain screen coordinates worked out here (no anchor to the mailbox window,
-- so the two windows never depend on each other); the other side when it would run off the screen, and squeezed onto the screen when neither fits.
function pickPlace()
  if placing then return end
  local f = pick; if not (f and f:IsShown() and win and win:IsShown()) then return end
  local mode = S.Get("mail", "pickAt") or "right-down"
  if not FLIP[mode] then return end
  placing = true
  local ok = pcall(function()
    local u = _G.UIParent; local sw, sh = u:GetWidth(), u:GetHeight()
    local ws, fs = win:GetScale(), f:GetScale()
    local l, b, w, h = win:GetLeft(), win:GetBottom(), win:GetWidth(), win:GetHeight()
    local pw, ph = f:GetWidth(), f:GetHeight()
    if type(l) ~= "number" or type(b) ~= "number" or type(sw) ~= "number" or type(pw) ~= "number" or type(ph) ~= "number" then return end
    ws, fs = type(ws) == "number" and ws or 1, type(fs) == "number" and fs or 1
    l, b, w, h = l * ws, b * ws, w * ws, h * ws; pw, ph = pw * fs, ph * fs
    local t = b + h
    local function spot(m)   -- left and top of the contents window for a mode
      if m == "right-down" then return l + w + 4, t elseif m == "right-up" then return l + w + 4, b + ph
      elseif m == "left-down" then return l - pw - 4, t elseif m == "left-up" then return l - pw - 4, b + ph
      elseif m == "below" then return l, b - 4 else return l, t + 4 + ph end
    end
    local function fits(x, y) return x >= 0 and y <= sh and x + pw <= sw and y - ph >= 0 end
    local x, y = spot(mode)
    if not fits(x, y) then local x2, y2 = spot(FLIP[mode]); if fits(x2, y2) then x, y = x2, y2 end end
    x = math.max(0, math.min(x, sw - pw)); y = math.max(ph, math.min(y, sh))
    f:ClearAllPoints(); f:SetPoint("TOPLEFT", u, "BOTTOMLEFT", x / fs, y / fs)
  end)
  placing = nil
  return ok
end
local function pickAfter() ns.Sched.After(.5, function() pickPaint(); MI.Paint() end) end
if S.OnChange then S.OnChange("mail", "mailpick", function() pickPlace() end) end
local function pickOpen(L)
  if not pick then
    local f = W.New({ key = "mailpick", title = "Letter contents", w = 330, h = 120 }); pick = f
    f.head = W.text(f.body, "GameFontNormalSmall", "accent"); f.head:SetPoint("TOPLEFT", 0, 0); f.head:SetWidth(310); f.head:SetJustifyH("LEFT"); f.head:SetWordWrap(false)
    f.rows = {}
    for i = 1, PICKMAX do
      local r = CreateFrame("Frame", nil, f.body); r:SetSize(310, 22)
      r.edge = W.fill(r, "BACKGROUND", { 0, 0, 0 }); r.edge:SetPoint("TOPLEFT", 0, 0); r.edge:SetSize(20, 20)
      r.tex = r:CreateTexture(nil, "ARTWORK"); r.tex:SetPoint("TOPLEFT", 1, -1); r.tex:SetSize(18, 18); r.tex:SetTexCoord(.07, .93, .07, .93)
      r.n = r:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall"); r.n:SetPoint("BOTTOMRIGHT", r.tex, "BOTTOMRIGHT", 0, 1)
      r.txt = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); r.txt:SetPoint("LEFT", 26, 0); r.txt:SetWidth(210); r.txt:SetJustifyH("LEFT"); r.txt:SetWordWrap(false)
      r.btn = W.Button(r, "Take", function()
        if A.InCombat() then say("Mail cannot be taken in combat."); return end
        local x = pickFind(); if x and r.it and _G.TakeInboxItem then pcall(_G.TakeInboxItem, x.i, r.it.a); pickAfter() end
      end, 52, 20); r.btn:SetPoint("RIGHT", 0, 0)
      r:EnableMouse(true)
      r:SetScript("OnEnter", function(s) if GameTooltip and s.L and s.it and _G.GetInboxItem then GameTooltip:SetOwner(s, "ANCHOR_RIGHT"); local ok = pcall(GameTooltip.SetInboxItem, GameTooltip, s.L.i, s.it.a); if ok then GameTooltip:Show() end end end)
      r:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
      f.rows[i] = r
    end
    f.gold = CreateFrame("Frame", nil, f.body); f.gold:SetSize(310, 22)
    f.gold.t = f.gold:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); f.gold.t:SetPoint("LEFT", 4, 0)
    f.gold.btn = W.Button(f.gold, "Take", function()
      if A.InCombat() then say("Mail cannot be taken in combat."); return end
      local x = pickFind(); if x and _G.TakeInboxMoney then pcall(_G.TakeInboxMoney, x.i); pickAfter() end
    end, 52, 20); f.gold.btn:SetPoint("RIGHT", 0, 0)
    f.take = W.Button(f.body, "Take all", function() local x = pickFind(); if x then takeOne(x); pickAfter() end end, 90, 22)
    f.ret = W.Button(f.body, "Return to sender", function() local x = pickFind(); if x then returnOne(x); pickAfter() end end, 120, 22)
    W.Tip(f.take, "Take all", "Takes the gold and every item in this letter (keeps your bag-slot reserve free).")
    W.Tip(f.ret, "Return to sender", "Sends the letter back with its items and gold. Not for cash on delivery.")
  end
  pick.letter = L.key      -- 5.0.832: this was pick.key, the name the window saves its place under: every letter you opened left a "window" of its own in the saved settings
  pick:Show(); pick:Raise(); pickPaint()
end

-- ---------- the window ----------
local WIDTH = 520
local LISTTOP = 60
local function classHex(name)
  local d = AzerothMentor5DB and AzerothMentor5DB.alts
  local n = (name or ""):lower():gsub("%-.*$", "")
  if type(d) == "table" then
    for _, r in pairs(d) do
      if type(r) == "table" and r.name and r.name:lower() == n and r.classKey then
        local c = _G.RAID_CLASS_COLORS and _G.RAID_CLASS_COLORS[r.classKey]
        if c then return ("|cff%02x%02x%02x"):format(math.floor(c.r * 255), math.floor(c.g * 255), math.floor(c.b * 255)) end
      end
    end
  end
  return "|cffb4b8ff"
end
-- your other characters (Mentor's own list, plus Polestar's when it is installed), newest first: { name, classKey, seen }
local function myName() local n = A.Str(A.Safe(_G.UnitName, "player")); return n end
function MI.Chars()
  local out, seen, me = {}, {}, (A.FullName("player") or ""):lower()
  local function add(name, class, at) if type(name) ~= "string" or name == "" then return end local k = name:lower():gsub("%-.*$", ""); if k == me or seen[k] then return end seen[k] = true; out[#out + 1] = { name = name, classKey = class, seen = tonumber(at) or 0 } end
  local pdb = _G.PolestarDB; local pc = type(pdb) == "table" and type(pdb.alts) == "table" and pdb.alts.chars
  if type(pc) == "table" then for _, e in pairs(pc) do if type(e) == "table" then add(e.name, e.class, e.seen) end end end
  local d = AzerothMentor5DB and AzerothMentor5DB.alts
  if type(d) == "table" then for _, r in pairs(d) do if type(r) == "table" then add(r.name, r.classKey, r.seen) end end end
  table.sort(out, function(a, b) return a.seen > b.seen end)
  return out
end
-- who you can type: your characters, recent recipients, friends, guild
local function recipients()
  local out, seen = {}, {}
  local function add(n) if type(n) ~= "string" or n == "" or seen[n:lower()] or (_G.issecretvalue and _G.issecretvalue(n)) then return end seen[n:lower()] = true; out[#out + 1] = n end
  for _, r in ipairs(MI.Chars()) do add(r.name) end
  for _, n in ipairs(ns.Mail.Recent()) do add(n) end
  local FL = _G.C_FriendList
  local nf = tonumber(FL and FL.GetNumFriends and A.Safe(FL.GetNumFriends)) or 0
  for i = 1, math.min(nf, 100) do local info = FL.GetFriendInfoByIndex and A.Safe(FL.GetFriendInfoByIndex, i); if type(info) == "table" then add(info.name) end end
  if A.Yes(_G.IsInGuild) then
    local ng = tonumber(A.Safe(_G.GetNumGuildMembers)) or 0
    for i = 1, math.min(ng, 200) do local nm = A.Safe(_G.GetGuildRosterInfo, i); if type(nm) == "string" then add((nm:gsub("%-.*$", ""))) end end
  end
  return out
end
local FICON = { all = "INV_Letter_15", sold = "INV_Misc_Coin_01", won = "INV_Misc_Bag_10", returned = "INV_Misc_PocketWatch_01", gold = "INV_Misc_Coin_02", items = "INV_Box_01", reag = "INV_Fabric_Linen_01", upgrade = "INV_Sword_04" }
local KINDS = { { "cons", "Consumables", "Consumables", "Potions, food, flasks, bandages, scrolls." }, { "reag", "Reagents", "Reagents", "Trade goods and profession reagents: cloth, ore, herbs, leather, fish, parts." }, { "gear", "Gear", "Gear", "Weapons and armor." }, { "other", "Other", "Other", "Gems, recipes, quest items and everything else." } }
function MI.Build()
  if win then return end
  local f = W.New({ key = "mailbox", title = "Mentor Mail", w = WIDTH, h = LISTTOP + ROWS * RH + 250 })
  f.body:ClearAllPoints(); f.body:SetPoint("TOPLEFT", 8, -32); f.body:SetPoint("BOTTOMRIGHT", -8, 8)
  local bw = WIDTH - 16
  if ns.MailSaved and ns.MailSaved.AddIcon then ns.MailSaved.AddIcon(f) end   -- Auto-add icon in the title bar
  -- Mail | Send tabs
  f.tabs = {}
  for i, t in ipairs({ { "inbox", "Mail" }, { "send", "Send" }, { "hist", "History" }, { "chars", "Characters" }, { "items", "Items" } }) do
    local b = W.Button(f.body, t[2], function()
      if t[1] == "items" then if ns.MailItems then ns.MailItems.Show() end
      elseif t[1] == "send" then if _G.MailFrameTab2 then pcall(MailFrameTab2.Click, MailFrameTab2) end MI.Tab("send")
      else if _G.MailFrameTab1 then pcall(MailFrameTab1.Click, MailFrameTab1) end MI.Tab(t[1]) end
    end, (bw - 12) / 5 - 2, 26)
    b.key = t[1]; b:SetPoint("TOPLEFT", (i - 1) * ((bw - 12) / 5 + 2), 0)
    b.ul = W.fill(b, "OVERLAY", "accent"); b.ul:SetPoint("BOTTOMLEFT"); b.ul:SetPoint("BOTTOMRIGHT"); b.ul:SetHeight(3); b.ul:SetAlpha(0)
    f.tabs[i] = b
  end
  local g = CreateFrame("Frame", nil, f.body); g:SetPoint("TOPLEFT", 0, -28); g:SetPoint("BOTTOMRIGHT", 0, 0); f.inb = g
  -- filter row: one icon per filter, the search box, and the sort button
  f.filterBtns = {}
  local x = 0
  for i, fl in ipairs(FILTERS) do
    local w = (i == 1) and 96 or 26
    local b = W.Button(g, (i == 1) and "Inbox" or "", function() view.filter = fl[1]; view.off = 0; MI.Paint() end, w, 24); b.key = fl[1]; f.filterBtns[i] = b
    b:SetPoint("TOPLEFT", x, 0); x = x + w + 3
    b.ic = b:CreateTexture(nil, "ARTWORK"); b.ic:SetSize(16, 16); b.ic:SetTexture(I .. FICON[fl[1]]); b.ic:SetTexCoord(.07, .93, .07, .93)
    if i == 1 then b.ic:SetPoint("LEFT", 6, 0); b.text:ClearAllPoints(); b.text:SetPoint("LEFT", b.ic, "RIGHT", 5, 0) else b.ic:SetPoint("CENTER") end
    W.Tip(b, fl[2], fl[4], "ANCHOR_BOTTOM")
  end
  f.sort = W.Button(g, "", function()
    if IsShiftKeyDown and IsShiftKeyDown() then view.rev = not view.rev
    else local order = { "kind", "days", "gold", "sender" }; local n = 1; for i, k in ipairs(order) do if k == view.sort then n = i end end; view.sort = order[n % #order + 1]; view.rev = false end
    view.off = 0; MI.Paint()
  end, 26, 24); f.sort:SetPoint("TOPRIGHT", 0, 0)
  f.sort.ic = f.sort:CreateTexture(nil, "ARTWORK"); f.sort.ic:SetSize(16, 16); f.sort.ic:SetPoint("CENTER"); f.sort.ic:SetTexture(I .. "INV_Scroll_03"); f.sort.ic:SetTexCoord(.07, .93, .07, .93)
  f.sort.tipText = "Click to change what the list is sorted by. Shift-click reverses it."
  f.sort:SetScript("OnEnter", function(s) s.hot = true; s.paint(s, true); if GameTooltip then GameTooltip:SetOwner(s, "ANCHOR_BOTTOM"); GameTooltip:SetText("Sort: " .. SORTNAME[view.sort] .. (view.rev and " (reversed)" or ""), 1, .82, 0); GameTooltip:AddLine(s.tipText, .8, .8, .85, true); GameTooltip:Show() end end)
  f.sort:SetScript("OnLeave", function(s) s.hot = nil; s.paint(s, false); if GameTooltip then GameTooltip:Hide() end end)
  f.searchBg = W.fill(g, "BACKGROUND", "inset"); f.searchBg:SetPoint("TOPLEFT", x, 0); f.searchBg:SetPoint("TOPRIGHT", -29, 0); f.searchBg:SetHeight(24)
  f.search = CreateFrame("EditBox", nil, g); f.search:SetPoint("TOPLEFT", x + 6, 0); f.search:SetPoint("TOPRIGHT", -35, 0); f.search:SetHeight(24)
  f.search:SetFontObject("GameFontHighlightSmall"); f.search:SetAutoFocus(false); f.search:SetMaxLetters(40)
  f.hint = W.text(f.search, "GameFontDisableSmall", "dim"); f.hint:SetPoint("LEFT", 0, 0); f.hint:SetText("Search")
  f.search:SetScript("OnTextChanged", function(s) view.query = s:GetText() or ""; view.off = 0; f.hint:SetShown(view.query == ""); MI.Paint() end)
  f.search:SetScript("OnEscapePressed", function(s) s:ClearFocus() end)
  W.Tip(f.search, "Search", "Find letters by sender, item name or words like sold.", "ANCHOR_BOTTOM")
  -- the list in an inset with a slim scroll bar
  local inset = CreateFrame("Frame", nil, g); inset:SetPoint("TOPLEFT", 0, -30); inset:SetSize(bw, ROWS * RH + 2); f.inset = inset
  inset.edge = W.fill(inset, "BACKGROUND", "line"); inset.edge:SetAllPoints()
  inset.bg = W.fill(inset, "BORDER", "inset"); inset.bg:SetPoint("TOPLEFT", 1, -1); inset.bg:SetPoint("BOTTOMRIGHT", -1, 1)
  f.track = W.fill(inset, "ARTWORK", "btn"); f.track:SetPoint("TOPRIGHT", -2, -3); f.track:SetPoint("BOTTOMRIGHT", -2, 3); f.track:SetWidth(5)
  f.thumb = W.fill(inset, "OVERLAY", "dim", .8); f.thumb:SetWidth(5)
  f.rows = {}
  for i = 1, ROWS do
    local r = CreateFrame("Button", nil, inset); r:SetHeight(RH); r:SetPoint("TOPLEFT", 1, -1 - (i - 1) * RH); r:SetPoint("RIGHT", inset, "RIGHT", -10, 0)
    r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    r.bg = W.fill(r, "BACKGROUND", "panel", 0); r.bg:SetAllPoints()
    r.sel = W.fill(r, "BORDER", "accent", 0); r.sel:SetAllPoints()
    r.hl = r:CreateTexture(nil, "HIGHLIGHT"); r.hl:SetAllPoints(); r.hl:SetColorTexture(1, 1, 1, .07)
    r.dot = W.fill(r, "OVERLAY", { .4, .9, .45 }); r.dot:SetSize(5, 5); r.dot:SetPoint("LEFT", 7, 0)
    r.icb = CreateFrame("Button", nil, r); r.icb:SetSize(20, 20); r.icb:SetPoint("LEFT", 16, 0)
    r.icb.edge = W.fill(r.icb, "BACKGROUND", { 0, 0, 0 }); r.icb.edge:SetPoint("TOPLEFT", -1, 1); r.icb.edge:SetPoint("BOTTOMRIGHT", 1, -1)
    r.icb.t = r.icb:CreateTexture(nil, "ARTWORK"); r.icb.t:SetAllPoints(); r.icb.t:SetTexCoord(.07, .93, .07, .93)
    r.icb.n = r.icb:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall"); r.icb.n:SetPoint("BOTTOMLEFT", 0, 1)
    r.icb:SetScript("OnClick", function() if r.L then takeOne(r.L) end end)
    r.icb:SetScript("OnEnter", function(s) local L = r.L; if not (GameTooltip and L) then return end tipAway(r); GameTooltip:SetText(L.subject ~= "" and L.subject or L.sender, 1, .82, 0); for _, it in ipairs(L.items) do GameTooltip:AddLine(it.count .. "x " .. it.name, .9, .9, .95) end if L.money > 0 then GameTooltip:AddLine("Gold: " .. mny(L.money), 1, .82, .2) end GameTooltip:AddLine((L.cod == 0 and (L.money > 0 or #L.items > 0)) and "Click: take everything in this letter." or "Nothing to take.", .45, .8, 1); GameTooltip:Show() end)
    r.icb:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    r.slots = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); r.slots:SetPoint("RIGHT", -4, 0); r.slots:SetWidth(120); r.slots:SetJustifyH("RIGHT"); r.slots:SetWordWrap(false)
    r.d = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); r.d:SetPoint("RIGHT", r.slots, "LEFT", -6, 0); r.d:SetWidth(30); r.d:SetJustifyH("RIGHT")
    r.from = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); r.from:SetPoint("LEFT", 42, 0); r.from:SetWidth(96); r.from:SetJustifyH("LEFT"); r.from:SetWordWrap(false)
    r.sub = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); r.sub:SetPoint("LEFT", r.from, "RIGHT", 6, 0); r.sub:SetPoint("RIGHT", r.d, "LEFT", -6, 0); r.sub:SetJustifyH("LEFT"); r.sub:SetWordWrap(false)
    r:SetScript("OnClick", function(s, b)
      local L = s.L; if not L then return end
      if S.Get("mail", "clickTake") == false then   -- the old way: click selects and reads, right-click returns it
        if b == "RightButton" then returnOne(L); return end
        view.sel[L.key] = (not view.sel[L.key]) or nil; readOne(L); return
      end
      if b == "RightButton" then readOne(L); takeOne(L); return end
      if _G.IsShiftKeyDown and _G.IsShiftKeyDown() then view.sel[L.key] = (not view.sel[L.key]) or nil; MI.Paint(); return end
      if _G.IsControlKeyDown and _G.IsControlKeyDown() then readOne(L); return end
      readOne(L); pickOpen(L)
    end)
    r:SetScript("OnEnter", rowTip); r:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    f.rows[i] = r
  end
  local y = 30 + ROWS * RH + 6
  f.count = W.text(g, "GameFontDisableSmall", "dim"); f.count:SetPoint("TOPLEFT", 2, -(y + 4))
  f.del = W.Button(g, "Delete", function() deleteDone() end, 70, 18); f.del:SetPoint("TOPRIGHT", 0, -y)
  W.Tip(f.del, "Delete finished letters", "Deletes the letters you have read that hold nothing. Click twice to confirm. Letters with gold or items are never deleted.", "ANCHOR_TOP")
  f.done = W.Button(g, "Finished", function() view.showDone = not view.showDone; view.off = 0; MI.Paint() end, 70, 18); f.done:SetPoint("RIGHT", f.del, "LEFT", -4, 0)
  W.Tip(f.done, "Finished mail", "Letters you have read that hold nothing. Click to show or fold them.", "ANCHOR_TOP")
  y = y + 24
  -- the letter being read
  f.rd = CreateFrame("Frame", nil, g); f.rd:SetPoint("TOPLEFT", 0, -y); f.rd:SetSize(bw, 40)
  f.rd.edge = W.fill(f.rd, "BACKGROUND", "line"); f.rd.edge:SetAllPoints(); f.rd.bg = W.fill(f.rd, "BORDER", "inset"); f.rd.bg:SetPoint("TOPLEFT", 1, -1); f.rd.bg:SetPoint("BOTTOMRIGHT", -1, 1)
  f.rdFrom = W.text(f.rd, "GameFontNormalSmall", "accent"); f.rdFrom:SetPoint("TOPLEFT", 6, -5); f.rdFrom:SetWidth(bw - 14); f.rdFrom:SetJustifyH("LEFT"); f.rdFrom:SetWordWrap(false)
  f.rdText = W.text(f.rd, "GameFontHighlightSmall", "text"); f.rdText:SetPoint("TOPLEFT", f.rdFrom, "BOTTOMLEFT", 0, -2); f.rdText:SetWidth(bw - 14); f.rdText:SetHeight(18); f.rdText:SetJustifyH("LEFT"); f.rdText:SetJustifyV("TOP")
  y = y + 46
  -- Waiting / Taken / Sent
  f.earn = CreateFrame("Frame", nil, g); f.earn:SetPoint("TOPLEFT", 0, -y); f.earn:SetSize(bw, 20)
  f.earn.edge = W.fill(f.earn, "BACKGROUND", "line"); f.earn.edge:SetAllPoints(); f.earn.bg = W.fill(f.earn, "BORDER", "inset"); f.earn.bg:SetPoint("TOPLEFT", 1, -1); f.earn.bg:SetPoint("BOTTOMRIGHT", -1, 1)
  f.earn.t = f.earn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); f.earn.t:SetPoint("CENTER")
  y = y + 26
  -- the big button, the by-contents row and the quick-select row
  f.take = W.Button(g, "Collect all", function() takeShown() end, bw, 26); f.take.primary = true; f.take.paint(f.take, nil); f.take:SetPoint("TOPLEFT", 0, -y)
  W.Tip(f.take, "Collect", "Takes the gold and items from the letters shown, or from the letters you selected. Keeps your bag-slot reserve free. Cash on delivery is skipped.", "ANCHOR_TOP")
  y = y + 30
  f.kinds = {}
  local kw = (bw - 12) / 4
  for i, k in ipairs(KINDS) do
    local b = W.Button(g, k[2], function() if ns.Mail.TakeKind then ns.Mail.TakeKind(k[1]) end end, kw, 22); b:SetPoint("TOPLEFT", (i - 1) * (kw + 4), -y); f.kinds[i] = b
    W.Tip(b, "Take all " .. k[3]:lower(), "Takes only the " .. k[3]:lower() .. " from your letters (" .. k[4] .. ") and leaves the gold and the rest in the mailbox.", "ANCHOR_TOP")
  end
  y = y + 26
  f.q = {}
  local qw = (bw - 8) / 3
  for i, q in ipairs({ { "sold", "All sold" }, { "won", "All bought" }, { "returned", "All expired" } }) do
    local b = W.Button(g, q[2], function() quick(q[1]) end, qw, 22); f.q[i] = b; b:SetPoint("TOPLEFT", (i - 1) * (qw + 4), -y)
    W.Tip(b, q[2], "Selects those letters (click again to clear). Then press the Collect button.", "ANCHOR_TOP")
  end
  f.inbH = 32 + 28 + y + 26 + 8
  f.lineTypes = nil
  f:EnableMouseWheel(true); f:SetScript("OnMouseWheel", function(_, d) local n = (view.tab == "hist" or view.tab == "chars") and (view.nList or 0) or #MI.View(); view.off = math.max(0, math.min(math.max(0, n - ROWS), view.off - d * 3)); MI.Paint() end)
  f:SetScript("OnHide", function() if open and not releasing and mf() and mf():IsShown() then pcall(HideUIPanel, mf()) end end)
  -- ---------- History and Characters (the same compact rows) ----------
  local lst = CreateFrame("Frame", nil, f.body); lst:SetPoint("TOPLEFT", 0, -30); lst:SetPoint("BOTTOMRIGHT", 0, 0); lst:Hide(); f.lst = lst
  lst.inset = CreateFrame("Frame", nil, lst); lst.inset:SetPoint("TOPLEFT", 0, 0); lst.inset:SetSize(bw, ROWS * RH + 2)
  lst.inset.edge = W.fill(lst.inset, "BACKGROUND", "line"); lst.inset.edge:SetAllPoints(); lst.inset.bg = W.fill(lst.inset, "BORDER", "inset"); lst.inset.bg:SetPoint("TOPLEFT", 1, -1); lst.inset.bg:SetPoint("BOTTOMRIGHT", -1, 1)
  lst.rows = {}
  for i = 1, ROWS do
    local r = CreateFrame("Button", nil, lst.inset); r:SetHeight(RH); r:SetPoint("TOPLEFT", 1, -1 - (i - 1) * RH); r:SetPoint("RIGHT", lst.inset, "RIGHT", -1, 0)
    r.hl = r:CreateTexture(nil, "HIGHLIGHT"); r.hl:SetAllPoints(); r.hl:SetColorTexture(1, 1, 1, .07)
    r:SetScript("OnClick", function(sf) if view.tab == "chars" and sf.who then MI.MailTo(sf.who) end end)
    r.a = W.text(r, "GameFontHighlightSmall", "text"); r.a:SetPoint("LEFT", 8, 0); r.a:SetWidth(96); r.a:SetJustifyH("LEFT"); r.a:SetWordWrap(false)
    r.c = W.text(r, "GameFontHighlightSmall", "text"); r.c:SetPoint("RIGHT", -8, 0); r.c:SetWidth(120); r.c:SetJustifyH("RIGHT"); r.c:SetWordWrap(false)
    r.b = W.text(r, "GameFontHighlightSmall", "text"); r.b:SetPoint("LEFT", r.a, "RIGHT", 6, 0); r.b:SetPoint("RIGHT", r.c, "LEFT", -6, 0); r.b:SetJustifyH("LEFT"); r.b:SetWordWrap(false)
    lst.rows[i] = r
  end
  lst.note = W.text(lst, "GameFontDisableSmall", "dim"); lst.note:SetPoint("TOPLEFT", 2, -(ROWS * RH + 8))
  lst.clear = W.Button(lst, "Clear history", function() ns.Mail.ClearHist(); view.off = 0; MI.Paint() end, 100, 20); lst.clear:SetPoint("TOPRIGHT", 0, -(ROWS * RH + 6))
  -- ---------- the send view ----------
  local function game(n) return _G[n] end
  local function setBoth(box, text) if box and box.SetText then pcall(box.SetText, box, text or "") end end
  local snd = CreateFrame("Frame", nil, f.body); snd:SetPoint("TOPLEFT", 0, -30); snd:SetPoint("BOTTOMRIGHT", 0, 0); snd:Hide(); f.snd = snd
  local function lab(text, y) local fs = W.text(snd, "GameFontNormalSmall", "dim"); fs:SetPoint("TOPLEFT", 2, y); fs:SetText(text); return fs end
  local function box(w, h, y, multi)
    local e = CreateFrame("EditBox", nil, snd); e:SetSize(w, h); e:SetAutoFocus(false); e:SetFontObject("ChatFontNormal")
    if multi then
      e:SetMultiLine(true); e:SetSize(w, h); e:SetTextInsets(4, 4, 3, 3)       -- a multi-line box shrinks to one line unless the size is set after this
      local c = CreateFrame("Button", nil, snd); c:SetPoint("TOPLEFT", e, "TOPLEFT", -2, 2); c:SetPoint("BOTTOMRIGHT", e, "BOTTOMRIGHT", 2, -2); c:SetFrameLevel(math.max(0, (tonumber(e:GetFrameLevel()) or 2) - 1))
      c.edge = W.fill(c, "BACKGROUND", "line"); c.edge:SetAllPoints(); c.bg = W.fill(c, "BORDER", "inset"); c.bg:SetPoint("TOPLEFT", 1, -1); c.bg:SetPoint("BOTTOMRIGHT", -1, 1)
      c:SetScript("OnClick", function() e:SetFocus() end); e.frame = c
    else
      e:SetTextInsets(6, 6, 0, 0)       -- the same inset look as the search box and the lists
      local c = CreateFrame("Frame", nil, snd); c:SetPoint("TOPLEFT", e, "TOPLEFT", -2, 2); c:SetPoint("BOTTOMRIGHT", e, "BOTTOMRIGHT", 2, -2); c:SetFrameLevel(math.max(0, (tonumber(e:GetFrameLevel()) or 2) - 1))
      c.edge = W.fill(c, "BACKGROUND", "line"); c.edge:SetAllPoints(); c.bg = W.fill(c, "BORDER", "inset"); c.bg:SetPoint("TOPLEFT", 1, -1); c.bg:SetPoint("BOTTOMRIGHT", -1, 1); e.frame = c
    end
    e:SetScript("OnEscapePressed", function(s) s:ClearFocus() end)
    return e
  end
  lab("To", 0); snd.to = box(200, 20, -14); snd.to:SetPoint("TOPLEFT", 6, -14)
  lab("Subject", -42); snd.subject = box(494, 20, -56); snd.subject:SetPoint("TOPLEFT", 6, -56)
  snd.hint = snd.subject:CreateFontString(nil, "OVERLAY", "GameFontDisable"); snd.hint:SetPoint("LEFT", 8, 0); snd.hint:SetText("AZ Mail")   -- what goes out when the subject is empty
  lab("Message", -84); snd.body = box(494, 54, -98, true); snd.body:SetPoint("TOPLEFT", 6, -98); snd.body:SetMaxLetters(500)
  snd.count = W.text(snd, "GameFontDisableSmall", "dim"); snd.count:SetPoint("TOPRIGHT", snd, "TOPLEFT", 498, -86)
  lab("My characters", -158)
  snd.chips = {}
  for i = 1, 10 do
    local b = W.Button(snd, "", function(s) if s.name then snd.to:SetText(s.name); snd.subject:SetFocus() end end, 84, 18)
    b:SetPoint("TOPLEFT", 6 + ((i - 1) % 5) * 88, -172 - math.floor((i - 1) / 5) * 20); b:Hide(); snd.chips[i] = b
  end
  snd.chipHint = W.text(snd, "GameFontDisableSmall", "dim"); snd.chipHint:SetPoint("TOPLEFT", 100, -158)
  lab("Gold, silver, copper to send", -216)
  snd.g = box(50, 20, -230); snd.g:SetPoint("TOPLEFT", 6, -230); snd.g:SetNumeric(true); snd.g:SetMaxLetters(7)
  snd.s = box(34, 20, -210); snd.s:SetPoint("LEFT", snd.g, "RIGHT", 10, 0); snd.s:SetNumeric(true); snd.s:SetMaxLetters(2)
  snd.c = box(34, 20, -210); snd.c:SetPoint("LEFT", snd.s, "RIGHT", 10, 0); snd.c:SetNumeric(true); snd.c:SetMaxLetters(2)
  snd.cost = W.text(snd, "GameFontHighlightSmall", "text"); snd.cost:SetPoint("LEFT", snd.c, "RIGHT", 14, 0)
  -- name suggestions under the To box (nothing until you type)
  snd.sug = {}
  for i = 1, 5 do local b = W.Button(snd, "", function(s) if s.name then snd.to:SetText(s.name); snd.to:SetCursorPosition(#s.name); for _, o in ipairs(snd.sug) do o:Hide() end snd.subject:SetFocus() end end, 200, 20); b:SetPoint("TOPLEFT", 6, -36 - (i - 1) * 20); b:SetFrameStrata("DIALOG"); b:Hide(); snd.sug[i] = b end
  lab("Attachments (right-click items in your bags; click one here to take it off)", -258)
  snd.slots = {}
  for i = 1, 12 do
    local b = CreateFrame("Button", nil, snd); b:SetSize(30, 30); b:SetPoint("TOPLEFT", 4 + ((i - 1) % 12) * 41, -274)
    b.bg = W.fill(b, "BACKGROUND", { 1, 1, 1 }, .1); b.bg:SetAllPoints()
    b.t = b:CreateTexture(nil, "ARTWORK"); b.t:SetPoint("TOPLEFT", 1, -1); b.t:SetPoint("BOTTOMRIGHT", -1, 1); b.t:SetTexCoord(.07, .93, .07, .93)
    b.n = b:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall"); b.n:SetPoint("BOTTOMRIGHT", -1, 1)
    b:SetScript("OnClick", function() if _G.ClickSendMailItemButton and b.has then pcall(_G.ClickSendMailItemButton, i, true) end end)
    b:SetScript("OnEnter", function(s) if GameTooltip and s.has and _G.GameTooltip.SetSendMailItem then GameTooltip:SetOwner(s, "ANCHOR_RIGHT"); pcall(GameTooltip.SetSendMailItem, GameTooltip, i); GameTooltip:Show()
      elseif GameTooltip and not s.has then GameTooltip:SetOwner(s, "ANCHOR_RIGHT"); GameTooltip:SetText("Send slot"); GameTooltip:AddLine("Empty. Right-click an item in your bags to put it here.", 1, 1, 1, true); GameTooltip:Show() end end)
    b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    snd.slots[i] = b
  end
  snd.status = snd:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); snd.status:SetPoint("BOTTOMLEFT", 2, 62); snd.status:SetWidth(494); snd.status:SetJustifyH("LEFT")
  snd.go = W.Button(snd, "Send", function() MI.DoSend() end, 90, 24); snd.go:SetPoint("BOTTOMLEFT", 0, 4)
  W.Tip(snd.go, "Send", "Mails the letter. If you kept more items than 12 slots hold (right-click bag items while all 12 are full), this sends them as more letters to the same person.", "ANCHOR_TOP")
  snd.back = W.Button(snd, "Inbox", function() if _G.MailFrameTab1 then pcall(MailFrameTab1.Click, MailFrameTab1) end MI.Tab("inbox") end, 70, 24); snd.back:SetPoint("LEFT", snd.go, "RIGHT", 8, 0)
  snd.saved = W.Button(snd, "Saved list", function() if ns.MailSaved then ns.MailSaved.Open() end end, 80, 24); snd.saved:SetPoint("BOTTOMLEFT", 0, 34)
  W.Tip(snd.saved, "Saved list", "Items you mailed to your characters before, and items you set up by hand. Mail adds them for their character when this tab opens.", "ANCHOR_TOP")
  snd.addNow = W.Button(snd, "Add saved", function() if ns.MailSaved then ns.MailSaved.Fill(nil, false) end end, 80, 24); snd.addNow:SetPoint("LEFT", snd.saved, "RIGHT", 6, 0)
  W.Tip(snd.addNow, "Add saved", "Puts the saved items from your bags into the send slots now, for the character in the To box. Nothing is sent until you press Send.", "ANCHOR_TOP")
  -- "New mail": one line per character with saved items waiting in your bags: their name, then one icon per waiting item. Click the name or any icon to send to them (To box set, items added)
  snd.nmRows = {}
  for r = 1, 2 do
    local row = CreateFrame("Frame", nil, snd); row:SetSize(494, 48); row:SetPoint("TOPLEFT", 0, -312 - (r - 1) * 52); row:Hide()
    row.lab = W.text(row, "GameFontNormalSmall", "dim"); row.lab:SetPoint("TOPLEFT", 2, 0)
    row.go = CreateFrame("Button", nil, row); row.go:SetPoint("TOPLEFT", 0, 2); row.go:SetSize(200, 14)
    local function start() local who = row.go.who; if who and ns.MailSaved then snd.to:SetText(who); snd.subject:SetText(""); ns.MailSaved.Fill(who, false); ns.Sched.After(.6, function() MI.Paint() end) end end
    row.go:SetScript("OnClick", start)
    row.go:SetScript("OnEnter", function(s) if GameTooltip and s.who then GameTooltip:SetOwner(s, "ANCHOR_TOP"); GameTooltip:SetText("New mail for " .. s.who); GameTooltip:AddLine("Click to set the To box to them and add their saved items.", 1, 1, 1, true); GameTooltip:Show() end end)
    row.go:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    row.icons = {}
    for i = 1, 12 do
      local b = CreateFrame("Button", nil, row); b:SetSize(30, 30); b:SetPoint("TOPLEFT", 4 + (i - 1) * 41, -16)
      b.bg = W.fill(b, "BACKGROUND", { 1, 1, 1 }, .1); b.bg:SetAllPoints()
      b.tex = b:CreateTexture(nil, "ARTWORK"); b.tex:SetPoint("TOPLEFT", 1, -1); b.tex:SetPoint("BOTTOMRIGHT", -1, 1); b.tex:SetTexCoord(.07, .93, .07, .93)
      b.cnt = b:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall"); b.cnt:SetPoint("BOTTOMRIGHT", -1, 1)
      b:RegisterForClicks("AnyUp")
      b:SetScript("OnClick", function(s, btn)
        if btn == "RightButton" then      -- 5.0.277: an item you do not want to send: take it off the saved list (Mail stops adding it)
          if s.id and ns.MailSaved and ns.MailSaved.Remove then ns.MailSaved.Remove(s.id); if ns.MailSaved.Paint then pcall(ns.MailSaved.Paint) end ns.Sched.After(0, function() MI.Paint() end) end
        else start() end
      end)
      b:SetScript("OnEnter", function(s) if GameTooltip and s.id then GameTooltip:SetOwner(s, "ANCHOR_RIGHT"); pcall(GameTooltip.SetHyperlink, GameTooltip, "item:" .. s.id); GameTooltip:AddLine("Click: new mail for " .. (row.go.who or "them"), .7, .7, .7); GameTooltip:AddLine("Right-click: do not send this one (takes it off the saved list)", 1, .6, .5); GameTooltip:Show() end end)
      b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
      b:Hide(); row.icons[i] = b
    end
    snd.nmRows[r] = row
  end
  snd.paintNext = function()
    local ms, k = ns.MailSaved, 0
    if ms then
      for _, e in ipairs(ms.Waiting2()) do
        k = k + 1; local row = snd.nmRows[k]; if not row then break end
        local cc = e.class and _G.RAID_CLASS_COLORS and _G.RAID_CLASS_COLORS[e.class]
        local hex = cc and ("|cff%02x%02x%02x"):format(math.floor(cc.r * 255), math.floor(cc.g * 255), math.floor(cc.b * 255)) or "|cffbfc2cc"
        row.go.who = e.name; row.lab:SetText("To: " .. hex .. e.name .. "|r"); row.go:SetWidth(math.max(60, (tonumber(row.lab:GetStringWidth()) or 100) + 6)); row:Show()
        for i, b in ipairs(row.icons) do
          local it = e.items[i]
          if it then b.id = it.id; b.tex:SetTexture(it.icon); b.cnt:SetText(it.n > 1 and it.n or ""); b:Show() else b.id = nil; b:Hide() end
        end
      end
    end
    for i = k + 1, #snd.nmRows do snd.nmRows[i].go.who = nil; snd.nmRows[i]:Hide() end
    snd.nmShown = k
  end
  do   -- the game's own send screen: an icon in the title bar, left of the Auto-add icon
    local hb = W.Button(f.head, "", function() MI.Release() end, 26, 18); hb.flat = true
    hb:SetPoint("RIGHT", f.autoBtn or f.opt, "LEFT", -4, 0)
    hb.tex = hb:CreateTexture(nil, "OVERLAY"); hb.tex:SetSize(14, 14); hb.tex:SetPoint("CENTER"); hb.tex:SetTexture("Interface\\Icons\\INV_Letter_15"); hb.tex:SetTexCoord(.07, .93, .07, .93)
    hb:HookScript("OnEnter", function(s) if GameTooltip then GameTooltip:SetOwner(s, "ANCHOR_BOTTOM"); GameTooltip:SetText("Game's send screen"); GameTooltip:AddLine("Shows the game's own send screen instead (Mentor's stays closed until you click the Inbox tab).", 1, 1, 1, true); GameTooltip:Show() end end)
    hb:HookScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    f.plainBtn = hb
  end
  -- the game's own boxes stay in step: the multi-letter send and the remembered subject read them
  snd.to:SetScript("OnTextChanged", function(s, user)
    setBoth(game("SendMailNameEditBox"), s:GetText())
    local t = s:GetText() or ""
    -- type-ahead: the first name that starts with what you typed is filled in (the rest is selected, so typing on or Backspace removes it)
    if user and not snd.completing then
      local grew = #t > (snd.lastLen or 0); snd.lastLen = #t
      if grew and #t >= 2 then
        snd.names = snd.names or recipients(); local lt = t:lower()
        for _, n in ipairs(snd.names) do if #n > #t and n:lower():sub(1, #t) == lt then snd.completing = true; s:SetText(t .. n:sub(#t + 1)); s:HighlightText(#t, #n); snd.completing = nil; break end end
      end
    elseif not user then snd.lastLen = #t end
    local q, list = (s:GetText() or ""):lower(), {}
    snd.names = snd.names or recipients()
    for pass = 1, 2 do
      for _, n in ipairs(snd.names) do
        local l = n:lower()
        if q ~= "" and l ~= q and ((pass == 1 and l:find(q, 1, true) == 1) or (pass == 2 and l:find(q, 2, true))) then local dup; for _, x in ipairs(list) do if x == n then dup = true end end if not dup and #list < 5 then list[#list + 1] = n end end
      end
    end
    for i, b in ipairs(snd.sug) do local n = list[i]; if n then b:SetLabel(n); b.name = n; b:Show() else b.name = nil; b:Hide() end end
  end)
  snd.to:SetScript("OnEditFocusGained", function() snd.names = recipients() end)
  snd.to:SetScript("OnTabPressed", function() snd.subject:SetFocus() end)
  snd.to:SetScript("OnEditFocusLost", function(s) ns.Sched.After(.15, function() for _, o in ipairs(snd.sug) do o:Hide() end end); setBoth(game("SendMailNameEditBox"), s:GetText()); if ns.Mail.FillSubject() then local sb = game("SendMailSubjectEditBox"); if sb and sb.GetText then snd.subject:SetText(sb:GetText() or "") end end end)
  snd.subject:SetScript("OnTextChanged", function(s) setBoth(game("SendMailSubjectEditBox"), s:GetText()); snd.hint:SetShown((s:GetText() or "") == "") end)
  snd.subject:SetScript("OnTabPressed", function() snd.body:SetFocus() end)
  snd.body:SetScript("OnTextChanged", function(s) setBoth(game("SendMailBodyEditBox"), s:GetText()); snd.count:SetText((s:GetText() or ""):len() .. " / 500") end)
  win = f
end
local function sendCopper() local snd = win.snd; return (tonumber(snd.g:GetText()) or 0) * 10000 + (tonumber(snd.s:GetText()) or 0) * 100 + (tonumber(snd.c:GetText()) or 0) end
local function usedSlots() local n = 0; for i = 1, 12 do local nm = _G.GetSendMailItem and A.Safe(_G.GetSendMailItem, i); if type(nm) == "string" and nm ~= "" then n = n + 1 end end return n end
function MI.Say(t, good) if win and win.snd then win.snd.status:SetText((good and "|cff55e070" or "|cffff6050") .. t .. "|r") end end
function MI.DoSend()
  local snd = win and win.snd; if not snd then return end
  if A.InCombat() then return MI.Say("Mail cannot be sent in combat.") end
  local to = (snd.to:GetText() or ""):gsub("^%s+", ""):gsub("%s+$", "")
  if to == "" then return MI.Say("Type who it goes to first.") end
  local subj = snd.subject:GetText() or ""; if subj == "" then subj = "AZ Mail" end
  local copper = sendCopper()
  if _G.MoneyInputFrame_SetCopper and _G.SendMailMoney then pcall(_G.MoneyInputFrame_SetCopper, _G.SendMailMoney, copper) end
  local what = {}
  for i = 1, 12 do local nm, _, _, cnt; if _G.GetSendMailItem then nm, _, _, cnt = A.Safe(_G.GetSendMailItem, i) end; if type(nm) == "string" and nm ~= "" then what[#what + 1] = (tonumber(cnt) or 1) .. "x " .. nm end end
  if copper > 0 then what[#what + 1] = mny(copper) end
  view.pending = { to = to, what = #what > 0 and table.concat(what, ", ") or "a letter", money = copper }
  if ns.MailSend and ns.MailSend.Count() > 0 then ns.MailSend.Send(); return MI.Say("Sending the extra letters...", true) end
  if usedSlots() == 0 and copper == 0 and (snd.body:GetText() or "") == "" then return MI.Say("Nothing to send: add text, gold or an item.") end
  local send = (_G.C_Mail and C_Mail.SendMail) or _G.SendMail
  if not send then return MI.Say("Sending is not available here.") end
  if _G.SetSendMailMoney then pcall(_G.SetSendMailMoney, copper) end
  if not pcall(send, to, subj, snd.body:GetText() or "") then return MI.Say("The game refused to send it.") end
  ns.Mail.Stats.sent = ns.Mail.Stats.sent + copper
  MI.Say("Sent to " .. to .. ".", true)
end
local function onSendDone()
  local snd = win and win.snd; if not snd then return end
  local p = view.pending; view.pending = nil
  if p then ns.Mail.HistAdd("out", p.to, p.what, p.money) end snd.subject:SetText(""); snd.body:SetText(""); snd.g:SetText(""); snd.s:SetText(""); snd.c:SetText(""); MI.Paint()
  -- more saved items waiting for another of your characters: start their mail (Auto-add on), or offer the button
  if ns.MailSaved and ns.MailSaved.AutoOn() then ns.Sched.After(.8, function() if win and win:IsShown() and ns.MailSaved.StartNext(snd.to:GetText()) then MI.Paint() end end) end
end
local function inboxShow(on) if win and win.inb then win.inb:SetShown(on) end end
function MI.MailTo(name) if _G.MailFrameTab2 then pcall(MailFrameTab2.Click, MailFrameTab2) end MI.Tab("send"); if win and win.snd then win.snd.to:SetText(name or ""); win.snd.subject:SetFocus() end end
function MI.SetTo(name) if win and win.snd and win.snd.to then win.snd.to:SetText(name) end end
function MI.IsOn2() return win and win:IsShown() end
function MI.Tab(t)
  if not win then return end
  view.tab = (t == "send" or t == "hist" or t == "chars") and t or "inbox"; view.off = 0
  if view.tab == "send" then
    if ns.MailSaved then ns.MailSaved.Opened() end
    ns.Ev.On("MAIL_SEND_SUCCESS", "mailinbox", onSendDone); ns.Ev.On("MAIL_SEND_INFO_UPDATE", "mailinbox", function() ns.Ev.Coalesce("mailsendpaint", .2, MI.Paint) end)
  else ns.Ev.Off("MAIL_SEND_SUCCESS", "mailinbox"); ns.Ev.Off("MAIL_SEND_INFO_UPDATE", "mailinbox") end
  if not win:IsShown() and open then win:Show(); takeOver() end
  MI.Paint()
end
local function paintSend()
  local f = win; local snd = f.snd
  inboxShow(false); snd:Show()
  -- one click on a character (or a recent name) fills the To box
  local list = {}
  for _, r in ipairs(MI.Chars()) do list[#list + 1] = { name = r.name, class = r.classKey } end
  local own = #list
  local me = (myName() or ""):lower()
  for _, n in ipairs(ns.Mail.Recent()) do
    if #list >= 10 then break end
    local dup = n:lower() == me
    for _, x in ipairs(list) do if x.name:lower() == n:lower() then dup = true end end
    if not dup then list[#list + 1] = { name = n } end
  end
  for i, b in ipairs(snd.chips) do
    local r = list[i]
    if r then
      local cc = r.class and _G.RAID_CLASS_COLORS and _G.RAID_CLASS_COLORS[r.class]
      local hex = cc and ("|cff%02x%02x%02x"):format(math.floor(cc.r * 255), math.floor(cc.g * 255), math.floor(cc.b * 255)) or "|cffbfc2cc"
      b.name = r.name; b:SetLabel(hex .. (r.name:match(" (.+)$") or r.name):sub(1, 12) .. "|r"); b:Show()
    else b.name = nil; b:Hide() end
  end
  snd.chipHint:SetText(own == 0 and "Other characters appear once you have logged in on them." or "")
  -- postage
  local price = _G.GetSendMailPrice and tonumber((A.Safe(_G.GetSendMailPrice))) or 0
  local used = usedSlots(); local extraN = ns.MailSend and ns.MailSend.Count() or 0
  local letters = (used > 0 and 1 or 0) + math.ceil(extraN / 12); if letters < 1 then letters = 1 end
  if price == 0 and letters > 1 then price = 30 end
  snd.cost:SetText(letters > 1 and ("Postage %s x %d letters"):format(mny(price), letters) or ("Postage %s    %d item%s"):format(mny(price), used, used == 1 and "" or "s"))
  for i = 1, 12 do
    local b = snd.slots[i]
    local ok, name, _, tex2, cnt2 = pcall(_G.GetSendMailItem, i)
    if ok and type(name) == "string" and name ~= "" then b.has = true; b.t:SetTexture(tex2); b.t:Show(); b.n:SetText((tonumber(cnt2) or 1) > 1 and cnt2 or "")
    else b.has = false; b.t:Hide(); b.n:SetText("") end
  end
  local extra = ns.MailSend and ns.MailSend.Count() or 0
  -- the postage is on the button itself (price per letter times the letters this send makes)
  local total = price * letters
  snd.go:SetLabel((extra > 0 and ("Send " .. ns.MailSend.Letters() .. " letters") or "Send") .. "  " .. mny(total)); snd.go:SetWidth(extra > 0 and 170 or 120)
end
local function ago(t) local d = (((_G.time and _G.time()) or 0) - (t or 0)) / 86400; if d < 1 / 24 then return "just now" elseif d < 1 then return math.floor(d * 24) .. "h ago" end return math.floor(d) .. "d ago" end
local function setc(fs, r, g, b) fs:SetTextColor(r, g, b) end
function MI.PaintList()
  local f = win; local lst = f.lst; lst:Show()
  local rows, now = {}, (_G.time and _G.time()) or 0
  if view.tab == "chars" then
    lst.note:SetText("Mail waiting on your other characters. Click one to send it mail."); lst.clear:Hide()
    local me = (myName() or "") .. "-" .. (A.Str(A.Safe(_G.GetRealmName)) or ""); local have = {}
    for key, r in pairs(ns.Mail.Memory()) do rows[#rows + 1] = r; have[(r.name or ""):lower()] = true end
    for _, ch in ipairs(MI.Chars()) do if not have[ch.name:lower()] then rows[#rows + 1] = { name = ch.name, class = ch.classKey, n = 0, gold = 0, items = {}, unseen = true } end end
    table.sort(rows, function(x, y) return (x.soon or 999) - ((now - (x.t or 0)) / 86400) < (y.soon or 999) - ((now - (y.t or 0)) / 86400) end)
  else
    lst.note:SetText("Mail you took and sent (the last 300)."); lst.clear:Show()
    for _, h in ipairs(ns.Mail.Hist()) do rows[#rows + 1] = h end
  end
  view.nList = #rows; view.off = math.max(0, math.min(view.off, math.max(0, #rows - ROWS)))
  for i, r in ipairs(lst.rows) do
    local e = rows[view.off + i]
    if not e then r:Hide() else
      r:Show()
      if view.tab == "chars" then
        local left = e.soon and (e.soon - (now - (e.t or 0)) / 86400) or nil
        local cc = e.class and _G.RAID_CLASS_COLORS and _G.RAID_CLASS_COLORS[e.class]
        r.a:SetText((e.name or "?") .. (e.name == ((ns.State and ns.State.Player and ns.State.Player().name) or myName()) and " (this one)" or "")); if cc then setc(r.a, cc.r, cc.g, cc.b) else setc(r.a, ns.Theme.C("text")) end
        local names = {}; for n, cnt in pairs(e.items or {}) do names[#names + 1] = cnt .. "x " .. n end table.sort(names)
        r.b:SetText(e.unseen and "mailbox not read yet" or ("%d letter%s, %s%s"):format(e.n or 0, (e.n or 0) == 1 and "" or "s", mny(e.gold or 0), #names > 0 and ("  |  " .. table.concat(names, ", ")) or ""))
        setc(r.b, ns.Theme.C(e.unseen and "dim" or "text")); r.who = e.name; W.Dress(r, { i = i, edge = cc and { cc.r, cc.g, cc.b } or { .42, .44, .5 }, glow = (e.gold or 0) > 0 and { 1, .8, .25 } or nil })
        if e.unseen then r.c:SetText("") elseif left then r.c:SetText(left < 0 and "may be gone" or (left < 1 and "<1 day left" or (math.floor(left) .. " days left"))); if left < 3 then setc(r.c, 1, .4, .35) else setc(r.c, ns.Theme.C("dim")) end
        else r.c:SetText("nothing (" .. ago(e.t) .. ")"); setc(r.c, ns.Theme.C("dim")) end
      else
        r.who = nil; r.a:SetText(_G.date and _G.date("%b %d %H:%M", e.t) or ""); setc(r.a, ns.Theme.C("dim"))
        r.b:SetText(e.x or ""); setc(r.b, ns.Theme.C("text"))
        r.c:SetText((e.d == "out" and "sent to " or "from ") .. (e.w or "?")); if e.d == "out" then setc(r.c, .55, .75, 1) else setc(r.c, .45, .9, .55) end
        W.Dress(r, { i = i, edge = e.d == "out" and { .55, .75, 1 } or { .45, .9, .55 } })
      end
    end
  end
end
function MI.Paint()
  local f = win; if not (f and f:IsShown()) then return end
  if not (mf() and mf():IsShown()) then
    -- opened away from a mailbox (a test, a command): no letters to draw, so the empty rows (black squares) are hidden and the window says why
    if f.rows then for _, r in ipairs(f.rows) do r.L = nil; r:Hide() end end
    if f.thumb then f.thumb:Hide() end
    if f.count then f.count:SetText("Visit a mailbox to see your letters.") end
    return
  end
  takeOver()
  for _, b in ipairs(f.tabs) do local on = b.key == view.tab; b:SetSelected(on); b.ul:SetAlpha(on and 1 or 0) end
  if view.tab == "send" then f.lst:Hide(); if f.snd and f.snd.paintNext then f.snd.paintNext() end f.fullH = math.max(f.inbH, ((f.snd and f.snd.nmShown or 0) > 0) and (340 + 52 * f.snd.nmShown) or 322); f:Apply(); return paintSend() end
  if view.tab == "hist" or view.tab == "chars" then f.snd:Hide(); inboxShow(false); f.fullH = math.max(f.inbH, 470); f:Apply(); return MI.PaintList() end
  f.lst:Hide(); f.snd:Hide(); inboxShow(true); f.fullH = f.inbH; f:Apply()
  local list = MI.View()
  local n = #list; view.off = math.max(0, math.min(view.off, math.max(0, n - ROWS)))
  local run = ns.Mail.Running()
  local all = ns.Mail.Read()
  if open then ns.Mail.RememberBox(all) end
  for _, b in ipairs(f.filterBtns) do b:SetSelected(b.key == view.filter) end
  f.filterBtns[1]:SetLabel("Inbox (" .. #all .. ")")
  local K = ns.Mail.KIND
  for i = 1, ROWS do
    local r, L = f.rows[i], list[view.off + i]
    if L then
      r.L = L; r:Show()
      local k = K[L.kind]
      local tex = I .. "INV_Letter_15"
      if L.items[1] and L.items[1].tex then tex = L.items[1].tex elseif L.money > 0 then tex = I .. "INV_Misc_Coin_01" end
      r.icb.t:SetTexture(tex); r.icb.t:SetDesaturated(L.done and true or false)
      local cnt = 0; for _, it in ipairs(L.items) do cnt = cnt + it.count end
      r.icb.n:SetText(cnt > 1 and cnt or "")
      r.dot:SetShown(not L.read)
      r.from:SetText(classHex(L.sender) .. L.sender .. "|r")
      local it1 = L.items[1]
      local colour = k[2]
      if it1 and it1.link then local info = A.ItemInfo(it1.link); local q = info and info.quality; local c = q and _G.ITEM_QUALITY_COLORS and _G.ITEM_QUALITY_COLORS[q]; if c then colour = ("|cff%02x%02x%02x"):format(math.floor(c.r * 255), math.floor(c.g * 255), math.floor(c.b * 255)) end end
      local title = L.subject:gsub("^[^:]*:%s*", "")
      if L.kind == "letter" or L.subject == "" then title = L.subject ~= "" and L.subject or k[1] end
      if it1 and (L.kind == "sold" or L.kind == "won" or L.kind == "returned" or L.subject == "") then title = it1.name .. (it1.count > 1 and (" (" .. it1.count .. ")") or "") end
      r.sub:SetText(colour .. title .. "|r")
      local d = math.floor(L.days); r.d:SetText(d < 1 and "<1d" or (d .. "d")); if d <= 3 then r.d:SetTextColor(1, .4, .35) else r.d:SetTextColor(1, 1, 1) end
      local ns_ = #L.items
      local txt = {}
      if L.money > 0 then txt[#txt + 1] = mny(L.money) end
      if ns_ > 0 then txt[#txt + 1] = (ns_ .. (ns_ == 1 and " slot" or " slots")) end
      r.slots:SetText(table.concat(txt, "  "))
      r.slots:SetTextColor(ns_ > 0 and .75 or 1, ns_ > 0 and .77 or .82, ns_ > 0 and .82 or .2)
      r.sel:SetAlpha(view.sel[L.key] and .35 or 0)
      -- 5.0.831: the line carries the colour of what the letter is, and one that holds gold shines a little
      local hx = type(k[2]) == "string" and k[2]:match("|cff(%x%x%x%x%x%x)"); local ec = hx and { tonumber(hx:sub(1, 2), 16) / 255, tonumber(hx:sub(3, 4), 16) / 255, tonumber(hx:sub(5, 6), 16) / 255 } or { .6, .62, .7 }
      W.Dress(r, { i = i, edge = L.done and { .35, .36, .4 } or ec, glow = L.money > 0 and L.cod == 0 and { 1, .8, .25 } or nil }); r.bg:SetAlpha(0)
    else r.L = nil; r:Hide() end
  end
  -- scroll bar
  local th = ROWS * RH - 6
  if n > ROWS then
    local h = math.max(16, th * ROWS / n); f.thumb:ClearAllPoints(); f.thumb:SetPoint("TOPRIGHT", f.inset, "TOPRIGHT", -2, -3 - (th - h) * view.off / math.max(1, n - ROWS)); f.thumb:SetHeight(h); f.thumb:Show()
  else f.thumb:Hide() end
  f.count:SetText(n == 0 and "The inbox is empty." or ("%d-%d of %d letter%s"):format(view.off + 1, math.min(n, view.off + ROWS), n, n == 1 and "" or "s"))
  f.del:SetLabel(view.arm and "Sure?" or "Delete")
  f.done:SetSelected(view.showDone)
  local rd = view.read
  if rd then f.rdFrom:SetText(("From %s  -  %s"):format(rd.from, rd.subject)); f.rdText:SetText(rd.text ~= "" and rd.text or "(no text in this letter)") else f.rdFrom:SetText("Click a letter to read it."); f.rdText:SetText("") end
  local waiting = 0; for _, L in ipairs(all) do if L.cod == 0 then waiting = waiting + L.money end end
  local st = ns.Mail.Stats or {}
  f.earn.t:SetText(("Waiting: |cffffd133%s|r   |   Taken: |cff55e070%s|r   |   Sent: |cffff6a5a%s|r"):format(mny(waiting), mny(st.taken or 0), mny(st.sent or 0)))
  local ns2 = nSel()
  f.take:SetLabel(run and "Stop" or (ns2 > 0 and ("Collect selection (" .. ns2 .. ")") or "Collect all"))
  local cnt = { sold = 0, won = 0, returned = 0 }
  for _, L in ipairs(all) do if cnt[L.kind] and (L.money > 0 or #L.items > 0) and L.cod == 0 then cnt[L.kind] = cnt[L.kind] + 1 end end
  for i, q in ipairs({ "sold", "won", "returned" }) do f.q[i]:SetLabel(({ "All sold", "All bought", "All expired" })[i] .. " (" .. cnt[q] .. ")"); f.q[i]:SetAlpha(cnt[q] > 0 and 1 or .5) end
end
function MI.Status() return ("on %s, open %s, rows %d, filter %s, sort %s, game frame taken %s"):format(tostring(MI.On()), tostring(open == true), win and #MI.View() or 0, view.filter, view.sort, tostring(mf() and mf().am5Taken == true)) end
ns.Mark("Helpers/MailInbox")

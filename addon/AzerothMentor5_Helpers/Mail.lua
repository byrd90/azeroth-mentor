-- Mail: a card waits in the dock while the game says you have unread mail. Nothing is collected or sent for you.
-- The mail panel (one-line verdict per letter, Take all that keeps bag slots free) opens beside the mailbox. The multi-letter send is MailSend.lua.
local ns = AzerothMentor5NS
local M = {}
ns.Mail = M
local S, A = ns.Settings, ns.Api
local I = "Interface\\Icons\\"
M.ICONS = { letter = I .. "INV_Letter_15", sealed = I .. "INV_Letter_02", parcel = I .. "INV_Misc_Bag_09", note = I .. "INV_Misc_Note_01" }
function M.Icon() return M.ICONS[S.Get("mail", "icon")] or M.ICONS.letter end
function M.Senders()
  local out = {}
  if _G.GetLatestThreeSenders then
    local a = { A.Safe(_G.GetLatestThreeSenders) }
    for i = 1, 3 do local s = A.Str(a[i]); if s and s ~= "" then out[#out + 1] = s end end
  end
  return out
end
function M.HasMail() return A.Yes(_G.HasNewMail) end
local shown = false
function M.Check(force)
  if not ns.Modules.IsOn("mail") then return end
  if not S.Get("mail", "card") or not M.HasMail() then
    if shown then ns.Dock.Hide("mail"); shown = false end
    return
  end
  local who = M.Senders()
  -- 5.0.418: one line per sender, in its class colour; a click opens the Mentor mail window (Characters tab) and the tooltip lists what is already known about this mailbox
  local cls = {}
  for _, r in pairs(M.Memory() or {}) do if type(r) == "table" and r.name then cls[r.name:lower():gsub("%-.*$", "")] = r.class end end
  local known = {}
  local pn = ns.State and ns.State.Player and ns.State.Player().name
  for _, r in pairs(M.Memory() or {}) do if type(r) == "table" and r.name == pn then for n, c in pairs(r.items or {}) do known[#known + 1] = ("%s x%d"):format(n, c) end end end
  table.sort(known)
  local function open() if ns.MailInbox and ns.MailInbox.Open then ns.MailInbox.Open(); if ns.MailInbox.Tab then ns.MailInbox.Tab("chars") end end end
  local rows = {}
  for _, n in ipairs(who) do
    local c = cls[n:lower():gsub("%-.*$", "")]; local col = c and _G.RAID_CLASS_COLORS and _G.RAID_CLASS_COLORS[c]
    local hex = col and ("|cff%02x%02x%02x"):format((col.r or 1) * 255, (col.g or 1) * 255, (col.b or 1) * 255) or "|cffffffff"
    local tip = { n, "Mail from this character is waiting. Click to open your mail window.", #known > 0 and ("Known in this mailbox: " .. table.concat(known, ", ", 1, math.min(#known, 8)) .. (#known > 8 and ", ..." or "")) or "Nothing known about the contents yet: visit a mailbox once." }
    rows[#rows + 1] = { type = "from", text = "From " .. hex .. n .. "|r", click = open, clickTip = tip[2] .. "\n" .. tip[3], tip = tip }
  end
  if #rows == 0 then rows[1] = { type = "from", text = "You have new mail.", click = open, clickTip = "Click to open your mail window." } end
  rows[#rows + 1] = { type = "hint", text = "Visit a mailbox to collect it." }
  ns.Dock.Show("mail", { force = force == true, title = "Mail", icon = M.Icon(), w = 300, rows = rows, tip = "The game says you have unread mail. Right-click to snooze.",
    lineTypes = { { key = "from", label = "Who it is from" }, { key = "hint", label = "Reminder" } } })
  shown = true
end

-- ---------- the mail panel: a verdict per letter and one Take all that keeps some bag slots free. Never sends anything; never touches cash-on-delivery letters ----------
local KIND = {   -- text, colour, sort order
  cod = { "Cash on delivery: skipped", "|cffff5a4d", 9 }, upgrade = { "Upgrade for you", "|cff59e673", 1 }, gold = { "Gold", "|cffffd133", 2 }, sold = { "Sold", "|cffffd133", 3 },
  won = { "Bought", "|cff73b3ff", 4 }, returned = { "Returned item", "|cffff9940", 5 }, items = { "Items", "|cffe6e6f2", 6 }, letter = { "Letter", "|cff99a0ad", 8 },
}
M.KIND = KIND
local function gp(g)   -- a game string like "Auction successful: %s" as a Lua pattern
  if type(g) ~= "string" then return nil end
  g = g:gsub("%%s", "\1"):gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0"):gsub("\1", ".+")
  return "^" .. g
end
local AH = {
  { gp(_G.AUCTION_SOLD_MAIL_SUBJECT) or "^Auction successful", "sold" }, { gp(_G.AUCTION_WON_MAIL_SUBJECT) or "^Auction won", "won" },
  { gp(_G.AUCTION_EXPIRED_MAIL_SUBJECT) or "^Auction expired", "returned" }, { gp(_G.AUCTION_REMOVED_MAIL_SUBJECT) or "^Auction cancelled", "returned" },
  { gp(_G.AUCTION_OUTBID_MAIL_SUBJECT) or "^Outbid", "returned" },
}
local function ok(v) return type(v) == "string" and v ~= "" and not (_G.issecretvalue and _G.issecretvalue(v)) end
-- Is this attached item an upgrade? The gear compare is heavy, so each link is worked out once (kept 3 minutes) and a mail read spends at most
-- about 12 ms on new ones; the rest are filled in by a repaint a moment later. This used to run for every item on every read and froze the game on open.
local upg, spent = {}, 0
local clock = _G.debugprofilestop or function() return 0 end
local function isUpgrade(link)
  if not (link and ns.Gear and ns.Gear.Compare) then return false end
  local now = A.Now()
  local c = upg[link]
  if c and now - c[2] < 180 then return c[1] end
  if spent > 12 then M.more = true; return c and c[1] or false end
  local t0 = clock()
  local good, r = pcall(ns.Gear.Compare, link)
  spent = spent + (clock() - t0)
  local v = good and type(r) == "table" and (r.kind == "upgrade" or r.kind == "empty") or false
  upg[link] = { v, now }
  return v
end
-- the letters as plain tables: { i, sender, subject, money, cod, days, kind, items = { { name, count, link, a } } }
function M.Read()
  local out = {}
  spent = 0; M.more = false
  local n = tonumber((A.Safe(_G.GetInboxNumItems))) or 0
  for i = 1, math.min(n, 50) do
    local good, _, _, sender, subject, money, cod, days, hasItem, wasRead = pcall(_G.GetInboxHeaderInfo, i)
    if good then
      local L = { i = i, sender = ok(sender) and sender or "?", subject = ok(subject) and subject or "", money = tonumber(money) or 0, cod = tonumber(cod) or 0, days = tonumber(days) or 99, items = {}, read = wasRead and true or false }
      if hasItem and hasItem ~= 0 and _G.GetInboxItem then
        for a = 1, 12 do
          local g2, name, _, tex, count, qual = pcall(_G.GetInboxItem, i, a)
          if g2 and ok(name) then
            local link = _G.GetInboxItemLink and A.Safe(_G.GetInboxItemLink, i, a)
            L.items[#L.items + 1] = { name = name, tex = tex, count = tonumber(count) or 1, link = type(link) == "string" and link or nil, a = a, q = tonumber(qual) }
          end
        end
      end
      local kind
      if L.cod > 0 then kind = "cod"
      else
        for _, it in ipairs(L.items) do if isUpgrade(it.link) then kind = "upgrade" break end end
        if not kind then for _, p in ipairs(AH) do if L.subject:find(p[1]) then kind = p[2] break end end end
        if not kind then kind = L.money > 0 and "gold" or (#L.items > 0 and "items" or "letter") end
      end
      L.kind = kind; L.key = ("%s|%s|%.2f"):format(L.sender, L.subject, L.days); L.done = L.read and L.money == 0 and #L.items == 0 and L.cod == 0
      out[#out + 1] = L
    end
  end
  table.sort(out, function(a, b) local x, y = KIND[a.kind][3], KIND[b.kind][3]; if x ~= y then return x < y end return a.days < b.days end)
  if M.more then ns.Ev.Coalesce("mailmore", .3, function() if ns.MailInbox and ns.MailInbox.On and ns.MailInbox.On() then ns.MailInbox.Paint() else M.Paint() end end) end
  return out
end
-- does Take all want this letter? (pure: given the letter and the switches)
function M.Wanted(L, c)
  if L.kind == "cod" then return false end
  if (L.kind == "sold" or L.kind == "won" or L.kind == "returned") and not c.ah then return false end
  if L.kind == "gold" and not c.gold then return false end
  if (L.kind == "items" or L.kind == "upgrade") and not c.items then return false end
  return L.money > 0 or #L.items > 0
end
function M.Free()
  local f, total = _G.C_Container and _G.C_Container.GetContainerNumFreeSlots, 0
  if not f then return 99 end
  for b = 0, (tonumber(_G.NUM_TOTAL_EQUIPPED_BAG_SLOTS) or 4) do local n = A.Safe(f, b); if type(n) == "number" then total = total + n end end
  return total
end
local function conf() return { gold = S.Get("mail", "gold"), ah = S.Get("mail", "ah"), items = S.Get("mail", "items"), reserve = S.Get("mail", "reserve") } end
local run
local function say(t) if ns.Say then ns.Say(t) end end
function M.Paint()
  local f = M.win; if not f or not f:IsShown() then return end
  local L = M.Read(); M.letters = L
  local SHOW = math.min(#L, 20)      -- the window holds 20 lines; the rest are counted below (Take all still takes from every letter)
  for i = 1, SHOW do
    local r = f.rows[i]
    if not r then
      r = CreateFrame("Button", nil, f.body); r:SetHeight(16)
      r.ic = r:CreateTexture(nil, "ARTWORK"); r.ic:SetSize(14, 14); r.ic:SetPoint("LEFT", 0, 0)
      r.tx = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); r.tx:SetJustifyH("LEFT")
      r:SetScript("OnEnter", function(s)
        local l = s.letter; if not (l and GameTooltip) then return end
        GameTooltip:SetOwner(s, "ANCHOR_RIGHT")
        local link = l.items[1] and l.items[1].link
        if link then pcall(GameTooltip.SetHyperlink, GameTooltip, link) else GameTooltip:SetText(l.subject ~= "" and l.subject or "Letter") end
        GameTooltip:AddLine(("From %s, %d day%s left"):format(l.sender, math.floor(l.days), math.floor(l.days) == 1 and "" or "s"), .7, .7, .75)
        GameTooltip:Show()
      end)
      r:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
      f.rows[i] = r
    end
    local l, k = L[i], KIND[L[i].kind]
    local what = l.money > 0 and A.Money(l.money) or (#l.items > 0 and ((l.items[1].count > 1 and (l.items[1].count .. "x ") or "") .. l.items[1].name .. (#l.items > 1 and (" +" .. (#l.items - 1)) or "")) or l.subject)
    r.letter = l
    r:ClearAllPoints(); r:SetPoint("TOPLEFT", 0, -34 - (i - 1) * 16); r:SetWidth(f:GetWidth() - 20)
    local icon = "Interface\\Icons\\INV_Letter_15"
    if l.money > 0 then icon = "Interface\\Icons\\INV_Misc_Coin_01"
    elseif l.items[1] and l.items[1].link then
      local fn = _G.C_Item and C_Item.GetItemInfoInstant or ns.Api.Old.GetItemInfoInstant
      local g, _, _, _, _, tex = pcall(fn, l.items[1].link)
      if g and tex then icon = tex end
    end
    local showIcon = S.Get("mail", "p_icon") ~= false
    r.ic:SetShown(showIcon); r.ic:SetTexture(icon)
    r.tx:ClearAllPoints(); r.tx:SetPoint("LEFT", showIcon and 18 or 0, 0); r.tx:SetWidth(f:GetWidth() - 40)
    local parts = {}
    if S.Get("mail", "p_kind") ~= false then parts[#parts + 1] = k[2] .. k[1] .. "|r" end
    if S.Get("mail", "p_sender") ~= false then parts[#parts + 1] = l.sender .. ":" end
    if l.sender == "?" and what == "" then r.tx:SetText("|cff808088" .. k[1] .. "  (not loaded yet: open the next page of the inbox)|r")
    else
      local t = table.concat(parts, "  ") .. " " .. tostring(what)
      if S.Get("mail", "p_days") == true then t = t .. (" |cff808088%dd|r"):format(math.floor(l.days)) end
      r.tx:SetText(t)
    end
    r:Show()
  end
  for i = SHOW + 1, #f.rows do f.rows[i]:Hide() end
  if #L > SHOW then
    if not f.more then f.more = f.body:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); f.more:SetJustifyH("LEFT") end
    f.more:ClearAllPoints(); f.more:SetPoint("TOPLEFT", 0, -34 - SHOW * 16); f.more:SetText(("+ %d more letters (Take all covers them too)"):format(#L - SHOW)); f.more:Show()
  elseif f.more then f.more:Hide() end
  if #L == 0 then if not f.none then f.none = f.body:CreateFontString(nil, "OVERLAY", "GameFontDisable"); f.none:SetPoint("TOPLEFT", 0, -34); f.none:SetText("The inbox is empty.") end f.none:Show() elseif f.none then f.none:Hide() end
  f.take:SetLabel(run and "Stop" or "Take all")
  f.fullH = 84 + math.max(1, SHOW + (#L > SHOW and 1 or 0)) * 16; f:Apply()
end
-- what you took and sent (the last 300), and what each character's mailbox held when you last looked: written to this PC only
local function mdb() AzerothMentor5DB.m = AzerothMentor5DB.m or {}; local d = AzerothMentor5DB.m.mailData or {}; AzerothMentor5DB.m.mailData = d; d.hist = d.hist or {}; d.memory = d.memory or {}; return d end
function M.HistAdd(dir, who, what, money)
  local h = mdb().hist
  table.insert(h, 1, { t = (_G.time and _G.time()) or 0, d = dir, w = who, x = what, m = money })
  while #h > 300 do table.remove(h) end
end
function M.Hist() return mdb().hist end
function M.ClearHist() mdb().hist = {} end
function M.Memory() return mdb().memory end
function M.RememberBox(list)
  local bare = A.Str(A.Safe(_G.UnitName, "player")); if not bare then return end
  -- 5.0.409: named and keyed the way the alts are (their saved name and the character's own id), so every character of yours gets its own mailbox entry
  local p = ns.State and ns.State.Player and ns.State.Player() or {}
  local me = A.Str(p.name) or bare
  local guid = _G.UnitGUID and _G.UnitGUID("player"); guid = type(guid) == "string" and guid or nil
  local r = { name = me, class = select(2, A.Safe(_G.UnitClass, "player")), t = (_G.time and _G.time()) or 0, n = #list, gold = 0, soon = nil, items = {}, cnt = 0 }
  for _, L in ipairs(list) do
    if L.cod == 0 then r.gold = r.gold + L.money end
    if L.money > 0 or #L.items > 0 then r.soon = math.min(r.soon or 999, L.days) end
    for _, it in ipairs(L.items) do if r.cnt < 40 or r.items[it.name] then r.items[it.name] = (r.items[it.name] or 0) + it.count; r.cnt = r.cnt + 1 end end
  end
  local mem = mdb().memory
  local old = bare .. "-" .. (A.Str(A.Safe(_G.GetRealmName)) or "")
  local key = guid or (me .. "-" .. (A.Str(A.Safe(_G.GetRealmName)) or ""))
  if old ~= key and mem[old] and mem[old].name == bare then mem[old] = nil end      -- the old shared entry from before: one entry per character now
  mem[key] = r
end
M.Stats = { taken = 0, sent = 0 }   -- this session's gold taken from letters and gold sent
local function itemKind(link)
  local gi = _G.C_Item and _G.C_Item.GetItemInfoInstant or ns.Api.Old.GetItemInfoInstant
  local cl; if gi and link then local ok, _, _, _, _, _, c = pcall(gi, link); if ok then cl = tonumber(c) end end
  if cl == 0 then return "cons" elseif cl == 7 or cl == 5 then return "reag" elseif cl == 2 or cl == 4 then return "gear" end
  return "other"
end
M.ItemKind = itemKind
local function finish(why)
  local r = run; run = nil
  if r then
    M.Stats.taken = M.Stats.taken + (r.gold or 0)
    say(("Mail: took %d item%s%s%s."):format(r.items, r.items == 1 and "" or "s", r.gold > 0 and (" and " .. A.Money(r.gold)) or "", why and (" (" .. why .. ")") or ""))
  end
  M.Paint(); if ns.MailInbox then ns.MailInbox.Paint() end
end
local function step()
  if not run then return end
  if not (_G.MailFrame and _G.MailFrame:IsShown()) then return finish("mailbox closed") end
  if _G.InCombatLockdown and InCombatLockdown() then return finish("combat") end
  run.steps = run.steps + 1; if run.steps > 400 then return finish("stopped: too many steps") end
  local c = conf()
  local blocked
  for _, L in ipairs(M.Read()) do
    if (run.ipred and L.cod == 0 and #L.items > 0) or (not run.ipred and M.Wanted(L, c) and (not run.pred or run.pred(L))) then
      local key = L.subject .. ":" .. L.i
      if L.money > 0 and not run.ipred then
        run.tries[key .. "g"] = (run.tries[key .. "g"] or 0) + 1
        if run.tries[key .. "g"] <= 3 and _G.TakeInboxMoney then
          local had, r0, idx = L.money, run, L.i
          pcall(_G.TakeInboxMoney, idx)
          ns.Sched.After(0.6, function()
            if run ~= r0 then return end
            local g2, _, _, _, _, m = pcall(_G.GetInboxHeaderInfo, idx)
            if not g2 or (tonumber(m) or 0) < had then run.gold = run.gold + had; M.HistAdd("in", L.sender, A.Money(had), had) end
            step()
          end); return
        end
      end
      for _, it in ipairs(L.items) do
        local k2 = key .. ":" .. it.a
        if not run.ipred or itemKind(it.link) == run.ipred then run.tries[k2] = (run.tries[k2] or 0) + 1 end
        if (not run.ipred or itemKind(it.link) == run.ipred) and run.tries[k2] <= 3 then
          if M.Free() <= c.reserve then blocked = true
          elseif _G.TakeInboxItem then
            local r0, idx, a = run, L.i, it.a
            local g0, before = pcall(_G.GetInboxItem, idx, a)
            pcall(_G.TakeInboxItem, idx, a)
            ns.Sched.After(0.6, function()
              if run ~= r0 then return end
              local g1, after = pcall(_G.GetInboxItem, idx, a)
              if not g1 or after == nil or after ~= before then run.items = run.items + (it.count or 1); M.HistAdd("in", L.sender, (it.count or 1) .. "x " .. it.name) end
              step()
            end); return
          end
        end
      end
    end
  end
  finish(blocked and ("bags: " .. c.reserve .. " slot" .. (c.reserve == 1 and "" or "s") .. " kept free") or nil)
end
function M.Running() return run ~= nil end
function M.TakeKind(kind)
  if run then run = nil; return finish("stopped") end
  if not (_G.MailFrame and _G.MailFrame:IsShown()) then say("Open a mailbox first."); return end
  if _G.InCombatLockdown and InCombatLockdown() then say("Mail cannot be taken in combat."); return end
  run = { items = 0, gold = 0, steps = 0, tries = {}, ipred = kind }; M.Paint(); step()
end
function M.TakeAll(pred)
  if run then run = nil; return finish("stopped") end
  if not (_G.MailFrame and _G.MailFrame:IsShown()) then say("Open a mailbox first."); return end
  if _G.InCombatLockdown and InCombatLockdown() then say("Mail cannot be taken in combat."); return end
  run = { items = 0, gold = 0, steps = 0, tries = {}, pred = pred }; M.Paint(); step()
end
function M.Panel(show)
  if not ns.Modules.IsOn("mail") or not S.Get("mail", "panel") then if M.win then M.win:Hide() end return end
  if show == false then if M.win then M.win:Hide() end return end
  if not M.win then
    pcall(ns.Load, "items")    -- the verdicts use the gear comparison
    local f = ns.Window.New({ key = "mailpanel", title = "Mail", w = 360, h = 80 })
    f.rows = {}
    f.take = ns.Window.Button(f.body, "Take all", function() M.TakeAll() end, 80, 20); f.take:SetPoint("TOPLEFT", 0, 0)
    f.refresh = ns.Window.Button(f.body, "Refresh", function() M.Paint() end, 70, 20); f.refresh:SetPoint("LEFT", f.take, "RIGHT", 6, 0)
    f.take:HookScript("OnEnter", function(s) if GameTooltip then GameTooltip:SetOwner(s, "ANCHOR_BOTTOM"); GameTooltip:SetText("Take all"); GameTooltip:AddLine("Takes gold and items from every letter you want (see Settings) and keeps " .. S.Get("mail", "reserve") .. " bag slots free. Cash-on-delivery letters are never taken.", 1, 1, 1, true); GameTooltip:Show() end end)
    f.take:HookScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    M.win = f
  end
  M.win:Show(); M.Paint()
end
-- ---------- remembered subject ----------
-- When you mail the same person again and leave the subject empty, the subject you used last time for them is put in. It only fills an empty box; you can type over it.
local function subjects() AzerothMentor5DB.m = AzerothMentor5DB.m or {}; local d = AzerothMentor5DB.m.mailSubjects or {}; AzerothMentor5DB.m.mailSubjects = d; d.by = d.by or {}; d.n = d.n or 0; return d end
function M.Remember(to, subject)
  if not (ns.Modules.IsOn("mail") and S.Get("mail", "subject") ~= false) then return end
  to, subject = A.Str(to), A.Str(subject); if not (to and subject) or to == "" or subject == "" then return end
  local d, k = subjects(), to:lower()
  if d.by[k] == nil then d.n = d.n + 1; if d.n > 60 then d.by = {}; d.n = 1 end end   -- a short list: the newest 60 people
  d.by[k] = subject
  d.recent = d.recent or {}
  for i = #d.recent, 1, -1 do if d.recent[i]:lower() == k then table.remove(d.recent, i) end end
  table.insert(d.recent, 1, to); while #d.recent > 8 do table.remove(d.recent) end
end
function M.Recent() return subjects().recent or {} end
function M.Recall(to) to = A.Str(to); if not to or to == "" then return nil end return subjects().by[to:lower()] end
function M.FillSubject()
  if not (ns.Modules.IsOn("mail") and S.Get("mail", "subject") ~= false) then return false end
  local nb, sb = _G.SendMailNameEditBox, _G.SendMailSubjectEditBox
  if not (nb and sb and nb.GetText and sb.GetText and sb.SetText) then return false end
  if (sb:GetText() or "") ~= "" then return false end
  local sub = M.Recall(nb:GetText()); if not sub then return false end
  sb:SetText(sub); return true
end
local hooked
function M.Hook()
  if hooked or not _G.hooksecurefunc then return end
  hooked = true
  if ns.MailSend then ns.MailSend.Hook() end
  if _G.hooksecurefunc and _G.MailFrameTab_OnClick then pcall(_G.hooksecurefunc, "MailFrameTab_OnClick", function(_, id) if (id or (_G.PanelTemplates_GetSelectedTab and _G.PanelTemplates_GetSelectedTab(_G.MailFrame))) == 2 and ns.MailSaved then ns.MailSaved.Opened() end end) end
  if ns.MailInbox then ns.MailInbox.Hook() end
  for _, fn in ipairs({ { _G, "SendMail" }, { _G.C_Mail, "SendMail" } }) do
    if type(fn[1]) == "table" and type(fn[1][fn[2]]) == "function" then pcall(_G.hooksecurefunc, fn[1], fn[2], function(to, subject) M.Remember(to, subject); if ns.MailSaved then ns.MailSaved.OnSend(to) end end) end
  end
  local nb = _G.SendMailNameEditBox
  if nb and nb.HookScript then for _, sc in ipairs({ "OnEditFocusLost", "OnTabPressed", "OnEnterPressed" }) do pcall(nb.HookScript, nb, sc, function() M.FillSubject() end) end end
end
-- 5.0.411: a card when mail waiting on one of your OTHER characters is about to expire (read from what each mailbox held when you last opened it)
local warnShown = false
function M.WarnExpiry()
  if not ns.Modules.IsOn("mail") then return end
  local function hide() if warnShown then ns.Dock.Hide("mailwarn"); warnShown = false end end
  if not S.Get("mail", "warn") then hide(); return end
  local mem = M.Memory(); local now = (_G.time and _G.time()) or 0
  local p = ns.State and ns.State.Player and ns.State.Player() or {}
  local limit = tonumber(S.Get("mail", "warnDays")) or 3
  local rows = {}
  for _, r in pairs(mem) do
    if type(r) == "table" and r.soon and r.name and r.name ~= p.name then
      local left = r.soon - (now - (r.t or now)) / 86400
      if left <= limit then rows[#rows + 1] = { left = left, name = r.name } end
    end
  end
  if #rows == 0 then hide(); return end
  table.sort(rows, function(a, b) return a.left < b.left end)
  local lines = {}
  for i, e in ipairs(rows) do
    if i > 5 then break end
    lines[#lines + 1] = { type = "warn", text = ("%s: %s"):format(e.name, e.left < 0 and "mail may be gone already" or (e.left < 1 and "mail expires in under a day" or ("mail expires in " .. math.floor(e.left) .. " day" .. (math.floor(e.left) == 1 and "" or "s")))) }
  end
  ns.Dock.Show("mailwarn", { title = "Mail expiring", icon = M.Icon(), w = 300, rows = lines, tip = "Letters waiting on another of your characters are about to expire. Log in on it and collect them. Right-click to snooze.",
    lineTypes = { { key = "warn", label = "Which character" } } })
  warnShown = true
end
-- 5.0.500: clicking the minimap mail icon shows what this mailbox held the last time you opened it (letters, gold, the items with counts), and who has written since
local function agoText(t) local d = (_G.time and _G.time() or 0) - (tonumber(t) or 0); if d < 90 then return "just now" elseif d < 5400 then return math.floor(d / 60 + .5) .. " min ago" elseif d < 172800 then return math.floor(d / 3600 + .5) .. " h ago" end return math.floor(d / 86400) .. " days ago" end
function M.ShowKnown()
  local guid = _G.UnitGUID and _G.UnitGUID("player"); local r
  for k, v in pairs(M.Memory() or {}) do if type(v) == "table" and ((guid and k == guid) or false) then r = v end end
  if not r then local pn = ns.State and ns.State.Player and ns.State.Player().name; for _, v in pairs(M.Memory() or {}) do if type(v) == "table" and v.name == pn then r = v end end end
  local rows = {}
  local who = M.Senders()
  if #who > 0 then rows[#rows + 1] = { type = "new", icon = "Interface/Icons/INV_Letter_15", text = "|cffffd060New mail from:|r " .. table.concat(who, ", ") .. (M.HasMail() and "" or " (none now)") } end
  if r then
    rows[#rows + 1] = { type = "seen", text = ("Last opened %s: %d letter%s%s"):format(agoText(r.t), r.n or 0, (r.n or 0) == 1 and "" or "s", (r.gold or 0) > 0 and (", " .. A.Money(r.gold)) or "") }
    local items = {}
    for n, c in pairs(r.items or {}) do items[#items + 1] = { n, c } end
    table.sort(items, function(a, b) if a[2] ~= b[2] then return a[2] > b[2] end return a[1] < b[1] end)
    for i = 1, math.min(#items, 12) do rows[#rows + 1] = { type = "item", text = ("%s |cffc8c8c8x%d|r"):format(items[i][1], items[i][2]) } end
    if #items > 12 then rows[#rows + 1] = { type = "item", text = ("|cffc8c8c8+ %d more kinds of item|r"):format(#items - 12) } end
    if #items == 0 and (r.n or 0) > 0 then rows[#rows + 1] = { type = "item", text = "|cffc8c8c8No items, only letters or gold.|r" } end
  else
    rows[#rows + 1] = { type = "seen", text = "|cffc8c8c8This mailbox has not been opened yet, so what is in it is unknown.|r" }
  end
  if M.HasMail() then rows[#rows + 1] = { type = "hint", text = "|cffc8c8c8Anything new is not counted until you open the mailbox.|r" } end
  ns.Dock.Show("mailknown", { force = true, title = "Mailbox", icon = M.Icon(), w = 300, rows = rows, tip = "What this character's mailbox held when you last opened it. Right-click to snooze.",
    lineTypes = { { key = "new", label = "New mail" }, { key = "seen", label = "Last opened" }, { key = "item", label = "Items" }, { key = "hint", label = "Note" } } })
end
local function hookIcon()
  local fr = _G.MiniMapMailFrame or (_G.MinimapCluster and _G.MinimapCluster.IndicatorFrame and _G.MinimapCluster.IndicatorFrame.MailFrame) or _G.MiniMapMailIcon
  if fr and fr.HookScript and not fr.am5mail then fr.am5mail = true; pcall(fr.HookScript, fr, "OnMouseUp", function(_, b) if b == "LeftButton" or b == nil then M.ShowKnown() end end) end
end
function M.OnLogin() ns.Sched.After(6, M.Check); ns.Sched.After(8, M.WarnExpiry); ns.Sched.After(7, hookIcon) end        -- the game needs a few seconds after login to know
-- 5.0.271: every character remembers what is in its mailbox whenever it is opened or changes, whichever tab or window is showing (it used to be saved
-- only while the Inbox tab of the Mentor Mail window was painted, so a character that used another tab or the plain mail panel never showed on the Characters tab)
local function remember()
  local ok, list = pcall(M.Read); if ok and type(list) == "table" then local g, e = pcall(M.RememberBox, list); if not g then M.rememberErr = tostring(e) end end
end
function M.OnEvent(ev)
  if ev == "MAIL_CLOSED" then remember(); ns.Sched.After(1, M.WarnExpiry) end
  if ev == "MAIL_SHOW" or ev == "MAIL_INBOX_UPDATE" then ns.Ev.Coalesce("mailremember", 1, remember) end
  if ev == "MAIL_SHOW" then M.Hook(); if ns.MailInbox and ns.MailInbox.On() then M.Panel(false); ns.MailInbox.Open() else M.Panel(true) end
  elseif ev == "MAIL_CLOSED" then run = nil; M.Panel(false); if ns.MailInbox then ns.MailInbox.Close() end; ns.Ev.Coalesce("mailcheck", 2, M.Check)
  elseif ev == "MAIL_INBOX_UPDATE" then if M.win and M.win:IsShown() then ns.Ev.Coalesce("mailpaint", .5, M.Paint) end; if ns.MailInbox then ns.Ev.Coalesce("mailinbox", .4, ns.MailInbox.Paint) end ns.Ev.Coalesce("mailcheck", 2, M.Check)
  else ns.Ev.Coalesce("mailcheck", 2, M.Check) end
end
function M.Preview()
  ns.Preview.Show("mail", "Mail card preview", function(p)
    p:Box(0, 0, 300, 54, .09, .09, .12, .96); p:Icon(6, 6, 24, M.Icon()); p:Text(36, 6, "You have mail", 1, 1, 1); p:Text(36, 24, "New mail from Sample.", .8, .8, .85, 255)
  end)
end
S.Define("mail", {
  { key = "clickTake", default = true, kind = "check", label = "Right-click", tip = "Click opens, right-click collects. On: left-click a letter in the Mentor mail window opens it and lists its attachments so you can take each item (and the gold) on its own, right-click collects everything in it, Shift-click selects, Ctrl-click only reads. Off: click selects and reads, right-click returns to sender.", tab = "Card" },
  { key = "pickAt", default = "right-down", kind = "choice", label = "Contents", tip = "Where the letter contents window opens. Right-clicking a letter opens its contents. Choose where: below or above the mailbox window, or beside it on the right or left growing downwards or upwards from the mailbox's top or bottom edge. If there is no room on screen it opens on the other side. Free keeps it wherever you moved it.", choices = { { "right-down", "Right side, growing down" }, { "right-up", "Right side, growing up" }, { "left-down", "Left side, growing down" }, { "left-up", "Left side, growing up" }, { "below", "Below the mailbox" }, { "above", "Above the mailbox" }, { "free", "Free (where I put it)" } }, tab = "Card", preview = true },
  { key = "more", default = true, kind = "check", label = "Over 12", tip = "Send more than 12 items (more letters). While the Send tab is open and the 12 slots are full, right-click more bag items to keep them waiting. Send all letters then mails them as extra letters to the same person. Nothing is sent until you press the button.", tab = "Send" },
  { key = "saved", default = true, kind = "check", label = "Saved list", tip = "After you mail an item to one of your own characters, Mail remembers the item and the character on a saved list. You can also add wanted items by hand.", tab = "Saved" },
  { key = "auto", default = true, kind = "check", label = "Auto-add", tip = "Add saved items when Send opens. When the Send tab opens, items on the saved list that are in your bags (extra bags too) go into the send slots for their character. Nothing is sent until you press Send.", tab = "Saved" },
  { key = "s_icon", default = true, kind = "check", label = "Line: item icon", tip = "Shows the item's picture at the start of each saved-list line. Hover it for the item tooltip.", tab = "Saved" },
  { key = "s_char", default = true, kind = "check", label = "Line: character", tip = "Shows which character each saved item goes to, in their class colour.", tab = "Saved" },
  { key = "s_count", default = true, kind = "check", label = "Line: in bags", tip = "Shows how many of the item are in your bags right now.", tab = "Saved" },
  { key = "subject", default = true, kind = "check", label = "Keep subject", tip = "Remember the subject. When you mail the same person again and leave the subject empty, the subject you used last time for them is filled in. You can type over it.", tab = "Send" },
  { key = "card", default = true, kind = "check", label = "New-mail card", tip = "A card in the dock while you have unread mail. Right-click it to snooze.", tab = "Card" },
  { key = "warn", default = true, kind = "check", label = "Expiry warning", tip = "Warn before mail expires. At login, a card names any of your other characters whose waiting mail runs out within the days below (from what its mailbox held when you last opened it). Right-click the card to snooze it.", tab = "Card" },
  { key = "warnDays", default = 3, kind = "slider", min = 1, max = 7, step = 1, label = "Warn days", tip = "Warn when mail on another character has this many days left or fewer.", tab = "Card" },
  { key = "icon", default = "letter", kind = "choice", label = "Card icon", tip = "The picture on the mail card. The preview shows it.", choices = { { "letter", "Letter" }, { "sealed", "Sealed letter" }, { "parcel", "Parcel" }, { "note", "Note" } }, tab = "Card" },
  { key = "panel", default = true, kind = "check", label = "Mail panel", tip = "A panel beside the mailbox with a one-line verdict per letter and a Take all button. It never sends anything.", tab = "Panel" },
  { key = "gold", default = true, kind = "check", label = "Take all: gold", tip = "Take all collects gold from letters.", tab = "Panel" },
  { key = "ah", default = true, kind = "check", label = "Auction letters", tip = "Take all: auction letters. Take all collects sold gold, bought items and returned items from the auction house.", tab = "Panel" },
  { key = "items", default = true, kind = "check", label = "Take all: items", tip = "Take all collects items from ordinary letters. Cash-on-delivery letters are never taken.", tab = "Panel" },
  { key = "replace", default = true, kind = "check", label = "Replace inbox", tip = "Replace the game's inbox. Opens Mentor's inbox (one row per letter, filters, search, read pane, take, return, delete) instead of the game's. The game's mailbox is only hidden and comes back on its Send tab, or when this is off.", tab = "Inbox" },
  { key = "p_icon", default = true, kind = "check", label = "Line: item icon", tip = "Shows the item's picture (or a coin / letter) at the start of each line in the mail panel. Hover a line for the item tooltip.", tab = "Panel" },
  { key = "p_kind", default = true, kind = "check", label = "Line: verdict", tip = "Shows the coloured verdict (Upgrade for you, Gold, Sold...) on each line.", tab = "Panel" },
  { key = "p_sender", default = true, kind = "check", label = "Line: sender", tip = "Shows who the letter is from on each line.", tab = "Panel" },
  { key = "p_days", default = false, kind = "check", label = "Line: days left", tip = "Shows how many days are left before the letter expires.", tab = "Panel" },
  { key = "reserve", default = 2, kind = "slider", min = 0, max = 10, step = 1, label = "Free slots", tip = "Bag slots to keep free. Take all stops when only this many bag slots are free.", tab = "Panel" },
})
ns.Mark("Helpers/Mail")

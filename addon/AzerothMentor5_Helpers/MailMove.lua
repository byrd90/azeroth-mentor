-- Mail usual: a small window beside the mailbox. It learns what you usually send to each person (read from the attachments when you press Send) and,
-- when that name is in the Send tab's "To" box, lists those items with how many you carry. "Attach usual" puts them on the letter (12 slots; the rest wait in
-- Mentor Mail's extra letters). Nothing is sent: you still press Send. Works only while the mailbox is open; nothing runs otherwise.
local ns = AzerothMentor5NS
local MM = {}
ns.MailMove = MM
local S, A, W = ns.Settings, ns.Api, ns.Window
local function get(k) return S.Get("mailmove", k) end
local function db() AzerothMentor5DB.m = AzerothMentor5DB.m or {}; local d = AzerothMentor5DB.m.mailmove or {}; AzerothMentor5DB.m.mailmove = d; d.to = d.to or {}; return d end
local function api(n) return _G[n] or (_G.C_Mail and _G.C_Mail[n]) end
local function say(t) ns.Say(t) end
local open, win, hooked
local MAXATT = tonumber(_G.ATTACHMENTS_MAX_SEND) or 12
local function recipient()
  local eb = _G.SendMailNameEditBox; local t = eb and eb.GetText and eb:GetText()
  if type(t) ~= "string" or A.IsSecret(t) then return nil end
  t = t:gsub("^%s+", ""):gsub("%s+$", ""); if t == "" then return nil end
  return t
end
local function key(n) return (n:gsub("%-.*$", "")):lower() end
local function attached()
  local out, link = {}, api("GetSendMailItemLink")
  if not link then return out end
  for i = 1, MAXATT do
    local l = A.Safe(link, i)
    if type(l) == "string" and not A.IsSecret(l) then local id = tonumber(l:match("item:(%d+)")); if id then out[#out + 1] = id end end
  end
  return out
end
-- learning: the items on a letter count once for that person each time you send it
local function learn(to)
  if not (open and get("learn") ~= false) or type(to) ~= "string" or to == "" then return end
  local ids = attached(); if #ids == 0 then return end
  local e = db().to[key(to)] or { name = to, items = {} }; db().to[key(to)] = e; e.name = to
  local seen = {}
  for _, id in ipairs(ids) do if not seen[id] then seen[id] = true; e.items[id] = (e.items[id] or 0) + 1 end end
end
local function usual(to)
  local e = to and db().to[key(to)]; local out = {}
  if not e then return out end
  local need = tonumber(get("times")) or 2
  for id, n in pairs(e.items) do if n >= need then out[#out + 1] = { id = id, n = n } end end
  table.sort(out, function(a, b) if a.n ~= b.n then return a.n > b.n end return a.id < b.id end)
  return out
end
-- 5.0.622: an item the game has not loaded yet has no name or picture ("item 732" with a question mark). Ask the game for it and say so, so the card can
-- paint again a moment later with the real name.
local missing
local function nameOf(id)
  local n = ns.Api.Old.GetItemInfo and A.Safe(ns.Api.Old.GetItemInfo, id)
  if type(n) == "string" then return n end
  missing = true
  if _G.C_Item and _G.C_Item.RequestLoadItemDataByID then pcall(_G.C_Item.RequestLoadItemDataByID, id) end
  return "|cff9a9a9aloading...|r"
end
local function slotsOf(id)
  local list = {}
  A.EachBagSlot(function(bag, slot, info) local i = info.id or tonumber(tostring(info.link or ""):match("item:(%d+)")); if i == id and not info.locked then list[#list + 1] = { bag, slot, id } end end)
  return list
end
local function usedSlots() local n, gi = 0, api("GetSendMailItem"); if gi then for i = 1, MAXATT do local nm = A.Safe(gi, i); if type(nm) == "string" and nm ~= "" then n = n + 1 end end end return n end
local run
function MM.Attach()
  if not open then say("Open the mailbox first."); return end
  if run then return end
  local C = _G.C_Container; local use = (C and C.UseContainerItem) or _G.UseContainerItem
  if not use then say("This game version has no item-use call Mail usual can use."); return end
  local to = recipient(); if not to then say("Type who the letter is for first."); return end
  local todo = {}
  for _, u in ipairs(usual(to)) do if not (ns.Items and ns.Items.Locked(u.id)) then for _, s in ipairs(slotsOf(u.id)) do todo[#todo + 1] = s end end end
  if #todo == 0 then say("Nothing usual for " .. to .. " in your bags."); return end
  run = true
  local i, staged = 0, 0
  local function step()
    i = i + 1
    if i > #todo or i > 60 or not open then
      run = nil; if staged > 0 then say(("%d more items wait for the extra letters (Send all letters)."):format(staged)) end
      if win then win:Paint() end return
    end
    local b, s = todo[i][1], todo[i][2]
    -- 5.0.595: the list was made a moment ago; attach only if the same item still sits in that slot (a bag sort or a move must never attach something else)
    local ci = _G.C_Container and _G.C_Container.GetContainerItemInfo and A.Safe(_G.C_Container.GetContainerItemInfo, b, s)
    local same = type(ci) ~= "table" or ci.itemID == nil or ci.itemID == todo[i][3]
    if not same then -- skip it
    elseif usedSlots() < MAXATT then pcall(use, b, s)
    elseif ns.MailSend and ns.MailSend.Stage and ns.MailSend.Stage(b, s) then staged = staged + 1 end
    ns.Sched.After(.2, step)
  end
  step()
end
function MM.Forget()
  local to = recipient(); if to and db().to[key(to)] then db().to[key(to)] = nil; say("Forgot what you usually send " .. to .. ".") end
  if win then win:Paint() end
end
local function build()
  if win then return win end
  local f = W.New({ key = "mailmove", title = "Mail usual", w = 290, h = 150 })
  f.to = f.body:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall"); f.to:SetPoint("TOPLEFT", 9, -4); f.band = CreateFrame("Frame", nil, f.body); f.band:SetFrameLevel(math.max(1, f.body:GetFrameLevel())); f.band:SetSize(262, 20); f.band:SetPoint("TOPLEFT", 0, 0); f.rb = {}
  f.rows, f.ico = {}, {}
  for i = 1, 8 do
    local fs = f.body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); fs:SetJustifyH("LEFT"); fs:SetWordWrap(false); fs:SetWidth(230); f.rows[i] = fs
    local t = f.body:CreateTexture(nil, "ARTWORK"); t:SetSize(16, 16); t:SetTexCoord(.07, .93, .07, .93); f.ico[i] = t
  end
  f.none = f.body:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); f.none:SetWidth(262); f.none:SetJustifyH("LEFT")
  f.att = W.Button(f.body, "Attach usual", function() MM.Attach() end, 130, 20); f.att:SetPoint("BOTTOMLEFT", 0, 0)
  W.Tip(f.att, "Attach usual", "Puts the items you usually send this person on the letter (12 fit; the rest wait for Mentor Mail's extra letters). Nothing is sent until you press Send.", "ANCHOR_TOP")
  f.fg = W.Button(f.body, "Forget", function() MM.Forget() end, 80, 20); f.fg:SetPoint("LEFT", f.att, "RIGHT", 4, 0)
  W.Tip(f.fg, "Forget", "Removes what Mentor learned you send this person.", "ANCHOR_TOP")
  function f:Paint()
    local to = recipient(); local list = usual(to)
    missing = nil
    self.to:SetText(to and ("To: |cffffffff" .. to .. "|r") or "|cff9a9a9aType a name in the Send tab|r")
    W.Dress(self.band, { head = true }); local y = 24
    for i = 1, 8 do
      local u = list[i]
      if u then
        local tx = (_G.C_Item and _G.C_Item.GetItemIconByID and A.Safe(_G.C_Item.GetItemIconByID, u.id)) or (ns.Api.Old.GetItemIcon and A.Safe(ns.Api.Old.GetItemIcon, u.id))
        self.ico[i]:ClearAllPoints(); local rb = self.rb[i]; if not rb then rb = CreateFrame("Frame", nil, self.body); rb:SetFrameLevel(math.max(1, self.body:GetFrameLevel())); rb:SetSize(262, 20); self.rb[i] = rb end
        rb:ClearAllPoints(); rb:SetPoint("TOPLEFT", 0, -y + 2); W.Dress(rb, { i = i, edge = (A.ItemCount(u.id) or 0) > 0 and { .4, .9, .5 } or { .42, .44, .5 } }); rb:Show()
        self.ico[i]:SetPoint("TOPLEFT", 7, -y); self.ico[i]:SetTexture(tx or "Interface\\Icons\\INV_Misc_QuestionMark"); self.ico[i]:Show()
        self.rows[i]:ClearAllPoints(); self.rows[i]:SetPoint("TOPLEFT", 29, -(y + 2)); self.rows[i]:SetText(("%s  |cff9a9a9ax%d in bags|r"):format(nameOf(u.id), A.ItemCount(u.id) or 0)); self.rows[i]:Show()
        y = y + 21
      else self.rows[i]:Hide(); self.ico[i]:Hide(); if self.rb[i] then self.rb[i]:Hide() end end
    end
    if #list == 0 then self.none:ClearAllPoints(); self.none:SetPoint("TOPLEFT", 9, -26); self.none:SetText(to and "Nothing learned for this name yet: send them items twice and they show here." or ""); self.none:Show(); y = 46 else self.none:Hide() end
    self.att:SetShown(#list > 0); self.fg:SetShown(to ~= nil and db().to[key(to)] ~= nil)
    self.fullH = y + 70; self:Apply()
    if missing and (self.retry or 0) < 6 and ns.Sched and ns.Sched.After then      -- names still loading: look again shortly, a few times at most
      self.retry = (self.retry or 0) + 1
      ns.Sched.After(0.7, function() if self:IsShown() then self:Paint() end end)
    elseif not missing then self.retry = nil end
  end
  win = f
  return f
end
local function repaint() if win and win:IsShown() then win:Paint() end end
-- 5.0.726: the window follows the game's mail window. The "mailbox closed" event alone left it standing.
local function shut()
  open = false; run = nil
  ns.Ev.Off("BAG_UPDATE_DELAYED", "mailmove"); ns.Ev.Off("MAIL_SEND_SUCCESS", "mailmove")
  if win then win:Hide() end
end
local function gone() local m = _G.MailFrame; return m ~= nil and m.IsShown ~= nil and not m:IsShown() end
local function follow()
  local m = _G.MailFrame; if not (m and m.HookScript) or m.am5mm then return end
  m.am5mm = true; m:HookScript("OnHide", function() if gone() then shut() end end)      -- hiding the whole screen (Alt+Z) also fires this; the mailbox is still open then
end
function MM.OnEvent(ev)
  if not ns.Modules.IsOn("mailmove") then return end
  if ev == "MAIL_SHOW" then
    open = true
    if not hooked then
      hooked = true
      local sm = (_G.C_Mail and _G.C_Mail.SendMail) and { _G.C_Mail, "SendMail" } or nil
      pcall(hooksecurefunc, "SendMail", function(to) learn(to) end)
      if sm then pcall(hooksecurefunc, sm[1], sm[2], function(to) learn(to) end) end
    end
    local eb = _G.SendMailNameEditBox
    if eb and eb.HookScript and not eb.am5mm then eb.am5mm = true; eb:HookScript("OnTextChanged", function() ns.Ev.Coalesce("mailmovetxt", .3, repaint) end) end
    ns.Ev.On("BAG_UPDATE_DELAYED", "mailmove", function() ns.Ev.Coalesce("mailmovebag", .4, repaint) end)
    ns.Ev.On("MAIL_SEND_SUCCESS", "mailmove", function() ns.Ev.Coalesce("mailmovesent", .3, repaint) end)
    if get("panel") ~= false then build():Show(); win:Paint() end
    follow(); ns.Sched.After(1, function() if open and gone() then shut() end end)      -- the open event can also arrive after the window is already gone
  elseif ev == "MAIL_CLOSED" then
    shut()
  end
end
function MM.Show() if not open then say("Open the mailbox first."); return end build():Show(); win:Paint() end
function MM.Report()
  local n, items = 0, 0
  for _, e in pairs(db().to) do n = n + 1; for _ in pairs(e.items) do items = items + 1 end end
  local to = recipient()
  return ("Mail usual check: module %s, mailbox open %s, learning %s, people remembered %d, item entries %d, name in the To box %s, usual for them %d, attach call %s, extra-letter staging %s"):format(
    tostring(ns.Modules.IsOn("mailmove")), tostring(open == true), tostring(get("learn") ~= false), n, items, tostring(to), #usual(to), tostring(((_G.C_Container and _G.C_Container.UseContainerItem) or _G.UseContainerItem) ~= nil), tostring(ns.MailSend ~= nil))
end
function MM.Preview()
  ns.Preview.Show("mailmove", "Mail usual preview", function(p)
    p:Box(0, 0, 290, 84, .05, .06, .08, .9); p:Text(8, 8, "To: Byrdsalt", 1, .82, .38, 270); p:Text(8, 28, "Peacebloom  x14 in bags", 1, 1, 1, 270); p:Text(8, 46, "Silverleaf  x9 in bags", 1, 1, 1, 270)
  end)
end
S.Define("mailmove", {
  { key = "panel", default = true, kind = "check", label = "Mail usual window", tip = "A small window beside the mailbox listing what you usually send the person in the Send tab, with an Attach usual button.", tab = "Window", preview = true },
  { key = "learn", default = true, kind = "check", label = "Learn", tip = "Remember which items you put on letters to each person (read when you press Send), so the usual list builds itself.", tab = "Window" },
  { key = "times", default = 2, kind = "slider", min = 1, max = 5, step = 1, label = "Times", tip = "An item counts as usual for a person after you have sent it to them this many times.", tab = "Window" },
})
ns.Mark("Helpers/MailMove")

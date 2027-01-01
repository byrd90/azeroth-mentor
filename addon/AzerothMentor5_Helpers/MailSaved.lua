-- MailSaved: a saved list of "this item goes to that character". The first time you mail an item to one of your own characters, Mail remembers the pair.
-- Later, when the Send tab opens, the items on the list that sit in your bags (the backpack and every extra bag) are put into the send slots for that character
-- (more than 12 wait for more letters). You can also set up wanted items by hand: pick an item from your bags, then the character. Nothing is ever sent for you.
local ns = AzerothMentor5NS
local MV = {}
ns.MailSaved = MV
local S, A, W = ns.Settings, ns.Api, ns.Window
local MAXATT = tonumber(_G.ATTACHMENTS_MAX_SEND) or 12
local win, view = nil, { tab = "list", pick = nil }
local ROWS = 9
local function on() return ns.Modules.IsOn("mail") and S.Get("mail", "saved") ~= false end
local function api(n) return _G[n] or (_G.C_Mail and _G.C_Mail[n]) end
local function say(t) ns.Say(t) end
local function db() AzerothMentor5DB.m = AzerothMentor5DB.m or {}; local d = AzerothMentor5DB.m.mailData or {}; AzerothMentor5DB.m.mailData = d; d.saved = d.saved or {}; return d.saved end
function MV.List() return db() end
local function short(n) return (tostring(n or ""):gsub("%-.*$", "")) end
-- your other characters: { name, class }
function MV.Chars()
  local out, seen = {}, {}
  local me = short(A.Str(A.Safe(_G.UnitName, "player")) or ""):lower()
  local function add(name, class) if type(name) ~= "string" or name == "" then return end local k = short(name):lower(); if k == me or seen[k] then return end seen[k] = true; out[#out + 1] = { name = short(name), class = class } end
  local pdb = _G.PolestarDB; local pc = type(pdb) == "table" and type(pdb.alts) == "table" and pdb.alts.chars
  if type(pc) == "table" then for _, e in pairs(pc) do if type(e) == "table" then add(e.name, e.class) end end end
  local d = AzerothMentor5DB and AzerothMentor5DB.alts
  if type(d) == "table" then for _, r in pairs(d) do if type(r) == "table" then add(r.name, r.classKey) end end end
  table.sort(out, function(a, b) return a.name < b.name end)
  return out
end
local function mine(to) local k = short(to):lower(); for _, c in ipairs(MV.Chars()) do if c.name:lower() == k then return c.name end end end
local function bound(bag, slot)
  local C = _G.C_Container; local r = C and C.GetContainerItemInfo and A.Safe(C.GetContainerItemInfo, bag, slot)
  return type(r) == "table" and r.isBound == true
end
-- every unbound saved item in your bags (all bags, extra bags included): { bag, slot, id, to, link, count }
local function inBags(only)
  local out, k = {}, only and short(only):lower()
  local sv = db()
  A.EachBagSlot(function(bag, slot, info)
    local e = info.id and sv[info.id]
    if e and not info.locked and not (ns.Items and ns.Items.Locked(info.id)) and (not k or short(e.to):lower() == k) and not bound(bag, slot) then out[#out + 1] = { bag = bag, slot = slot, id = info.id, to = e.to, link = info.link, count = info.count, icon = info.icon } end
  end)
  return out
end
function MV.Waiting() local n = {}; for _, r in ipairs(inBags()) do n[r.id] = (n[r.id] or 0) + r.count end return n end
-- remember what was just mailed to one of your own characters
function MV.OnSend(to)
  if not on() then return end
  local who = mine(to); if not who then return end
  local gi = api("GetSendMailItem"); if not gi then return end
  local sv, added = db(), 0
  for i = 1, MAXATT do
    local nm, id, tex = A.Safe(gi, i)
    id = tonumber(id)
    if type(nm) == "string" and nm ~= "" and id and (not sv[id] or sv[id].to ~= who) then sv[id] = { to = who, name = nm, icon = tex, t = (_G.time and _G.time()) or 0 }; added = added + 1 end
  end
  if added > 0 then say(("Saved %d item%s for %s. Mail will offer them next time."):format(added, added == 1 and "" or "s", who)); if win and win:IsShown() then MV.Paint() end end
end
local function used() local gi, n = api("GetSendMailItem"), 0; if gi then for i = 1, MAXATT do local nm = A.Safe(gi, i); if type(nm) == "string" and nm ~= "" then n = n + 1 end end end return n end
local function setTo(name)
  if ns.MailInbox and ns.MailInbox.SetTo then ns.MailInbox.SetTo(name) end
  local nb = _G.SendMailNameEditBox; if nb and nb.SetText then nb:SetText(name) end
end
-- put the saved items for one character into the send slots; the rest wait for more letters. Returns how many were added.
function MV.Fill(who, auto)
  if not on() then return 0 end
  if A.InCombat() then return 0 end
  local sf = _G.SendMailFrame; if not (sf and sf.IsShown and sf:IsShown()) and not (ns.MailInbox and ns.MailInbox.IsOn2 and ns.MailInbox.IsOn2()) then return 0 end
  if not who or who == "" then
    local nb = _G.SendMailNameEditBox; who = nb and nb.GetText and nb:GetText() or ""
    who = who:gsub("^%s+", ""):gsub("%s+$", "")
    if who == "" then   -- nobody typed yet: the character with the most waiting items
      local best, bn, cnt = nil, 0, {}
      for _, r in ipairs(inBags()) do cnt[r.to] = (cnt[r.to] or 0) + 1; if cnt[r.to] > bn then best, bn = r.to, cnt[r.to] end end
      if not best then return 0 end
      who = best; if auto then setTo(who) end
    end
  end
  local list = inBags(who); if #list == 0 then return 0 end
  local C = _G.C_Container; local pick = (C and C.PickupContainerItem) or _G.PickupContainerItem
  local click = api("ClickSendMailItemButton"); if not (pick and click) then return 0 end
  local free, n, i = MAXATT - used(), 0, 0
  local function step()
    i = i + 1; local r = list[i]; if not r then if win and win:IsShown() then MV.Paint() end return end
    if free > 0 then
      if _G.ClearCursor then ClearCursor() end
      local before = used()
      -- 5.0.596: the list was made a moment ago; pick the slot up only while it still holds that item (a bag sort or move must never attach something else)
      local gl = (C and C.GetContainerItemLink) or _G.GetContainerItemLink
      local cur = gl and A.Safe(gl, r.bag, r.slot)
      if not (type(r.link) == "string" and type(cur) == "string" and cur ~= r.link) then pcall(pick, r.bag, r.slot); pcall(click) end
      if _G.GetCursorInfo and GetCursorInfo() and _G.ClearCursor then ClearCursor() end
      -- stack check: the whole stack should arrive in the slot. If it did not, say so (the report shows how many were meant and how many arrived)
      local gi = api("GetSendMailItem")
      if gi and used() > before then
        local got
        for k = MAXATT, 1, -1 do local nm, _, _, cnt = A.Safe(gi, k); if type(nm) == "string" and nm ~= "" then got = tonumber(cnt); break end end; local want = tonumber(r.count) or 1
        if got and want > 1 and got < want then say(("Stack check: attached %d of %d %s (the stack was split by the game, not by Mentor's list)."):format(got, want, tostring(r.link or "items"))) end
      end
      free = free - 1; n = n + 1
    elseif ns.MailSend then ns.MailSend.Stage(r.bag, r.slot) end
    ns.Sched.After(0.12, step)
  end
  step()
  if not auto then say(("Added %d saved item%s for %s."):format(#list, #list == 1 and "" or "s", who)) end
  return #list
end
-- the Send tab just opened
-- the other character with saved items waiting in your bags (not the one in the To box): name, count
function MV.NextChar(cur)
  local k, cnt, best, bn = short(cur or ""):lower(), {}, nil, 0
  for _, r in ipairs(inBags()) do
    if short(r.to):lower() ~= k then cnt[r.to] = (cnt[r.to] or 0) + 1; if cnt[r.to] > bn then best, bn = r.to, cnt[r.to] end end
  end
  return best, bn
end
-- every character with saved items waiting in your bags: { name, class, n }, most items first
local function classOf0(name) for _, c in ipairs(MV.Chars()) do if c.name:lower() == short(name):lower() then return c.class end end end
function MV.Waiting2()
  local cnt, out = {}, {}
  local items = {}
  for _, r in ipairs(inBags()) do
    cnt[r.to] = (cnt[r.to] or 0) + 1
    local l = items[r.to] or {}; items[r.to] = l
    local f; for _, x in ipairs(l) do if x.id == r.id then f = x end end
    if f then f.n = f.n + (r.count or 1) else l[#l + 1] = { id = r.id, icon = r.icon, n = r.count or 1 } end
  end
  for who, n in pairs(cnt) do out[#out + 1] = { name = who, n = n, class = classOf0(who), items = items[who] } end
  table.sort(out, function(a, b) if a.n ~= b.n then return a.n > b.n end return a.name < b.name end)
  return out
end
-- start a new mail for that character: To box set, their saved items added
function MV.StartNext(cur)
  local who = MV.NextChar(cur); if not who then return false end
  setTo(who); MV.Fill(who, true); return who
end
-- title-bar icon for Auto-add (a window's cog sits at its right; the icon goes just left of it): bright when on, grey when off
function MV.TitleIcon(f)
  if f.autoBtn or not (f.head and f.opt) then return end
  local b = W.Button(f.head, "", function() MV.ToggleAuto() end, 26, 18); b:SetPoint("RIGHT", f.opt, "LEFT", -4, 0); b.flat = true
  b.tex = b:CreateTexture(nil, "OVERLAY"); b.tex:SetSize(16, 16); b.tex:SetPoint("CENTER"); b.tex:SetTexture("Interface\\AddOns\\AzerothMentor5\\Media\\Auto")
  b:HookScript("OnEnter", function(s) if GameTooltip then GameTooltip:SetOwner(s, "ANCHOR_BOTTOM"); GameTooltip:SetText("Auto-add: " .. (MV.AutoOn() and "On" or "Off")); GameTooltip:AddLine("On: saved items go into the send slots by themselves when the Send tab opens. Click to turn it " .. (MV.AutoOn() and "off" or "on") .. ".", 1, 1, 1, true); GameTooltip:Show() end end)
  b:HookScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
  f.autoBtn = b; MV.PaintIcons()
end
local icons = {}
function MV.PaintIcons()
  for f in pairs(icons) do if f.autoBtn then if MV.AutoOn() then f.autoBtn.tex:SetVertexColor(.45, 1, .55); f.autoBtn.tex:SetAlpha(1) else f.autoBtn.tex:SetVertexColor(.6, .6, .65); f.autoBtn.tex:SetAlpha(.55) end end end
end
function MV.AddIcon(f) icons[f] = true; MV.TitleIcon(f); MV.PaintIcons() end
function MV.AutoOn() return S.Get("mail", "auto") ~= false end
function MV.ToggleAuto() S.Set("mail", "auto", not MV.AutoOn()); MV.PaintIcons() end
function MV.Opened()
  if not (on() and S.Get("mail", "auto") ~= false) then return end
  ns.Sched.After(0.4, function() if used() == 0 then MV.Fill(nil, true) end end)
end
function MV.Add(id, who, name, icon)
  if not (id and who) then return end
  db()[id] = { to = who, name = name, icon = icon, t = (_G.time and _G.time()) or 0, hand = true }
end
function MV.Remove(id) db()[id] = nil end

-- ---------- the window ----------
local function classHex(c) local cc = c and _G.RAID_CLASS_COLORS and _G.RAID_CLASS_COLORS[c]; return cc and ("|cff%02x%02x%02x"):format(math.floor(cc.r * 255), math.floor(cc.g * 255), math.floor(cc.b * 255)) or "|cffbfc2cc" end
local function classOf(name) for _, c in ipairs(MV.Chars()) do if c.name:lower() == short(name):lower() then return c.class end end end
local function tipItem(b, id)
  b:SetScript("OnEnter", function(s) if _G.GameTooltip and id then GameTooltip:SetOwner(s, "ANCHOR_RIGHT"); pcall(GameTooltip.SetHyperlink, GameTooltip, "item:" .. id); GameTooltip:Show() end end)
  b:SetScript("OnLeave", function() if _G.GameTooltip then GameTooltip:Hide() end end)
end
local function build()
  local f = W.New({ key = "mailsaved", title = "Saved list", w = 380, h = 330 })
  f.tabL = W.Button(f.body, "Saved", function() view.tab = "list"; view.pick, view.off = nil, 0; MV.Paint() end, 80, 20); f.tabL:SetPoint("TOPLEFT", 0, 0)
  f.tabA = W.Button(f.body, "Add item", function() view.tab = "add"; view.pick, view.off = nil, 0; MV.Paint() end, 90, 20); f.tabA:SetPoint("LEFT", f.tabL, "RIGHT", 6, 0)
  f.fill = W.Button(f.body, "Add to mail", function() MV.Fill(nil, false) end, 100, 20); f.fill:SetPoint("TOPRIGHT", 0, 0)
  MV.AddIcon(f)
  W.Tip(f.fill, "Add to mail", "Puts the saved items from your bags into the send slots for the character in the To box (or the one with the most waiting). Nothing is sent until you press Send.", "ANCHOR_BOTTOM")
  f.note = f.body:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); f.note:SetPoint("TOPLEFT", 0, -26); f.note:SetWidth(360); f.note:SetJustifyH("LEFT")
  f.body:EnableMouseWheel(true); f.body:SetScript("OnMouseWheel", function(_, d) view.off = math.max(0, (view.off or 0) - d * 3); MV.Paint() end)      -- 5.0.830: more than nine saved items could not be reached
  f.rows = {}
  for i = 1, ROWS do
    local r = CreateFrame("Frame", nil, f.body); r:SetSize(360, 24); r:SetPoint("TOPLEFT", 0, -44 - (i - 1) * 26)
    r.btn = CreateFrame("Button", nil, r); r.btn:SetSize(22, 22); r.btn:SetPoint("LEFT", 6, 0)
    r.icon = r.btn:CreateTexture(nil, "ARTWORK"); r.icon:SetAllPoints(); r.icon:SetTexCoord(.07, .93, .07, .93)
    r.sel = r.btn:CreateTexture(nil, "OVERLAY"); r.sel:SetPoint("TOPLEFT", -2, 2); r.sel:SetPoint("BOTTOMRIGHT", 2, -2); r.sel:SetColorTexture(1, .82, .2, .5); r.sel:Hide()
    r.a = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); r.a:SetPoint("LEFT", 34, 0); r.a:SetWidth(262); r.a:SetJustifyH("LEFT"); r.a:SetWordWrap(false)
    r.b = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); r.b:SetPoint("LEFT", 30, 0); r.b:SetWidth(200); r.b:SetJustifyH("LEFT"); r.hico = r:CreateTexture(nil, "ARTWORK"); r.hico:SetSize(18, 18); r.hico:SetPoint("LEFT", 7, 0)
    r.c = r:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); r.c:SetPoint("LEFT", 304, 0); r.c:SetWidth(30); r.c:SetJustifyH("RIGHT")
    r.x = W.Button(r, "x", function(s) if s.id then MV.Remove(s.id); MV.Paint() end end, 20, 18); r.x:SetPoint("RIGHT", 0, 0)
    W.Tip(r.x, "Remove", "Takes this item off the saved list. Mail will stop adding it.", "ANCHOR_LEFT")
    r.btn:SetScript("OnClick", function(s) if view.tab == "add" then view.pick = s.entry; MV.Paint() end end)
    f.rows[i] = r
  end
  f.chips = {}
  for i = 1, 10 do
    local b = W.Button(f.body, "", function(s) if s.name and view.pick then MV.Add(view.pick.id, s.name, view.pick.name, view.pick.icon); view.tab = "list"; view.pick = nil; MV.Paint() end end, 84, 18)
    b:SetPoint("TOPLEFT", ((i - 1) % 4) * 90, -44 - ROWS * 26 - 22 - math.floor((i - 1) / 4) * 20); b:Hide(); f.chips[i] = b
  end
  f.chipNote = f.body:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); f.chipNote:SetPoint("TOPLEFT", 0, -44 - ROWS * 26 - 4)
  return f
end
function MV.Paint()
  if not win then return end
  local f = win
  f.tabL:SetLabel(view.tab == "list" and "|cffffd060Saved|r" or "Saved"); f.tabA:SetLabel(view.tab == "add" and "|cffffd060Add item|r" or "Add item")
  local showI, showC, showN = S.Get("mail", "s_icon") ~= false, S.Get("mail", "s_char") ~= false, S.Get("mail", "s_count") ~= false
  local rows = {}
  if view.tab == "list" then
    local w = MV.Waiting()
    for id, e in pairs(db()) do rows[#rows + 1] = { id = id, e = e, n = w[id] or 0 } end
    table.sort(rows, function(a, b) if a.e.to ~= b.e.to then return a.e.to < b.e.to end return (a.e.name or "") < (b.e.name or "") end)
    f.total = #rows
    if showC then      -- a heading for each character: the name once, not on every line
      local out, cur = {}, nil
      for _, r in ipairs(rows) do if not cur or cur.head ~= r.e.to then cur = { head = r.e.to, k = 0, n = 0 }; out[#out + 1] = cur end cur.k = cur.k + 1; cur.n = cur.n + r.n; out[#out + 1] = r end
      rows = out
    end
    f.note:SetText(#rows == 0 and "Empty. Mail an item to one of your characters and it is saved here, or use Add item." or ((f.total or #rows) .. " items" .. (#rows > ROWS and ", scroll for more" or ". Mail adds them when the Send tab opens")))
    f.chipNote:SetText("")
  else
    local seen = {}
    A.EachBagSlot(function(bag, slot, info)
      if info.id and not seen[info.id] and not db()[info.id] and not bound(bag, slot) then
        seen[info.id] = true; local nm = ns.Api.Old.GetItemInfo and A.Safe(ns.Api.Old.GetItemInfo, info.link)
        rows[#rows + 1] = { id = info.id, e = { name = type(nm) == "string" and nm or ("item " .. info.id), icon = info.icon }, n = info.count }
      end
    end)
    table.sort(rows, function(a, b) return (a.e.name or "") < (b.e.name or "") end)
    f.note:SetText(view.pick and ("Now pick who gets " .. (view.pick.name or "it") .. ".") or "Pick an item from your bags, then a character.")
    f.chipNote:SetText(view.pick and "" or "")
  end
  local off = math.max(0, math.min(view.off or 0, #rows - ROWS)); view.off = off
  for i, r in ipairs(f.rows) do
    local d = rows[off + i]
    if d and d.head then
      local cl = classOf(d.head); local c = W.ClassRGB(cl) or { .7, .74, .8 }
      r:Show(); r.btn:Hide(); r.x:Hide(); r.sel:Hide(); r.a:SetText(""); r.hico:SetTexture(W.ClassIcon(cl) or "Interface\\Icons\\INV_Letter_15"); r.hico:Show(); r.b:SetText(d.head .. "  |cff9aa0ae" .. d.k .. "|r"); r.b:SetTextColor(c[1], c[2], c[3]); r.c:SetText(d.n > 0 and ("|cff55e070" .. d.n .. "|r") or "")
      W.Dress(r, { head = true, rgb = c })
    elseif not d then r:Hide() else
      r.hico:Hide(); W.Dress(r, { i = i, glow = d.n > 0 and view.tab == "list" and { .35, .9, .45 } or nil })
      r:Show(); r.btn.entry = { id = d.id, name = d.e.name, icon = d.e.icon }; tipItem(r.btn, d.id)
      if showI then r.icon:SetTexture(d.e.icon); r.btn:Show() else r.btn:Show(); r.icon:SetTexture(nil) end
      local q = tonumber((select(3, A.ItemInfo(d.id)))); local qc = q and q > 1 and _G.ITEM_QUALITY_COLORS and _G.ITEM_QUALITY_COLORS[q]; r.a:SetText(d.e.name or ("item " .. d.id)); if qc then r.a:SetTextColor(qc.r, qc.g, qc.b) else r.a:SetTextColor(.92, .93, .96) end
      if view.tab == "list" then
        r.b:SetText(""); r.c:SetText(showN and (d.n > 0 and ("|cff55e070" .. d.n .. "|r") or "|cff808080-|r") or "")
        r.x.id = d.id; r.x:Show(); r.sel:Hide()
      else
        r.b:SetText(""); r.c:SetText(showN and tostring(d.n) or ""); r.x:Hide(); r.sel:SetShown(view.pick and view.pick.id == d.id)
      end
    end
  end
  local chars = MV.Chars()
  for i, b in ipairs(f.chips) do
    local c = chars[i]
    if view.tab == "add" and view.pick and c then b.name = c.name; b:SetLabel(classHex(c.class) .. c.name:sub(1, 12) .. "|r"); b:Show() else b.name = nil; b:Hide() end
  end
  f.fill:SetShown(view.tab == "list")
  f.fullH = 44 + ROWS * 26 + 42 + (view.tab == "add" and view.pick and 66 or 0); f:Apply()
end
function MV.Open()
  if not ns.Modules.IsOn("mail") then return end
  win = win or build(); view.tab = "list"; view.pick = nil; MV.Paint(); win:Show()
end
function MV.Status() local n = 0; for _ in pairs(db()) do n = n + 1 end return ("saved items %d, waiting in bags %d, send slots used %d"):format(n, #inBags(), used()) end
ns.Mark("Helpers/MailSaved")

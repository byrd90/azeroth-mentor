-- MailSend: more than one letter's worth. The game's send slot holds 12 attachments. When they are full, right-click more items in your bags (while the Send tab is open)
-- and Mentor keeps them waiting; "Send all letters" then mails the first letter as it is and the waiting items as further letters, one after the other, to the same person
-- with the same text and "(1/3)" style subjects. Nothing is sent until you press the button. Events are listened to only while letters are going out.
local ns = AzerothMentor5NS
local MS = {}
ns.MailSend = MS
local S, A, W = ns.Settings, ns.Api, ns.Window
local MAXATT = tonumber(_G.ATTACHMENTS_MAX_SEND) or 12
local MAXL = 5                                     -- letters in one go: the first plus four more
local staged, win, q = {}, nil, nil               -- staged = { { bag, slot, link, tex, count } }, q = the run in progress
local function on() return ns.Modules.IsOn("mail") and S.Get("mail", "more") ~= false end
local function api(n) return _G[n] or (_G.C_Mail and _G.C_Mail[n]) end
local function say(t) ns.Say(t) end
local function cinfo(bag, slot)
  local C = _G.C_Container
  local r = C and C.GetContainerItemInfo and A.Safe(C.GetContainerItemInfo, bag, slot)
  if type(r) == "table" then return { link = r.hyperlink, tex = r.iconFileID, count = r.stackCount or 1, locked = r.isLocked, bound = r.isBound } end
  if _G.GetContainerItemInfo then
    local icon, count, locked, _, _, _, link = A.Safe(_G.GetContainerItemInfo, bag, slot)
    return { link = link, tex = icon, count = count or 1, locked = locked }
  end
  return {}
end
local function used()   -- how many of the game's 12 slots hold something
  local gi, n = api("GetSendMailItem"), 0
  if gi then for i = 1, MAXATT do local name = A.Safe(gi, i); if type(name) == "string" and name ~= "" then n = n + 1 end end end
  return n
end
function MS.Count() return #staged end
function MS.Letters() return (used() > 0 and 1 or 0) + math.ceil(#staged / MAXATT) end
function MS.Stage(bag, slot)
  if not on() or #staged >= (MAXL - 1) * MAXATT then return false end
  for _, e in ipairs(staged) do if e.bag == bag and e.slot == slot then return false end end
  local i = cinfo(bag, slot); if not i.link or i.bound then return false end      -- bound items cannot be mailed
  staged[#staged + 1] = { bag = bag, slot = slot, link = i.link, tex = i.tex, count = i.count }
  MS.Paint(); return true
end
function MS.Clear() staged = {}; MS.Paint() end
-- the same item again, even if the bags were sorted: the remembered place first, then any other place with the same link
local function findItem(ref, taken)
  local i = cinfo(ref.bag, ref.slot)
  if i.link == ref.link and not i.locked and not taken[ref.bag * 100 + ref.slot] then taken[ref.bag * 100 + ref.slot] = true; return ref.bag, ref.slot end
  local rb, rs
  A.EachBagSlot(function(bag, slot, info)
    local k = bag * 100 + slot
    if not rb and not taken[k] and info.link == ref.link and not info.locked then rb, rs = bag, slot; taken[k] = true end
  end)
  return rb, rs
end

-- ---------- sending ----------
local function stop(msg, good)
  if q then ns.Ev.Off("MAIL_SEND_SUCCESS", "mailmore"); ns.Ev.Off("MAIL_FAILED", "mailmore") end
  q = nil
  if win and win.status then win.status:SetText((good and "|cff55e070" or "|cffff6050") .. msg .. "|r") end
  if msg then say(msg) end
  MS.Paint()
end
local function sendNow()
  local send = api("SendMail"); if not send then return stop("Sending is not available here.") end
  q.sent = q.sent + 1
  local subj = q.subj; if q.total > 1 then subj = ("%s (%d/%d)"):format(subj, q.sent, q.total) end
  win.status:SetText(("Sending letter %d of %d..."):format(q.sent, q.total))
  local mny = q.money or 0; q.money = nil
  local sm, cod = api("SetSendMailMoney"), api("SetSendMailCOD")
  if cod then pcall(cod, 0) end
  if sm then pcall(sm, mny) end
  if not pcall(send, q.to, subj, q.body) then stop("The game refused to send letter " .. q.sent .. ".") end
end
local function nextLetter()
  if not q then return end
  local items = table.remove(q.chunks, 1)
  if not items then return stop(("Sent %d letters to %s."):format(q.total, q.to), true) end
  local taken, i = {}, 0
  local function step()
    if not q then return end
    i = i + 1
    if i > #items then
      if used() == 0 then return stop(("Stopped: could not attach the items for letter %d."):format(q.sent + 1)) end
      return sendNow()
    end
    local bag, slot = findItem(items[i], taken)
    if bag then
      if _G.ClearCursor then ClearCursor() end
      local C = _G.C_Container; local pick = (C and C.PickupContainerItem) or _G.PickupContainerItem
      if pick then pcall(pick, bag, slot) end
      local click = api("ClickSendMailItemButton"); if click then pcall(click) end
      if _G.GetCursorInfo and GetCursorInfo() and _G.ClearCursor then ClearCursor() end
    end
    ns.Sched.After(0.12, step)
  end
  step()
end
local function onSent()
  if not q then return end
  ns.Sched.After(1.0, function() if q then nextLetter() end end)
end
local function onFailed() if q then stop("Letter " .. q.sent .. " was not delivered. Stopped.") end end
function MS.Send()
  if q then return end
  if #staged == 0 then return end
  if A.InCombat() then return stop("Mail cannot be sent in combat.") end
  local to = A.Str(_G.SendMailNameEditBox and SendMailNameEditBox:GetText()) or ""
  to = to:gsub("^%s+", ""):gsub("%s+$", "")
  if to == "" then return stop("Type who it goes to first.") end
  local subj = A.Str(_G.SendMailSubjectEditBox and SendMailSubjectEditBox:GetText()) or ""; if subj == "" then subj = "AZ Mail" end
  local body = A.Str(_G.SendMailBodyEditBox and SendMailBodyEditBox:GetText()) or ""
  local money = 0
  if _G.MoneyInputFrame_GetCopper and _G.SendMailMoney then money = tonumber((A.Safe(_G.MoneyInputFrame_GetCopper, _G.SendMailMoney))) or 0 end
  local chunks = {}
  for i, e in ipairs(staged) do local c = math.ceil(i / MAXATT); chunks[c] = chunks[c] or {}; table.insert(chunks[c], e) end
  local first = used()
  q = { to = to, subj = subj, body = body, chunks = chunks, sent = 0, total = #chunks + (first > 0 and 1 or 0), money = money }
  staged = {}
  ns.Ev.On("MAIL_SEND_SUCCESS", "mailmore", onSent); ns.Ev.On("MAIL_FAILED", "mailmore", onFailed)
  if first > 0 then sendNow() else nextLetter() end
  MS.Paint()
end

-- ---------- the window ----------
local PER = 8
function MS.Paint()
  local f = win
  local n = #staged
  if not f then
    if n == 0 then return end
    f = W.New({ key = "mailmore", title = "More letters", w = 300, h = 150 })
    f.icons = {}
    f.info = f.body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); f.info:SetPoint("TOPLEFT", 0, 0); f.info:SetWidth(280); f.info:SetJustifyH("LEFT")
    f.status = f.body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); f.status:SetWidth(280); f.status:SetJustifyH("LEFT")
    f.send = W.Button(f.body, "Send all letters", function() MS.Send() end, 110, 20)
    f.clear = W.Button(f.body, "Clear", function() MS.Clear() end, 60, 20)
    W.Tip(f.send, "Send all letters", "Mails what is in the game's send slots as letter 1, then the waiting items as more letters to the same person with the same text. Nothing is sent until you press this.", "ANCHOR_BOTTOM")
    win = f
  end
  for i = 1, math.min(n, PER * 3) do
    local t = f.icons[i]
    if not t then
      -- 5.0.277: each waiting item is a button now: click it to take it out of the waiting list (it stays in your bags and is not sent)
      t = CreateFrame("Button", nil, f.body); t:SetSize(24, 24); t.tex = t:CreateTexture(nil, "ARTWORK"); t.tex:SetAllPoints(); t.cnt = t:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall"); t.cnt:SetPoint("BOTTOMRIGHT", -1, 1)
      t:RegisterForClicks("AnyUp")
      t:SetScript("OnClick", function(s) if q then return end table.remove(staged, s.idx); MS.Paint() end)
      t:SetScript("OnEnter", function(s) if GameTooltip then GameTooltip:SetOwner(s, "ANCHOR_RIGHT"); local e = staged[s.idx]; local ok = e and e.link and pcall(GameTooltip.SetHyperlink, GameTooltip, e.link); if not ok then GameTooltip:SetText("Waiting item") end GameTooltip:AddLine("Click: do not send this one", 1, .6, .5); GameTooltip:Show() end end)
      t:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
      f.icons[i] = t
    end
    t.idx = i
    t:ClearAllPoints(); t:SetPoint("TOPLEFT", ((i - 1) % PER) * 28, -36 - math.floor((i - 1) / PER) * 28); t.tex:SetTexture(staged[i].tex); t.cnt:SetText((tonumber(staged[i].count) or 1) > 1 and staged[i].count or ""); t:Show()
  end
  for i = n + 1, #f.icons do f.icons[i]:Hide() end
  local rows = math.max(1, math.ceil(math.min(n, PER * 3) / PER))
  f.status:ClearAllPoints(); f.status:SetPoint("TOPLEFT", 0, -40 - rows * 28)
  f.send:ClearAllPoints(); f.send:SetPoint("TOPLEFT", 0, -58 - rows * 28); f.clear:ClearAllPoints(); f.clear:SetPoint("LEFT", f.send, "RIGHT", 6, 0)
  f.info:SetText(n > 0 and ("%d item%s waiting for %d more letter%s. The game's own slots (%d/%d) go as letter 1."):format(n, n == 1 and "" or "s", math.ceil(n / MAXATT), math.ceil(n / MAXATT) == 1 and "" or "s", used(), MAXATT)
    or (q and "Sending..." or "Nothing waiting."))
  f.fullH = 110 + rows * 28; f:Apply()
  if n > 0 or q then f:Show() elseif not q then f:Hide() end
end
-- while the Send tab is open and the 12 slots are full, right-clicking a bag item keeps it for another letter
local hooked
function MS.Hook()
  if hooked or not _G.hooksecurefunc then return end
  hooked = true
  local function onUse(bag, slot)
    if not on() or q then return end
    local sf = _G.SendMailFrame; if not (sf and sf.IsShown and sf:IsShown()) then return end
    if used() < MAXATT then return end
    if type(bag) == "number" and type(slot) == "number" then MS.Stage(bag, slot) end
  end
  if _G.C_Container and C_Container.UseContainerItem then pcall(_G.hooksecurefunc, C_Container, "UseContainerItem", onUse) end
  if type(_G.UseContainerItem) == "function" then pcall(_G.hooksecurefunc, "UseContainerItem", onUse) end
  local mf = _G.MailFrame
  if mf and mf.HookScript then pcall(mf.HookScript, mf, "OnHide", function() if not q then staged = {}; MS.Paint() end end) end
end
function MS.Status() return ("staged %d, letters %d, sending %s, game slots used %d/%d"):format(#staged, MS.Letters(), tostring(q ~= nil), used(), MAXATT) end
ns.Mark("Helpers/MailSend")

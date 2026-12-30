-- Chat: a chat window with your coding agent (Claude Code on your PC), so you can ask for changes while you play.
-- A game addon cannot reach the network or read files, so a small helper program on the PC sits between the game and the agent (step 2: a pixel strip carries your message out,
-- a pre-made slot addon carries the reply in). This file is the game side of it: the window, the transcript, the outbox, and Receive, which the reply path calls.
-- Nothing runs idle: no events, no timers while the window is closed or nothing is waiting.
local ns = AzerothMentor5NS
local C = {}
ns.Chat = C
local S, W, A = ns.Settings, ns.Window, ns.Api
local win
local MAXLOG = 200
C.outbox = {}          -- messages not yet taken by the helper: { id, text }
C.state = "off"        -- off (no helper), idle (helper answers, nothing waiting), wait (a reply is on its way)
local seq = 0
local function store()
  local d = AzerothMentor5DB; if not d then return { log = {} } end
  d.chat = d.chat or {}; d.chat.log = d.chat.log or {}
  return d.chat
end
local function opt(k) return S.Get("chat", k) end
local LIGHT = { off = { .5, .5, .55 }, idle = { .35, .85, .45 }, wait = { 1, .8, .25 } }
local LIGHTTIP = { off = "No answer from the helper yet. Start it on your PC (its window says ready), then send a message.", idle = "Helper connected.", wait = "Waiting for the reply." }
-- 5.0.671: your messages in one colour, Claude's in another (both yours to pick); the name in a stronger shade of the same
local DEF = { me = { .55, .82, 1 }, ai = { 1, .85, .55 }, note = { .62, .62, .68 } }
local function hex(c, k) local function b(v) return math.floor(math.max(0, math.min(1, (tonumber(v) or 1) * k)) * 255 + .5) end return ("|cff%02x%02x%02x"):format(b(c[1]), b(c[2]), b(c[3])) end
local function colour(who) local c = who ~= "note" and opt(who == "me" and "meColor" or "aiColor"); return type(c) == "table" and c or DEF[who] or DEF.note end
local NAME = { me = "You", ai = "Claude" }
local function line(e)
  local c = colour(e.who)
  return hex(c, .78) .. (NAME[e.who] or "Note") .. ":|r " .. hex(c, 1) .. tostring(e.text):gsub("\n", "|r\n" .. hex(c, 1)) .. "|r"
end
-- 5.0.670: while an answer is on its way the window folds to its title bar (Expand opens it again to add more); it opens by itself when the answer is there.
function C.Fold(on)
  if not win then return end
  local c = W.cfg("chat")
  if on then
    if opt("fold") == false or c.collapsed or c.notitle then return end
    local l, t = tonumber(win:GetLeft()), tonumber(win:GetTop())
    if l and t then c.point, c.rel, c.x, c.y = "TOPLEFT", "BOTTOMLEFT", l, t end      -- held by its top left corner, so the title bar stays where it is
    c.collapsed, c.autofold = true, true
  elseif c.autofold then c.collapsed, c.autofold = nil, nil
  else return end
  win:Apply(); win.title:SetText(on and "Chat: waiting" or "Chat"); win.expand:SetShown(on and true or false)
end
-- the helper sends the version that is installed on the PC along with every answer: a newer one than this shows the Reload button
local function isNewer(v)
  local a, b = {}, {}
  for x in tostring(v):gmatch("%d+") do a[#a + 1] = tonumber(x) end; for x in tostring(ns.version):gmatch("%d+") do b[#b + 1] = tonumber(x) end
  if #a < 3 then return false end
  for i = 1, #a do if a[i] ~= (b[i] or 0) then return a[i] > (b[i] or 0) end end
  return false
end
local function paintReady()
  local v = store().ready; if v and not isNewer(v) then store().ready = nil; v = nil end
  win.ready:SetShown(v and true or false); if v then win.ready.text:SetText("Reload for " .. v) end
  win.msgs:SetPoint("BOTTOMRIGHT", -4, v and 84 or 60)
end
function C.Paint()
  if C.state == "off" then C.due = 0 end
  if not win then return end
  if C.state ~= "wait" then C.Fold(false) end
  paintReady()
  local m = win.msgs; m:Clear()
  local f = opt("fontSize") or 12
  local fn, _, fl = m:GetFont(); if fn then m:SetFont(fn, f, fl) end
  for _, e in ipairs(store().log) do m:AddMessage(line(e)) end
  m:ScrollToBottom()
  local c = LIGHT[C.state] or LIGHT.off
  win.light:SetColorTexture(c[1], c[2], c[3], 1)
  win.stat:SetText(C.state == "wait" and "Waiting..." or (C.state == "idle" and "Connected" or "Not connected"))
end
local function add(who, text)
  local lg = store().log
  lg[#lg + 1] = { who = who, text = text, t = _G.time and _G.time() or 0 }
  while #lg > MAXLOG do table.remove(lg, 1) end
end
-- what you type: it joins the transcript and the outbox; a helper that is not connected leaves it waiting (and says so once)
function C.Send(text)
  text = tostring(text or ""):gsub("^%s+", ""):gsub("%s+$", "")
  local n = C.snips or 0
  if text == "" and n == 0 then return false end
  seq = seq + 1
  add("me", (n > 0 and (n == 1 and "[snip] " or "[" .. n .. " snips] ") or "") .. text)
  C.outbox[#C.outbox + 1] = { id = seq, text = text }
  C.state = "wait"            -- the strip is drawn either way; if the helper is not there, the wait times out below
  C.outbox[#C.outbox] = nil
  C.Draw(n > 0 and 7 or 2, text, 2.2); C.snips = nil; if C.SnipLabel then C.SnipLabel() end
  C.waitSince = _G.time and _G.time() or 0; C.polls = 0
  C.sent = true; C.due = (C.due or 0) + 1      -- answers still to come: with two messages out it keeps looking after the first answer
  C.StartPoll(); C.Fold(true)
  ns.Sched.After(180, function()
    if C.state == "wait" and (C.heardAt or 0) < (C.waitSince or 0) and (_G.time and _G.time() or 0) - (C.waitSince or 0) >= 175 then C.state = "off"; add("note", "No answer from the helper. Is it running on your PC? (Open its window and look for 'ready'.)"); C.Paint() end
  end, "chat wait limit")
  C.Paint()
  return true
end
-- 5.0.663: asks the helper for a short recording of the game window; Claude then looks at the pictures and answers here.
-- The countdown is small and sits at the top of the screen; it is only there while a recording runs.
local rec
local function recTick()
  local left = rec.stop - _G.GetTime()
  if left <= 0 then rec:Hide(); rec.on = nil; return end
  local lead = left - rec.secs
  if lead > 0 then rec.t:SetText("Recording in " .. math.ceil(lead)); rec.dot:SetColorTexture(1, .8, .25, 1)
  else rec.t:SetText("Recording " .. math.ceil(left)); rec.dot:SetColorTexture(.9, .2, .2, 1) end
  ns.Sched.After(.25, recTick, "chat record countdown")
end
function C.Record(note)
  if rec and rec.on then return false end
  note = tostring(note or ""):gsub("^%s+", ""):gsub("%s+$", ""):sub(1, 1000)
  local secs = math.max(5, math.min(20, tonumber(opt("recSecs")) or 10))
  if not rec then
    rec = CreateFrame("Frame", nil, UIParent); rec:SetSize(130, 20); rec:SetPoint("TOP", 0, -6); rec:SetFrameStrata("TOOLTIP"); rec:EnableMouse(false)
    local bg = rec:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints(); bg:SetColorTexture(.05, .05, .07, .85)
    rec.dot = rec:CreateTexture(nil, "OVERLAY"); rec.dot:SetSize(8, 8); rec.dot:SetPoint("LEFT", 7, 0)
    rec.t = rec:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); rec.t:SetPoint("LEFT", 21, 0)
  end
  add("me", "Record " .. secs .. " seconds" .. (note ~= "" and (": " .. note) or ""))
  C.state = "wait"; C.waitSince = _G.time and _G.time() or 0; C.polls = 0; C.sent = true; C.due = (C.due or 0) + 1
  C.Draw(5, secs .. "|" .. note, 2.2)
  rec.on = true; rec.secs = secs; rec.stop = _G.GetTime() + 3 + secs; rec:Show(); recTick()
  C.StartPoll(); C.Fold(true)
  local since = C.waitSince
  ns.Sched.After(45, function()
    if C.state == "wait" and C.waitSince == since and (C.heardAt or 0) < since then C.state = "off"; C.sent = nil; add("note", "No answer from the helper, so there may be no recording. Open 2-START.bat on your PC and try again."); C.Paint() end
  end, "chat record limit")
  C.Paint()
  return true
end
-- 5.0.669: a snip. The screen dims, you drag over the part to show, and the helper saves that part of the game window as a picture. It goes with your next message.
local snip
local function snipPaint(a, b, c, d)      -- left, bottom, right, top in UIParent units; nothing = all dim
  local w, h = UIParent:GetWidth(), UIParent:GetHeight()
  a, b, c, d = a or 0, b or 0, c or 0, d or 0
  local function put(t, x, y, ww, hh) t:ClearAllPoints(); t:SetPoint("BOTTOMLEFT", snip, "BOTTOMLEFT", x, y); t:SetSize(math.max(.01, ww), math.max(.01, hh)) end
  put(snip.dim[1], 0, d, w, h - d); put(snip.dim[2], 0, 0, w, b); put(snip.dim[3], 0, b, a, d - b); put(snip.dim[4], c, b, w - c, d - b)
  for i = 1, 4 do snip.line[i]:SetShown(c > a) end
  put(snip.line[1], a - 1, d, c - a + 2, 1); put(snip.line[2], a - 1, b - 1, c - a + 2, 1); put(snip.line[3], a - 1, b, 1, d - b); put(snip.line[4], c, b, 1, d - b)
end
local function cursor() local s = tonumber(UIParent:GetEffectiveScale()) or 1; local x, y = GetCursorPosition(); return math.max(0, math.min(UIParent:GetWidth(), x / s)), math.max(0, math.min(UIParent:GetHeight(), y / s)) end
local function box() local x, y = cursor(); return math.min(x, snip.x0), math.min(y, snip.y0), math.max(x, snip.x0), math.max(y, snip.y0) end
function C.SnipLabel() if win and win.snip then local n = C.snips or 0; win.snip.text:SetText(n > 0 and "Snip " .. n or "Snip") end end
function C.Snip()
  if not (win and win:IsShown()) then C.Open() end
  if not snip then
    snip = CreateFrame("Frame", "AM5Snip", UIParent); snip:SetAllPoints(UIParent); snip:SetFrameStrata("TOOLTIP"); snip:SetFrameLevel(8000); snip:EnableMouse(true); snip:Hide()
    if type(_G.UISpecialFrames) == "table" then table.insert(_G.UISpecialFrames, "AM5Snip") end      -- Escape closes it
    snip.dim, snip.line = {}, {}
    for i = 1, 4 do local t = snip:CreateTexture(nil, "BACKGROUND"); t:SetColorTexture(0, 0, 0, .45); snip.dim[i] = t; local l = snip:CreateTexture(nil, "OVERLAY"); l:SetColorTexture(1, .82, .3, 1); snip.line[i] = l end
    snip.t = snip:CreateFontString(nil, "OVERLAY", "GameFontHighlight"); snip.t:SetPoint("TOP", 0, -40); snip.t:SetText("Drag over what you want to show. Right-click: cancel.")
    snip:SetScript("OnMouseDown", function(s, btn)
      if btn ~= "LeftButton" then s:Hide(); return end
      s.x0, s.y0 = cursor(); s.t:Hide()
      s:SetScript("OnUpdate", function() snipPaint(box()) end)      -- only while you drag
    end)
    snip:SetScript("OnMouseUp", function(s, btn)
      if btn ~= "LeftButton" or not s.x0 then return end
      local a, b, c, d = box(); local w, h = UIParent:GetWidth(), UIParent:GetHeight(); s:Hide()
      if c - a < 6 or d - b < 6 then return end
      local function k(v, of) return math.floor(v / of * 10000 + .5) end
      -- a moment later, so the dimming is off the screen before the picture is taken
      ns.Sched.After(.1, function()
        C.Draw(6, k(a, w) .. "," .. k(h - d, h) .. "," .. k(c - a, w) .. "," .. k(d - b, h), 1.2)
        C.snips = math.min(4, (C.snips or 0) + 1); C.SnipLabel(); if win and win.input then win.input:SetFocus() end
      end, "chat snip")
    end)
    snip:SetScript("OnHide", function(s) s:SetScript("OnUpdate", nil); s.x0 = nil end)
  end
  if (C.snips or 0) >= 4 then add("note", "Four snips are the most for one message. Send this one first, or right-click Snip to drop them."); C.Paint(); return end
  snipPaint(); snip.t:Show(); snip:Show()
end
-- a reply from the agent (called by the reply path)
function C.Receive(text)
  add("ai", text)
  if not (win and win:IsShown()) then store().unread = true; if ns.Dock and ns.Dock.Layout then ns.Dock.Layout() end end
  C.due = math.max(0, (C.due or 1) - 1)
  if C.due == 0 then C.sent = nil; if C.state == "wait" then C.state = "idle" end end
  C.Fold(false)
  if opt("announce") and _G.DEFAULT_CHAT_FRAME then
    local s = tostring(text):gsub("\n", " "); if #s > 120 then s = s:sub(1, 117) .. "..." end
    DEFAULT_CHAT_FRAME:AddMessage("|cffff9ad0Claude|r: " .. s)
  end
  C.Paint()
end

-- ---------- the way out: a strip of coloured squares in the top-left corner (the helper reads it from the screen) ----------
-- 5.0.666: every colour channel of a square is fully on or fully off, one bit each, so the game's brightness, contrast and gamma cannot spoil it (they shift every colour in between).
-- A frame is: white black white black red green blue black, then bits, three per square: kind, number (2 bytes), length (2), next slot (2), two check bytes, the text. Rows of 256.
-- Types: 1 hello (helper, are you there?), 2 message, 3 position (I just loaded slot N), 4 cancel, 5 record ("seconds|what is wrong"), 6 snip ("x,y,width,height" in ten-thousandths of the screen), 7 message with the snips taken before it. One square is 4x4 real pixels.
local strip, cells = nil, {}
local MAXBYTES, COLS = 1400, 256
local SYNC = { 1, 1, 1, 0, 0, 0, 1, 1, 1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0 }
C.slot = 1             -- the next slot addon this game will load; the helper keeps that slot filled
local drawSeq = 0
local function cellSize()
  local ph = _G.GetPhysicalScreenSize and select(2, A.Safe(_G.GetPhysicalScreenSize))
  if type(ph) ~= "number" or ph < 200 then ph = (tonumber(_G.GetScreenHeight and _G.GetScreenHeight()) or 768) * (tonumber(UIParent:GetEffectiveScale()) or 1) end
  return 768 / ph          -- the strip frame ignores the UI scale: with this scale one unit is one real pixel
end
local function ensureStrip(n)
  if not strip then
    strip = CreateFrame("Frame", nil, UIParent); strip:SetFrameStrata("TOOLTIP"); strip:SetFrameLevel(9000); strip:SetIgnoreParentScale(true)
    strip:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 0, 0); strip:EnableMouse(false); strip:Hide()
  end
  strip:SetScale(cellSize())
  while #cells < n do
    local t = strip:CreateTexture(nil, "OVERLAY"); t:SetSize(4, 4); t:SetPoint("TOPLEFT", strip, "TOPLEFT", (#cells % COLS) * 4, -math.floor(#cells / COLS) * 4); cells[#cells + 1] = t
  end
end
-- returns the squares as { red, green, blue } of 0 or 1
function C.Encode(kind, text)
  text = tostring(text or "")
  if #text > MAXBYTES then local n = MAXBYTES; while n > 0 and (text:byte(n + 1) or 0) >= 128 and text:byte(n + 1) < 192 do n = n - 1 end text = text:sub(1, n) end      -- never cut in the middle of a letter
  drawSeq = (drawSeq % 60000) + 1
  local n = #text
  local h = { kind, math.floor(drawSeq / 256), drawSeq % 256, math.floor(n / 256), n % 256, math.floor(C.slot / 256) % 256, C.slot % 256 }
  local s1, s2 = 1, 0
  for i = 1, 7 do s1 = (s1 + h[i]) % 251; s2 = (s2 + s1) % 251 end
  for i = 1, n do s1 = (s1 + text:byte(i)) % 251; s2 = (s2 + s1) % 251 end
  h[8], h[9] = s1, s2
  local bits = {}
  for i = 1, 24 do bits[i] = SYNC[i] end
  local function put(b) local p = 128; for _ = 1, 8 do if b >= p then bits[#bits + 1] = 1; b = b - p else bits[#bits + 1] = 0 end p = p / 2 end end
  for i = 1, 9 do put(h[i]) end
  for i = 1, n do put(text:byte(i)) end
  local c = {}
  for i = 1, #bits, 3 do c[#c + 1] = { bits[i], bits[i + 1] or 0, bits[i + 2] or 0 } end
  return c, drawSeq
end
-- show a frame for a moment (the helper grabs the corner four times a second). A message, recording or snip stays up at least a second: what comes next waits its turn.
local holdTill = 0
function C.Draw(kind, text, secs)
  local now = A.Now()
  if now < holdTill then ns.Sched.After(holdTill - now + .02, function() C.Draw(kind, text, secs) end, "chat strip turn"); return end
  if kind ~= 1 and kind ~= 3 then holdTill = now + 1 end
  local c = C.Encode(kind, text)
  ensureStrip(#c)
  for i = 1, #cells do
    local v = c[i]
    if v then cells[i]:SetColorTexture(v[1], v[2], v[3], 1); cells[i]:Show() else cells[i]:Hide() end
  end
  strip:SetSize(math.min(#c, COLS) * 4, math.ceil(#c / COLS) * 4); strip:Show()
  local mine = drawSeq
  ns.Sched.After(secs or 1.6, function() if drawSeq == mine and strip then strip:Hide() end end, "chat strip off")
end
-- ---------- the way in: pre-made slot addons (AM5ChatSlot0001 ...). The game loads the next one; the helper has written what to say into it first ----------
-- 5.0.763, fewer folders: 20, not 60 (199 on an old setup). Looking for an answer costs a folder each time, so Mentor now looks only a few times, further and further apart
-- (after 4, 12, 27, 57, 117, 237 and 477 seconds), then waits for you: the helper on your PC beeps when the answer is ready and Get fetches it. Everything waiting comes in ONE folder.
local POOL = 20          -- the helper's setup makes this many; a reload starts again at the first
local STEPS = { 4, 8, 15, 30, 60, 120, 240 }
local pollOn = false
local function poll()
  pollOn = false
  if C.state ~= "wait" then return end
  if C.slot > 1 and (_G.time and _G.time() or 0) - (C.waitSince or 0) > 1800 then      -- a long job: stop looking, and pick the answer up when the chat is opened again
    C.state = "off"; C.sent = nil; add("note", "Still being worked on. Close and open this chat later to get the answer."); C.Paint(); return
  end
  local name = ("AM5ChatSlot%04d"):format(C.slot)
  local fn = (_G.C_AddOns and _G.C_AddOns.LoadAddOn) or _G.LoadAddOn
  local there = _G.C_AddOns and _G.C_AddOns.DoesAddOnExist
  if C.slot > POOL or not fn or (C.slot == 1 and there and A.Safe(there, name) == false) then
    if not C.warned then
      C.warned = true; C.state = "off"; C.sent = nil
      add("note", C.slot > POOL and "This chat used its reply folders for this session. Type /reload: answers that are waiting arrive with it, and the chat stays." or "The game does not see the helper's reply folders. Run 1-SETUP.bat, then fully close the game and start it again."); C.Paint()
    end
    return
  end
  local ok, loaded = pcall(fn, name)
  C.slot = C.slot + 1; C.polls = (C.polls or 0) + 1
  if not (ok and loaded) then C.missed = (C.missed or 0) + 1 end
  C.Draw(3, "", 1.6)        -- tell the helper which slot is next
  C.StartPoll()
end
-- "helper, are you there?": a short wait for a pong (a slot with kind pong); no note if nobody answers
function C.Hello()
  C.state = "wait"; C.waitSince = _G.time and _G.time() or 0; C.polls = 0
  C.Draw(1, "hello", 2)
  C.StartPoll(); C.Paint()
  ns.Sched.After(20, function() if C.state == "wait" and (_G.time and _G.time() or 0) - (C.waitSince or 0) >= 19 and not C.sent then C.state = "off"; C.Paint() end end, "chat hello limit")
end
-- every look uses up one slot, so the longer an answer takes the less often it looks: 3 seconds at first, a minute at most
function C.StartPoll()
  if pollOn then return end
  local wait = STEPS[(C.polls or 0) + 1]
  if not wait then      -- looked often enough: the rest is yours (Get), so a long job does not eat the folders
    if C.state == "wait" and C.sent and not C.toldGet then C.toldGet = true; add("note", "Still being worked on. The helper on your PC beeps when the answer is ready: press Get then."); C.Paint() end
    return
  end
  pollOn = true
  ns.Sched.After(wait, poll, "chat poll")
end
-- Get: look for the answer now (one folder), without starting the automatic looks again
function C.Get()
  if C.state == "off" and not C.sent then C.Hello(); return end
  C.state = "wait"; C.polls = #STEPS; C.toldGet = nil; pollOn = false; poll()
end
-- called by a slot addon's file when it loads: what the helper wants to say
function C.Slot(kind, text, ver)
  if type(ver) == "string" and isNewer(ver) and store().ready ~= ver then store().ready = ver; if win then paintReady() end end
  C.missed = 0; C.heardAt = _G.time and _G.time() or 0
  if kind == "reply" then C.Receive(text)
  elseif kind == "pong" then if C.state ~= "idle" and not C.sent then C.state = "idle"; C.Paint() end
  elseif kind == "note" then add("note", text); C.Paint() end
end
function C.Clear() store().log = {}; C.outbox = {}; C.Paint() end
function C.Open()
  if not win then
    local f = W.New({ key = "chat", title = "Chat", w = 420, h = 320, resize = "both", minW = 340, minH = 180 })
    win = f
    f.expand = W.Button(f.head, "Expand", function() C.Fold(false) end, 60, 18); f.expand:SetPoint("LEFT", f.title, "RIGHT", 10, 0); f.expand:Hide()
    W.Tip(f.expand, "Expand", "Opens the chat again while the answer is on its way, so you can add more. It opens by itself when the answer is there.", "ANCHOR_TOP")
    f.ready = W.Button(f.body, "Reload", function() if _G.ReloadUI then _G.ReloadUI() end end, 200, 20); f.ready:SetPoint("BOTTOMLEFT", 4, 56); f.ready:Hide()
    W.Tip(f.ready, "Reload", "A newer Azeroth Mentor is installed on your PC. This reloads the interface to start using it; the chat stays.", "ANCHOR_TOP")
    do local c = W.cfg("chat"); if c.autofold then c.collapsed, c.autofold = nil, nil; f:Apply() end end      -- it was folded when you reloaded
    f.msgs = CreateFrame("ScrollingMessageFrame", nil, f.body)
    f.msgs:SetPoint("TOPLEFT", 4, -4); f.msgs:SetPoint("BOTTOMRIGHT", -4, 54)
    f.msgs:SetFontObject(_G.ChatFontNormal or _G.GameFontHighlight); f.msgs:SetJustifyH("LEFT"); f.msgs:SetFading(false); f.msgs:SetMaxLines(400)
    f.msgs:EnableMouseWheel(true)
    f.msgs:SetScript("OnMouseWheel", function(s, d) if d > 0 then s:ScrollUp() else s:ScrollDown() end end)
    f.light = f.body:CreateTexture(nil, "OVERLAY"); f.light:SetSize(10, 10); f.light:SetPoint("BOTTOMLEFT", 6, 38)
    f.stat = f.body:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); f.stat:SetPoint("LEFT", f.light, "RIGHT", 6, 0)
    local lb = CreateFrame("Frame", nil, f.body); lb:SetPoint("TOPLEFT", f.light, "TOPLEFT", -2, 2); lb:SetPoint("BOTTOMRIGHT", f.stat, "BOTTOMRIGHT", 60, -2); lb:EnableMouse(true)
    lb:SetScript("OnEnter", function(s) if GameTooltip then GameTooltip:SetOwner(s, "ANCHOR_TOP"); GameTooltip:SetText("Helper"); GameTooltip:AddLine(LIGHTTIP[C.state] or "", 1, 1, 1, true); GameTooltip:Show() end end)
    lb:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    f.clr = W.Button(f.body, "Clear", function() C.Clear() end, 54, 18); f.clr:SetPoint("BOTTOMRIGHT", -4, 36)
    W.Tip(f.clr, "Clear", "Empties the transcript and the outbox.", "ANCHOR_TOP")
    f.stop = W.Button(f.body, "Stop", function() C.Draw(4, "", 2); C.state = "idle"; C.sent = nil; C.due = 0; add("note", "Asked the helper to stop waiting jobs."); C.Paint() end, 54, 18); f.stop:SetPoint("RIGHT", f.clr, "LEFT", -4, 0)
    W.Tip(f.stop, "Stop", "Tells the helper to drop the messages that have not started yet. A reply already being written still arrives.", "ANCHOR_TOP")
    f.rec = W.Button(f.body, "Record", function() if C.Record(f.input:GetText()) then f.input:SetText(""); f.input:ClearFocus() end end, 60, 18); f.rec:SetPoint("RIGHT", f.stop, "LEFT", -4, 0)
    W.Tip(f.rec, "Record", "Shows Claude a problem. Type what is wrong below first, then click: after a 3 second countdown the helper takes pictures of the game and Claude looks at them. Also: /am5 record what is wrong. Other players' names and chat on your screen are included.", "ANCHOR_TOP")
    f.snip = W.Button(f.body, "Snip", function() C.Snip() end, 54, 18); f.snip:SetPoint("RIGHT", f.rec, "LEFT", -4, 0)
    f.snip:HookScript("OnMouseUp", function(_, btn) if btn == "RightButton" and C.snips then C.snips = nil; C.SnipLabel() end end)
    f.get = W.Button(f.body, "Get", function() C.Get() end, 44, 18); f.get:SetPoint("RIGHT", f.snip, "LEFT", -4, 0)
    W.Tip(f.get, "Get", "Fetches the answer now. The helper on your PC beeps when one is ready. Each look uses one of the chat's 20 reply folders; a /reload gives them all back.", "ANCHOR_TOP")
    W.Tip(f.snip, "Snip", "Drag over a part of the screen; that picture goes with your next message (up to 4). Right-click: drop the snips. Also: /am5 snip. What closes when the mouse moves away (tooltips) needs Record.", "ANCHOR_TOP")
    f.input = CreateFrame("EditBox", nil, f.body, "InputBoxTemplate"); f.input:SetHeight(22); f.input:SetAutoFocus(false); f.input:SetMaxLetters(1500)
    f.input:SetPoint("BOTTOMLEFT", 10, 8); f.input:SetPoint("BOTTOMRIGHT", -64, 8)
    f.input:SetScript("OnEnterPressed", function(s) if C.Send(s:GetText()) then s:SetText("") end s:ClearFocus() end)
    f.input:SetScript("OnEscapePressed", function(s) s:ClearFocus() end)
    W.Tip(f.input, "Message", "Type what you want, press Enter. It goes into your main Claude chat, and the answer comes back here. Start with ? to ask the quick Claude on your PC instead. Right-click the window's title cogwheel for size and opacity.", "ANCHOR_TOP")
    f.send = W.Button(f.body, "Send", function() if C.Send(f.input:GetText()) then f.input:SetText("") end end, 54, 22); f.send:SetPoint("BOTTOMRIGHT", -4, 8)
    W.Tip(f.send, "Send", "Sends the message through the helper on your PC to your main Claude chat.", "ANCHOR_TOP")
  end
  if store().unread then store().unread = nil; if ns.Dock and ns.Dock.Layout then ns.Dock.Layout() end end
  win:Show(); C.Paint()
  -- also when connected but quiet for a while: the helper's answer says whether a newer version is installed
  if C.state == "off" or (C.state == "idle" and (_G.time and _G.time() or 0) - (C.heardAt or 0) > 20) then C.Hello() end
end
function C.Toggle() if win and win:IsShown() then win:Hide() else C.Open() end end
function C.Status() return string.format("Chat: state %s, outbox %d, transcript %d lines", C.state, #C.outbox, #store().log) end
function C.Preview()
  ns.Preview.Show("chat", "Chat preview", function(p)
    p:Box(0, 0, 300, 150, .09, .09, .12, .96)
    local a, b = colour("me"), colour("ai"); p:Text(8, 8, "You: add a cooldown tracker to the dock", a[1], a[2], a[3], 284)
    p:Text(8, 26, "Claude: Done. Run the probe to test it.", b[1], b[2], b[3], 284)
    p:Box(8, 128, 10, 10, .35, .85, .45, 1); p:Text(24, 127, "Connected", .6, .62, .68, 120)
  end)
end
S.Define("chat", {
  { key = "announce", default = true, kind = "check", label = "Reply line in chat", tip = "When Claude answers, a short one-line copy of the reply appears in your normal chat so you see it with the window closed.", tab = "Chat", preview = true },
  { key = "meColor", default = { .55, .82, 1 }, kind = "color", label = "You", tip = "The colour of your messages.", tab = "Chat", preview = true },
  { key = "aiColor", default = { 1, .85, .55 }, kind = "color", label = "Claude", tip = "The colour of Claude's answers.", tab = "Chat", preview = true },
  { key = "fold", default = true, kind = "check", label = "Collapse", tip = "Folds the chat to its title bar while an answer is on its way. Expand opens it again; it opens by itself when the answer is there.", tab = "Chat" },
  { key = "recSecs", default = 10, kind = "slider", min = 5, max = 20, step = 1, label = "Record seconds", tip = "How long a recording lasts. Record in the chat window, or /am5 record, takes pictures of the game so Claude can see a problem.", tab = "Chat" },
  { key = "fontSize", default = 12, kind = "slider", min = 9, max = 18, step = 1, label = "Text size", tip = "Size of the transcript text.", tab = "Chat", preview = true },
})
S.OnChange("chat", "chat", function() C.Paint(); if ns.Preview and ns.Preview.Refresh then ns.Preview.Refresh() end end)
ns.Mark("Windows/Chat")

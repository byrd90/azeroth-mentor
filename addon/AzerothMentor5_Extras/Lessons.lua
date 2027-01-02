-- Lessons (ported from the 4.6 Pop lessons): small dock cards that teach the basics when they matter (first quest, full bags, low durability, first dungeon, a rare elite...).
-- Part of the "Did you know?" module. One lesson at a time, never in a fight or while dead, at most one a minute or so. "I know this" stops that lesson for good.
-- Differs from 4.6: low mana is checked when a fight ends, not while it runs; no Learn page yet (coming soon); the texts live in the ZoneData folder and load when the first lesson is due.
local ns = AzerothMentor5NS
local L = {}
ns.Lessons = L
local S, A = ns.Settings, ns.Api
local queue, lastShown = {}, 0
local function now() return time and time() or 0 end
local function state()
  local r = AzerothMentor5DB; r.m = r.m or {}; local d = r.m.lessonState or {}; r.m.lessonState = d
  d.seen, d.last, d.known, d.done = d.seen or {}, d.last or {}, d.known or {}, d.done or {}
  return d
end
local function data() ns.Load("zd"); return ns.LessonData end
local function freq()
  local D = data(); local key = S.Get("gems", "lessons")
  for _, f in ipairs(D and D.FREQ or {}) do if f.key == key then return f end end
  return { max = 3, gap = 15 }
end
local function ok(l) return not l.client or l.client == (ns.Game and ns.Game.key or "forever") end
local function eligible(l)
  if not ok(l) then return false end
  local s, f = state(), freq()
  if f.max <= 0 or s.known[l.id] or s.done[l.id] then return false end
  local n = s.seen[l.id] or 0
  if n >= f.max then return false end
  if n > 0 and now() - (s.last[l.id] or 0) < f.gap * 60 then return false end
  return true
end
local function canShow()
  if A.InCombat() or A.Yes(_G.UnitIsDeadOrGhost, "player") then return false end
  return now() - lastShown >= 75
end
function L.Show(l)
  local s = state()
  s.seen[l.id] = (s.seen[l.id] or 0) + 1; s.last[l.id] = now(); lastShown = now()
  ns.Dock.Show("lesson", { title = l.title, icon = l.icon or "Interface\\Icons\\INV_Misc_Book_09", w = 340, rows = { { type = "text", text = l.text or "" } },
    tip = "A short lesson. Later: close it, it may come back another day. Never: you know this, it will not show again. Right-click to snooze. Settings > Did you know? > Lessons.", lineTypes = { { key = "text", label = "Lesson text" } },
    buttons = { { "Later", function() ns.Dock.Hide("lesson") end }, { "Never", function() s.known[l.id] = true; ns.Dock.Hide("lesson") end } } })
end
function L.Pump()
  if #queue == 0 then return end
  if not canShow() then ns.Sched.After(20, L.Pump); return end
  local l = table.remove(queue, 1)
  if eligible(l) then L.Show(l) end
  if #queue > 0 then ns.Sched.After(80, L.Pump) end
end
function L.Trigger(name)
  if not (ns.Modules.IsOn("gems") and S.Get("gems", "lessons") ~= "off") then return end
  local D = data(); if not D then return end
  for _, l in ipairs(D.LIST) do if l.trigger == name and eligible(l) then queue[#queue + 1] = l end end
  L.Pump()
end
local doneSet
function L.Done(key)
  local D = data(); if not D then return end
  if not doneSet then doneSet = {}; for _, l in ipairs(D.LIST) do if l.done then doneSet[l.done] = doneSet[l.done] or {}; table.insert(doneSet[l.done], l.id) end end end
  for _, id in ipairs(doneSet[key] or {}) do state().done[id] = true end
end
function L.Reset() local s = state(); s.seen, s.last, s.known, s.done = {}, {}, {}, {}; (ns.Say or print)("Lessons will show again.") end
function L.Report()
  local s, n, k, d = state(), 0, 0, 0
  for _ in pairs(s.seen) do n = n + 1 end for _ in pairs(s.known) do k = k + 1 end for _ in pairs(s.done) do d = d + 1 end
  return ("Lessons | frequency %s | queued %d | shown before %d | known %d | done %d"):format(tostring(S.Get("gems", "lessons")), #queue, n, k, d)
end
function L.Pick(trig) local D = data(); for _, l in ipairs(D and D.LIST or {}) do if l.trigger == trig and ok(l) then return l end end end

-- the triggers: login, level up, group and dungeon, full bags, low durability, dying, vendor, trade, rare elite, talent point, then L.More (loot, reputation, rest, whispers, low mana after a fight and the things you have already done)
local function setup()
  if not (ns.Modules.IsOn("gems") and S.Get("gems", "lessons") ~= "off") then return end
  local E = ns.Ev
  E.On("PLAYER_LEVEL_UP", "lessons", function(_, lv) lv = A.Num(lv) or 1; L.Trigger("level" .. lv); if lv % 2 == 0 then L.Trigger("evenlevel") end end)
  E.On("GROUP_ROSTER_UPDATE", "lessons", function() if A.Yes(_G.IsInGroup) then L.Done("joinparty"); L.Trigger("joinparty"); local i = A.Safe(_G.IsInInstance); if i == true then L.Trigger("dungeon") end end end)
  E.On("BAG_UPDATE_DELAYED", "lessons", function() E.Coalesce("lessons-bags", 3, function() L.Probe(); local c = ns.Checks; if c and c.FreeSlots and c.FreeSlots() == 0 then L.Trigger("bagsfull") end end) end)
  E.On("UPDATE_INVENTORY_DURABILITY", "lessons", function() E.Coalesce("lessons-dura", 5, function() local c = ns.Checks; local d = c and c.Durability and c.Durability(); if d and d < .25 then L.Trigger("lowdura") end end) end)
  E.On("PLAYER_DEAD", "lessons", function() L.Trigger("PLAYER_DEAD") end)
  E.On("MERCHANT_SHOW", "lessons", function() L.Trigger("junk") end)
  E.On("TRADE_SHOW", "lessons", function() L.Trigger("TRADE_SHOW") end)
  E.On("QUEST_TURNED_IN", "lessons", function() L.Done("QUEST_TURNED_IN") end)
  E.On("PLAYER_TARGET_CHANGED", "lessons", function() if not S.Get("gems", "lessons") or S.Get("gems", "lessons") == "off" then return end local c = A.Safe(_G.UnitClassification, "target"); if c == "elite" or c == "rareelite" or c == "worldboss" then L.Trigger("elite") end end)
  E.On("CHARACTER_POINTS_CHANGED", "lessons", function() if (A.Num((A.Safe(_G.GetUnspentTalentPoints))) or 0) > 0 then L.Trigger("talentpoint") end end)
  E.On("PLAYER_REGEN_ENABLED", "lessons", function() L.Pump(); if A.Safe(_G.UnitPowerType, "player") == 0 then local c, m = A.Num(A.Safe(_G.UnitPower, "player", 0)), A.Num(A.Safe(_G.UnitPowerMax, "player", 0)); if c and m and m > 0 and c / m < .2 then L.Trigger("lowmana") end end end)
  ns.Sched.After(10, function() L.Trigger("login") end)
  ns.Sched.After(12, L.More)
end
-- the rest of the 4.6 triggers (beta227). Each event is listened to only while a lesson still waits for it, then dropped (Ev.Off), and none is registered until 12 s after login.
local function waiting(key, byTrigger)   -- is there a lesson that has not been shown, done or known and uses this trigger / done key?
  local D, s = data(), state()
  for _, l in ipairs(D and D.LIST or {}) do if ok(l) and (byTrigger and l.trigger == key or (not byTrigger and l.done == key)) and not s.done[l.id] and not s.known[l.id] then return true end end
  return false
end
local SCAM = { "free gold", "give.-gold", "click.-link", "www%.", "%.com", "cheap gold", "boost", "gm ", "account" }
function L.More()
  if not (ns.Modules.IsOn("gems") and S.Get("gems", "lessons") ~= "off") then return end
  local E = ns.Ev
  local function watch(event, key, byTrigger, fn)   -- fn runs on the event; the event is dropped when nothing waits for it any more
    if not waiting(key, byTrigger) then return end
    E.On(event, "lessons", function(_, ...) fn(...); if not waiting(key, byTrigger) then E.Off(event, "lessons") end end)
  end
  for _, e in ipairs({ { "AUCTION_HOUSE_SHOW", "AUCTION_HOUSE_SHOW" }, { "BANKFRAME_OPENED", "BANKFRAME_OPENED" }, { "MAIL_SHOW", "MAIL_SHOW" }, { "TAXIMAP_OPENED", "TAXIMAP_OPENED" }, { "TRADE_SKILL_SHOW", "TRADE_SKILL_SHOW" },
    { "TRAINER_SHOW", "TRAINER_SHOW" }, { "CHAT_MSG_WHISPER_INFORM", "CHAT_MSG_WHISPER_INFORM" }, { "PLAYER_STARTED_MOVING", "PLAYER_STARTED_MOVING" }, { "PLAYER_UNGHOST", "PLAYER_UNGHOST" } }) do
    watch(e[1], e[2], false, function() L.Done(e[2]) end)
  end
  watch("LOOT_OPENED", "LOOT_OPENED", true, function() L.Trigger("LOOT_OPENED") end)
  watch("UPDATE_FACTION", "UPDATE_FACTION", true, function() L.Trigger("UPDATE_FACTION") end)
  watch("START_LOOT_ROLL", "START_LOOT_ROLL", true, function() L.Trigger("START_LOOT_ROLL") end)
  watch("CHAT_MSG_LOOT", "greenloot", true, function(msg) if tostring(msg or ""):find("|cff1eff00", 1, true) then L.Trigger("greenloot") end end)
  watch("PLAYER_UPDATE_RESTING", "PLAYER_UPDATE_RESTING", true, function() if A.Yes(_G.IsResting) then L.Trigger("PLAYER_UPDATE_RESTING") end end)
  watch("CHAT_MSG_WHISPER", "CHAT_MSG_WHISPER", true, function(msg)
    local m = tostring(msg or ""):lower()
    for _, p in ipairs(SCAM) do if m:find(p) then L.Trigger("suspicious"); break end end
    L.Trigger("CHAT_MSG_WHISPER")
  end)
  -- selling and repairing at a vendor: compare gold and worn-gear health between opening and closing it
  if waiting("soldJunk", false) or waiting("repaired", false) then
    local g0, d0
    E.On("MERCHANT_SHOW", "lessons", function() g0 = A.Num(A.Safe(_G.GetMoney)); local c = ns.Checks; d0 = c and c.Durability and c.Durability() end)
    E.On("MERCHANT_CLOSED", "lessons", function()
      local c = ns.Checks; local d = c and c.Durability and c.Durability(); local g = A.Num(A.Safe(_G.GetMoney))
      if d and d0 and d > d0 then L.Done("repaired") end
      if g and g0 and g > g0 then L.Done("soldJunk") end
    end)
  end
  L.Probe()
end
-- things that can be read straight off the character: guild, friends, bigger bags
function L.Probe()
  if A.Yes(_G.IsInGuild) then L.Done("inguild") end
  local f = A.Num(A.Safe(_G.GetNumFriends)); if f and f > 0 then L.Done("hasfriend") end
  local C2, n = _G.C_Container, 0
  for b = 0, (tonumber(_G.NUM_TOTAL_EQUIPPED_BAG_SLOTS) or 4) do n = n + (A.Num(A.Safe(C2 and C2.GetContainerNumSlots or _G.GetContainerNumSlots, b)) or 0) end
  local s = state(); if s.slots and n > s.slots then L.Done("bagbought") end; s.slots = n
end
ns.Ev.Login("lessons", setup)
-- ---------- the Learn list: every lesson by chapter, with what you have seen. Click shows it now, right-click marks it known (or brings it back) ----------
local win, rows, items, off = nil, {}, {}, 0
local RH = 22
local function paint(b)
  local it = b.item
  b.icon:Hide(); b.bg:SetColorTexture(0, 0, 0, 0)
  if not it then return end
  if it.head then local r, g, bl = ns.Theme.C("accent"); b.bg:SetColorTexture(r, g, bl, .10); b.name:SetText(it.head); b.name:SetTextColor(r, g, bl); b.right:SetText(""); return end
  local l, s = it.l, state()
  b.icon:Show(); b.icon:SetTexture(l.icon or "Interface\\Icons\\INV_Misc_Book_09"); b.icon:SetDesaturated(s.known[l.id] or s.done[l.id] or false)
  b.name:SetText(l.title); b.name:SetTextColor(ns.Theme.C((s.known[l.id] or s.done[l.id]) and "dim" or "text"))
  local n = s.seen[l.id] or 0
  b.right:SetText(s.known[l.id] and "Known" or s.done[l.id] and "Done" or n > 0 and ("Shown " .. n .. "x") or "New"); b.right:SetTextColor(1, .82, .2)
end
function L.Refresh()
  if not (win and win:IsShown()) then return end
  local D = data(); for i = #items, 1, -1 do items[i] = nil end
  local q = (win.q or ""):lower()
  for ci, name in ipairs(D and D.CHAPTERS or {}) do
    local added
    for _, l in ipairs(D.LIST) do
      if l.ch == ci and ok(l) and l.trigger ~= "never" and (q == "" or (l.title or ""):lower():find(q, 1, true) or (l.text or ""):lower():find(q, 1, true)) then
        if not added then items[#items + 1] = { head = name }; added = true end
        items[#items + 1] = { l = l }
      end
    end
  end
  local vis = math.max(6, math.min(#items, 18))   -- as tall as its rows (6 to 18)
  win.fullH = 32 + 30 + vis * RH + 26 + 8; win:Apply()
  off = math.max(0, math.min(off, math.max(0, #items - vis)))
  for i = 1, vis do
    local b = rows[i]
    if not b then
      b = CreateFrame("Button", nil, win.list); b:SetHeight(RH); b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
      b:SetPoint("TOPLEFT", 0, -(i - 1) * RH); b:SetPoint("TOPRIGHT", 0, -(i - 1) * RH)
      b.bg = b:CreateTexture(nil, "BACKGROUND"); b.bg:SetAllPoints()
      b.icon = b:CreateTexture(nil, "ARTWORK"); b.icon:SetSize(18, 18); b.icon:SetPoint("LEFT", 6, 0); b.icon:SetTexCoord(.07, .93, .07, .93)
      b.right = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); b.right:SetPoint("RIGHT", -6, 0); b.right:SetJustifyH("RIGHT")
      b.name = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); b.name:SetPoint("LEFT", b.icon, "RIGHT", 6, 0); b.name:SetPoint("RIGHT", b.right, "LEFT", -6, 0); b.name:SetJustifyH("LEFT"); b.name:SetWordWrap(false)
      b:SetScript("OnEnter", function(x) local l = x.item and x.item.l; if l and GameTooltip then GameTooltip:SetOwner(x, "ANCHOR_RIGHT"); GameTooltip:SetText(l.title); GameTooltip:AddLine(l.text or "", 1, 1, 1, true); GameTooltip:AddLine("Click: show it now.  Right-click: I know this / show it again.", .6, .62, .68, true); GameTooltip:Show() end end)
      b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
      b:SetScript("OnClick", function(x, btn)
        local l = x.item and x.item.l; if not l then return end
        local s = state()
        if btn == "RightButton" then s.known[l.id] = (not s.known[l.id]) or nil; s.done[l.id] = nil; L.Refresh() else L.Show(l) end
      end)
      rows[i] = b
    end
    b.item = items[off + i]; b:SetShown(b.item ~= nil); if b.item then paint(b) end
  end
  for i = vis + 1, #rows do rows[i]:Hide() end
  local n, k = 0, 0; local s = state(); for _, it in ipairs(items) do if it.l then n = n + 1; if s.known[it.l.id] or s.done[it.l.id] then k = k + 1 end end end
  win.sum:SetText(("%d lessons, %d known or done."):format(n, k))
end
function L.Open()
  if not win then
    win = ns.Window.New({ key = "lessonlist", title = "Lessons", w = 380, h = 440 })
    local box = CreateFrame("EditBox", nil, win.body); box:SetAutoFocus(false); box:SetFontObject("ChatFontNormal"); box:SetTextInsets(8, 8, 0, 0); box:SetHeight(24); box:SetMaxLetters(30)
    box:SetPoint("TOPLEFT", 0, 0); box:SetPoint("TOPRIGHT", 0, 0)
    box.bg = box:CreateTexture(nil, "BACKGROUND"); box.bg:SetAllPoints(); ns.Theme.Fill(box.bg, "inset")
    box.hint = box:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); box.hint:SetPoint("LEFT", 8, 0); box.hint:SetText("Search lessons (Enter)"); ns.Theme.Text(box.hint, "dim")
    box:SetScript("OnEscapePressed", function(x) x:ClearFocus() end)
    box:SetScript("OnTextChanged", function(x) x.hint:SetShown((x:GetText() or "") == "") end)
    box:SetScript("OnEnterPressed", function(x) x:ClearFocus(); win.q = x:GetText() or ""; off = 0; L.Refresh() end)
    win.sum = win.body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); win.sum:SetPoint("BOTTOMLEFT", 2, 0); win.sum:SetPoint("BOTTOMRIGHT", -2, 0); win.sum:SetJustifyH("LEFT"); ns.Theme.Text(win.sum, "dim")
    win.list = CreateFrame("Frame", nil, win.body); win.list:SetPoint("TOPLEFT", 0, -30); win.list:SetPoint("BOTTOMRIGHT", 0, 18); win.list:EnableMouseWheel(true)
    win.list:SetScript("OnMouseWheel", function(_, d) off = math.max(0, off - d * 3); L.Refresh() end)
    ns.Theme.Watch(win.list, function() L.Refresh() end)   -- a new theme or accent repaints the rows
    win:HookScript("OnShow", L.Refresh)
  end
  win:Show(); win:Raise(); L.Refresh()
end
ns.Mark("Extras/Lessons")

-- Messages: the game's yellow quest progress ("Undead Ravager slain: 19/30"), error lines and raid warnings drawn on a card styled like the Mentor tooltips
-- (same panel, edge and rounded corners as the theme). The game's own text frames are only made invisible while this is on. Nothing runs while no message is showing.
local ns = AzerothMentor5NS
local M = {}
ns.Toasts = M
local S, A = ns.Settings, ns.Api
local function get(k) return S.Get("toasts", k) end
local f
local list = {}      -- { text, r, g, b, till }
local hooked = false
local MAXL = 14
local function hex(r, g, b) return ("|cff%02x%02x%02x"):format(math.floor((r or 1) * 255 + .5), math.floor((g or 1) * 255 + .5), math.floor((b or 1) * 255 + .5)) end
local function holdOn() return get("hold") ~= false end
local function active() return ns.Modules.IsOn("toasts") and get("on") ~= false end
local place, paint
local optWin
local panes = {}   -- 5.0.525: two windows: "bars" (quest bars) and "text" (every other line); with Split off, everything shows in "text"
local optPane
local function sk(F, k) return (F and F.key == "bars") and ("b" .. k) or k end
local function posKey(F) return (F and F.key == "bars") and "toastposbars" or "toastpos" end
local function stepSetting(key, d, lo, hi) local k = sk(optPane, key); local v = math.max(lo, math.min(hi, (tonumber(get(k)) or 100) + d)); S.Set("toasts", k, v) end
-- 5.0.520: the cogwheel in a window's corner (shown while the mouse is on it) opens the quick options: size, opacity, lock, reset. 5.0.525: each of the two windows has its own size, opacity and place
local function optPaint() if not optWin then return end local P = optPane; optWin.t:SetText(P and P.key == "bars" and "Quest bars" or "Messages"); optWin.sz:SetText("Size  " .. (tonumber(get(sk(P, "scale"))) or 100) .. "%"); optWin.op:SetText("Opacity  " .. (tonumber(get(sk(P, "alpha"))) or 100) .. "%"); optWin.lock:SetText(get("lock") == true and "Unlock" or "Lock"); local b = P and P.key == "bars"; optWin.hd:SetShown(b and true or false); optWin.hd:SetText(get("hideDone") == true and "Hide done: on" or "Hide done: off"); optWin:SetHeight(b and 136 or 112) end
local function openOptions(F)
  local W = ns.Window
  optPane = F or optPane or panes.text or panes.bars
  if not optWin then
    local o = CreateFrame("Frame", "AM5MessageOptions", UIParent); o:SetSize(200, 112); o:SetFrameStrata("TOOLTIP"); o:EnableMouse(true); o:SetClampedToScreen(true)
    o.bg = W.fill(o, "BACKGROUND", "panel"); o.bg:SetAllPoints()
    o.t = o:CreateFontString(nil, "OVERLAY", "GameFontNormal"); o.t:SetPoint("TOPLEFT", 8, -6); o.t:SetText("Messages")
    o.x = W.Button(o, "x", function() o:Hide() end, 20, 16); o.x:SetPoint("TOPRIGHT", -4, -4)
    o.sz = o:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); o.sz:SetPoint("TOPLEFT", 8, -32)
    o.sm = W.Button(o, "-", function() stepSetting("scale", -10, 60, 160); optPaint() end, 24, 18); o.sm:SetPoint("TOPRIGHT", -36, -30)
    o.sp = W.Button(o, "+", function() stepSetting("scale", 10, 60, 160); optPaint() end, 24, 18); o.sp:SetPoint("LEFT", o.sm, "RIGHT", 4, 0)
    o.op = o:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); o.op:SetPoint("TOPLEFT", 8, -56)
    o.om = W.Button(o, "-", function() stepSetting("alpha", -10, 30, 100); optPaint() end, 24, 18); o.om:SetPoint("TOPRIGHT", -36, -54)
    o.opl = W.Button(o, "+", function() stepSetting("alpha", 10, 30, 100); optPaint() end, 24, 18); o.opl:SetPoint("LEFT", o.om, "RIGHT", 4, 0)
    o.lock = W.Button(o, "", function() S.Set("toasts", "lock", get("lock") ~= true); optPaint() end, 90, 20); o.lock:SetPoint("TOPLEFT", 8, -82)
    o.reset = W.Button(o, "Reset", function() if AzerothMentor5DB.m then AzerothMentor5DB.m[posKey(optPane)] = nil end S.Set("toasts", sk(optPane, "scale"), 100); S.Set("toasts", sk(optPane, "alpha"), 100); S.Set("toasts", "lock", false); optPaint(); if optPane then place(optPane) end end, 90, 20); o.reset:SetPoint("LEFT", o.lock, "RIGHT", 6, 0)
    o.hd = W.Button(o, "", function() S.Set("toasts", "hideDone", get("hideDone") ~= true); optPaint(); M.Repaint() end, 186, 20); o.hd:SetPoint("TOPLEFT", 8, -106)
    if W.Tip then W.Tip(o.hd, "Hide done", "On: a finished quest bar leaves by itself after a few seconds. Off: it stays until you clear it, hand the quest in or change zone.", "ANCHOR_BOTTOM") end
    optWin = o
  end
  optWin:ClearAllPoints(); if optPane then optWin:SetPoint("TOP", optPane, "BOTTOM", 0, optPane.clr and -24 or -6) else optWin:SetPoint("CENTER") end
  optPaint(); optWin:Show()
end
M.OpenOptions = openOptions
local function build(key)
  key = key or "text"
  if panes[key] then f = panes[key]; return f end
  local F = CreateFrame("Frame", key == "bars" and "AM5MessageBars" or "AM5MessageCard", UIParent); F.key = key
  F:SetFrameStrata("FULLSCREEN_DIALOG"); F:EnableMouse(true); F:SetMovable(true); F:RegisterForDrag("LeftButton"); F:SetClampedToScreen(true); F:SetSize(300, 30); F:Hide()
  local title = key == "bars" and "Quest bars" or "Messages"
  F:SetScript("OnDragStart", function(s) if get("lock") ~= true then s.am5drag = true; s:StartMoving() end end)      -- 5.0.735: a redraw leaves a window alone while it is dragged
  F:HookScript("OnHide", function(s) if s.am5drag then s:StopMovingOrSizing(); s.am5drag = nil end end)
  F:SetScript("OnDragStop", function(s) s:StopMovingOrSizing(); s.am5drag = nil; local p, _, rp, x, y = s:GetPoint(); AzerothMentor5DB.m = AzerothMentor5DB.m or {}; AzerothMentor5DB.m[posKey(s)] = { p, rp, x, y } end)   -- drag a window where you want it; it stays there
  F:SetScript("OnMouseUp", function(s, b) if b == "RightButton" and AzerothMentor5DB.m then AzerothMentor5DB.m[posKey(s)] = nil; place(s) end end)   -- right-click: back to the default place
  F.cog = CreateFrame("Button", nil, F); F.cog:SetSize(14, 14); F.cog:SetPoint("TOPRIGHT", -3, -3); F.cog:SetAlpha(.7); F.cog:Hide(); F.cog:SetFrameLevel((tonumber(F:GetFrameLevel()) or 1) + 20)
  F.cog.t = F.cog:CreateTexture(nil, "OVERLAY"); F.cog.t:SetAllPoints(); F.cog.t:SetTexture("Interface\\Buttons\\UI-OptionsButton"); F.cog.t:SetVertexColor(.8, .82, .9)
  F.cog:SetScript("OnClick", function() openOptions(F) end)
  F.cog:SetScript("OnEnter", function(s) s:SetAlpha(1); if _G.GameTooltip then GameTooltip:SetOwner(s, "ANCHOR_LEFT"); GameTooltip:SetText("Options"); GameTooltip:AddLine("Size, opacity, lock and reset for this window.", 1, 1, 1, true); GameTooltip:Show() end end)
  F.cog:SetScript("OnLeave", function(s) s:SetAlpha(.7); if _G.GameTooltip then GameTooltip:Hide() end end)
  -- 5.0.672: finished bars can be cleared from the card itself: this button (while the mouse is on the card) clears them all, a right-click on a bar clears that one
  if key == "bars" then
    F.clr = ns.Window.Button(F, "Clear done", function() M.ClearDone() end, 92, 18); F.clr:SetPoint("TOPRIGHT", F, "BOTTOMRIGHT", 0, 1); F.clr:SetFrameLevel((tonumber(F:GetFrameLevel()) or 1) + 20); F.clr:Hide()
    F.clr:HookScript("OnLeave", function() ns.Sched.After(.4, function() if not F:IsMouseOver() and not F.clr:IsMouseOver() then F.clr:Hide(); F.cog:Hide(); paint() end end) end)
  end
  F:SetScript("OnEnter", function(s) M.Hover(s); if _G.GameTooltip then GameTooltip:SetOwner(s, "ANCHOR_BOTTOM"); GameTooltip:AddLine(title, 1, 1, 1); GameTooltip:AddLine(key == "bars" and "Drag to move it. Right-click a bar to clear it." or "Drag to move it. Right-click puts it back.", .8, .8, .8, true); GameTooltip:Show() end end)
  F:SetScript("OnLeave", function(s) if _G.GameTooltip then GameTooltip:Hide() end ns.Sched.After(.4, function() if F.cog and not F:IsMouseOver() and not (F.clr and F.clr:IsMouseOver()) then F.cog:Hide(); if F.clr then F.clr:Hide() end end; if F:IsShown() then ns.Sched.After(.1, function() paint() end) end end) end)
  F.lines = {}
  for i = 1, MAXL do local fs = F:CreateFontString(nil, "OVERLAY", "GameFontHighlight"); fs:SetJustifyH("CENTER"); F.lines[i] = fs end
  if ns.Window and ns.Window.Skin then pcall(ns.Window.Skin, F) end
  panes[key] = F; f = F
  return F
end
place = function(F)
  F = F or f; if not F or F.am5drag then return end
  F:ClearAllPoints()
  local a = _G.UIErrorsFrame
  local sp = AzerothMentor5DB and AzerothMentor5DB.m and AzerothMentor5DB.m[posKey(F)]
  if sp and sp[1] then F:SetPoint(sp[1], UIParent, sp[2] or sp[1], sp[3] or 0, sp[4] or 0)
  elseif F.key == "text" and panes.bars and panes.bars:IsShown() and get("split") ~= false then F:SetPoint("TOP", panes.bars, "BOTTOM", 0, -4)   -- the other lines sit just under the quest bars until you move them
  elseif a then F:SetPoint("TOP", a, "TOP", 0, -4) else F:SetPoint("TOP", UIParent, "TOP", 0, -140) end
  F:SetScale((tonumber(get(sk(F, "scale"))) or 100) / 100); F:SetAlpha((tonumber(get(sk(F, "alpha"))) or 100) / 100)
end
local function barColour(fr) if fr >= 1 then return .3, .8, .35 elseif fr >= .67 then return .45, .75, .3 elseif fr >= .34 then return .9, .8, .1 end return .93, .55, .32 end
-- 5.0.523: which quest a bar belongs to (the quest log's objective texts), its turn-in NPC from the shipped quest data, and whether the whole quest is complete
-- 5.0.731: Forever answers through C_QuestLog; the old quest log functions are only the way out when it does not. An objective is written "Relic: 2/7" or "2/7 Relic".
local function logRows()      -- { { id =, title =, idx =, done = }, ... }
  local out, QL = {}, _G.C_QuestLog
  if QL and QL.GetNumQuestLogEntries and QL.GetInfo then
    for i = 1, math.min(A.Num(A.Safe(QL.GetNumQuestLogEntries)) or 0, 60) do
      local q = A.Safe(QL.GetInfo, i)
      if type(q) == "table" and not q.isHeader and q.questID then out[#out + 1] = { id = q.questID, title = q.title, idx = i } end
    end
  end
  if #out == 0 and _G.GetNumQuestLogEntries and _G.GetQuestLogTitle then
    for i = 1, math.min(A.Num(A.Safe(_G.GetNumQuestLogEntries)) or 0, 60) do
      local ok, title, _, _, hdr, _, done, _, qid = pcall(_G.GetQuestLogTitle, i)
      if ok and title and not hdr then out[#out + 1] = { id = qid, title = title, idx = i, done = done == 1 } end
    end
  end
  return out
end
local function splitGoal(t)      -- label, have, need
  if type(t) ~= "string" or A.IsSecret(t) then return nil end
  local l, a, b = t:match("^(.-)%s*:?%s*(%d+)%s*/%s*(%d+)%s*$"); if l and l ~= "" then return l, tonumber(a), tonumber(b) end
  a, b, l = t:match("^%s*(%d+)%s*/%s*(%d+)%s*:?%s*(.-)%s*$"); if l and l ~= "" then return l, tonumber(a), tonumber(b) end
  return t
end
local function goals(q)      -- { { label, have, need, type, finished }, ... }
  local out, QL = {}, _G.C_QuestLog
  local l = q.id and QL and QL.GetQuestObjectives and A.Safe(QL.GetQuestObjectives, q.id)
  if type(l) == "table" and #l > 0 then
    for _, o in ipairs(l) do local lb, x, y = splitGoal(o.text); out[#out + 1] = { lb or "", x or A.Num(o.numFulfilled), y or A.Num(o.numRequired), o.type, o.finished == true } end
  elseif _G.GetNumQuestLeaderBoards and _G.GetQuestLogLeaderBoard then
    for j = 1, A.Num(A.Safe(_G.GetNumQuestLeaderBoards, q.idx)) or 0 do
      local ok, txt, typ, fin = pcall(_G.GetQuestLogLeaderBoard, j, q.idx); if ok then local lb, x, y = splitGoal(txt); out[#out + 1] = { lb or "", x, y, typ, fin and true or false } end
    end
  end
  return out
end
local function questFor(label)
  local want = label:lower()
  for _, r in ipairs(logRows()) do
    for j, g in ipairs(goals(r)) do
      if g[1]:lower() == want then
        local q = { id = r.id, name = r.title, idx = r.idx, j = j, type = g[4] }
        local rec = r.id and ((ns.Seed and ns.Seed.quests and ns.Seed.quests[r.id]) or (_G.AzerothMentor5Data and _G.AzerothMentor5Data.quests and _G.AzerothMentor5Data.quests[r.id]))
        if rec and rec.tn then q.npc, q.map, q.x, q.y = rec.tn, rec.tm, tonumber(rec.tx), tonumber(rec.ty) end
        return q
      end
    end
  end
end
-- ---------- your party on a quest bar (5.0.728) ----------
-- Who else has the quest and how far they are. Three sources, best first: other Mentor users send their counts ("P|quest|2/3,0/1" to the party, when a count of theirs changes, and once back when
-- somebody else's arrives); the game's own party progress text, which knows members without Mentor; and "is this member on the quest", which only gives a question mark.
local shared, first, sentAt = {}, {}, {}
local function full(n) if type(n) ~= "string" or A.IsSecret(n) or n == "" then return nil end return (n:gsub("%-.*$", "")) end
local function partyOn() return get("party") ~= false and A.Yes(_G.IsInGroup) and not A.Yes(_G.IsInRaid) end
local function logIndex(qid) for _, r in ipairs(logRows()) do if r.id == qid then return r.idx, r end end end
local function counts(qid)      -- "2/3,0/1" from your own log; nil when you do not have the quest
  local _, r = logIndex(qid); if not r then return nil end
  local out = {}
  for j, g in ipairs(goals(r)) do out[j] = (g[2] and g[3]) and (g[2] .. "/" .. g[3]) or (g[5] and "1/1" or "0/1") end
  return #out > 0 and table.concat(out, ",") or nil
end
local function sendCounts(qid)
  if not (qid and partyOn() and ns.Party and ns.Party.Send) then return end
  local c = counts(qid); if c and #c < 200 and ns.Party.Send("P|" .. qid .. "|" .. c) then sentAt[qid] = A.Now() end
end
function M.PartyMsg(text, sender)
  local nm = full(sender); local qid, c = text:match("^P|(%d+)|([%d/,]+)$"); qid = tonumber(qid)
  if not (nm and qid) or nm == full(A.Safe(_G.UnitName, "player")) then return end
  local t = { t = A.Now() }; for a, b in c:gmatch("(%d+)/(%d+)") do t[#t + 1] = { tonumber(a), tonumber(b) }; if #t >= 12 then break end end
  if #t == 0 then return end
  if not shared[nm] then shared[nm] = {}; local w = nm:match("^%S+"); if first[w] == nil then first[w] = nm elseif first[w] ~= nm then first[w] = false end end
  shared[nm][qid] = t
  if (not sentAt[qid] or A.Now() - sentAt[qid] > 30) and partyOn() and logIndex(qid) then sentAt[qid] = A.Now(); ns.Sched.After(1, function() sendCounts(qid) end) end      -- they hear yours back, once
  M.PartyDirty()
end
function M.PartyDirty() ns.Ev.Coalesce("toastsparty", .5, function() for _, e in ipairs(list) do if e.kind == "prog" then paint(); return end end end) end
-- the game's own text: member names, each followed by their objectives
local gameSeen = {}
local function gameProgress(qid)
  local c = gameSeen[qid]; if c and A.Now() - c.t < 2 then return c end
  c = { t = A.Now() }; gameSeen[qid] = c
  local TI = _G.C_TooltipInfo; if not (TI and TI.GetQuestPartyProgress) then return c end
  local ok, d = pcall(TI.GetQuestPartyProgress, qid, true, true)
  if not (ok and type(d) == "table" and type(d.lines) == "table") then return c end
  local cur
  for _, l in ipairs(d.lines) do
    local s = l.leftText
    if type(s) == "string" and not A.IsSecret(s) then
      s = s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("^[%s%-]+", ""):gsub("%s+$", "")
      local a, b = s:match("(%d+)%s*/%s*(%d+)")
      if a then if cur then cur[#cur + 1] = { tonumber(a), tonumber(b), s } end elseif s ~= "" then cur = {}; c[full(s)] = cur end
    end
  end
  return c
end
-- everyone else on this objective: { { name =, class =, n =, m = }, ... } (n nil: on the quest, count unknown), then how much the party still needs together
function M.PartyFor(e)
  local q = e.q; if not (q and q.id and q.j and partyOn() and ns.Party and ns.Party.Units) then return nil end
  local out, game = {}, nil
  for _, u in ipairs(ns.Party.Units()) do
    if A.Yes(_G.UnitExists, u) and not A.Yes(_G.UnitIsUnit, u, "player") then
      local nm = full(A.Safe(_G.UnitName, u))
      if nm then
        local on; if _G.C_QuestLog and C_QuestLog.IsUnitOnQuest then on = A.Safe(C_QuestLog.IsUnitOnQuest, u, q.id) elseif q.idx and _G.IsUnitOnQuest then on = A.Safe(_G.IsUnitOnQuest, q.idx, u) end
        local s = shared[nm] or (first[nm] and shared[first[nm]]); s = s and s[q.id]
        if s and on == false and A.Now() - s.t > 120 then s = nil end      -- handed in or dropped since
        local c = s and s[q.j]; if c and c[2] ~= e.m then c = nil end
        if not c then
          game = game or gameProgress(q.id)
          for _, o in ipairs(game[nm] or {}) do if o[2] == e.m and o[3]:find(e.label, 1, true) then c = o; break end end
        end
        local _, cls = A.Safe(_G.UnitClass, u); out[#out + 1] = { name = nm, class = A.Str(cls), n = c and math.min(c[1], c[2]) or nil, m = e.m, off = (not c and on == false) or nil }      -- 5.0.731: somebody without the quest is named too, so the line is always there
      end
    end
  end
  if #out == 0 then return nil end
  -- a kill counts for everyone near it, so the party needs as many as whoever is furthest behind; items are picked up by each member, so those add up
  local kill, left, have, all, unk = q.type == "monster", math.max(0, e.m - e.n), math.min(e.n, e.m), e.m, false
  for _, p in ipairs(out) do
    if p.off then out.offs = (out.offs or 0) + 1 elseif not p.n then unk = true elseif kill then left = math.max(left, p.m - p.n) else left = left + p.m - p.n; have = have + p.n; all = all + p.m end
  end
  out.left, out.kill, out.unknown = left, kill, unk; if not kill then out.have, out.all = have, all end
  return out
end
-- true while a party member on this quest is not finished with the objective (a count the game does not share is not finished)
function M.PartyWaits(e)
  if get("waitGroup") == false then return false end
  local p = M.PartyFor(e); if not p then return false end
  for _, x in ipairs(p) do if not x.off and not (x.n and x.n >= x.m) then return true end end
  return false
end
local function partyTexts(p)
  local t = {}
  for _, x in ipairs(p) do t[#t + 1] = A.ClassText(x.name:match("^%S+") or x.name, x.class) .. " " .. (x.off and "|cff8a8a92no quest|r" or x.n and ((x.n >= x.m and "|cff8fd18f" or "|cffd5d8e4") .. x.n .. "/" .. x.m .. "|r") or "|cff9a9a9a?|r") end
  local more = p.unknown and "+" or ""
  local tot = (p.offs == #p) and "" or (p.left == 0 and not p.unknown) and "|cff8fd18fParty done|r" or ("|cffe9b949Party|r " .. ((p.all and not p.unknown) and (p.have .. "/" .. p.all .. "  ") or "") .. "|cff9a9a9a" .. p.left .. more .. " left|r")
  return table.concat(t, "  "), tot
end
M.PartyTexts = partyTexts
local function questDone(q)
  if not (q and q.idx) then return false end
  if q.id and _G.C_QuestLog and C_QuestLog.IsComplete then return A.Yes(C_QuestLog.IsComplete, q.id) end
  if not _G.GetQuestLogTitle then return false end
  local ok, _, _, _, hdr, _, done = pcall(_G.GetQuestLogTitle, q.idx)
  return ok and done == 1
end
local function rowClick(fs, btn)
  local e = fs.entry; local q = e and e.q; if not q then return end
  if questDone(q) and q.npc and q.x and q.map and ns.Places and ns.Places.Lead then
    ns.Places.Lead({ label = q.npc, map = q.map, get = function() return q.x / 1000, q.y / 1000 end })
  elseif q.idx then
    if _G.QuestLog_OpenToQuest then pcall(_G.QuestLog_OpenToQuest, q.idx) elseif _G.ToggleQuestLog then pcall(_G.ToggleQuestLog) end
  end
end
local function slot(i)      -- one line: a text, plus the quest bar parts (made on first use)
  local F = f
  local fs = F.lines[i]
  if not fs.cnt then
    fs.cnt = F:CreateFontString(nil, "OVERLAY", "GameFontHighlight"); fs.cnt:SetJustifyH("RIGHT"); fs.ic = f:CreateTexture(nil, "OVERLAY"); fs.ic:SetSize(14, 14); fs.ic:SetTexCoord(.08, .92, .08, .92)
    fs.bg = F:CreateTexture(nil, "ARTWORK"); fs.fill = f:CreateTexture(nil, "OVERLAY")
    fs.btn = CreateFrame("Button", nil, F); fs.btn:SetFrameLevel((tonumber(F:GetFrameLevel()) or 1) + 6); fs.btn:RegisterForClicks("LeftButtonUp", "RightButtonUp"); fs.btn:RegisterForDrag("LeftButton"); fs.btn:Hide()
    fs.btn:SetScript("OnClick", function(_, btn) if btn == "RightButton" then M.ClearOne(fs.entry) else rowClick(fs) end end)
    fs.btn:SetScript("OnDragStart", function() if get("lock") ~= true then F.am5drag = true; F:StartMoving() end end)
    fs.btn:SetScript("OnDragStop", function() F:GetScript("OnDragStop")(F) end)
    fs.btn:SetScript("OnEnter", function(b)
      M.Hover(F); local e = fs.entry; local q = e and e.q; if not (e and _G.GameTooltip) then return end
      GameTooltip:SetOwner(b, "ANCHOR_BOTTOM"); GameTooltip:SetText(q and q.name or e.label, 1, 1, 1); GameTooltip:AddLine("Right-click: clear this bar.", .8, .8, .8, true)
      if not q then GameTooltip:Show(); return end
      if questDone(q) then GameTooltip:AddLine(q.npc and ("Done. Click to be led to " .. q.npc .. ".") or "Done. Turn it in.", .4, 1, .4, true) else GameTooltip:AddLine("Click to open it in the quest log.", .8, .8, .8, true) end
      if q.npc then GameTooltip:AddLine("Turn in: " .. q.npc, 1, .82, 0) end
      local pt = e.party
      if pt then
        GameTooltip:AddLine(" "); for _, x in ipairs(pt) do GameTooltip:AddDoubleLine(A.ClassText(x.name, x.class), x.n and (x.n .. " / " .. x.m) or x.off and "not on the quest" or "count unknown", 1, 1, 1, .85, .87, .92)
          if not x.n and not x.off then local v, n = ns.Party.PeerVersion and ns.Party.PeerVersion(x.name); if v then GameTooltip:AddLine(n and n < 5000731 and ("They run Mentor " .. v .. ". Counts need 5.0.731 or newer.") or ("They run Mentor " .. v .. ". Their count comes with their next kill or item."), 1, .78, .3, true) end end
        end
        GameTooltip:AddLine(pt.kill and "A kill counts for everyone near it, so the party needs as many as the one furthest behind." or "Everyone picks up their own, so the party's number is all of them added up.", .6, .62, .68, true)
        if pt.unknown then GameTooltip:AddLine("A question mark: they have the quest, but the game does not say how far they are. Members with Mentor always show.", .6, .62, .68, true) end
      end
      GameTooltip:Show() end)
    fs.btn:SetScript("OnLeave", function() if _G.GameTooltip then GameTooltip:Hide() end local l = F:GetScript("OnLeave"); if l then l(F) end end)      -- leaving over a bar hides the cogwheel and button too
    fs.lead = fs:GetParent():CreateTexture(nil, "OVERLAY"); fs.lead:SetSize(14, 14); fs.lead:SetTexture("Interface\\Icons\\INV_Misc_Map_01"); fs.lead:SetTexCoord(.08, .92, .08, .92); fs.lead:Hide()
    fs.p1 = F:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); fs.p1:SetJustifyH("LEFT"); fs.p1:SetWordWrap(false); fs.p2 = F:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); fs.p2:SetJustifyH("RIGHT")
    fs.tick = F:CreateTexture(nil, "OVERLAY"); fs.tick:SetColorTexture(1, 1, 1, .9); fs.tick:SetSize(2, 10)
  end
  return fs
end
local function paintPane(key, view)
  local F = panes[key]
  if #view == 0 then if F then F:Hide() end return end
  F = build(key)
  local n = math.min(#view, MAXL); local w, y = 40, 7   -- 5.0.516: compact, the card is only as wide and tall as its text
  for i = 1, MAXL do
    local fs = slot(i); local e = view[#view - (MAXL - i)]; if fs.ic then fs.ic:Hide() end; fs.entry = nil; if fs.btn then fs.btn:Hide(); fs.lead:Hide() end
    fs:Hide(); fs.cnt:Hide(); fs.bg:Hide(); fs.fill:Hide(); fs.tick:Hide(); fs.p1:Hide(); fs.p2:Hide()
    if e then
      fs:ClearAllPoints(); fs:SetWidth(0)
      if e.kind == "head" then
        fs:SetJustifyH("LEFT"); fs:SetText("|cff9aa0b4" .. e.text .. "|r"); fs:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -y); fs:Show(); y = y + 15
      elseif e.kind == "prog" then
        local fr = math.max(0, math.min(1, e.n / math.max(1, e.m))); local r, g, b = barColour(fr); local BW = 200
        fs:SetJustifyH("LEFT"); fs:SetText(hex(1, 1, 1) .. e.label .. "|r"); fs:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -y); fs:Show()
        fs.cnt:SetText(hex(r, g, b) .. e.n .. " / " .. e.m .. "|r" .. (e.n < e.m and ("  |cff9a9a9a" .. (e.m - e.n) .. " left|r") or "  |cff8fd18fdone|r")); fs.cnt:ClearAllPoints(); fs.cnt:SetPoint("TOPRIGHT", f, "TOPRIGHT", -14, -y); fs.cnt:Show()
        local lw = (tonumber(fs:GetStringWidth()) or 0) + (tonumber(fs.cnt:GetStringWidth()) or 0) + 40
        BW = math.max(BW, lw)
        local pt = M.PartyFor(e); e.party = pt
        if pt then      -- the line under the bar: the others' counts at the left, the party as a whole at the right
          local a, b2 = partyTexts(pt); fs.p1:SetWidth(0); fs.p1:SetText(a); fs.p2:SetText(b2)
          local w1, w2 = tonumber(fs.p1:GetStringWidth()) or 0, tonumber(fs.p2:GetStringWidth()) or 0
          BW = math.max(BW, math.min(420, w1 + w2 + 18))
          if w1 + w2 + 18 > BW then fs.p1:SetWidth(math.max(40, BW - w2 - 18)) end
          fs.p1:ClearAllPoints(); fs.p1:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -(y + 26)); fs.p1:Show()
          fs.p2:ClearAllPoints(); fs.p2:SetPoint("TOPRIGHT", f, "TOPRIGHT", -14, -(y + 26)); fs.p2:Show()
        end
        w = math.max(w, BW + 28)
        fs.bg:ClearAllPoints(); fs.bg:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -(y + 17)); fs.bg:SetPoint("TOPRIGHT", f, "TOPRIGHT", -14, -(y + 17)); fs.bg:SetHeight(5); fs.bg:SetColorTexture(.45, .45, .48, .55); fs.bg:Show()
        fs.fill:ClearAllPoints(); fs.fill:SetPoint("TOPLEFT", fs.bg, "TOPLEFT", 0, 0); fs.fill:SetHeight(5); fs.fill:SetColorTexture(r, g, b, 1)
        fs.fill:SetWidth(math.max(1, (BW) * fr)); fs.fill:Show()
        fs.tick:ClearAllPoints(); fs.tick:SetPoint("LEFT", fs.fill, "RIGHT", -1, 0); fs.tick:SetShown(fr > 0 and fr < 1)
        fs.entry = e
        if fs.btn then
          fs.btn:ClearAllPoints(); fs.btn:SetPoint("TOPLEFT", f, "TOPLEFT", 6, -(y - 2)); fs.btn:SetPoint("TOPRIGHT", f, "TOPRIGHT", -6, -(y - 2)); fs.btn:SetHeight(pt and 42 or 27); fs.btn:Show()
          if e.q and e.n >= e.m and e.q.npc and questDone(e.q) then fs.lead:ClearAllPoints(); fs.lead:SetPoint("RIGHT", fs.cnt, "LEFT", -4, 0); fs.lead:Show(); w = math.max(w, BW + 28 + 18) end
        end
        e.bw = BW; y = y + (pt and 44 or 29)
      else
        local ic = (get("icons") ~= false) and e.icon or nil
        fs:SetJustifyH("CENTER"); fs:SetText(hex(e.r, e.g, e.b) .. e.text .. "|r"); fs:SetPoint("TOP", f, "TOP", ic and 9 or 0, -y); fs:Show()
        local long = (tonumber(fs:GetStringWidth()) or 0) > 420; if long then fs:SetWordWrap(true); fs:SetWidth(420) else fs:SetWidth((tonumber(fs:GetStringWidth()) or 0) + 2) end      -- a long line runs over two or three rows
        if ic and fs.ic then fs.ic:SetTexture(ic); fs.ic:ClearAllPoints(); fs.ic:SetPoint("RIGHT", fs, "LEFT", -4, 0); fs.ic:Show() end
        w = math.max(w, (long and 420 or tonumber(fs:GetStringWidth()) or 0) + 26 + (ic and 36 or 0)); y = y + (long and math.max(18, (tonumber(fs:GetStringHeight()) or 14) + 4) or 18)
      end
    end
  end
  f:SetSize(math.min(w, 700), y + 3)
  -- the bar fill is sized in pixels from the widest row, so set it again once the card width is known
  for i = 1, MAXL do local e = view[#view - (MAXL - i)]; local fs = f.lines[i]; if e and e.kind == "prog" and fs.fill then local bw = f:GetWidth() - 28; fs.fill:SetWidth(math.max(1, bw * math.max(0, math.min(1, e.n / math.max(1, e.m))))) end end
  place(f)
  if ns.Window and ns.Window.Skin then pcall(ns.Window.Skin, f) end   -- 5.0.513: Skin hooks OnHide to hide the panel, so it has to be put back every time the card shows (it was only skinned once, so every later message had no panel)
  f:Show()
end
paint = function()
  if not (f or panes.text or panes.bars) then return end
  local now = A.Now(); local keep = {}
  local over = false; for _, p in pairs(panes) do if p:IsShown() and p:IsMouseOver() then over = true end end   -- the mouse is on a window (cogwheel, dragging): nothing expires under it
  for _, e in ipairs(list) do if e.till > now or over then keep[#keep + 1] = e end end
  list = keep
  if #list == 0 then for _, p in pairs(panes) do p:Hide() end return end
  local bars, txt = {}, {}
  -- 5.0.627 "Hide done": a finished bar (15 / 15) shows for a few seconds so you see it complete, then leaves the card
  local hideDone = get("hideDone") == true
  for _, e in ipairs(list) do
    if e.kind == "prog" then
      local gone = false
      if hideDone and (tonumber(e.n) or 0) >= (tonumber(e.m) or 1) and M.PartyWaits(e) then e.doneAt = nil      -- 5.0.738: somebody in the group still needs it
      elseif hideDone and (tonumber(e.n) or 0) >= (tonumber(e.m) or 1) then
        if not e.doneAt then e.doneAt = now; ns.Sched.After(4.2, function() if paint then paint() end end) end
        gone = now - e.doneAt >= 4
      else e.doneAt = nil end
      if not gone then bars[#bars + 1] = e end
    else txt[#txt + 1] = e end
  end
  if #bars == 0 and #txt == 0 then for _, p in pairs(panes) do p:Hide() end return end
  if #bars > 5 then for i = #bars, 1, -1 do if #bars > 5 and (tonumber(bars[i].n) or 0) >= (tonumber(bars[i].m) or 1) then table.remove(bars, i) end end end      -- five fit: what you still have to do goes first
  if get("group") ~= false then   -- bars of quests handed in to the same NPC sit together under that NPC's name
    local idx = {}; for i, e in ipairs(bars) do idx[e] = i end
    -- 5.0.533: nearest turn-in NPC first (same map as you: distance on the map; other maps after, by name); Group sort off in Settings = by name only
    local px, py, pmap
    if get("near") ~= false and _G.C_Map and _G.C_Map.GetBestMapForUnit then
      pmap = A.Safe(_G.C_Map.GetBestMapForUnit, "player")
      local pos = pmap and A.Safe(_G.C_Map.GetPlayerMapPosition, pmap, "player")
      if pos and pos.GetXY then local okx, x, y = pcall(pos.GetXY, pos); if okx then px, py = x, y end end
    end
    local function dist(e) local q = e.q; if not (px and q and q.npc and q.x and q.y and q.map and q.map == pmap) then return nil end local dx, dy = q.x / 1000 - px, q.y / 1000 - py; return dx * dx + dy * dy end
    table.sort(bars, function(a, b)
      local na, nb = a.q and a.q.npc or "~", b.q and b.q.npc or "~"
      if na ~= nb then
        local da, db2 = dist(a), dist(b)
        if da and db2 and da ~= db2 then return da < db2 end
        if da and not db2 then return true elseif db2 and not da then return false end
        return na < nb
      end
      return idx[a] < idx[b] end)
  end
  local groups, lastN = {}, nil
  for _, e in ipairs(bars) do groups[(e.q and e.q.npc) or "~"] = true end
  local gc = 0; for _ in pairs(groups) do gc = gc + 1 end
  local vb, vt = {}, {}
  for i = math.max(1, #bars - 4), #bars do
    local e = bars[i]; local nm = e.q and e.q.npc
    if get("group") ~= false and gc > 1 and nm ~= lastN then vb[#vb + 1] = { kind = "head", text = nm or "Other" }; lastN = nm end
    vb[#vb + 1] = e
  end
  for i = math.max(1, #txt - 2), #txt do vt[#vt + 1] = txt[i] end
  if get("split") ~= false then paintPane("bars", vb); paintPane("text", vt)
  else for _, e in ipairs(vt) do vb[#vb + 1] = e end paintPane("bars", {}); paintPane("text", vb) end
  if panes.text and panes.text:IsShown() then place(panes.text) end
end
local function isDone(e) return e.kind == "prog" and (tonumber(e.n) or 0) >= (tonumber(e.m) or 1) end
function M.Repaint() if paint then paint() end end
function M.ClearOne(e) if not e then return end for i = #list, 1, -1 do if list[i] == e then table.remove(list, i) end end paint(); M.Zone() end
function M.ClearDone() for i = #list, 1, -1 do if isDone(list[i]) then table.remove(list, i) end end if _G.GameTooltip then GameTooltip:Hide() end; if panes.bars and panes.bars.clr then panes.bars.clr:Hide() end; paint(); M.Zone() end
function M.Hover(F) F.cog:Show(); if F.clr then local any = false; for _, e in ipairs(list) do if isDone(e) then any = true; break end end F.clr:SetShown(any) end end
-- 5.0.497: the game fades its message frame by setting its alpha every frame, which undid the hiding after the first message; the lines are now cleared out of it as they arrive
local function wipeGame()
  local a = _G.UIErrorsFrame; if a then if a.SetAlpha then a:SetAlpha(0) end if a.Clear then pcall(a.Clear, a) end end
  if get("raid") ~= false and _G.RaidNotice_Clear then for _, fr in ipairs({ _G.RaidWarningFrame, _G.RaidBossEmoteFrame }) do if fr then pcall(_G.RaidNotice_Clear, fr) end end end
end
function M.Add(text, r, g, b)
  if active() then wipeGame(); ns.Sched.After(.05, wipeGame) end      -- 5.0.496: the game text stays hidden whatever put it back
  if not active() or type(text) ~= "string" or A.IsSecret(text) or text == "" then return end
  if text:find("attach more than", 1, true) and ns.Modules.IsOn("mail") and ns.Settings.Get("mail", "more") ~= false then return end      -- 5.0.499: Mentor Mail carries the extra items as more letters, so the game's 12-item complaint is not shown
  build()
  local secs = tonumber(get("secs")) or 4
  local lab, n, m = text:match("^(.-):%s*(%d+)%s*/%s*(%d+)%s*$")
  if lab and partyOn() then ns.Ev.Coalesce("toastssend", .8, function() local q = questFor(lab); if q then sendCounts(q.id) end end) end      -- your party hears your new count
  if lab and get("bar") ~= false then
    n, m = tonumber(n), tonumber(m)
    for _, e in ipairs(list) do if e.kind == "prog" and e.label == lab then e.n, e.m, e.till = n, m, A.Now() + (holdOn() and 1e9 or secs); e.sticky = holdOn() or nil; if not e.q then e.q = questFor(lab) end; M.Zone(); paint(); ns.Sched.After(secs + .1, paint); return end end
    list[#list + 1] = { kind = "prog", q = questFor(lab), label = lab, n = n, m = m, text = text, till = A.Now() + (holdOn() and 1e9 or secs), sticky = holdOn() or nil }; M.Zone()
    while #list > 12 do table.remove(list, 1) end
    paint(); ns.Sched.After(secs + .1, paint); return
  end
  for _, e in ipairs(list) do if e.text == text then e.till = A.Now() + secs; paint(); ns.Sched.After(secs + .1, paint); return end end
  local rr, gg, bb = tonumber(r) or 1, tonumber(g) or .82, tonumber(b) or 0
  local e_zone = M.zoneNext
  local icon = "Interface\\Icons\\INV_Misc_Note_01"      -- 5.0.520: a small picture in front of each line: a warning for an error, a map for a place, a star for another addon's line
  if rr > .85 and gg < .35 and bb < .35 then icon = "Interface\\DialogFrame\\UI-Dialog-Icon-AlertNew"
  elseif text:find("^Discovered") or e_zone then icon = "Interface\\Icons\\INV_Misc_Map_01"
  elseif text:find("^Polestar") then icon = "Interface\\Icons\\Spell_Holy_MagicalSentry" end
  list[#list + 1] = { text = text, r = rr, g = gg, b = bb, till = A.Now() + secs, icon = icon }
  while #list > 12 do table.remove(list, 1) end
  paint(); ns.Sched.After(secs + .1, paint)
end
-- 5.0.709: Mentor's own lines ("You are missing materials for ...") on the same card, in the accent colour with Mentor's mark. Stays longer the longer it is. true when it was shown here
function M.Say(text)
  if not active() or type(text) ~= "string" or text == "" then return false end
  build()
  local secs = math.min(12, math.max(tonumber(get("secs")) or 4, 2.5 + #text / 18)); local r, g, b = ns.Theme.C("accent")
  for i = #list, 1, -1 do if list[i].text == text then table.remove(list, i) end end
  list[#list + 1] = { text = text, r = r, g = g, b = b, till = A.Now() + secs, icon = "Interface\\AddOns\\AzerothMentor5\\Core\\icon.tga", mentor = true }
  while #list > 12 do table.remove(list, 1) end
  paint(); ns.Sched.After(secs + .1, paint); return true
end
-- 5.0.513: quest bars stay on the card until you travel to a new zone (one zone event, only while a bar is held)
function M.Zone()
  local any = false; for _, e in ipairs(list) do if e.sticky then any = true; break end end
  if any then
    ns.Ev.On("ZONE_CHANGED_NEW_AREA", "toastshold", function()
      for i = #list, 1, -1 do if list[i].sticky then table.remove(list, i) end end
      ns.Ev.Off("ZONE_CHANGED_NEW_AREA", "toastshold"); paint()
    end)
  else ns.Ev.Off("ZONE_CHANGED_NEW_AREA", "toastshold") end
  -- 5.0.527: a quest bar goes away when you hand the quest in (or drop it). Matched by quest id; a moment later any bar whose quest has left the log goes too
  local prog = false; for _, e in ipairs(list) do if e.kind == "prog" then prog = true; break end end
  if prog and get("party") ~= false then ns.Ev.On("UNIT_QUEST_LOG_CHANGED", "toastsparty", function(_, u) if u ~= "player" then gameSeen = {}; M.PartyDirty() end end); ns.Ev.On("GROUP_ROSTER_UPDATE", "toastsparty", M.PartyDirty)
  else ns.Ev.Off("UNIT_QUEST_LOG_CHANGED", "toastsparty"); ns.Ev.Off("GROUP_ROSTER_UPDATE", "toastsparty") end
  if prog then
    local function gone(id)
      for i = #list, 1, -1 do local e = list[i]; if e.kind == "prog" and e.q and ((id and e.q.id == id) or (not id and not questFor(e.label))) then table.remove(list, i) end end
      paint(); M.Zone()
    end
    ns.Ev.On("QUEST_TURNED_IN", "toastsquest", function(_, id) gone(tonumber(id)); ns.Sched.After(1.5, function() gone(nil) end) end)
    ns.Ev.On("QUEST_REMOVED", "toastsquest", function(_, id) gone(tonumber(id)); ns.Sched.After(1.5, function() gone(nil) end) end)
  else ns.Ev.Off("QUEST_TURNED_IN", "toastsquest"); ns.Ev.Off("QUEST_REMOVED", "toastsquest") end
end
-- 5.0.513: on-screen chat bubbles (say, yell, party, NPC speech) get the Mentor panel. Scanned only a moment after a chat line arrives, never on a timer
local function skinBubbles()
  if not (active() and get("bubbles") ~= false and ns.Window and ns.Window.Skin) then return end
  local list2 = {}
  local CB = _G.C_ChatBubbles
  if CB and CB.GetAllChatBubbles then local ok, r = pcall(CB.GetAllChatBubbles); if ok and type(r) == "table" then list2 = r end
  elseif _G.WorldFrame then
    local n = select("#", _G.WorldFrame:GetChildren())
    for i = 1, math.min(n, 300) do local c = select(i, _G.WorldFrame:GetChildren()); if c then list2[#list2 + 1] = c end end
  end
  for _, b in ipairs(list2) do
    pcall(function()
      if b.IsForbidden and b:IsForbidden() then return end
      if not b.am5bub then
        local fs, tex = nil, {}
        for _, r in ipairs({ b:GetRegions() }) do
          local ot = r.GetObjectType and r:GetObjectType()
          if ot == "FontString" then fs = fs or r
          elseif ot == "Texture" then local t = r.GetTexture and r:GetTexture(); if type(t) == "string" and t:lower():find("chatbubble", 1, true) then tex[#tex + 1] = r end end
        end
        if not fs or #tex == 0 then return end
        b.am5bub = { fs = fs, tex = tex }
      end
      for _, t in ipairs(b.am5bub.tex) do t:SetAlpha(0) end
      pcall(ns.Window.Skin, b)
    end)
  end
end
function M.Bubbles() ns.Sched.After(.1, skinBubbles); ns.Sched.After(.6, skinBubbles) end
-- 5.0.514: "Discovered: South Gate Pass" is drawn by a text of its own that no message hook sees. A moment after a zone change the screen's texts are searched once for one starting with "Discovered";
-- it is then taken over (hidden, its words go to the card) and kept hooked, so the next discovery needs no search. Nothing runs between zone changes.
local function takeDiscover(fs, text)
  if type(text) ~= "string" or A.IsSecret(text) then return end
  if text:find("^%s*|?c?%x*%s*Discovered") or text:find("Discovered", 1, true) == 1 then
    pcall(fs.SetAlpha, fs, 0); M.Add(text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""), 1, .82, 0)
  elseif fs.am5disc then pcall(fs.SetAlpha, fs, 1) end
end
local function hookDiscover(fs)
  if fs.am5disc then return end
  fs.am5disc = true; M.found = (M.found or "") .. tostring((fs.GetName and fs:GetName()) or (fs.GetParent and fs:GetParent() and fs:GetParent().GetName and fs:GetParent():GetName()) or "?") .. " "
  pcall(hooksecurefunc, fs, "SetText", function(self, t) if active() and get("zone") ~= false then takeDiscover(self, t) end end)
end
function M.FindDiscover()
  if not (active() and get("zone") ~= false and _G.EnumerateFrames) then return end
  if M.discDone then return end
  local fr = _G.EnumerateFrames(); local n = 0
  while fr and n < 8000 do
    n = n + 1
    if not (fr.IsForbidden and fr:IsForbidden()) then
      local ok, regs = pcall(function() return { fr:GetRegions() } end)
      if ok then for _, r in ipairs(regs) do pcall(function()      -- 5.0.636: one region that refuses to be read must not stop the look at the rest
        if r.GetObjectType and r:GetObjectType() == "FontString" and r.GetText then
          local t = r:GetText()
          if type(t) == "string" and not A.IsSecret(t) and t:find("Discovered", 1, true) == 1 then hookDiscover(r); takeDiscover(r, t); M.discDone = true end
        end
      end) end end
    end
    fr = _G.EnumerateFrames(fr)
  end
end
-- 5.0.518: another addon's own pop-up line ("Polestar: Snowbound is ready to turn in") is drawn in that addon's frame, which no message hook sees. Until it is found, the screen's texts are
-- searched (at most every few seconds, after quest, loot and message events); the first one starting with the addon's name is taken over: its frame is hidden, its words go to the themed card,
-- and the searching stops. Later lines arrive through the text's own SetText.
local FOREIGN = { "Polestar" }
local function foreignName(t) if type(t) ~= "string" or A.IsSecret(t) then return nil end local c = t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""); for _, n in ipairs(FOREIGN) do if c:find(n .. ":", 1, true) == 1 then return c end end return nil end
local function topFrame(fs)
  local fr = fs.GetParent and fs:GetParent(); local n = 0
  while fr and fr.GetParent and fr:GetParent() ~= _G.UIParent and fr:GetParent() ~= nil and n < 10 do fr = fr:GetParent(); n = n + 1 end
  return fr
end
local function takeForeign(fs, t)
  local c = foreignName(t); if not c then return end
  M.Add(c, .7, .8, 1)
  local fr = fs.am5top or topFrame(fs); fs.am5top = fr
  if fr and fr ~= _G.UIParent and fr.SetAlpha then pcall(fr.SetAlpha, fr, 0) end
end
local scanning, scanAt = nil, -1e9
local function foreignLoaded()      -- 5.0.548: only look when the other addon is actually loaded (no Polestar, nothing to find)
  local C = _G.C_AddOns
  local f = (C and C.IsAddOnLoaded) or _G.IsAddOnLoaded
  if not f then return true end
  local ok, v = pcall(f, "Polestar")
  if not ok then return true end
  return v == true or v == 1
end
-- 5.0.548: the walk over every frame used to run in one go (up to 8000 frames) after each quest, loot or message event until the line was found: a hitch of seconds with many addons.
-- Now it runs in slices of about 3 ms a frame, at most once per 15 s, and only when the addon is loaded.
local curFrame
local function takeRegion(r)
  if not (r and r.GetObjectType and r:GetObjectType() == "FontString" and r.GetText and not r.am5fo) then return end
  local t = r:GetText()
  if foreignName(t) then
    local fr = curFrame
    r.am5fo = true; M.foreignDone = true; M.foundForeign = (M.foundForeign or "") .. tostring((r.GetName and r:GetName()) or (fr and fr.GetName and fr:GetName()) or "?") .. " "
    pcall(hooksecurefunc, r, "SetText", function(self, tx) if active() and get("foreign") ~= false then takeForeign(self, tx) end end)
    local top = topFrame(r); if top and top.HookScript then pcall(top.HookScript, top, "OnShow", function(self) if active() and get("foreign") ~= false then pcall(self.SetAlpha, self, 0) end end) end
    takeForeign(r, t)
  end
end
local function eachRegion(ok, ...)
  if not ok then return end
  for i = 1, select("#", ...) do takeRegion((select(i, ...))) end
end
function M.FindForeign()
  if M.foreignDone or scanning or not (active() and get("foreign") ~= false and _G.EnumerateFrames) then return end
  if not foreignLoaded() then return end
  local now = A.Now(); if now - scanAt < 15 then return end
  scanAt = now; scanning = true
  local fr, n, started = nil, 0, false
  local clock = _G.debugprofilestop
  local function finish()
    scanning = false; curFrame = nil
    if M.foreignDone then for _, e in ipairs({ "QUEST_LOG_UPDATE", "QUEST_ACCEPTED", "CHAT_MSG_LOOT", "CHAT_MSG_SYSTEM", "QUEST_TURNED_IN" }) do ns.Ev.Off(e, "toastsforeign") end end
  end
  local function step()
    if not (active() and get("foreign") ~= false) then finish(); return end
    local t0, cnt = clock and clock(), 0
    while true do
      if not started then started = true; fr = _G.EnumerateFrames() else fr = _G.EnumerateFrames(fr) end
      if not fr or n >= 8000 then finish(); return end
      n = n + 1; cnt = cnt + 1
      if not (fr.IsForbidden and fr:IsForbidden()) then curFrame = fr; eachRegion(pcall(fr.GetRegions, fr)) end
      if M.foreignDone then finish(); return end
      if (t0 and clock() - t0 > 3) or (not t0 and cnt >= 150) then break end
    end
    ns.Sched.After(0, step)
  end
  step()
end
local function hideGame(on)
  local a = _G.UIErrorsFrame; if a and a.SetAlpha then a:SetAlpha(on and 0 or 1) end
  local rw = _G.RaidWarningFrame; if rw and rw.SetAlpha then rw:SetAlpha((on and get("raid") ~= false) and 0 or 1) end
  local rb = _G.RaidBossEmoteFrame; if rb and rb.SetAlpha then rb:SetAlpha((on and get("raid") ~= false) and 0 or 1) end
end
function M.Apply()
  if not hooked then
    hooked = true
    if _G.UIErrorsFrame and _G.hooksecurefunc then pcall(hooksecurefunc, UIErrorsFrame, "AddMessage", function(_, t, r, g, b) M.Add(t, r, g, b) end) end
    for _, k in ipairs({ "AddExternalErrorMessage", "AddExternalWarningMessage" }) do
      if _G.UIErrorsFrame and type(_G.UIErrorsFrame[k]) == "function" then pcall(hooksecurefunc, UIErrorsFrame, k, function(_, t, c) local r, g, b = 1, .1, .1; if type(c) == "table" then r, g, b = c.r or r, c.g or g, c.b or b end; M.Add(type(t) == "string" and t or nil, r, g, b) end) end
    end
    -- 5.0.503: the game raising the frame's alpha again (or showing it) is put straight back, and the status-line messages ("Trade complete.") are caught too
    local guard = false
    local function keepHidden(fr) if guard or not active() or not fr then return end guard = true; if fr.GetAlpha and fr:GetAlpha() > 0 then pcall(fr.SetAlpha, fr, 0) end guard = false end
    if _G.UIErrorsFrame then for _, k in ipairs({ "SetAlpha", "Show", "SetFading", "SetTimeVisible" }) do if type(_G.UIErrorsFrame[k]) == "function" then pcall(hooksecurefunc, UIErrorsFrame, k, function(self) keepHidden(self) end) end end end
    -- 5.0.505: any other on-screen message frame the game uses (found once, a few seconds after login) is hooked the same way, so "Discovered: ..." and "Trade complete." land on the card too
    ns.Sched.After(4, function()
      if not (_G.EnumerateFrames and _G.CreateFrame) then return end
      local fr = _G.EnumerateFrames(); local n = 0
      while fr and n < 6000 do
        n = n + 1
        local okT, ty = pcall(fr.GetObjectType, fr)
        if okT and ty == "MessageFrame" and fr ~= _G.UIErrorsFrame then
          local okN, nm = pcall(fr.GetName, fr); nm = okN and nm or ""
          if not (type(nm) == "string" and (nm:find("^ChatFrame") or nm:find("^Combat") or nm:find("^AM5") or nm:find("Mentor") or nm:find("Chat"))) and not fr.am5hook and fr.AddMessage then
            fr.am5hook = true; M.hooked = (M.hooked or "") .. tostring(nm) .. " "
            pcall(hooksecurefunc, fr, "AddMessage", function(self, t, r, g, b) if active() and type(t) == "string" and not A.IsSecret(t) then M.Add(t, r, g, b); if self.Clear then pcall(self.Clear, self) end if self.SetAlpha then pcall(self.SetAlpha, self, 0) end end end)
          end
        end
        fr = _G.EnumerateFrames(fr)
      end
    end)
    if _G.ActionStatus_DisplayMessage then pcall(hooksecurefunc, "ActionStatus_DisplayMessage", function(t) M.Add(t, 1, 1, 0); if _G.ActionStatus and active() then pcall(_G.ActionStatus.Hide, _G.ActionStatus) end end) end
    if _G.RaidNotice_AddMessage and _G.hooksecurefunc then pcall(hooksecurefunc, "RaidNotice_AddMessage", function(_, t, c)
      if active() and get("raid") ~= false then M.Add(t, type(c) == "table" and c.r, type(c) == "table" and c.g, type(c) == "table" and c.b) end end) end
  end
  -- 5.0.496: the game's info and error events are read directly too, so a message that does not go through AddMessage still lands on the card (same text just refreshes its time)
  if active() then
    local function ev(col) return function(_, a, b2) local t = type(b2) == "string" and b2 or (type(a) == "string" and a or nil); if t then M.Add(t, col[1], col[2], col[3]) end end end
    ns.Ev.On("UI_INFO_MESSAGE", "toasts", ev({ 1, 1, 0 })); ns.Ev.On("UI_ERROR_MESSAGE", "toasts", ev({ 1, .1, .1 }))
  else ns.Ev.Off("UI_INFO_MESSAGE", "toasts"); ns.Ev.Off("UI_ERROR_MESSAGE", "toasts") end
  -- 5.0.510: zone and subzone names (the big yellow text when you travel) show on the themed card too, and the game's own zone text stays hidden
  local zoneOn = active() and get("zone") ~= false
  local function zoneGame(hide) for _, nm in ipairs({ "ZoneTextFrame", "SubZoneTextFrame" }) do local f = _G[nm]; if f and f.SetAlpha then pcall(f.SetAlpha, f, hide and 0 or 1) end end end
  if zoneOn then
    if not M.zoneHooked then
      M.zoneHooked = true
      for _, nm in ipairs({ "ZoneTextFrame", "SubZoneTextFrame" }) do
        local f = _G[nm]
        if f then for _, k in ipairs({ "Show", "SetAlpha" }) do if type(f[k]) == "function" then pcall(hooksecurefunc, f, k, function(self) if active() and get("zone") ~= false and not self.am5z then self.am5z = true; if self.GetAlpha and self:GetAlpha() > 0 then pcall(self.SetAlpha, self, 0) end self.am5z = false end end) end end end
      end
    end
    zoneGame(true)
    local last
    local function showZone()
      M.zoneNext = true
      if not (active() and get("zone") ~= false) then return end
      local z, sz = A.Str(A.Safe(_G.GetZoneText)), A.Str(A.Safe(_G.GetSubZoneText))
      local text = (sz and sz ~= "" and sz ~= z) and sz or z
      if text and text ~= "" and text ~= last then last = text; M.Add(text, 1, .82, 0) end
      M.zoneNext = nil
    end
    for _, e in ipairs({ "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "ZONE_CHANGED_NEW_AREA" }) do ns.Ev.On(e, "toastszone", function() ns.Sched.After(.2, showZone); if not M.discDone then ns.Sched.After(.4, M.FindDiscover) end end) end
  else
    for _, e in ipairs({ "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "ZONE_CHANGED_NEW_AREA" }) do ns.Ev.Off(e, "toastszone") end
    zoneGame(false)
  end
  for _, e in ipairs({ "QUEST_LOG_UPDATE", "QUEST_ACCEPTED", "CHAT_MSG_LOOT", "CHAT_MSG_SYSTEM", "QUEST_TURNED_IN" }) do
    if active() and get("foreign") ~= false and not M.foreignDone then ns.Ev.On(e, "toastsforeign", function() ns.Ev.Coalesce("toastsforeign", 2, function() ns.Sched.After(.25, M.FindForeign) end) end) else ns.Ev.Off(e, "toastsforeign") end
  end
  local bevs = { "CHAT_MSG_SAY", "CHAT_MSG_YELL", "CHAT_MSG_PARTY", "CHAT_MSG_PARTY_LEADER", "CHAT_MSG_RAID", "CHAT_MSG_RAID_LEADER", "CHAT_MSG_MONSTER_SAY", "CHAT_MSG_MONSTER_YELL", "CHAT_MSG_MONSTER_PARTY", "CHAT_MSG_MONSTER_EMOTE" }
  for _, e in ipairs(bevs) do if active() and get("bubbles") ~= false then ns.Ev.On(e, "toastsbub", M.Bubbles) else ns.Ev.Off(e, "toastsbub") end end
  local on = active(); hideGame(on)
  if not on then list = {}; for _, p in pairs(panes) do p:Hide() end else for _, p in pairs(panes) do place(p) end end
end
function M.OnLogin() S.OnChange("toasts", "toasts", function() M.Apply() end); M.Apply() end
function M.Sample()
  local was = get("on"); M.Add("Undead Ravager slain: 19/30", 1, 1, 0); M.Add("Scorpashi Venom: 2/7", 1, 1, 0); M.Add("Polestar: Down the Scarlet Path is ready to turn in", .7, .7, 1); M.Say("You are missing materials for Woolen Cape.")
  if not active() then ns.Err("toasts", "turn Messages on to see the sample") end
end
-- the party part of the check: who shared, and which of the game's own answers exist here
local function partyReport()
  local L = { "", "Quest bars, party:", "  on " .. tostring(get("party") ~= false) .. ", in a party " .. tostring(partyOn()) .. ", member on quest answer " .. tostring((_G.C_QuestLog and C_QuestLog.IsUnitOnQuest) ~= nil) .. ", party progress text " .. tostring((_G.C_TooltipInfo and C_TooltipInfo.GetQuestPartyProgress) ~= nil) }
  for nm, q in pairs(shared) do local n = 0; for _ in pairs(q) do n = n + 1 end L[#L + 1] = "  " .. nm .. " shared " .. n .. " quests" end
  for _, e in ipairs(list) do if e.kind == "prog" then
    local pt = M.PartyFor(e); L[#L + 1] = ("  %s %s/%s, quest %s: "):format(tostring(e.label), tostring(e.n), tostring(e.m), tostring(e.q and e.q.id))
    if pt then local a, b = partyTexts(pt); L[#L] = L[#L] .. (a .. " | " .. b):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "") else L[#L] = L[#L] .. (e.q and "no party members seen" or "not found in your quest log") end
    local g = e.q and e.q.id and gameProgress(e.q.id); if g then for nm, o in pairs(g) do if nm ~= "t" then L[#L + 1] = "    the game says " .. nm .. ": " .. #o .. " counts" end end end
  end end
  return table.concat(L, "\n")
end
local function report0()
  local fnames = {}; for _, k in ipairs({ "AddMessage", "AddExternalErrorMessage", "AddExternalWarningMessage", "TryDisplayMessage" }) do if _G.UIErrorsFrame and _G.UIErrorsFrame[k] then fnames[#fnames + 1] = k end end
  return ("Messages check (error frame functions: %s; other message frames hooked: %s; discovery text taken over: %s; Polestar text taken over: %s): module"):format(table.concat(fnames, ", "), M.hooked or "none yet", M.found or "not seen yet", M.foundForeign or "not seen yet") .. (" %s, switch %s, raid %s, game error frame alpha %s, card %s, lines %d, hooked %s"):format(tostring(ns.Modules.IsOn("toasts")), tostring(get("on") ~= false), tostring(get("raid") ~= false), tostring(_G.UIErrorsFrame and UIErrorsFrame:GetAlpha()), f and (f:IsShown() and "shown" or "hidden") or "not built", #list, tostring(hooked))
end
function M.Report() return tostring(report0()) .. "\n" .. partyReport()
end
function M.Preview()
  ns.Preview.Show("toasts", "Messages preview", function(p)
    p:Box(0, 0, 300, 50, .05, .06, .08, .95); if get("mentor") == "card" then local r, g, b = ns.Theme.C("accent"); p:Box(0, 58, 300, 26, .05, .06, .08, .95); p:Text(8, 64, "You are missing materials for Woolen Cape.", r, g, b, 286) end
    p:Text(8, 6, "Undead Ravager slain", 1, 1, 1, 200); p:Text(200, 6, "19 / 30", .9, .8, .1, 90); p:Box(8, 28, 284, 7, .45, .45, .48, .6); p:Box(8, 28, 180, 7, .9, .8, .1, 1)
    if get("party") ~= false then p:Text(8, 37, "Tamsin 12/30  Mossy 21/30", .84, .85, .9, 190); p:Text(200, 37, "Party 18 left", .91, .73, .29, 92) end
  end)
end
S.Define("toasts", {
  { key = "on", default = true, kind = "check", label = "Message card", tip = "Quest progress, errors and warnings appear on a card in the Mentor tooltip style instead of the game's plain coloured text.", tab = "Card", preview = true },
  { key = "icons", default = true, kind = "check", label = "Line icons", tip = "A small picture in front of each line: a red warning for errors, a map for zones and discoveries, a note for the rest.", tab = "Card", preview = true },
  { key = "group", default = true, kind = "check", label = "Group by quest NPC", tip = "Quest bars of quests that are handed in to the same NPC sit together under that NPC's name. The NPC comes from the shipped quest data.", tab = "Card", preview = true },
  { key = "near", default = true, kind = "check", label = "Nearest", tip = "Quest bar groups are ordered with the turn-in NPC closest to you first (when the NPC is on the map you are on). Off: ordered by NPC name.", tab = "Card", preview = true },
  { key = "bar", default = true, kind = "check", label = "Quest bar", tip = "Quest progress (like 19/30) shows as a bar that fills and changes colour from orange to yellow to green as you get closer.", tab = "Card", preview = true },
  { key = "party", default = true, kind = "check", label = "Party", tip = "Under a quest bar: how far each party member with the same quest is, and what the party still needs together. Members with Mentor share their counts; for the others Mentor asks the game, and shows a question mark when it does not say.", tab = "Card", preview = true },
  { key = "zone", default = true, kind = "check", label = "Zone names", tip = "The zone and subzone name you travel into shows on the themed card instead of the game's big yellow text.", tab = "Card" },
  { key = "hideDone", default = false, kind = "check", label = "Hide done", tip = "A finished quest bar (15 / 15 done) leaves the card a few seconds after it completes, so only what is still to do stays.", tab = "Card", preview = true },
  { key = "waitGroup", default = true, kind = "check", label = "Wait", tip = "In a group, a finished quest bar stays until everyone on the quest has finished it too, also with Hide done on. Someone shown with a ? counts as not finished. Right-click a bar to remove it yourself.", tab = "Card", preview = true },
  { key = "hold", default = true, kind = "check", label = "Quest bars stay", tip = "A quest bar (Dark Iron Spy slain 10/10) stays on the card, and keeps counting as you kill, until you travel to a new zone. Off: it fades after the seconds below like other messages.", tab = "Card", preview = true },
  { key = "bubbles", default = true, kind = "check", label = "Chat bubbles", tip = "The speech bubbles above heads (say, yell, party and NPC speech) get the Mentor panel instead of the game's cartoon bubble.", tab = "Bubbles" },
  { key = "foreign", default = true, kind = "check", label = "Polestar lines", tip = "The pop-up lines Polestar draws on screen ('Polestar: Snowbound is ready to turn in') show on the themed card instead. Mentor finds Polestar's text the first time it shows after a quest or loot event, hides Polestar's own box and shows the words here. Off: Polestar shows its own box.", tab = "Card" },
  { key = "mentor", default = "card", kind = "choice", label = "Mentor", choices = { { "card", "Card" }, { "chat", "Chat" }, { "off", "Off" } }, tip = "Where Mentor's own short lines go, like 'You are missing materials': on this card, in chat, or nowhere. With the card switched off they go to chat.", tab = "Card" },
  { key = "raid", default = true, kind = "check", label = "Raid warnings", tip = "Raid warnings and boss emotes also appear on the card.", tab = "Card", preview = true },
  { key = "secs", default = 4, kind = "slider", min = 2, max = 10, step = 1, label = "Seconds", tip = "How long a message stays on the card.", tab = "Card", preview = true },
  { key = "alpha", default = 100, kind = "slider", min = 30, max = 100, step = 5, label = "Opacity", tip = "How see-through the card is, in percent.", tab = "Card", preview = true },
  { key = "split", default = true, kind = "check", label = "Split", tip = "Quest bars get a window of their own, the other lines (errors, zones, Polestar, Objective Complete) another. Each moves, resizes and fades on its own. Off: everything shares one window.", tab = "Card", preview = true },
  { key = "balpha", default = 100, kind = "slider", min = 30, max = 100, step = 5, label = "Bar opacity", tip = "How see-through the quest bar window is, in percent.", tab = "Card", preview = true },
  { key = "bscale", default = 100, kind = "slider", min = 60, max = 160, step = 5, label = "Bar size", tip = "Size of the quest bar window, in percent.", tab = "Card", preview = true },
  { key = "lock", default = false, kind = "check", label = "Lock position", tip = "Stops the card being dragged. Right-click still puts it back in the default place.", tab = "Card" },
  { key = "scale", default = 100, kind = "slider", min = 60, max = 160, step = 5, label = "Size", tip = "Size of the card, in percent.", tab = "Card", preview = true },
})
ns.Mark("Helpers/Toasts")

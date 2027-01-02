-- Bank: remembers what you usually put into the bank and what you usually take out (learned from what you actually move, like the Mail saved list), and gives one
-- "Move all" per item: every stack of it goes into the bank, or back into your bags. A small panel appears beside the bank while it is open. Nothing runs while the
-- bank is closed. Works with any bag or bank window (it uses the game's own item moves). It never sells, destroys or mails anything.
local ns = AzerothMentor5NS
local B = {}
ns.BankMove = B
local S, A, W = ns.Settings, ns.Api, ns.Window
local C = _G.C_Container
local open, run, queue, snap, playerIds, bankIds, win = false, nil, {}, nil, {}, {}, nil
local recent, recentInfo = {}, {}      -- what Bank moved this visit, newest first (and which item, so a line can offer Save)
local function get(k) return S.Get("bankmove", k) end
local function say(t) if ns.Say then ns.Say(t) end end
local function db() AzerothMentor5DB.m = AzerothMentor5DB.m or {}; local d = AzerothMentor5DB.m.bankmove or {}; AzerothMentor5DB.m.bankmove = d; d.dep = d.dep or {}; d.wd = d.wd or {}; return d end

-- which containers are yours and which are the bank (read from the game while the bank is open: tabs and bank bags differ by client)
local function nslots(id) local f = (C and C.GetContainerNumSlots) or _G.GetContainerNumSlots; if not f then return 0 end local ok, n = pcall(f, id); return ok and tonumber(n) or 0 end
local function scanIds()
  local E = _G.Enum and _G.Enum.BagIndex
  local p, b, isP, acct = {}, {}, {}, {}
  for id = 0, tonumber(_G.NUM_TOTAL_EQUIPPED_BAG_SLOTS) or tonumber(_G.NUM_BAG_SLOTS) or 4 do p[#p + 1] = id; isP[id] = true end
  local rb = E and E.ReagentBag; if rb and nslots(rb) > 0 and not isP[rb] then p[#p + 1] = rb; isP[rb] = true end
  if E then for k, v in pairs(E) do if type(k) == "string" and k:find("^AccountBankTab") then acct[v] = true end end end      -- the account (warband) bank is not "the bank" here
  for id = -3, 30 do if not isP[id] and not acct[id] and id ~= (E and E.Keyring) and nslots(id) > 0 then b[#b + 1] = id end end
  playerIds, bankIds = p, b
end
local function info(bag, slot)
  if not (C and C.GetContainerItemInfo) then return nil end
  local ok, i = pcall(C.GetContainerItemInfo, bag, slot); if ok and type(i) == "table" and i.itemID then return i end
end
local function eachSlot(ids, fn) for _, bag in ipairs(ids) do for slot = 1, nslots(bag) do local i = info(bag, slot); if i then fn(bag, slot, i) end end end end
local function counts()
  local c = {}
  local function add(ids, f) eachSlot(ids, function(_, _, i) local e = c[i.itemID]; if not e then e = { bag = 0, bank = 0 }; c[i.itemID] = e end e[f] = e[f] + (tonumber(i.stackCount) or 1) end) end
  add(playerIds, "bag"); add(bankIds, "bank")
  return c
end
local function total(ids, id) local n = 0; eachSlot(ids, function(_, _, i) if i.itemID == id then n = n + (tonumber(i.stackCount) or 1) end end) return n end
local function emptySlot(ids) for _, bag in ipairs(ids) do for slot = 1, nslots(bag) do if not info(bag, slot) then return bag, slot end end end end
local function find(ids, id) for _, bag in ipairs(ids) do for slot = 1, nslots(bag) do local i = info(bag, slot); if i and i.itemID == id then return bag, slot end end end end
local function nameOf(id) local f = (_G.C_Item and _G.C_Item.GetItemInfo) or ns.Api.Old.GetItemInfo; local ok, n = pcall(f, id); return (ok and type(n) == "string" and n) or ("item " .. id) end
local function iconOf(id) local f = (_G.C_Item and _G.C_Item.GetItemIconByID) or ns.Api.Old.GetItemIcon; local ok, t = pcall(f, id); return ok and t or nil end

-- ---------- learning: what moves into the bank and out of it while it is open ----------
local function learn()
  if not (open and snap) then return end
  local now = counts()
  if run or get("learn") == false then snap = now; return end      -- a Move all run counts once, when it ends
  local d = db()
  for id, e in pairs(now) do
    local o = snap[id] or { bag = 0, bank = 0 }
    if e.bank > o.bank and e.bag < o.bag then d.dep[id] = (d.dep[id] or 0) + 1
    elseif e.bank < o.bank and e.bag > o.bag then d.wd[id] = (d.wd[id] or 0) + 1 end
  end
  snap = now
end
local function usualList(map, other, haveIn)
  local d, out, need = db(), {}, tonumber(get("times")) or 2
  local c = counts()
  for id, n in pairs(d[map]) do
    if n >= need and n > (d[other][id] or 0) and c[id] and (c[id][haveIn] or 0) > 0 then out[#out + 1] = { id = id, n = n, have = c[id][haveIn] } end
  end
  table.sort(out, function(a, b) return a.n > b.n end)
  return out
end
function B.Usual() return usualList("dep", "wd", "bag"), usualList("wd", "dep", "bank") end

-- ---------- Move all: every stack of one item, one stack at a time (the game's own item move; nothing is guessed) ----------
local paint
local function finish(why)
  local r = run; run = nil
  if r then
    local d = db()
    if r.moved > 0 and get("learn") ~= false then local k = r.toBank and "dep" or "wd"; d[k][r.id] = (d[k][r.id] or 0) + 1 end
    table.insert(recent, 1, ("%s: %d %s%s"):format(nameOf(r.id), r.moved, r.toBank and "into the bank" or "into your bags", why and (" (" .. why .. ")") or "")); recent[7] = nil
    table.insert(recentInfo, 1, { id = r.id, toBank = r.toBank }); recentInfo[7] = nil
    say(("%s: %d moved %s%s"):format(nameOf(r.id), r.moved, r.toBank and "into the bank" or "into your bags", why and (" (" .. why .. ")") or ""))
  end
  snap = open and counts() or nil
  if r and _G.ClearCursor then pcall(_G.ClearCursor) end
  local nxt = table.remove(queue, 1)
  if nxt then B.Move(nxt.id, nxt.toBank, nxt.limit) elseif paint then paint() end
end
local function step()
  local r = run; if not r then return end
  if not open then run = nil; queue = {}; return end
  if _G.InCombatLockdown and _G.InCombatLockdown() then finish("in combat") return end
  local bag, slot = find(r.src, r.id)
  if not bag then finish() return end
  local before = total(r.src, r.id)
  r.steps = r.steps + 1
  local want = r.limit and (r.limit - r.moved) or nil
  if want and want <= 0 then finish() return end
  local si = info(bag, slot); local cnt = tonumber(si and si.stackCount) or 1
  if want and cnt > want and C.SplitContainerItem then   -- a custom amount smaller than the stack: split off just that many into a free slot on the other side
    local db_, ds = emptySlot(r.toBank and bankIds or playerIds)
    if not db_ then finish("no free slot to split into") return end
    pcall(C.SplitContainerItem, bag, slot, want); pcall(C.PickupContainerItem, db_, ds)
  else pcall(C.UseContainerItem, bag, slot) end
  ns.Sched.After(.15, function()
    if run ~= r then return end
    local after = total(r.src, r.id)
    if after < before then r.moved = r.moved + (before - after); r.stuck = 0 else r.stuck = r.stuck + 1 end
    if r.stuck >= 2 then finish(r.toBank and "the bank is full or will not take it" or "your bags are full") elseif r.steps > 120 then finish("stopped") else step() end
  end)
end
function B.Move(id, toBank, limit)
  if run then queue[#queue + 1] = { id = id, toBank = toBank, limit = limit }; return end
  if not open then say("Open the bank first."); return end
  if not (C and C.UseContainerItem) then say("This game version has no item-move call Bank can use."); return end
  scanIds()
  run = { id = id, toBank = toBank, limit = limit, src = toBank and playerIds or bankIds, steps = 0, moved = 0, stuck = 0 }
  step()
end
-- save an item as one you usually bank (deposit) or usually take out (remove), without waiting for it to be learned; or forget it
function B.Save(id, toBank)
  local d = db(); local k, o = toBank and "dep" or "wd", toBank and "wd" or "dep"
  d[k][id] = math.max(d[k][id] or 0, (tonumber(get("times")) or 1)) + 1; d[o][id] = nil
  say(("%s saved: you usually %s it."):format(nameOf(id), toBank and "bank" or "take out")); if paint then paint() end
end
function B.Forget(id, toBank)
  local d = db(); d[toBank and "dep" or "wd"][id] = nil
  say(("%s removed from the usual list."):format(nameOf(id))); if paint then paint() end
end
-- the amount box: type how many, and exactly that many move (a part of a stack is split off)
local amt
local function amountOpen(id, toBank, have)
  if not amt then
    local f = W.New({ key = "bankamount", title = "Amount", w = 210, h = 96 })
    f.lab = f.body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); f.lab:SetPoint("TOPLEFT", 0, 0); f.lab:SetWidth(190); f.lab:SetJustifyH("LEFT"); f.lab:SetWordWrap(false)
    f.eb = CreateFrame("EditBox", nil, f.body, "InputBoxTemplate"); f.eb:SetSize(70, 20); f.eb:SetPoint("TOPLEFT", 6, -20); f.eb:SetAutoFocus(false); f.eb:SetNumeric(true); f.eb:SetMaxLetters(6)
    local function go() local n = tonumber(f.eb:GetText()); if n and n > 0 and f.id then B.Move(f.id, f.toBank, math.min(n, f.have or n)); f:Hide() end end
    f.go = W.Button(f.body, "Move", go, 56, 20); f.go:SetPoint("LEFT", f.eb, "RIGHT", 8, 0)
    f.max = W.Button(f.body, "All", function() f.eb:SetText(tostring(f.have or 1)) end, 36, 20); f.max:SetPoint("LEFT", f.go, "RIGHT", 4, 0)
    W.Tip(f.max, "All", "Fills in everything you have of it.", "ANCHOR_TOP")
    W.Tip(f.go, "Move", "Moves exactly this many. Part of a stack is split off into a free slot on the other side.", "ANCHOR_TOP")
    f.eb:SetScript("OnEnterPressed", go); f.eb:SetScript("OnEscapePressed", function(e) e:ClearFocus(); f:Hide() end)
    f.fullH = 70; amt = f
  end
  amt.id, amt.toBank, amt.have = id, toBank, have
  amt.lab:SetText(nameOf(id) .. " |cff9a9a9a (" .. tostring(have) .. " " .. (toBank and "to bank" or "to take") .. ")|r")
  amt.eb:SetText(""); amt:Show(); amt:Raise()
  pcall(function() if win and not amt.am5Placed then amt.am5Placed = true; amt:ClearAllPoints(); amt:SetPoint("TOPLEFT", win, "TOPRIGHT", 6, 0) end end)
  amt.eb:SetFocus()
end
local function moveMany(list, toBank) for _, e in ipairs(list) do B.Move(e.id, toBank) end end

-- an item dropped on the zone moves all its stacks: into the bank when you carry it, out of the bank when it is only there
local function dropped()
  local t, id = A.Safe(_G.GetCursorInfo)
  if t ~= "item" or not tonumber(id) then say("Drag an item from your bags or the bank onto this button."); return end
  if _G.ClearCursor then pcall(_G.ClearCursor) end
  scanIds()
  local nb, nk = total(playerIds, id), total(bankIds, id)
  if nb == 0 and nk == 0 then say("That item is not in your bags or the bank."); return end
  local toBank = nb > 0 and not (_G.IsShiftKeyDown and _G.IsShiftKeyDown() and nk > 0)
  B.Move(id, toBank)
end

-- ---------- the panel ----------
local MAXR = 6
local function rowsFor(parent)
  local rows = {}
  for i = 1, MAXR do
    local r = CreateFrame("Frame", nil, parent); r:SetSize(316, 22)
    r.ic = r:CreateTexture(nil, "ARTWORK"); r.ic:SetSize(18, 18); r.ic:SetPoint("LEFT", 7, 0); r.ic:SetTexCoord(.07, .93, .07, .93)
    r.t = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); r.t:SetPoint("LEFT", r.ic, "RIGHT", 6, 0); r.t:SetWidth(128); r.t:SetJustifyH("LEFT"); r.t:SetWordWrap(false)
    r.x = W.Button(r, "x", function() if r.id then B.Forget(r.id, r.toBank) end end, 18, 18); r.x:SetPoint("RIGHT", 0, 0)
    W.Tip(r.x, "Forget", "Takes this item off the usual list. Moving it again by hand teaches it back.", "ANCHOR_TOP")
    r.b = W.Button(r, "Move all", function() if r.id then B.Move(r.id, r.toBank) end end, 62, 18); r.b:SetPoint("RIGHT", r.x, "LEFT", -3, 0)
    r.n = W.Button(r, "Amount", function() if r.id then amountOpen(r.id, r.toBank, r.have or 1) end end, 54, 18); r.n:SetPoint("RIGHT", r.b, "LEFT", -3, 0)
    W.Tip(r.n, "Amount", "Type how many to move instead of everything. Part of a stack is split off for you.", "ANCHOR_TOP")
    W.Tip(r.b, "Move all", "Moves every stack of this item at once, one stack at a time. It stops by itself when the other side is full.", "ANCHOR_TOP")
    rows[i] = r
  end
  return rows
end
function paint()
  if not (win and win:IsShown()) then return end
  local dep, wd = B.Usual()
  local y = 0
  local function band(head, y2, c)      -- the coloured strip a heading stands on; its tooltip says what the list is
    local h = head.am5band; if not h then h = CreateFrame("Frame", nil, win.body); h:SetFrameLevel(math.max(1, win.body:GetFrameLevel())); h:SetSize(316, 20); head.am5band = h end
    h:ClearAllPoints(); h:SetPoint("TOPLEFT", 0, -y2); W.Dress(h, { head = true, rgb = c }); h:Show()
  end
  local function section(head, hl, list, toBank, rows)
    head:ClearAllPoints(); head:SetPoint("TOPLEFT", 9, -y - 4); head:SetText(hl); head:Show(); band(head, y, toBank and { .4, .9, .5 } or { 1, .78, .3 }); y = y + 23
    for i, r in ipairs(rows) do
      local e = list[i]
      if e then
        r.id, r.toBank, r.have = e.id, toBank, e.have
        r.ic:SetTexture(iconOf(e.id)); r.t:SetText(nameOf(e.id) .. " |cff9a9a9a x" .. e.have .. "|r")
        r:ClearAllPoints(); r:SetPoint("TOPLEFT", 0, -y); W.Dress(r, { i = i }); r:Show(); y = y + 23
      else r.id = nil; r:Hide() end
    end
    if #list == 0 then head.none:ClearAllPoints(); head.none:SetPoint("TOPLEFT", 9, -y); head.none:Show(); y = y + 16 else head.none:Hide() end
  end
  section(win.h1, "Usually banked", dep, true, win.rows1)
  y = y + 6
  section(win.h2, "Usually taken", wd, false, win.rows2)
  y = y + 6
  win.h3:ClearAllPoints(); win.h3:SetPoint("TOPLEFT", 9, -y - 4); win.h3:SetText("Moved this visit"); band(win.h3, y, { .4, .8, 1 }); y = y + 23
  for i, fs in ipairs(win.rec) do
    local sb = win.recb[i]
    if recent[i] then fs:SetText(recent[i]); fs:ClearAllPoints(); fs:SetPoint("TOPLEFT", 9, -y - 1); fs:Show(); sb:ClearAllPoints(); sb:SetPoint("TOPLEFT", 268, -y + 1); sb:Show(); y = y + 18 else fs:Hide(); sb:Hide() end
  end
  if #recent == 0 then win.h3none:ClearAllPoints(); win.h3none:SetPoint("TOPLEFT", 9, -y); win.h3none:Show(); y = y + 14 else win.h3none:Hide() end
  y = y + 8
  win.dropB:ClearAllPoints(); win.dropB:SetPoint("TOPLEFT", 0, -y)
  win.allIn:ClearAllPoints(); win.allIn:SetPoint("TOPLEFT", win.dropB, "BOTTOMLEFT", 0, -6)
  win.allOut:ClearAllPoints(); win.allOut:SetPoint("LEFT", win.allIn, "RIGHT", 6, 0)
  win.curDep, win.curWd = dep, wd
  win.fullH = y + 98; win:Apply()
end
local function build()
  if win then return end
  local f = W.New({ key = "bankmove", title = "Bank", w = 346, h = 300 })
  f.h1 = f.body:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall"); f.h2 = f.body:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  for _, h in ipairs({ f.h1, f.h2 }) do h.none = f.body:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); h.none:SetText("Nothing yet: move items and it learns.") end
  f.rows1, f.rows2 = rowsFor(f.body), rowsFor(f.body)
  f.h3 = f.body:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall"); f.h3none = f.body:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); f.h3none:SetText("Nothing moved yet.")
  f.rec = {}
  f.recb = {}
  for i = 1, 6 do
    local fs = f.body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); fs:SetWidth(254); fs:SetJustifyH("LEFT"); fs:SetWordWrap(false); f.rec[i] = fs
    local b = W.Button(f.body, "Save", function(self) local e = recentInfo[i]; if e then B.Save(e.id, e.toBank) end end, 46, 16); f.recb[i] = b
    b:HookScript("OnEnter", function(self) local e = recentInfo[i]; if e and GameTooltip then GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:SetText("Save"); GameTooltip:AddLine(e.toBank and "Save this item as one you usually bank (deposit): it is listed above whenever you carry it." or "Save this item as one you usually take out (remove): it is listed above whenever it is in your bank.", 1, 1, 1, true); GameTooltip:Show() end end)
    b:HookScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
  end
  f.dropB = W.Button(f.body, "Drop an item anywhere here: move all", dropped, 316, 22)
  f.dropB:HookScript("OnReceiveDrag", dropped)
  -- the whole window takes a dropped item, not only the button
  for _, fr in ipairs({ f, f.body }) do
    if fr.EnableMouse then fr:EnableMouse(true) end
    if fr.HookScript then fr:HookScript("OnReceiveDrag", dropped); fr:HookScript("OnMouseUp", function() if _G.GetCursorInfo and _G.GetCursorInfo() then dropped() end end) end
  end
  W.Tip(f.dropB, "Move all", "Drag any item from your bags or the bank onto this button and every stack of it moves: into the bank if you carry it, out of the bank if it is only there (hold Shift to take it out when you have both).", "ANCHOR_TOP")
  f.allIn = W.Button(f.body, "Bank usual", function() if f.curDep then moveMany(f.curDep, true) end end, 155, 20)
  W.Tip(f.allIn, "Bank usual", "Moves every item you usually bank (listed above) from your bags into the bank, all stacks.", "ANCHOR_TOP")
  f.allOut = W.Button(f.body, "Take usual", function() if f.curWd then moveMany(f.curWd, false) end end, 155, 20)
  W.Tip(f.allOut, "Take usual", "Moves every item you usually take out (listed above) from the bank into your bags, all stacks.", "ANCHOR_TOP")
  win = f
end

-- ---------- events: only while the bank is open ----------
function B.OnEvent(ev)
  if not ns.Modules.IsOn("bankmove") then return end
  if ev == "BANKFRAME_OPENED" then
    open = true; recent, recentInfo = {}, {}; scanIds(); snap = counts()
    ns.Ev.On("BAG_UPDATE_DELAYED", "bankmove", function() ns.Ev.Coalesce("bankmovelearn", .4, function() learn(); paint() end) end)
    if get("panel") ~= false then build(); win:Show(); paint() end
  elseif ev == "BANKFRAME_CLOSED" then
    open = false; run = nil; queue = {}; snap = nil
    ns.Ev.Off("BAG_UPDATE_DELAYED", "bankmove")
    if win then win:Hide() end
  end
end
function B.Show() if not open then say("Open the bank first."); return end build(); win:Show(); paint() end
function B.Report()
  local c = counts(); local n = 0; for _ in pairs(c) do n = n + 1 end
  local d = db(); local a, b = 0, 0; for _ in pairs(d.dep) do a = a + 1 end for _ in pairs(d.wd) do b = b + 1 end
  local ids = {}; for _, id in ipairs(bankIds) do ids[#ids + 1] = id .. ":" .. nslots(id) end
  local pid = {}; for _, id in ipairs(playerIds) do pid[#pid + 1] = id .. ":" .. nslots(id) end
  return ("Bank: open %s, container call %s, your containers %s, bank containers %s, kinds seen %d, remembered banked %d, taken out %d, running %s, queued %d")
    :format(tostring(open), tostring(C and C.UseContainerItem ~= nil), table.concat(pid, " "), #ids > 0 and table.concat(ids, " ") or "none (open the bank first)", n, a, b, tostring(run ~= nil), #queue)
end
function B.Preview()
  ns.Preview.Show("bankmove", "Bank panel preview", function(p)
    p:Box(0, 0, 300, 120, .09, .09, .12, .96); p:Text(10, 8, "Usually banked (in your bags now)", 1, .82, 0)
    p:Text(10, 28, "Linen Cloth  x37        Move all", .9, .9, .9); p:Text(10, 48, "Wool Cloth  x55         Move all", .9, .9, .9)
    p:Box(10, 80, 280, 22, .2, .2, .24, 1); p:Text(40, 84, "Drop an item here: move all", .9, .9, .9)
  end)
end
S.Define("bankmove", {
  { key = "panel", default = true, kind = "check", label = "Bank panel", tip = "A small panel opens beside the bank: what you usually bank or take out, a Move all for each, and a drop zone for any item. Nothing runs while the bank is closed.", tab = "Bank" },
  { key = "learn", default = true, kind = "check", label = "Learn", tip = "Remember what I move. Learns from what you put into the bank and take out of it (by hand or with Move all), so the panel can offer it next time.", tab = "Bank" },
  { key = "times", default = 1, kind = "slider", min = 1, max = 5, step = 1, label = "Usual after", tip = "An item counts as usually banked (or taken out) after you moved it this many times.", tab = "Bank" },
})
ns.Mark("Helpers/BankMove")

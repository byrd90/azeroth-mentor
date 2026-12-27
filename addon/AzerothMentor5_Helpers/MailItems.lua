-- Mail items: one list of every item waiting in your mailbox with how many of it there are in all, and a number box:
-- "Take 40" opens the letters that hold that item and collects whole stacks until it has at least that many (stacks that fit are taken first,
-- the smallest stack covers what is left). Every take is one game call by you, one after another; nothing is sent. It stops when bags are full or the mailbox closes.
local ns = AzerothMentor5NS
local X = {}
ns.MailItems = X
local S, A, W = ns.Settings, ns.Api, ns.Window
local win, sel, run
local function say(t) if ns.Say then ns.Say(t) end end
local function mail() return ns.Mail end
-- every item in the inbox, grouped by name: { name, tex, link, total, stacks = { { i, a, count } } }
function X.Items()
  local by, list = {}, {}
  local M = mail(); if not (M and M.Read) then return list end
  for _, L in ipairs(M.Read()) do
    if L.cod == 0 then
      for _, it in ipairs(L.items) do
        local g = by[it.name]
        if not g then g = { name = it.name, tex = it.tex, link = it.link, q = it.q, total = 0, stacks = {} }; by[it.name] = g; list[#list + 1] = g end
        g.total = g.total + it.count; g.stacks[#g.stacks + 1] = { i = L.i, a = it.a, count = it.count }
      end
    end
  end
  table.sort(list, function(a, b) if a.total ~= b.total then return a.total > b.total end return a.name < b.name end)
  return list
end
local function qcol(q) local c = _G.ITEM_QUALITY_COLORS and _G.ITEM_QUALITY_COLORS[tonumber(q) or 1]; if c then return ("|cff%02x%02x%02x"):format((c.r or 1) * 255, (c.g or 1) * 255, (c.b or 1) * 255) end return "|cffffffff" end
local function wanted() local n = tonumber(win and win.num and win.num:GetText()); return n and n > 0 and math.floor(n) or nil end
local function finish(why)
  local r = run; run = nil
  if r then say(("Mail items: took %d of %s%s."):format(r.got, r.name, why and (" (" .. why .. ")") or "")) end
  X.Paint()
end
-- the next stack to take: one that still fits in what is left (largest first), else the smallest stack
local function pick(name, left)
  local g; for _, e in ipairs(X.Items()) do if e.name == name then g = e end end
  if not g then return nil end
  table.sort(g.stacks, function(a, b) return a.count > b.count end)
  for _, s in ipairs(g.stacks) do if s.count <= left then return s end end
  return g.stacks[#g.stacks]
end
local function step()
  if not run then return end
  if not (_G.MailFrame and _G.MailFrame:IsShown()) then return finish("mailbox closed") end
  if _G.InCombatLockdown and InCombatLockdown() then return finish("combat") end
  local left = run.want - run.got
  if left <= 0 then return finish() end
  run.steps = run.steps + 1; if run.steps > 120 then return finish("too many steps") end
  local s = pick(run.name, left); if not s then return finish("no more in the mailbox") end
  if mail().Free() <= 0 then return finish("bags full") end
  local k = s.i .. ":" .. s.a; run.tries[k] = (run.tries[k] or 0) + 1
  if run.tries[k] > 3 then return finish("a stack would not come out") end
  local r0, idx, a = run, s.i, s.a
  local _, before = pcall(_G.GetInboxItem, idx, a)
  pcall(_G.TakeInboxItem, idx, a)
  ns.Sched.After(0.6, function()
    if run ~= r0 then return end
    local g1, after = pcall(_G.GetInboxItem, idx, a)
    if not g1 or after == nil or after ~= before then run.got = run.got + s.count; if mail().HistAdd then mail().HistAdd("in", "Mail items", s.count .. "x " .. run.name) end end
    step()
  end)
end
function X.Take(name, n)
  if run then run = nil; return finish("stopped") end
  if not name then say("Pick an item in the list first."); return end
  if not (_G.MailFrame and _G.MailFrame:IsShown()) then say("Open a mailbox first."); return end
  if _G.InCombatLockdown and InCombatLockdown() then say("Mail cannot be taken in combat."); return end
  run = { name = name, want = n or 1e9, got = 0, steps = 0, tries = {} }; X.Paint(); step()
end
function X.Paint()
  if not (win and win:IsShown()) then return end
  local rows, any, words, seen = {}, false, {}, false
  for w in (win.query or ""):lower():gmatch("%S+") do words[#words + 1] = w end      -- every word has to be in the name: "raw fish" finds Raw Brilliant Smallfish
  for _, g in ipairs(X.Items()) do
    local name = g.name; any = true
    local fits = true; for _, w in ipairs(words) do if not name:lower():find(w, 1, true) then fits = false break end end
    if fits then
    if name == sel then seen = true end
    rows[#rows + 1] = { icon = g.tex, a = qcol(g.q) .. name .. "|r", b = "x" .. g.total, link = g.link, short = true, sel = (sel == name),
      tip = { name, ("%d in %d stack%s across your letters."):format(g.total, #g.stacks, #g.stacks == 1 and "" or "s"), "Click to pick it, then type a number and press Take." },
      click = function() sel = name; if win.num and ((win.num:GetText() or "") == "" or win.num:GetText() == win.autoN) then win.autoN = tostring(g.total); win.num:SetText(win.autoN) end X.Paint() end }
    end
  end
  if sel and not seen and not run then sel = nil; if win.num and win.num:GetText() == win.autoN then win.num:SetText("") end end      -- the search hid the picked item: Take must not take something you cannot see
  win:Set(rows)
  if win.empty then win.empty:SetText(any and "Nothing in the mailbox matches." or "No items in the mailbox (open it first)."); win.empty:SetShown(#rows == 0) end
  if win.takeBtn and win.takeBtn.SetLabel then win.takeBtn:SetLabel(run and "Stop" or "Take") end
end
function X.Show()
  if not (ns.LineWin and ns.LineWin.New) then pcall(ns.Load, "extras") end
  if not win then
    win = ns.LineWin.New({ key = "mailitems", compact = true, title = "Mail items", w = 340, rows = 12, grow = 4, rh = 22, over = 60, aw = 220, fit = true, empty = "No items in the mailbox (open it first).",
      search = { "Search", function() X.Paint() end, "Type part of a name to find it in your mailbox. More words narrow it down. Escape clears it." },
      foot = { { "Take", function() X.Take(sel, wanted()) end }, { "Take all", function() X.Take(sel, nil) end } } })
    win.takeBtn = win.footBtns and win.footBtns[1]
    local e = CreateFrame("EditBox", nil, win.body); e:SetSize(60, 22); e:SetPoint("BOTTOMRIGHT", -6, 0); e:SetAutoFocus(false); e:SetFontObject("ChatFontNormal"); e:SetNumeric(true); e:SetMaxLetters(5); e:SetJustifyH("CENTER")
    e.edge = W.fill(e, "BACKGROUND", "line"); e.edge:SetPoint("TOPLEFT", -1, 1); e.edge:SetPoint("BOTTOMRIGHT", 1, -1); e.bg = W.fill(e, "BORDER", "inset"); e.bg:SetAllPoints()
    e:SetScript("OnEscapePressed", e.ClearFocus); e:SetScript("OnEnterPressed", function(s) s:ClearFocus(); X.Take(sel, wanted()) end)
    win.num = e
    local lab = win.body:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); lab:SetPoint("RIGHT", e, "LEFT", -6, 0); lab:SetText("Number")
    W.Tip(e, "Number to take", "How many of the picked item to take. Whole stacks are taken until you have at least this many. Leave it empty or press Take all for everything.")
    ns.Ev.On("MAIL_INBOX_UPDATE", "mailitems", function() ns.Ev.Coalesce("mailitems", .4, X.Paint) end)
    ns.Ev.On("MAIL_CLOSED", "mailitems", function() run = nil; if win.search then win.search:SetText(""); win.search:ClearFocus() end X.Paint() end)
  end
  win:Show(); win:Raise(); X.Paint()
end
function X.Shown() return win and win:IsShown() or false end
function X.Report() local L = { ("Mail items: window %s, picked %s, running %s"):format(win and (win:IsShown() and "shown" or "hidden") or "not built", tostring(sel), tostring(run ~= nil)) }
  for _, g in ipairs(X.Items()) do L[#L + 1] = ("  %s x%d in %d stack(s)"):format(g.name, g.total, #g.stacks) end return table.concat(L, "\n") end
ns.Mark("Helpers/MailItems")

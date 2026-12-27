-- Trainer: every time you open your class trainer, Mentor writes down what it shows (spell, rank, level needed, price) in your trainer notebook, and a card says what you can
-- learn now, what it costs against your gold, and what comes next. Nothing is bought or learned for you. Order numbers and $ marks are drawn on the trainer window's own rows.
local ns = AzerothMentor5NS
local T = {}
ns.Trainer = T
local S, A = ns.Settings, ns.Api
local TU = _G.C_TrainerUI
local function db() AzerothMentor5DB.m = AzerothMentor5DB.m or {}; local d = AzerothMentor5DB.m.trainerData or {}; AzerothMentor5DB.m.trainerData = d; d.book = d.book or {}; return d end
local function classTok() local _, c = A.Safe(_G.UnitClass, "player"); return A.Str(c) end
local function plevel() return A.Num(A.Safe(_G.UnitLevel, "player")) or 1 end
local function count()
  local n = _G.GetNumTrainerServices and A.Safe(_G.GetNumTrainerServices)
  if type(n) ~= "number" and TU and TU.GetNumTrainerServices then n = A.Safe(TU.GetNumTrainerServices) end
  return tonumber(n) or 0
end
local STATUS = { available = true, unavailable = true, used = true, header = true }
local function service(i)
  local name, sub, kind
  if _G.GetTrainerServiceInfo then
    local r = { A.Safe(_G.GetTrainerServiceInfo, i) }
    name, sub, kind = r[1], r[2], r[3]
  end
  if type(name) == "table" then local t = name; name, sub, kind = t.name or t.serviceName, t.rank or t.subText or t.serviceSubText, t.status or t.serviceType or t.category
  elseif type(name) ~= "string" and TU and TU.GetTrainerServiceInfo then
    local a, b, c = A.Safe(TU.GetTrainerServiceInfo, i)
    if type(a) == "table" then name, sub, kind = a.name or a.serviceName, a.rank or a.subText or a.serviceSubText, a.status or a.serviceType or a.category else name, sub, kind = a, b, c end
  end
  if type(name) ~= "string" or name == "" then return nil end
  -- some clients hand back (name, status) with no rank: the status can sit in either slot
  if type(sub) == "string" and STATUS[sub:lower()] then kind, sub = sub, nil end
  local cost = _G.GetTrainerServiceCost and A.Safe(_G.GetTrainerServiceCost, i); if type(cost) ~= "number" and TU and TU.GetTrainerServiceCost then cost = A.Safe(TU.GetTrainerServiceCost, i) end
  local req = _G.GetTrainerServiceLevelReq and A.Safe(_G.GetTrainerServiceLevelReq, i); if type(req) ~= "number" and TU and TU.GetTrainerServiceLevelReq then req = A.Safe(TU.GetTrainerServiceLevelReq, i) end
  local icon = _G.GetTrainerServiceIcon and A.Safe(_G.GetTrainerServiceIcon, i); if icon == nil and TU and TU.GetTrainerServiceIcon then icon = A.Safe(TU.GetTrainerServiceIcon, i) end
  return { name = name, rank = (type(sub) == "string" and sub ~= "") and sub or nil, kind = type(kind) == "string" and kind:lower() or "", cost = tonumber(cost) or 0, level = tonumber(req) or 0, icon = icon }
end
T.Service = service
local scanning = false
function T.Scan()
  local cls = classTok(); if not cls or scanning then return 0 end
  if A.Yes(_G.IsTradeskillTrainer) then return 0 end         -- profession trainers are not your class
  scanning = true
  local saved = {}
  local getF, setF = _G.GetTrainerServiceTypeFilter, _G.SetTrainerServiceTypeFilter
  if getF and setF then for _, k in ipairs({ "available", "unavailable", "used" }) do local cur = A.Safe(getF, k); saved[k] = cur; if cur ~= 1 and cur ~= true then pcall(setF, k, 1) end end end
  if _G.ExpandTrainerSkillLine then pcall(_G.ExpandTrainerSkillLine, 0) end   -- a collapsed heading hides its spells from the list: open them all
  local d = db(); local book = d.book[cls] or { spells = {} }; d.book[cls] = book
  local old, fresh = book.spells, {}      -- the open list is the whole truth: a spell that is not in it any more (or was written under another name or key by an older build) is dropped, so nothing is counted twice
  local found = 0
  for i = 1, count() do
    local s = service(i)
    if s and s.kind ~= "header" and s.kind ~= "" then
      local key = s.name .. "|" .. (s.rank or ("L" .. s.level)); local o = old[key] or {}; local e = {}
      e.name, e.rank, e.kind = s.name, s.rank, s.kind
      e.cost = (s.cost > 0 or o.cost == nil) and s.cost or o.cost
      e.level = (s.level > 0 or o.level == nil) and s.level or o.level
      e.icon = s.icon or o.icon; e.used = (s.kind == "used"); fresh[key] = e; found = found + 1
    end
  end
  if getF and setF then for k, v in pairs(saved) do if v ~= 1 and v ~= true then pcall(setF, k, v) end end end
  if found > 0 then book.spells = fresh end
  if found > 0 then book.seen = (_G.time and _G.time()) or 0 end
  scanning = false; T.quiet = A.Now() + .3
  return found
end
-- the plan from a notebook: what can be learned now, what it costs, what comes next (a plain function: the smoke test feeds it a fake book)
-- ready to learn now: not known, the level is reached, and the trainer itself does not mark it unavailable (a missing earlier rank or spell)
function T.Ready(e, level) return not e.used and (e.level or 0) <= level and e.kind ~= "unavailable" end
function T.Plan(book, level, money)
  local now, nxt, learned, cost, skipped, skipCost = {}, {}, 0, 0, 0, 0
  for _, e in pairs(book and book.spells or {}) do
    if e.used then learned = learned + 1
    elseif e.skip and T.Ready(e, level) then skipped = skipped + 1; skipCost = skipCost + (e.cost or 0)
    elseif T.Ready(e, level) then now[#now + 1] = e; cost = cost + (e.cost or 0)
    else nxt[#nxt + 1] = e end
  end
  local byLevel = function(a, b) if (a.level or 0) ~= (b.level or 0) then return (a.level or 0) < (b.level or 0) end return (a.name or "") < (b.name or "") end
  table.sort(now, byLevel); table.sort(nxt, byLevel)
  return { now = now, next = nxt, learned = learned, skipped = skipped, skipCost = skipCost, cost = cost, enough = (money or 0) >= cost, short = math.max(0, cost - (money or 0)) }
end
function T.Card(force)
  local cls = classTok(); local book = cls and db().book[cls]
  if not force and (not ns.Modules.IsOn("trainer") or not S.Get("trainer", "card")) then return end
  if not book or not next(book.spells) then ns.Dock.Hide("trainer"); return end
  local money = A.Num(A.Safe(_G.GetMoney)) or 0
  local p = T.Plan(book, plevel(), money)
  local rows = {}
  if #p.now > 0 then
    rows[#rows + 1] = { type = "now", text = ("You can learn %d now for %s"):format(#p.now, A.Money(p.cost, "colour")) }
    rows[#rows + 1] = { type = "gold", text = p.enough and "You can afford all of it." or ("Save up %s more for all of it."):format(A.Money(p.short, "colour")) }
    for i, e in ipairs(p.now) do
      if i > 6 then rows[#rows + 1] = { type = "list", text = ("+ %d more in What's training"):format(#p.now - 6) }; break end
      rows[#rows + 1] = { type = "list", text = ("%s%s  %s"):format(e.name, e.rank and (" " .. e.rank) or "", (e.cost or 0) > 0 and A.Money(e.cost, "colour") or "free") }
    end
  else rows[#rows + 1] = { type = "now", text = "Nothing new to learn at your level." } end
  local n = p.next[1]
  if n then rows[#rows + 1] = { type = "next", text = ("Next: %s%s at level %d (%s)"):format(n.name, n.rank and (" " .. n.rank) or "", n.level or 0, A.Money(n.cost or 0, "colour")) } end
  rows[#rows + 1] = { type = "have", text = ("Learned: %d   Still to come: %d"):format(p.learned, #p.next) }
  ns.Dock.Show("trainer", { force = force, title = "Trainer", icon = "Interface\\Icons\\INV_Misc_Book_09", w = 330, rows = rows, tip = "What your class trainer offers now and next, from your own trainer notebook. Right-click to snooze.",
    lineTypes = { { key = "now", label = "Learn now" }, { key = "gold", label = "Gold" }, { key = "next", label = "Next spell" }, { key = "have", label = "Totals" }, { key = "list", label = "Spell list" } } })
end

-- ---------- the order: what to learn first, from your own notebook ----------
-- A plain function (the smoke test feeds it a fake book). Score 45 for every spell, +25 for a stronger rank of a spell you already use, -0 otherwise;
-- ties go to the lower required level so you get it sooner. Spells you cannot pay for yet keep their place and are marked $ (save up).
function T.Order(book, level, money)
  local known = {}
  for _, e in pairs(book and book.spells or {}) do if e.used then known[e.name] = math.max(known[e.name] or 0, tonumber((e.rank or ""):match("%d+")) or 0) end end
  local out = {}
  for _, e in pairs(book and book.spells or {}) do
    if T.Ready(e, level) and not e.skip then
      local up = known[e.name] and (tonumber((e.rank or ""):match("%d+")) or 0) > known[e.name]
      out[#out + 1] = { r = e, w = 45 + (up and 25 or 0) + (e.worth and (3 - e.worth) * 100 or 0), up = up and true or false, afford = (e.cost or 0) == 0 or (money or 0) >= e.cost }
    end
  end
  table.sort(out, function(a, b) if a.w ~= b.w then return a.w > b.w end if (a.r.level or 0) ~= (b.r.level or 0) then return (a.r.level or 0) < (b.r.level or 0) end return (a.r.name or "") < (b.r.name or "") end)
  local n = #out
  for i, e in ipairs(out) do
    e.n = i; e.need = e.afford and 0 or (e.r.cost - (money or 0))
    e.tier = (not e.afford) and "save" or (i <= math.max(1, math.ceil(n / 3))) and "first" or (i > n - math.floor(n / 3)) and "last" or "soon"
  end
  return out
end
local TIER = { first = { "Learn now", .35, 1, .45 }, soon = { "Soon", 1, .82, .2 }, last = { "Later", .7, .7, .75 }, save = { "Save up", 1, .6, .25 } }
T.TIER = TIER
local function parentFrame() return _G.ClassTrainerFrame or _G.TrainerFrame or _G.Trainer end
local function trainerRows()
  local rows = {}
  for _, pre in ipairs({ "ClassTrainerSkill", "ClassTrainerFrameSkill", "TrainerSkill" }) do
    for i = 1, 40 do local r = _G[pre .. i]; if r and r.IsShown and r:IsShown() then rows[#rows + 1] = r end end
  end
  local sb = _G.ClassTrainerFrame and _G.ClassTrainerFrame.ScrollBox
  if sb and sb.ForEachFrame then pcall(sb.ForEachFrame, sb, function(f) if f.IsShown and f:IsShown() then rows[#rows + 1] = f end end) end
  return rows
end
local function rowTexts(r)
  local t = {}
  local function add(fs) if fs and fs.GetText then local x = A.Str(fs:GetText()); if x and x ~= "" then t[#t + 1] = x end end end
  if r.GetRegions then for _, g in ipairs({ r:GetRegions() }) do if g.GetObjectType and g:GetObjectType() == "FontString" then add(g) end end end
  local n = r.GetName and r:GetName()
  if n then add(_G[n .. "Text"]); add(_G[n .. "SubText"]) end
  add(r.text); add(r.Text); add(r.name); add(r.Name); add(r.subText); add(r.SubText)
  return t
end
local badges, holder = {}, nil
-- the number for a trainer row's spell, or nil (pure: the smoke test calls it)
function T.Match(texts, list)
  local best
  for _, e in ipairs(list) do
    local nameHit, rankHit = false, false
    for _, x in ipairs(texts) do
      if x == e.r.name then nameHit = true end
      if e.r.rank and x:find(e.r.rank, 1, true) then rankHit = true end
      if not e.r.rank and (e.r.level or 0) > 0 and (x:find("Level " .. e.r.level .. "%f[%D]") or x:find("Level " .. e.r.level .. "$")) then rankHit = true end   -- no rank given: the level the row asks for tells the ranks apart
    end
    if nameHit and (rankHit or not best) then best = e; if rankHit then break end end
  end
  return best
end
function T.Badges()
  if not holder then
    holder = CreateFrame("Frame", nil, UIParent); holder:SetAllPoints(UIParent); holder:EnableMouse(false); holder:Hide()
  end
  for _, b in pairs(badges) do b:Hide() end
  local pf = parentFrame()
  if not (ns.Modules.IsOn("trainer") and S.Get("trainer", "badges") and pf and pf.IsShown and pf:IsShown()) or A.Yes(_G.IsTradeskillTrainer) then holder:Hide(); return 0 end
  if ns.TrainerWin and ns.TrainerWin.Replacing and ns.TrainerWin.Replacing() then holder:Hide(); return 0 end      -- the game's window is hidden: its numbers must not float on their own
  holder:SetFrameStrata(pf.GetFrameStrata and pf:GetFrameStrata() or "MEDIUM")      -- the numbers sit in the trainer window's own layer, so a Mentor window in front of it covers them
  local cls = classTok(); local book = cls and db().book[cls]
  if cls and not (book and next(book.spells)) and not T.triedScan then T.triedScan = true; T.Scan(); book = db().book[cls] end   -- the trainer was already open when we loaded
  local list = T.Order(book, plevel(), A.Num(A.Safe(_G.GetMoney)) or 0)
  if #list == 0 then holder:Hide(); return 0 end
  local matched, shown, seen = {}, {}, {}
  for _, r in ipairs(trainerRows()) do
    local e = T.Match(rowTexts(r), list)
    if e then matched[#matched + 1] = { r = r, e = e }; if not seen[e] then seen[e] = true; shown[#shown + 1] = e end end
  end
  table.sort(shown, function(a, b) return a.n < b.n end)
  for i, e in ipairs(shown) do e.dn = i end      -- number only the spells this trainer window shows: 1, 2, 3...
  local fz = S.Get("trainer", "size") or 15
  for i, m in ipairs(matched) do
    local b = badges[i]
    if not b then
      b = CreateFrame("Frame", nil, holder); b:EnableMouse(true)
      if b.SetMouseClickEnabled then pcall(b.SetMouseClickEnabled, b, false) end          -- hover only: clicks always reach the trainer
      b.bg = b:CreateTexture(nil, "BACKGROUND"); b.bg:SetAllPoints(); b.bg:SetColorTexture(0, 0, 0, .8)
      b.fs = b:CreateFontString(nil, "OVERLAY", "GameFontNormal"); b.fs:SetPoint("CENTER")
      b:SetScript("OnEnter", function(s)
        local e = s.e; if not (GameTooltip and e) then return end
        local t = TIER[e.tier]
        GameTooltip:SetOwner(s, "ANCHOR_RIGHT"); GameTooltip:SetText(e.r.name .. (e.r.rank and (" (" .. e.r.rank .. ")") or ""), 1, .82, 0)
        GameTooltip:AddLine(("#%d - %s"):format(e.dn or e.n, t[1]), t[2], t[3], t[4])
        GameTooltip:AddLine(e.up and "A stronger rank of a spell you already use." or "Ties go to the lower required level, so you get it sooner.", 1, 1, 1, true)
        GameTooltip:AddLine("Price: " .. ((e.r.cost or 0) > 0 and A.Money(e.r.cost) or "free") .. (e.afford and "" or ("  (save " .. A.Money(e.need) .. " more)")), .8, .8, .8)
        GameTooltip:Show()
      end)
      b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
      badges[i] = b
    end
    local e, t = m.e, TIER[m.e.tier]
    b.e = e; b.fs:SetText("#" .. (e.dn or e.n) .. (e.tier == "save" and " $" or "")); b.fs:SetTextColor(t[2], t[3], t[4])
    b:SetSize(math.floor(fz * (e.tier == "save" and 3.1 or 2.4)), fz + 7)
    b:ClearAllPoints(); b:SetPoint("TOPLEFT", m.r, "TOPLEFT", 2, -1); b:SetFrameLevel((m.r.GetFrameLevel and m.r:GetFrameLevel() or 1) + 20); b:Show()
  end
  if #matched == 0 then holder:Hide(); return 0 end
  holder:Show(); return #matched
end
-- what 5.0 sees at the trainer right now, as text for a copy window
function T.Check()
  local L = {}
  L[#L + 1] = "Version " .. tostring(ns.version)
  local cnt = count()
  L[#L + 1] = "Trainer services the game reports: " .. cnt .. " (GetNumTrainerServices " .. type(_G.GetNumTrainerServices) .. ", C_TrainerUI " .. type(TU) .. ")"
  local s1 = cnt > 0 and service(1)
  L[#L + 1] = "First service: " .. (s1 and (s1.name .. " | " .. tostring(s1.rank) .. " | kind " .. s1.kind .. " | level " .. s1.level .. " | cost " .. s1.cost) or "none")
  T.triedScan = nil; if T.Badges() > 0 and T.Loop then T.Loop(true) end          -- scans an open trainer with an empty notebook, and keeps the numbers following the rows
  do   -- what the list holds by status, and the three filters (a hidden status would explain a short notebook)
    local by, f = {}, {}
    for i = 1, cnt do local s = service(i); local k = s and (s.kind ~= "" and s.kind or "?") or "none"; by[k] = (by[k] or 0) + 1 end
    for _, k in ipairs({ "available", "unavailable", "used" }) do f[#f + 1] = k .. "=" .. tostring(_G.GetTrainerServiceTypeFilter and A.Safe(_G.GetTrainerServiceTypeFilter, k)) end
    local t = {}; for k, n in pairs(by) do t[#t + 1] = k .. " " .. n end; table.sort(t)
    L[#L + 1] = "By status: " .. (#t > 0 and table.concat(t, ", ") or "none (open the class trainer first)") .. " | filters: " .. table.concat(f, ", ")
  end
  local pf = parentFrame()
  L[#L + 1] = "Trainer window found: " .. (pf and (pf.GetName and pf:GetName() or "unnamed") or "none") .. (pf and pf.IsShown and pf:IsShown() and " (shown)" or " (not shown)")
  local cls = classTok(); local book = cls and db().book[cls]
  local n = 0; for _ in pairs(book and book.spells or {}) do n = n + 1 end
  L[#L + 1] = "Class " .. tostring(cls) .. ", notebook entries: " .. n .. (book and book.seen and "" or " (never scanned: open the trainer once)")
  local list = T.Order(book, plevel(), A.Num(A.Safe(_G.GetMoney)) or 0)
  L[#L + 1] = "Spells to order: " .. #list
  local rows = trainerRows(); L[#L + 1] = "Trainer rows found: " .. #rows
  local hit = 0; for _, r in ipairs(rows) do if T.Match(rowTexts(r), list) then hit = hit + 1 end end
  L[#L + 1] = "Rows matched to a spell: " .. hit
  if rows[1] then L[#L + 1] = "First row text: " .. table.concat(rowTexts(rows[1]), " | ") end
  if ns.TrainerWin then L[#L + 1] = ns.TrainerWin.Report() end
  if ns.Demon then L[#L + 1] = ns.Demon.Report() end
  L[#L + 1] = "Switch on: " .. tostring(S.Get("trainer", "badges")) .. ", refresh running: " .. tostring(ns.Sched.Jobs() > 0) .. ", numbers drawn now: " .. T.Badges()
  return table.concat(L, "\n")
end
local function badgeLoop(on)
  if on then ns.Sched.Every("trainerbadges", 0.4, T.Badges, function() local pf = parentFrame(); return pf and pf.IsShown and pf:IsShown() end)
  else ns.Sched.Stop("trainerbadges") end
end
T.Loop = badgeLoop
function T.Book() local cls = classTok(); return cls and db().book[cls] end
function T.OnEvent(ev)
  if ev == "MERCHANT_SHOW" then if ns.Demon then ns.Demon.OnEvent() end return end
  if ev == "TRAINER_CLOSED" then T.triedScan = nil; ns.Dock.Hide("trainer"); badgeLoop(false); T.Badges(); if ns.TrainerWin then ns.TrainerWin.OnEvent(ev); ns.TrainerWin.Restore() end return end
  if ev == "TRAINER_SHOW" then badgeLoop(S.Get("trainer", "badges")); if ns.TrainerWin then ns.TrainerWin.OnEvent(ev) end end
  -- 5.0.746: a scan opens the headings and filters, and the game answers that with TRAINER_UPDATE: Mentor scanned again and again, two or three times a second, for as long as the window was open
  if ev == "TRAINER_UPDATE" and (scanning or A.Now() < (T.quiet or 0)) then return end
  if ev == "TRAINER_SHOW" or ev == "TRAINER_UPDATE" then ns.Ev.Coalesce("trainerscan", 0.4, function() if T.Scan() > 0 and not (S.Get("trainer", "win") and S.Get("trainer", "auto")) then T.Card() end T.Badges(); if ns.TrainerWin then ns.TrainerWin.OnEvent("scan") end end) end
end
function T.Preview()
  ns.Preview.Show("trainer", "Trainer card preview", function(p)
    p:Box(0, 0, 320, 70, .09, .09, .12, .96); p:Icon(6, 6, 24, "Interface\\Icons\\INV_Misc_Book_09")
    p:Text(36, 6, "Trainer", 1, 1, 1); p:Text(36, 24, "You can learn 2 now for 1g 20s", .8, .8, .85, 270); p:Text(36, 40, "Next: Sample Strike at level 12", .7, .7, .75, 270)
  end)
end
S.Define("trainer", {
  { key = "card", default = true, kind = "check", label = "Trainer card", tip = "At your class trainer: what you can learn now, what it costs and what comes next. Right-click to snooze.", tab = "Card" },
  { key = "badges", default = true, kind = "check", label = "Numbers", tip = "Order numbers on the trainer window. A number on each spell the trainer shows: the order to learn them. Green learn now, yellow soon, grey later, orange with a $ means save up first. Hover a number for the reason.", tab = "Window" },
  { key = "petFoldSave", default = true, kind = "check", label = "Remember folds", tip = "Remember which demon dividers are folded. What's training for demons keeps your folded and open demon dividers between visits. The demon you have out comes first and opens when you bring it out.", tab = "Card" },
  { key = "demon", default = true, kind = "check", label = "Demon trainer", tip = "Demon trainer card (Warlock). At a demon trainer: the Grimoires it sells, what you can learn now, what is known and what is not available yet. What's training lists them under its Demon tab.", tab = "Card" },
  { key = "demonbest", default = true, kind = "check", label = "Best rank", tip = "Demon trainer: only the best rank. A Grimoire does not need the ranks below it, so the list, the total and Train all show only the highest rank you can use now. Off: every rank is listed and bought.", tab = "Window" },
  { key = "demonskip", default = true, kind = "check", label = "Can wait", tip = "Demon trainer: keep the weak Grimoires apart. Fire Shield, Suffering, Soothing Kiss, Lesser Invisibility, Tainted Blood and Paranoia go under Can wait, and Train all leaves them. You can still buy each with two clicks. Off: they are listed with the rest.", tab = "Window" },
  { key = "rankcmp", default = true, kind = "check", label = "Compare", tip = "A spell you already know at a lower rank: the tooltip shows the new rank's numbers in green beside yours, like reduced by 4 (6).", tab = "Window" },
  { key = "win", default = true, kind = "check", label = "Trainer window", tip = "A compact list of what your class trainer teaches: ready now with costs and learning order, coming soon, later and learned. Search it, right-click a spell to ignore it, shift-click to link it. Opens from the spellbook tab.", tab = "Window" },
  { key = "auto", default = true, kind = "check", label = "Auto-open", tip = "Open it when I talk to my class trainer. Opens What's training beside your class trainer and closes it with the trainer. With it on, the Trainer card stays in the dock instead of opening.", tab = "Window" },
  { key = "tab", default = true, kind = "check", label = "Spellbook tab", tip = "Tab on the spellbook. A side tab on the spellbook that opens the trainer window.", tab = "Window" },
  { key = "replace", default = true, kind = "check", label = "Replace trainer", tip = "Replace the trainer window. While What's training is open at a trainer, the game's own trainer (or demon trainer) window is hidden. It stays open underneath, so training and buying work from What's training; it comes back when you close What's training.", tab = "Window" },
  { key = "soon", default = 3, kind = "choice", label = "\"Coming soon\" covers the next levels", tip = "Spells this many levels ahead go under Coming soon; the rest are Not yet available.", choices = { { 2, "2" }, { 3, "3" }, { 5, "5" }, { 10, "10" } }, tab = "Window" },
  { key = "size", default = 15, kind = "slider", min = 9, max = 24, step = 1, label = "Number size", tip = "How big the order numbers are on the trainer window.", tab = "Window" },
})
ns.Mark("Helpers/Trainer")

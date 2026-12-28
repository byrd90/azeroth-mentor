-- Demon trainer (Warlock): the demon trainer sells Grimoires (Firebolt, Blood Pact, ...) as a merchant. Every time you open one, Mentor writes down what it sells in your demon notebook
-- (spell, rank, price, level needed, already known) and a card says what you can learn now, what is known, what is not available yet. What's training lists the same book under its Demon tab and buys from it.
-- Nothing is bought for you: a click on a spell asks for a second click first.
local ns = AzerothMentor5NS
local D = {}
ns.Demon = D
local S, A = ns.Settings, ns.Api
-- how much each Grimoire is worth your gold: 1 core, 2 when you use that demon, 3 leave it while gold is tight. The same groups as ns.AbilityOrder in ClassGuideData (Grok's Forever guide, 25 Dec 2026).
D.WORTH = { ["Blood Pact"] = 1, ["Phase Shift"] = 1, Torment = 1, Sacrifice = 1, Firebolt = 2, ["Consume Shadows"] = 2, ["Lash of Pain"] = 2, Seduction = 2, ["Spell Lock"] = 2, ["Devour Magic"] = 2,
  ["Fire Shield"] = 3, Suffering = 3, ["Soothing Kiss"] = 3, ["Lesser Invisibility"] = 3, ["Tainted Blood"] = 3, Paranoia = 3 }
D.WORTHTEXT = { "Core: worth buying as soon as you can.", "Buy it when you use this demon.", "Leave it while gold is tight." }
local function rankOf(e) return tonumber(tostring(e.rank or ""):match("%d+")) or 0 end
D.PETS = { "Imp", "Voidwalker", "Succubus", "Felhunter", "Felguard" }
local function db() AzerothMentor5DB.m = AzerothMentor5DB.m or {}; local d = AzerothMentor5DB.m.trainerData or {}; AzerothMentor5DB.m.trainerData = d; d.demon = d.demon or {}; return d end
local function classTok() local _, c = A.Safe(_G.UnitClass, "player"); return A.Str(c) end
local function plevel() return A.Num(A.Safe(_G.UnitLevel, "player")) or 1 end
-- the notebook as it is right now: a Grimoire you already bought (it sits in your bags until you use it on the demon) counts as done, so it leaves Available now
-- and Train all cannot buy it twice. Read-only: the saved notebook itself is not changed.
function D.Book()
  local cls = classTok(); local b = cls and db().demon[cls]
  if not b then return nil end
  local out = { seen = b.seen, spells = {} }
  for k, e in pairs(b.spells or {}) do
    local c = e
    if not e.used and e.item then
      local n = A.ItemCount(e.item)      -- by name (the count call takes a name too); the old plain GetItemCount is not there in every client
      if n > 0 then c = {}; for kk, vv in pairs(e) do c[kk] = vv end; c.used = true; c.inBag = true end
    end
    out.spells[k] = c
  end
  -- written down when your level was too low for it: you have the level now
  for k, e in pairs(out.spells) do
    if e.kind == "unavailable" and (e.level or 0) > 0 and e.level <= plevel() and e.level > (b.lvl or 0) then local c = {}; for kk, vv in pairs(e) do c[kk] = vv end; c.kind = "available"; out.spells[k] = c end
  end
  -- Grimoires stand alone: a higher rank does not need the lower ones. So of each spell only the best rank you can use now stays; the ranks below it (or below one you know) are left out of the list, the total and Train all.
  if S.Get("trainer", "demonbest") ~= false then
    local lvl, top = plevel(), {}
    for _, e in pairs(out.spells) do if e.used or ns.Trainer.Ready(e, lvl) then top[e.name] = math.max(top[e.name] or -1, rankOf(e)) end end
    for k, e in pairs(out.spells) do if not e.used and rankOf(e) < (top[e.name] or -1) then out.spells[k] = nil; out.cut = (out.cut or 0) + 1; out.saved = (out.saved or 0) + (e.cost or 0) end end
  end
  local skipOn = S.Get("trainer", "demonskip") ~= false
  for k, e in pairs(out.spells) do
    local w = D.WORTH[e.name]
    if w then local c = {}; for kk, vv in pairs(e) do c[kk] = vv end; c.worth = w; c.skip = (skipOn and w == 3 and not e.used) or nil; out.spells[k] = c end
  end
  return out
end
-- one merchant slot -> a notebook entry (a plain function: the smoke test feeds it fake lines)
function D.Entry(itemName, price, tex, usable, lines, level)
  local spell, rank = tostring(itemName or ""):match("^Grimoire of (.-)%s*%((.-)%)$")
  if not spell then spell = tostring(itemName or ""):match("^Grimoire of (.+)$") end
  if not spell then return nil end
  local req, known = 0, false
  for _, ln in ipairs(lines or {}) do
    local r = tostring(ln):match("Requires Level (%d+)"); if r then req = math.max(req, tonumber(r) or 0) end
    if tostring(ln):find("Already known", 1, true) then known = true end
  end
  local kind = known and "used" or ((usable == false or req > (level or 1)) and "unavailable" or "available")
  return { pet = (A.PetBook("Grimoire of " .. spell)), name = spell, rank = rank, icon = tex, cost = tonumber(price) or 0, level = req, used = known, kind = kind, item = itemName }
end
local function lines(i)
  local out = {}
  local TI = _G.C_TooltipInfo
  local t = TI and TI.GetMerchantItem and A.Safe(TI.GetMerchantItem, i)
  if type(t) == "table" and type(t.lines) == "table" then for _, l in ipairs(t.lines) do out[#out + 1] = l.leftText or "" end end
  return out
end
function D.Scan()
  if classTok() ~= "WARLOCK" then return 0 end
  local n = A.Safe(_G.GetMerchantNumItems); if type(n) ~= "number" or n == 0 then return 0 end
  local fresh, found, lvl, incomplete = {}, 0, plevel(), 0
  local nb = db().demon[classTok()]; local old = nb and nb.spells or {}      -- the notebook itself (the shown book leaves lower ranks out)
  for i = 1, n do
    local r = { A.Safe(ns.Api.Old.GetMerchantItemInfo, i) }
    local name, tex, price, usable = r[1], r[2], r[3], r[6]
    if type(name) == "table" then local t = name; name, tex, price, usable = t.name, t.iconFileID or t.texture, t.price, t.isUsable end
    if type(name) ~= "string" or name == "" then local lk = A.Safe(_G.GetMerchantItemLink, i); name = type(lk) == "string" and lk:match("%[(.-)%]") or name end      -- the name is empty until the game has the item cached: the link has it
    if type(name) == "string" and name:find("^Grimoire of") then
      if not (tonumber(price) and price > 0) and _G.C_MerchantFrame and _G.C_MerchantFrame.GetItemInfo then local t = A.Safe(_G.C_MerchantFrame.GetItemInfo, i); if type(t) == "table" then price = t.price; tex = tex or t.iconFileID or t.texture end end
      local lk = A.Safe(_G.GetMerchantItemLink, i)
      if not tex and type(lk) == "string" then tex = (ns.Api.Old.GetItemIcon and A.Safe(ns.Api.Old.GetItemIcon, lk)) or (_G.C_Item and _G.C_Item.GetItemIconByID and A.Safe(_G.C_Item.GetItemIconByID, lk)) end
      local e = D.Entry(name, price, tex, usable, lines(i), lvl)
      if e then
        local o = old[e.name .. "|" .. (e.rank or "")]
        if o then if e.cost == 0 then e.cost = o.cost or 0 end e.icon = e.icon or o.icon end      -- what the last visit knew, while the game is still loading this one
        if e.cost == 0 or not e.icon then incomplete = incomplete + 1 end
        e.idx = i; fresh[e.name .. "|" .. (e.rank or "")] = e; found = found + 1
      end
    end
  end
  if found > 0 then local d = db(); d.demon[classTok()] = { spells = fresh, lvl = lvl, seen = (_G.time and _G.time()) or 0 } end
  return found, incomplete
end
-- the slot of a spell in the merchant window that is open now (slots move when the list does)
function D.Index(e)
  local n = A.Safe(_G.GetMerchantNumItems); if type(n) ~= "number" then return nil end
  local function nameAt(i)      -- the same way the scan reads it: the info's name, and when that is empty (item not cached yet) the name inside the item link
    local r = { A.Safe(ns.Api.Old.GetMerchantItemInfo, i) }; local name = type(r[1]) == "table" and r[1].name or r[1]
    if type(name) ~= "string" or name == "" then local lk = A.Safe(_G.GetMerchantItemLink, i); name = type(lk) == "string" and lk:match("%[(.-)%]") or name end
    return name
  end
  for i = 1, n do if nameAt(i) == e.item then return i end end
  -- the slot the last scan saw it in, when that slot still holds a Grimoire
  local i = tonumber(e.idx)
  if i and i >= 1 and i <= n then local nm = nameAt(i); if type(nm) == "string" and nm:find("^Grimoire of") and nm:find(e.name, 1, true) and (not e.rank or nm:find(e.rank, 1, true)) then return i end end
end
function D.Open() return _G.MerchantFrame and _G.MerchantFrame.IsShown and _G.MerchantFrame:IsShown() and D.Book() ~= nil end
function D.Card(force)
  local book = D.Book()
  if not force and (not ns.Modules.IsOn("trainer") or not S.Get("trainer", "demon")) then return end
  if not book or not next(book.spells) then ns.Dock.Hide("demon"); return end
  local T = ns.Trainer
  local p = T.Plan(book, plevel(), A.Num(A.Safe(_G.GetMoney)) or 0)
  local rows, blocked, unav = {}, 0, 0
  for _, e in pairs(book.spells) do if not e.used and not T.Ready(e, plevel()) then unav = unav + 1 end end
  if #p.now > 0 then
    rows[#rows + 1] = { type = "now", text = ("%d to learn now for %s"):format(#p.now, A.Money(p.cost, "colour")) }
    rows[#rows + 1] = { type = "gold", text = p.enough and "You can afford all of it." or ("Save up %s more for all of it."):format(A.Money(p.short, "colour")) }
    for i, e in ipairs(p.now) do
      if i > 6 then rows[#rows + 1] = { type = "list", text = ("+ %d more in What's training"):format(#p.now - 6) }; break end
      rows[#rows + 1] = { type = "list", text = ("%s%s  %s"):format(e.name, e.rank and (" " .. e.rank) or "", A.Money(e.cost or 0, "colour")) }
    end
  else rows[#rows + 1] = { type = "now", text = "Nothing new to learn from this trainer yet." } end
  local lo
  for _, e in pairs(book.spells) do if not e.used and not T.Ready(e, plevel()) and (e.level or 0) > plevel() and (not lo or e.level < lo) then lo = e.level end end
  rows[#rows + 1] = { type = "next", text = unav > 0 and ("Not available yet: %d%s"):format(unav, lo and (" (next at level " .. lo .. ")") or "") or "Everything else is known." }
  rows[#rows + 1] = { type = "have", text = ("Known: %d"):format(p.learned) }
  if p.skipped > 0 then rows[#rows + 1] = { type = "next", text = ("%d more can wait while gold is tight (%s)"):format(p.skipped, A.Money(p.skipCost, "colour")) } end
  ns.Dock.Show("demon", { force = force, title = "Demons", icon = "Interface\\Icons\\Spell_Shadow_SummonImp", w = 330, rows = rows, tip = "The Grimoires this demon trainer sells: what you can learn now, what is known, what is not available yet. From your own demon notebook. Right-click to snooze.",
    lineTypes = { { key = "now", label = "Learn now" }, { key = "gold", label = "Gold" }, { key = "list", label = "Spell list" }, { key = "next", label = "Not available" }, { key = "have", label = "Known" } } })
end
local hooked
function D.OnEvent()
  if classTok() ~= "WARLOCK" or not S.Get("trainer", "demon") then return end
  local tries = 0
  local function try()
    tries = tries + 1
    local n, inc = D.Scan(); if n > 0 and inc > 0 and tries < 5 and _G.MerchantFrame and _G.MerchantFrame:IsShown() then ns.Sched.After(0.8, try) end      -- prices and icons come in a moment after the names
    if n == 0 then if tries < 4 and _G.MerchantFrame and _G.MerchantFrame:IsShown() then ns.Sched.After(0.7, try) end return end
    do
      if _G.MerchantFrame and not hooked then hooked = true; _G.MerchantFrame:HookScript("OnHide", function() D.closed = { t = _G.GetTime and _G.GetTime() or 0, items = tonumber(A.Safe(_G.GetMerchantNumItems)) or 0, win = (ns.TrainerWin and ns.TrainerWin.IsOpen and ns.TrainerWin.IsOpen()) and "open" or "closed", up = _G.UnitName and A.Safe(_G.UnitName, "npc") or nil }; ns.Dock.Hide("demon"); if ns.TrainerWin then ns.TrainerWin.OnEvent("merchantclosed") end end) end
      if not (S.Get("trainer", "win") and S.Get("trainer", "auto")) then D.Card() end
      if ns.TrainerWin then ns.TrainerWin.OnEvent("demon") end
    end
  end
  ns.Ev.Coalesce("demonscan", 0.4, try)
end
function D.Report()
  local live = D.Scan()      -- a check at the demon trainer also fills the notebook
  local sample = {}
  for i = 1, math.min(3, tonumber(A.Safe(_G.GetMerchantNumItems)) or 0) do
    local r = { A.Safe(ns.Api.Old.GetMerchantItemInfo, i) }; local lk = A.Safe(_G.GetMerchantItemLink, i)
    sample[#sample + 1] = ("%d: info %s (%s) link %s"):format(i, tostring(type(r[1]) == "table" and r[1].name or r[1]), type(r[1]), tostring(lk))
  end
  if live > 0 and ns.TrainerWin then ns.TrainerWin.OnEvent("demon") end
  local nb = db().demon[classTok() or ""]; local b = D.Book(); local n = 0; for _ in pairs(nb and nb.spells or {}) do n = n + 1 end
  local m = A.Safe(_G.GetMerchantNumItems)
  local cz = D.closed and ("; last demon trainer window closed %.0fs ago (window %s, goods left %s)"):format((_G.GetTime and _G.GetTime() or 0) - D.closed.t, D.closed.win, tostring(D.closed.items)) or ""
  if b then
    local p = ns.Trainer.Plan(b, plevel(), 0)
    cz = cz .. ("\n  best rank only: %s, lower ranks left out %d (%s); to buy now %d for %s; can wait %d (%s)"):format(S.Get("trainer", "demonbest") ~= false and "on" or "off", b.cut or 0, A.Money(b.saved or 0), #p.now, A.Money(p.cost), p.skipped, A.Money(p.skipCost))
    for _, o in ipairs(ns.Trainer.Order(b, plevel(), 0)) do cz = cz .. ("\n    %d. %s %s %s (%s)"):format(o.n, o.r.name, tostring(o.r.rank or ""), A.Money(o.r.cost or 0), tostring(o.r.pet)) end
  end
  return ("Demon notebook: %d Grimoires (read now: %d, class %s); merchant open: %s, slots %s; demon setting %s%s\n  first slots: %s"):format(n, live, tostring(classTok()), tostring(_G.MerchantFrame and _G.MerchantFrame:IsShown() or false), tostring(m), tostring(S.Get("trainer", "demon")), cz, table.concat(sample, " | "))
end
ns.Mark("Helpers/Demon")

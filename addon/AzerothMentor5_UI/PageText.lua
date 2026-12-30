-- Page text: what a feature page shows of its own main content, above its settings (so you see the thing itself when you open the page, not only after pressing Open).
-- Each entry returns one block of text, or nil when there is nothing to show yet. It runs only while that page is open, under pcall, and reads the feature's own data (nothing is stored here).
local ns = AzerothMentor5NS
local PT = {}
ns.PageText = PT
local MAX = 40
local function esc(s) return (tostring(s or ""):gsub("|T.-|t", "")) end
-- rows in the common { a = text, b = side text, head = true } shape
local function rowsText(rows)
  if type(rows) ~= "table" or #rows == 0 then return nil end
  local out, shown = {}, 0
  for _, r in ipairs(rows) do
    if shown >= MAX then break end
    if r.head then out[#out + 1] = "|cffe0c070" .. esc(r.a) .. "|r"
    else shown = shown + 1; out[#out + 1] = esc(r.a) .. ((r.b and r.b ~= "") and ("  |cff9a9a9a" .. esc(r.b) .. "|r") or "") end
  end
  local left = #rows - #out
  if left > 0 then out[#out + 1] = ("|cff9a9a9a+ %d more in the window|r"):format(left) end
  return table.concat(out, "\n")
end
PT.bestfor = function() return ns.BestFor and rowsText(ns.BestFor.Rows("supplies")) end
PT.coach = function() return ns.Coach and rowsText(ns.Coach.Rows("press")) end
PT.improve = function() return ns.Improve and rowsText(ns.Improve.Rows("all")) end
PT.account = function()
  local I = ns.Inv; if not (I and I.Rows) then return nil end
  local rows = I.Rows("all"); if type(rows) ~= "table" or #rows == 0 then return nil end
  local out = {}
  for i = 1, math.min(MAX, #rows) do local r = rows[i]; out[#out + 1] = ("%s  |cff9a9a9ax%s|r"):format(esc(r.name), tostring(r.n or 1)) end
  if #rows > MAX then out[#out + 1] = ("|cff9a9a9a+ %d more in the window|r"):format(#rows - MAX) end
  return table.concat(out, "\n")
end
PT.talents = function()
  local T = ns.Talents; if not (T and T.Rows) then return nil end
  local list = T.Rows(); if type(list) ~= "table" or #list == 0 then return nil end
  local out = {}
  for i = 1, math.min(MAX, #list) do local e = list[i]; out[#out + 1] = ("%d.  %s  |cff9a9a9a%s|r"):format(e.n or i, esc(e.name), esc(e.state or "")) end
  if #list > MAX then out[#out + 1] = ("|cff9a9a9a+ %d more in the window|r"):format(#list - MAX) end
  return table.concat(out, "\n")
end
PT.track = function()
  local T = ns.Track; if not (T and T.List) then return nil end
  local l = T.List(); if #l == 0 then return nil end
  local out = {}
  for i = 1, math.min(MAX, #l) do out[#out + 1] = esc(l[i]) end
  if #l > MAX then out[#out + 1] = ("|cff9a9a9a+ %d more in the window|r"):format(#l - MAX) end
  return "|cffe0c070Materials you track|r\n" .. table.concat(out, "\n")
end
PT.party = function()
  local P = ns.Party; if not (P and P.Lines) then return nil end
  local out = {}
  for _, l in ipairs(P.Lines()) do
    if l.head then out[#out + 1] = "|cffe0c070" .. esc(l.head) .. "|r" elseif l.name then out[#out + 1] = esc(l.name) .. "  |cff9a9a9a" .. esc(l.right) .. "|r" end
    if #out >= MAX + 1 then break end
  end
  return #out > 1 and table.concat(out, "\n") or nil
end
PT.keys = function()
  local K = ns.Keys; if not (K and K.Lines) then return nil end
  local lines = K.Lines(); if #lines == 0 then return nil end
  local out = {}
  for i = 1, math.min(MAX, #lines) do out[#out + 1] = esc(lines[i][1]) .. (lines[i][2] and ("  |cff9a9a9a" .. esc(lines[i][2]) .. "|r") or "") end
  if #lines > MAX then out[#out + 1] = ("|cff9a9a9a+ %d more in the window|r"):format(#lines - MAX) end
  return table.concat(out, "\n")
end
PT.dropup = function()
  local U = ns.DropUp; if not (U and U.Find) then return nil end
  local list = U.Find(60); if type(list) ~= "table" or #list == 0 then return nil end
  local out = {}
  for i = 1, math.min(MAX, #list) do
    local r = list[i]; local nm = ns.Api.Old.GetItemInfo and ns.Api.Old.GetItemInfo("item:" .. tostring(r.id)) or ("item " .. tostring(r.id))
    local s = r.src or {}
    out[#out + 1] = ("%s  %s  |cff9a9a9a%s, %s|r"):format(esc(nm), r.kind == "empty" and "|cff80e680fills a slot|r" or ("|cff80e680+" .. math.floor((tonumber(r.pct) or 0) + .5) .. "%|r"), esc(s.boss or "a boss"), esc(s.dungeon or "a dungeon"))
  end
  if #list > MAX then out[#out + 1] = ("|cff9a9a9a+ %d more in the window|r"):format(#list - MAX) end
  return table.concat(out, "\n")
end
PT.stats = function()
  local St = ns.Stats; if not (St and St.Sections) then return nil end
  local out = {}
  for _, sec in ipairs(St.Sections()) do
    out[#out + 1] = "|cffe0c070" .. esc(sec.title) .. "|r"
    for i, r in ipairs(sec.rows or {}) do if i <= 3 then out[#out + 1] = esc(r[1]) .. "  |cff9a9a9a" .. esc(r[2]) .. "|r" end end
    if #out >= 9 then break end
  end
  return #out > 0 and table.concat(out, "\n") or nil
end
PT.profiles = function()
  local P = ns.Profiles; if not (P and P.Names) then return nil end
  local l = P.Names(); if #l == 0 then return nil end
  local out = {}
  for i = 1, math.min(MAX, #l) do out[#out + 1] = esc(l[i]) end
  if #l > MAX then out[#out + 1] = ("|cff9a9a9a+ %d more in the window|r"):format(#l - MAX) end
  return "|cffe0c070Saved profiles|r\n" .. table.concat(out, "\n")
end
PT.custom = function()
  local C = ns.Custom; if not (C and C.List) then return nil end
  local l = C.List(); if type(l) ~= "table" or #l == 0 then return nil end
  local out = {}
  for i = 1, math.min(MAX, #l) do local c = l[i]; out[#out + 1] = esc(c.name) .. "  |cff9a9a9a" .. (c.kind == "item" and ("keep " .. tostring(c.min or 1)) or "buff") .. (c.on == false and ", off" or "") .. "|r" end
  if #l > MAX then out[#out + 1] = ("|cff9a9a9a+ %d more in the window|r"):format(#l - MAX) end
  return "|cffe0c070My reminders|r\n" .. table.concat(out, "\n")
end
PT.mail = function()
  local M = ns.Mail; if not (M and M.Hist) then return nil end
  local h = M.Hist(); if type(h) ~= "table" or #h == 0 then return nil end
  local out = {}
  for i = 1, math.min(5, #h) do local e = h[i]; out[#out + 1] = ("%s  %s  |cff9a9a9a%s|r"):format(e.d == "in" and "from" or "to", esc(e.w), esc(e.x)) end
  return "|cffe0c070Recent mail|r\n" .. table.concat(out, "\n")
end
PT.combat = function()
  local C = ns.Combat; if not (C and C.Lines) then return nil end
  local l = C.Lines(); if type(l) ~= "table" or #l == 0 then return nil end
  local out = {}
  for i = 1, math.min(MAX, #l) do out[#out + 1] = tostring(l[i][1] or "") .. "  |cff9a9a9a" .. esc(l[i][2]) .. "|r" end
  if #l > MAX then out[#out + 1] = ("|cff9a9a9a+ %d more in the window|r"):format(#l - MAX) end
  return "|cffe0c070Recent fights|r\n" .. table.concat(out, "\n")
end
PT.glossary = function()
  local G = ns.Gloss; if not (G and G.List) then return nil end
  local l = G.List(); if type(l) ~= "table" or #l == 0 then return nil end
  local out = {}
  for i = 1, math.min(5, #l) do out[#out + 1] = "|cffe0c070" .. esc(l[i].t) .. "|r  |cff9a9a9a" .. esc((l[i].d or ""):sub(1, 70)) .. "|r" end
  out[#out + 1] = ("|cff9a9a9a%d terms in the window|r"):format(#l)
  return table.concat(out, "\n")
end
PT.reminders = function()
  local d = AzerothMentor5DB and AzerothMentor5DB.remind
  if type(d) ~= "table" or #d == 0 then return nil end
  local out = {}
  for i = 1, math.min(MAX, #d) do out[#out + 1] = esc(d[i].title or d[i].id) end
  if #d > MAX then out[#out + 1] = ("|cff9a9a9a+ %d more in the window|r"):format(#d - MAX) end
  return "|cffe0c070Waiting for you|r\n" .. table.concat(out, "\n")
end
PT.loot = function()
  local L = ns.LootCard; if not (L and L.Session) then return nil end
  local c = tonumber(L.Session()); if not c or c <= 0 then return nil end
  return ("|cffe0c070Gold looted this session|r  %dg %ds %dc"):format(math.floor(c / 10000), math.floor(c / 100) % 100, c % 100)
end
PT.places = function()
  local P = ns.Places; if not (P and P.Nearest and P.KINDS) then return nil end
  local out, zone = {}, nil
  for _, k in ipairs(P.KINDS) do
    local rows, m = P.Nearest(k[1], 1)
    if m and not zone then zone = P.MapName and P.MapName(m) end
    local e = type(rows) == "table" and rows[1]
    if e and e.s then out[#out + 1] = ("%s  %s%s"):format(esc(k[2]), esc(e.s[4]), e.d and ("  |cff66ff66" .. math.floor(e.d + .5) .. " yd|r") or "") end
  end
  if #out == 0 then return zone and ("|cffe0c070Near you: " .. esc(zone) .. "|r\n|cff9a9a9aNothing on the list for this zone. Try a capital city.|r") or nil end
  return "|cffe0c070Nearest to you" .. (zone and (" in " .. esc(zone)) or "") .. "|r\n" .. table.concat(out, "\n")
end
PT.addons = function()
  local M = ns.AddonMgr; if not (M and M.Read) then return nil end
  local list = M.Read(); if type(list) ~= "table" or #list == 0 then return nil end
  local on, outd, out = 0, {}, {}
  for _, e in ipairs(list) do if not e.blizz then if e.on then on = on + 1 end if e.outdated and e.on then outd[#outd + 1] = e.title or e.name end end end
  local pend = M.Pending and M.Pending(list) or 0
  out[#out + 1] = ("|cffe0c070%d add-ons|r  |cff9a9a9a%d on%s%s|r"):format(#list, on, pend > 0 and (", " .. pend .. " need a reload") or "", #outd > 0 and (", " .. #outd .. " out of date") or "")
  for i = 1, math.min(5, #outd) do out[#out + 1] = esc(outd[i]) .. "  |cffffd24dout of date|r" end
  return table.concat(out, "\n")
end
PT.autoask = function()
  local A = ns.AutoAsk; if not (A and A.Shown) then return nil end
  local l = A.Shown(); if #l == 0 then return nil end
  local out = {}
  for i = 1, math.min(MAX, #l) do out[#out + 1] = (l[i].get() and "|cff80e680on|r   " or "|cff9a9a9aoff|r  ") .. esc(l[i].title) end
  if #l > MAX then out[#out + 1] = ("|cff9a9a9a+ %d more in the window|r"):format(#l - MAX) end
  return table.concat(out, "\n")
end
PT.trainer = function()
  local T = ns.Trainer; if not (T and T.Book and T.Order) then return nil end
  local book = T.Book(); if not book then return nil end
  local lv = tonumber(_G.UnitLevel and _G.UnitLevel("player")) or 1
  local money = tonumber(_G.GetMoney and _G.GetMoney()) or 0
  local l = T.Order(book, lv, money); if type(l) ~= "table" or #l == 0 then return nil end
  local out = {}
  for i = 1, math.min(MAX, #l) do local e = l[i]; out[#out + 1] = ("%s %s  |cff9a9a9alevel %s%s|r"):format(esc(e.r.name), esc(e.r.rank or ""), tostring(e.r.level or "?"), e.afford and "" or ", save up") end
  if #l > MAX then out[#out + 1] = ("|cff9a9a9a+ %d more in the window|r"):format(#l - MAX) end
  return ("|cffe0c070%d to learn at your trainer|r\n"):format(#l) .. table.concat(out, "\n")
end
PT.gear = function() return ns.Gear and ns.Gear.PageText and ns.Gear.PageText() end
ns.PageRows = ns.PageRows or {}
local PR = ns.PageRows
local COLS = { done = "|cff7fd08a", next = "|cffffd24d", later = "|cff9a9a9a" }
local DIM, GOLD = "|cff9a9a9a", "|cff80e680"
local function head(t) return { head = true, a = tostring(t) } end
local function more(out, n) if n > 0 then out[#out + 1] = { a = ("+ %d more in the window"):format(n), dim = true } end end
-- rows a feature's own window already builds in the shared { a, b, head, icon, tip, link } shape
local function pass(fn) return function() local r = fn(); if type(r) == "table" and #r > 0 then return r end end end
PR.bestfor = function() return ns.BestFor and pass(function() return ns.BestFor.Rows("supplies") end)() end
PR.coach = function() return ns.Coach and pass(function() return ns.Coach.Rows("press") end)() end
PR.improve = function() return ns.Improve and pass(function() return ns.Improve.Rows("all") end)() end
PR.account = function() return ns.Inv and pass(function() return (ns.Inv.PageRows and ns.Inv.PageRows() or select(1, ns.Inv.Rows and ns.Inv.Rows("all") or {})) end)() end
PR.collector = function() return ns.Collector and ns.Collector.Rows and pass(ns.Collector.Rows)() end
PR.legacy = function() return ns.Legacy and ns.Legacy.PageRows and pass(ns.Legacy.PageRows)() end
-- 5.0.751: the plain-text pages get rows with a picture
local ICO = "Interface\\Icons\\"
local function spellIcon(id, name) local C = _G.C_Spell; for _, x in ipairs({ id or false, name or false }) do if x then local ok, t = pcall(C and C.GetSpellTexture or ns.Api.Old.GetSpellTexture or function() end, x); if ok and t then return t end end end end
PR.loot = function()
  local L = ns.LootCard; if not (L and L.Session) then return nil end
  local c = tonumber(L.Session()) or 0
  return { head("This session"), { a = "Gold looted", b = ("%dg %ds %dc"):format(math.floor(c / 10000), math.floor(c / 100) % 100, c % 100), icon = ICO .. "INV_Misc_Coin_01" } }
end
PR.talents = function()
  local T = ns.Talents; if not (T and T.Rows) then return nil end
  local list, bname = T.Rows(); if type(list) ~= "table" or #list == 0 then return nil end
  local out = { first = 1 }
  if bname then out[1] = head(bname) end
  for _, e in ipairs(list) do
    out[#out + 1] = { a = e.n .. ".  " .. e.name, b = e.rank and (e.rank .. "/" .. e.max) or ("x" .. e.max), icon = e.icon, c = COLS[e.state] or COLS.later, tag = e.state == "next" and "|cffffd100NEXT|r" or nil, hot = e.state == "next", tip = { e.name, (e.state == "done" and "Done" or e.state == "next" and "Next to learn" or "Later") } }
    if e.state == "next" and out.first == 1 then out.first = math.max(1, #out - 3) end
  end
  return out
end
PR.gear = function()
  local G = ns.Gear; if not (G and G.Upgrades) then return nil end
  G.Rebuild(); local list = G.Upgrades(); local out = {}
  if #list == 0 then return { { head = true, a = "No upgrades in your bags right now", hint = "When something better drops it shows here, with an arrow on the item in your bags." } } end
  out[1] = { head = true, a = "In your bags", b = tostring(#list) }
  for _, c in ipairs(list) do
    local ic = ns.Api.Old.GetItemIcon and c.link and ns.Api.Old.GetItemIcon(c.link)
    local why = ns.Window.LineOn("upgrades", "why") and G.Why(c.link, c)
    out[#out + 1] = { a = c.link or "?", b = c.kind == "empty" and "empty slot" or ("+" .. math.floor((c.pct or 0) + .5) .. "%"), c = GOLD, icon = ic, link = c.link, tip = why and { why } or nil }
  end
  return out
end
PR.party = function()
  local P = ns.Party; if not (P and P.Lines) then return nil end
  local out = {}
  for _, l in ipairs(P.Lines()) do
    if l.head then out[#out + 1] = head(l.head) elseif l.name then out[#out + 1] = { a = l.name, b = l.right and tostring(l.right) or nil, tip = { l.name, l.right and tostring(l.right) or nil } } end
  end
  return #out > 1 and out or nil
end
PR.keys = function()
  -- 5.0.766: a banner (how many spells have a key, how many have none, how many come later), then the keys in groups by how easy they are to reach:
  -- the spell's picture, its name, why it sits there, and the key itself on the right in the group's colour
  local K = ns.Keys; if not (K and K.Build) then return nil end
  local ok, plan, noKey, later = pcall(K.Build); if not ok or type(plan) ~= "table" then return nil end
  noKey, later = type(noKey) == "table" and noKey or {}, type(later) == "table" and later or {}
  if #plan + #noKey + #later == 0 then return nil end
  local A = ns.Api
  local GROUP = { { "Next to W", { .38, .85, .42 } }, { "Close to your fingers", { 1, .82, .3 } }, { "Shift", { .45, .72, 1 } }, { "Ctrl", { .78, .55, 1 } } }
  local out = { { hero = true, h = 100, icon = "Interface\\Icons\\INV_Misc_Key_03", a = #plan .. (#plan == 1 and " key" or " keys"), b = "Your spells on the keys that suit their job. Easy keys go to what you press most.",
    chips = { { "Planned", tostring(#plan), { .38, .85, .42 }, { "Planned", "Spells that have a key in this plan." } }, { "No key", tostring(#noKey), #noKey > 0 and { 1, .47, .4 } or { .5, .5, .5 }, { "No key", "Spells that found no free key that suits their job." } },
      { "Later", tostring(#later), { .45, .72, 1 }, { "Later", "Spells you learn at a higher level." } } } } }
  local by = { {}, {}, {}, {} }
  for _, e in ipairs(plan) do local t = tonumber(K.Tier and K.Tier(e.key)) or 4; t = math.max(1, math.min(4, t)); by[t][#by[t] + 1] = e end
  for t = 1, 4 do
    if #by[t] > 0 then
      out[#out + 1] = { head = true, a = GROUP[t][1], b = #by[t] .. (#by[t] == 1 and " key" or " keys") }
      for _, e in ipairs(by[t]) do
        local why = K.Why and K.Why(e) or ""
        out[#out + 1] = { a = tostring(e.spell or "?"), b = why, icon = A.SpellIcon and A.SpellIcon(e.id or e.spell) or nil, tag = K.Pretty and K.Pretty(e.key) or tostring(e.key), tagc = GROUP[t][2], tip = { tostring(e.spell or "?"), why } }
      end
    end
  end
  if #noKey > 0 then
    out[#out + 1] = { head = true, a = "No key", b = tostring(#noKey) }
    for _, e in ipairs(noKey) do local why = K.Why and K.Why(e) or ""; out[#out + 1] = { a = tostring(e.spell or "?"), b = why, icon = A.SpellIcon and A.SpellIcon(e.id or e.spell) or nil, tag = "none", tagc = { 1, .47, .4 }, tip = { tostring(e.spell or "?"), why } } end
  end
  if #later > 0 then
    out[#out + 1] = { head = true, a = "Later", b = tostring(#later) }
    for i, e in ipairs(later) do if i > 12 then break end out[#out + 1] = { a = tostring(e.spell or "?"), b = "No key is held for it yet.", icon = A.SpellIcon and A.SpellIcon(e.id or e.spell) or nil, tag = "level " .. tostring(e.level or "?"), tagc = { .45, .72, 1 } } end
  end
  return out
end
local itemTries = 0
PR.dropup = function()
  local U = ns.DropUp; if not (U and U.Find) then return nil end
  local list = U.Find(60); if type(list) ~= "table" or #list == 0 then return nil end
  local out, missing = {}, false
  for _, r in ipairs(list) do
    local s = r.src or {}; local link = "item:" .. tostring(r.id)
    local it = ns.Api and ns.Api.ItemInfo(link)   -- asks the game for the name when it is not known yet
    local nm, ic
    if it and it.name then local q = _G.ITEM_QUALITY_COLORS and _G.ITEM_QUALITY_COLORS[it.quality or 1]; nm = (q and q.hex or "") .. it.name .. (q and "|r" or ""); ic = it.icon else missing = true; nm = "item " .. tostring(r.id) end
    if not ic then local fn = (_G.C_Item and _G.C_Item.GetItemInfoInstant) or ns.Api.Old.GetItemInfoInstant; if fn then local ok, _, _, _, _, icn = pcall(fn, r.id); if ok then ic = icn end end end
    out[#out + 1] = { a = nm, b = (r.kind == "empty" and "fills a slot" or ("+" .. math.floor((tonumber(r.pct) or 0) + .5) .. "%")) .. "  " .. (s.boss or "a boss") .. ", " .. (s.dungeon or "a dungeon"), c = GOLD, icon = ic, link = link }
  end
  if missing and itemTries < 4 and _G.C_Timer and ns.Shell and ns.Shell.Layout then   -- the names arrive a moment after they are asked for: draw the page again
    itemTries = itemTries + 1; _G.C_Timer.After(1.2, function() local w = ns.Shell.win; if w and w:IsShown() then ns.Shell.Layout() end end)
  elseif not missing then itemTries = 0 end
  return out
end
PR.stats = function()
  local St = ns.Stats; if not (St and St.Sections) then return nil end
  local out = {}
  for _, sec in ipairs(St.Sections()) do out[#out + 1] = head(sec.title); for _, r in ipairs(sec.rows or {}) do out[#out + 1] = { a = tostring(r[1]), b = tostring(r[2]), tip = { tostring(r[1]), tostring(r[2]) } } end end
  return #out > 0 and out or nil
end
local function names(fn, title)
  return function()
    local l = fn(); if type(l) ~= "table" or #l == 0 then return nil end
    local out = { head(title) }; for _, n in ipairs(l) do out[#out + 1] = { a = tostring(n), tip = { tostring(n) } } end; return out
  end
end
PR.profiles = function() return ns.Profiles and ns.Profiles.Names and names(ns.Profiles.Names, "Saved profiles")() end
PR.track = function() return ns.Track and ns.Track.List and names(ns.Track.List, "Materials you track")() end
PR.custom = function()
  local C = ns.Custom; if not (C and C.List) then return nil end
  local l = C.List(); if type(l) ~= "table" or #l == 0 then return nil end
  local out = { head("My reminders") }
  for _, c in ipairs(l) do out[#out + 1] = { a = c.name, b = (c.kind == "item" and ("keep " .. tostring(c.min or 1)) or "buff") .. (c.on == false and ", off" or ""), c = c.on == false and DIM or nil, tip = { c.name } } end
  return out
end
PR.mail = function()
  local M = ns.Mail; if not (M and M.Hist) then return nil end
  local h = M.Hist(); if type(h) ~= "table" or #h == 0 then return nil end
  local out = { head("Recent mail") }
  for i = 1, math.min(10, #h) do local e = h[i]; out[#out + 1] = { icon = ICO .. (e.d == "in" and "INV_Letter_15" or "INV_Letter_11"), a = (e.d == "in" and "from " or "to ") .. tostring(e.w), b = tostring(e.x), tip = { (e.d == "in" and "from " or "to ") .. tostring(e.w), tostring(e.x) } } end
  return out
end
PR.combat = function()
  local C = ns.Combat; if not (C and C.Lines) then return nil end
  local l = C.Lines(); if type(l) ~= "table" or #l == 0 then return nil end
  local out = { { head = true, a = "Recent fights", b = tostring(#l) } }
  for _, e in ipairs(l) do out[#out + 1] = { icon = ICO .. (tostring(e[1]):find("^|cffff") and "Ability_Creature_Cursed_02" or "Ability_DualWield"), a = tostring(e[1] or ""), b = e[2] and (tostring(e[2]):gsub("%s+low %?", "")) or nil, tip = { (tostring(e[1] or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")), e[2] and tostring(e[2]) or nil } } end
  return out
end
PR.glossary = function()
  local G = ns.Gloss; if not (G and G.List) then return nil end
  local l = G.List(); if type(l) ~= "table" or #l == 0 then return nil end
  local out = {}
  for _, e in ipairs(l) do out[#out + 1] = { a = tostring(e.t), b = tostring(e.d or ""), tip = { tostring(e.t), tostring(e.d or "") } } end
  return out
end
PR.reminders = function()
  local d = AzerothMentor5DB and AzerothMentor5DB.remind
  if type(d) ~= "table" or #d == 0 then return nil end
  local out = { head("Waiting for you") }
  for _, r in ipairs(d) do out[#out + 1] = { a = tostring(r.title or r.id), tip = { tostring(r.title or r.id) } } end
  return out
end
PR.places = function()
  local P = ns.Places; if not (P and P.Nearest and P.KINDS) then return nil end
  local out, zone = {}, nil
  for _, k in ipairs(P.KINDS) do
    local rows, m = P.Nearest(k[1], 1)
    if m and not zone then zone = P.MapName and P.MapName(m) end
    local e = type(rows) == "table" and rows[1]
    if e and e.s then out[#out + 1] = { a = tostring(k[2]), b = tostring(e.s[4]) .. (e.d and ("   " .. math.floor(e.d + .5) .. " yd") or ""), tip = { tostring(k[2]), tostring(e.s[4]) .. (e.s[5] and (", " .. tostring(e.s[5])) or "") }, hint = "Click: lead me there (the arrow).", click = function() P.LeadTo(e.s) end } end
  end
  if #out == 0 then return zone and { head("Near you: " .. zone), { a = "Nothing on the list for this zone. Try a capital city.", dim = true } } or nil end
  table.insert(out, 1, head("Nearest to you" .. (zone and (" in " .. zone) or "")))
  return out
end
PR.addons = function()
  local M = ns.AddonMgr; if not (M and M.Read) then return nil end
  local list = M.Read(); if type(list) ~= "table" or #list == 0 then return nil end
  local on, outd = 0, {}
  for _, e in ipairs(list) do if not e.blizz then if e.on then on = on + 1 end if e.outdated and e.on then outd[#outd + 1] = e.title or e.name end end end
  local pend = M.Pending and M.Pending(list) or 0
  local out = { head(("%d add-ons"):format(#list)), { a = "Switched on", b = tostring(on) }, { a = "Need a reload", b = tostring(pend) }, { a = "Out of date", b = tostring(#outd) } }
  for _, n in ipairs(outd) do out[#out + 1] = { a = tostring(n), b = "out of date", c = "|cffffd24d" } end
  return out
end
PR.autoask = function()
  local A = ns.AutoAsk; if not (A and A.Shown) then return nil end
  local l = A.Shown(); if #l == 0 then return nil end
  local out = {}
  for _, e in ipairs(l) do local on = e.get(); out[#out + 1] = { a = tostring(e.title), b = on and "on" or "off", c = on and GOLD or DIM, tip = { tostring(e.title), on and "On" or "Off" } } end
  return out
end
PR.trainer = function()
  local T = ns.Trainer; if not (T and T.Book and T.Order) then return nil end
  local book = T.Book(); if not book then return nil end
  local lv = tonumber(_G.UnitLevel and _G.UnitLevel("player")) or 1
  local l = T.Order(book, lv, tonumber(_G.GetMoney and _G.GetMoney()) or 0); if type(l) ~= "table" or #l == 0 then return nil end
  local out = { { head = true, a = "At your trainer", b = tostring(#l) } }
  for _, e in ipairs(l) do
    local r = e.r; local ee = r.e or r
    out[#out + 1] = { a = tostring(r.name or ee.name) .. ((r.rank or ee.rank) and ("  " .. tostring(r.rank or ee.rank)) or ""), b = "level " .. tostring(r.level or ee.level or "?"), tag = (not e.afford) and (DIM .. "Save up|r") or (GOLD .. "Ready|r"), icon = ee.icon or spellIcon(ee.id, r.name or ee.name) or (ICO .. "INV_Misc_Book_09"), c = (not e.afford) and DIM or false }
  end
  return out
end
PR.guides = function()
  local G = ns.Guides; if not (G and G.Items) then return nil end
  local ok, it = pcall(G.Items); if not (ok and type(it) == "table" and #it > 0) then return nil end
  local out = {}
  for _, x in ipairs(it) do local tip = { tostring(x.title or "") }; if x.head or x.note then out[#out + 1] = { head = x.head and true or nil, a = x.head or x.note, dim = x.note and true or nil } else for _, l in ipairs(x.body or {}) do tip[#tip + 1] = l end; out[#out + 1] = { a = tostring(x.title or ""), tag = x.tag and x.tag ~= "" and x.tag ~= "Guide notes" and (tostring(x.tag):gsub("%s*Guide notes$", "")) or nil, b = (x.body and x.body[1] and (tostring(x.body[1]):gsub("^|cff%x%x%x%x%x%x([^|]-)%.?|r%s*", function(n) return n == x.title and "" or nil end))) or nil, icon = x.icon, hot = x.here, tip = tip } end end
  return out
end
ns.Mark("UI/PageText")

PT.legacy = function() local L = ns.Legacy; if not (L and L.PageRows) then return nil end; local ok, r = pcall(L.PageRows); return ok and rowsText(r) or nil end
PT.guides = function()
  local G = ns.Guides; if not (G and G.Items) then return nil end
  local ok, it = pcall(G.Items); if not (ok and type(it) == "table" and #it > 0) then return nil end
  local out = {}
  for i = 1, math.min(MAX, #it) do out[#out + 1] = esc(it[i].title or "") .. ((it[i].tag and it[i].tag ~= "") and ("  |cff9a9a9a" .. esc(it[i].tag) .. "|r") or "") end
  if #it > MAX then out[#out + 1] = ("|cff9a9a9a+ %d more in the window|r"):format(#it - MAX) end
  return table.concat(out, "\n")
end

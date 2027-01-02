-- Account items (ported from the 4.6 Inventory.lua): Mentor remembers what each of your characters has in bags, bank and mail, so an item tooltip and a window can say how many you own
-- across the whole account. Bank and mail can only be read while those windows are open, so they show "as of the last visit". Only item ids and counts are stored
-- (AzerothMentor5DB.inv, by character). Advice only: it never moves or sends anything.
-- Differs from 4.6: the window is a list with tabs (what) and two buttons (where / who); bank and mail are read when you open them and once more when you close them,
-- not on every update event; bags are read through the shared bag listener (a burst of changes is one read).
local ns = AzerothMentor5NS
local function P46() local p, o = AzerothMentor5DB.parked46 or {}, _G.MentorNextDB; return setmetatable({}, { __index = function(_, k) if p[k] ~= nil then return p[k] end if type(o) == "table" then return o[k] end end }) end   -- 4.6 data: the parked copy, else the 4.6 file itself (the park has a size cap)
local V = {}
ns.Inv = V
local S, A = ns.Settings, ns.Api

S.Define("account", {
  { key = "tip", default = true, kind = "check", label = "Alt counts", tip = "Show what your other characters own on item tooltips. One short line: \"1 Warlock (bags), 1 Paladin (bank) - total 2\". Hold Shift for the long list. Nothing is shown when the only copy is on the character you are playing.", tab = "Tooltip" },
  { key = "questWhere", default = true, kind = "check", label = "Quest items: where", tip = "A creature that drops a quest item you have none of in your bags says where you already hold one: your bank, mail or another character.", tab = "Tooltips" },
  { key = "track", default = true, kind = "check", label = "Remember bags", tip = "Remember what each character carries. Off: nothing new is written down (what was remembered stays until you forget it in the window).", tab = "Remember" },
  { key = "mailalts", default = true, kind = "check", label = "Mail alts", tip = "At the mailbox, list the items in your bags that Mentor says to keep for another of your characters. Click a character to address a letter and attach them. You press Send yourself." },
  { key = "mailwarn", default = 3, kind = "choice", label = "Mail warning", tip = "Warn at login when letters holding items or coin are this many days from running out, on any character. Mentor learns a character's mail when you open its mailbox. Off: no warning.", choices = { { 0, "Off" }, { 1, "1" }, { 3, "3" }, { 7, "7" } } },
})
local function store() AzerothMentor5DB.inv = type(AzerothMentor5DB.inv) == "table" and AzerothMentor5DB.inv or {}; return AzerothMentor5DB.inv end
local function num(v) return type(v) == "number" and not A.IsSecret(v) end
local function now() return _G.time and _G.time() or 0 end
local function myGuid() local g = A.Safe(_G.UnitGUID, "player"); if type(g) == "string" and not A.IsSecret(g) then return g end end
local function tracking() return ns.Modules.IsOn("account") and S.Get("account", "track") == true end

-- ---------- reading ----------
local function slots(bag)
  local c = _G.C_Container
  local n = (c and c.GetContainerNumSlots and A.Safe(c.GetContainerNumSlots, bag)) or (_G.GetContainerNumSlots and A.Safe(_G.GetContainerNumSlots, bag))
  return num(n) and n or 0
end
local function slotItem(bag, slot)
  local c = _G.C_Container
  if c and c.GetContainerItemInfo then
    local info = A.Safe(c.GetContainerItemInfo, bag, slot)
    if type(info) == "table" and num(info.itemID) then return info.itemID, num(info.stackCount) and info.stackCount or 1, info.isBound == true end
    return nil
  end
  if _G.GetContainerItemInfo then
    local _, cnt, _, _, _, _, link, _, _, _, bnd = A.Safe(_G.GetContainerItemInfo, bag, slot)
    local id = type(link) == "string" and not A.IsSecret(link) and tonumber(link:match("item:(%d+)"))
    if id then return id, num(cnt) and cnt or 1, bnd == true end
  end
end
local function bagIDs() local out, top = {}, tonumber(_G.NUM_TOTAL_EQUIPPED_BAG_SLOTS) or tonumber(_G.NUM_BAG_SLOTS) or 4; for b = 0, top do out[#out + 1] = b end return out end
local function bankIDs()
  local E0 = _G.Enum and _G.Enum.BagIndex; local key = E0 and E0.Keyring; local main = E0 and E0.Characterbanktab or tonumber(_G.BANK_CONTAINER) or -1      -- 5.0.845: -1 is the keyring in this game, not the bank
  local out = {}; if main ~= key then out[1] = main end
  local first, n = (tonumber(_G.NUM_TOTAL_EQUIPPED_BAG_SLOTS) or tonumber(_G.NUM_BAG_SLOTS) or 4) + 1, tonumber(_G.NUM_BANKBAGSLOTS) or 7
  for b = first, first + n - 1 do out[#out + 1] = b end
  local E = _G.Enum and _G.Enum.BagIndex
  if E then
    if E.Reagentbank then out[#out + 1] = E.Reagentbank end
    for i = 1, 6 do local t = E["CharacterBankTab_" .. i]; if t then out[#out + 1] = t end end
  end
  return out
end
local function instant(id) local f = ns.Api.Old.GetItemInfoInstant or (_G.C_Item and _G.C_Item.GetItemInfoInstant); if not f then return end return A.Safe(f, id) end
-- wearable gear (weapons and armor) that is not soulbound: that could be handed to another character
local function movableGear(id)
  local _, _, _, loc, _, classID = instant(id)
  return (classID == 2 or classID == 4) and type(loc) == "string" and loc ~= "" and loc ~= "INVTYPE_BAG" and loc ~= "INVTYPE_TABARD" and loc ~= "INVTYPE_BODY"
end
local function isBagItem(id) local _, _, _, loc, _, cid, sid = instant(id); return loc == "INVTYPE_BAG" and cid == 1 and (sid == 0 or sid == nil) end
local function readBags(ids, gear, spare, where)
  local t = {}
  for _, bag in ipairs(ids) do
    for s = 1, slots(bag) do
      local id, cnt, bound = slotItem(bag, s)
      if id then
        t[id] = (t[id] or 0) + cnt
        if gear and not bound and movableGear(id) then local n = 0; for _ in pairs(gear) do n = n + 1 end; if n < 150 then gear[id] = true end end
        if spare and not bound and isBagItem(id) then spare[id] = where end   -- a spare bag in storage can be handed to another character
      end
    end
  end
  return t
end
local function readMail()
  local t = {}
  if not (_G.GetInboxNumItems and _G.GetInboxItemLink) then return t end
  local n = A.Safe(_G.GetInboxNumItems)
  if not num(n) then return t end
  local per = tonumber(_G.ATTACHMENTS_MAX_RECEIVE) or 16
  for i = 1, math.min(n, 100) do
    for j = 1, per do
      local link = A.Safe(_G.GetInboxItemLink, i, j)
      if type(link) == "string" and not A.IsSecret(link) then
        local id = tonumber(link:match("item:(%d+)"))
        if id then
          local cnt = 1
          if _G.GetInboxItem then
            local _, b, c, d = A.Safe(_G.GetInboxItem, i, j)
            if b == id and num(d) then cnt = d elseif num(c) and b ~= id then cnt = c elseif num(b) and b ~= id then cnt = b end   -- retail: name, id, icon, count. Classic: name, icon, count
          end
          t[id] = (t[id] or 0) + math.max(1, cnt)
        end
      end
    end
  end
  return t
end

local function rec()
  local g = myGuid(); if not g then return nil end
  local s = store()
  local r = s[g] or { seen = {} }; s[g] = r
  r.seen = r.seen or {}
  local P = ns.State.Player()
  if P.name then r.name = P.name end
  if type(P.classKey) == "string" then r.class = P.classKey:upper() end
  if num(P.level) then r.level = P.level end
  local fg = A.Safe(_G.UnitFactionGroup, "player"); if type(fg) == "string" and not A.IsSecret(fg) then r.faction = fg end
  return r
end
local function mergeSpare(r, spare, where)
  r.spare = r.spare or {}
  for id, w in pairs(r.spare) do if w == where then r.spare[id] = nil end end
  for id, w in pairs(spare) do r.spare[id] = w end
end
function V.ScanBags()
  if not tracking() then return end
  local r = rec(); if not r then return end
  local gear, spare = {}, {}
  r.bags = readBags(bagIDs(), gear, spare, "bags"); r.seen.bags = now()
  r.gear = r.gear or {}; r.gear.bags = gear
  mergeSpare(r, spare, "bags")
end
V.bankOpen, V.mailOpen = false, false
function V.ScanBank()
  if not tracking() or not V.bankOpen then return end
  local r = rec(); if not r then return end
  local gear, spare = {}, {}
  local t = readBags(bankIDs(), gear, spare, "bank")
  if next(t) == nil and r.bank and next(r.bank) ~= nil then return end   -- a bank that read as empty because it was not ready yet must not wipe what we knew
  r.bank = t; r.seen.bank = now()
  r.gear = r.gear or {}; r.gear.bank = gear
  mergeSpare(r, spare, "bank")
end
function V.ScanMail()
  if not tracking() or not V.mailOpen then return end
  local r = rec(); if not r then return end
  r.mail = readMail(); r.seen.mail = now()
  r.gear = r.gear or {}; local mg = {}
  for id in pairs(r.mail) do if movableGear(id) then mg[id] = true end end
  r.gear.mail = mg
end

-- ---------- asking ----------
-- total across the account, and a list per character: { guid, name, class, level, bags, bank, mail, total, me }
function V.Count(id)
  if not num(id) then return 0, {} end
  local me = myGuid()
  local list, total = {}, 0
  for g, r in pairs(store()) do
    local b, k, m = r.bags and r.bags[id] or 0, r.bank and r.bank[id] or 0, r.mail and r.mail[id] or 0
    local t = b + k + m
    if t > 0 then
      list[#list + 1] = { guid = g, name = r.name or "?", class = r.class, faction = r.faction, level = r.level, bags = b, bank = k, mail = m, total = t, me = (g == me), seen = r.seen }
      total = total + t
    end
  end
  table.sort(list, function(a, c) if a.me ~= c.me then return a.me end if a.total ~= c.total then return a.total > c.total end return a.name < c.name end)
  return total, list
end
-- spare bags (not bound) sitting in another character's bank or mail: { { who, id, where } } (feeds Best for you)
function V.SpareBags()
  local out, me = {}, myGuid()
  for g, r in pairs(store()) do
    if g ~= me and type(r.spare) == "table" then for id, w in pairs(r.spare) do if w ~= "bags" then out[#out + 1] = { who = r.name or "?", id = id, where = w } end end end
  end
  return out
end
local function ago(t)
  if not num(t) or t <= 0 then return "not seen yet" end
  local d = math.floor((now() - t) / 86400)
  if d <= 0 then return "today" elseif d == 1 then return "yesterday" end
  return d .. " days ago"
end
local function classBits(token)
  if type(token) ~= "string" then return nil, nil end
  local nm = _G.LOCALIZED_CLASS_NAMES_MALE and _G.LOCALIZED_CLASS_NAMES_MALE[token]
  if type(nm) ~= "string" or nm == "" then nm = token:sub(1, 1) .. token:sub(2):lower() end
  local c = _G.RAID_CLASS_COLORS and _G.RAID_CLASS_COLORS[token]
  local hex = (type(c) == "table" and c.colorStr) or (type(c) == "table" and type(c.r) == "number" and ("ff%02x%02x%02x"):format(math.floor(c.r * 255 + .5), math.floor(c.g * 255 + .5), math.floor(c.b * 255 + .5))) or nil
  return nm, hex
end
local function charLabel(e)
  local nm, hex = classBits(e.class)
  local name = e.name .. (e.level and (" " .. e.level) or "")
  name = name .. (nm and (" (" .. nm .. ")") or "")
  return hex and ("|c" .. hex .. name .. "|r") or name
end
local function parts(e)
  local p = {}
  if e.bags > 0 then p[#p + 1] = e.bags .. " in bags" end
  if e.bank > 0 then p[#p + 1] = e.bank .. " in bank" end
  if e.mail > 0 then p[#p + 1] = e.mail .. " in mail" end
  return table.concat(p, ", ")
end
local function placeText(e)
  local p = {}
  if e.bags > 0 then p[#p + 1] = (e.bags > 1 and (e.bags .. " ") or "") .. "bags" end
  if e.bank > 0 then p[#p + 1] = (e.bank > 1 and (e.bank .. " ") or "") .. "bank" end
  if e.mail > 0 then p[#p + 1] = (e.mail > 1 and (e.mail .. " ") or "") .. "mail" end
  return table.concat(p, ", ")
end
-- tooltip lines: default ONE slim line; Shift gives the long list. Returns { text, r, g, b } lines
function V.TipLines(id, more)
  local total, list = V.Count(id)
  if total <= 0 then return {} end
  if not more and total == 1 and list[1] and list[1].me then return {} end
  local out = {}
  if not more then
    local seenCls = {}
    for _, e in ipairs(list) do local c = e.class or e.name; seenCls[c] = (seenCls[c] or 0) + 1 end
    local bits = {}
    for i, e in ipairs(list) do
      if i > 4 then bits[#bits + 1] = ("+%d more"):format(#list - 4); break end
      local nm, hex = classBits(e.class)
      local label = (nm and seenCls[e.class or e.name] == 1) and nm or e.name
      if hex then label = "|c" .. hex .. label .. "|r" end
      bits[#bits + 1] = ("%d %s (%s)"):format(e.total, label, placeText(e))
    end
    out[1] = { table.concat(bits, ", ") .. (#list > 1 and (" - total " .. total) or ""), .85, .85, .85 }
    return out
  end
  for _, e in ipairs(list) do
    local stale = (e.bank > 0 and (" (bank " .. ago(e.seen and e.seen.bank) .. ")") or "") .. (e.mail > 0 and (" (mail " .. ago(e.seen and e.seen.mail) .. ")") or "")
    out[#out + 1] = { ("%s: %s%s"):format(charLabel(e), parts(e), e.me and "" or stale), .85, .85, .85 }
  end
  local mine; for _, e in ipairs(list) do if e.me then mine = e end end
  if mine and (mine.bank > 0 or mine.mail > 0) then out[#out + 1] = { "Bank and mail are only read when you open them, so they can be out of date until your next visit.", .6, .6, .65 } end
  return out
end
-- another addon already lists per-character or bank counts on this tooltip: do not repeat it
local function otherShows(tt)
  if not tt then return false end
  do      -- 5.0.815: some write the numbers at the right ("Inventory ... Total: 6", a character ... "Bags: 6"). Only the left half was read, so Mentor said it again below
    local name = (tt.GetName and tt:GetName()) or "GameTooltip"
    for i = 2, math.min(tt:NumLines() or 0, 30) do
      local R = _G[name .. "TextRight" .. i]; local s = R and R:GetText()
      if type(s) == "string" and not A.IsSecret(s) then local lw = s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):lower(); if lw:find("^%s*total:?%s*%d") or lw:find("^%s*bags:?%s*%d") or lw:find("^%s*bank:?%s*%d") or lw:find("^%s*mail:?%s*%d") then return true end end
    end
  end
  if not tt then return false end      -- a live preview has no tooltip
  local name = (tt.GetName and tt:GetName()) or "GameTooltip"
  for i = 2, math.min(tt:NumLines() or 0, 30) do
    local fs = _G[name .. "TextLeft" .. i]; local s = fs and fs:GetText()
    if type(s) == "string" and not A.IsSecret(s) then
      local lw = s:lower()
      if (lw:find("bank") or lw:find("bags")) and lw:find("%d") and not lw:find("slots?") and not lw:find("bag of") and not lw:find("%-slot") and not lw:find("mentor") then return true end
      if lw:find("^total:") or lw:find("^owned:") or lw:find("^you own") or lw:find("warband") then return true end
    end
  end
  return false
end
ns.Tips.Add("item", "account", function(tt, data, out)
  if not (ns.Modules.IsOn("account") and S.Get("account", "tip")) then return end
  local link = data and (data.link or data.hyperlink)
  local id = tonumber(tostring(link or ""):match("item:(%d+)")); if not id then return end
  if otherShows(tt) then return end
  if tt and ns.Tips.Shows("soulbound", tt) and not (_G.IsShiftKeyDown and _G.IsShiftKeyDown()) then return end      -- a soulbound item (Hearthstone ...) cannot move between characters: who else has one is no use. Shift still lists them
  -- 5.0.815 one Inventory section: the total, then a row per character (bags, bank, mail at the right). Shift: every character and how old the bank and mail numbers are
  local more = _G.IsShiftKeyDown and _G.IsShiftKeyDown(); local total, list = V.Count(id)
  if total <= 0 or (not more and total == 1 and list[1] and list[1].me) then return end
  out[#out + 1] = { left = "Inventory", right = "Total: " .. total, r = 1, g = .82, b = .3, inv = 1 }
  for i, e in ipairs(list) do
    if i > (more and 12 or 4) then out[#out + 1] = { left = ("  +%d more"):format(#list - i + 1), r = .6, g = .62, b = .68, inv = 2 + i / 100 }; break end
    local cn, hx = classBits(e.class); local p = {}; local nm = e.name or "?"; if cn and not nm:find(cn, 1, true) then nm = nm .. " " .. cn end      -- several characters can share a first name
    if e.bags > 0 then p[#p + 1] = "Bags: " .. e.bags end
    if e.bank > 0 then p[#p + 1] = "Bank: " .. e.bank .. (more and (" (" .. ago(e.seen and e.seen.bank) .. ")") or "") end
    if e.mail > 0 then p[#p + 1] = "Mail: " .. e.mail .. (more and (" (" .. ago(e.seen and e.seen.mail) .. ")") or "") end
    out[#out + 1] = { left = ("  |c%s%s|r%s"):format(hx or "ffe8eaf0", nm, e.me and " (you)" or ""), right = table.concat(p, "  "), r = .85, g = .87, b = .92, inv = 2 + i / 100 }
  end
end)

-- 5.0.504: a creature tooltip lists the quest items it drops (the game's own "9/10 Turtle Meat" lines); when none are in your bags, say where you hold one (bank, mail, another character)
local function idByName(name)
  local lname = name:lower()
  for _, r in pairs(store()) do
    for _, loc in ipairs({ "bags", "bank", "mail" }) do
      for id in pairs(r[loc] or {}) do local info = A.ItemInfo(id); if info and type(info.name) == "string" and info.name:lower() == lname then return id end end
    end
  end
end
ns.Tips.Add("unit", "questwhere", function(tt, data, out)
  if not tt or not (ns.Modules.IsOn("account") and S.Get("account", "questWhere") ~= false) then return end      -- it reads the tooltip's own lines: nothing to do in a live preview
  local name = (tt.GetName and tt:GetName()) or "GameTooltip"
  local done = {}
  for i = 2, math.min(tt:NumLines() or 0, 30) do
    local fs = _G[name .. "TextLeft" .. i]; local s = fs and fs:GetText()
    if type(s) == "string" and not A.IsSecret(s) then
      local plain = s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
      local n, m, item = plain:match("^%s*(%d+)/(%d+)%s+(.-)%s*%[?%d*%%?%]?%s*$")
      if item and not done[item] then
        item = item:gsub("%s*%[%d+%%%]%s*$", "")
        done[item] = true
        local id = idByName(item)
        if id and (A.ItemCount(id) or 0) == 0 then
          local _, list = V.Count(id)
          for _, e in ipairs(list or {}) do
            if not e.me or e.bank > 0 or e.mail > 0 then ns.Tips.Line(out, ("%s: %s"):format(item, (e.me and "you hold " or (e.name .. " holds ")) .. e.total .. " (" .. placeText(e) .. ")"), nil, .85, .85, .5) end
          end
        end
      end
    end
  end
end, 62)
ns.Tips.Want("unit", "account")
-- ---------- the window ----------
local CATS = { { "all", "Everything" }, { "reagents", "Materials" }, { "gear", "Gear" }, { "use", "Consumables" }, { "quest", "Other" } }
local WHERE = { { "all", "Everywhere" }, { "bags", "Bags only" }, { "bank", "Bank only" }, { "mail", "Mail only" } }
local pick = { where = 1, who = 1 }
local function catOf(classID)
  if classID == 7 or classID == 5 or classID == 3 then return "reagents" end
  if classID == 2 or classID == 4 then return "gear" end
  if classID == 0 then return "use" end
  return "quest"
end
local win
local function chars() local l = {}; for g, r in pairs(store()) do l[#l + 1] = { g = g, name = (r.name or "?") .. (r.level and (" " .. r.level) or "") } end table.sort(l, function(a, b) return a.name < b.name end) return l end
function V.Rows(cat)
  local s = store()
  local list = chars()
  local who = pick.who > 1 and list[pick.who - 1] or nil
  if pick.who > 1 and not who then pick.who = 1 end
  local where = WHERE[pick.where][1]
  local sum = {}
  for g, r in pairs(s) do
    if not who or who.g == g then
      for _, loc in ipairs({ "bags", "bank", "mail" }) do
        if where == "all" or where == loc then for id, cnt in pairs(r[loc] or {}) do sum[id] = (sum[id] or 0) + cnt end end
      end
    end
  end
  local rows, pending = {}, false
  for id, cnt in pairs(sum) do
    local _, _, _, _, icon, classID = instant(id)
    local gi = (_G.C_Item and _G.C_Item.GetItemInfo) or ns.Api.Old.GetItemInfo      -- Forever has no global GetItemInfo: the names stayed "item 2589"
    local name = A.Str(A.Safe(_G.C_Item and _G.C_Item.GetItemNameByID or gi, id))
    if not name and gi then name = A.Str(A.Safe(gi, id)) end
    if not name then local sd = ns.Seed and ns.Seed.items and ns.Seed.items[id]; name = sd and sd.n or nil; if name then pending = pending end end   -- collected names: shown while the game still loads it
    if not name then pending = true; if _G.C_Item and _G.C_Item.RequestLoadItemDataByID then pcall(_G.C_Item.RequestLoadItemDataByID, id) end end
    if cat == "all" or catOf(classID) == cat then rows[#rows + 1] = { id = id, n = cnt, name = name or ("item " .. id), icon = icon } end
  end
  table.sort(rows, function(a, b) if a.n ~= b.n then return a.n > b.n end return a.name < b.name end)
  local out = {}
  if next(s) == nil then return { { a = "Nothing remembered yet. Open your bags, and visit your bank and mailbox, on each character.", head = true } }, false end
  for i = 1, math.min(#rows, 300) do
    local r = rows[i]
    local total, l = V.Count(r.id)
    local tip = {}
    for _, e in ipairs(l) do tip[#tip + 1] = charLabel(e) .. ": " .. parts(e) end
    out[#out + 1] = { a = r.name, b = "x" .. r.n .. ((not who) and total ~= r.n and (" of " .. total) or ""), icon = r.icon, tip = table.concat(tip, "\n"), link = "item:" .. r.id }
  end
  if #rows > 300 then out[#out + 1] = { a = "Showing the 300 biggest stacks. Use a tab or a button to narrow it down.", head = true } end
  return out, pending
end
function V.Paint()
  if not win then return end
  local list, pending = V.Rows(win.tab or "all")
  local who = chars()[pick.who - 1]
  -- 5.0.780: a banner: how many kinds of item are listed, on how many characters, and where
  do
    local n = 0; for _, e in ipairs(list) do if not e.head and not e.empty then n = n + 1 end end
    ns.LineWin.Banner(win, { icon = "Interface\\Icons\\INV_Misc_Bag_08", a = n .. (n == 1 and " item" or " items"), b = (who and who.name or "All characters") .. ", " .. tostring(WHERE[pick.where][2]):lower(),
      chips = { { "Characters", tostring(#chars()), { .45, .8, 1 }, { "Characters", "Characters whose bags, bank and mail Mentor has read." } },
        { "Where", tostring(WHERE[pick.where][2]), { .6, .9, .5 }, { "Where", "Which places are counted. Change it with the button below." } } }, tint = { .78, .6, 1 } })
  end
  win:Set(list, 0)
  win.footBtns[1]:SetLabel("Where: " .. WHERE[pick.where][2]); win.footBtns[2]:SetLabel("Who: " .. (who and who.name or "All characters"))
  if pending and not win.retry then win.retry = true; ns.Sched.After(1.5, function() win.retry = nil; if win:IsShown() then V.Paint() end end) end
end
function V.Open()
  if not ns.Modules.IsOn("account") then return end
  if not win then
    local tabs = {}; for i, c in ipairs(CATS) do tabs[i] = { c[1], c[2] } end
    win = ns.LineWin.New({ key = "account", title = "Account items", w = 560, rows = 15, aw = 380, headH = 100, empty = "Nothing matches.", tabs = tabs, onTab = function(k) win.tab = k; V.Paint() end,
      foot = { { "Where: Everywhere", function() pick.where = pick.where % #WHERE + 1; V.Paint() end }, { "Who: All characters", function() pick.who = pick.who % (#chars() + 1) + 1; if pick.who > #chars() + 1 then pick.who = 1 end V.Paint() end },
        { "Forget all", function() AzerothMentor5DB.inv = {}; pick.who = 1; V.Paint() end } } })
    win:HookScript("OnShow", V.Paint)
  end
  win:Show(); win:Raise(); V.Paint()
end

-- ---------- when to read ----------
local function hookFrame(name, field)
  local f = _G[name]
  if f and not f[field] and f.HookScript then
    f[field] = true
    f:HookScript("OnHide", function() if name == "BankFrame" then V.ScanBank(); V.bankOpen = false else V.ScanMail(); V.mailOpen = false end end)
  end
end
ns.Ev.On("BANKFRAME_OPENED", "account", function()
  V.bankOpen = true; hookFrame("BankFrame", "amHooked"); ns.Sched.After(1, V.ScanBank)
end)
ns.Ev.On("MAIL_SHOW", "account", function()
  V.mailOpen = true; hookFrame("MailFrame", "amHooked"); ns.Sched.After(1.5, V.ScanMail); ns.Sched.After(6, V.ScanMail)
end)
ns.Ev.On("MAIL_CLOSED", "account", function() V.ScanMail(); V.mailOpen = false end)
ns.Ev.On("BANKFRAME_CLOSED", "account", function() V.ScanBank(); V.bankOpen = false end)
ns.State.OnChange("bags", "account", function() ns.Ev.Coalesce("accountbags", 3, V.ScanBags) end)
-- once: what 4.6 remembered (the settings migration parks db.inv and db.invCfg; the format is the same). The parked copy has a size cap, so a very big list can be cut short.
function V.Import()
  local m = AzerothMentor5DB.m
  if m.accountImported then return end
  m.accountImported = true
  local P = P46()
  if type(P.invCfg) == "table" then
    if type(P.invCfg.tip) == "boolean" then S.Set("account", "tip", P.invCfg.tip) end
    if type(P.invCfg.track) == "boolean" then S.Set("account", "track", P.invCfg.track) end
  end
  if type(P.inv) == "table" then
    local s = store()
    for g, r in pairs(P.inv) do if type(g) == "string" and type(r) == "table" and s[g] == nil then s[g] = r end end
  end
end
ns.Ev.Login("account", function() ns.Sched.After(6, function() pcall(V.Import) end); ns.Sched.After(7, V.ScanBags) end)

function V.Report()
  local s, n, nb, nk, nm = store(), 0, 0, 0, 0
  local L = { "Account items check", ("Module on: %s. Remembering: %s. Tooltip line: %s"):format(tostring(ns.Modules.IsOn("account")), tostring(S.Get("account", "track")), tostring(S.Get("account", "tip"))) }
  for g, r in pairs(s) do
    n = n + 1; local a, b, c = 0, 0, 0
    for _ in pairs(r.bags or {}) do a = a + 1 end; for _ in pairs(r.bank or {}) do b = b + 1 end; for _ in pairs(r.mail or {}) do c = c + 1 end
    L[#L + 1] = ("%s%s: %d kinds in bags (%s), %d in bank (%s), %d in mail (%s)"):format(r.name or "?", g == myGuid() and " (this one)" or "", a, ago(r.seen and r.seen.bags), b, ago(r.seen and r.seen.bank), c, ago(r.seen and r.seen.mail))
  end
  if n == 0 then L[#L + 1] = "Nothing remembered yet." end
  L[#L + 1] = ("Bank open now: %s. Mail open now: %s. Spare bags in other characters' bank or mail: %d"):format(tostring(V.bankOpen), tostring(V.mailOpen), #V.SpareBags())
  L[#L + 1] = "Not verified in game: the bank scan (tabs, reagent bank) and the mail attachment counts on Forever."
  return table.concat(L, "\n")
end
function V.Preview()
  ns.Preview.Show("account", "Account items preview", function(p)
    p:Box(0, 0, 340, 64, .09, .09, .12, .96); p:Text(8, 6, "Linen Cloth", 1, 1, 1); p:Text(8, 24, "|cffc79c6e12 Warrior|r (bank), |cff69ccf06 Mage|r (bags) - total 18", .85, .85, .85, 326); p:Text(8, 42, "Hold Shift for the long list", .6, .6, .65)
  end)
end

-- ================= Wanted: ask your other characters for an item, and what their profession guides need =================
-- Alt-click an item anywhere (a recipe's material, a link in chat, a quest reward) to remember it for the character you are on. Log in on a character that has it, or can make it, and a card says what to send,
-- to whom, and where it lies (bags, bank, mail). A letter you send to that character with the item counts it off by itself. Nothing is sent for you.
-- The guides of your other characters (their saved skill, the same levelling guide the Planner uses) say which materials they need up to the next trainer: that goes on the item's tooltip and keeps it off the sell list.
local N = {}
ns.Wanted = N
local function gw(k) return S.Get("wanted", k) end
local function won() return ns.Modules.IsOn("wanted") end
local function list() AzerothMentor5DB.wanted = AzerothMentor5DB.wanted or {}; return AzerothMentor5DB.wanted end
local function fullName(g)      -- the name a letter needs: first and last name
  local L = AzerothMentor5DB.wantNames or {}; AzerothMentor5DB.wantNames = L
  if g == myGuid() then local n = type(_G.GetUnitName) == "function" and A.Str(A.Safe(_G.GetUnitName, "player", true)); if n and n ~= "" then L[g] = n end end
  return L[g]
end
local function who(g)
  local r = store()[g] or {}; local nm, hex = classBits(r.class); local n = fullName(g) or r.name or "?"
  if nm and not n:find(nm, 1, true) then n = n .. " (" .. nm .. ")" end
  return hex and ("|c" .. hex .. n .. "|r") or n
end
N.Who = who
local function hold(g, id) local r = store()[g]; if not r then return 0, 0, 0 end return r.bags and r.bags[id] or 0, r.bank and r.bank[id] or 0, r.mail and r.mail[id] or 0 end
local function inAll(g, id) local a, b, c = hold(g, id); return a + b + c end
local function places(g, id) local a, b, c = hold(g, id); local p = {}; if a > 0 then p[#p + 1] = a .. " in bags" end if b > 0 then p[#p + 1] = b .. " in bank" end if c > 0 then p[#p + 1] = c .. " in mail" end return table.concat(p, ", ") end
local function canMake(g, id) for prof, m in pairs((AzerothMentor5DB.canMake or {})[g] or {}) do if m[id] then return prof end end end
function N.Find(id, g) for i, e in ipairs(list()) do if e.id == id and e.g == g then return e, i end end end
function N.Add(link, n)
  local id = tonumber(link) or tonumber(tostring(link or ""):match("item:(%d+)")); local me = myGuid(); if not (id and me) then return nil end
  local info = A.ItemInfo(id); local e = N.Find(id, me)
  if e then e.n = e.n + (n or 1) else
    V.ScanBags()
    e = { id = id, n = n or 1, g = me, name = info and info.name, icon = info and info.icon, had = inAll(me, id), sent = 0, t = now() }; table.insert(list(), 1, e)
  end
  fullName(me)
  if ns.Say then ns.Say(("Wanted: %dx %s. Your other characters will be told."):format(e.n, e.name or ("item " .. id))) end
  N.Paint(); N.Card(); return e
end
function N.Remove(e) for i, x in ipairs(list()) do if x == e then table.remove(list(), i) break end end N.Paint(); N.Card() end
-- it came in: counted from what this character holds now against the day you asked. The line goes away by itself.
local function arrived()
  local me = myGuid(); local out = {}
  for i = #list(), 1, -1 do local e = list()[i]
    if e.g == me then
      local have = inAll(me, e.id)
      if have >= (e.had or 0) + e.n then out[#out + 1] = e; table.remove(list(), i) elseif have < (e.had or 0) then e.had = have end
    end
  end
  return out
end
-- what this character can do for the others: { e, have, left, prof }
function N.Jobs()
  local me, out = myGuid(), {}
  for _, e in ipairs(list()) do
    local left = e.n - (e.sent or 0)
    if e.g ~= me and left > 0 then
      local have = me and inAll(me, e.id) or 0; local prof = me and canMake(me, e.id)
      if have > 0 or prof then out[#out + 1] = { e = e, have = have, left = left, prof = prof } end
    end
  end
  return out
end
local function jobText(j)
  local nm = j.e.name or ("item " .. j.e.id)
  if j.have > 0 then return ("Send %d %s to %s: %s"):format(math.min(j.have, j.left), nm, who(j.e.g), places(myGuid(), j.e.id)) .. ((j.have < j.left and j.prof) and (", make " .. (j.left - j.have) .. " more") or "") end
  return ("Make %d %s for %s: %s"):format(j.left, nm, who(j.e.g), j.prof)
end
function N.Card(force)
  if not won() or (gw("card") == false and not force) then ns.Dock.Remove("wanted"); return end
  local rows = {}
  for _, e in ipairs(N.got or {}) do rows[#rows + 1] = { type = "got", text = "|cff60d060Arrived:|r " .. (e.name or ("item " .. e.id)) } end
  for i, j in ipairs(N.Jobs()) do if i > 8 then rows[#rows + 1] = { type = "send", text = "and more in the Wanted window" } break end rows[#rows + 1] = { type = "send", text = jobText(j), link = "item:" .. j.e.id } end
  if #rows == 0 then if force then rows[1] = { type = "send", text = "Nothing to send from this character." } else ns.Dock.Remove("wanted"); return end end
  ns.Dock.Show("wanted", { force = force, title = "Wanted", icon = "Interface\\Icons\\INV_Letter_15", w = 340, rows = rows, buttons = { { "List", function() N.Open() end } },
    tip = "What your other characters asked for and this one has or can make. Send it with a letter and the line goes away by itself. Right-click to snooze.",
    lineTypes = { { key = "send", label = "Send" }, { key = "got", label = "Arrived" } } })
end
function N.Look() if not won() then return end fullName(myGuid() or ""); for _, e in ipairs(list()) do if not e.name then local i = A.ItemInfo(e.id); if i then e.name, e.icon = i.name, i.icon end end end
  local got = arrived(); if #got > 0 then N.got = got end N.Card(); N.Paint() end

-- the window: everything asked for, by every character
local nwin
function N.Paint()
  if not (nwin and nwin:IsShown()) then return end
  local rows, me = {}, myGuid()
  for _, e in ipairs(list()) do
    local mine = e.g == me; local bits = {}
    for g in pairs(store()) do if g ~= e.g then local w = places(g, e.id); if w ~= "" then bits[#bits + 1] = who(g) .. ": " .. w end local p = canMake(g, e.id); if p then bits[#bits + 1] = who(g) .. " can make it (" .. p .. ")" end end end
    local tipT = { e.name or ("item " .. e.id), "For " .. who(e.g) .. ((e.sent or 0) > 0 and (", " .. e.sent .. " sent") or "") }
    for _, b in ipairs(bits) do tipT[#tipT + 1] = b end
    if #bits == 0 then tipT[#tipT + 1] = "None of your characters is known to have it." end
    tipT[#tipT + 1] = "Click: one more. Shift-click: ten more. Right-click: one less (the last one removes it)."
    rows[#rows + 1] = { icon = e.icon or "Interface\\Icons\\INV_Misc_QuestionMark", a = (e.name or ("item " .. e.id)) .. "  |cffffd24dx" .. e.n .. "|r", b = (mine and "for you" or ("for " .. who(e.g))) .. (#bits > 0 and "  |cff60d060found|r" or ""), tip = tipT,
      click = function() e.n = e.n + ((_G.IsShiftKeyDown and _G.IsShiftKeyDown()) and 10 or 1); N.Paint(); N.Card() end,
      rclick = function() e.n = e.n - ((_G.IsShiftKeyDown and _G.IsShiftKeyDown()) and 10 or 1); if e.n < 1 then N.Remove(e) else N.Paint(); N.Card() end end }
  end
  nwin:Set(rows)
end
function N.Open()
  if not nwin then
    nwin = ns.LineWin.New({ key = "wantedwin", title = "Wanted", w = 440, rows = 14, grow = 4, aw = 220, fit = true, compact = true, minW = 340, empty = "Nothing asked for yet. Alt-click an item (a recipe's material, a chat link) to ask your other characters for it.",
      foot = { { "Clear", function() for i = #list(), 1, -1 do if list()[i].g == myGuid() then table.remove(list(), i) end end N.Paint(); N.Card() end } } })
    if nwin.footBtns and nwin.footBtns[1] then ns.Window.Tip(nwin.footBtns[1], "Clear", "Removes everything this character asked for.") end
  end
  nwin:Show(); nwin:Raise(); N.Paint()
end

-- ---------- what the guides of your other characters need ----------
local KEYOF = { Alchemy = "ALCHEMY", Blacksmithing = "BLACKSMITHING", Cooking = "COOKING", Enchanting = "ENCHANTING", Engineering = "ENGINEERING", ["First Aid"] = "FIRSTAID", Leatherworking = "LEATHERWORKING", Tailoring = "TAILORING" }
local needs, needsAt, byName
local function build()
  needs, byName, needsAt = {}, {}, A.Now()
  if not (ns.Professions and ns.Professions.Available and ns.Professions.Available() and ns.ProfData) then needs = nil; return end
  local me, P, CL = myGuid(), ns.Professions, ns.ProfRoute and ns.ProfRoute.CLOTH or {}
  for g, r in pairs(AzerothMentor5DB.altsv or {}) do
    if g ~= me and type(r) == "table" and store()[g] then
      for _, x in ipairs(type(r.profs) == "table" and r.profs or {}) do
        local key = KEYOF[x.n]; local D = key and (ns.ProfData[key] or ns.ProfData[key:lower()] or ns.ProfData[x.n])
        local skill, started = tonumber(x.r) or 0, false
        for _, st in ipairs(D and D.steps or {}) do
          if st.train then if started and skill < (tonumber(st.at) or 0) then break end
          elseif st.t > skill then
            started = true; local crafts = P.Remaining(st, skill)
            for _, re in ipairs(st.re or {}) do
              local nm, id, cnt = re[1], tonumber(re[3]), re[2] * crafts; local b = P.Bolt(nm); if b then nm, id, cnt = b[2], tonumber(CL[b[2]]), cnt * b[3] end
              local k = id or nm; local l = needs[k]; if not l then l = {}; needs[k] = l; if id then byName[nm] = l end end
              local hit; for _, y in ipairs(l) do if y.g == g and y.prof == x.n then hit = y end end
              if hit then hit.n = hit.n + cnt else l[#l + 1] = { g = g, prof = x.n, n = cnt, skill = skill } end
            end
          end
        end
      end
    end
  end
end
-- { { g, prof, n = needed, have, lack }, ... } for an item, most missing first; empty when no other character's guide asks for it
function N.Needs(id, name)
  if not won() or gw("guides") == false then return {} end
  if not needs or A.Now() - (needsAt or 0) > 300 then build() end
  local out = {}
  for _, y in ipairs(needs and (needs[tonumber(id) or -1] or (name and (byName[name] or needs[name]))) or {}) do
    local have = inAll(y.g, tonumber(id) or -1); if have < y.n then out[#out + 1] = { g = y.g, prof = y.prof, n = y.n, have = have, lack = y.n - have } end
  end
  table.sort(out, function(a, b) return a.lack > b.lack end)
  return out
end
-- one line for the verdict: who should get it, or nil
function N.Reason(id, name)
  if not won() then return nil end
  for _, e in ipairs(list()) do if e.id == id and e.g ~= myGuid() and e.n > (e.sent or 0) then return ("%s asked for %d. Send it by mail."):format(who(e.g), e.n - (e.sent or 0)) end end
  local l = N.Needs(id, name)[1]; if l then return ("%s's %s guide needs %d more. Send it by mail."):format(who(l.g), l.prof, l.lack) end
end
ns.Tips.Add("item", "wanted", function(tt, data, out)
  if not won() or gw("tip") == false then return end
  local id = tonumber(tostring(data and (data.link or data.hyperlink) or ""):match("item:(%d+)")); if not id then return end
  local me = myGuid(); local said
  for _, e in ipairs(list()) do if e.id == id then
    if e.g == me then ns.Tips.Line(out, ("Wanted: %d for you"):format(e.n), nil, 1, .82, .3); out[#out].inv = 3 elseif e.n > (e.sent or 0) then said = said or {}; said[e.g] = true; ns.Tips.Line(out, ("Send %d to %s: wanted"):format(e.n - (e.sent or 0), who(e.g)), nil, .4, .9, .45); out[#out].inv = 3 end
  end end
  if tt and ns.Tips.Shows("soulbound", tt) then return end
  local info = A.ItemInfo(id); local more = _G.IsShiftKeyDown and _G.IsShiftKeyDown()
  for i, l in ipairs(N.Needs(id, info and info.name)) do
    if i > (more and 6 or 2) then break end
    if not (said and said[l.g]) then out[#out + 1] = { left = ("  Send to %s"):format(who(l.g)), right = ("%s: %d / %d"):format(l.prof, l.have, l.n), r = .4, g = .9, b = .45, inv = 4 + i / 100 } end
  end
end, 45)

-- ---------- listening ----------
local letter
local function sentTo(to)      -- what is on the letter, for whom
  letter = nil; if type(to) ~= "string" or A.IsSecret(to) then return end
  local t = to:lower():gsub("[%s%-]+", " "); local L = {}
  for i = 1, 16 do
    local nm, id, _, cnt = A.Safe(_G.GetSendMailItem or function() end, i); local link = _G.GetSendMailItemLink and A.Safe(_G.GetSendMailItemLink, i)
    id = tonumber(tostring(link or ""):match("item:(%d+)")) or (type(id) == "number" and id) or nil; if nm and id then L[id] = (L[id] or 0) + (tonumber(cnt) or 1) end
  end
  if next(L) then letter = { to = t, items = L } end
end
local function sameName(g, t) local n = fullName(g); n = n and n:lower():gsub("[%s%-]+", " "); return n ~= nil and (n == t or t:find(n, 1, true) == 1) end
function N.Sent()
  if not letter then return end
  for _, e in ipairs(list()) do local c = letter.items[e.id]; if c and c > 0 and sameName(e.g, letter.to) then local use = math.min(c, e.n - (e.sent or 0)); e.sent = (e.sent or 0) + use; letter.items[e.id] = c - use end end
  letter = nil; ns.Sched.After(1.5, N.Look)
end
if _G.hooksecurefunc then
  if type(_G.SendMail) == "function" then pcall(_G.hooksecurefunc, "SendMail", sentTo) end
  if type(_G.HandleModifiedItemClick) == "function" then
    pcall(_G.hooksecurefunc, "HandleModifiedItemClick", function(link)
      if not won() or gw("click") == false or type(link) ~= "string" or A.IsSecret(link) or not link:find("item:%d") then return end
      if not (_G.IsAltKeyDown and _G.IsAltKeyDown()) or (_G.IsShiftKeyDown and _G.IsShiftKeyDown()) or (_G.IsControlKeyDown and _G.IsControlKeyDown()) then return end
      if (_G.MerchantFrame and _G.MerchantFrame:IsShown()) or (_G.AuctionHouseFrame and _G.AuctionHouseFrame:IsShown()) or (_G.AuctionFrame and _G.AuctionFrame:IsShown()) or (_G.TradeFrame and _G.TradeFrame:IsShown()) or (_G.SendMailFrame and _G.SendMailFrame:IsVisible()) then return end      -- Alt-click has a job of its own there
      local tnow = A.Now(); if N.lastClick == link and tnow - (N.lastAt or 0) < .2 then return end N.lastClick, N.lastAt = link, tnow
      N.Add(link, 1)
    end)
  end
end
ns.Ev.On("MAIL_SEND_SUCCESS", "wanted", function() N.Sent() end)
for _, e in ipairs({ "MAIL_CLOSED", "BANKFRAME_CLOSED" }) do ns.Ev.On(e, "wanted", function() ns.Sched.After(1.5, N.Look) end) end
ns.State.OnChange("bags", "wanted", function() if #list() > 0 then ns.Ev.Coalesce("wanted", 3, N.Look) end end)
ns.State.OnChange("professions", "wanted", function() needs = nil end)
ns.Ev.Login("wanted", function() ns.Sched.After(9, function() if #list() > 0 then N.Look() else fullName(myGuid() or "") end end, "wanted") end)
S.Define("wanted", {
  { key = "click", default = true, kind = "check", label = "Alt-click", tip = "Alt-click an item (a recipe's material, a link in chat, a quest reward) to ask your other characters for it. Not at a vendor, the Auction House, a trade or the mail, where Alt-click has its own job.", tab = "Wanted" },
  { key = "card", default = true, kind = "check", label = "Card", tip = "On a character that has a wanted item, or can make it, a card says what to send, to whom and where it lies.", tab = "Wanted", preview = true },
  { key = "tip", default = true, kind = "check", label = "Tooltip", tip = "Item tooltips say when another character asked for the item, or needs it for a profession.", tab = "Wanted", preview = true },
  { key = "guides", default = true, kind = "check", label = "Guides", tip = "Count what your other characters' profession guides need up to their next trainer. Those materials are kept off the sell list.", tab = "Wanted" },
})
function N.Preview()
  ns.Preview.Show("wanted", "Wanted", function(p)
    p:Box(0, 0, 270, 74, .09, .09, .12, .96); p:Text(8, 6, "Wanted", 1, .82, .3); p:Icon(8, 28, 16, "Interface\\Icons\\INV_Fabric_Mageweave_01"); p:Text(30, 28, "Send 20 Mageweave Cloth to your Warlock: 12 in bags, 8 in bank", 1, 1, 1, 232)
    if gw("tip") ~= false then p:Text(0, 84, "Send to your Paladin: Cooking guide needs 11 (has 3)", .4, .9, .45, 270) end
  end)
end
function N.Report()
  local me = myGuid(); local L = { ("Wanted check: on %s, you are %s, asked for %d"):format(tostring(won()), tostring(fullName(me or "")), #list()) }
  for _, e in ipairs(list()) do L[#L + 1] = ("  %dx %s (%d) for %s, sent %d"):format(e.n, tostring(e.name), e.id, tostring(fullName(e.g)), e.sent or 0) end
  for _, j in ipairs(N.Jobs()) do L[#L + 1] = "  here: " .. jobText(j) end
  build(); local c = 0; for k, l in pairs(needs or {}) do for _, y in ipairs(l) do c = c + 1; if c <= 30 then L[#L + 1] = ("  guide: %s needs %d of %s for %s (skill %d)"):format(who(y.g), y.n, tostring(k), y.prof, y.skill) end end end
  L[#L + 1] = "guide needs of other characters: " .. (needs and c or "no profession data loaded")
  for g, m in pairs(AzerothMentor5DB.canMake or {}) do for p, l in pairs(m) do local n = 0; for _ in pairs(l) do n = n + 1 end L[#L + 1] = ("  %s can make %d things (%s)"):format(who(g), n, p) end end
  return (table.concat(L, "\n"):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
end

-- ================= 5.0.759: mail to alts, and mail that is about to run out =================
do
  local M = {}; ns.MailAlts = M
  local win
  local function realm() local r = _G.GetNormalizedRealmName and A.Safe(_G.GetNormalizedRealmName); if type(r) == "string" and r ~= "" and not A.IsSecret(r) then return r end end
  local function alts() return type(AzerothMentor5DB.alts) == "table" and AzerothMentor5DB.alts or {} end
  local function title(a) return A.ClassText(("%s  %s %s"):format(a.name or "?", a.class or "", tostring(a.level or "")), a.classKey) end
  local function used() local n, nm = 0; for k = 1, (tonumber(_G.ATTACHMENTS_MAX_SEND) or 12) do nm = _G.GetSendMailItem and A.Safe(_G.GetSendMailItem, k); if type(nm) == "string" and nm ~= "" then n = n + 1 end end return n end
  M.Used = used
  -- a letter to one of your characters: the Send tab and the To box. false and why when a letter to somebody else already holds something
  function M.Start(g)
    local to, why = M.Address(g); if not to then return false, why end
    if A.InCombat() then return false, "Not during a fight." end
    local eb = _G.SendMailNameEditBox; local now = eb and eb.GetText and A.Str(eb:GetText()) or ""
    if used() > 0 and now ~= "" and now:lower() ~= to:lower() then return false, ("Your letter is for %s. Send it first, then click again for %s."):format(now, to) end
    if not (_G.SendMailFrame and A.Yes(_G.SendMailFrame.IsVisible, _G.SendMailFrame)) then
      if _G.MailFrameTab2 and _G.MailFrameTab2.Click then pcall(_G.MailFrameTab2.Click, _G.MailFrameTab2) elseif _G.MailFrameTab_OnClick then pcall(_G.MailFrameTab_OnClick, nil, 2) end
    end
    if ns.MailInbox then if ns.MailInbox.IsOn2 and ns.MailInbox.IsOn2() and ns.MailInbox.Tab then pcall(ns.MailInbox.Tab, "send") end if ns.MailInbox.SetTo then pcall(ns.MailInbox.SetTo, to) end end
    if eb and eb.SetText and now:lower() ~= to:lower() then pcall(eb.SetText, eb, to) end
    return to
  end
  -- every character writes down its realm, so a letter can be addressed to it from another one
  function M.Note() local g, r = myGuid(), realm(); local a = g and alts()[g]; if type(a) == "table" and r then a.realm = r end end
  -- what to write in the To box for one of your characters; nil and the reason when Mentor cannot tell
  function M.Address(g)
    local a = alts()[g]; if type(a) ~= "table" or not a.name then return nil, "Mentor does not know that character's name yet." end
    local full = fullName(g); if type(full) ~= "string" or not full:find(" ") then full = a.name end
    if full:find(" ") then return full end      -- first and last name: that is all a letter needs here
    local mine, my = realm(), A.Safe(_G.UnitName, "player")
    if a.realm and a.realm ~= mine then return a.name .. "-" .. a.realm end
    if a.name == my then return nil, a.realm and "That character has your own name on this realm, so a letter cannot be addressed to it." or "That character has your name, so it is on another realm, and Mentor has not seen which one. Log in on it once, then come back." end
    return a.name
  end
  -- bag items whose verdict is "keep for an alt", by the character named
  function M.List()
    local out, by, me = {}, {}, myGuid()
    if not ns.Items and ns.Load then pcall(ns.Load, "items") end
    if not (ns.Items and ns.Items.Entries and ns.Verdict) then return out end
    local of = ns.Verdict.altOf or {}
    for _, e in ipairs(ns.Items.Entries()) do
      local rc = e.rec; local g = e.group == "alt" and rc and rc.id and of[rc.id]
      if g and g ~= me and alts()[g] and rc.bag and rc.slot then
        local b = by[g]; if not b then b = { g = g, items = {} }; by[g] = b; out[#out + 1] = b end
        b.items[#b.items + 1] = e
      end
    end
    table.sort(out, function(a, b) return #a.items > #b.items end)
    return out
  end
  -- addresses a letter to that character and puts its items in (12 at most). Sending stays with you.
  function M.Fill(b)
    local to, why = M.Start(b.g); if not to then ns.Say(why); return end
    local pick = (_G.C_Container and _G.C_Container.PickupContainerItem) or _G.PickupContainerItem
    local n = 0
    if pick and _G.ClickSendMailItemButton then
      for _, e in ipairs(b.items) do
        if used() >= 12 then break end
        pcall(pick, e.rec.bag, e.rec.slot); pcall(_G.ClickSendMailItemButton)
        if _G.CursorHasItem and A.Safe(_G.CursorHasItem) then if _G.ClearCursor then pcall(_G.ClearCursor) end else n = n + 1 end
      end
    end
    ns.Say(("Letter to %s: %d item%s put in%s. Look it over, then press Send yourself."):format(to, n, n == 1 and "" or "s", #b.items > n and (", " .. (#b.items - n) .. " left for another letter") or ""))
  end
  function M.Rows()
    local L = {}
    for _, b in ipairs(M.List()) do
      local a = alts()[b.g]; local to, why = M.Address(b.g)
      L[#L + 1] = { a = title(a) .. "  |cff9a9a9a" .. #b.items .. " item" .. (#b.items == 1 and "" or "s") .. "|r", b = to and "|cff60d060Fill|r" or "|cffff7766?|r", icon = "Interface\\Icons\\INV_Letter_15",
        tip = { "Mail", to and ("Click: start a letter to " .. to .. " and put these items in. Nothing is sent until you press Send.") or why }, click = function() M.Fill(b) end }
      for i, e in ipairs(b.items) do if i > 8 then L[#L + 1] = { a = "|cff9a9a9a    and " .. (#b.items - 8) .. " more|r" }; break end
        L[#L + 1] = { a = "    " .. (e.name or "?") .. ((e.rec.count or 1) > 1 and ("  x" .. e.rec.count) or ""), icon = e.rec.icon, link = e.rec.link, short = true, click = function() M.Fill({ g = b.g, items = { e } }) end }
      end
    end
    return L
  end
  function M.Show()
    if S.Get("account", "mailalts") == false or not V.mailOpen or not ns.Modules.IsOn("account") then return end
    local L = M.Rows()
    if #L == 0 then if win then win:Hide() end return end
    if not win then win = ns.LineWin.New({ key = "mailalts", title = "Alts", w = 360, rows = 12, grow = 2, over = 40, rh = 22, aw = 270, empty = "Nothing in your bags for your other characters." }) end
    win:Set(L, 0); win:Show()
  end
  ns.Ev.On("MAIL_SHOW", "mailalts", function() M.Note(); ns.Sched.After(2, M.Show) end)
  ns.Ev.On("MAIL_CLOSED", "mailalts", function() if win then win:Hide() end end)
  ns.State.OnChange("bags", "mailalts", function() if V.mailOpen and win and win:IsShown() then ns.Ev.Coalesce("mailalts", 1, M.Show) end end)

  -- when a character's mail runs out: noted each time its mailbox is read (letters that hold items or coin)
  local scan = V.ScanMail
  function V.ScanMail()
    scan()
    if not tracking() or not V.mailOpen or not _G.GetInboxHeaderInfo then return end
    local r = store()[myGuid() or ""]; if type(r) ~= "table" then return end
    local n = A.Safe(_G.GetInboxNumItems); if not num(n) then return end
    local soon, cnt = nil, 0
    for i = 1, math.min(n, 100) do
      local _, _, _, _, money, _, days, hasItem = A.Safe(_G.GetInboxHeaderInfo, i)
      if num(days) and ((hasItem and hasItem ~= 0 and not A.IsSecret(hasItem)) or (num(money) and money > 0)) then cnt = cnt + 1; if not soon or days < soon then soon = days end end
    end
    r.mailx = soon and { t = now() + math.floor(soon * 86400), n = cnt } or nil
  end
  function M.Expiring(all)
    local out, warn = {}, (tonumber(S.Get("account", "mailwarn")) or 3) * 86400
    for g, r in pairs(store()) do
      local x = type(r) == "table" and r.mailx
      if type(x) == "table" and num(x.t) then local left = x.t - now(); if (all or (warn > 0 and left < warn)) and left > -3 * 86400 then out[#out + 1] = { g = g, r = r, left = left, n = tonumber(x.n) or 0 } end end
    end
    table.sort(out, function(a, b) return a.left < b.left end)
    return out
  end
  local function when(left) return left <= 0 and "|cffff3030may have run out|r" or left < 86400 and ("|cffff3030%d hour%s left|r"):format(math.max(1, math.floor(left / 3600)), math.floor(left / 3600) == 1 and "" or "s") or ("|cffffd24d%d day%s left|r"):format(math.floor(left / 86400), math.floor(left / 86400) == 1 and "" or "s") end
  function M.Alert(force)
    if not ns.Modules.IsOn("account") then return end
    local list = M.Expiring()
    if #list == 0 then if force then ns.Say("No mail is close to running out on any character whose mailbox Mentor has read.") end return end
    local rows = {}
    for _, e in ipairs(list) do
      local c = type(e.r.class) == "string" and (e.r.class:sub(1, 1) .. e.r.class:sub(2):lower()) or ""
      local text = A.ClassText(("%s  %s %s"):format(e.r.name or "?", c, tostring(e.r.level or "")), e.r.class) .. ("  |cffc8c8c8%d letter%s|r  "):format(e.n, e.n == 1 and "" or "s") .. when(e.left)
      rows[#rows + 1] = { type = "mail", icon = "Interface\\Icons\\INV_Letter_15", text = text }
      ns.Say("Mail: " .. text)
    end
    ns.Dock.Show("mailexpire", { title = "Mail", icon = "Interface\\Icons\\INV_Letter_15", w = 390, rows = rows, lineTypes = { { key = "mail", label = "Character" } },
      tip = "Letters holding items or coin that are about to run out, on any of your characters. Mentor learns this when you open that character's mailbox. Right-click to snooze." })
  end
  function M.Report()
    local L = { "Mail check", "realm: " .. (realm() or "?"), "mailbox open: " .. tostring(V.mailOpen) }
    for g, a in pairs(alts()) do local to, why = M.Address(g); L[#L + 1] = ("  %s %s %s: realm %s, address %s"):format(tostring(a.name), tostring(a.class), tostring(a.level), tostring(a.realm), g == myGuid() and "(this character)" or tostring(to or why)) end
    for _, b in ipairs(M.List()) do L[#L + 1] = ("  for %s: %d items"):format(tostring((alts()[b.g] or {}).name), #b.items) end
    for _, e in ipairs(M.Expiring(true)) do L[#L + 1] = ("  mail of %s %s: %d letters, %.1f days left"):format(tostring(e.r.name), tostring(e.r.class), e.n, e.left / 86400) end
    for g, r in pairs(store()) do if type(r) == "table" and not r.mailx then L[#L + 1] = ("  %s %s: no letters with items noted (open its mailbox to refresh)"):format(tostring(r.name), tostring(r.class)) end end
    return (table.concat(L, "\n"):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
  end
  ns.Sched.After(6, M.Note); ns.Sched.After(12, M.Alert)
end

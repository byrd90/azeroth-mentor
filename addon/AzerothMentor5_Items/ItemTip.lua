-- Item tips (5.0.688): item tooltips that read at a glance. The item's picture and item level at the right end of the name line, a stripe down the left side in its quality
-- colour, and the long "Equip: Increases healing done by up to ..." sentences as short lines (+48 Healing), each kind of stat in its own colour (5.0.698: our own layout). It works on the game's own tooltip, line by line:
-- a line it does not know stays exactly as the game wrote it, and text the game hides in a fight is never touched. Stands back while PrettyTooltip is on.
local ns = AzerothMentor5NS
local P = {}
ns.ItemTip = P
local S, A = ns.Settings, ns.Api
local function get(k) return S.Get("itemtip", k) end
local C = { main = { .93, .90, .82 }, sta = { .95, .78, .55 }, armor = { .72, .80, .90 }, spell = { .78, .66, 1 }, heal = { .55, .95, .62 }, melee = { 1, .66, .42 }, mana = { .52, .74, 1 }, def = { .72, .82, .92 }, res = { .95, .85, .45 } }
local STAT = { Stamina = "sta", Strength = "main", Agility = "main", Intellect = "main", Spirit = "main", Armor = "armor", Defense = "def" }
-- the game's sentences -> { { short, kind } ... }
local R = {
  { "^Increases healing done by up to (%d+) and damage done by up to (%d+) for all magical", function(a, b) return { { "+" .. a .. " Healing", "heal" }, { "+" .. b .. " Spell damage", "spell" } } end },
  { "^Increases damage and healing done by magical spells and effects by up to (%d+)", function(a) return { { "+" .. a .. " Spell power", "spell" } } end },
  { "^Increases damage done by (%a+) spells and effects by up to (%d+)", function(a, b) return { { "+" .. b .. " " .. a .. " damage", "spell" } } end },
  { "^Increases healing done by spells and effects by up to (%d+)", function(a) return { { "+" .. a .. " Healing", "heal" } } end },
  { "^Increases your spell power by (%d+)", function(a) return { { "+" .. a .. " Spell power", "spell" } } end }, { "^Increases spell power by (%d+)", function(a) return { { "+" .. a .. " Spell power", "spell" } } end },
  { "^Increases attack power by (%d+) in Cat, Bear", function(a) return { { "+" .. a .. " Attack power in forms", "melee" } } end },
  { "^Increases attack power by (%d+)%.?$", function(a) return { { "+" .. a .. " Attack power", "melee" } } end }, { "^Increases ranged attack power by (%d+)", function(a) return { { "+" .. a .. " Ranged attack power", "melee" } } end },
  { "^Improves your chance to get a critical strike with spells by (%d+)%%", function(a) return { { "+" .. a .. "% Spell crit", "spell" } } end }, { "^Improves your chance to get a critical strike by (%d+)%%", function(a) return { { "+" .. a .. "% Crit", "melee" } } end },
  { "^Improves your chance to hit with spells by (%d+)%%", function(a) return { { "+" .. a .. "% Spell hit", "spell" } } end }, { "^Improves your chance to hit by (%d+)%%", function(a) return { { "+" .. a .. "% Hit", "melee" } } end },
  { "^Increases your chance to dodge an attack by (%d+)%%", function(a) return { { "+" .. a .. "% Dodge", "def" } } end }, { "^Increases your chance to parry an attack by (%d+)%%", function(a) return { { "+" .. a .. "% Parry", "def" } } end },
  { "^Increases your chance to block attacks with a shield by (%d+)%%", function(a) return { { "+" .. a .. "% Block", "def" } } end }, { "^Increases the block value of your shield by (%d+)", function(a) return { { "+" .. a .. " Block value", "def" } } end },
  { "^Increased Defense %+(%d+)", function(a) return { { "+" .. a .. " Defense", "def" } } end }, { "^Increases defense by (%d+)", function(a) return { { "+" .. a .. " Defense", "def" } } end },
  { "^Increased (.+) %+(%d+)%.?$", function(a, b) return { { "+" .. b .. " " .. a, "melee" } } end },
  { "^Restores (%d+) mana per 5 sec", function(a) return { { "+" .. a .. " Mana every 5 sec", "mana" } } end }, { "^Restores (%d+) health per 5 sec", function(a) return { { "+" .. a .. " Health every 5 sec", "heal" } } end },
}
local function hex(c) return ("|cff%02x%02x%02x"):format(c[1] * 255 + .5, c[2] * 255 + .5, c[3] * 255 + .5) end
-- one line of the game -> the short one, or nil to leave it alone
function P.Short(t)
  if type(t) ~= "string" then return nil end
  local plain = t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("(%d),(%d)", "%1%2")
  if plain:find("|T", 1, true) then return nil end
  local n, st = plain:match("^([%+%-]%d+) (%a[%a ]*)$")
  if n and st then local k = STAT[st] or (st:find("Resistance") and "res") or "main"; local c = C[k]; return (get("colors") == false and "" or hex(c)) .. n .. " " .. st .. (get("colors") == false and "" or "|r") end
  do local n2, st2, note = plain:match("^([%+%-]%d+) (%a[%a ]-)( %(.+%))$")      -- a stat with an explanation behind it
    if n2 and (STAT[st2] or st2:find("Resistance")) then local c = C[STAT[st2] or "res"]; return (get("colors") == false and "" or hex(c)) .. n2 .. " " .. st2 .. (get("colors") == false and "" or "|r") .. "|cff9aa0ad" .. note .. "|r" end end
  local ar = plain:match("^(%d+) Armor$"); if ar then return hex(C.main) .. ar .. "|r " .. hex(C.armor) .. "Armor|r" end
  if get("short") == false then return nil end
  local body = plain:match("^Equip: (.+)$"); if not body then return nil end
  for _, e in ipairs(R) do local a, b = body:match(e[1]); if a then local o = {}
    for _, x in ipairs(e[2](a, b)) do local c = C[x[2]]; o[#o + 1] = (get("colors") == false and "|cff1eff00" or hex(c)) .. x[1] .. "|r" end
    return table.concat(o, "\n") end end
  return nil
end
function P.Other() if not get("defer") then return nil end local on = (_G.C_AddOns and _G.C_AddOns.IsAddOnLoaded) or _G.IsAddOnLoaded; if on and A.Safe(on, "PrettyTooltip") == true then return "PrettyTooltip" end return nil end

local function stripe(tt, q, col)      -- the stripe down the left side
  local h = tt.am5head
  if not h then
    h = tt:CreateTexture(nil, "BORDER"); h:SetPoint("TOPLEFT", 4, -6); h:SetPoint("BOTTOMLEFT", 4, 6); h:SetWidth(3); tt.am5head = h
    local function off(s) if s.am5head then s.am5head:Hide() end end
    tt:HookScript("OnHide", off); if tt.HasScript and tt:HasScript("OnTooltipCleared") then tt:HookScript("OnTooltipCleared", off) end
  end
  local c = col or _G.ITEM_QUALITY_COLORS and _G.ITEM_QUALITY_COLORS[q or 1] or { r = 1, g = 1, b = 1 }
  h:SetColorTexture(c.r, c.g, c.b, .9); h:Show()
end
-- the right end of the name line: the item level and the picture. The name line gets an unseen spacer as tall as the picture, so the lines below keep clear of it.
local function corner(nm, l1, t1, icon, lv)
  local r1 = _G[nm .. "TextRight1"]; local rt = r1 and r1:GetText(); if not r1 or A.IsSecret(rt) then return false end
  if rt ~= nil and rt ~= "" and r1:IsShown() then return false end      -- the game or another addon wrote something there: it stays
  local s = tonumber(get("iconSize")) or 30
  local txt = (lv and ("|cff9aa0ad" .. lv .. "|r") or "") .. (icon and ((lv and "  " or "") .. ("|T%s:%d:%d:0:0:64:64:5:59:5:59|t"):format(tostring(icon), s, s)) or ""); if txt == "" then return false end
  if icon then l1:SetText(("|TInterface\\AddOns\\AzerothMentor5_Helpers\\fish_ring.tga:%d:1:0:0:64:64:0:1:0:1|t"):format(s) .. t1) end
  r1:SetText(txt); r1:Show(); return true
end
-- ================= Clean (5.0.714): fewer lines, in groups =================
-- The game's own tooltip, tidied after every line is in. One line says what it is and how it binds ("Cloth Chest ... Soulbound"). What tells you nothing is left out: a level you have, full durability, a price another
-- addon lists, the pieces of a set and the bonuses far away. Empty rows become a thin rule. Shift shows everything. A row is only hidden or moved up, never rewritten beyond its colour and that one line,
-- and every row goes back to its place when the game clears the tooltip. Off (Item tips > Clean): the tooltip as before.
local ST = setmetatable({}, { __mode = "k" })
local ORIG = setmetatable({}, { __mode = "k" })
local function shift() return (_G.IsShiftKeyDown and _G.IsShiftKeyDown()) and true or false end
local function plain(t) return (t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("^%s+", ""):gsub("%s+$", "")) end
function P.CleanOn() return get("clean") ~= false and ns.Modules.TipOn("itemtip") and not P.Other() end
local function asPattern(g, fallback) local s = type(g) == "string" and g or fallback; s = s:gsub("%%%d?%$?d", "\1"):gsub("([%-%.%+%[%]%(%)%$%^%%%?%*])", "%%%1"); return "^" .. s:gsub("\1", "(%%d+)") .. "$" end
local BIND, LEVEL, DURA
local function words()
  BIND = { [_G.ITEM_SOULBOUND or "Soulbound"] = "Soulbound", [_G.ITEM_BIND_ON_EQUIP or "Binds when equipped"] = "Binds on equip", [_G.ITEM_BIND_ON_PICKUP or "Binds when picked up"] = "Binds on pickup", [_G.ITEM_BIND_ON_USE or "Binds when used"] = "Binds on use", [_G.ITEM_BIND_QUEST or "Quest Item"] = "Quest item" }
  LEVEL, DURA = asPattern(_G.ITEM_MIN_LEVEL, "Requires Level %d"), asPattern(_G.DURABILITY_TEMPLATE, "Durability %d / %d")
end
local MATERIAL = { Cloth = true, Leather = true, Mail = true, Plate = true }
local SLOTS = { Head = 1, Neck = 1, Shoulder = 1, Shirt = 1, Chest = 1, Waist = 1, Legs = 1, Feet = 1, Wrist = 1, Hands = 1, Finger = 1, Trinket = 1, Back = 1, Tabard = 1, ["Main Hand"] = 1, ["Off Hand"] = 1, ["One-Hand"] = 1, ["Two-Hand"] = 1, Ranged = 1, Thrown = 1, Relic = 1, ["Held In Off-hand"] = 1 }
local function isRed(fs) local r, gg, b = fs:GetTextColor(); return type(r) == "number" and not A.IsSecret(r) and r > .85 and gg < .3 and b < .3 end

local function undo(tt)
  local st = ST[tt]; if not st then return end
  for fs in pairs(st.moved or {}) do local o = ORIG[fs]; if o then fs:ClearAllPoints(); fs:SetPoint(o[1], o[2], o[3], o[4], o[5]) end end
  for _, r in ipairs(st.rules or {}) do r:Hide() end
  st.moved, st.hid, st.want, st.on, st.link = {}, {}, nil, nil, nil
end
P.Undo = undo
-- the rows worth showing: hide[i] = true for a row left out, gap[i] = true when a rule goes above it
function P.Plan(rows, all, level)      -- rows[i] = { t = left text, r = right text, red =, rred = } (plain text); a plain function, so it can be tried without a tooltip
  if not BIND then words() end
  local hide, set, bindAt, bind = {}, {}, nil, nil
  local vendorRow = false
  do      -- the same rows from another addon as well: ours go
    local at, last, other; for i, w in ipairs(rows) do if i > 1 and w.t == "Prices" and w.r ~= "" and not at then at = i; last = i; while rows[last + 1] and (rows[last + 1].t == "Vendor" or rows[last + 1].t == "Market" or rows[last + 1].t == "Disenchant") do last = last + 1 end end end
    if at and get("detect") ~= false then
      for i, w in ipairs(rows) do if i > 1 and (i < at or i > last) and (w.t == "Market" or w.t == "Vendor") and w.r ~= "" then other = true end end
      if other then for i = at, last do hide[i] = true end end
    end
  end
  for i, w in ipairs(rows) do if i > 1 and (w.t == "Vendor" or w.t:find("^Vendor ")) and w.r ~= "" then vendorRow = true end end
  local inSet, nextBonus = false, false
  for i = 2, #rows do
    local w = rows[i]; local t = w.t
    if hide[i] then
    elseif t == "" then hide[i] = (inSet == "pieces" and not all) and "set" or "blank"; if inSet == "pieces" then inSet = "bonus" end
    elseif i <= 5 and BIND[t] and not bindAt then bindAt, bind = i, BIND[t]
    elseif i <= 6 and SLOTS[t] and not set.slot then
      if w.r == "" or not w.rred and not w.red then
        set.slot = i; w.line = w.r == "" and t or MATERIAL[w.r] and (w.r .. " " .. t) or (t .. " " .. w.r)
      end
    elseif not all then
      local lv = tonumber(t:match(LEVEL)); local a, b = t:match(DURA)
      if lv then if not w.red and lv <= level then hide[i] = true end
      elseif a then if a == b then hide[i] = true end
      elseif t:find("^Sell Price") and vendorRow then hide[i] = true
      elseif t:find("%(%d+/%d+%)$") and i > 3 then inSet = "pieces"; w.setHead = true
      elseif inSet == "pieces" then hide[i] = true
      elseif t:find("^%(%d+%) ") then inSet = "bonus"; if nextBonus then hide[i] = true end nextBonus = true      -- grey bonuses: only the next one
      elseif inSet == "bonus" and not t:find("^Set:") then inSet = false end
    end
  end
  if bindAt and set.slot then hide[bindAt] = true; rows[set.slot].bind = bind elseif bindAt then rows[bindAt].dim = true end
  -- a rule where an empty row stood between two groups that still show something
  local gap, seen, pending = {}, false, false
  for i = 2, #rows do
    if hide[i] == "blank" then pending = true elseif not hide[i] then if pending and seen then gap[i] = true end pending, seen = false, true end
  end
  return hide, gap
end
function P.Clean(tt)
  local st = ST[tt]; if not st or not st.on or st.busy then return end
  if not P.CleanOn() or tt.hasMoney or (type(tt.insertedFrames) == "table" and next(tt.insertedFrames)) then return end      -- another frame sits between the rows: hands off
  st.busy = true
  local ok, err = pcall(function()
    local nm = tt:GetName(); local n = tonumber(tt:NumLines()) or 0; if n < 2 or A.IsSecret(n) then return end
    local rows = {}
    for i = 1, n do
      local L, R = _G[nm .. "TextLeft" .. i], _G[nm .. "TextRight" .. i]; if not L then return end
      local t, rt = L:GetText(), R and R:GetText(); if A.IsSecret(t) or A.IsSecret(rt) then return end
      local prev = st.did and st.did[i]      -- a row this layout wrote itself is read back as the game wrote it
      if prev and prev.now == t then t, rt = prev.t, prev.r end
      rows[i] = { L = L, R = R, t = plain(type(t) == "string" and t or ""), r = plain(type(rt) == "string" and rt or ""), raw = t, rawR = rt, red = isRed(L), rred = R and type(rt) == "string" and rt ~= "" and isRed(R) or false }
    end
    local all = shift(); local hide, gap = P.Plan(rows, all, A.Num(A.Safe(_G.UnitLevel, "player")) or 1)
    st.did = {}
    local dr, dg, db = ns.Theme.C("dim"); local used, prev = 0, rows[1].L
    local h = 10 + (tonumber(prev:GetHeight()) or 16)
    for i = 2, n do
      local w = rows[i]; local L, R = w.L, w.R
      if hide[i] then L:Hide(); if R then R:Hide() end st.hid[i] = true
      else
        if st.hid[i] then st.hid[i] = nil; L:Show(); if R and w.r ~= "" then R:Show() end end
        if w.line then
          st.did[i] = { now = w.line, t = w.raw, r = w.rawR }
          L:SetText(w.line); L:SetTextColor(dr, dg, db)
          if R then R:SetText(w.bind or ""); R:SetTextColor(dr, dg, db); R:SetShown(w.bind ~= nil) end
        elseif w.dim then L:SetTextColor(dr, dg, db) end
        if not ORIG[L] then local a, b, c, x, y = L:GetPoint(1); if a then ORIG[L] = { a, b, c, x, y } end end
        local space = gap[i] and 13 or 2
        L:ClearAllPoints(); L:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", 0, -space); st.moved[L] = true
        if gap[i] then
          used = used + 1; local r = st.rules[used]
          if not r then r = tt:CreateTexture(nil, "ARTWORK"); r:SetHeight(1); st.rules[used] = r end
          local lr, lg, lb = ns.Theme.C("line"); r:SetColorTexture(lr, lg, lb, 1); r:ClearAllPoints(); r:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", 0, -6); r:SetPoint("RIGHT", tt, "RIGHT", -10, 0); r:Show()
        end
        h = h + space + (tonumber(L:GetHeight()) or 14); prev = L
      end
    end
    for i = used + 1, #st.rules do st.rules[i]:Hide() end
    h = h + 10; st.want = h
    local now = tonumber(tt:GetHeight()) or 0; if math.abs(now - h) > .5 then tt:SetHeight(h) end
  end)
  st.busy = nil
  if not ok then undo(tt); ns.Err("clean tooltip", err) end
end
-- one tooltip taken on: laid out whenever the game shows it or sizes it again, put back whenever it is cleared
local function adopt(tt)
  local st = ST[tt]; if st then return st end
  st = { moved = {}, hid = {}, rules = {} }; ST[tt] = st
  if _G.hooksecurefunc and tt.Show then pcall(_G.hooksecurefunc, tt, "Show", function(t) P.Clean(t) end) end
  if tt.HookScript then
    pcall(tt.HookScript, tt, "OnSizeChanged", function(t) local s = ST[t]; if s and s.on and not s.busy and s.want and math.abs((tonumber(t:GetHeight()) or 0) - s.want) > .5 then P.Clean(t) end end)
    pcall(tt.HookScript, tt, "OnTooltipCleared", function(t) t.am5more = nil; undo(t) end); pcall(tt.HookScript, tt, "OnHide", undo)
  end
  if not P.shiftOn then P.shiftOn = true; ns.Ev.On("MODIFIER_STATE_CHANGED", "itemtip", function(_, k) if type(k) == "string" and k:find("SHIFT") then for t, s in pairs(ST) do if s.on and t:IsShown() and not P.Rebuild(t) then P.Clean(t) end end end end) end
  return st
end
P.Adopt = adopt
-- Mentor's own lines, fewer and calmer: the verdict first with the word Mentor at the right, then its reason, then at most four more. The rest waits behind Shift.
local QUIET = { ["Received"] = true, ["Looted"] = true, ["Crafted"] = true }
-- 5.0.815: pressing or letting go of Shift with a tooltip open builds it again. It was only laid out again before, so "Shift: 2 more" stayed hidden until you pointed at the item a second time.
-- A tooltip of one of Mentor's own windows is built by that window (it adds lines of its own); any other one is asked to read its data again.
local function ours(f) for _ = 1, 12 do if not f then return false end if f.am5 or f.am5dock then return true end local n = f.GetName and A.Str(A.Safe(f.GetName, f)); if n and n:sub(1, 3) == "AM5" then return true end f = f.GetParent and A.Safe(f.GetParent, f) end return false end
function P.Rebuild(tt)
  if not (tt and tt.am5more and tt:IsShown()) then return false end
  local o = tt.GetOwner and A.Safe(tt.GetOwner, tt)
  if o and o ~= _G.UIParent and ours(o) then local fn = o.GetScript and A.Safe(o.GetScript, o, "OnEnter"); if fn then pcall(fn, o); return true end end
  if tt.RefreshData then local ok = pcall(tt.RefreshData, tt); if ok then return true end end
  local _, link = A.Safe(tt.GetItem, tt); if type(link) == "string" and not A.IsSecret(link) then pcall(tt.SetHyperlink, tt, link); pcall(tt.Show, tt); return true end
  return false
end
function P.Trim(out, tt, data)
  local zones, turnin = out.zones, out.turnin; out.zones, out.turnin = nil, nil; if turnin then zones = zones or true end
  if not P.CleanOn() or (#out == 0 and not turnin) then return end
  local where = {}; for i = #out, 1, -1 do if out[i].where then table.insert(where, 1, table.remove(out, i)) end end      -- who takes the quest: always its own block
  if #where > 0 and #out == 0 then for _, l in ipairs(where) do out[#out + 1] = l end if tt and tt.GetOwner then tt.am5more = true end return end
  local link = data and (data.link or data.hyperlink); local id = tonumber(tostring(link or ""):match("item:(%d+)"))
  local worn = id and A.Yes(ns.Api.Old.IsEquippedItem, id) and (A.ItemCount(id) or 0) <= 1
  local priced = tt and ns.Tips.Shows("disenchant", tt); local market = tt and (ns.Tips.Shows("\nmarket", tt) or ns.Tips.Shows("\nauction", tt)); local all = shift()
  local verdict, reason, rest, more, inv, src = nil, nil, {}, 0, {}, nil
  for _, l in ipairs(out) do
    if type(l.left) ~= "string" or A.IsSecret(l.left) then rest[#rest + 1] = l
    elseif l.src then src = l      -- the drop and seller counts: always one row
    elseif l.inv then inv[#inv + 1] = l      -- who has it and who to send it to: one block of its own
    else
      local t = plain(l.left); local m = t:match("^Mentor: (.+)$")
      if m and not verdict and m:find("^%u%u%u+") then
        local first, tail = m:match("^(.-)%.%s+(.+)$"); local word, what = (first or m):match("^(%u+)%s*%-?%s*(.*)$")
        if first and #first > 60 then first, tail = nil, nil; word, what = m:match("^(%u+)%s*%-?%s*(.*)$") end
        verdict = { word = word:sub(1, 1) .. word:sub(2):lower(), what = what or "", r = l.r, g = l.g, b = l.b }
        if tail then reason = { left = tail, r = .78, g = .80, b = .86 } end
      elseif not reason and (t:find("^NOT an upgrade") or t:find("^Why: ")) then reason = { left = (t:gsub("^Why: ", ""):gsub("^NOT an", "Not an")), r = .78, g = .80, b = .86 }
      elseif t:find("^Hold Shift") then more = more + 1
      else
        local low = QUIET[t] or (market and (t:find("^Sell where: Auction") or t:find("^Gained: Auction"))) or t:find("^How sure") or (priced and (t:find("disenchants into", 1, true) or t:find("^Mentor: sell it") or t:find("^Mentor: disenchant "))) or (worn and (t:find("^Sell where") or t:find("^Dropped by") or t:find("sell it", 1, true)))
        local pc = t:match("^Dropped by.- ([%d%.]+)%%"); if pc and (tonumber(pc) or 100) < 1 then low = true end
        if m then local c1 = l.left:gsub("^Mentor: ", ""); l.left = c1:sub(1, 1):upper() .. c1:sub(2) end
        local loud = l.r > .9 and l.g < .55 or t:find("^Send ") or t:find("^Wanted") or t:lower():find("upgrade")      -- warnings, what to send and upgrades keep their colour
        if not loud and not l.left:find("|c", 1, true) then l.r, l.g, l.b = .70, .74, .82 end
        if low and not all then more = more + 1 else rest[#rest + 1] = l; l.loud = loud end
      end
    end
  end
  if worn then
    verdict = { word = "Worn", what = "you have this on", r = .45, g = .85, b = .55 }; reason = nil
  end
  for i = #out, 1, -1 do out[i] = nil end
  out[1] = { left = " ", r = 1, g = 1, b = 1 }
  if verdict then
    local hexv = hex({ verdict.r or 1, verdict.g or 1, verdict.b or 1 }); local s = hexv .. verdict.word .. "|r" .. (verdict.what ~= "" and ("  " .. verdict.what) or "")
    out[#out + 1] = { left = s, right = #plain(s) <= 34 and "|cff7d8494Mentor|r" or nil, r = .92, g = .93, b = .96 }
  end
  if reason then out[#out + 1] = reason end
  for _, l in ipairs(where) do out[#out + 1] = l end
  local kept = 0
  for pass = 1, 2 do for _, l in ipairs(rest) do if (pass == 1) == (l.loud and true or false) then if all or kept < 4 then out[#out + 1] = l; kept = kept + 1 else more = more + 1 end end end end
  if tt and tt.GetOwner then tt.am5more = (more > 0 or zones or all) and true or nil end
  if src then out[#out + 1] = src; if more > 0 and not all then src.right = ("Shift: details, %d more"):format(more) end end
  table.sort(inv, function(a, b) return a.inv < b.inv end); for _, l in ipairs(inv) do out[#out + 1] = l end
  if (more > 0 or zones) and not all and not src then out[#out + 1] = { left = "Shift: " .. (turnin and "turn in" or zones and "drop zones" or "") .. (zones and more > 0 and ", " or "") .. (more > 0 and (more .. " more") or ""), r = .5, g = .53, b = .6, small = true } end
  if #out == 1 then out[1] = nil end
end
-- ================= Prices (5.0.715) =================
-- One small block at the end: what a vendor pays, what the Auction House asks, what disenchanting brings. Names at the left, coins at the right, the best one in green, the age of the scan in the title row.
-- It takes the place of Mentor's own price sentences. When another addon lists the same rows, this block is left out (P.Plan hides it, whichever of the two came first).
local HEAD = "Prices"
local function ago(s)
  s = tonumber(s) or 0; local m = math.floor(s / 60)
  if m < 1 then return "scanned just now" elseif m < 60 then return ("scanned %dm ago"):format(m) elseif m < 1440 then return ("scanned %dh %dm ago"):format(math.floor(m / 60), m % 60) end
  return ("scanned %dd ago"):format(math.floor(m / 1440))
end
P.Ago = ago
function P.PricesOn() return get("prices") ~= false and ns.Modules.TipOn("itemtip") end
function P.PriceRows(link, bound)      -- -> title at the right, { { name, copper, about } ... }; nil when there is nothing to say
  local id = tonumber(tostring(link or ""):match("item:(%d+)")); if not id then return nil end
  local _, _, _, _, _, _, _, _, _, _, sell, _, _, bind = A.Safe(ns.Api.Old.GetItemInfo, link)
  sell, bind = tonumber(sell) or 0, tonumber(bind)
  local rows, head = {}, ""
  if sell > 0 then rows[#rows + 1] = { "Vendor", sell } end
  if not bound and bind ~= 1 and bind ~= 4 then
    local ah = ns.Verdict and ns.Verdict.AH and ns.Verdict.AH(link); local own, age; if ns.Prices and ns.Prices.Own then own, age = ns.Prices.Own(id) end
    if ah then head = (own and own == ah) and ago(age) or "from your price addon"; rows[#rows + 1] = { "Market", ah }
    elseif ns.Modules.IsOn("prices") or ns.Verdict and ns.Verdict.HasPriceSource() then head = "not seen on the AH"; if #rows > 0 then rows[#rows + 1] = { "Market" } end end
  end
  local D = ns.Disenchant
  if D and D.Verdict and ns.Modules.IsOn("disenchant") then local ok, _, v = pcall(D.Verdict, link); if ok and tonumber(v) and v >= 1 then rows[#rows + 1] = { "Disenchant", math.floor(v), true } end end
  if #rows == 0 then return nil end
  return head, rows
end
function P.AddPrices(out, tt, data, first)      -- first: before the lines are trimmed, only take out the sentences the block replaces
  if not P.PricesOn() then return end
  local link = data and (data.link or data.hyperlink); if type(link) ~= "string" or A.IsSecret(link) then return end
  if get("detect") ~= false and (ns.Tips.Shows("\nmarket\n", tt) or ns.Tips.Shows("\nvendor\n", tt)) then return end
  local head, rows = P.PriceRows(link, ns.Tips.Shows("\n" .. (_G.ITEM_SOULBOUND or "Soulbound"), tt)); if not rows then return end
  for i = #out, 1, -1 do      -- the sentences this block replaces
    local t = type(out[i].left) == "string" and not A.IsSecret(out[i].left) and plain(out[i].left):gsub("^Mentor: ", ""):lower() or ""
    if t:find("^sell where: auction") or t:find("^sell where: vendor") or t:find("^gained: auction house") or t:find("^sell it ~") or t:find("^disenchant ~") then table.remove(out, i) end
  end
  if first then return end
  local best, at = 0, nil; for i, w in ipairs(rows) do local v = (w[2] or 0) * (w[1] == "Market" and .9 or 1); if v > best then best, at = v, i end end      -- the Auction House keeps a part
  out[#out + 1] = { left = " ", r = 1, g = 1, b = 1, block = true }
  out[#out + 1] = { left = "|cffffd100" .. HEAD .. "|r", right = head ~= "" and ("|cff9a9ea8" .. head .. "|r") or " ", r = 1, g = .82, b = 0, block = true }
  for i, w in ipairs(rows) do
    local good = i == at and #rows > 1
    out[#out + 1] = { left = (good and "|cff73d973" or "|cffb8bcc6") .. w[1] .. "|r", right = w[2] and ((w[3] and "~" or "") .. A.Money(w[2], "icons")) or "-", r = good and .45 or .95, g = good and .85 or .95, b = good and .45 or .95, block = true }
  end
end
function P.Paint(tt, link)
  local nm = tt.GetName and tt:GetName(); if not nm or P.Other() then return end
  local i = type(link) == "string" and A.ItemInfo(link); if not i then return end
  local l1 = _G[nm .. "TextLeft1"]; local t1 = l1 and l1:GetText(); if type(t1) ~= "string" or A.IsSecret(t1) or t1:find("|T", 1, true) then return end
  -- a recipe, a quest item with a second tooltip inside, or a compare header ("Currently Equipped") keeps its first line; only a line that IS the item's name gets the picture
  if t1:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "") ~= i.name and not t1:find(i.name, 1, true) then return end
  if P.CleanOn() then local st = adopt(tt); st.on = true; st.link = link end
  local ch
  local hasLv
  for n = 2, math.min(30, tonumber(tt:NumLines()) or 0) do
    local fs = _G[nm .. "TextLeft" .. n]; local t = fs and fs:GetText()
    if type(t) == "string" and not A.IsSecret(t) then
      if t:find("^Item Level") then hasLv = true end
      local s = P.Short(t); if s then fs:SetText(s); ch = true end
    end
  end
  if corner(nm, l1, t1, get("icon") ~= false and i.icon or nil, get("level") ~= false and not hasLv and (i.ilvl or 0) > 1 and (i.classID == 2 or i.classID == 4) and i.ilvl or nil) then ch = true end
  if get("header") ~= false then stripe(tt, i.quality) end
  if ch then tt:Show() else P.Clean(tt) end
end
ns.Tips.Add("item", "itemtip", function(tt, data) if tt and tt.NumLines then P.Paint(tt, data and data.link) end end, 95)      -- after every other line: the others read the game's own words
for _, n in ipairs({ "ShoppingTooltip1", "ShoppingTooltip2" }) do local t = _G[n]
  if t and t.HookScript then t:HookScript("OnShow", function(s) if s.am5tipBusy or not ns.Modules.IsOn("itemtip") then return end s.am5tipBusy = true; local _, l = A.Safe(s.GetItem, s); pcall(P.Paint, s, l); s.am5tipBusy = nil end) end end
-- ---------- spells (5.0.691) ----------
-- the facts line of a spell (cost, range, cast, cooldown), each in its own colour; and the numbers in the description, so the damage and the seconds stand out
local FACT = { { "^%d[%d,%%]* .*Mana$", { .52, .74, 1 } }, { "^%d[%d,]* .*Rage$", { 1, .45, .40 } }, { "^%d[%d,]* .*Energy$", { 1, .88, .40 } }, { "yd range$", { .72, .80, .90 } }, { "^Melee Range$", { .72, .80, .90 } }, { "cast$", { .55, .95, .62 } }, { "^Instant", { .55, .95, .62 } },
  { "^Channeled$", { .55, .95, .62 } }, { "cooldown$", { 1, .72, .42 } } }
function P.Fact(t)
  if type(t) ~= "string" or get("facts") == false or #t > 40 or t:find("|", 1, true) then return nil end
  for _, e in ipairs(FACT) do if t:find(e[1]) then return hex(e[2]) .. t .. "|r" end end
  return nil
end
function P.Numbers(t)
  if type(t) ~= "string" or get("numbers") == false or #t < 25 or t:find("|", 1, true) then return nil end
  local out, n = t:gsub("%d[%d,%.]*%%?", function(m) local tail = m:match("[,%.]+$") or ""; return "|cffffffff" .. m:sub(1, #m - #tail) .. "|r" .. tail end)
  return n > 0 and out or nil
end
function P.PaintSpell(tt, id)
  local nm = tt.GetName and tt:GetName(); if not nm or get("spells") == false or P.Other() then return end
  if not id and tt.GetSpell then local ok, _, i = pcall(tt.GetSpell, tt); if ok then id = i end end
  if type(id) ~= "number" or A.IsSecret(id) then return end
  local l1 = _G[nm .. "TextLeft1"]; local t1 = l1 and l1:GetText(); if type(t1) ~= "string" or A.IsSecret(t1) or t1:find("|T", 1, true) then return end
  local sn = A.Safe((_G.C_Spell and _G.C_Spell.GetSpellName) or ns.Api.Old.GetSpellInfo, id); if type(sn) ~= "string" or A.IsSecret(sn) or not t1:find(sn, 1, true) then return end      -- only a line that is the spell's name gets the picture
  local ch; local ic = A.Safe((_G.C_Spell and _G.C_Spell.GetSpellTexture) or ns.Api.Old.GetSpellTexture, id)
  if get("icon") ~= false and ic and not A.IsSecret(ic) and corner(nm, l1, t1, ic) then ch = true end
  for n = 2, math.min(30, tonumber(tt:NumLines()) or 0) do
    for _, side in ipairs({ "TextLeft", "TextRight" }) do
      local fs = _G[nm .. side .. n]; local t = fs and fs:GetText()
      if type(t) == "string" and not A.IsSecret(t) and t ~= "" then local s = P.Fact(t) or (side == "TextLeft" and P.Numbers(t)); if s then fs:SetText(s); ch = true end end
    end
  end
  if get("header") ~= false then local r, g, b = ns.Theme.C("accent"); stripe(tt, nil, { r = r, g = g, b = b }) end
  if ch then tt:Show() end
end
ns.Tips.Add("spell", "itemtip", function(tt, data) if tt and tt.NumLines then P.PaintSpell(tt, type(data) == "table" and data.id or nil) end end, 95)
function P.Preview()
  ns.Preview.Show("itemtip", "Item tips preview", function(p)
    local q = { .25, .55, 1 }; local s = tonumber(get("iconSize")) or 30; local ic = get("icon") ~= false
    p:Box(0, 0, 270, 186, .07, .07, .10, 1); if get("header") ~= false then p:Box(4, 6, 3, 174, q[1], q[2], q[3], 1) end
    if ic then p:Icon(262 - s, 8, s, "Interface\\Icons\\INV_Chest_Cloth_38") end
    p:Text(14, 9 + (ic and s / 2 - 7 or 0), "Robes of the Lich", q[1], q[2], q[3]); if get("level") ~= false then p:Text((ic and 238 - s or 244), 9 + (ic and s / 2 - 7 or 0), "42", .6, .63, .68) end
    local y = s + 22
    for _, l in ipairs({ "Binds when equipped", "Chest", "60 Armor", "+8 Intellect", "+14 Stamina", "Equip: Increases healing done by up to 48 and damage done by up to 16 for all magical spells and effects.", "Equip: Restores 5 mana per 5 sec." }) do
      local sh = P.Short(l); for a in ((sh or l) .. "\n"):gmatch("(.-)\n") do p:Text(14, y, a, .9, .9, .92, 250); y = y + ((not sh and #l > 60) and 40 or 16) end
    end
    if get("prices") ~= false then
      local yy = 196; p:Box(0, yy - 6, 270, 74, .07, .07, .10, 1); p:Text(14, yy, "Prices", 1, .82, 0); p:Text(150, yy, "scanned 1h 22m ago", .6, .62, .66)
      for i, e in ipairs({ { "Vendor", 2597 }, { "Market", 7200 }, { "Disenchant", 828 } }) do local gg = i == 2; p:Text(14, yy + i * 16, e[1], gg and .45 or .72, gg and .85 or .74, gg and .45 or .78); p:Text(190, yy + i * 16, A.Money(e[2], "icons"), gg and .45 or .95, gg and .85 or .95, gg and .45 or .95) end
    end
    if get("spells") ~= false then      -- a spell beside it
      local x, r, g, b = 284, ns.Theme.C("accent"); p:Box(x, 0, 250, 124, .07, .07, .10, 1); if get("header") ~= false then p:Box(x + 4, 6, 3, 112, r, g, b, 1) end
      if ic then p:Icon(x + 242 - s, 8, s, "Interface\\Icons\\Spell_Shadow_ShadowBolt") end
      p:Text(x + 14, 9 + (ic and s / 2 - 7 or 0), "Shadow Bolt", 1, 1, 1); local y2 = s + 22
      p:Text(x + 14, y2, P.Fact("185 Mana") or "185 Mana", 1, 1, 1); p:Text(x + 170, y2, P.Fact("30 yd range") or "30 yd range", 1, 1, 1); p:Text(x + 14, y2 + 16, P.Fact("2.5 sec cast") or "2.5 sec cast", 1, 1, 1)
      local d = "Sends a shadowy bolt at the enemy, causing 150 to 170 Shadow damage."; p:Text(x + 14, y2 + 32, P.Numbers(d) or d, 1, .82, 0, 230)
    end
  end)
end
function P.Report()
  local L = { "Item tips check", "on " .. tostring(ns.Modules.IsOn("itemtip")) .. ", other addon " .. tostring(P.Other()) }
  local tt = _G.GameTooltip; for n = 1, tonumber(tt and tt:NumLines()) or 0 do local fs = _G["GameTooltipTextLeft" .. n]; local t = fs and fs:GetText(); L[#L + 1] = "  " .. n .. ": " .. ((type(t) == "string" and not A.IsSecret(t)) and t:gsub("|", "||") or "(hidden)") end
  return table.concat(L, "\n")
end
S.Define("itemtip", {
  { key = "prices", default = true, kind = "check", label = "Prices", tip = "What a vendor pays, what the Auction House asks and what disenchanting brings, in rows with the coins at the right. The best one is green. Auction House prices come from your own scan, or from Auctionator or TSM.", tab = "Item", preview = true },
  { key = "detect", default = true, kind = "check", label = "Detect", tip = "Leave the prices out when another addon already lists Vendor and Market in the tooltip.", tab = "Item" },
  { key = "clean", default = true, kind = "check", label = "Clean", tip = "Item tooltips in groups with thin rules between them, without the lines that tell you nothing: a level you have, full durability, prices shown twice, the pieces of a set. Hold Shift for everything.", tab = "Item", preview = true },
  { key = "same", default = true, kind = "check", label = "Twins", tip = "No Equipped tooltip beside an item that is the very same one you wear.", tab = "Item" },
  { key = "icon", default = true, kind = "check", label = "Icon", tip = "The item's picture at the right end of its name.", tab = "Item", preview = true }, { key = "header", default = true, kind = "check", label = "Stripe", tip = "A stripe down the left side in the item's quality colour.", tab = "Item", preview = true },
  { key = "level", default = true, kind = "check", label = "Level", tip = "The item level next to the picture, for weapons and armor.", tab = "Item", preview = true }, { key = "short", default = true, kind = "check", label = "Short", tip = "Long Equip sentences become short lines, like +48 Healing.", tab = "Item", preview = true },
  { key = "colors", default = true, kind = "check", label = "Colours", tip = "Each kind of stat in its own colour.", tab = "Item", preview = true },
  { key = "spells", default = true, kind = "check", label = "Spells", tip = "The same look on spell tooltips: the spell's picture at the right and a stripe in your theme colour.", tab = "Spell", preview = true },
  { key = "facts", default = true, kind = "check", label = "Facts", tip = "Cost, range, cast time and cooldown each in their own colour.", tab = "Spell", preview = true }, { key = "numbers", default = true, kind = "check", label = "Numbers", tip = "The numbers in a spell's description in white, so damage and seconds stand out.", tab = "Spell", preview = true },
  { key = "defer", default = true, kind = "check", label = "Detect", tip = "While PrettyTooltip is on, Mentor leaves item and spell tooltips to it.", tab = "Item" },
  { key = "iconSize", default = 30, kind = "slider", min = 16, max = 48, step = 1, label = "Size", tip = "How big the picture is.", tab = "Item", preview = true },
})
ns.Mark("Items/ItemTip")

-- Core/Api: one safe wrapper per game call. Never errors; returns nil for "unknown". Features call these, never the raw game API.
local _, ns = ...
local A = {}
ns.Api = A
-- which weapon kinds (item subclass) each class can ever learn to use: one list, for the party gear card and the Dungeon journal's Usable filter
ns.WEAPON_USE = {
  WARRIOR = { 0, 1, 2, 3, 4, 5, 6, 7, 8, 10, 13, 15, 16, 18 }, PALADIN = { 0, 1, 4, 5, 6, 7, 8 }, HUNTER = { 0, 1, 2, 3, 6, 7, 8, 10, 13, 15, 16, 18 },
  ROGUE = { 0, 2, 3, 4, 7, 13, 15, 16, 18 }, SHAMAN = { 0, 4, 10, 13, 15 }, PRIEST = { 4, 10, 15, 19 },
  MAGE = { 7, 10, 15, 19 }, WARLOCK = { 7, 10, 15, 19 }, DRUID = { 4, 5, 6, 10, 13, 15 },
}

local function ret(ok, a, ...) if ok then return a, ... end return nil end   -- every value the game gave back (item info has 17: Safe used to keep only the first four)
function A.Safe(f, ...) if type(f) ~= "function" then return nil end return ret(pcall(f, ...)) end
local function probeLen(v) return v:len() end
-- a hidden (secret) value: the game's own check when it has one; a string the check missed (or a client without the check) is also caught by trying to read it, which a secret string refuses
function A.IsSecret(v)
  local f = _G.issecretvalue
  if type(f) == "function" and f(v) == true then return true end
  if type(v) == "string" and not pcall(probeLen, v) then return true end
  return false
end
-- one line to the player. 5.0.709: on Mentor's own message card (Helpers/Toasts), the one that shows the game's messages; in chat when that card is off or you picked Chat. The same line twice within 3 seconds is said once.
local lastSay, lastAt
function ns.Say(t)
  if t == nil or A.IsSecret(t) then return end
  local S = ns.Settings; local where = S and S.Get and S.Get("toasts", "mentor") or "card"; if where == "off" then return end
  t = tostring(t):gsub("^Mentor: ", ""); local now = _G.GetTime and _G.GetTime() or 0; if t == lastSay and now - (lastAt or -9) < 3 then return end
  lastSay, lastAt = t, now
  if where ~= "chat" and ns.Toasts and ns.Toasts.Say then local ok, done = pcall(ns.Toasts.Say, t); if ok and done then return end end
  if _G.DEFAULT_CHAT_FRAME and _G.DEFAULT_CHAT_FRAME.AddMessage then _G.DEFAULT_CHAT_FRAME:AddMessage("|cffb8a5ffMentor|r  " .. t) end
end
-- true only when the game call gave a plain true; a hidden (secret) answer counts as no, and is never compared (comparing a secret errors)
function A.Yes(f, ...) local r = A.Safe(f, ...); if A.IsSecret(r) then return false end return r == true end
function A.Num(v) if A.IsSecret(v) then return nil end return tonumber(v) end
function A.Str(v) if A.IsSecret(v) then return nil end if type(v) == "string" then return v end return nil end
-- Forever characters have a first and a last name, and a letter needs both ("Byrds" alone is unknown to the mailbox)
function A.FullName(u) local n = type(_G.GetUnitName) == "function" and A.Str(A.Safe(_G.GetUnitName, u, true)) or nil; if not n or n == "" then n = A.Str(A.Safe(_G.UnitName, u)) end return n end
function A.Now() return (_G.GetTime and GetTime()) or 0 end

function A.InCombat() return _G.InCombatLockdown and InCombatLockdown() and true or false end
-- 5.0.826: move a bar that holds cast buttons. The game locks such a bar when a fight starts and then refuses even to let go of it (it stuck to the mouse and the refusal was written down as an error),
-- so a drag that is still going on ends by itself just before the lock: h is the piece under the mouse, its own OnDragStop puts the bar down and saves the place.
local dragH
function A.Drag(f, h)
  f:StartMoving(); dragH = h or f
  if not A.dragOn then A.dragOn = true; ns.Ev.On("PLAYER_REGEN_DISABLED", "draglock", function() local x = dragH; dragH = nil; local fn = x and x.GetScript and x:GetScript("OnDragStop"); if fn then fn(x) end end) end
end
function A.AddonLoaded(name)
  local f = (_G.C_AddOns and _G.C_AddOns.IsAddOnLoaded) or _G.IsAddOnLoaded
  local r = A.Safe(f, name); return r == true or r == 1
end

-- ---- 5.0.754: old game calls under one roof. This game version dropped many plain calls (GetItemInfo, GetSpellInfo, GetMerchantItemInfo ...) for ones in C_Item, C_Spell and C_MerchantFrame.
-- A feature that asked only the old way got nothing and said nothing. A.Old.Name(...) uses the old call when the game has it, else the new one, and answers in the old order. nil when there is neither. ----
local NEW = {}
local function viaItem(k) return function(...) local C = _G.C_Item; if C and C[k] then return C[k](...) end end end
for _, k in ipairs({ "GetItemInfo", "GetItemInfoInstant", "GetItemCount", "GetItemQualityColor", "GetItemSpell", "IsEquippedItem" }) do NEW[k] = viaItem(k) end
function NEW.GetItemIcon(it)
  local C = _G.C_Item; if not C then return end
  if C.GetItemIconByID then local ic = C.GetItemIconByID(it); if ic then return ic end end
  if C.GetItemInfoInstant then return (select(5, C.GetItemInfoInstant(it))) end
end
function NEW.GetSpellInfo(sp, rank)
  local C = _G.C_Spell; if not (C and C.GetSpellInfo) or sp == nil then return end
  local t = C.GetSpellInfo(type(rank) == "string" and rank ~= "" and (sp .. "(" .. rank .. ")") or sp)
  if type(t) == "table" then return t.name, nil, t.iconID, t.castTime, t.minRange, t.maxRange, t.spellID, t.originalIconID end
end
function NEW.GetSpellTexture(sp) local C = _G.C_Spell; if C and C.GetSpellTexture and sp ~= nil then return C.GetSpellTexture(sp) end end
function NEW.GetSpellLink(sp, rank) local C = _G.C_Spell; if C and C.GetSpellLink and sp ~= nil then return C.GetSpellLink(type(rank) == "string" and rank ~= "" and (sp .. "(" .. rank .. ")") or sp) end end
function NEW.GetSpellCooldown(sp) local C = _G.C_Spell; local t = C and C.GetSpellCooldown and sp ~= nil and C.GetSpellCooldown(sp); if type(t) == "table" then return t.startTime, t.duration, t.isEnabled, t.modRate end end
function NEW.GetMerchantItemInfo(i)
  local C = _G.C_MerchantFrame; local t = C and C.GetItemInfo and C.GetItemInfo(i)
  if type(t) == "table" then return t.name, t.texture, t.price, t.stackCount, t.numAvailable, t.isPurchasable, t.isUsable, t.hasExtendedCost, t.currencyID, t.spellID end
end
function NEW.GetCoinTextureString(c) local C = _G.C_CurrencyInfo; if C and C.GetCoinTextureString then return C.GetCoinTextureString(c) end return A.Money(c, "colour") end
function NEW.SendChatMessage(...) local C = _G.C_ChatInfo; if C and C.SendChatMessage then return C.SendChatMessage(...) end end
A.Old = setmetatable({}, { __index = function(_, k) local f = _G[k]; if type(f) == "function" then return f end return NEW[k] end })
function A.OldMissing() local L = {}; for k in pairs(NEW) do if type(_G[k]) ~= "function" then L[#L + 1] = k end end table.sort(L); return L end      -- which plain calls this game does not have (Error check)

-- item facts as one table (nil when the game has not loaded the item yet; it is asked to load it)
function A.ItemInfo(item)
  if item == nil then return nil end
  local fn = (_G.C_Item and _G.C_Item.GetItemInfo) or _G.GetItemInfo
  local ok, name, link, quality, ilvl, minLevel, typ, sub, stack, loc, icon, sell, classID, subID = pcall(fn, item)
  if ok and type(name) == "table" then      -- 5.0.386: some clients hand back one table
    local t = name; name, link, quality, ilvl, minLevel, typ, sub, stack, loc, icon, sell, classID, subID = t.itemName or t.name, t.itemLink or t.link, t.itemQuality or t.quality, t.itemLevel or t.ilvl, t.itemMinLevel or t.minLevel, t.itemType or t.type, t.itemSubType or t.sub, t.itemStackCount or t.stack, t.itemEquipLoc or t.loc, t.itemTexture or t.icon, t.sellPrice or t.sell, t.classID, t.subclassID or t.subID
  end
  if not ok then name = nil end
  if type(name) ~= "string" then
    local id = tonumber(item) or (type(item) == "string" and tonumber(item:match("item:(%d+)")))
    if id and _G.C_Item and _G.C_Item.RequestLoadItemDataByID then pcall(_G.C_Item.RequestLoadItemDataByID, id) end
    return nil
  end
  return { name = name, link = link, quality = A.Num(quality) or 1, ilvl = A.Num(ilvl) or 0, minLevel = A.Num(minLevel) or 0, type = typ, sub = sub, stack = A.Num(stack) or 1,
    loc = loc, icon = icon, sell = A.Num(sell) or 0, classID = A.Num(classID), subID = A.Num(subID) }
end
-- 5.0.755: how high Mentor's icons sit on the world map. The game draws the parts of a zone you have explored as a layer of its own (near level 2000), over the map picture; icons under it are there but
-- cannot be seen. So: the level the game gives its own map icons, and above OpenMap's art when that addon runs (it was the only case that worked). Second answer: where the number came from.
function A.MapLevel()
  local M = _G.WorldMapFrame; local canvas = M and M.ScrollContainer and M.ScrollContainer.Child
  local base = canvas and tonumber((A.Safe(canvas.GetFrameLevel, canvas))) or 1
  local lv, how = base + 2000, "guess"
  local L = M and M.GetPinFrameLevelsManager and A.Safe(M.GetPinFrameLevelsManager, M)
  if type(L) == "table" and type(L.GetValidFrameLevel) == "function" then
    local v = A.Num((A.Safe(L.GetValidFrameLevel, L, "PIN_FRAME_LEVEL_AREA_POI"))); if v and v > base then lv, how = v, "game" end
  end
  local O = rawget(_G, "OpenMapAPI"); local top = type(O) == "table" and O.ArtTopLevel and A.Num((A.Safe(O.ArtTopLevel)))
  if top and top + 6 > lv then lv, how = top + 6, "OpenMap" end
  return math.min(9000, lv), how
end
-- is the mouse on this frame? (5.0.685) This game version no longer has the old MouseIsOver function, only the frame's own IsMouseOver
function A.Over(f, top, bottom, left, right)
  if type(f) ~= "table" then return false end
  if f.IsMouseOver then local ok, v = pcall(f.IsMouseOver, f, top or 0, bottom or 0, left or 0, right or 0); if ok then return not A.IsSecret(v) and v == true end end
  local o = _G.MouseIsOver; return o and o(f, top, bottom, left, right) and true or false
end
function A.ItemCount(id)
  local fn = (_G.C_Item and _G.C_Item.GetItemCount) or _G.GetItemCount
  return A.Num(A.Safe(fn, id)) or 0
end
function A.ItemFast(link)   -- id, type, subtype, equip slot, icon, classID, subclassID without needing the item cached
  local fn = (_G.C_Item and _G.C_Item.GetItemInfoInstant) or _G.GetItemInfoInstant
  return A.Safe(fn, link)
end
-- fn(bag, slot, info) for every filled bag slot; info = { id, link, count, quality, icon, noValue, locked }
A.TOPBAG = tonumber(_G.NUM_TOTAL_EQUIPPED_BAG_SLOTS) or 4      -- 5.0.845: this game has a fifth bag slot
function A.EachBagSlot(fn, only)      -- only = one bag id, such as the keyring (-1)
  local C = _G.C_Container
  for bag = only or 0, only or A.TOPBAG do
    local n = (C and C.GetContainerNumSlots and A.Safe(C.GetContainerNumSlots, bag)) or (_G.GetContainerNumSlots and A.Safe(_G.GetContainerNumSlots, bag)) or 0
    for slot = 1, (tonumber(n) or 0) do
      local info
      if C and C.GetContainerItemInfo then
        local r = A.Safe(C.GetContainerItemInfo, bag, slot)
        if type(r) == "table" then info = { id = r.itemID, link = r.hyperlink, count = r.stackCount or 1, quality = r.quality, icon = r.iconFileID, noValue = r.hasNoValue, locked = r.isLocked } end
      elseif _G.GetContainerItemInfo then
        local icon, count, locked, quality, _, _, link, _, noValue, id = A.Safe(_G.GetContainerItemInfo, bag, slot)
        if link then info = { id = id, link = link, count = count or 1, quality = quality, icon = icon, noValue = noValue, locked = locked } end
      end
      if info and info.link then pcall(fn, bag, slot, info) end
    end
  end
end
-- 12g 34s 56c (plain) or with coin colours when style == "colour"
function A.Money(c, style)
  c = math.floor(tonumber(c) or 0)
  local g, s, k = math.floor(c / 10000), math.floor(c / 100) % 100, c % 100
  if style == "icons" then   -- 5.0.322: the game's own coin pictures after each number (tooltips)
    local t = {}
    if g > 0 then t[#t + 1] = g .. "|TInterface\\MoneyFrame\\UI-GoldIcon:0:0:2:0|t" end
    if s > 0 or g > 0 then t[#t + 1] = s .. "|TInterface\\MoneyFrame\\UI-SilverIcon:0:0:2:0|t" end
    t[#t + 1] = k .. "|TInterface\\MoneyFrame\\UI-CopperIcon:0:0:2:0|t"
    return table.concat(t, " ")
  end
  if style == "colour" then
    local t = {}
    if g > 0 then t[#t + 1] = "|cffffd100" .. g .. "g|r" end
    if s > 0 or g > 0 then t[#t + 1] = "|cffc0c0c0" .. s .. "s|r" end
    t[#t + 1] = "|cffc87533" .. k .. "c|r"
    return table.concat(t, " ")
  end
  local t = {}
  if g > 0 then t[#t + 1] = g .. "g" end
  if s > 0 or g > 0 then t[#t + 1] = s .. "s" end
  t[#t + 1] = k .. "c"
  return table.concat(t, " ")
end
function A.SpellName(spell)
  local C = _G.C_Spell
  if C and C.GetSpellInfo then local r = A.Safe(C.GetSpellInfo, spell); if type(r) == "table" then return r.name end end
  return A.Str((A.Safe(_G.GetSpellInfo, spell)))
end
function A.SpellIcon(spell)
  local C = _G.C_Spell
  if C and C.GetSpellInfo then local r = A.Safe(C.GetSpellInfo, spell); if type(r) == "table" then return r.iconID end end
  local _, _, icon = A.Safe(_G.GetSpellInfo, spell); return icon
end
function A.SpellKnown(id)
  local r = A.Safe(_G.IsPlayerSpell, id)
  if r == nil then r = A.Safe(_G.IsSpellKnown, id) end
  return r == true      -- false when unknown or the game would not say
end
-- the lines of a game tooltip for an item link ("hyperlink") or a bag slot ("bag", bag, slot): { { text, rtext, red } ... }, read through one hidden tooltip
-- a character's name in the colour of its class: text, and the class as the game's key ("WARLOCK") or its name ("Warlock"). An unknown class leaves the text as it is.
local classKey
function A.ClassText(text, class)
  text = tostring(text or "?"); if type(class) ~= "string" or class == "" then return text end
  local RC = _G.RAID_CLASS_COLORS; if type(RC) ~= "table" then return text end
  local c = RC[class] or RC[class:upper()]
  if not c then      -- a translated class name
    if not classKey then classKey = {}; for _, L in ipairs({ _G.LOCALIZED_CLASS_NAMES_MALE or {}, _G.LOCALIZED_CLASS_NAMES_FEMALE or {} }) do for k, v in pairs(L) do classKey[v] = k end end end
    c = classKey[class] and RC[classKey[class]]
  end
  if type(c) ~= "table" or type(c.r) ~= "number" then return text end
  return ("|cff%02x%02x%02x%s|r"):format(math.floor(c.r * 255 + .5), math.floor(c.g * 255 + .5), math.floor(c.b * 255 + .5), text)
end
-- a Warlock's Grimoire: which demon learns it, its icon, the spell and the rank. nil for any other item name.
local BOOK = { Firebolt = "Imp", ["Blood Pact"] = "Imp", ["Fire Shield"] = "Imp", ["Phase Shift"] = "Imp",
  Torment = "Voidwalker", Sacrifice = "Voidwalker", Suffering = "Voidwalker", ["Consume Shadows"] = "Voidwalker",
  ["Lash of Pain"] = "Succubus", ["Soothing Kiss"] = "Succubus", Seduction = "Succubus", ["Lesser Invisibility"] = "Succubus",
  ["Devour Magic"] = "Felhunter", ["Tainted Blood"] = "Felhunter", Paranoia = "Felhunter", ["Spell Lock"] = "Felhunter",
  Cleave = "Felguard", Anguish = "Felguard", Intercept = "Felguard", ["Demonic Frenzy"] = "Felguard" }
A.DEMONICON = { Imp = "Interface\\Icons\\Spell_Shadow_SummonImp", Voidwalker = "Interface\\Icons\\Spell_Shadow_SummonVoidWalker", Succubus = "Interface\\Icons\\Spell_Shadow_SummonSuccubus",
  Felhunter = "Interface\\Icons\\Spell_Shadow_SummonFelHunter", Felguard = "Interface\\Icons\\Spell_Shadow_SummonFelGuard" }
function A.PetBook(name)
  local spell = type(name) == "string" and not A.IsSecret(name) and name:match("^Grimoire of (.+)$"); if not spell then return nil end
  local rank = tonumber(spell:match("%(Rank (%d+)%)")); spell = spell:gsub("%s*%(.-%)%s*$", "")
  local pet = BOOK[spell]; if not pet then return nil end
  return pet, A.DEMONICON[pet], spell, rank
end
local scanTip
function A.ScanTooltip(kind, a, b)
  if not scanTip then
    if not _G.CreateFrame then return nil end
    local ok, t = pcall(CreateFrame, "GameTooltip", "AM5ScanTip", nil, "GameTooltipTemplate"); if not ok or not t then return nil end
    scanTip = t
  end
  if kind == "bag" and (type(a) ~= "number" or type(b) ~= "number") then return nil end   -- a bag slot needs both numbers: the game raises an error (not just a false) for nil
  if kind ~= "bag" and type(a) ~= "string" then return nil end
  pcall(scanTip.SetOwner, scanTip, UIParent, "ANCHOR_NONE"); pcall(scanTip.ClearLines, scanTip)
  local ok
  if kind == "bag" then ok = pcall(scanTip.SetBagItem, scanTip, a, b) else ok = pcall(scanTip.SetHyperlink, scanTip, a) end
  if not ok then return nil end
  local n = tonumber((A.Safe(scanTip.NumLines, scanTip))) or 0
  if n < 1 then return nil end
  local lines = {}
  for i = 1, n do
    local l, r = _G["AM5ScanTipTextLeft" .. i], _G["AM5ScanTipTextRight" .. i]
    local lt = l and l.GetText and A.Safe(l.GetText, l); local rt = r and r.GetText and A.Safe(r.GetText, r)
    local red = false
    local function isRed(x, y, z) return type(x) == "number" and type(y) == "number" and type(z) == "number" and x > .85 and y < .3 and z < .3 end
    if l and l.GetTextColor and type(lt) == "string" and lt ~= "" then red = isRed(A.Safe(l.GetTextColor, l)) end
    if not red and r and r.GetTextColor and type(rt) == "string" and rt ~= "" then red = isRed(A.Safe(r.GetTextColor, r)) end
    lines[#lines + 1] = { text = type(lt) == "string" and lt or "", rtext = type(rt) == "string" and rt or nil, red = red }
  end
  pcall(scanTip.Hide, scanTip)
  return lines
end

ns.Mark("Core/Api")

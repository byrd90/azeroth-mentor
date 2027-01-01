-- RollWin (ported from the 4.6 LootRoll): Mentor's own loot roll window. It replaces the game's roll frames (when the module is on and no other addon already draws them)
-- and shows, for each item: its picture, name, level, slot and bind type, a verdict (upgrade / not an upgrade / can't use) from Mentor's gear comparison, the item's stats
-- against what you wear now, and which button to press. The buttons roll exactly like the game's own (RollOnLoot). Nothing is rolled for you.
-- After you choose, the row stays and shows what the group chose, their roll numbers, who is still to choose and the winner.
-- Idle cost: one event (START_LOOT_ROLL) registered by the module. The other roll events and the 0.1 s timer exist only while a roll is on screen.
local ns = AzerothMentor5NS
local function P46() local p, o = AzerothMentor5DB.parked46 or {}, _G.MentorNextDB; return setmetatable({}, { __index = function(_, k) if p[k] ~= nil then return p[k] end if type(o) == "table" then return o[k] end end }) end   -- 4.6 data: the parked copy, else the 4.6 file itself (the park has a size cap)
local LR = {}
ns.RollWin = LR
local S, A, W = ns.Settings, ns.Api, ns.Window

local CW, PAD = 346, 8          -- row width, padding
local MAXROWS = 4
local TEX = "Interface\\Buttons\\UI-GroupLoot-"
local function opt(k) return S.Get("rollwin", k) end
LR.Opt = opt

-- another addon that already draws the roll window: Mentor leaves the game's frames to it unless the player asked otherwise
local OTHERS = { { "ElvUI", "ElvUI" }, { "XLoot", "XLoot" }, { "XLootGroup", "XLoot Group" }, { "EllesmereUILoot", "EllesmereUI loot" }, { "LootRollFrames", "Loot Roll Frames" } }
function LR.OtherAddon() for _, e in ipairs(OTHERS) do if A.AddonLoaded(e[1]) then return e[2] end end return nil end
function LR.Replacing()
  if not ns.Modules.IsOn("rollwin") then return false end
  if LR.OtherAddon() and not opt("replaceOther") then return false end
  return true
end

local function P(f, ...) return A.Safe(f, ...) end
local function secret(v) return A.IsSecret(v) end
local STATFALL = { STR = "Strength", AGI = "Agility", STA = "Stamina", INT = "Intellect", SPI = "Spirit", ARMOR = "Armor" }
local function statName(k) local g = ns.Gear; local t = g and g.STATLABEL; return (t and t[k]) or STATFALL[k] or k end
local function num(v)
  v = tonumber(v) or 0
  if math.abs(v - math.floor(v + .5)) < .05 then return tostring(math.floor(v + .5)) end
  return ("%.1f"):format(v)
end
local function nameOf(link) return type(link) == "string" and link:match("%[(.-)%]") or nil end
local function itemIdOf(link) return type(link) == "string" and link:match("item:(%d+)") or nil end
-- 5.0.491: whether a loot-history entry is you is decided by its NAME; the game's own "is me" flag came out wrong on this client (your roll and the winner's were swapped)
local function isMeName(name, flag)
  if type(name) == "string" then local me = (function() local n = _G.UnitName and _G.UnitName("player"); return type(n) == "string" and n or nil end)(); if me then return (name:gsub("%-.+$", "")) == me end end
  return flag == true
end
local function myName() local n = P(_G.UnitName, "player"); return type(n) == "string" and n or nil end
-- 5.0.540: your own entry under the name the game used for it (with a realm, or with extra words after your name): it is "You", never a second row beside it
local function isMine(who)
  local me = myName(); if not (me and type(who) == "string") then return false end
  if who == me then return true end
  local bare = who:gsub("%-.+$", ""); if bare == me then return true end
  return bare:sub(1, #me + 1) == me .. " "
end
local function myVote(r) for _, w in ipairs(r.voteOrder) do if isMine(w) then return r.votes[w] end end return r.votes[myName() or ""] end

-- the verdict, the colour to paint it and the button to press
function LR.Judge(link, info)
  local G = ns.Gear
  local c = (G and G.Compare and type(link) == "string") and G.Compare(link) or nil
  local out = { r = .75, g = .75, b = .75, best = "greed" }
  local canNeed, canGreed = info.canNeed, info.canGreed
  if not c or c.kind == "pending" then
    out.text = c and "Reading the item..." or "Not a weapon or armor Mentor compares."; out.pending = c ~= nil
    out.how = canGreed and "Greed to keep a chance at it, Pass to leave it." or "Pass"
    return out, c
  end
  local old = nameOf(c.vsLink)
  local ur = (G.UpgradeRGB and G.UpgradeRGB()) or .3
  if c.kind == "upgrade" and c.close then
    out.text = ("Close call: +%d%%%s, but it gives up something you value."):format(math.floor((c.pct or 0) + .5), old and (" over " .. old) or "")
    out.r, out.g, out.b = 1, .7, .35; out.best = canNeed and "need" or "greed"; out.how = "Your call: Need if you want it."
  elseif c.kind == "upgrade" then
    out.text = ("UPGRADE: +%d%%%s"):format(math.floor((c.pct or 0) + .5), old and (" over " .. old) or "")
    out.r, out.g, out.b = ur, 1, .3; out.best = canNeed and "need" or "greed"; out.how = canNeed and "Press NEED." or "You can only Greed it."
  elseif c.kind == "empty" then
    out.text = "UPGRADE: it fills an empty slot."
    out.r, out.g, out.b = ur, 1, .3; out.best = canNeed and "need" or "greed"; out.how = canNeed and "Press NEED." or "You can only Greed it."
  elseif c.kind == "equal" then
    out.text = "About the same as what you wear." .. (old and (" (" .. old .. ")") or ""); out.r, out.g, out.b = .9, .85, .5; out.how = "Press GREED."
  elseif c.kind == "downgrade" then
    out.text = c.vs and "Not an upgrade for you." .. (old and (" You wear " .. old .. ".") or "") or (c.text or "Not an upgrade for you.")
    out.r, out.g, out.b = 1, .45, .4; out.how = "Press GREED (or PASS)."
  elseif c.kind == "later" then
    out.text = c.text or "Not usable yet. Keep it for later."; out.r, out.g, out.b = .95, .8, .3; out.how = "Press GREED."
  elseif c.kind == "cant" then
    out.text = c.text or "You can't use this."; out.r, out.g, out.b = 1, .45, .4; out.how = "Press GREED (or PASS)."
  elseif c.kind == "skip" then
    -- 5.0.543: trinkets and relics work by their effect, which a stat score cannot judge: everyone who can use it should Need
    out.text = (c.text or "Mentor does not compare this one.") .. " Everyone who can use it should Need."; out.r, out.g, out.b = .55, .85, 1
    out.best = canNeed and "need" or "greed"; out.how = canNeed and "Press NEED: its effect is the point." or "You can only Greed it."
  else
    out.text = "Not a weapon or armor, so there is no upgrade to compare."; out.how = "Press GREED to try for it, PASS to leave it."
  end
  if not canGreed and out.best == "greed" then out.best = "pass"; out.how = "Press PASS." end
  return out, c
end

-- stat lines: new value, and the change against what you wear (green better, red worse)
function LR.StatLines(link, c)
  local G = ns.Gear; if not (G and G.Read and type(link) == "string") then return nil end
  local st = G.Read(link); if type(st) ~= "table" then return nil, true end
  local old = {}
  if c and c.vsLink then local o = G.Read(c.vsLink); if type(o) == "table" then old = o end end
  if c and c.vsLink2 then local o2 = G.Read(c.vsLink2); if type(o2) == "table" then for k, v in pairs(o2) do old[k] = (old[k] or 0) + v end end end
  local keys, seen = {}, {}
  for k, v in pairs(st) do if type(v) == "number" and v ~= 0 and not seen[k] then seen[k] = true; keys[#keys + 1] = k end end
  for k, v in pairs(old) do if type(v) == "number" and v ~= 0 and not seen[k] then seen[k] = true; keys[#keys + 1] = k end end
  local hasOld = next(old) ~= nil
  table.sort(keys, function(a, b)
    local da, db = math.abs((st[a] or 0) - (old[a] or 0)), math.abs((st[b] or 0) - (old[b] or 0))
    if da ~= db then return da > db end
    return (st[a] or 0) > (st[b] or 0)
  end)
  local out = {}
  for i = 1, math.min(#keys, tonumber(opt("nstats")) or 6) do
    local k = keys[i]; local nv, ov = st[k] or 0, old[k] or 0
    local d = nv - ov
    local line = ("%s %s"):format(num(nv), statName(k):lower())
    if hasOld and math.abs(d) >= .05 then line = line .. ((d > 0) and ("  |cff55ee55+" .. num(d) .. "|r") or ("  |cffff6655" .. num(d) .. "|r")) end
    out[#out + 1] = line
  end
  return out
end

-- ---------- the window ----------
local frame, rows, active = nil, {}, {}   -- active: rollID -> row

local function ensure()
  if frame then return frame end
  frame = W.New({ key = "lootroll", title = "Loot roll", w = CW + 16, h = 60, y = 150 })
  frame.noMini = true
  return frame
end

local function fs(parent, font, w, wrap)
  local t = parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlightSmall"); t:SetJustifyH("LEFT"); t:SetWidth(w); t:SetWordWrap(wrap and true or false); return t
end
local function newRow()
  local f = ensure()
  local r = CreateFrame("Frame", nil, f.body)
  r:SetSize(CW, 100); r:EnableMouse(true)
  r.bg = W.fill(r, "BACKGROUND", "panel", .96); r.bg:SetAllPoints()
  r:SetScript("OnMouseUp", function(s, btn) if btn == "RightButton" and s.chosen and s.rollID then LR.Done(s.rollID) end end)   -- close a finished roll early
  r.bar = W.fill(r, "BORDER", "accent"); r.bar:SetPoint("TOPLEFT", 4, 0); r.bar:SetPoint("TOPRIGHT", -4, 0); r.bar:SetHeight(2)
  r.ib = CreateFrame("Button", nil, r); r.ib:SetSize(38, 38); r.ib:SetPoint("TOPLEFT", PAD, -8)
  r.edge = r.ib:CreateTexture(nil, "BACKGROUND"); r.edge:SetPoint("TOPLEFT", -2, 2); r.edge:SetPoint("BOTTOMRIGHT", 2, -2); r.edge:SetColorTexture(1, 1, 1, 1)
  r.icon = r.ib:CreateTexture(nil, "ARTWORK"); r.icon:SetAllPoints(); r.icon:SetTexCoord(.08, .92, .08, .92)
  r.count = r.ib:CreateFontString(nil, "OVERLAY", "NumberFontNormal"); r.count:SetPoint("BOTTOMRIGHT", -2, 2)
  r.ib:SetScript("OnEnter", function(s) if r.link and GameTooltip then GameTooltip:SetOwner(s, "ANCHOR_RIGHT"); pcall(GameTooltip.SetHyperlink, GameTooltip, r.link); GameTooltip:Show() end end)
  r.ib:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
  r.name = fs(r, "GameFontNormal", CW - 38 - PAD * 3); r.name:SetPoint("TOPLEFT", r.ib, "TOPRIGHT", 8, -1)
  r.info = fs(r, "GameFontDisableSmall", CW - 38 - PAD * 3); r.info:SetPoint("TOPLEFT", r.name, "BOTTOMLEFT", 0, -3)
  -- 5.0.822: a strip of its own under the item: "Equipped" with what you wear in that slot, then "Bags" with everything you carry for it (an unlabelled picture at the edge said neither)
  r.gs = CreateFrame("Frame", nil, r); r.gs:SetSize(CW - PAD * 2, 30); r.gs.bg = W.fill(r.gs, "BACKGROUND", "inset"); r.gs.bg:SetAllPoints()
  r.gs.ed = r.gs:CreateTexture(nil, "BORDER"); r.gs.ed:SetPoint("TOPLEFT"); r.gs.ed:SetPoint("BOTTOMLEFT"); r.gs.ed:SetWidth(3)
  r.gs.a = fs(r.gs, "GameFontHighlightSmall", 60); r.gs.a:SetPoint("LEFT", 9, 0); r.gs.a:SetText("Equipped"); r.gs.a:SetTextColor(.62, .66, .74)
  r.gs.b = fs(r.gs, "GameFontHighlightSmall", 150); r.gs.b:SetTextColor(.62, .66, .74)
  r.gs.more = fs(r.gs, "GameFontHighlightSmall", 30); r.gs.more:SetTextColor(.62, .66, .74); r.bt = {}
  r.wt = {}      -- 5.0.554: what you wear in the slot this item goes in, drawn like the Me page: the picture with its quality edge and item level, or a dim empty tile
  for i = 1, 2 do
    local t = CreateFrame("Button", nil, r); t:SetSize(24, 24)
    t:SetParent(r.gs); if i == 1 then t:SetPoint("LEFT", r.gs, "LEFT", 68, 0) else t:SetPoint("LEFT", r.wt[1], "RIGHT", 3, 0) end
    t.bd = t:CreateTexture(nil, "BACKGROUND"); t.bd:SetAllPoints(); t.bd:SetColorTexture(.22, .23, .27, 1)
    t.ic = t:CreateTexture(nil, "ARTWORK"); t.ic:SetPoint("TOPLEFT", 2, -2); t.ic:SetPoint("BOTTOMRIGHT", -2, 2); t.ic:SetTexCoord(.08, .92, .08, .92)
    t.il = t:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall"); t.il:SetPoint("BOTTOMRIGHT", -2, 2)
    t:SetScript("OnEnter", function(x)
      if not GameTooltip then return end
      GameTooltip:SetOwner(x, "ANCHOR_LEFT")
      if x.am5Has and x.am5Worn then pcall(GameTooltip.SetInventoryItem, GameTooltip, "player", x.am5Worn) else GameTooltip:SetText(x.am5WornName or "Empty slot"); GameTooltip:AddLine("Nothing worn here.", 1, 1, 1) end
      GameTooltip:Show()
    end)
    t:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    t:Hide(); r.wt[i] = t
  end
  r.verdict = fs(r, "GameFontNormal", CW - PAD * 2, true); r.verdict.amBig = true
  r.stats = fs(r, "GameFontHighlightSmall", (CW - PAD * 2) / 2); r.stats2 = fs(r, "GameFontHighlightSmall", (CW - PAD * 2) / 2)
  r.gives = fs(r, "GameFontHighlightSmall", CW - PAD * 2)
  r.good = fs(r, "GameFontHighlightSmall", CW - PAD * 2, true)
  r.price = fs(r, "GameFontHighlightSmall", CW - PAD * 2)
  r.how = fs(r, "GameFontNormal", CW - PAD * 2, true); r.how.amBig = true
  r.others = fs(r, "GameFontHighlightSmall", CW - PAD * 2, true)
  -- the result table: crown, roll number (right-aligned), name, choice, each its own column so every row lines up
  r.oC = fs(r, "GameFontHighlightSmall", 14); r.oN = fs(r, "GameFontHighlightSmall", 26); r.oN:SetJustifyH("RIGHT")
  r.oW = fs(r, "GameFontHighlightSmall", 160); r.oK = fs(r, "GameFontHighlightSmall", 90)
  r.foot = fs(r, "GameFontHighlightSmall", CW - PAD * 2, true)
  r.tbg = r:CreateTexture(nil, "ARTWORK"); r.tbg:SetHeight(4); r.tbg:SetPoint("BOTTOMLEFT", PAD, 6); r.tbg:SetPoint("BOTTOMRIGHT", -PAD, 6); r.tbg:SetColorTexture(1, 1, 1, .08)
  r.tfill = r:CreateTexture(nil, "OVERLAY"); r.tfill:SetHeight(4); r.tfill:SetPoint("BOTTOMLEFT", PAD, 6)
  r.btns = {}
  for _, def in ipairs({ { "need", "Need", "Dice", 1 }, { "greed", "Greed", "Coin", 2 }, { "de", "Disenchant", "DE", 3 }, { "tm", "Transmog", "Coin", 4 }, { "pass", "Pass", "Pass", 0 } }) do
    local b = W.Button(r, def[2], nil, 60, 22)
    b.ic = b:CreateTexture(nil, "OVERLAY"); b.ic:SetTexture(TEX .. def[3] .. "-Up"); b.ic:SetSize(14, 14); b.ic:SetPoint("LEFT", 4, 0)
    b.kind, b.rtype = def[1], def[4]
    b:HookScript("OnEnter", function(s)
      if not GameTooltip then return end
      GameTooltip:SetOwner(s, "ANCHOR_TOP"); GameTooltip:SetText(s.tipTitle or s.kind)
      if s.tipText then GameTooltip:AddLine(s.tipText, 1, 1, 1, true) end
      GameTooltip:Show()
    end)
    b:HookScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    r.btns[def[1]] = b
  end
  return r
end

local NAMES = { need = "Need", greed = "Greed", de = "Disenchant", tm = "Transmog", pass = "Pass" }
local TIPS = { need = "Roll Need: you want it to use it.", greed = "Roll Greed: you only want it if nobody needs it.", de = "Roll Disenchant: turn it into enchanting materials.", tm = "Roll for the look (transmog).", pass = "Pass: do not roll on this item." }

local WORN = { HEAD = { 1 }, NECK = { 2 }, SHOULDER = { 3 }, BODY = { 4 }, CHEST = { 5 }, ROBE = { 5 }, WAIST = { 6 }, LEGS = { 7 }, FEET = { 8 }, WRIST = { 9 }, HAND = { 10 }, FINGER = { 11, 12 }, TRINKET = { 13, 14 },
  CLOAK = { 15 }, WEAPON = { 16, 17 }, SHIELD = { 17 }, ["2HWEAPON"] = { 16 }, WEAPONMAINHAND = { 16 }, WEAPONOFFHAND = { 17 }, HOLDABLE = { 17 }, RANGED = { 18 }, RANGEDRIGHT = { 18 }, THROWN = { 18 }, RELIC = { 18 }, TABARD = { 19 } }
local EMPTYTEX = "Interface\\PaperDoll\\UI-Backpack-EmptySlot"
-- paints the worn-slot tiles of a row; returns how many slots there are and how many of them are empty
local function paintWorn(r, loc, slotName)
  local ids = type(loc) == "string" and WORN[loc:gsub("^INVTYPE_", "")] or nil
  local shown, empty = 0, 0
  for i = 1, 2 do
    local t = r.wt and r.wt[i]
    if t then
      local id = opt("worn") and ids and ids[i] or nil
      if not id then t:Hide()
      else
        shown = shown + 1
        local lk = _G.GetInventoryItemLink and A.Safe(_G.GetInventoryItemLink, "player", id)
        t.am5Worn, t.am5WornName = id, slotName
        if type(lk) == "string" and not A.IsSecret(lk) then
          local info = A.ItemInfo(lk)
          local tex = (_G.GetInventoryItemTexture and A.Safe(_G.GetInventoryItemTexture, "player", id)) or (info and info.icon)
          local q = info and info.quality or 1
          local c = _G.ITEM_QUALITY_COLORS and _G.ITEM_QUALITY_COLORS[q] or { r = .6, g = .6, b = .6 }
          t.am5Has = true
          t.ic:SetTexture(tex); t.ic:SetDesaturated(false); t.ic:SetAlpha(1); t.bd:SetColorTexture(c.r, c.g, c.b, 1)
          local il = info and info.ilvl or 0
          if il <= 0 then   -- same source as the Me page: the item level of the worn piece
            local f = (_G.C_Item and _G.C_Item.GetDetailedItemLevelInfo) or _G.GetDetailedItemLevelInfo
            local v = f and A.Safe(f, lk); if type(v) == "number" and not A.IsSecret(v) then il = v end
          end
          t.il:SetText(il > 0 and il or ""); t.il:SetTextColor(c.r, c.g, c.b)
        else
          empty = empty + 1
          t.am5Has = false
          t.ic:SetTexture(EMPTYTEX); t.ic:SetDesaturated(true); t.ic:SetAlpha(.35); t.bd:SetColorTexture(.22, .23, .27, 1); t.il:SetText("")
        end
        t:Show()
      end
    end
  end
  return shown, empty
end
-- what you carry for the same slot, best item level first: { link, icon, q, il, bag, slot, kind }
local function bagItems(loc, skip)
  local ids = type(loc) == "string" and WORN[loc:gsub("^INVTYPE_", "")] or nil; local out = {}; if not ids then return out end
  A.EachBagSlot(function(bag, slot, info)
    if type(info.link) ~= "string" or A.IsSecret(info.link) then return end
    local _, _, _, l2 = A.ItemFast(info.link); local w = type(l2) == "string" and WORN[l2:gsub("^INVTYPE_", "")]; if not w then return end
    local same; for _, a in ipairs(ids) do for _, b in ipairs(w) do if a == b then same = true end end end; if not same then return end
    local it = A.ItemInfo(info.link); local il = it and it.ilvl or 0; local c = ns.Gear and ns.Gear.Compare and A.Safe(ns.Gear.Compare, info.link)
    out[#out + 1] = { link = info.link, icon = info.icon, q = info.quality or it and it.quality or 1, il = il, bag = bag, slot = slot, kind = type(c) == "table" and c.kind or nil }
  end)
  table.sort(out, function(a, b) if a.il ~= b.il then return a.il > b.il end return a.link < b.link end)
  return out
end
LR.BagItems = bagItems
local function paintBags(r, loc, nWorn)
  local ids = type(loc) == "string" and WORN[loc:gsub("^INVTYPE_", "")]; local show = ids and (opt("worn") or opt("bags")) and true or false
  r.gs.on = show; if not show then return end
  local list = opt("bags") and bagItems(loc) or {}
  r.gs.a:SetShown(nWorn > 0)
  local x = nWorn > 0 and 68 + nWorn * 27 + 12 or 9
  r.gs.b:ClearAllPoints(); r.gs.b:SetPoint("LEFT", x, 0); r.gs.b:SetShown(opt("bags") and true or false); r.gs.b:SetText(#list > 0 and "Bags" or "Bags: none for this slot")
  x = x + 34; local w = CW - PAD * 2; local fit = math.max(1, math.floor((w - x - 4) / 27)); if #list > fit then fit = math.max(1, math.floor((w - x - 26) / 27)) end
  for i = 1, math.max(#r.bt, math.min(#list, fit)) do
    local e = i <= fit and list[i] or nil; local t = r.bt[i]
    if e and not t then
      t = CreateFrame("Button", nil, r.gs); t:SetSize(24, 24); r.bt[i] = t
      t.bd = t:CreateTexture(nil, "BACKGROUND"); t.bd:SetAllPoints()
      t.ic = t:CreateTexture(nil, "ARTWORK"); t.ic:SetPoint("TOPLEFT", 2, -2); t.ic:SetPoint("BOTTOMRIGHT", -2, 2); t.ic:SetTexCoord(.08, .92, .08, .92)
      t.il = t:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall"); t.il:SetPoint("BOTTOMRIGHT", -2, 2)
      t.up = t:CreateTexture(nil, "OVERLAY"); t.up:SetSize(6, 6); t.up:SetPoint("TOPLEFT", 2, -2); t.up:SetColorTexture(.3, .95, .4, 1)
      t:SetScript("OnEnter", function(s)
        local GT = _G.GameTooltip; if not (GT and s.e) then return end
        GT:SetOwner(s, "ANCHOR_LEFT"); local n = pcall(GT.SetBagItem, GT, s.e.bag, s.e.slot) and tonumber(GT:NumLines()) or 0; if n == 0 then pcall(GT.SetHyperlink, GT, s.e.link) end
        GT:AddLine("In your bags", .55, .8, 1); GT:Show()
      end)
      t:SetScript("OnLeave", function() if _G.GameTooltip then _G.GameTooltip:Hide() end end)
    end
    if e then
      local c = _G.ITEM_QUALITY_COLORS and _G.ITEM_QUALITY_COLORS[e.q] or { r = .6, g = .6, b = .6 }
      t.e = e; t.ic:SetTexture(e.icon); t.bd:SetColorTexture(c.r, c.g, c.b, 1); t.il:SetText(e.il > 0 and e.il or ""); t.il:SetTextColor(c.r, c.g, c.b)
      local cant = e.kind == "cant"; t.ic:SetDesaturated(cant); t:SetAlpha(cant and .5 or 1); t.up:SetShown(e.kind == "upgrade" or e.kind == "empty")      -- grey: you cannot wear it. Green corner: better than what you wear
      t:ClearAllPoints(); t:SetPoint("LEFT", r.gs, "LEFT", x + (i - 1) * 27, 0); t:Show()
    elseif t then t:Hide() end
  end
  local left = #list - fit; r.gs.more:SetShown(left > 0); r.gs.more:SetText("+" .. left); r.gs.more:ClearAllPoints(); r.gs.more:SetPoint("LEFT", x + fit * 27 + 2, 0)
  do local ar, ag, ab = ns.Theme.C("accent"); r.gs.ed:SetColorTexture(ar, ag, ab, .9) end
end
local function layout(r)
  local y = 8 + 38 + 6
  local function put(f, show, h)
    f:ClearAllPoints()
    if not show then f:Hide(); return end
    f:SetPoint("TOPLEFT", r, "TOPLEFT", PAD, -y); f:Show()
    local sh = h or f:GetStringHeight() or 14
    -- a wrapped line can be measured before the game has laid it out: never count it as shorter than its text needs
    local t = f:GetText() or ""
    if f:CanWordWrap() then
      local plain = t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
      local per = math.max(10, math.floor((CW - PAD * 2) / ((f.amBig and 7.2) or 6)))
      local lines = 0
      for ln in (plain .. "\n"):gmatch("(.-)\n") do lines = lines + math.max(1, math.ceil(#ln / per)) end
      lines = math.max(1, lines)
      local _, fh = f:GetFont(); fh = (fh or 12) + 2
      if sh < lines * fh - 2 then sh = lines * fh end
    end
    y = y + sh + 4
  end
  local function has(f) local t = f:GetText(); return t ~= nil and t ~= "" end
  local waiting = r.chosen ~= nil   -- after you chose, the row stays and shows what the group chose
  r.info:SetShown(opt("info"))
  r.gs:ClearAllPoints(); r.gs:SetShown(r.gs.on and true or false); if r.gs.on then r.gs:SetPoint("TOPLEFT", r, "TOPLEFT", PAD, -y); y = y + 30 + 6 end
  put(r.verdict, not waiting and opt("verdict") and has(r.verdict))
  if opt("stats") and r.statLines and #r.statLines > 0 then
    local n = #r.statLines
    -- two columns only when every line is short; a long line gets the whole width so it is never cut off
    local long = false
    for _, l in ipairs(r.statLines) do if #(tostring(l):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) > 22 then long = true break end end
    local half = long and n or math.ceil(n / 2)
    local a, b = {}, {}
    for i, l in ipairs(r.statLines) do if i <= half then a[#a + 1] = l else b[#b + 1] = l end end
    -- 5.0.311: the game cut every stat line to "+7..." whatever width was left unset, so each column is given the measured width of its own text plus a margin
    -- 5.0.318: the width is measured on a separate hidden text, then set on the real one BEFORE its text is put in (setting the text first and narrowing it after left "..." behind every number)
    local function fit(f, txt)
      r.statMeasure = r.statMeasure or r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
      local ms = r.statMeasure; ms:Hide(); ms:SetWordWrap(false); ms:SetWidth(0)
      local w = 0
      for ln in tostring(txt):gmatch("[^\n]+") do
        ms:SetText(ln); local g = ms:GetStringWidth()
        if type(g) ~= "number" or g <= 0 then g = #(ln:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) * 6.6 end
        if g > w then w = g end
      end
      if w <= 0 then w = 60 end
      w = math.ceil(w) + 30
      f:SetWordWrap(false); f:SetWidth(w); f:SetText(txt)
      return w
    end
    -- 5.0.342: one single-line text per stat line (a multi-line text was cut to "-9..." by the game), each as wide as its own text plus a margin
    r.sl = r.sl or {}
    local used = 0
    local function put1(list, x0)
      local wmax = 0
      for i, ln in ipairs(list) do
        used = used + 1
        local f = r.sl[used]; if not f then f = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); f:SetJustifyH("LEFT"); r.sl[used] = f end
        local w = fit(f, ln)
        f:ClearAllPoints(); f:SetPoint("TOPLEFT", r, "TOPLEFT", x0, -(y + (i - 1) * 13)); f:Show()
        if w > wmax then wmax = w end
      end
      return wmax
    end
    local w1 = put1(a, PAD)
    put1(b, PAD + math.max(w1 + 10, (CW - PAD * 2) / 2))
    for k = used + 1, #r.sl do r.sl[k]:Hide() end
    r.stats:Hide(); r.stats2:Hide()
    local sh = half * 13
    y = y + sh + 4
  else r.stats:Hide(); r.stats2:Hide(); for _, f in ipairs(r.sl or {}) do f:Hide() end end
  put(r.gives, not waiting and opt("gives") and has(r.gives))
  put(r.price, opt("price") and has(r.price))
  put(r.good, opt("goodfor") and has(r.good))
  put(r.how, not waiting and opt("how") and has(r.how))
  put(r.others, (waiting or opt("others")) and has(r.others))
  local nrows = r.nrows or 0
  if (waiting or opt("others")) and nrows > 0 then
    local rowH = 14; local h = nrows * rowH
    local cx = PAD
    -- 5.0.241: no fixed widths at all. A fixed width made the game cut every column to "..." whatever was measured; a text with no width set keeps its own natural width.
    -- The crown, the roll number and the name sit at fixed left offsets; the choice is pinned to the right edge of the card.
    -- 5.0.245: one single-line text per cell (the game cut multi-line column texts to "..."), each with a width wider than its text
    r.cells = r.cells or {}
    for i = 1, math.max(nrows, #r.cells) do
      local row = r.cells[i]
      if i <= nrows then
        if not row then row = { c = fs(r, "GameFontHighlightSmall", 16), n = fs(r, "GameFontHighlightSmall", 34), w = fs(r, "GameFontHighlightSmall", 150), k = fs(r, "GameFontHighlightSmall", 110) }; row.n:SetJustifyH("RIGHT"); row.k:SetJustifyH("RIGHT"); r.cells[i] = row end
        local yy = -(y + (i - 1) * rowH)
        row.c:ClearAllPoints(); row.c:SetPoint("TOPLEFT", r, "TOPLEFT", PAD, yy)
        row.n:ClearAllPoints(); row.n:SetPoint("TOPLEFT", r, "TOPLEFT", PAD + 18, yy)
        row.w:ClearAllPoints(); row.w:SetPoint("TOPLEFT", r, "TOPLEFT", PAD + 56, yy)
        row.k:ClearAllPoints(); row.k:SetPoint("TOPRIGHT", r, "TOPRIGHT", -PAD, yy)
        local d = r.cellData and r.cellData[i] or {}
        row.c:SetText(d[1] or ""); row.n:SetText(d[2] or ""); row.w:SetText(d[3] or ""); row.k:SetText(d[4] or "")
        for _, f in pairs(row) do f:Show() end
      elseif row then for _, f in pairs(row) do f:Hide() end end
    end
    y = y + h + 4
  else for _, row in pairs(r.cells or {}) do for _, f in pairs(row) do f:Hide() end end end
  put(r.foot, (waiting or opt("others")) and has(r.foot))
  local shown = {}
  local inf = r.rinfo or {}
  local want = { need = true, greed = true, de = inf.canDisenchant, tm = inf.canTransmog, pass = true }
  for _, k in ipairs({ "need", "greed", "de", "tm", "pass" }) do
    local b = r.btns[k]
    if want[k] and not waiting then b:Show(); shown[#shown + 1] = b else b:Hide() end
  end
  local gap = 4; local bw = math.floor((CW - PAD * 2 - gap * (#shown - 1)) / math.max(1, #shown))
  for i, b in ipairs(shown) do
    b:SetWidth(bw); b:ClearAllPoints(); b:SetPoint("TOPLEFT", r, "TOPLEFT", PAD + (i - 1) * (bw + gap), -y)
    local ok = (b.kind == "pass") or (b.kind == "need" and inf.canNeed) or (b.kind == "greed" and inf.canGreed) or (b.kind == "de" and inf.canDisenchant) or (b.kind == "tm" and inf.canTransmog)
    b.tipTitle = NAMES[b.kind]; b.tipText = TIPS[b.kind]
    if not ok then
      local why = (b.kind == "need" and inf.reasonNeed) or (b.kind == "greed" and inf.reasonGreed) or nil
      local txt = why and _G["LOOT_ROLL_INELIGIBLE_REASON" .. why]
      b.tipText = txt or "The game does not let you roll this way for this item."
      b:SetAlpha(.4); b:SetScript("OnClick", nil)
    else
      b:SetAlpha(1); b:SetScript("OnClick", function(s) LR.Choose(r, s) end)
    end
    b:SetSelected(r.best == b.kind)     -- the suggested button is lit
  end
  y = y + (waiting and 6 or (22 + 14))
  r:SetHeight(y)
end

-- the colour the game paints this item's name with
local function qualityRGB(r, I)
  local rr, gg, bb = 1, 1, 1
  if type(I.quality) ~= "number" or secret(I.quality) then
    local q, l = nil, r.link
    if type(l) == "string" then
      local hex = l:match("|cff(%x%x%x%x%x%x)|Hitem")
      if hex then q = ({ ["9d9d9d"] = 0, ["ffffff"] = 1, ["1eff00"] = 2, ["0070dd"] = 3, ["a335ee"] = 4, ["ff8000"] = 5, ["e6cc80"] = 6, ["00ccff"] = 7 })[hex:lower()] end
      if q == nil and _G.C_Item and C_Item.GetItemQualityByID then local v = P(C_Item.GetItemQualityByID, l); if type(v) == "number" then q = v end end
      if q == nil and ns.Api.Old.GetItemInfo then local v = select(3, P(ns.Api.Old.GetItemInfo, l)); if type(v) == "number" then q = v end end
    end
    if q then I.quality = q end
  end
  if ns.Api.Old.GetItemQualityColor and type(I.quality) == "number" then rr, gg, bb = P(ns.Api.Old.GetItemQualityColor, I.quality); rr, gg, bb = rr or 1, gg or 1, bb or 1 end
  -- the item link carries the exact colour the game uses for its name (the quality call can answer wrongly on Forever)
  if (rr == 1 and gg == 1 and bb == 1) or type(I.quality) ~= "number" or I.quality <= 1 then
    local hex = type(r.link) == "string" and r.link:match("|cff(%x%x%x%x%x%x)|H")
    if hex and hex:lower() ~= "ffffff" then rr, gg, bb = tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255 end
  end
  if rr == 1 and gg == 1 and bb == 1 and type(I.quality) == "number" and I.quality >= 2 then
    local QC = { [2] = { .12, 1, 0 }, [3] = { 0, .44, .87 }, [4] = { .64, .21, .93 }, [5] = { 1, .5, 0 }, [6] = { .9, .8, .5 } }
    local q = QC[I.quality]; if q then rr, gg, bb = q[1], q[2], q[3] end
  end
  return rr, gg, bb
end

function LR.Paint(r)
  if not (r and r.rollID) then return end
  local I = r.rinfo; if not I then return end
  local rr, gg, bb = qualityRGB(r, I)
  r.edge:SetColorTexture(rr, gg, bb, 1)
  r.icon:SetTexture(I.texture); r.count:SetText((tonumber(I.count) or 1) > 1 and tostring(I.count) or "")
  r.name:SetText(I.name or "?"); r.name:SetTextColor(rr, gg, bb)
  local j, c = LR.Judge(r.link, I)
  r.best = j.best
  r.verdict:SetText(j.text or ""); r.verdict:SetTextColor(j.r, j.g, j.b)
  r.how:SetText(j.how and ("How to roll: " .. j.how) or ""); r.how:SetTextColor(.95, .95, .6)
  LR.FillCols(r)
  local gv
  if opt("gives") and I.canDisenchant and ns.Disenchant and ns.Disenchant.Gives and ns.Disenchant.Can and ns.Disenchant.Can(r.link) then
    local D = ns.DeSeed
    local it = A.ItemInfo(type(r.link) == "string" and (r.link:match("(item:[%-%d:]+)") or r.link) or "")
    if D and it and D.Row then local row = D.Row(it.quality or 2, it.classID == 2 and "W" or "A", it.ilvl or 0); gv = row and D.Text(row) or nil end
  end
  r.gives:SetText(gv and ("Disenchants into: " .. gv) or ""); r.gives:SetTextColor(.55, .8, 1)
  do   -- 5.0.343: vendor price and Auction House price (Auctionator, TSM or Mentor's own scan) of the item
    local pt = ""
    if opt("price") and type(r.link) == "string" then
      local gi = _G.C_Item and _G.C_Item.GetItemInfo or ns.Api.Old.GetItemInfo
      local okG, v = pcall(function() return select(11, gi(r.link)) end)
      v = okG and tonumber(v) or nil
      local id = tonumber(r.link:match("item:(%d+)"))
      local ah
      if id then
        local api = _G.Auctionator and _G.Auctionator.API and _G.Auctionator.API.v1
        if api and api.GetAuctionPriceByItemID then local ok, x = pcall(api.GetAuctionPriceByItemID, "AzerothMentor5", id); if ok then ah = tonumber(x) end end
        if (not ah or ah <= 0) and _G.TSM_API and _G.TSM_API.GetCustomPriceValue then local ok, x = pcall(_G.TSM_API.GetCustomPriceValue, "DBMarket", "i:" .. id); if ok then ah = tonumber(x) end end
        if (not ah or ah <= 0) and ns.Prices and ns.Prices.Own then local ok, x = pcall(ns.Prices.Own, id); if ok then ah = tonumber(x) end end
      end
      local parts = {}
      if v and v > 0 then parts[#parts + 1] = "Vendor " .. A.Money(v, "icons") end
      if ah and ah > 0 then parts[#parts + 1] = "Auction " .. A.Money(math.floor(ah), "icons") end
      if #parts == 0 and v == 0 then parts[1] = "No vendor price" end
      pt = table.concat(parts, "    ")
    end
    r.price:SetText(pt); r.price:SetTextColor(.85, .85, .6)
  end
  do   -- 5.0.258: who in the group would gain from it (gear Mentor has read from them)
    local gf = ""
    if opt("goodfor") and ns.PartyGear and ns.PartyGear.Upgrades and type(r.link) == "string" and _G.IsInGroup and _G.IsInGroup() then
      local okU, ups = pcall(ns.PartyGear.Upgrades, r.link)
      if okU and type(ups) == "table" and #ups > 0 then gf = "Good for: " .. table.concat(ups, "; ", 1, math.min(5, #ups))
      else gf = "Good for: nobody in your group" end   -- 5.0.315: say so instead of showing nothing
      -- 5.0.319: and who in the group can wear or use this type at all
      if ns.PartyGear.Wearers then
        local okW, wl, tn = pcall(ns.PartyGear.Wearers, r.link)
        if okW and type(wl) == "table" then
          gf = gf .. "\n|cff9aa0ae" .. ((tn and ((iclass == 2 and "Can use " or "Can wear ") .. tn .. ": ")) or "Can use it: ") .. (#wl > 0 and table.concat(wl, ", ", 1, math.min(5, #wl)) or "nobody in your group") .. "|r"      -- grey: being able to wear it does not make it good for them
        end
      end
    end
    r.good:SetText(gf); if gf:find("^Good for: nobody") then r.good:SetTextColor(.62, .65, .7) else r.good:SetTextColor(.55, 1, .65) end
  end
  local lines, pending = LR.StatLines(r.link, c)
  r.statLines = lines
  local bits = {}
  local lv = r.link and _G.C_Item and C_Item.GetDetailedItemLevelInfo and P(C_Item.GetDetailedItemLevelInfo, r.link)
  if not lv and r.link and ns.Api.Old.GetItemInfo then lv = select(4, P(ns.Api.Old.GetItemInfo, r.link)) end
  if tonumber(lv) and tonumber(lv) > 0 then bits[#bits + 1] = "Item level " .. math.floor(tonumber(lv)) end
  -- 5.0.554: the slot and the material (Wrist - Mail), read with the client's own item call (the old global one is not there on this client), then what you wear in that slot
  local _, _, isub, loc, _, iclass, isc = A.ItemFast(r.link)
  local slotName
  if type(loc) == "string" and loc ~= "" then local nm = _G[loc]; if type(nm) == "string" then slotName = nm; bits[#bits + 1] = nm end end
  if type(isub) == "string" and isub ~= "" and isub ~= "Miscellaneous" and (iclass == 4 or iclass == 2) then bits[#bits + 1] = isub end
  local nWorn, nEmpty = paintWorn(r, loc, slotName)
  paintBags(r, loc, nWorn)
  if nWorn > 0 and nEmpty == nWorn then bits[#bits + 1] = "Slot empty" end
  if I.bop then bits[#bits + 1] = (nWorn > 0) and "BoP" or "Bind on pickup" end
  r.info:SetWidth(CW - 38 - PAD * 3)
  r.info:SetText(table.concat(bits, "  -  "))
  layout(r)
  if (pending or j.pending) and (r.tries or 0) < 4 then
    r.tries = (r.tries or 0) + 1
    ns.Sched.After(.7, function() if r.rollID and active[r.rollID] == r then pcall(LR.Paint, r); LR.Stack() end end)
  end
end

function LR.Stack()
  local f = frame; if not f then return end
  local y, n = 0, 0
  for _, r in ipairs(rows) do
    if r.rollID then r:ClearAllPoints(); r:SetPoint("TOPLEFT", f.body, "TOPLEFT", 0, -y); r:Show(); y = y + r:GetHeight() + 4; n = n + 1 else r:Hide() end
  end
  f.fullH = math.max(60, y + 40); f:Apply()
  if n > 0 then f:Show() else f:Hide(); LR.Quiet() end
  local LW = ns.LootWin; if LW and LW.RollChanged then pcall(LW.RollChanged) end   -- the Loot window lists the rolls too
end
function LR.Active() local o = {}; for id, r in pairs(active) do o[#o + 1] = r end table.sort(o, function(a, b) return (a.rollID or 0) < (b.rollID or 0) end) return o end

-- ---------- the timers: only while a row is on screen ----------
function LR.Tick()
  local now = A.Now()
  LR.Squash()
  for _, r in ipairs(rows) do
    if r.rollID then
      local left = _G.GetLootRollTimeLeft and P(_G.GetLootRollTimeLeft, r.rollID)
      -- a roll that ran out (or ended while the game sent no cancel) must not stay on screen and eat clicks
      local age = now - (r.t0 or now)
      if r.chosen then
        if not r.done and ((tonumber(left) and left <= 0 and age > 3) or age > (r.total or 60000) / 1000 + 4) then r.done = true; r.t2 = now; pcall(LR.Paint, r); LR.Stack() end
        if (r.done and now - (r.t2 or now) > (tonumber(opt("keepSecs")) or 20) + ((r.winner or r.noWinner) and 0 or 10)) or age > (r.total or 60000) / 1000 + 40 then LR.Done(r.rollID) end
        if r.rollID then r.tbg:Hide(); r.tfill:Hide() end
      elseif (tonumber(left) and left <= 0 and age > 3) or (r.total and age > r.total / 1000 + 6) then
        LR.Done(r.rollID); left = nil
      end
      if r.rollID and not r.chosen then
        local frac
        if tonumber(left) and r.total and r.total > 0 then frac = left / r.total
        elseif r.t0 and r.total and r.total > 0 then frac = 1 - ((now - r.t0) * 1000) / r.total end
        if frac and opt("timer") then
          frac = math.max(0, math.min(1, frac))
          r.tbg:Show(); r.tfill:Show(); r.tfill:SetWidth(math.max(1, (CW - PAD * 2) * frac))
          if frac > .5 then r.tfill:SetColorTexture(.4, .8, .4, 1) elseif frac > .2 then r.tfill:SetColorTexture(.95, .75, .3, 1) else r.tfill:SetColorTexture(.95, .35, .3, 1) end
        else r.tbg:Hide(); r.tfill:Hide() end
      end
    end
  end
end

-- ---------- what the others in the group chose ----------
-- Read from the game's own roll lines in chat and from its loot history. Only listened to while a roll is showing; a line hidden from addons (a secret value)
-- or in another language's word order is simply skipped.
local VCOL = { need = "|cff55ee55", greed = "|cffffd24a", de = "|cffc080ff", tm = "|cff80c0ff", pass = "|cff999999" }
local VNAME = { need = "Need", greed = "Greed", de = "Disenchant", tm = "Transmog", pass = "Pass" }
local pats
local function toPattern(gs)
  if type(gs) ~= "string" then return nil end
  -- "%1$s won: %3$s (Need - %2$d)" style strings are read too: the captures are put back in argument order
  local caps, args, out, i, n = {}, {}, {}, 1, #gs
  while i <= n do
    local ch = gs:sub(i, i)
    if ch == "%" then
      local numb, conv = gs:match("^%%(%d)%$([sd])", i)
      if numb then
        caps[#caps + 1] = conv; args[#args + 1] = tonumber(numb); out[#out + 1] = conv == "s" and "(.+)" or "(%d+)"; i = i + 4
      else
        conv = gs:sub(i + 1, i + 1)
        if conv == "s" or conv == "d" then caps[#caps + 1] = conv; args[#args + 1] = #caps; out[#out + 1] = conv == "s" and "(.+)" or "(%d+)"; i = i + 2
        elseif conv == "%" then out[#out + 1] = "%%"; i = i + 2
        else return nil end
      end
    else
      out[#out + 1] = ch:find("[%^%$%(%)%.%[%]%*%+%-%?]") and ("%" .. ch) or ch; i = i + 1
    end
  end
  return "^" .. table.concat(out) .. "$", caps, args
end
local function build()
  pats = {}
  local function add(name, kind, order)
    local pat, _, args = toPattern(_G[name]); if pat then pats[#pats + 1] = { pat = pat, kind = kind, order = order, args = args } end
  end
  add("LOOT_ROLL_NEED", "need", { who = 1, item = 2 }); add("LOOT_ROLL_GREED", "greed", { who = 1, item = 2 })
  add("LOOT_ROLL_DISENCHANT", "de", { who = 1, item = 2 }); add("LOOT_ROLL_TRANSMOG", "tm", { who = 1, item = 2 })
  add("LOOT_ROLL_PASSED", "pass", { who = 1, item = 2 }); add("LOOT_ROLL_PASSED_AUTO", "pass", { who = 1, item = 2 }); add("LOOT_ROLL_PASSED_AUTO_FEMALE", "pass", { who = 1, item = 2 })
  add("LOOT_ROLL_ROLLED_NEED", "need", { num = 1, item = 2, who = 3 }); add("LOOT_ROLL_ROLLED_GREED", "greed", { num = 1, item = 2, who = 3 })
  add("LOOT_ROLL_WON", "won", { who = 1, item = 2 }); add("LOOT_ROLL_YOU_WON", "youwon", { item = 1 }); add("LOOT_ROLL_ALL_PASSED", "allpass", { item = 1 })
  for _, nm in ipairs({ "LOOT_ROLL_WON_NO_SPAM_NEED", "LOOT_ROLL_WON_NO_SPAM_GREED", "LOOT_ROLL_WON_NO_SPAM_DE", "LOOT_ROLL_WON_NO_SPAM_TRANSMOG" }) do add(nm, "won", { who = 1, num = 2, item = 3 }) end
  add("LOOT_ROLL_ROLLED_DE", "de", { num = 1, item = 2, who = 3 }); add("LOOT_ROLL_ROLLED_TRANSMOG", "tm", { num = 1, item = 2, who = 3 })
end
local function finish(r, winner, none)
  r.done = true; r.t2 = A.Now(); r.winner = winner; r.noWinner = none
  pcall(LR.Paint, r); LR.Stack()
end
function LR.Vote(msg)
  if type(msg) ~= "string" or secret(msg) then return end
  if not pats or #pats == 0 then build() end
  for _, p in ipairs(pats) do
    local raw = { msg:match(p.pat) }
    if #raw > 0 then
      local c = {}
      for i, v in ipairs(raw) do c[(p.args and p.args[i]) or i] = v end
      local who, item, numb = c[p.order.who or 0], c[p.order.item], p.order.num and tonumber(c[p.order.num])
      local id = itemIdOf(item); if not id then return end
      if p.kind == "youwon" then who = myName() or "You" end
      if who then who = who:gsub("%-.+$", "") end
      if not who and p.kind ~= "allpass" then return end
      for _, r in ipairs(rows) do
        if r.rollID and r.votes and itemIdOf(r.link) == id then
          if p.kind == "won" or p.kind == "youwon" then finish(r, who)
          elseif p.kind == "allpass" then finish(r, nil, true)
          else
            local v = r.votes[who]
            if not v then v = {}; r.votes[who] = v; r.voteOrder[#r.voteOrder + 1] = who end
            v.kind = p.kind; if numb then v.num = numb end
            pcall(LR.Paint, r); LR.Stack()
          end
          break
        end
      end
      return
    end
  end
end
-- the game's own loot history (modern clients print no roll lines in chat; the history has them). Whatever shape the API has, it is read defensively.
function LR.PullHistory()
  local H = _G.C_LootHistory
  if not (H and H.GetNumItems and H.GetItem and H.GetPlayerInfo) then return end
  local okN, n = pcall(H.GetNumItems); n = okN and tonumber(n) or 0
  local function ty(nm, d) local v = _G[nm]; return type(v) == "number" and v or d end
  local T = { [ty("LOOT_ROLL_TYPE_NEED", 1)] = "need", [ty("LOOT_ROLL_TYPE_GREED", 2)] = "greed", [ty("LOOT_ROLL_TYPE_DISENCHANT", 3)] = "de", [ty("LOOT_ROLL_TYPE_PASS", 0)] = "pass" }
  for i = 1, math.min(n, 30) do
    local res = { pcall(H.GetItem, i) }
    local link, np
    if type(res[2]) == "table" then link = res[2].itemLink or res[2].link; np = res[2].numPlayers
    else for k = 2, #res do if not link and type(res[k]) == "string" and res[k]:find("|Hitem:", 1, true) then link = res[k] end end; np = tonumber(res[4]) end
    local id = itemIdOf(link)
    if id then
      for _, r in ipairs(rows) do
        if r.rollID and r.votes and itemIdOf(r.link) == id then
          local changed
          for pi = 1, math.min(tonumber(np) or 40, 40) do
            local ok, name, _, rtype, roll, isWin, isMe = pcall(H.GetPlayerInfo, i, pi)
            if not ok or type(name) ~= "string" or secret(name) then break end
            if isWin == true and not secret(isWin) and not r.winner then finish(r, isMeName(name, isMe) and (myName() or "You") or (name:gsub("%-.+$", ""))) end
            if rtype ~= nil then      -- your own entry too: its roll number is what the window shows beside "You"
              local kind = T[rtype]
              if kind then
                name = (isMeName(name, isMe) and myName()) or name:gsub("%-.+$", "")
                local v = r.votes[name]
                if not v then v = {}; r.votes[name] = v; r.voteOrder[#r.voteOrder + 1] = name; changed = true end
                if v.kind ~= kind then v.kind = kind; changed = true end
                if tonumber(roll) and v.num ~= tonumber(roll) then v.num = tonumber(roll); changed = true end
              end
            end
          end
          if changed then pcall(LR.Paint, r); LR.Stack() end
          break
        end
      end
    end
  end
end
-- the newer per-drop history (encounter loot): C_LootHistory.GetSortedInfoForDrop(encounterID, lootListID)
local DROPSTATE = { [0] = "need", [1] = "need", [2] = "tm", [3] = "greed", [5] = "pass" }
function LR.PullDrop(enc, list)
  local H = _G.C_LootHistory
  if not (H and H.GetSortedInfoForDrop and enc and list) then return end
  local ok, info = pcall(H.GetSortedInfoForDrop, enc, list)
  if not (ok and type(info) == "table") then return end
  local id = itemIdOf(info.itemHyperlink); if not id then return end
  for _, r in ipairs(rows) do
    if r.rollID and r.votes and itemIdOf(r.link) == id then
      local changed
      for _, ri in ipairs(info.rollInfos or {}) do
        local name = ri.playerName
        if ri.isWinner == true and type(name) == "string" and not secret(name) and not r.winner then finish(r, isMeName(name, ri.isSelf) and (myName() or "You") or (name:gsub("%-.+$", ""))) end
        if type(name) == "string" and not secret(name) and not secret(ri.isSelf) then      -- your own entry too: its roll number is what the window shows beside "You"
          local kind = DROPSTATE[tonumber(ri.state) or -1]
          if kind then
            name = (isMeName(name, ri.isSelf) and myName()) or name:gsub("%-.+$", "")
            local v = r.votes[name]
            if not v then v = {}; r.votes[name] = v; r.voteOrder[#r.voteOrder + 1] = name; changed = true end
            if v.kind ~= kind then v.kind = kind; changed = true end
            if tonumber(ri.roll) and v.num ~= tonumber(ri.roll) then v.num = tonumber(ri.roll); changed = true end
          end
        end
      end
      if changed then pcall(LR.Paint, r); LR.Stack() end
      break
    end
  end
end
-- group members who have not chosen yet
local function notChosen(r)
  local out = {}
  local function add(u)
    if P(_G.UnitExists, u) == true then
      local n = P(_G.UnitName, u)
      if type(n) == "string" and not secret(n) then
        n = n:gsub("%-.+$", "")
        local voted = r.votes[n]
        if not voted then for k in pairs(r.votes) do if type(k) == "string" and (k:sub(1, #n + 1) == n .. " " or n:sub(1, #k + 1) == k .. " ") then voted = true; break end end end   -- 5.0.238: the chat line can carry a longer name than the unit does ("Doug Fulgore" against "Doug")
        if n ~= myName() and not voted then out[#out + 1] = n end
      end
    end
  end
  if _G.IsInRaid and IsInRaid() then for i = 1, math.min(40, tonumber(GetNumGroupMembers and GetNumGroupMembers() or 0) or 0) do add("raid" .. i) end
  elseif _G.IsInGroup and IsInGroup() then for i = 1, 4 do add("party" .. i) end end
  return out
end
function LR.OthersText(r)
  if r and r.chosen == "none" and not r.votes then return "|cffffd24aThe roll is over.|r" end
  if not (r and r.votes) then return "" end
  if r.chosen then
    -- your choice, then everyone's, highest roll first, the winner in gold, and who is still to choose
    local L = {}
    local head
    if r.done then
      if r.noWinner then head = "|cff999999Everyone passed.|r"
      elseif r.winner then head = ((r.winner == myName() or r.winner == "You") and "|cffffd24aYou won this item!|r" or ("|cffffd24aWinner: " .. r.winner .. "|r") .. "  |cffb0b4bcroll|r")
      else head = "|cffffd24aThe roll is over.|r" end
    end
    if head then L[#L + 1] = head end
    local mine = myVote(r)
    local list = r.chosen == "none" and {} or { { who = "You", v = { kind = r.chosen, num = mine and mine.num or nil }, me = true } }
    for _, who in ipairs(r.voteOrder) do if not isMine(who) then list[#list + 1] = { who = who, v = r.votes[who] } end end
    local rank = { need = 1, de = 2, greed = 3, tm = 3, pass = 9 }
    table.sort(list, function(a, b)
      local ra, rb = rank[a.v.kind] or 5, rank[b.v.kind] or 5
      if ra ~= rb then return ra < rb end
      local na, nb = a.v.num or -1, b.v.num or -1
      if na ~= nb then return na > nb end
      return a.who < b.who
    end)
    for _, e in ipairs(list) do
      local won = r.winner and (e.who == r.winner or (e.me and (r.winner == myName() or r.winner == "You")))
      -- the roll number first (a dash when the game did not tell it), then the name and the choice; the winner has a crown, a gold name and WON
      local num = e.v.num and ("|cffffffff" .. string.format("%3d", e.v.num) .. "|r") or "|cff6f747d  -|r"
      if won then L[#L + 1] = "|TInterface\\GroupFrame\\UI-Group-LeaderIcon:14|t " .. num .. "  |cffffd24a" .. e.who .. "|r  " .. (VCOL[e.v.kind] or "") .. (VNAME[e.v.kind] or "?") .. "|r  |cffffd24aWON|r"
      else L[#L + 1] = "      " .. num .. "  |cffd8dae0" .. e.who .. "|r  " .. (VCOL[e.v.kind] or "") .. (VNAME[e.v.kind] or "?") .. "|r" end
    end
    if not r.done then
      local w = notChosen(r)
      L[#L + 1] = #w > 0 and ("|cffb0b4bcWaiting for: " .. table.concat(w, ", ") .. "|r") or "|cffb0b4bcEveryone has chosen. Waiting for the result...|r"
    else L[#L + 1] = "|cff7c828dRight-click to close.|r" end
    return table.concat(L, "\n")
  end
  if #r.voteOrder == 0 then return "Party: no choices yet" end
  local out = {}
  for _, who in ipairs(r.voteOrder) do
    local v = r.votes[who]
    out[#out + 1] = who .. " " .. (VCOL[v.kind] or "") .. (VNAME[v.kind] or "?") .. (v.num and (" " .. v.num) or "") .. "|r"
  end
  return "Party: " .. table.concat(out, ",  ")
end

-- the pieces of the finished/waiting roll: head line, one entry per player (highest roll first, the winner marked), foot line
function LR.OthersParts(r)
  if not (r and r.votes and r.chosen) then return nil end
  local P2 = {}
  if r.done then
    if r.noWinner then P2.head = "|cff999999Everyone passed.|r"
    elseif r.winner then P2.head = ((r.winner == myName() or r.winner == "You") and "|cffffd24aYou won this item!|r" or ("|cffffd24aWinner: " .. r.winner .. "|r"))
    else P2.head = "|cffffd24aThe roll is over.|r" end
  end
  local mine = myVote(r)
  local list = r.chosen == "none" and {} or { { who = "You", v = { kind = r.chosen, num = mine and mine.num or nil }, me = true } }
  for _, who in ipairs(r.voteOrder) do if not isMine(who) then list[#list + 1] = { who = who, v = r.votes[who] } end end
  local rank = { need = 1, de = 2, greed = 3, tm = 3, pass = 9 }
  table.sort(list, function(a, b)
    local ra, rb = rank[a.v.kind] or 5, rank[b.v.kind] or 5
    if ra ~= rb then return ra < rb end
    local na, nb = a.v.num or -1, b.v.num or -1
    if na ~= nb then return na > nb end
    return a.who < b.who
  end)
  for _, e in ipairs(list) do e.won = r.winner and (e.who == r.winner or (e.me and (r.winner == myName() or r.winner == "You"))) and true or false end
  P2.entries = list
  if not r.done then
    local w = notChosen(r)
    P2.foot = #w > 0 and ("|cffb0b4bcWaiting for: " .. table.concat(w, ", ") .. "|r") or "|cffb0b4bcEveryone has chosen. Waiting for the result...|r"
  else P2.foot = "|cff7c828dRight-click to close.|r" end
  return P2
end
-- the roll window's table: four columns of equal-height lines
function LR.FillCols(r)
  local P2 = LR.OthersParts(r)
  if not P2 then
    r.nrows = 0; r.foot:SetText("")
    r.cellData = nil
    r.others:SetText(LR.OthersText(r)); r.others:SetTextColor(.8, .8, .85)
    return
  end
  r.others:SetText(P2.head or ""); r.others:SetTextColor(.8, .8, .85)
  local c, n, w, k = {}, {}, {}, {}
  for i, e in ipairs(P2.entries) do
    c[i] = e.won and "|TInterface\\GroupFrame\\UI-Group-LeaderIcon:12|t" or ""
    n[i] = e.v.num and ("|cffffffff" .. e.v.num .. "|r") or "|cff6f747d-|r"
    w[i] = (e.won and "|cffffd24a" or "|cffd8dae0") .. e.who .. "|r"
    k[i] = (VCOL[e.v.kind] or "") .. (VNAME[e.v.kind] or "?") .. "|r" .. (e.won and "  |cffffd24aWON|r" or "")
  end
  r.nrows = #P2.entries
  r.cellData = {}; for i = 1, #c do r.cellData[i] = { c[i], n[i], w[i], k[i] } end
  r.foot:SetText(P2.foot or ""); r.foot:SetTextColor(.8, .8, .85)
  -- 5.0.237: the game measures a text only after it has been drawn once: lay the columns out again a moment later with the real widths
  if not r.colFix and ns.Sched and ns.Sched.After then
    r.colFix = true
    ns.Sched.After(0.15, function() r.colFix = nil; if r.rollID and active[r.rollID] == r then pcall(layout, r); pcall(LR.Stack) end end)
  end
end
-- you pressed a button. The row stays on screen with what the group chose until the game announces the winner (setting: Keep the roll open).
function LR.Choose(r, b)
  if not (r and r.rollID) then return end
  pcall(_G.RollOnLoot, r.rollID, b.rtype)
  if opt("keep") == false then LR.Done(r.rollID); return end
  r.chosen, r.done, r.winner, r.noWinner = b.kind, nil, nil, nil
  pcall(LR.Paint, r); LR.Stack()
end
-- the roll ended (cancel / history complete) while a row is kept: it counts as finished
function LR.Ended(rollID)
  local r = active[rollID]
  if r and not r.chosen and opt("keep") ~= false then r.chosen = "none" end      -- the roll ended before you chose: it still stays up and says who won
  if r and r.chosen and not r.done then r.done = true; r.t2 = A.Now(); pcall(LR.Paint, r); LR.Stack(); return true end
  return r and r.chosen and true or false
end

-- ---------- listening: only while a roll is on screen ----------
local HIST = { "LOOT_HISTORY_ROLL_CHANGED", "LOOT_HISTORY_FULL_UPDATE", "LOOT_HISTORY_ROLL_COMPLETE", "LOOT_HISTORY_AUTO_SHOW", "LOOT_HISTORY_UPDATE_DROP" }
local listening
local function anyRows() return next(active) ~= nil end
local function onEvent(e, a, b)
  if not anyRows() then return end
  if e == "CANCEL_LOOT_ROLL" then if not LR.Ended(tonumber(a)) then LR.Done(tonumber(a)) end
  elseif e == "CHAT_MSG_LOOT" then LR.Vote(a)
  elseif e == "LOOT_HISTORY_UPDATE_DROP" then LR.PullDrop(a, b); LR.PullHistory()
  elseif e == "LOOT_HISTORY_ROLL_COMPLETE" then
    LR.PullHistory()
    for _, r in ipairs(rows) do if r.rollID and r.chosen and not r.done then r.done = true; r.t2 = A.Now(); pcall(LR.Paint, r) end end
    LR.Stack()
  else LR.PullHistory() end
end
function LR.Listen()
  if listening then return end
  listening = true
  ns.Ev.On("CANCEL_LOOT_ROLL", "rollwin", function(e, a) pcall(onEvent, e, a) end)
  ns.Ev.On("CHAT_MSG_LOOT", "rollwin", function(e, a) pcall(onEvent, e, a) end)
  for _, e in ipairs(HIST) do ns.Ev.On(e, "rollwin", function(ev, a, b) pcall(onEvent, ev, a, b) end) end
  ns.Sched.Every("rollwin-tick", .1, LR.Tick)
end
function LR.Quiet()
  if not listening or anyRows() then return end
  listening = false
  ns.Ev.Off("CANCEL_LOOT_ROLL", "rollwin"); ns.Ev.Off("CHAT_MSG_LOOT", "rollwin")
  for _, e in ipairs(HIST) do ns.Ev.Off(e, "rollwin") end
  ns.Sched.Stop("rollwin-tick")
end

function LR.Add(rollID, rollTime)
  if not LR.Replacing() then return end
  rollID = tonumber(rollID); if not rollID or active[rollID] then return end
  local tex, name, count, quality, bop, canNeed, canGreed, canDE, rNeed, rGreed, rDE, deSkill, canTM
  if _G.GetLootRollItemInfo then tex, name, count, quality, bop, canNeed, canGreed, canDE, rNeed, rGreed, rDE, deSkill, canTM = P(_G.GetLootRollItemInfo, rollID) end
  local link = _G.GetLootRollItemLink and P(_G.GetLootRollItemLink, rollID)
  if type(link) ~= "string" and not name then return end
  ensure()
  local r
  for _, x in ipairs(rows) do if not x.rollID then r = x; break end end
  if not r then   -- all rows busy: a finished (kept) roll makes room, then the oldest kept one
    local pick
    for _, x in ipairs(rows) do if x.rollID and x.chosen and x.done then pick = x; break end end
    if not pick then for _, x in ipairs(rows) do if x.rollID and x.chosen then pick = x; break end end end
    if pick then LR.Done(pick.rollID); r = pick end
  end
  if not r then
    if #rows >= MAXROWS then return end
    r = newRow(); rows[#rows + 1] = r
  end
  r.rollID, r.link, r.tries = rollID, link, 0
  r.chosen, r.done, r.winner, r.noWinner = nil, nil, nil, nil
  r.votes, r.voteOrder = {}, {}
  r.total, r.t0 = tonumber(rollTime) or 60000, A.Now()
  r.rinfo = { texture = tex, name = name, count = count, quality = quality, bop = bop, canNeed = canNeed and true or false, canGreed = canGreed and true or false, canDisenchant = canDE and true or false,
    reasonNeed = rNeed, reasonGreed = rGreed, canTransmog = canTM and true or false }
  active[rollID] = r
  LR.Take(); LR.Squash(); LR.Listen()
  pcall(LR.Paint, r); LR.Stack()
  ns.Sched.After(1, function() if active[rollID] then pcall(LR.PullHistory) end end)
end
function LR.Done(rollID)
  local r = active[rollID]; if not r then return end
  active[rollID] = nil; r.rollID, r.link, r.rinfo, r.votes, r.voteOrder = nil, nil, nil, nil, nil; r.chosen, r.done, r.winner, r.noWinner = nil, nil, nil, nil
  LR.Stack()
end
function LR.Repaint()
  for _, r in ipairs(rows) do if r.rollID then pcall(LR.Paint, r) end end
  LR.Stack()
  if ns.Preview and ns.Preview.Refresh then ns.Preview.Refresh() end
end

-- ---------- taking over the game's frames (once, only when Mentor draws the window) ----------
-- the game's loot container (256 x 400, in the middle of the screen) keeps taking the mouse and swallows clicks even though Mentor draws the window
function LR.NoMouse()
  local c = _G.GroupLootContainer; if not c then return end
  pcall(function() c:SetAlpha(0) end)          -- the game's own roll frames stay invisible while Mentor draws the window
  pcall(function() if c.EnableMouse then c:EnableMouse(false) end; if c.SetMouseClickEnabled then c:SetMouseClickEnabled(false) end; if c.SetMouseMotionEnabled then c:SetMouseMotionEnabled(false) end end)
  if c.HookScript and not c.amNoMouse then
    c.amNoMouse = true
    pcall(c.HookScript, c, "OnShow", function(s) if LR.Replacing() then pcall(function() s:EnableMouse(false); s:SetAlpha(0) end) end end)
  end
end
-- the game's roll frames (and whatever sits in its container) are kept invisible and out of the mouse's way; checked on every new roll and every tick, because the game can show a frame again
function LR.Squash()
  if not LR.Replacing() then return end
  local function kill(f)
    if type(f) ~= "table" or not f.SetAlpha then return end
    pcall(function() if f.SetIgnoreParentAlpha then f:SetIgnoreParentAlpha(false) end f:SetAlpha(0); if f.EnableMouse then f:EnableMouse(false) end; if f.IsShown and f:IsShown() then f:Hide() end end)
  end
  local c = _G.GroupLootContainer
  if c then
    pcall(function() c:SetAlpha(0) end)
    for _, ch in ipairs({ pcall(c.GetChildren, c) }) do if type(ch) == "table" then kill(ch) end end
  end
  for i = 1, 4 do kill(_G["GroupLootFrame" .. i]) end
end
local taken
function LR.Take()
  if taken or not LR.Replacing() then return end
  taken = true
  pcall(function() UIParent:UnregisterEvent("START_LOOT_ROLL"); UIParent:UnregisterEvent("CANCEL_LOOT_ROLL") end)
  local c = _G.GroupLootContainer
  if c and c.UnregisterEvent then pcall(c.UnregisterEvent, c, "START_LOOT_ROLL"); pcall(c.UnregisterEvent, c, "CANCEL_LOOT_ROLL") end
  LR.NoMouse()
  for i = 1, 4 do
    local f = _G["GroupLootFrame" .. i]
    if f and f.HookScript and not f.amNoShow then f.amNoShow = true; f:HookScript("OnShow", function(s) if LR.Replacing() then s:Hide() end end) end
  end
end

function LR.OnEvent(e, a, b)
  if e == "START_LOOT_ROLL" then pcall(LR.Add, a, b) end
end
-- one event at login would be needed to take the frames before the first roll; the first START_LOOT_ROLL does it (the game's own frame may flash once on that first roll)

-- ---------- one-time import of the 4.6 settings ----------
local function import()
  AzerothMentor5DB.m = AzerothMentor5DB.m or {}
  local m = AzerothMentor5DB.m.rollwin or {}; AzerothMentor5DB.m.rollwin = m
  if m.imported then return end
  m.imported = true
  local p = P46().lootRoll
  if type(p) ~= "table" then return end
  for _, k in ipairs({ "keep", "keepSecs", "others", "gives", "price", "goodfor", "info", "verdict", "how", "stats", "timer", "nstats", "replaceOther" }) do if p[k] ~= nil and m[k] == nil then m[k] = p[k] end end
  if p.on == false then ns.Modules.SetEnabled("rollwin", false) end
end
pcall(import)      -- this file loads on the first roll, before the first row is drawn

-- ---------- example, preview, report ----------
function LR.Sample()
  return { name = "Sample Helm of the Wild", quality = 4, verdict = "UPGRADE: +14% over Worn Leather Cap", how = "Press NEED.", stats = { "42 agility  |cff55ee55+9|r", "58 stamina  |cff55ee55+12|r", "31 armor  |cffff6655-4|r" } }
end
function LR.Preview()
  ns.Preview.Show("rollwin", "Roll window preview", function(p)
    local s = LR.Sample()
    p:Box(0, 0, 300, 150, .09, .09, .12, .96)
    p:Icon(8, 8, 38, "Interface\\Icons\\INV_Helmet_08")
    p:Text(54, 10, s.name, .64, .21, .93, 240)
    if opt("info") then p:Text(54, 28, "Item level 24  -  Head  -  Leather  -  BoP", .6, .62, .68, 240) end
    local y = 54
    if opt("worn") or opt("bags") then
      p:Box(8, y, 284, 28, .06, .06, .09, 1); local x = 14
      if opt("worn") then p:Text(x, y + 8, "Equipped", .62, .66, .74, 60); p:Icon(x + 58, y + 4, 20, "Interface\\Icons\\INV_Helmet_01"); x = x + 92 end
      if opt("bags") then p:Text(x, y + 8, "Bags", .62, .66, .74, 36); p:Icon(x + 34, y + 4, 20, "Interface\\Icons\\INV_Helmet_04"); p:Icon(x + 60, y + 4, 20, "Interface\\Icons\\INV_Helmet_06") end
      y = y + 34
    end
    if opt("verdict") then p:Text(8, y, s.verdict, .3, 1, .3, 284); y = y + 16 end
    if opt("stats") then for i = 1, math.min(#s.stats, tonumber(opt("nstats")) or 6) do p:Text(8, y, s.stats[i], 1, 1, 1, 284); y = y + 13 end end
    if opt("how") then p:Text(8, y + 2, "How to roll: " .. s.how, .95, .95, .6, 284); y = y + 18 end
    if opt("timer") then p:Box(8, y + 4, 200, 4, .4, .8, .4, 1) end
  end)
end
function LR.Example()
  -- a made-up item, never rolled: shows the real window with a sample row
  if not rows[1] or not rows[1].rollID then
    ensure()
    local r = newRow(); rows[#rows + 1] = r
    local s = LR.Sample()
    r.rollID = -1; r.link = nil; r.t0 = A.Now(); r.total = 60000; r.votes, r.voteOrder = {}, {}
    r.rinfo = { texture = "Interface\\Icons\\INV_Helmet_08", name = s.name, count = 1, quality = 4, bop = true, canNeed = true, canGreed = true, canDisenchant = false, canTransmog = false }
    active[-1] = r
    pcall(LR.Paint, r); r.verdict:SetText(s.verdict); r.verdict:SetTextColor(.3, 1, .3); r.how:SetText("How to roll: " .. s.how); r.statLines = s.stats; layout(r)
    LR.Stack(); LR.Listen()
    ns.Sched.After(15, function() if active[-1] then LR.Done(-1) end end)
  end
end
function LR.Report()
  local n = 0; for _ in pairs(active) do n = n + 1 end
  local c = _G.GroupLootContainer
  return ("Roll window: module %s, replacing the game's frames %s%s\nOther roll addon: %s\nRolls on screen: %d, listening %s, game frames taken %s\nC_LootHistory: %s (GetNumItems %s, GetSortedInfoForDrop %s)\nGroupLootContainer: %s, mouse %s"):format(
    ns.Modules.IsOn("rollwin") and "on" or "off", LR.Replacing() and "yes" or "no", (LR.OtherAddon() and not opt("replaceOther")) and " (another addon draws them)" or "", tostring(LR.OtherAddon() or "none"),
    n, listening and "yes" or "no", taken and "yes" or "not yet", _G.C_LootHistory and "present" or "missing", tostring(_G.C_LootHistory and _G.C_LootHistory.GetNumItems ~= nil), tostring(_G.C_LootHistory and _G.C_LootHistory.GetSortedInfoForDrop ~= nil),
    c and "present" or "missing", c and c.IsMouseEnabled and tostring(c:IsMouseEnabled()) or "?")
end
function LR.Status() return LR.Report() end

S.Define("rollwin", {
  { key = "keep", default = true, kind = "check", label = "Keep open", tip = "Keep the roll open after I choose. After you press Need, Greed or Pass the item stays on screen and shows what everyone chose, their roll numbers (highest first), who has not chosen yet, and the winner when the game announces it. Right-click a finished row to close it.", tab = "Roll window", preview = true },
  { key = "keepSecs", default = 20, kind = "slider", min = 5, max = 60, step = 5, label = "Keep for", tip = "Keep it open after the result (seconds). How long a finished roll stays on screen.", tab = "Roll window" },
  { key = "info", default = true, kind = "check", label = "Item line", tip = "Item line (level, slot, bind). Item level, equipment slot and whether it binds when picked up.", tab = "Roll window", preview = true },
  { key = "bags", default = true, kind = "check", label = "Bags", tip = "The items in your bags for the same slot, best item level first. Green corner: better than what you wear. Grey: you cannot wear it.", tab = "Roll window", preview = true },
  { key = "worn", default = true, kind = "check", label = "Equipped", tip = "In a strip under the item, like the Me page: what you wear in the slot this item goes in (item level and quality edge), or a dim empty tile when the slot is empty. Rings, trinkets and one-hand weapons show both slots.", tab = "Roll window", preview = true },
  { key = "others", default = true, kind = "check", label = "Party choices", tip = "What the party chose. A line under each item with what the other players in your group picked (Need, Greed, Disenchant or Pass) and their roll number once the roll is over. Read from the roll lines the game prints in chat and from its loot history.", tab = "Roll window", preview = true },
  { key = "price", default = true, kind = "check", label = "Prices", tip = "Vendor / Auction price. A line under the item with what a vendor pays and the Auction House price (from Auctionator, TSM or Mentor's own scan; left out when none knows it).", tab = "Roll window", preview = true },
  { key = "goodfor", default = true, kind = "check", label = "Good for (party)", tip = "Under the item: which members of your group would gain from it, from the gear Mentor has read from them (a roll for yourself or for them). Needs Party upgrades on.", tab = "Roll window", preview = true },
  { key = "gives", default = true, kind = "check", label = "Disenchant line", tip = "Disenchant result line. When you could disenchant the item: what it usually turns into (from what your own disenchants gave, or the starting table).", tab = "Roll window", preview = true },
  { key = "verdict", default = true, kind = "check", label = "Upgrade verdict", tip = "Upgrade, close call, not an upgrade or can't use, from Mentor's gear comparison for your class and level.", tab = "Roll window", preview = true },
  { key = "stats", default = true, kind = "check", label = "Stats", tip = "Stats against what you wear. The item's biggest stats, with the change against the item you wear in that slot: green is better, red is worse.", tab = "Roll window", preview = true },
  { key = "nstats", default = 6, kind = "slider", min = 2, max = 10, step = 1, label = "Stats shown", tip = "How many stat lines each item shows.", tab = "Roll window", preview = true },
  { key = "how", default = true, kind = "check", label = "How to roll line", tip = "Says which button to press. The suggested button is also lit.", tab = "Roll window", preview = true },
  { key = "timer", default = true, kind = "check", label = "Time bar", tip = "A thin bar that empties as the roll runs out.", tab = "Roll window", preview = true },
  { key = "replaceOther", default = true, kind = "check", label = "Replace others", tip = "Also replace another addon's roll window. If ElvUI, XLoot or another addon already draws the roll window, Mentor draws its own roll card and hides the other one so you never get two. Turn this off to keep the other addon's.", tab = "Roll window" },
})
S.OnChange("rollwin", "rollwin", function() LR.Repaint() end)
ns.Mark("Items/RollWin")

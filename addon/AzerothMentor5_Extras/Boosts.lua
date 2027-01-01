-- Boosts (ported from the 4.6 Boosts): finds the useful consumables you carry (stat food, elixirs, flasks, scrolls, buff potions, weapon stones / oils / poisons,
-- fishing lures, armor kits, camp kits) and suggests using them when the boost is not already on you. It only suggests (a card); it never uses an item for you.
-- Cheap by design: the bags are read once after a bag change, each item's tooltip is read once per item (and remembered), and nothing runs while idle.
local ns = AzerothMentor5NS
local B = {}
ns.Boosts = B
local S, A = ns.Settings, ns.Api
local I = "Interface\\Icons\\"
local function get(k) return S.Get("boosts", k) end
local function kindOn(k) return S.Get("boosts", "k_" .. k) ~= false end

-- the kinds, in the order the lines show. where: "any" = anywhere, "inst" = dungeons, raids and battlegrounds unless you tick "also outdoors"
B.KINDS = {
  { key = "hpot",   label = "Healing potions", where = "any", tip = "Healing potions you carry, shown when your health is below 60%." },
  { key = "mpot",   label = "Mana potions", where = "any", tip = "Mana potions you carry, shown for classes that use mana when your mana is below 50%." },
  { key = "bandage", label = "Bandages", where = "any", tip = "Bandages you carry, shown when your health is below 90% and you are not in a fight." },
  { key = "food",   label = "Stat food (Well Fed)", where = "any",  tip = "Cooked food that gives a stat buff for a while (the Well Fed buff). Eat it before you start." },
  { key = "flask",  label = "Flasks", where = "inst", tip = "Flasks last a long time. Best before a dungeon or raid." },
  { key = "elixir", label = "Elixirs", where = "inst", tip = "Elixirs give a stat boost for about an hour. Best before a dungeon or raid." },
  { key = "scroll", label = "Scrolls", where = "inst", tip = "Scrolls (Strength, Agility, Protection...) give a short stat boost." },
  { key = "potion", label = "Buff potions", where = "inst", tip = "Potions that give a boost (speed, free action, resistance). Use them for the hard part of a fight." },
  { key = "weapon", label = "Weapon oils", where = "any", tip = "Weapon stones, oils and poisons. A temporary boost on your main-hand weapon. It wears off after about 30 minutes to an hour." },
  { key = "lure",   label = "Fishing lures", where = "any", tip = "A lure on your fishing pole raises your fishing skill for a while." },
  { key = "kit",    label = "Armor kits", where = "any", tip = "An armor kit adds armor to one piece of armor for good. Mentor tells you once per session." },
  { key = "other",  label = "Other", where = "any", tip = "Other boosts (oils, tonics, tricks). Anything else you carry that gives a timed boost when used: an attack speed oil, a swimming tonic and the like." },
  { key = "camp",   label = "Camp kits (WoW Forever)", where = "any", tip = "Campfire kits give a bonus while you rest. Mentor tells you once per rest." },
}
local KIND = {}; for _, k in ipairs(B.KINDS) do KIND[k.key] = k end

local scanTip
local recs, dirty = {}, true      -- itemID -> what the item is (remembered; false = looked at, not a boost); dirty: the bag list must be read again
local list = {}                   -- the boost items in your bags right now
local firstSeen = {}              -- once-per-session kinds: when each item was first suggested
local vendorOpen, vendorList      -- the open vendor's boosts, read from the game's own list (nothing is guessed)
local function lower(s) return type(s) == "string" and s:lower() or "" end

local function tipText(bag, slot, id)
  if not _G.CreateFrame then return "" end
  if not scanTip then local ok, t = pcall(CreateFrame, "GameTooltip", "AM5BoostScan", nil, "GameTooltipTemplate"); if ok then scanTip = t end end
  if not (scanTip and scanTip.SetOwner) then return "" end
  pcall(scanTip.SetOwner, scanTip, UIParent, "ANCHOR_NONE"); pcall(scanTip.ClearLines, scanTip)
  local ok = type(bag) == "number" and type(slot) == "number" and scanTip.SetBagItem and pcall(scanTip.SetBagItem, scanTip, bag, slot)
  if not ok and scanTip.SetHyperlink then ok = pcall(scanTip.SetHyperlink, scanTip, "item:" .. tostring(id)) end
  if not ok then return "" end
  local out = {}
  for i = 1, (A.Safe(scanTip.NumLines, scanTip) or 0) do
    local fs = _G["AM5BoostScanTextLeft" .. i]
    local t = fs and fs.GetText and A.Safe(fs.GetText, fs)
    if type(t) == "string" and not A.IsSecret(t) then out[#out + 1] = t end
  end
  pcall(scanTip.Hide, scanTip)
  return table.concat(out, "\n")
end

local MELEE = { WARRIOR = true, ROGUE = true, HUNTER = true, DEATHKNIGHT = true, DEMONHUNTER = true }
local CASTER = { MAGE = true, WARLOCK = true, PRIEST = true }
local function statFits(text, class)
  local phys = text:find("strength") or text:find("agility") or text:find("attack power") or text:find("melee")
  local magic = text:find("intellect") or text:find("spell") or text:find("healing") or text:find("mana") or text:find("spirit")
  if not (phys or magic) then return true end
  if MELEE[class] then return phys and true or false end
  if CASTER[class] then return magic and true or false end
  return true
end

-- what is this item? returns nil when it is not a boost
local function classify(id, bag, slot)
  local it = A.ItemInfo("item:" .. id)
  if not (it and type(it.name) == "string") then return nil end   -- not loaded yet: asked again next time
  local classID, subID = it.classID, it.subID
  if classID ~= 0 and classID ~= 15 then return nil end           -- consumables (and miscellaneous, where camp kits live)
  local text = lower(tipText(bag, slot, id))
  if text == "" then return nil end
  local n = it.name:lower()
  local rec = { id = id, name = it.name, icon = it.icon, req = tonumber(it.minLevel) or 0 }
  local reqL = tonumber(text:match("requires level (%d+)")); if reqL then rec.req = reqL end
  local use = text:match("use:([^\n]*)") or ""
  rec.effect = (use:gsub("^%s+", "")):sub(1, 90)
  local camp = ns.Data and ns.Data.FOREVERWORLD and ns.Data.FOREVERWORLD.camp   -- camp kits (WoW Forever): named in the camping data when it is there
  if type(camp) == "table" then
    for _, o in ipairs(camp) do if lower(o[1]) == n then rec.kind = "camp"; rec.effect = tostring(o[4] or ""); rec.bonus = tostring(o[5] or ""); return rec end end
  end
  if n:find("armor kit") then rec.kind = "kit"; return rec end
  if use == "" then return nil end
  if n:find("bandage") and text:find("heal") then rec.kind = "bandage"; return rec end
  if text:find("restores") and (text:find("health") or text:find("mana")) and not text:find("well fed") then
    local hp, mp = text:find("restores[^\n]-health"), text:find("restores[^\n]-mana")
    if subID == 1 then rec.kind = (mp and not hp) and "mpot" or (hp and "hpot" or nil)       -- potions
    elseif text:find("must remain seated") or text:find("while eating") or text:find("while drinking") then
      rec.kind = nil      -- plain food and drink (restore health or mana while seated) is not a boost: it never shows here
    end
    return rec.kind and rec or nil
  end
  local isBuff = text:find("for %d+ min") or text:find("for %d+ hour") or text:find("for %d+ sec") or text:find("for %d+ minute")
  if text:find("fishing") and (n:find("lure") or n:find("bauble") or n:find("nightcrawler") or n:find("fish lens") or n:find("hook") or text:find("lure")) and isBuff then rec.kind = "lure"; return rec end
  if (text:find("weapon") or n:find("poison")) and (n:find("stone") or n:find("oil") or n:find("poison") or n:find("whetstone") or n:find("weightstone") or n:find("sharpening")) then
    rec.kind = "weapon"
    rec.sharp = (text:find("sharp") or text:find("edged") or text:find("blade")) and not text:find("blunt") and "sharp" or nil
    rec.blunt = (text:find("blunt") or n:find("weightstone") or n:find("grinding")) and true or nil
    if rec.blunt then rec.sharp = nil end
    rec.rogue = n:find("poison") and true or nil
    rec.caster = (text:find("spell damage") or text:find("healing") or text:find("mana per")) and true or nil
    return rec
  end
  if not isBuff then return nil end
  if not text:find("increase") and not text:find("improve") and not text:find("protect") and not text:find("immune") and not text:find("well fed") and not text:find("regenerat") and not text:find("resist") then return nil end
  if text:find("well fed") then rec.kind = "food"; rec.aura = "Well Fed"
  elseif n:find("flask") or subID == 3 then rec.kind = "flask"
  elseif n:find("elixir") or subID == 2 then rec.kind = "elixir"
  elseif n:find("scroll") or subID == 4 then rec.kind = "scroll"
  elseif n:find("potion") or subID == 1 then rec.kind = "potion"
  else rec.kind = "other" end
  if not rec.aura then local sp = ns.Api.Old.GetItemSpell and A.Safe(ns.Api.Old.GetItemSpell, id); rec.aura = type(sp) == "string" and sp or nil end
  if not rec.aura then return nil end
  rec.text = text
  return rec
end

local function rescan()
  dirty = false
  local seen, out = {}, {}
  A.EachBagSlot(function(bag, slot, info)
    local id = info.id; if not id or seen[id] then return end
    seen[id] = true
    local r = recs[id]
    if r == nil then
      if not A.ItemInfo("item:" .. id) then return end    -- the game has not loaded this item yet: looked at again after the next bag change
      local ok, res = pcall(classify, id, bag, slot)
      r = (ok and res) or false; recs[id] = r
    end
    if r then out[#out + 1] = r end
  end)
  list = out
end

local function hasAura(name)
  if type(name) ~= "string" then return false end
  if A.InCombat() then return B.lastAura and B.lastAura[name] or false end   -- auras are hidden in combat on this game: what it was before the fight
  local found = false
  if C_UnitAuras and C_UnitAuras.GetAuraDataBySpellName then
    local ok, d = pcall(C_UnitAuras.GetAuraDataBySpellName, "player", name, "HELPFUL"); found = ok and type(d) == "table"
  elseif AuraUtil and AuraUtil.FindAuraByName then
    local ok, n = pcall(AuraUtil.FindAuraByName, name, "player", "HELPFUL"); found = ok and n ~= nil
  end
  B.lastAura = B.lastAura or {}; B.lastAura[name] = found
  return found
end
local function inInstance() local ok, a, t = pcall(_G.IsInInstance); return ok and a and t ~= nil and t ~= "none" or false end
local function count(id) return A.ItemCount(id) end
local function vital(mana)       -- health or mana as 0..1 (nil when unknown or hidden); mana only for a class that uses it
  local f, m = _G.UnitHealth, _G.UnitHealthMax
  if mana then
    local _, tok = A.Safe(_G.UnitPowerType, "player"); if tok ~= "MANA" and not (_G.UnitPowerMax and (A.Num(A.Safe(_G.UnitPowerMax, "player", 0)) or 0) > 0) then return nil end
    f, m = _G.UnitPower, _G.UnitPowerMax
    local a, b = A.Num(A.Safe(f, "player", 0)), A.Num(A.Safe(m, "player", 0)); return (a and b and b > 0) and a / b or nil
  end
  local a, b = A.Num(A.Safe(f, "player")), A.Num(A.Safe(m, "player")); return (a and b and b > 0) and a / b or nil
end
local function player() local _, c = A.Safe(_G.UnitClass, "player"); return { class = A.Str(c), level = A.Num(A.Safe(_G.UnitLevel, "player")) or 1 } end

-- the weapon on your main hand: its kind, and whether it already carries a temporary boost
local function mainHand()
  local id = _G.GetInventoryItemID and A.Safe(_G.GetInventoryItemID, "player", 16)
  if type(id) ~= "number" then return nil end
  local _, _, _, _, _, c, s = A.ItemFast("item:" .. id)
  local has = _G.GetWeaponEnchantInfo and A.Safe(_G.GetWeaponEnchantInfo)
  return { id = id, sub = (c == 2) and s or nil, enchanted = has == true or has == 1 }
end
local SHARP = { [0] = true, [1] = true, [6] = true, [7] = true, [8] = true, [9] = true, [15] = true }
local BLUNT = { [4] = true, [5] = true, [10] = true, [13] = true }
local NOWEAPON = { [2] = true, [3] = true, [16] = true, [18] = true, [19] = true }   -- bows, guns, thrown, crossbows, wands
local function best(cands, P)
  local top
  for _, r in ipairs(cands) do
    if r.req <= P.level and (not top or r.req > top.req or (r.req == top.req and count(r.id) > count(top.id))) then top = r end
  end
  return top
end
local function weaponFit(r, class, main)
  local fit = true
  if r.rogue then fit = class == "ROGUE"
  elseif r.caster then fit = CASTER[class] or (not MELEE[class])
  elseif CASTER[class] or main.sub == 20 then fit = false end
  if fit and r.sharp and not (main.sub and SHARP[main.sub]) then fit = false end
  if fit and r.blunt and not (main.sub and BLUNT[main.sub]) then fit = false end
  return fit
end

-- the open vendor, read once (items the game has not loaded yet are skipped and read again when they arrive)
local function readVendor()
  vendorList = {}
  local n = A.Num(A.Safe(_G.GetMerchantNumItems)) or 0
  for i = 1, math.min(n, 120) do
    local link = A.Safe(_G.GetMerchantItemLink, i)
    local id = type(link) == "string" and tonumber(link:match("item:(%d+)"))
    if id then
      local r = recs[id]
      if r == nil and A.ItemInfo("item:" .. id) then local ok, res = pcall(classify, id); r = (ok and res) or false; recs[id] = r end
      if r then local _, _, price = A.Safe(ns.Api.Old.GetMerchantItemInfo, i); vendorList[#vendorList + 1] = { r = r, price = tonumber(price) or 0 } end
    end
  end
end

-- the lines for the card: { type = kind key, text = ... }
function B.Lines(P)
  P = P or player()
  local rows = {}
  if #list == 0 and not vendorOpen then return rows end
  local inst, class = inInstance(), P.class
  local resting = _G.IsResting and A.Safe(_G.IsResting)
  local mounted = _G.IsMounted and A.Safe(_G.IsMounted)
  local by = {}
  for _, r in ipairs(list) do by[r.kind] = by[r.kind] or {}; table.insert(by[r.kind], r) end
  local main, now = nil, A.Now()
  local function row(kindKey, r, text, why)
    local n = count(r.id)
    local LBL = { weapon = "Weapon", lure = "Lure", eat = "Eat", drink = "Drink", kit = "Armor kit", camp = "Camp", food = "Food" }
    local short = LBL[kindKey] or text:match("^(%w+)") or text
    rows[#rows + 1] = { type = kindKey, icon = r.icon, use = r.id, why = text .. ". " .. why, text = short .. (n > 1 and ("  x" .. n) or "") }      -- one word on the card; what to do and why is in the tooltip
  end
  for _, k in ipairs(B.KINDS) do
    local here = k.where == "any" or inst or get("outdoors") == true
    local cands = by[k.key]
    if kindOn(k.key) and here and cands and not mounted then
      if k.key == "weapon" then
        main = main or mainHand()
        if main and not main.enchanted and not (main.sub and NOWEAPON[main.sub]) then
          local ok = {}
          for _, r in ipairs(cands) do if weaponFit(r, class, main) then ok[#ok + 1] = r end end
          local r = best(ok, P)
          if r then row("weapon", r, "Weapon: use " .. r.name, "Your main-hand weapon has nothing on it.") end
        end
      elseif k.key == "lure" then
        main = main or mainHand()
        if main and main.sub == 20 and not main.enchanted then
          local r = best(cands, P)
          if r then row("lure", r, "Fishing: put on " .. r.name, "Your fishing pole has no lure.") end
        end
      elseif k.key == "eat" or k.key == "drink" or k.key == "hpot" or k.key == "mpot" or k.key == "bandage" then
        local mana = k.key == "drink" or k.key == "mpot"
        local frac = vital(mana)
        local lim = (k.key == "hpot") and .6 or (k.key == "mpot") and .5 or .9
        local calm = k.key == "hpot" or k.key == "mpot" or not A.InCombat()
        if frac and frac < lim and calm then
          local r = best(cands, P)
          if r then row(k.key, r, (k.key == "eat" and "Eat " or k.key == "drink" and "Drink " or "Use ") .. r.name, (mana and "Your mana is at " or "Your health is at ") .. math.floor(frac * 100 + .5) .. "%.") end
        end
      elseif k.key == "kit" or k.key == "camp" then
        if not (k.key == "camp" and (inst or resting)) then
          local r = best(cands, P)
          if r then
            firstSeen[r.id] = firstSeen[r.id] or now
            if now - firstSeen[r.id] < (k.key == "kit" and 600 or 900) then
              if k.key == "kit" then row("kit", r, "Armor kit: use " .. r.name, "Put it on armor that has none yet.")
              else row("camp", r, "Camp: place " .. r.name, (r.bonus and r.bonus ~= "" and ("Bonus: " .. r.bonus .. ". ") or "") .. "Place it where you want to rest.") end
            end
          end
        end
      else
        local usable, active = {}, false
        for _, r in ipairs(cands) do
          if r.req <= P.level and statFits(r.text or "", class) then usable[#usable + 1] = r; if hasAura(r.aura) then active = true end end
        end
        if (k.key == "flask" or k.key == "elixir") and not active then   -- a flask already on you means no elixir line, and the other way round
          for _, other in ipairs({ "flask", "elixir" }) do for _, r in ipairs(by[other] or {}) do if hasAura(r.aura) then active = true end end end
        end
        if not active then
          local r = best(usable, P)
          if r then row(k.key, r, (k.key == "food" and "Eat " or "Use ") .. r.name, "It is not on you yet.") end
        end
      end
    end
  end
  -- at a vendor: only a kind you hold none of, that fits your class and level
  if vendorOpen and get("vendor") ~= false then
    if not vendorList then readVendor() end
    local have, pick = {}, {}
    for _, r in ipairs(list) do have[r.kind] = true end
    local mh = mainHand()
    for _, e in ipairs(vendorList or {}) do
      local r = e.r
      if KIND[r.kind] and kindOn(r.kind) and not have[r.kind] and r.req <= P.level then
        local fit = true
        if r.kind == "weapon" then fit = mh and not (mh.sub and NOWEAPON[mh.sub]) and weaponFit(r, class, mh) or false
        elseif r.kind == "lure" then fit = mh and mh.sub == 20 or false
        elseif r.kind == "camp" or r.kind == "scroll" then fit = false
        elseif r.kind ~= "kit" then fit = statFits(r.text or "", class) end
        if fit and (not pick[r.kind] or r.req > pick[r.kind].r.req) then pick[r.kind] = e end
      end
    end
    local shown = 0
    for _, k in ipairs(B.KINDS) do
      local e = pick[k.key]
      if e and shown < 3 then
        shown = shown + 1
        local price = (e.price > 0) and (" for " .. A.Money(e.price)) or ""
        rows[#rows + 1] = { type = "vendor", icon = e.r.icon, text = "|cff60d060Buy:|r " .. e.r.name .. price .. "  |cff9a9aa5You carry no " .. k.label:lower() .. ".|r" }
      end
    end
  end
  return rows
end

-- ---------- the card ----------
local sig
function B.Update(force)
  if not ns.Modules.IsOn("boosts") then return end
  if dirty then rescan() end
  local rows = get("on") ~= false and B.Lines() or {}
  if #rows == 0 then if sig then ns.Dock.Hide("boosts"); sig = nil end return end
  local s = {}; for _, r in ipairs(rows) do s[#s + 1] = r.text end; s = table.concat(s, "\n")
  if s == sig and not force then return end
  sig = s
  local lt = {}; for _, k in ipairs(B.KINDS) do lt[#lt + 1] = { key = k.key, label = k.label } end; lt[#lt + 1] = { key = "vendor", label = "Buy at this vendor" }
  ns.Dock.Show("boosts", { icon = I .. "INV_Potion_93", title = "Boosts", w = 360, tint = { .4, .85, .5 }, rows = rows, lineTypes = lt,
    tip = "Mentor only suggests. Use the item from your bags. Right-click to snooze." })
end

local on = false
function B.Apply()
  local want = ns.Modules.IsOn("boosts")
  local evs = { "BAG_UPDATE_DELAYED", "PLAYER_LEVEL_UP", "GET_ITEM_INFO_RECEIVED", "MERCHANT_SHOW", "MERCHANT_CLOSED", "PLAYER_REGEN_ENABLED", "ZONE_CHANGED_NEW_AREA", "PLAYER_UPDATE_RESTING", "UNIT_AURA", "PLAYER_REGEN_DISABLED", "PLAYER_MOUNT_DISPLAY_CHANGED" }
  if want and not on then
    on = true
    for _, e in ipairs(evs) do
      ns.Ev.On(e, "boosts", function(...)
        if e == "MERCHANT_SHOW" then vendorOpen = true; vendorList = nil
        elseif e == "MERCHANT_CLOSED" then vendorOpen = false; vendorList = nil
        elseif e == "UNIT_AURA" then if (...) ~= "player" then return end
        elseif e == "GET_ITEM_INFO_RECEIVED" then if #list > 0 then return end dirty = true; vendorList = nil
        elseif e == "BAG_UPDATE_DELAYED" or e == "PLAYER_LEVEL_UP" then dirty = true end
        ns.Ev.Coalesce("boosts", .5, B.Update)
      end)
    end
    ns.Ev.Coalesce("boosts", 2, B.Update)
  elseif not want and on then
    on = false
    for _, e in ipairs(evs) do ns.Ev.Off(e, "boosts") end
    ns.Dock.Hide("boosts"); sig = nil
  end
end
function B.OnLogin() B.Apply() end
function B.Refresh() dirty = true; B.Update(true) end
function B.Report()
  if dirty then rescan() end
  local L = { "=== Boosts report ===", ("card on=%s outdoors=%s vendor=%s items found=%d"):format(tostring(get("on") ~= false), tostring(get("outdoors") == true), tostring(get("vendor") ~= false), #list) }
  for _, r in ipairs(list) do L[#L + 1] = ("%s x%d: %s, needs level %d%s"):format(r.name, count(r.id), r.kind, r.req, r.aura and (", buff " .. r.aura .. (hasAura(r.aura) and " (on you)" or "")) or "") end
  for _, r in ipairs(B.Lines()) do L[#L + 1] = "line [" .. r.type .. "] " .. r.text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "") end
  return table.concat(L, "\n")
end
function B.Preview()
  ns.Preview.Show("boosts", "Boosts preview", function(p)
    local rows = B.Lines(); p:Box(0, 0, 330, 24 + math.max(1, #rows) * 18, .05, .06, .08, .9)
    if #rows == 0 then p:Text(8, 6, "Nothing to suggest right now", .8, .8, .8) end
    for i, r in ipairs(rows) do p:Text(8, 6 + (i - 1) * 18, (r.text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")), .8, 1, .8) end
  end)
end

local defs = {
  { key = "on", default = true, kind = "check", label = "Suggest", tip = "Suggest boosts from my bags. Off: no boost lines at all.", tab = "Boosts", preview = true },
  { key = "outdoors", default = false, kind = "check", label = "Outdoors", tip = "Elixirs, flasks, scrolls and potions: also outdoors. Off: those four only show in dungeons, raids and battlegrounds.", tab = "Boosts" },
  { key = "vendor", default = true, kind = "check", label = "Vendor", tip = "At a vendor, suggest boosts to buy. While a vendor window is open, Mentor reads the vendor's list and suggests a kind you carry none of, that fits your class and level.", tab = "Boosts" },
}
for _, k in ipairs(B.KINDS) do defs[#defs + 1] = { key = "k_" .. k.key, default = true, kind = "check", label = k.label, tip = k.tip, tab = "Kinds", preview = true } end
S.Define("boosts", defs)
S.OnChange("boosts", "boosts", function() B.Refresh() end)

-- The Use buttons on the Boosts card rows (the Dock calls this for a row with r.use = item id): a clickable icon and a visible Use button, both secure item clicks.
function ns.DockUse(f, n, r, ty, rh)
  f.rowUse = f.rowUse or {}; f.rowUse2 = f.rowUse2 or {}
  local ub, u2 = f.rowUse[n], f.rowUse2[n]
  if not ub then
    local ok, nb = pcall(CreateFrame, "Button", nil, f.body, "SecureActionButtonTemplate")
    if ok and nb then
      ub = nb; ub:RegisterForClicks("AnyUp", "AnyDown"); ub:SetAttribute("type", "item"); ub:SetSize(22, 22)
      ub.hl = ub:CreateTexture(nil, "OVERLAY"); ub.hl:SetAllPoints(); ub.hl:SetColorTexture(1, 1, 1, .22); ub.hl:Hide()
      ub:SetScript("OnEnter", function(b) b.hl:Show(); if GameTooltip and b.itemID then GameTooltip:SetOwner(b, "ANCHOR_RIGHT"); pcall(GameTooltip.SetHyperlink, GameTooltip, "item:" .. b.itemID); if b.why then GameTooltip:AddLine(b.why, .8, .8, .8, true) end GameTooltip:AddLine("Click the icon to use it.", .4, 1, .4); GameTooltip:Show() end end)
      ub:SetScript("OnLeave", function(b) b.hl:Hide(); if GameTooltip then GameTooltip:Hide() end end)
      f.rowUse[n] = ub
    end
  end
  if not u2 then
    local ok, nb = pcall(CreateFrame, "Button", nil, f.body, "SecureActionButtonTemplate")
    if ok and nb then
      u2 = nb; u2:RegisterForClicks("AnyUp", "AnyDown"); u2:SetAttribute("type", "item"); u2:SetSize(42, 18)
      u2.bg = ns.Window.fill(u2, "BACKGROUND", "btn", nil, "field"); u2.bg:SetAllPoints()
      u2.hl = u2:CreateTexture(nil, "HIGHLIGHT"); u2.hl:SetAllPoints(); u2.hl:SetColorTexture(1, 1, 1, .18)
      u2.t = ns.Window.text(u2, "GameFontHighlightSmall", "text"); u2.t:SetPoint("CENTER"); u2.t:SetText("Use")
      u2:SetScript("OnEnter", function(b) if GameTooltip and b.itemID then GameTooltip:SetOwner(b, "ANCHOR_RIGHT"); pcall(GameTooltip.SetHyperlink, GameTooltip, "item:" .. b.itemID); if b.why then GameTooltip:AddLine(b.why, .8, .8, .8, true) end GameTooltip:Show() end end)
      u2:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
      f.rowUse2[n] = u2
    end
  end
  local lvl = (tonumber(f.body:GetFrameLevel()) or 1) + 3
  if ub then ub.itemID = r.use; ub.why = r.why; ub:SetAttribute("item", "item:" .. r.use); ub:ClearAllPoints(); ub:SetPoint("TOPLEFT", 2, -ty - math.floor((rh - 2 - 22) / 2)); ub:SetFrameLevel(lvl); ub:Show() end
  if u2 then u2.itemID = r.use; u2.why = r.why; u2:SetAttribute("item", "item:" .. r.use); u2:ClearAllPoints(); u2:SetPoint("TOPRIGHT", -4, -ty - math.floor((rh - 2 - 18) / 2)); u2:SetFrameLevel(lvl); u2:Show() end
end
ns.Mark("Extras/Boosts")
AzerothMentor5NS.disk = "5.0.824"      -- the version of these files (Core/Lazy.lua: Disk)

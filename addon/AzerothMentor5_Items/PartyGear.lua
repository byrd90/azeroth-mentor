-- PartyGear: who in your group would gain from an item. Ported from 4.6 (Items.lua party gear).
-- The game only lets an add-on read another player's gear after an inspect, and only when they are close. Mentor inspects one member at a time,
-- never in a fight and never while you have the Inspect window open, remembers what it saw for a few minutes, and does nothing at all outside a group.
local ns = AzerothMentor5NS
local PG = { cache = {}, last = 0 }
ns.PartyGear = PG
local S, A = ns.Settings, ns.Api
local function get(k) return S.Get("gear", k) end
local SLOTS = { INVTYPE_HEAD = { 1 }, INVTYPE_NECK = { 2 }, INVTYPE_SHOULDER = { 3 }, INVTYPE_CHEST = { 5 }, INVTYPE_ROBE = { 5 }, INVTYPE_WAIST = { 6 }, INVTYPE_LEGS = { 7 },
  INVTYPE_FEET = { 8 }, INVTYPE_WRIST = { 9 }, INVTYPE_HAND = { 10 }, INVTYPE_FINGER = { 11, 12 }, INVTYPE_TRINKET = { 13, 14 }, INVTYPE_CLOAK = { 15 },
  INVTYPE_2HWEAPON = { 16 }, INVTYPE_WEAPON = { 16 }, INVTYPE_WEAPONMAINHAND = { 16 }, INVTYPE_WEAPONOFFHAND = { 17 }, INVTYPE_SHIELD = { 17 }, INVTYPE_HOLDABLE = { 17 },
  INVTYPE_RANGED = { 18 }, INVTYPE_RANGEDRIGHT = { 18 }, INVTYPE_THROWN = { 18 }, INVTYPE_RELIC = { 18 } }
-- what each class can wear (the same rules as 4.6)
local ARMOR_BEST = { PRIEST = 1, MAGE = 1, WARLOCK = 1, ROGUE = 2, DRUID = 2, HUNTER = 2, SHAMAN = 2, WARRIOR = 3, PALADIN = 3 }
local SHIELD = { WARRIOR = true, PALADIN = true, SHAMAN = true }
local WEAPONS = ns.WEAPON_USE      -- Core/Api.lua
-- Forever (ForeverDB + Eternadex, Nov 2026): rogues use 1H axes; shaman 2H axes and maces are not counted (no way to learn them is known); mail comes at 40 for hunters and shamans, plate at 40 for warriors and paladins
local LATE_ARMOR = { HUNTER = true, SHAMAN = true, WARRIOR = true, PALADIN = true }
local function classCanUse(cls, classID, sub, level)
  if classID == 4 then
    if sub == 0 or sub == 5 then return true end
    if sub == 6 then return SHIELD[cls] or false end
    local best = ARMOR_BEST[cls]; if not best then return nil end
    if LATE_ARMOR[cls] and (tonumber(level) or 1) >= 40 then best = best + 1 end
    if sub >= 1 and sub <= 4 then return sub <= best end
  elseif classID == 2 then
    local list = WEAPONS[cls]; if not list then return nil end
    for _, w in ipairs(list) do if w == sub then return true end end
    return false
  end
  return nil
end
local function clean(v) if v ~= nil and _G.issecretvalue and _G.issecretvalue(v) then return nil end return v end
local function partyUnits()
  local out = {}
  for i = 1, 4 do local u = "party" .. i; if _G.UnitExists and A.Yes(_G.UnitExists, u) then out[#out + 1] = u end end
  return out
end
local function guidOf(u) local g = clean(A.Safe(_G.UnitGUID, u)); if type(g) == "string" then return g end end
local function itemInfo(link) return A.Safe(ns.Api.Old.GetItemInfo, link) end
local function ilvlOf(link)
  if not link then return nil end
  local d = _G.C_Item and _G.C_Item.GetDetailedItemLevelInfo and A.Safe(_G.C_Item.GetDetailedItemLevelInfo, link)
  if type(d) == "number" and d > 0 then return d end
  local _, _, _, il = itemInfo(link)
  return tonumber(il)
end
function PG.Request(unit)
  if _G.InCombatLockdown and _G.InCombatLockdown() then return end
  if _G.InspectFrame and _G.InspectFrame.IsShown and _G.InspectFrame:IsShown() then return end
  local now = _G.GetTime and _G.GetTime() or 0
  if now - PG.last < 2.5 then return end
  local guid = guidOf(unit); if not guid then return end
  local c = PG.cache[guid]
  if c and now - c.t < 180 then return end
  if _G.CanInspect and not A.Yes(_G.CanInspect, unit) then return end
  if _G.CheckInteractDistance and not A.Yes(_G.CheckInteractDistance, unit, 1) then return end
  if not _G.NotifyInspect then return end
  PG.last = now; PG.want = guid; PG.asked = (PG.asked or 0) + 1
  pcall(_G.NotifyInspect, unit)
end
function PG.Read(guid)
  local unit
  for _, u in ipairs(partyUnits()) do if guidOf(u) == guid then unit = u end end
  if not unit then return end
  local rec = { t = _G.GetTime and _G.GetTime() or 0, slots = {}, links = {} }
  for s = 1, 18 do
    if s ~= 4 then
      local link = _G.GetInventoryItemLink and A.Safe(_G.GetInventoryItemLink, unit, s)
      rec.slots[s] = (type(link) == "string") and (ilvlOf(link) or 1) or 0
      if type(link) == "string" then rec.links[s] = link end
      if s == 16 and type(link) == "string" then local loc = select(9, itemInfo(link)); rec.twoHand = (loc == "INVTYPE_2HWEAPON") end
    end
  end
  PG.cache[guid] = rec; PG.reads = (PG.reads or 0) + 1
end
-- stat score of what a member wears in a slot, with the weights for THEIR class: a number, 0 for an empty slot, nil when the stats cannot be read yet
local function wornScore(rec, slot, w)
  if (rec.slots[slot] or 0) == 0 then return 0 end
  local l = rec.links and rec.links[slot]; if not l then return nil end
  local st = ns.Gear.Read(l); if not st then return nil end
  return ns.Gear.Score(st, w)
end
-- better ("empty" | a number | nil), known, note, unit ("%" = better stats, nil = item levels)
-- what a member does in the group: a healer's and a tank's gear is not a damage dealer's. A druid with a rage bar is a bear (remembered: between pulls he may be in another shape). nil = not known
local bears = {}
function PG.GoalOf(unit, cls, rec)
  local role = clean(A.Safe(_G.UnitGroupRolesAssigned, unit)); local goal = role == "TANK" and "TANK" or role == "HEALER" and "HEAL" or nil
  if cls == "DRUID" then local g = guidOf(unit); if g and A.Num(A.Safe(_G.UnitPowerType, unit)) == 1 then bears[g] = true end if g and bears[g] and goal ~= "HEAL" then goal = "TANK" end end
  local W = ns.Data and ns.Data.WEIGHTS and ns.Data.WEIGHTS[cls or ""]
  -- 5.0.834: no role set: a druid, shaman or priest in caster or healer gear is judged as one, by what they wear
  if not goal and rec and rec.links and (cls == "DRUID" or cls == "SHAMAN" or cls == "PALADIN" or cls == "PRIEST") and ns.Gear and ns.Gear.Read then
    local hit, cast, heal = 0, 0, 0
    for _, l in pairs(rec.links) do local st = l and ns.Gear.Read(l); if type(st) == "table" then hit = hit + (st.STR or 0) + (st.AGI or 0) + (st.AP or 0) * .5; cast = cast + (st.INT or 0) + (st.SP or 0); heal = heal + math.max(0, (st.HEAL or 0) - (st.SP or 0)) end end
    if cls == "PRIEST" or cast + heal > hit * 1.4 then goal = heal > cast * .5 and "HEAL" or (cls == "DRUID" or cls == "SHAMAN") and "DPS" or nil end
  end
  return goal and W and W[goal] and goal or "SOLO"
end
function PG.Compare(unit, equipLoc, ilvl, link)
  local guid = guidOf(unit); local rec = guid and PG.cache[guid]
  local _, cls = A.Safe(_G.UnitClass, unit)
  cls = clean(cls); rec.level = A.Num(A.Safe(_G.UnitLevel, unit)) or rec.level; return PG.CompareRec(rec, cls, equipLoc, ilvl, link, type(cls) == "string" and PG.GoalOf(unit, cls, rec) or nil)      -- 5.0.829: their own job, not the one you picked for yourself
end
PG.CanUse, PG.SLOTS = classCanUse, SLOTS
-- the same comparison for a saved record (a group member's inspect, or another of your characters' worn gear): rec = { slots = { [slot] = item level or 0 }, links, twoHand }
function PG.CompareRec(rec, cls, equipLoc, ilvl, link, goal)
  local slots = SLOTS[equipLoc]
  if not (rec and slots) then return nil, false end
  do local any = false; for _, v in pairs(rec.slots or {}) do if (tonumber(v) or 0) > 0 then any = true; break end end
     if not any then return nil, false end end   -- an inspect that came back with nothing was not read: do not call their slots empty
  local isOff = (equipLoc == "INVTYPE_SHIELD" or equipLoc == "INVTYPE_HOLDABLE" or equipLoc == "INVTYPE_WEAPONOFFHAND")
  local is2H = (equipLoc == "INVTYPE_2HWEAPON")
  local isMain = (equipLoc == "INVTYPE_WEAPON" or equipLoc == "INVTYPE_WEAPONMAINHAND")
  if rec.twoHand and isOff then return nil, true end
  local w, nscore
  if link and ns.Gear and ns.Gear.Weights and ns.Gear.Read and ns.Gear.Score then
    if type(cls) == "string" then
      w = ns.Gear.Weights(cls, goal, rec.level)
      local st = w and ns.Gear.Read(link)
      if st and ns.Gear.Fits and not ns.Gear.Fits(st, w) then return nil, true end      -- 5.0.829: made for another class
      if st then nscore = ns.Gear.Score(st, w) end
    end
  end
  local function pct(new, cur) if cur <= 0 then return (new > 0) and 100 or nil end local p = math.floor((new - cur) / cur * 100 + .5); return (p >= 3) and p or nil end
  local function byStats(cur, note)
    if nscore and cur then local p = pct(nscore, cur); if p then return p, true, note, "%" end return nil, true end
  end
  local function byLevel(cur, note) if (ilvl or 0) > cur then return (ilvl - cur), true, note end return nil, true end
  if rec.twoHand and isMain then
    local r1, r2, r3, r4 = byStats(wornScore(rec, 16, w), "replaces their two-hander")
    if r2 then return r1, r2, r3, r4 end
    return byLevel(rec.slots[16] or 0, "replaces their two-hander")
  end
  if is2H and not rec.twoHand then
    local cur = rec.slots[16]
    if cur == nil then return nil, true end
    if cur == 0 then return "empty", true end
    local off = rec.slots[17] or 0
    local note = (off > 0) and "replaces their main hand and off-hand" or nil
    local m, o = wornScore(rec, 16, w), wornScore(rec, 17, w)
    if m and o then local r1, r2, r3, r4 = byStats(m + o, note); if r2 then return r1, r2, r3, r4 end end
    return byLevel(cur, note)
  end
  local worstIl, worstSc, scoreKnown = nil, nil, true
  for _, s in ipairs(slots) do
    local cur = rec.slots[s]
    if cur ~= nil then
      if worstIl == nil or cur < worstIl then worstIl = cur end
      local sc = wornScore(rec, s, w)
      if sc == nil then scoreKnown = false elseif worstSc == nil or sc < worstSc then worstSc = sc end
    end
  end
  if worstIl == nil then return nil, true end
  if worstIl == 0 then return "empty", true end
  if scoreKnown and worstSc then local r1, r2, r3, r4 = byStats(worstSc); if r2 then return r1, r2, r3, r4 end end
  return byLevel(worstIl)
end
-- a weapon is only announced when the member already carries that weapon type (so we know they have the skill)
local function skillProven(unit, classID, sub)
  if classID ~= 2 then return true end
  local gi = (_G.C_Item and _G.C_Item.GetItemInfoInstant) or ns.Api.Old.GetItemInfoInstant
  if not (gi and _G.GetInventoryItemLink) then return false end
  for _, slot in ipairs({ 16, 17 }) do
    local l = A.Safe(_G.GetInventoryItemLink, unit, slot)
    if l then local _, _, _, _, _, cid, sid = A.Safe(gi, l); if cid == 2 and sid == sub then return true end end
  end
  return false
end
-- a list of "Tam (Druid): +5 item levels" strings for the members whose gear Mentor has seen, or nil
function PG.Upgrades(link)
  if type(link) ~= "string" then return nil end
  local name, _, _, ilvl, reqLevel, _, _, _, loc, _, _, classID, sub = itemInfo(link)
  if type(name) ~= "string" or not (classID == 2 or classID == 4) or not loc or loc == "" or not SLOTS[loc] then return nil end
  local ups, keys = {}, {}
  for _, unit in ipairs(partyUnits()) do
    local _, cls = A.Safe(_G.UnitClass, unit); cls = clean(cls)
    local nm = clean(A.Safe(_G.UnitName, unit))
    local lv = tonumber(clean(A.Safe(_G.UnitLevel, unit))) or 1
    if type(cls) == "string" and type(nm) == "string" then
      -- mail for hunters and shamans, plate for warriors and paladins come at level 40
      local tooSoon = classID == 4 and lv < 40 and ((sub == 4 and (cls == "WARRIOR" or cls == "PALADIN" or cls == "HUNTER" or cls == "SHAMAN")) or (sub == 3 and (cls == "HUNTER" or cls == "SHAMAN")))
      local proven = skillProven(unit, classID, sub)      -- 5.0.829: a weapon type they do not carry now is still listed (a druid who could use the polearm was left out), with a word about the skill
      if not tooSoon and classCanUse(cls, classID, sub, lv) == true and (tonumber(reqLevel) or 0) <= lv then
        local better, _, note, unitL = PG.Compare(unit, loc, tonumber(ilvl), link)
        local who = nm .. " (" .. cls:sub(1, 1) .. cls:sub(2):lower() .. ")"
        local skillNote = proven and "" or " (if they learned the weapon)"
        if better == "empty" then ups[#ups + 1] = who .. ": empty slot" .. skillNote; keys[#ups] = proven and 1000 or 500
        elseif type(better) == "number" then ups[#ups + 1] = who .. ": +" .. ((unitL == "%" and better > 300) and "300" or better) .. (unitL == "%" and "% better stats" or " item levels") .. (note and (" (" .. note .. ")") or "") .. skillNote; keys[#ups] = ((unitL == "%") and better or (better * 0.5)) * (proven and 1 or .5) end
      end
    end
  end
  if #ups == 0 then return nil end
  -- 5.0.310: biggest gain first, so the first line is who should roll for it
  local idx = {}; for i = 1, #ups do idx[i] = i end
  table.sort(idx, function(a, b) if keys[a] ~= keys[b] then return keys[a] > keys[b] end return a < b end)
  local sorted = {}; for i, k in ipairs(idx) do sorted[i] = ups[k] end
  return sorted, keys[idx[1]]
end
-- 5.0.319: who in the group can wear / use this kind of item (armor type or weapon type), whatever they wear now. Returns a list like { "Aldren (Paladin)" } and the type word ("Mail")
function PG.Wearers(link)
  if type(link) ~= "string" then return nil end
  local name, _, _, _, reqLevel, _, subName, _, loc, _, _, classID, sub = itemInfo(link)
  if type(name) ~= "string" or not (classID == 2 or classID == 4) then return nil end
  if classID == 4 and (not loc or loc == "" or not SLOTS[loc]) then return nil end
  local out = {}
  for _, unit in ipairs(partyUnits()) do
    local _, cls = A.Safe(_G.UnitClass, unit); cls = clean(cls)
    local nm = clean(A.Safe(_G.UnitName, unit))
    local lv = tonumber(clean(A.Safe(_G.UnitLevel, unit))) or 1
    if type(cls) == "string" and type(nm) == "string" and classCanUse(cls, classID, sub, lv) == true and (tonumber(reqLevel) or 0) <= lv then
      local tooSoon = classID == 4 and lv < 40 and ((sub == 4 and (cls == "WARRIOR" or cls == "PALADIN" or cls == "HUNTER" or cls == "SHAMAN")) or (sub == 3 and (cls == "HUNTER" or cls == "SHAMAN")))
      if not tooSoon then out[#out + 1] = nm .. " (" .. cls:sub(1, 1) .. cls:sub(2):lower() .. ")" end
    end
  end
  return out, (type(subName) == "string" and subName ~= "" and subName or nil)
end
-- who should roll: the group's biggest gain, counting you. Returns a text like "Tam (Druid)" and the gain, or nil
function PG.Best(link)
  local ups, topKey = PG.Upgrades(link)
  local bestWho, bestKey
  if ups then bestWho, bestKey = ups[1]:match("^(.-):"), topKey end
  local c = ns.Gear and ns.Gear.Compare and ns.Gear.Compare(link)
  if c and not c.close then
    local k = (c.kind == "empty") and 1000 or ((c.kind == "upgrade") and (c.pct or 0) or nil)
    if k and (not bestKey or k > bestKey) then bestWho, bestKey = "You", k end
  end
  return bestWho, bestKey
end
-- what Mentor has seen so far, for the Gear check report
function PG.Status()
  local n, names = 0, {}
  for g, rec in pairs(PG.cache) do n = n + 1; for _, u in ipairs(partyUnits()) do if guidOf(u) == g then names[#names + 1] = (clean(A.Safe(_G.UnitName, u)) or "?") end end end
  return ("Party gear: %s, in group %s, members seen %d (%s), inspects asked %d, read %d"):format(get("partyUp") ~= false and "on" or "off", tostring(_G.IsInGroup and _G.IsInGroup() == true), n, #names > 0 and table.concat(names, ", ") or "none", PG.asked or 0, PG.reads or 0)
end

-- ---------- the 6-second look at the group: only while you are in a group and the setting is on ----------
local function tick()
  for _, u in ipairs(partyUnits()) do PG.Request(u) end
end
local function gate() return get("partyUp") ~= false and _G.IsInGroup and _G.IsInGroup() == true and not (_G.InCombatLockdown and _G.InCombatLockdown()) end
function PG.Sync()
  if get("partyUp") ~= false and ns.Modules.IsOn("gear") and _G.IsInGroup and _G.IsInGroup() == true then ns.Sched.Every("partygear", 6, tick, gate)
  else ns.Sched.Stop("partygear") end
end
ns.Ev.On("INSPECT_READY", "partygear", function(_, guid) if PG.want and guid == PG.want then pcall(PG.Read, guid); PG.want = nil end end)
ns.Ev.On("GROUP_ROSTER_UPDATE", "partygear", function()
  local here = {}; for _, u in ipairs(partyUnits()) do local g = guidOf(u); if g then here[g] = true end end
  for g in pairs(PG.cache) do if not here[g] then PG.cache[g] = nil end end   -- forget people who left
  PG.Sync()
end)
PG.Sync()

-- ---------- the item tooltip line ----------
ns.Tips.Add("item", "partygear", function(tt, data, out)
  if get("partyUp") == false or not ns.Modules.IsOn("gear") or not (_G.IsInGroup and _G.IsInGroup() == true) then return end
  local link = data and data.link; if type(link) ~= "string" then return end
  if ns.Api.Old.IsEquippedItem and A.Yes(ns.Api.Old.IsEquippedItem, link) then return end
  local ups = PG.Upgrades(link); if not ups then return end
  ns.Tips.Line(out, "Mentor: upgrade for your party: " .. table.concat(ups, "; ") .. ".", nil, .55, .9, 1)
end, 21)

-- ---------- the loot pop-up: a roll or a drop that would upgrade someone in your group ----------
local carded = {}
function PG.Card(link, why)
  if get("partyUp") == false or get("partyCard") == false or type(link) ~= "string" then return end
  local ups = PG.Upgrades(link); if not ups then return end
  local id = link:match("item:(%d+)"); if id and carded[id] then return end
  if id then carded[id] = true end
  local rows = { { type = "item", text = link } }
  local best = PG.Best(link)
  if best then rows[#rows + 1] = { type = "who", text = "|cff80e680Should roll: " .. best .. "|r" } end
  for _, u in ipairs(ups) do rows[#rows + 1] = { type = "who", text = u } end
  ns.Dock.Show("partyup", { title = "Party", icon = "Interface\\Icons\\INV_Misc_Bag_10_Green", w = 340, rows = rows,
    tip = "A roll or drop that would improve what someone in your group wears (only members Mentor has inspected). Right-click to snooze.",
    lineTypes = { { key = "item", label = "The item" }, { key = "who", label = "Who gains" } } })
  return ups
end
ns.Mark("Items/PartyGear")

-- Alts: remembers what your other characters carry, so this one can say "your mage has a better staff in her bag". Only gear that is NOT soulbound is kept
-- (the only kind that can be handed over). One short write at logout-ish moments (bag changes, coalesced), a small table per character, names stay on this PC.
local ns = AzerothMentor5NS
local A = {}
ns.Alts = A
local W, S = ns.Window, ns.Settings
local CAP = 120      -- gear items remembered per character

local function store() AzerothMentor5DB.alts = AzerothMentor5DB.alts or {}; return AzerothMentor5DB.alts end
function A.Me() local g = _G.UnitGUID and _G.UnitGUID("player"); return type(g) == "string" and g or nil end

-- write this character down: name, class, level, and the loose (tradable) gear in its bags
function A.Record()
  local me = A.Me(); if not me then return end
  local p = ns.State.Player()
  local gear, n = {}, 0
  for _, rec in ipairs(ns.State.Items()) do
    local info = ns.Api.ItemInfo(rec.link)
    if info and (info.classID == 2 or info.classID == 4) and (info.loc or "") ~= "" and (info.loc ~= "INVTYPE_BAG") then
      -- bind type 0 = none, 2 = on equip (still tradable); 1/3/4 are soulbound
      local bind = select(14, ns.Api.Safe(_G.C_Item and _G.C_Item.GetItemInfo or ns.Api.Old.GetItemInfo, rec.link))
      if (bind == 0 or bind == 2) and n < CAP then gear[rec.id] = true; n = n + 1 end
    end
  end
  local bagSize = {}   -- slots of the four equipped bags (for Best for you: which character has a smaller bag than one on offer)
  do local C = _G.C_Container; local ns_, toinv = (C and C.GetContainerNumSlots) or _G.GetContainerNumSlots, (C and C.ContainerIDToInventoryID) or _G.ContainerIDToInventoryID
    if ns_ then for bag = 1, tonumber(_G.NUM_BAG_SLOTS) or 4 do local n = tonumber(ns.Api.Safe(ns_, bag)) or 0; bagSize[#bagSize + 1] = n end end end
  local trades = {}   -- the six crafts the Legacy guide counts (best skill seen is what matters)
  do local pr = ns.State.Professions(); for _, t in ipairs({ "Alchemy", "Blacksmithing", "Enchanting", "Engineering", "Leatherworking", "Tailoring" }) do if pr[t] then trades[t] = pr[t].rank end end end
  local worn = {}   -- what this character wears, slot -> item string (so another character's tooltip can say who would gain)
  do local GI = _G.GetInventoryItemLink
    if GI then for s = 1, 18 do if s ~= 4 then local l = ns.Api.Safe(GI, "player", s); if type(l) == "string" then worn[s] = l:match("|H(item:[^|]*)|h") or l end end end end end
  local old = store()[me]
  local trees, topGoal
  do local pts, bi
    if ns.Gear and ns.Gear.MyTrees then pts, bi = ns.Gear.MyTrees() end
    if pts then trees = pts; topGoal = ns.Gear.TalentGoal(p.classKey, bi, p.level) end end
  store()[me] = { roles = old and old.roles, trees = trees or (old and old.trees), autoGoal = topGoal or (old and old.autoGoal), worn = worn, trades = trades, bagSize = bagSize, name = ns.Api.FullName("player") or p.name, classKey = p.classKey, class = p.class, level = p.level, gear = gear, seen = (_G.time and _G.time()) or 0 }
end
ns.State.OnChange("bags", "alts", function() ns.Ev.Coalesce("altsrec", 4, A.Record) end)
ns.Ev.Login("alts", function() ns.Sched.After(6, A.Record) end)

-- items on other characters that would upgrade this one: { who, cls, id, name, icon, pct, kind }
function A.Evaluate()
  local rows, pending, me = {}, false, A.Me()
  for g, r in pairs(store()) do
    if g ~= me and type(r) == "table" and type(r.gear) == "table" then
      for id in pairs(r.gear) do
        local link = "item:" .. id
        local info = ns.Api.ItemInfo(link)
        if not info then pending = true else
          local c = ns.Gear.Compare(link)
          if c and c.kind == "pending" then pending = true
          elseif c and (c.kind == "upgrade" or c.kind == "empty") then
            rows[#rows + 1] = { who = r.name or "?", cls = r.class, id = id, name = info.name, icon = info.icon, pct = c.kind == "empty" and 1e9 or (c.pct or 0), kind = c.kind, text = ns.Gear.Text(c) }
          end
        end
      end
    end
  end
  table.sort(rows, function(a, b) return a.pct > b.pct end)
  while #rows > 12 do rows[#rows] = nil end
  return rows, pending
end

-- the dock card: shown when another character carries something for this one, or on request
function A.Card(force)
  if not ns.Modules.IsOn("items") or (not force and not S.Get("items", "altCard")) then return end
  local rows, pending = A.Evaluate()
  if pending and (A.tries or 0) < 3 then A.tries = (A.tries or 0) + 1; ns.Sched.After(20, function() A.Card(force) end) end
  if #rows == 0 then ns.Dock.Hide("altitems"); if force then ns.Dock.Show("altitems", { title = "Alts", icon = "Interface\\Icons\\INV_Misc_Bag_10", tip = "Upgrades your other characters could use from your bags. Right-click to snooze.", w = 280, rows = { { type = "none", text = "Nothing on your other characters beats what you wear." } }, lineTypes = { { key = "none", label = "Empty note" } } }) end return rows end
  local out = {}
  for i, r in ipairs(rows) do out[i] = { type = "item", icon = r.icon, tip = { "|cffffffff|Hitem:" .. tostring(r.id) .. ":::::::::::::|h[" .. tostring(r.name) .. "]|h|r", ("On %s. %s."):format(ns.Api.ClassText(r.who .. " (" .. (r.cls or "?") .. ")", r.cls), r.kind == "empty" and "Fills an empty slot on this character" or ("Better than what this character wears by " .. math.floor(r.pct + .5) .. "%")), "Move it by mail or the bank." }, text = ("%s: %s  %s"):format(ns.Api.ClassText(r.who .. " (" .. (r.cls or "?") .. ")", r.cls), r.name, r.kind == "empty" and "empty slot" or ("+" .. math.floor(r.pct + .5) .. "%")) } end
  ns.Dock.Show("altitems", { title = "Alts", icon = "Interface\\Icons\\INV_Misc_Bag_10", w = 340,
    tip = "Gear that is not soulbound on your other characters, and better than what this one wears. Move it by mail or the bank.", rows = out, lineTypes = { { key = "item", label = "Items" } } })
  return rows
end
function A.OnEvent(e) if e == "PLAYER_LEVEL_UP" or e == "PLAYER_EQUIPMENT_CHANGED" then ns.Ev.Coalesce("altcard", 8, function() A.Card() end); ns.Ev.Coalesce("altsrec", 4, A.Record) end end
ns.Ev.Login("altcard", function() if S.Get("items", "altCard") then ns.Sched.After(16, function() A.Card() end) end end)

function A.Count() local n = 0; for _ in pairs(store()) do n = n + 1 end return n end
function A.Forget() AzerothMentor5DB.alts = {}; A.Record() end
-- ---------- tooltips: which of your other characters would gain from an item, and which could use a food, drink or potion ----------
local CLS = { WARRIOR = "Warrior", PALADIN = "Paladin", HUNTER = "Hunter", ROGUE = "Rogue", PRIEST = "Priest", SHAMAN = "Shaman", MAGE = "Mage", WARLOCK = "Warlock", DRUID = "Druid" }
local MANA = { DRUID = 1, HUNTER = 1, MAGE = 1, PALADIN = 1, PRIEST = 1, SHAMAN = 1, WARLOCK = 1 }
local recCache = {}
local function recOf(g, r)
  local c = recCache[g]; if c and c.seen == r.seen then return c.rec end
  local rec, ok = { slots = {}, links = {} }, true
  for s = 1, 18 do if s ~= 4 then
    local l = r.worn[s]
    if l then
      local _, _, _, il, _, _, _, _, loc = ns.Api.Safe(ns.Api.Old.GetItemInfo, l)
      if not il then ok = false end
      rec.slots[s] = tonumber(il) or 1; rec.links[s] = l
      if s == 16 then rec.twoHand = (loc == "INVTYPE_2HWEAPON") end
    else rec.slots[s] = 0 end
  end end
  if ok then recCache[g] = { seen = r.seen, rec = rec } end
  return rec
end
local function provenSkill(rec, classID, sub)
  if classID ~= 2 then return true end
  local gi = (_G.C_Item and _G.C_Item.GetItemInfoInstant) or ns.Api.Old.GetItemInfoInstant; if not gi then return false end
  for _, s in ipairs({ 16, 17 }) do local l = rec.links[s]; if l then local _, _, _, _, _, cid, sid = ns.Api.Safe(gi, l); if cid == 2 and sid == sub then return true end end end
  return false
end
-- the jobs an alt's gear is judged for: the ones you ticked on its page, else the one its talents say, else the class default
local GOALS = { DPS = "Damage", TANK = "Tank", HEAL = "Heal", SOLO = "Solo" }
A.GOALS = GOALS
function A.Goals(r)
  local out = {}
  if type(r.roles) == "table" then for _, k in ipairs({ "DPS", "TANK", "HEAL", "SOLO" }) do if r.roles[k] then out[#out + 1] = (k == "DPS" and r.autoGoal == "SOLO") and "SOLO" or k end end end
  if #out == 0 and r.autoGoal then out[1] = r.autoGoal end
  if #out == 0 then out[1] = false end   -- false = the class default
  return out
end
-- a list of "Rook (Paladin 34): +12% better stats" for the other characters that gain from the item, or nil
function A.Upgrades(link)
  local PG = ns.PartyGear; if not (PG and PG.CompareRec and PG.CanUse and PG.SLOTS and ns.Gear and type(link) == "string") then return nil end
  local name, _, _, ilvl, req, _, _, _, loc, _, _, classID, sub, bind = ns.Api.Safe(ns.Api.Old.GetItemInfo, link)
  if type(name) ~= "string" or not (classID == 2 or classID == 4) or not loc or not PG.SLOTS[loc] or bind == 1 or bind == 4 then return nil end
  local me, ups, bg, bn = A.Me(), {}, nil, nil
  for g, r in pairs(store()) do
    if g ~= me and type(r) == "table" and type(r.worn) == "table" and r.classKey and r.name then
      local lv = tonumber(r.level) or 1
      if PG.CanUse(r.classKey, classID, sub, lv) == true and (tonumber(req) or 0) <= lv then
        local rec = recOf(g, r); rec.level = lv
        if provenSkill(rec, classID, sub) then
          local better, note, unitL
          for _, goal in ipairs(A.Goals(r)) do
            local b, _, n, u = PG.CompareRec(rec, r.classKey, loc, tonumber(ilvl), link, goal or nil)
            if b == "empty" then better, note, unitL = b, n, u; break end
            if type(b) == "number" and (type(better) ~= "number" or b > better) then better, note, unitL = b, n, u end
          end
          local who = ns.Api.ClassText(("%s (%s %d)"):format(r.name, CLS[r.classKey] or r.classKey, lv), r.classKey)
          do local sc = better == "empty" and 1e9 or type(better) == "number" and better or nil; if sc and (not bn or sc > bn) then bn, bg = sc, g end end      -- 5.0.843: who gains most (the smart bags sort by it)
          if better == "empty" then ups[#ups + 1] = who .. ": empty slot"
          elseif type(better) == "number" then ups[#ups + 1] = who .. ": +" .. ((unitL == "%" and better > 300) and "300" or better) .. (unitL == "%" and "% better stats" or " item levels") .. (note and (" (" .. note .. ")") or "") end
        end
      end
    end
  end
  if #ups == 0 then return nil end
  table.sort(ups)
  return ups, bg
end
-- 5.0.455: for the Alts overview: what each character could be given by another one (not soulbound gear in bags, you included), one list per character
local mapCache
ns.State.OnChange("bags", "altmap", function() mapCache = nil end)
function A.UpgradeMap()
  local t = (_G.GetTime and _G.GetTime()) or 0
  if mapCache and t - mapCache.t < 20 then return mapCache.v end
  local PG, out, pending, me, st = ns.PartyGear, {}, false, A.Me(), store()
  if not (PG and PG.CompareRec and PG.CanUse and PG.SLOTS and ns.Gear) then return out end
  local function add(tg, e) local l = out[tg]; if not l then l = {}; out[tg] = l end l[#l + 1] = e end
  -- for the character you are on: the existing check against what it wears right now
  if me then
    local rows, p = A.Evaluate(); if p then pending = true end
    for _, r in ipairs(rows) do add(me, { id = r.id, name = r.name, holder = ns.Api.ClassText(r.who, r.cls), text = r.text or "", pct = r.pct or 0 }) end
  end
  -- for the other characters: every loose item any character carries, against what that character wears
  for hg, h in pairs(st) do
    if type(h) == "table" and type(h.gear) == "table" then
      for id in pairs(h.gear) do
        local link = "item:" .. id
        local name, _, _, ilvl, req, _, _, _, loc, _, _, classID, sub, bind = ns.Api.Safe(ns.Api.Old.GetItemInfo, link)
        if type(name) ~= "string" then pending = true
        elseif (classID == 2 or classID == 4) and loc and PG.SLOTS[loc] and bind ~= 1 and bind ~= 4 then
          for tg, r in pairs(st) do
            if tg ~= hg and tg ~= me and type(r) == "table" and type(r.worn) == "table" and r.classKey and r.name then
              local lv = tonumber(r.level) or 1
              if PG.CanUse(r.classKey, classID, sub, lv) == true and (tonumber(req) or 0) <= lv then
                local rec = recOf(tg, r); rec.level = lv
                if provenSkill(rec, classID, sub) then
                  local better, note, unitL
                  for _, goal in ipairs(A.Goals(r)) do
                    local b, _, n, u = PG.CompareRec(rec, r.classKey, loc, tonumber(ilvl), link, goal or nil)
                    if b == "empty" then better, note, unitL = b, n, u; break end
                    if type(b) == "number" and (type(better) ~= "number" or b > better) then better, note, unitL = b, n, u end
                  end
                  if better == "empty" then add(tg, { id = id, name = name, holder = (hg == me) and "you" or ns.Api.ClassText(h.name or "?", h.classKey), text = "empty slot", pct = 1e9 })
                  elseif type(better) == "number" then add(tg, { id = id, name = name, holder = (hg == me) and "you" or ns.Api.ClassText(h.name or "?", h.classKey), text = "+" .. better .. (unitL == "%" and "% better stats" or " item levels") .. (note and (" (" .. note .. ")") or ""), pct = unitL == "%" and better or better * 2 }) end
                end
              end
            end
          end
        end
      end
    end
  end
  for _, l in pairs(out) do table.sort(l, function(a, b) if a.pct ~= b.pct then return a.pct > b.pct end return tostring(a.name) < tostring(b.name) end); while #l > 8 do l[#l] = nil end end
  mapCache = { t = pending and (t - 15) or t, v = out }
  return out
end
ns.Tips.Add("item", "altup", function(tt, data, out)
  if not ns.Modules.IsOn("items") or not S.Get("items", "altUp") then return end
  local link = data and data.link; if type(link) ~= "string" then return end
  if ns.Api.Old.IsEquippedItem and ns.Api.Safe(ns.Api.Old.IsEquippedItem, link) == true then return end
  local ups = A.Upgrades(link); if not ups then return end
  out.altShown = true
  local show = {}; for i = 1, math.min(#ups, 3) do show[i] = ups[i] end
  ns.Tips.Line(out, "Mentor: upgrade for your alts: " .. table.concat(show, "; ") .. (#ups > 3 and ("; +" .. (#ups - 3) .. " more") or "") .. ".", nil, .6, .85, 1)
end, 22)
-- food, drink, potions, bandages: which other characters are high enough (and use mana, for a mana item) to use it
local manaOf = {}
local function restoresMana(link, id)
  if manaOf[id] ~= nil then return manaOf[id] end
  local lines = ns.Api.ScanTooltip and ns.Api.ScanTooltip("hyperlink", link); if not lines then return nil end
  local m = false
  for _, l in ipairs(lines) do local t = l.text or l[1]; if type(t) == "string" and t:lower():find("mana", 1, true) and t:find("Restores") then m = true end end
  manaOf[id] = m; return m
end
ns.Tips.Add("item", "altuse", function(tt, data, out)
  if not ns.Modules.IsOn("items") or not S.Get("items", "altUse") then return end
  local link = data and data.link; if type(link) ~= "string" then return end
  local id = tonumber(link:match("item:(%d+)")); if not id then return end
  local _, _, _, _, req, _, _, _, _, _, _, classID, sub = ns.Api.Safe(ns.Api.Old.GetItemInfo, link)
  if classID ~= 0 or not (sub == 1 or sub == 5 or sub == 7) then return end
  local mana = restoresMana(link, id)
  local me, who = A.Me(), {}
  for g, r in pairs(store()) do
    if g ~= me and type(r) == "table" and r.name and (tonumber(r.level) or 1) >= (tonumber(req) or 0) and (not mana or MANA[r.classKey or ""]) then who[#who + 1] = ns.Api.ClassText(("%s (%s %d)"):format(r.name, CLS[r.classKey or ""] or "?", tonumber(r.level) or 1), r.classKey) end
  end
  if #who == 0 then return end
  table.sort(who)
  local show = {}; for i = 1, math.min(#who, 3) do show[i] = who[i] end
  ns.Tips.Line(out, "Mentor: your alts that can use this: " .. table.concat(show, ", ") .. (#who > 3 and (" +" .. (#who - 3) .. " more") or "") .. ".", nil, .6, .85, 1)
end, 23)
S.Define("items", {
  { key = "altUp", default = true, kind = "check", label = "Alt upgrades", tip = "Alt upgrade line in tooltips. On gear: which of your other characters would gain from it, and by how much, compared with what they wear. Needs each character to have logged in once with this version.", tab = "Alts" },
  { key = "altUse", default = true, kind = "check", label = "Alt food", tip = "Alt can-use line on food and potions. On food, drink, potions and bandages: which of your other characters are high enough to use it (mana items only count mana users).", tab = "Alts" },
  { key = "questWhere", default = true, kind = "check", label = "Turn in", tip = "Hold Shift on a quest item: who takes the quest, in which zone and where.", tab = "Alts" },
  { key = "questWait", default = true, kind = "check", label = "Waiting", tip = "A card (right-click to snooze) when another of your characters, or your own bank, holds an item for a quest this character can do now. Looks at login, when you level up and when you take a quest.", tab = "Alts" },
  { key = "altCard", default = true, kind = "check", label = "Alt card", tip = "Card for upgrades on other characters. A card (right-click to snooze) when another character carries tradable gear that beats yours.", tab = "Alts" },
})
ns.Mark("Items/Alts")

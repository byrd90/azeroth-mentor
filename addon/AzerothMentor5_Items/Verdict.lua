-- Verdict: the reasons behind a bag item's group, ported from the 4.6 classifier. Every rule adds a reason (group, text, confidence 1-3, where it came from);
-- the best-ranked group wins and the rest stay listed so the row tooltip can show why. Advice only. Things Mentor cannot read stay unknown: no guessing.
local ns = AzerothMentor5NS
local V = {}
ns.Verdict = V
local A, S = ns.Api, ns.Settings

local KEEP = { [6948] = "Your Hearthstone. Takes you home." }
local USE = { [12844] = "Use it to raise your Argent Dawn reputation.", [12840] = "Turn in to the Argent Dawn for reputation." }
local USERS = { [1] = { "Engineering" }, [4] = { "Jewelcrafting" }, [5] = { "Tailoring", "First Aid" }, [6] = { "Leatherworking" }, [7] = { "Blacksmithing", "Engineering", "Jewelcrafting" },
  [8] = { "Cooking" }, [9] = { "Alchemy", "Inscription" }, [12] = { "Enchanting" } }
V.USERS = USERS
local CRAFT = { "Alchemy", "Blacksmithing", "Enchanting", "Engineering", "Inscription", "Jewelcrafting", "Leatherworking", "Tailoring", "Cooking", "First Aid" }
local TOOLS = { "Fishing Pole", "Mining Pick", "Skinning Knife", "Blacksmith Hammer", "Arclight Spanner", "Gnomish Army Knife" }
local function money(c) return A.Money(c or 0) end
V.money = money

-- ---------- Auction House price: Auctionator or TSM when loaded; nil when nothing knows it ----------
V.altOf = {}      -- 5.0.759: item id -> the character (guid) a "keep for an alt" verdict named, for the mailbox
function V.AH(link)
  local id = tonumber(tostring(link or ""):match("item:(%d+)")); if not id then return nil end
  local v
  if _G.Auctionator and _G.Auctionator.API and _G.Auctionator.API.v1 and _G.Auctionator.API.v1.GetAuctionPriceByItemLink and type(link) == "string" then local ok, r = pcall(_G.Auctionator.API.v1.GetAuctionPriceByItemLink, "AzerothMentor5", link); if ok then v = tonumber(r) end end   -- the exact item (a "of Power" variant is not the plain one)
  if not v and _G.Auctionator and _G.Auctionator.API and _G.Auctionator.API.v1 then local ok, r = pcall(_G.Auctionator.API.v1.GetAuctionPriceByItemID, "AzerothMentor5", id); if ok then v = tonumber(r) end end
  if not v and _G.TSM_API and _G.TSM_API.GetCustomPriceValue then local ok, r = pcall(_G.TSM_API.GetCustomPriceValue, "DBMarket", "i:" .. id); if ok then v = tonumber(r) end end
  if not v and ns.Modules.IsOn("prices") and ns.Prices then ns.Prices.Watch(id); local p = ns.Prices.Own(id); if p then v = p end end   -- Mentor's own Auction House scan
  return v and v > 0 and math.floor(v) or nil
end
function V.HasPriceSource() return (_G.Auctionator and _G.Auctionator.API and true) or (_G.TSM_API and true) or false end

-- ---------- your professions: skill list, what this character saved last time, then the profession panel ----------
function V.Professions()
  local set, any = {}, false
  for name in pairs(ns.State.Professions() or {}) do set[name] = true; any = true end
  local g = ns.Alts and ns.Alts.Me and ns.Alts.Me()
  local r = g and AzerothMentor5DB and AzerothMentor5DB.alts and AzerothMentor5DB.alts[g]
  if r and type(r.profs) == "table" then for nm in pairs(r.profs) do if type(nm) == "string" then set[nm] = true; any = true end end end
  if not any and _G.GetProfessions and _G.GetProfessionInfo then
    local list = { A.Safe(_G.GetProfessions) }
    for i = 1, 6 do local idx = list[i]; if type(idx) == "number" then local nm = A.Safe(_G.GetProfessionInfo, idx); if type(nm) == "string" then set[nm] = true; any = true end end end
  end
  return any and set or nil
end
-- true + name when one of your professions uses it, false when none does, nil when your professions are unknown
local function professionFor(info, mine)
  if not mine then return nil end
  local need = (info.classID == 7 and USERS[info.subID or -1]) or CRAFT
  for _, n in ipairs(need) do if mine[n] then return true, n end end
  return false
end

-- ---------- facts from the tooltip: soulbound, starts a quest, class/race lists, bag size ----------
local function facts(rec)
  local lines = (rec.bag and rec.slot and A.ScanTooltip("bag", rec.bag, rec.slot)) or A.ScanTooltip("link", rec.link)
  local f = { lines = lines }
  if not lines then return f end
  local sb, qb = _G.ITEM_SOULBOUND or "Soulbound", _G.ITEM_BIND_ON_PICKUP or "Binds when picked up"
  f.bound = false
  for i, l in ipairs(lines) do
    local t = l.text or ""
    if t == sb or t == qb or t:find("Quest Item", 1, true) == 1 then f.bound = true end
    if t:find("Begins a Quest", 1, true) then f.startsQuest = true end
    local cl = t:match("^Classes:%s*(.+)$"); if cl then f.classList = cl end
    local rl = t:match("^Races:%s*(.+)$"); if rl then f.raceList = rl end
    local bs = t:match("^(%d+) Slot "); if bs then f.bagSlots = tonumber(bs) end
    local hol = t:match("^Holiday:%s*(.+)$") or (i <= 3 and nil); if hol then f.holiday = hol end
  end
  return f
end

-- ---------- quests: which quests in your log mention this item ----------
local function logQuests()
  local out, QL = {}, _G.C_QuestLog
  if QL and QL.GetNumQuestLogEntries and QL.GetInfo then
    local n = tonumber((A.Safe(QL.GetNumQuestLogEntries))) or 0
    for i = 1, n do
      local q = A.Safe(QL.GetInfo, i)
      if type(q) == "table" and not q.isHeader and q.questID then
        local e = { qid = q.questID, title = q.title or ("Quest " .. q.questID), objs = {} }
        e.ready = QL.ReadyForTurnIn and A.Yes(QL.ReadyForTurnIn, q.questID)
        local objs = QL.GetQuestObjectives and A.Safe(QL.GetQuestObjectives, q.questID)
        if type(objs) == "table" then for _, o in ipairs(objs) do if type(o) == "table" and type(o.text) == "string" then e.objs[#e.objs + 1] = o.text end end end
        out[#out + 1] = e
      end
    end
  elseif _G.GetNumQuestLogEntries and _G.GetQuestLogTitle then
    local n = tonumber((A.Safe(_G.GetNumQuestLogEntries))) or 0
    for i = 1, n do
      local title, _, _, isHeader, _, isComplete = A.Safe(_G.GetQuestLogTitle, i)
      if type(title) == "string" and not isHeader then
        local e = { qid = -i, title = title, objs = {}, ready = (isComplete == 1 or isComplete == true) }
        local c = tonumber((_G.GetNumQuestLeaderBoards and A.Safe(_G.GetNumQuestLeaderBoards, i))) or 0
        for j = 1, c do local text = A.Safe(_G.GetQuestLogLeaderBoard, j, i); if type(text) == "string" then e.objs[#e.objs + 1] = text end end
        out[#out + 1] = e
      end
    end
  end
  return out
end
V.LogQuests = logQuests
function V.QuestUse(name)
  if type(name) ~= "string" then return nil end
  local lname, out, open = name:lower(), {}, false
  for _, q in ipairs(logQuests()) do
    for _, o in ipairs(q.objs) do if o:lower():find(lname, 1, true) then out[#out + 1] = q.title .. (q.ready and ": ready to turn in" or ": in your quest log"); open = true; break end end
  end
  return #out > 0 and out or nil, open
end

-- ammo for the ranged weapon you wear: "arrow", "bullet" or nil
local function ammoKind()
  local id = _G.GetInventoryItemID and A.Safe(_G.GetInventoryItemID, "player", 18)
  if type(id) ~= "number" then return nil end
  local _, _, _, _, _, cid, sid = A.ItemFast(id)
  if cid ~= 2 then return nil end
  if sid == 2 or sid == 18 then return "arrow" elseif sid == 3 then return "bullet" end
end

-- empty bag slots and the smallest worn bag, for the bag verdict
local function bagState()
  local C = _G.C_Container
  local sizes, empty = {}, 0
  for b = 1, 4 do
    local n = (C and C.GetContainerNumSlots and A.Safe(C.GetContainerNumSlots, b)) or (_G.GetContainerNumSlots and A.Safe(_G.GetContainerNumSlots, b)) or 0
    if type(n) == "number" and n > 0 then sizes[#sizes + 1] = n else empty = empty + 1 end
  end
  table.sort(sizes)
  return sizes[1], empty
end

-- other characters of yours that could use it (class or race it is made for, or a profession that crafts with it). Soulbound items can't be sent.
local function altUsers(f, info)
  if f.bound ~= false then return nil end
  local out = {}
  for g, a in pairs(AzerothMentor5DB.alts or {}) do
    if type(a) == "table" and g ~= (ns.Alts and ns.Alts.Me and ns.Alts.Me()) then
      local why
      if f.classList and a.class and f.classList:find(a.class, 1, true) then why = "it is made for " .. a.class .. "s" end
      if not why and a.profs and info.classID ~= 2 and info.classID ~= 4 then
        local need = (info.classID == 7 and USERS[info.subID or -1]) or nil
        for _, n in ipairs(need or {}) do if a.profs[n] then why = "their " .. n .. " can use it"; break end end
      end
      if why then local iid = tonumber(tostring(info.link or ""):match("item:(%d+)")); if iid and not V.altOf[iid] then V.altOf[iid] = g end end
      if why then out[#out + 1] = ("%s: %s"):format(A.ClassText(("%s (%s %s)"):format(a.name or "?", a.class or "?", tostring(a.level or "?")), a.classKey or a.class), why) end
    end
  end
  table.sort(out)
  return #out > 0 and out or nil
end

-- ---------- things you drink, eat, read or throw (5.0.715) ----------
-- Judged by what the item says, not by the game's "can I use this right now" alone: that one also says no for a moment, and then every potion looked like something to sell.
local USEFUL = { WARRIOR = "Strength Agility Stamina Armor", PALADIN = "Strength Intellect Stamina Spirit Armor Mana", HUNTER = "Agility Stamina Intellect Armor Mana", ROGUE = "Agility Strength Stamina Armor",
  PRIEST = "Spirit Intellect Stamina Mana", SHAMAN = "Intellect Spirit Strength Agility Stamina Armor Mana", MAGE = "Intellect Spirit Stamina Mana", WARLOCK = "Intellect Stamina Spirit Mana", DRUID = "Spirit Intellect Agility Strength Stamina Armor Mana" }
local WORDS = { "Strength", "Agility", "Stamina", "Intellect", "Spirit", "Armor", "Mana" }
local function suits(class, set) local u = class and USEFUL[class]; if not u then return true end for w in pairs(set) do if u:find(w, 1, true) then return true end end return false end
-- -> group, text; nil when it is no use to you (then the price decides)
function V.Consumable(id, info, f, P)
  local usable = A.Safe((_G.C_Item and _G.C_Item.IsUsableItem) or _G.IsUsableItem, id) and true or false
  local use, set, any, heals = false, {}, false, false
  for _, l in ipairs(f.lines or {}) do
    local t = l.text
    if type(t) == "string" and not A.IsSecret(t) then
      local skill = t:match("^Requires ([%a ]+) %(%d+%)")
      if skill then local mine = V.Professions(); if mine and not mine[skill] then return nil end end      -- made for a profession you do not have
      if t:find("^Use:") then
        use = true; local low = t:lower()
        if low:find("restores", 1, true) then heals = true; if low:find("health", 1, true) then set.Stamina = true; any = true end end      -- healing suits everybody
        if low:find("experience gained", 1, true) then set.Stamina = true; any = true end
        for _, w in ipairs(WORDS) do if low:find(w:lower(), 1, true) then set[w] = true; any = true end end
      end
    end
  end
  if not use and not usable then return nil end
  local lvl, need = tonumber(P.level) or 1, info.minLevel or 0
  if any and not suits(P.classKey, set) then
    if f.bound == false then for g, a in pairs(AzerothMentor5DB.alts or {}) do
      if type(a) == "table" and a.name and a.classKey and a.classKey ~= P.classKey and suits(a.classKey, set) and need <= (tonumber(a.level) or 1) + 10 then V.altOf[id] = g; return "alt", ("No use to your %s, but good for %s."):format(P.class ~= "" and P.class or "class", A.ClassText(("%s (%s)"):format(a.name, a.class or a.classKey), a.classKey)) end
    end end
    return nil
  end
  if need > lvl then if need - lvl <= 10 then return "later", ("You can use it at level %d."):format(need) end return nil end
  if heals and need >= 1 and need + 25 <= lvl then      -- food, drink and potions far below your level
    -- 5.0.790: too weak for you is not "no use": an alt at the right level still wants it (a Healing Potion on a level 39 with alts at 12, 17 and 18)
    if f.bound == false then
      local me = _G.UnitGUID and A.Safe(_G.UnitGUID, "player"); local best, bg
      for g, a in pairs(AzerothMentor5DB.alts or {}) do
        local al = type(a) == "table" and tonumber(a.level)
        if al and a.name and g ~= me and need <= al and al < need + 25 and (not best or al > (tonumber(best.level) or 0)) then best, bg = a, g end
      end
      if best then V.altOf[id] = bg; return "alt", ("Weak at your level, but still good for %s."):format(A.ClassText(("%s (%s %d)"):format(best.name, best.class or best.classKey or "alt", tonumber(best.level) or 0), best.classKey)) end
    end
    V.weak = V.weak or {}; V.weak[id] = true
    return nil
  end
  return "use", heals and "Food, drink or potion you can use." or "Something you can use: potion, scroll, elixir or the like."
end

local function ahLimit() return (tonumber(S.Get("items", "ahLimit")) or 5) * 100 end

-- V.Classify(rec, info, kept) -> { group, reason, reasons, conf, source, value }
function V.Classify(rec, info, kept)
  local reasons = {}
  local function add(group, text, conf, src) reasons[#reasons + 1] = { group = group, text = text, conf = conf or 2, source = src or "item info" } end
  local over = ns.Items and ns.Items.Override and ns.Items.Override(rec.id)
  local id = rec.id
  if not info then return { group = "unsure", reason = "Still loading.", reasons = { { group = "unsure", text = "Still loading.", conf = 1, source = "Mentor" } }, conf = 1, source = "Mentor", value = 0 } end
  local f = facts(rec)
  local P = ns.State.Player()
  local q = rec.quality or info.quality or 1
  local sell = info.sell or 0
  local count = rec.count or 1
  local isGear = info.classID == 2 or info.classID == 4
  local tool = false
  if KEEP[id] then add("keep", KEEP[id], 3, "Wowhead item " .. id) end
  if kept then add("keep", "You chose to keep it.", 3, "your choice") end
  -- profession tools are used from the bags: never list them as vendor or worse gear
  do
    local nm = info.name or ""
    if info.classID == 2 and info.subID == 20 then tool = true end
    for _, t in ipairs(TOOLS) do if nm:find(t, 1, true) then tool = true end end
    if tool then add("keep", "A profession tool: you use it from your bags (fishing, mining, skinning, blacksmithing). Keep it, even though your class cannot wear it.", 3, "item type") end
  end
  if info.classID == 6 and (info.subID == 2 or info.subID == 3) then
    local kind, mine = ammoKind(), (info.subID == 2 and "arrow" or "bullet")
    if kind == mine then add("keep", "Ammo for the ranged weapon you wear. Keep it.", 3, "your ranged weapon")
    elseif kind then add("vendor", "Your ranged weapon uses " .. kind .. "s, not " .. mine .. "s. Vendor it unless you will switch weapons.", 2, "your ranged weapon")
    elseif P.classKey == "HUNTER" or P.classKey == "ROGUE" or P.classKey == "WARRIOR" then add("keep", "Ammo. You wear no ranged weapon now, so keep it for when you do.", 2, "item type") end
  end
  if info.classID == 12 then
    local lines, open = V.QuestUse(info.name)
    if lines then add("keep", "Quest item. " .. table.concat(lines, "; ") .. (open and ". Keep it until you finish." or ""), 3, "your quest log")
    else
      local a = ns.QuestItems and ns.QuestItems.Advice(id, f.bound)
      if a then add((a.group == "vendor" and sell <= 0) and "junk" or a.group, a.text, a.conf, a.source)
      else add("keep", "Quest item. No quest in your log uses it, and Mentor knows no quest that asks for it.", 1, "quest data") end
    end
  end
  if info.name and info.name:find("^Waylaid Crate") then add("keep", "A Waylaid Crate: fill it with the listed materials and hand it in for Merchant's Favor. It is worth more filled than sold.", 3, "Mentor") end
  if id == 6265 and P.classKey == "WARLOCK" then add("keep", "Soul Shard: your Warlock spells use it (pets, Healthstone, Soulstone, Ritual of Summoning). Keep a few.", 3, "your class") end

  -- gear for your class: the gear advisor judges by stat score against what you wear
  local cantText, downgrade
  if isGear and not tool and (info.loc or "") ~= "" then
    local c = ns.Gear and ns.Gear.Line and select(1, ns.Gear.Line(rec.link))
    if c and q == 0 and c.kind ~= "upgrade" and c.kind ~= "empty" then c = nil end   -- gray gear stays junk unless it really beats what you wear
    if c then
      local text = ns.Gear.Text(c)
      if c.kind == "upgrade" then add("upgrade", text, (c.pct or 0) >= 8 and 3 or 2, "Mentor gear score")
      elseif c.kind == "empty" then add("upgrade", text, 2, "your equipped gear")
      elseif c.kind == "later" then add("later", c.text or text, 2, "Mentor gear score")
      elseif c.kind == "cant" then cantText = c.text or text
      elseif c.kind == "beaten" then cantText = c.text or text; downgrade = true end
    end
  end
  -- collections
  local cg, cwhy = ns.Collect.Why(rec, info)
  if cg then add(cg, cwhy, 3, A.PetBook(info.name) and "item tooltip" or "Blizzard collections") end
  -- made for another class or race / another of your characters
  do
    local only
    if f.classList and P.class ~= "" and not f.classList:find(P.class, 1, true) then only = f.classList end
    local users = altUsers(f, info)
    local want = ns.Wanted and f.bound ~= true and ns.Wanted.Reason(id, info.name)
    if want then add("alt", want, 3, "your characters") end
    if users then add("alt", "Keep it for " .. table.concat(users, "; ", 1, math.min(3, #users)) .. ". It is not soulbound, so mail it to them.", 3, "your characters")
    elseif only then add("alt", ("Only %s can use this, not your character. Save it for an alt of that kind (or a friend), or vendor it for %s."):format(only, money(sell)), 2, "item tooltip") end
  end
  -- bags: bigger than the ones you wear, or an empty bag slot; otherwise good for a bank slot or a new alt
  if info.classID == 1 and (info.subID == 0 or info.subID == nil) and f.bagSlots then
    local small, empty = bagState()
    local up = false
    if (info.minLevel or 0) <= (P.level or 0) then
      if empty > 0 then add("upgrade", ("You have %d empty bag slot%s. Equip this bag for %d more slots."):format(empty, empty == 1 and "" or "s", f.bagSlots), 3, "your bags"); up = true
      elseif small and f.bagSlots > small then add("upgrade", ("Bigger than your smallest bag (%d slots). Swap it in for %d more slots."):format(small, f.bagSlots - small), 3, "your bags"); up = true end
    end
    if not up then add("alt", ("A %d-slot bag: not bigger than your bags, but it fits a bank bag slot or a new alt's first bags. Keep it for that, or sell it for %s."):format(f.bagSlots, money(sell)), 2, "your bags") end
  end
  -- use it
  if USE[id] then add("use", USE[id], 3, "Wowhead item " .. id) end
  if f.startsQuest then add("use", "Starts a quest. Right-click it to read.", 2, "item tooltip") end
  if f.holiday then add("use", ("Use it at the %s event."):format(f.holiday), 3, "item tooltip") end
  local tradeGood, mine = false, nil
  if info.classID == 7 or info.classID == 5 then
    mine = V.Professions()
    local has, who = professionFor(info, mine)
    if has then add("use", "Crafting material for your " .. who .. ".", 2, "your professions")
    elseif has == nil and q > 0 then
      local ul = table.concat((info.classID == 7 and USERS[info.subID or -1]) or CRAFT, " or ")
      add("use", "Crafting material for " .. ul .. ". Mentor has not read your professions yet, so it cannot tell if you need it. Keep it if you craft with it.", 1, "your professions")
    elseif has == false and q > 0 and f.bound == false then tradeGood = true end
  end
  if info.classID == 0 and q > 0 then
    local cgr, ctext = V.Consumable(id, info, f, P); if cgr then add(cgr, ctext, 2, "item tooltip") end
  elseif info.classID == 9 or info.classID == 1 then
    -- recipes and bags with no other verdict still belong to "use": the game says they do something
    local has = false; for _, r in ipairs(reasons) do if r.group == "use" or r.group == "collect" or r.group == "upgrade" or r.group == "alt" or r.group == "keep" then has = true end end
    if not has and not (cg and A.PetBook(info.name)) and (info.classID == 9 or info.classID == 1) then add("use", "Recipe or bag. Open it to see what it does.", 1, "item type") end
  end
  -- price: the AH when a price addon knows it
  local ah = (f.bound == false and q > 0) and V.AH(rec.link) or nil
  local limit = ahLimit()
  if ah and ah >= limit and sell > 0 and ah * .95 <= sell then
    add("vendor", ("Vendor pays %s, as much as the Auction House gives after its 5%% cut (about %s). Vendor it."):format(money(sell), money(ah * .95)), 2, "Auction House price")
  elseif ah and (ah >= limit or (ah * .95 > sell * 1.25 and ah * .95 - sell >= 50)) then   -- 5.0.515: the same rule as the Sell where line, so the verdict and that line agree (Copper Ore: vendor 5c, Auction House about 1s 69c)
    add("ah", ("Sells for about %s on the Auction House. Vendor pays %s."):format(money(ah), money(sell)), 2, "Auction House price")
  elseif not ah and q >= 2 and sell * count >= limit and f.bound ~= true then
    add("ah", "Vendors give " .. money(sell * count) .. ". The AH may pay more" .. (V.HasPriceSource() and "." or " (no price yet: use the Mentor scan button on the Auction House window, or install Auctionator or TSM)."), 1, "vendor value")
  end
  -- vendor / junk
  local boe = f.bound == false and isGear and (info.loc or "") ~= "" and q >= 2
  local boeNote = boe and " It is not soulbound yet, so another player may buy it: check the Auction House first." or ""
  if cantText and sell > 0 then add("vendor", cantText .. " Vendor pays " .. money(sell) .. "." .. boeNote, 2, "class rules") end
  if q ~= 0 and sell > 0 and not rec.noValue and not tool then
    if tradeGood then add("vendor", "None of your professions use this. Vendor pays " .. money(sell) .. ", but crafting materials often sell for more on the Auction House.", 2, "your professions")
    else
      local sp = _G.C_Item and _G.C_Item.GetItemSpell and A.Safe(_G.C_Item.GetItemSpell, id) or (ns.Api.Old.GetItemSpell and A.Safe(ns.Api.Old.GetItemSpell, id))
      local extra = (type(sp) == "string" and sp ~= "") and (" It has a Use effect (" .. sp .. "), but nothing Mentor knows needs it. If a quest asks for it, keep it.") or ""
      if V.weak and V.weak[id] then add("vendor", "You can still use it, but it is weak for your level now and no alt is at the right level for it. Vendor pays " .. money(sell) .. "." .. boeNote, 2, "item info")
      else add("vendor", "No other use found." .. extra .. " Vendor pays " .. money(sell) .. "." .. boeNote, 2, "item info") end
    end
  end
  local zeroUse
  if q ~= 0 and (sell == 0 or rec.noValue) then      -- worthless to a vendor but it has a Use effect (a Firestone, Healthstone, Soulstone ...): it does something, it is not junk
    local sp0 = _G.C_Item and _G.C_Item.GetItemSpell and A.Safe(_G.C_Item.GetItemSpell, id) or (ns.Api.Old.GetItemSpell and A.Safe(ns.Api.Old.GetItemSpell, id))
    if type(sp0) == "string" and sp0 ~= "" then zeroUse = true; add("use", "Has a Use effect (" .. sp0 .. "). A vendor pays nothing for it, but it does something: keep it.", 2, "item info") end
  end
  if q == 0 then add("junk", "Gray junk. Vendor pays " .. money(sell) .. ".", 3, "item quality")
  elseif (sell == 0 or rec.noValue) and not zeroUse then add("junk", "Worth nothing and no use found.", 2, "item info") end
  if #reasons == 0 then add("junk", "No use found.", 1, "Mentor") end

  local best
  for _, r in ipairs(reasons) do if not best or ns.Items.Index[r.group] < ns.Items.Index[best.group] then best = r end end
  if over == "keep" then best = { group = "keep", text = "You chose: always keep.", conf = 3, source = "your choice" }; table.insert(reasons, 1, best)
  elseif over == "sell" then best = { group = q == 0 and "junk" or "vendor", text = "You chose: always sell.", conf = 3, source = "your choice" }; table.insert(reasons, 1, best) end
  return { group = best.group, reason = best.text, reasons = reasons, conf = best.conf or 2, source = best.source, bound = f.bound, value = (best.group == "ah" and ah or sell) * count }
end
ns.Mark("Items/Verdict")

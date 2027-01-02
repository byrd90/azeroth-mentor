-- Checks: the "before you go" list as ONE card. It shows what needs attention (repair, bag space, food, talent points, pet, ammo, quests...) when you walk into a dungeon or a ready check.
-- Everything here only reads your character. Nothing is cast, bought or clicked for you. Each line has its own switch in Settings; a line that does not apply to your class is never shown.
local ns = AzerothMentor5NS
local C = {}
ns.Checks = C
local S, A = ns.Settings, ns.Api
C.KEYS = { "repair", "bags", "food", "potion", "talents", "trainer", "ammo", "pet", "petmood", "shards", "soulself", "soulparty", "healthstone", "wlweapon", "hearth", "questfull", "turnin", "bagslot", "rested", "gearup", "mail", "custom" }
C.LABEL = { repair = "Gear repaired", bags = "Free bag space", food = "Food and drink", potion = "Health potion", talents = "Talent points", trainer = "Spells to learn", ammo = "Ammo", pet = "Pet", petmood = "Pet mood",
  shards = "Soul shards", soulself = "Soulstone on you", soulparty = "Soulstone in the group", healthstone = "Healthstone", wlweapon = "Firestone or Spellstone on weapon", hearth = "Hearthstone", questfull = "Quest log", turnin = "Quests to turn in", bagslot = "Empty bag slots", rested = "Rested XP", gearup = "Gear upgrades", mail = "Mail", custom = "My reminders" }
C.DEFAULT = { repair = true, bags = true, food = true, potion = true, talents = true, trainer = true, ammo = true, pet = true, petmood = true, shards = true, soulself = true, soulparty = true, healthstone = true, wlweapon = true, gearup = true, custom = true }   -- the rest start off
local FOOD = { "Bread", "Water", "Jerky", "Muffin", "Cheese", "Meat", "Fish", "Apple", "Biscuit", "Bun", "Pie", "Mutton", "Steak", "Ration", "Wine", "Tea", "Juice", "Conjured", "Spiced" }
local POTION = { "Healing Potion", "Healthstone", "Health Potion", "Rejuvenation Potion" }
local function class() local _, c = A.Safe(_G.UnitClass, "player"); return A.Str(c) end
local function level() return A.Num(A.Safe(_G.UnitLevel, "player")) or 1 end
-- Warlock stone spells are named by rank: Create Healthstone (Minor), (Lesser), plain, (Greater), (Major)
local function knownRank(base) for _, suf in ipairs({ "", " (Minor)", " (Lesser)", " (Greater)", " (Major)" }) do if A.SpellName(base .. suf) ~= nil then return true end end return false end
local function known(id) if type(id) == "string" then return A.SpellName(id) ~= nil end return A.SpellKnown(id) end   -- a name finds any rank; a rank-1 id is unknown once you learn a higher rank

function C.FreeSlots()
  local free = 0
  local C2 = _G.C_Container
  for b = 0, (tonumber(_G.NUM_TOTAL_EQUIPPED_BAG_SLOTS) or 4) do
    local n = (C2 and C2.GetContainerNumFreeSlots and A.Safe(C2.GetContainerNumFreeSlots, b)) or (_G.GetContainerNumFreeSlots and A.Safe(_G.GetContainerNumFreeSlots, b))
    if type(n) == "number" then free = free + n end
  end
  return free
end
function C.Durability()
  local worst, any = 1, false
  for slot = 1, 18 do
    local cur, max = A.Safe(_G.GetInventoryItemDurability, slot)
    cur, max = A.Num(cur), A.Num(max)
    if cur and max and max > 0 then any = true; worst = math.min(worst, cur / max) end
  end
  return any and worst or nil
end
local function bagHas(words)
  local count = 0
  A.EachBagSlot(function(_, _, info)
    local name = tostring(info.link):match("%[(.-)%]")
    if name then for _, w in ipairs(words) do if name:find(w, 1, true) then count = count + 1; return end end end
  end)
  return count
end
function C.QuestCounts()
  local q, ready = 0, 0
  local QL = _G.C_QuestLog
  if QL and QL.GetNumQuestLogEntries and QL.GetInfo then
    local n = A.Num((A.Safe(QL.GetNumQuestLogEntries))) or 0
    for i = 1, math.min(n, 120) do
      local info = A.Safe(QL.GetInfo, i)
      if type(info) == "table" and not info.isHeader and not info.isHidden then
        q = q + 1; local id = info.questID
        if id and ((QL.ReadyForTurnIn and A.Yes(QL.ReadyForTurnIn, id)) or (QL.IsComplete and A.Yes(QL.IsComplete, id))) then ready = ready + 1 end
      end
    end
  elseif _G.GetNumQuestLogEntries and _G.GetQuestLogTitle then
    local n = A.Num((A.Safe(_G.GetNumQuestLogEntries))) or 0
    for i = 1, math.min(n, 120) do
      local _, _, _, header, _, done = A.Safe(_G.GetQuestLogTitle, i)
      if not header then q = q + 1; if done and done ~= -1 and done ~= 0 then ready = ready + 1 end end
    end
  end
  return q, ready
end


-- Warlock soulstones: the buff is "Soulstone Resurrection". Auras are only read out of combat (they are hidden in a fight).
local SS_SPELLS, SS_ITEMS = { 693, 20752, 20755, 20756, 20757 }, { 5232, 16892, 16893, 16895, 16896 }
local function hasSoulstoneBuff(unit)
  local name = "Soulstone Resurrection"
  if C_UnitAuras and C_UnitAuras.GetAuraDataBySpellName then local ok, d = pcall(C_UnitAuras.GetAuraDataBySpellName, unit, name, "HELPFUL"); if ok then return type(d) == "table" end return nil end
  if AuraUtil and AuraUtil.FindAuraByName then local ok, n = pcall(AuraUtil.FindAuraByName, name, unit, "HELPFUL"); if ok then return n ~= nil end end
  return nil
end
local function soulstoneKnown() for _, id in ipairs(SS_SPELLS) do if A.SpellKnown(id) then return true end end return false end
local function soulstoneItems() local n = 0; for _, id in ipairs(SS_ITEMS) do n = n + A.ItemCount(id) end return n end
function C.Soulstone()   -- self: true / false / nil (cannot tell); party: list of who has it, who does not, or nil
  local me = hasSoulstoneBuff("player")
  local party
  if (A.Yes(_G.IsInGroup)) and not A.InCombat() then
    local raid = A.Yes(_G.IsInRaid)
    local n = raid and (A.Num(A.Safe(_G.GetNumGroupMembers)) or 0) or math.max(0, (A.Num(A.Safe(_G.GetNumGroupMembers)) or 1) - 1)
    party = { has = {}, lacks = {} }
    for i = 1, math.min(n, 40) do
      local u = raid and ("raid" .. i) or ("party" .. i)
      if A.Yes(_G.UnitExists, u) and not A.Yes(_G.UnitIsDeadOrGhost, u) and not A.Yes(_G.UnitIsUnit, u, "player") then
        local nm = A.Str(A.Safe(_G.UnitName, u)) or u
        local h = hasSoulstoneBuff(u)
        if h == true then party.has[#party.has + 1] = nm elseif h == false then party.lacks[#party.lacks + 1] = nm end
      end
    end
  end
  return me, party
end
-- every line that applies right now: { key, label, state = "good"|"warn"|"bad", text }. `on(key)` says which lines the player switched on.
function C.Run(on)
  local out = {}
  local function add(key, state, text) if on(key) then out[#out + 1] = { key = key, label = C.LABEL[key], state = state, text = text } end end
  local d = C.Durability()
  if d then add("repair", d >= .5 and "good" or d >= .25 and "warn" or "bad", d >= .5 and ("Worst piece is at %d%%."):format(d * 100) or ("A piece is at %d%%. Visit a repair vendor."):format(d * 100))
  else add("repair", "good", "Nothing wears out yet.") end
  local free = C.FreeSlots()
  add("bags", free >= 6 and "good" or free >= 2 and "warn" or "bad", (free == 1 and "1 free slot." or free .. " free slots.") .. (free < 6 and " Sell grey items at a vendor." or ""))
  if on("food") then local n = bagHas(FOOD); add("food", n > 0 and "good" or "warn", n > 0 and "You have something to eat or drink." or "Buy food and water so you can rest between fights.") end
  if on("potion") then local n = bagHas(POTION); add("potion", n > 0 and "good" or "warn", n > 0 and "You carry a healing item." or "None in your bags. Good for emergencies once you have the gold.") end
  if on("trainer") and ns.Trainer and ns.Trainer.Book then
    local book = ns.Trainer.Book()
    if book and next(book.spells or {}) then
      local p = ns.Trainer.Plan(book, level(), A.Num(A.Safe(_G.GetMoney)) or 0)
      if #p.now > 0 then
        local extra = ""
        local have = A.Num(A.Safe(_G.GetMoney)) or 0
        if (tonumber(p.cost) or 0) > 0 then extra = have >= p.cost and " You can afford all of it." or (" You are " .. math.max(1, math.ceil((p.cost - have) / 10000)) .. " gold short of all of it.") end
        local P = ns.Places; local near = P and P.Nearest and P.Nearest("trainer", 1)
        if near and near[1] and near[1].d then extra = extra .. (" Nearest trainer: " .. tostring(near[1].s[4]) .. ", " .. math.floor(near[1].d + .5) .. " yards (Places: lead me there).") end
        add("trainer", "warn", ("%d new %s waiting at your class trainer (%s)."):format(#p.now, #p.now == 1 and "spell is" or "spells are", A.Money(p.cost)) .. extra)
      else add("trainer", "good", "Nothing new to learn right now.") end
    end
  end
  local cl = class()
  if on("ammo") and cl == "HUNTER" and _G.GetInventoryItemLink and A.Safe(_G.GetInventoryItemLink, "player", 18) and _G.GetInventoryItemCount then
    local n = A.Num(A.Safe(_G.GetInventoryItemCount, "player", 0))
    if n then add("ammo", n >= 400 and "good" or n >= 100 and "warn" or "bad", n .. (n == 1 and " arrow or bullet" or " arrows or bullets") .. " in the ammo slot." .. (n < 400 and " Buy more." or "")) end
  end
  local summon = (cl == "HUNTER" and known("Call Pet")) or (cl == "WARLOCK" and (known("Summon Imp") or known("Summon Voidwalker") or known("Summon Succubus") or known("Summon Felhunter")))
  if on("pet") and summon then local have = A.Yes(_G.UnitExists, "pet"); add("pet", have and "good" or "warn", have and "Your pet is out." or (cl == "HUNTER" and "No pet out. Use Call Pet." or "No demon out. Summon one.")) end
  if on("petmood") and cl == "HUNTER" and A.Yes(_G.UnitExists, "pet") and _G.GetPetHappiness then
    local h = A.Num((A.Safe(_G.GetPetHappiness)))
    if h then add("petmood", h >= 3 and "good" or h == 2 and "warn" or "bad", h >= 3 and "Your pet is happy." or h == 2 and "Your pet is content. Feed it soon." or "Your pet is unhappy. Feed it now.") end
  end
  if on("shards") and cl == "WARLOCK" then
    local n = A.ItemCount(6265)
    if known("Shadow Bolt") or known("Corruption") or known("Immolate") or n > 0 then add("shards", n >= 5 and "good" or n >= 2 and "warn" or "bad", n .. (n == 1 and " soul shard." or " soul shards.") .. (n < 5 and " Kill something to get more." or "")) end
  end
  if cl == "WARLOCK" and not A.InCombat() then
    if on("healthstone") and (knownRank("Create Healthstone") or bagHas({ "Healthstone" }) > 0) then
      local n = bagHas({ "Healthstone" })
      add("healthstone", n > 0 and "good" or "warn", n > 0 and "You carry a Healthstone." or "No Healthstone. Create one (it needs a soul shard) before the pull.")
    end
    if on("wlweapon") and (knownRank("Create Firestone") or knownRank("Create Spellstone") or bagHas({ "Firestone", "Spellstone" }) > 0) and _G.GetWeaponEnchantInfo then
      local has = A.Safe(_G.GetWeaponEnchantInfo)
      local stones = bagHas({ "Firestone", "Spellstone" })
      if has == true then add("wlweapon", "good", "A Firestone or Spellstone is on your weapon.")
      elseif stones > 0 then add("wlweapon", "warn", "Nothing on your weapon. Use the Firestone or Spellstone in your bags on it.")
      else add("wlweapon", "warn", "Nothing on your weapon and no stone in your bags. Create a Firestone or Spellstone (it needs a soul shard).") end
    end
  end
  if (on("soulself") or on("soulparty")) and cl == "WARLOCK" and (soulstoneKnown() or soulstoneItems() > 0) and not A.InCombat() then
    local me, party = C.Soulstone()
    local stones = soulstoneItems()
    if on("soulself") and me ~= nil then
      if me then add("soulself", "good", "A soulstone is on you.")
      elseif stones > 0 then add("soulself", "warn", "No soulstone on you. Use the one in your bags on yourself.")
      else add("soulself", "warn", "No soulstone on you and none in your bags. Create one (it needs a soul shard) and use it.") end
    end
    if on("soulparty") and party then
      if #party.has > 0 then add("soulparty", "good", "Soulstone on " .. table.concat(party.has, ", ") .. ".")
      elseif me then add("soulparty", "good", "Your own soulstone is up. You could put one on the healer too.")
      else add("soulparty", "warn", "Nobody in the group has a soulstone. Put one on the healer" .. (#party.lacks > 0 and (" (" .. party.lacks[1] .. "?)") or "") .. " before the first pull.") end
    end
  end
  if on("hearth") and A.ItemCount(6948) == 0 and level() >= 5 then add("hearth", "warn", "No Hearthstone in your bags. Ask an innkeeper for a new one.") end
  if on("questfull") or on("turnin") then
    local q, r = C.QuestCounts()
    if q > 0 then
      local cap = 25
      add("questfull", q >= cap and "bad" or q >= cap - 2 and "warn" or "good", q .. " of " .. cap .. " quests." .. (q >= cap - 2 and " Abandon or finish one to take new quests." or ""))
      add("turnin", r > 0 and "warn" or "good", r > 0 and (r .. (r == 1 and " quest is" or " quests are") .. " done. Hand it in for the reward.") or "Nothing waiting to be handed in.")
    end
  end
  if on("gearup") and ns.Gear and ns.Gear.bagRes then
    local n = 0; for _, r in pairs(ns.Gear.bagRes) do if r.kind == "upgrade" or r.kind == "empty" then n = n + 1 end end
    if n > 0 then add("gearup", "warn", n .. (n == 1 and " item in your bags is" or " items in your bags are") .. " better than what you wear. Look for the arrow.")
    else add("gearup", "good", "Nothing in your bags beats what you wear.") end
  end
  if on("mail") and _G.HasNewMail and A.Safe(_G.HasNewMail) then add("mail", "warn", "You have new mail at a mailbox.") end
  if on("bagslot") and level() >= 8 and _G.GetInventoryItemLink then
    local empty = 0; for slot = 20, 23 do if not A.Safe(_G.GetInventoryItemLink, "player", slot) then empty = empty + 1 end end
    if empty > 0 then add("bagslot", "warn", empty .. (empty == 1 and " bag slot is" or " bag slots are") .. " empty. A bag adds room.") end
  end
  if on("rested") and _G.GetXPExhaustion then
    local ex, mx = A.Num((A.Safe(_G.GetXPExhaustion))), A.Num(A.Safe(_G.UnitXPMax, "player"))
    if ex and ex > 0 and mx and mx > 0 then add("rested", "good", ("Rested bonus is up: %d%% of a level banked. Kill things to use it."):format(math.min(ex / mx * 100, 999))) end
  end
  if on("custom") and ns.Modules.IsOn("custom") and ns.Custom then pcall(ns.Custom.Rows, add) end
  local un = A.Num((A.Safe(_G.GetUnspentTalentPoints))) or 0
  if on("talents") then add("talents", un == 0 and "good" or "warn", un == 0 and "All spent." or (un .. " to spend. Press N.")) end
  return out
end
function C.On(key) local v = S.Get("checks", "c_" .. key); return v == true end
local RANK = { bad = 0, warn = 1, good = 2 }
-- the card text from results: problems first; `all` also shows what is fine
local IC = { repair = "INV_Hammer_20", bags = "INV_Misc_Bag_08", food = "INV_Misc_Food_14", potion = "INV_Potion_54", talents = "INV_Misc_Book_11", trainer = "INV_Misc_Book_09", ammo = "INV_Ammo_Arrow_02",
  pet = "Ability_Hunter_BeastCall", petmood = "Ability_Hunter_BeastTraining", shards = "INV_Misc_Gem_Amethyst_02", soulself = "Spell_Shadow_SoulGem", soulparty = "Spell_Shadow_SoulGem", healthstone = "INV_Stone_04",
  wlweapon = "INV_Stone_02", hearth = "INV_Misc_Rune_01", questfull = "INV_Scroll_03", turnin = "INV_Misc_Note_02", bagslot = "INV_Misc_Bag_10", rested = "Spell_Nature_Sleep", gearup = "INV_Chest_Chain", mail = "INV_Letter_15", custom = "INV_Misc_Note_01" }
local WHY = { repair = "Worn gear breaks at 0% and does less. A repair vendor (anvil icon) fixes it for gold.", bags = "Free slots in your bags. Under 6 and loot starts to be left behind.", food = "Food and drink let you recover health and mana between fights.",
  potion = "A healing potion or Healthstone is your emergency button in a hard fight.", talents = "Unspent talent points are free power. Press N.", trainer = "New spells at your class trainer. Click the line's Places hint to be led there.",
  ammo = "Arrows or bullets in the ammo slot. Without them a Hunter cannot shoot.", pet = "Your pet or demon is out and ready.", petmood = "A Hunter pet that is not Happy does less damage. Feed it.",
  shards = "Soul shards pay for Soulstones, Healthstones, Firestones and the stronger demons. Get more by killing things (Drain Soul).", soulself = "A Soulstone on you lets you stand back up after you die. Out of combat only.",
  soulparty = "A Soulstone on the healer saves a wipe. Out of combat only.", healthstone = "A Healthstone is a free healing item any group member can use. Create one with Create Healthstone (needs a soul shard).",
  wlweapon = "A Firestone or Spellstone on your weapon adds spell damage or crit for an hour. Use it from your bags on the weapon.", hearth = "The Hearthstone takes you home for free every 30 minutes.", questfull = "The quest log holds 25 quests.",
  turnin = "Finished quests wait for you at their quest giver.", bagslot = "An empty bag slot means more room: a bigger bag is a cheap upgrade.", rested = "Rested bonus doubles the experience from kills until it runs out.",
  gearup = "Something in your bags is better than what you wear.", mail = "New mail is waiting at a mailbox.", custom = "A reminder you wrote yourself." }
local SOFT = { bad = "|cffffb4a8", warn = "|cffffe7a8", good = "|cffbdf0c0" }
function C.Rows(results, all)
  local rows, n = {}, 0
  table.sort(results, function(a, b) if RANK[a.state] ~= RANK[b.state] then return RANK[a.state] < RANK[b.state] end return a.label < b.label end)
  for _, r in ipairs(results) do
    if all or r.state ~= "good" then
      n = n + 1
      local lab = (r.state == "bad" and "|cffff6060" or r.state == "warn" and "|cffffd060" or "|cff60d060")
      rows[#rows + 1] = { type = r.key, icon = IC[r.key] and ("Interface\\Icons\\" .. IC[r.key]) or nil, text = lab .. r.label .. "|r: " .. (SOFT[r.state] or "") .. r.text .. "|r",
        tip = { r.label, r.text, WHY[r.key] or "", "Switch this line off in Checks > Lines. Right-click the card to snooze it." } }
    end
  end
  return rows, n
end
-- hover tooltip on a card row (the Dock calls this for a row that has tip)
function ns.DockRowTip(f, n, r, ty, rh)
  f.rowTip = f.rowTip or {}
  local h = f.rowTip[n]
  if not h then
    if ns.Api and ns.Api.InCombat and ns.Api.InCombat() then return end
    if _G.UnitAffectingCombat then local v = ns.Api.Safe(_G.UnitAffectingCombat, "player"); if not ns.Api.IsSecret(v) and v == true then return end end      -- 5.0.562: the lockdown can start a moment before InCombatLockdown says so      -- a new hover frame is made out of combat only: the game blocks the mouse-click call in a fight and logs it as an addon action blocked
    h = CreateFrame("Frame", nil, f.body); h:EnableMouse(true)
    pcall(h.SetPropagateMouseClicks, h, true)      -- clicks (right-click snooze, drag) still reach the card
    h:SetScript("OnEnter", function(b) local t = b.tipLines; if not (t and GameTooltip) then return end GameTooltip:SetOwner(b, "ANCHOR_RIGHT")
      -- 5.0.255: a row whose first line is an item link shows the real item tooltip (icon, stats), with the extra lines under it
      if type(t[1]) == "string" and t[1]:find("|Hitem:", 1, true) and pcall(GameTooltip.SetHyperlink, GameTooltip, t[1]) then
        for i = 2, #t do if t[i] ~= "" then GameTooltip:AddLine(tostring(t[i]), .8, .85, .95, true) end end GameTooltip:Show() return
      end
      GameTooltip:SetText(tostring(t[1] or ""))
      for i = 2, #t do if t[i] ~= "" then GameTooltip:AddLine(tostring(t[i]), .8, .85, .95, true) end end GameTooltip:Show() end)
    h:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    f.rowTip[n] = h
  end
  h.tipLines = r.tip; h:ClearAllPoints(); h:SetPoint("TOPLEFT", f.body, "TOPLEFT", 0, -ty); h:SetPoint("TOPRIGHT", f.body, "TOPRIGHT", 0, -ty); h:SetHeight(math.max(10, rh - 2)); h:SetFrameLevel((tonumber(f.body:GetFrameLevel()) or 1) + 1); h:Show()
end
function C.Card(force)
  if not ns.Modules.IsOn("checks") then return 0 end
  local rows, n = C.Rows(C.Run(C.On), S.Get("checks", "all"))
  if n == 0 then
    rows = { { type = "ok", text = "Everything you track looks fine." } }      -- the card stays in the dock even when all is well
  end
  local lt = {}; for _, k in ipairs(C.KEYS) do lt[#lt + 1] = { key = k, label = C.LABEL[k] } end; lt[#lt + 1] = { key = "ok", label = "All clear" }
  ns.Dock.Show("checks", { force = force, title = "Ready", icon = "Interface\\Icons\\INV_Misc_Note_01", w = 340, rows = rows, tip = "What needs attention before a dungeon or ready check. Right-click to snooze.", lineTypes = lt })
  return n
end

-- ---------- the Ready? bar: one small coloured chip per line (red needs attention, yellow soon, green fine). Click a chip for its detail; right-click snoozes it for an hour ----------
local SHORT = { repair = "Repair", bags = "Bags", food = "Food", potion = "Potion", talents = "Talents", trainer = "Train", gearup = "Gear", ammo = "Ammo", pet = "Pet", petmood = "Mood", shards = "Shards", healthstone = "Hstone", wlweapon = "Stone", hearth = "Hearth", questfull = "Quests", turnin = "Hand in", mail = "Mail", bagslot = "Bag", rested = "Rested" }
local PER_ROW, CW, CH = 6, 60, 22
-- bar layout: Grid (6 across), one Row, or one Column; chip size scales with the Size setting
local function barGeom(n)
  local lay = S.Get("checks", "barLayout") or "grid"
  local sc = tonumber(S.Get("checks", "barScale")) or 1; if sc < .6 then sc = .6 elseif sc > 2 then sc = 2 end
  local cw, ch = math.floor(CW * sc + .5), math.floor(CH * sc + .5)
  local per = lay == "row" and math.max(1, n) or lay == "column" and 1 or PER_ROW
  return per, cw, ch
end
local TINT = { bad = { .75, .22, .22 }, warn = { .78, .6, .15 }, good = { .2, .55, .25 } }
local function snoozed(key) local t = ns.Window.cfg("readybar").snooze; t = t and t[key]; return type(t) == "number" and t > (time and time() or 0) end
-- left-click on a chip opens the window for that line (4.6 opened its pages): repair / trainer / mail / hearth places, talents, pet
local GOTO = { repair = function() ns.Places.Toggle() end, trainer = function() ns.Places.Toggle() end, mail = function() ns.Places.Toggle() end, hearth = function() ns.Places.Toggle() end,
  talents = function() ns.Talents.Open() end, pet = function() ns.PetWatch.Open() end, petmood = function() ns.PetWatch.Open() end, shards = function() ns.PetWatch.Open() end }
function C.Goto(key) local f = GOTO[key]; if f then pcall(f) end end
function C.Bar(force)
  if not ns.Modules.IsOn("checks") or not (force or S.Get("checks", "bar")) then if C.bar then C.bar:Hide() end return 0 end
  local f = C.bar
  if not f then
    f = ns.Window.New({ key = "readybar", title = "Ready?", w = PER_ROW * (CW + 4) + 16, h = 70 })
    f.chips = {}; C.bar = f
  end
  local list = {}
  for _, r in ipairs(C.Run(C.On)) do if not snoozed(r.key) and (force or S.Get("checks", "problemsOnly") ~= true or r.state ~= "good") then list[#list + 1] = r end end
  table.sort(list, function(a, b) if RANK[a.state] ~= RANK[b.state] then return RANK[a.state] < RANK[b.state] end return a.label < b.label end)
  local per, cw, ch = barGeom(#list)
  for i, r in ipairs(list) do
    local b = f.chips[i]
    if not b then
      b = ns.Window.Button(f.body, "", function() end, CW, CH); f.chips[i] = b
      b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
      b:SetScript("OnClick", function(s, btn)
        if btn == "RightButton" and s.key then
          local c = ns.Window.cfg("readybar"); c.snooze = c.snooze or {}; c.snooze[s.key] = (time and time() or 0) + 3600; C.Bar(true)
        elseif s.key then C.Goto(s.key) end   -- left-click opens the window that deals with the line
      end)
      b:HookScript("OnEnter", function(s) if GameTooltip and s.tip then GameTooltip:SetOwner(s, "ANCHOR_BOTTOM"); GameTooltip:SetText(s.name or ""); GameTooltip:AddLine(s.tip, 1, 1, 1, true); GameTooltip:AddLine("Right-click to snooze for an hour.", .7, .7, .7); GameTooltip:Show() end end)
      b:HookScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    end
    local t = TINT[r.state] or TINT.good
    b:SetLabel(SHORT[r.key] or r.label); b:SetColor({ t[1], t[2], t[3] }); b.key, b.name, b.tip = r.key, r.label, r.text
    b:SetSize(cw, ch)
    b:ClearAllPoints(); b:SetPoint("TOPLEFT", ((i - 1) % per) * (cw + 4), -math.floor((i - 1) / per) * (ch + 4)); b:Show()
  end
  for i = #list + 1, #f.chips do f.chips[i]:Hide() end
  local rows = math.max(1, math.ceil(#list / per))
  f.fullH = 40 + rows * (ch + 4)
  f:SetWidth(math.max(1, math.min(per, math.max(1, #list))) * (cw + 4) + 16); f:Apply()
  if #list == 0 and not force then f:Hide() else f:Show() end
  return #list
end
function C.OnEvent(ev)
  if ev == "PLAYER_ENTERING_WORLD" then ns.Sched.After(4, function() C.Card(); C.Bar() end) else C.Card(); C.Bar() end
end
function C.Preview()
  ns.Preview.Show("checks", "Before you go preview", function(p)
    p:Box(0, 0, 340, 70, .09, .09, .12, .96); p:Icon(6, 6, 24, "Interface\\Icons\\INV_Misc_Note_01"); p:Text(36, 6, "Ready", 1, 1, 1)
    p:Text(36, 24, "Gear repaired: A piece is at 20%.", 1, .38, .38, 290); p:Text(36, 40, "Talent points: 2 to spend. Press N.", 1, .82, .38, 290)
  end)
end
-- ---------- Reminders card (ported from the 4.6 Reminders): buffs you forgot, party buffs, empty gear slots and a level-up note. One card, docked, gone when nothing is wrong ----------
-- Auras are only read out of combat. Nothing is cast for you. The wrong-stats line lives in Supply.lua.
local function auraUp(unit, names)
  for _, n in ipairs(names) do
    local C2 = _G.C_UnitAuras
    if C2 and C2.GetAuraDataBySpellName then local ok, d = pcall(C2.GetAuraDataBySpellName, unit, n, "HELPFUL"); if ok and type(d) == "table" then return true end
    elseif _G.AuraUtil and _G.AuraUtil.FindAuraByName then local ok, r = pcall(_G.AuraUtil.FindAuraByName, n, unit, "HELPFUL"); if ok and r then return true end end
  end
  return false
end
-- 5.0.323: click a buff line to say it in party chat (a hardware click, so the game allows it)
local function sayParty(msg)
  local ch = (A.Yes(_G.IsInRaid) and "RAID") or ((not A.Yes(_G.IsInGroup, 1) and A.Yes(_G.IsInGroup, 2)) and "INSTANCE_CHAT") or "PARTY"
  local fn = (_G.C_ChatInfo and _G.C_ChatInfo.SendChatMessage) or ns.Api.Old.SendChatMessage
  if fn then local ok, e = pcall(fn, "[Azeroth Mentor] " .. msg, ch); if not ok then ns.Err("checks say", e) end end
end
local function busy() return A.Yes(_G.IsMounted) or A.Yes(_G.UnitOnTaxi, "player") or A.Yes(_G.UnitInVehicle, "player") end
local function hasTalent(tab, name)
  local n = A.Num(A.Safe(_G.GetNumTalents, tab)) or 0
  for i = 1, n do
    local nm, _, _, _, rank = A.Safe(_G.GetTalentInfo, tab, i)
    if nm == name then return (A.Num(rank) or 0) > 0 end
  end
  return false
end
local EMPTY = { { 1, "Head" }, { 2, "Neck" }, { 3, "Shoulders" }, { 5, "Chest" }, { 6, "Waist" }, { 7, "Legs" }, { 8, "Feet" }, { 9, "Wrists" }, { 10, "Hands" }, { 11, "Ring" }, { 15, "Back" }, { 16, "Weapon" } }
local levelNote
function C.Reminders()
  local rows = {}
  local cl = class(); if not ns.ClassData then ns.Load("cdata") end
  local d = ns.ClassData and ns.ClassData.classes and ns.ClassData.classes[cl]
  local dead = A.Yes(_G.UnitIsDeadOrGhost, "player")
  if d and d.buffs and not dead and not busy() and not A.InCombat() then
    local lvl = level()
    local function wanted(b)      -- the class data marks some buffs as situational (toggle), level-limited (until) or talent-only
      if not b.id or not A.SpellKnown(b.id) then return false end
      if b.toggle and not S.Get("checks", "t_" .. b.toggle) then return false end
      if b["until"] and lvl >= b["until"] then return false end
      if b.talent and not hasTalent(b.talent[1], b.talent[2]) then return false end
      return true
    end
    if S.Get("checks", "r_buffs") then
      for _, b in ipairs(d.buffs) do
        if b.self and wanted(b) and not auraUp("player", b.accept or { b.name }) then
          local nm = b.short and b.short:match("^Missing: (.+)$") or b.name or "?"
          rows[#rows + 1] = { type = "buff", icon = A.SpellIcon(b.id), text = "|cffffd060Buff missing:|r " .. nm }
        end
      end
    end
    if S.Get("checks", "r_party") and A.Yes(_G.IsInGroup) then
      local units = {}
      if A.Yes(_G.IsInRaid) then for i = 1, A.Num(A.Safe(_G.GetNumGroupMembers)) or 0 do units[#units + 1] = "raid" .. i end else for i = 1, 4 do units[#units + 1] = "party" .. i end end
      local function flag(f, u) local v = A.Safe(f, u); if A.IsSecret(v) then return nil end return v end      -- 5.0.547: a secret true/false cannot be compared, so it counts as unknown (it threw an error on every check)
      for _, b in ipairs(d.buffs) do
        if b.party and wanted(b) then
          local who = {}
          for _, u in ipairs(units) do
            -- only people you could actually reach: alive, online, in sight and in range (out of range you could not cast on them anyway)
            if flag(_G.UnitExists, u) == true and flag(_G.UnitIsConnected, u) == true and flag(_G.UnitIsDeadOrGhost, u) ~= true
              and flag(_G.UnitIsVisible, u) ~= false and flag(_G.UnitInRange, u) ~= false and not auraUp(u, b.accept or { b.name }) then
              local nm = A.Str(A.Safe(_G.UnitName, u)); if nm then who[#who + 1] = nm end
            end
          end
          if #who > 0 then
            local bname, names = b.name, table.concat(who, ", ", 1, math.min(#who, 3)) .. (#who > 3 and (" +" .. (#who - 3)) or "")
            rows[#rows + 1] = { type = "party", icon = A.SpellIcon(b.id), text = "|cffffd060Party buff:|r " .. b.name .. " (" .. names .. ")",
              click = function() sayParty("Buffing " .. bname .. " now. Still missing it: " .. names .. ".") end, clickTip = "Click: tell the party who still lacks it." }
          end
        end
      end
    end
  end
  -- a buff YOU lack that someone in your group can cast on you (their class has it as a group buff): "ask for it"
  if S.Get("checks", "r_fromparty") and not dead and not busy() and not A.InCombat() and A.Yes(_G.IsInGroup) and ns.ClassData and ns.ClassData.classes then
    local units = {}
    if A.Yes(_G.IsInRaid) then for i = 1, A.Num(A.Safe(_G.GetNumGroupMembers)) or 0 do units[#units + 1] = "raid" .. i end else for i = 1, 4 do units[#units + 1] = "party" .. i end end
    local hasMana = (A.Num(A.Safe(_G.UnitPowerMax, "player", 0)) or 0) > 0
    local seen = {}
    for _, u in ipairs(units) do
      local function flag(f) local v = A.Safe(f, u); if A.IsSecret(v) then return nil end return v end      -- a secret true/false (a tainted or combat read) cannot be compared: it counts as unknown
      if flag(_G.UnitExists) == true and flag(_G.UnitIsConnected) == true and flag(_G.UnitIsDeadOrGhost) ~= true and flag(_G.UnitIsVisible) ~= false and flag(_G.UnitInRange) ~= false then
        local _, tok = A.Safe(_G.UnitClass, u); tok = A.Str(tok)
        local cd = tok and ns.ClassData.classes[tok]
        for _, b in ipairs(cd and cd.buffs or {}) do
          if b.party and not b.toggle and not b.talent and not seen[b.name] and not ((b.name == "Arcane Intellect" or b.name == "Divine Spirit") and not hasMana) and not auraUp("player", b.accept or { b.name }) then
            seen[b.name] = true
            local nm = A.Str(A.Safe(_G.UnitName, u))
            local bname = b.name
            rows[#rows + 1] = { type = "fromparty", icon = A.SpellIcon(b.id), text = "|cffffd060You lack:|r " .. b.name .. (nm and (" (" .. nm .. " can cast it)") or ""),
              click = function() sayParty((nm and (nm .. ", could I get ") or "Could someone cast ") .. bname .. (nm and "? Thanks!" or " on me? Thanks!")) end,
              clickTip = "Click: ask for it in party chat." }
          end
        end
      end
    end
  end
  if S.Get("checks", "r_empty") and level() >= 15 then
    local names = {}
    for _, e in ipairs(EMPTY) do if not A.Safe(_G.GetInventoryItemID, "player", e[1]) then names[#names + 1] = e[2] end end
    if #names > 0 then rows[#rows + 1] = { type = "empty", text = "|cffffd060Empty gear slots:|r " .. table.concat(names, ", ", 1, math.min(#names, 4)) .. (#names > 4 and "..." or "") } end
  end
  if S.Get("checks", "r_stats") and ns.Supply then ns.Supply.StatRows(rows) end
  if levelNote and S.Get("checks", "r_level") then rows[#rows + 1] = { type = "level", text = levelNote } end
  return rows
end
-- Reminders: buffs you forgot, party buffs, empty gear slots, wrong stats
function C.RemindCard(force)
  if not ns.Modules.IsOn("checks") or not S.Get("checks", "remind") then ns.Dock.Hide("reminders"); return end
  local rows = C.Reminders()
  if #rows == 0 then ns.Dock.Hide("reminders"); return end
  ns.Dock.Show("reminders", { stack = true, force = force, title = "Reminders", icon = "Interface\\Icons\\INV_Misc_PocketWatch_01", w = 340, rows = rows, badge = #rows, tip = "Buffs you forgot, party buffs, empty gear slots. Right-click to snooze.",
    lineTypes = { { key = "buff", label = "Buff missing" }, { key = "fromparty", label = "Group buffs" }, { key = "party", label = "Party buff missing" }, { key = "empty", label = "Empty gear slots" }, { key = "level", label = "Level up" }, { key = "stats", label = "Wrong stats" } } })
end
-- Warlock card: a row of icon tiles like the dock (shards, Healthstone, Soulstone on you and on the group, weapon stone). A green border = you have it, red = missing (yellow = only a few shards left). Hover a tile for the details.
local STONE_KEYS = { "shards", "healthstone", "soulself", "soulparty", "wlweapon" }
local STONE_ICON = { shards = 6265, healthstone = 6201, soulself = 693, soulparty = 693, wlweapon = 6366 }
local STONE_BORDER = { good = { .25, .75, .3 }, warn = { 1, .8, .25 }, bad = { 1, .25, .25 } }
local sRuns, sLast = 0, "never ran"
function C.StonesCard(force)
  sRuns = sRuns + 1
  sLast = ("run %d at %s: starting%s"):format(sRuns, tostring(A.Now and math.floor(A.Now())), force and " (forced)" or "")
  if class() ~= "WARLOCK" or not ns.Modules.IsOn("checks") or not S.Get("checks", "stones") then sLast = sLast .. ", stopped: not a Warlock or switched off"; ns.Dock.Hide("stones"); return end
  if ns.Stones and ns.Stones.Takes and ns.Stones.Takes() then sLast = sLast .. ", stopped: the Stones bar shows this now (5.0.805)"; ns.Dock.Hide("stones"); return end
  local lines = C.Run(function(k) for _, kk in ipairs(STONE_KEYS) do if kk == k then return S.Get("checks", "c_" .. k) end end return false end)
  local tiles, bad = {}, 0
  for _, l in ipairs(lines) do
    local id = STONE_ICON[l.key]; local ic
    if l.key == "shards" then ic = (_G.C_Item and _G.C_Item.GetItemIconByID and A.Safe(_G.C_Item.GetItemIconByID, id)) or (select(5, A.ItemFast(id))) else ic = A.SpellIcon(id); if l.key == "wlweapon" and not ic then ic = "Interface\\Icons\\Spell_Fire_SelfDestruct" end end
    if l.state ~= "good" then bad = bad + 1 end
    tiles[#tiles + 1] = { type = l.key, icon = ic or "Interface\\Icons\\INV_Misc_QuestionMark", col = STONE_BORDER[(l.state == "warn" and l.key ~= "shards") and "bad" or l.state] or STONE_BORDER.bad, count = l.key == "shards" and (A.ItemCount(6265) or 0) or nil,
      tip = { l.label, (l.text or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""), "Right-click the card to snooze it." } }
  end
  if #tiles == 0 then sLast = sLast .. ", stopped: no lines"; ns.Dock.Hide("stones"); return end
  sLast = sLast .. ", showing " .. #tiles .. " tiles"
  local types = {}
  for _, k in ipairs(STONE_KEYS) do types[#types + 1] = { key = k, label = C.LABEL[k] } end
  -- the dock tile's tooltip: what is missing first (red, or yellow when low), then what is fine (green), one line each with its icon
  local miss, okl = {}, {}
  for i, l in ipairs(lines) do
    local txt = (l.text or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    local ic = tiles[i] and tiles[i].icon
    local body = tostring(l.label) .. (txt ~= "" and (": " .. txt) or "")
    if l.state == "good" then okl[#okl + 1] = { text = "|cff5be37f" .. body .. "|r", icon = ic }
    elseif l.key == "shards" and l.state == "warn" then miss[#miss + 1] = { text = "|cffffcc40" .. body .. "|r", icon = ic }
    else miss[#miss + 1] = { text = "|cffff6666" .. body .. "|r", icon = ic } end
  end
  local tl = {}; for _, x in ipairs(miss) do tl[#tl + 1] = x end; for _, x in ipairs(okl) do tl[#tl + 1] = x end
  local alert; for _, l in ipairs(lines) do if l.state ~= "good" then if l.key == "shards" and l.state == "warn" then alert = alert or STONE_BORDER.warn else alert = STONE_BORDER.bad; break end end end      -- the dock tile: red when a stone is missing, yellow when only the shards are low
  ns.Dock.Show("stones", { stack = true, below = true, alert = alert, tipFn = function() return tl end, force = force, title = "Stones", icon = "Interface\\Icons\\Spell_Shadow_SoulGem", w = math.max(150, #tiles * 46 + 14), tiles = tiles, rows = {}, nobadge = true,
    tip = "Soul shards, Healthstone, Soulstone (you and your group) and your Firestone or Spellstone. Green border = have it, red = missing (yellow = only a few shards left). Soulstone buffs are only read out of combat. Right-click to snooze.", lineTypes = types })
end
function C.OnLogin()
  local function go() ns.Ev.Coalesce("reminders", 2, function() C.RemindCard(); C.StonesCard() end) end
  for _, e in ipairs({ "UNIT_AURA", "GROUP_ROSTER_UPDATE", "PLAYER_EQUIPMENT_CHANGED", "PLAYER_REGEN_ENABLED", "PLAYER_ALIVE", "PLAYER_UNGHOST", "BAG_UPDATE_DELAYED" }) do
    ns.Ev.On(e, "reminders", function(ev, unit) if ev == "UNIT_AURA" and unit ~= "player" and not tostring(unit):find("^party") and not tostring(unit):find("^raid") then return end go() end)
  end
  ns.Ev.On("PLAYER_LEVEL_UP", "reminders", function(_, lvl)
    local n = A.Num(lvl) or level()
    local un = A.Num((A.Safe(_G.GetUnspentTalentPoints))) or 0
    levelNote = "|cff60d060Level " .. n .. "!|r Visit your trainer for new spells." .. (un > 0 and (" " .. un .. " talent point" .. (un == 1 and "" or "s") .. " to spend.") or "")
    go()
    ns.Sched.After(300, function() levelNote = nil; go() end)
  end)
  ns.Sched.After(6, go)
  ns.Sched.After(20, function() C.StonesCard() end)   -- a second try once the bags and spells have loaded
end

local defs = { { key = "all", default = false, kind = "check", label = "Show all", tip = "Also show what is fine. Off: the card lists only what needs attention. On: it lists every line.", tab = "Card" } }
for _, k in ipairs(C.KEYS) do defs[#defs + 1] = { key = "c_" .. k, default = C.DEFAULT[k] == true, kind = "check", label = C.LABEL[k], tip = "Include this line in the Before you go card. Lines that do not apply to your class are never shown.", tab = "Lines" } end
defs[#defs + 1] = { key = "remind", default = true, kind = "check", label = "Reminders card", tip = "A docked card for buffs you forgot, party buffs, empty gear slots and a level-up note. Off: nothing runs.", tab = "Reminders" }
defs[#defs + 1] = { key = "stones", default = true, kind = "check", label = "Warlock card", tip = "Warlock only: a docked card of icon tiles for Soul Shards, Healthstone, Soulstone and the weapon stone (red border = missing). Pick the lines in Lines.", tab = "Lines" }
defs[#defs + 1] = { key = "r_buffs", default = true, kind = "check", label = "Reminders: my buffs", tip = "A line when one of your class buffs is missing (out of combat, not mounted).", tab = "Reminders" }
defs[#defs + 1] = { key = "r_party", default = true, kind = "check", label = "Party buffs", tip = "Reminders: party buffs. A line when someone in your group lacks a buff you can cast on them. Only people alive, online and in range are listed.", tab = "Reminders" }
for _, t in ipairs({ { "shadowProt", "Priest: Shadow Protection" }, { "bloodPact", "Warlock: Blood Pact (Imp)" }, { "detectInvis", "Warlock: Detect Invisibility" }, { "underwater", "Warlock: Unending Breath" } }) do
  defs[#defs + 1] = { key = "t_" .. t[1], default = false, kind = "check", label = "Reminders: " .. t[2], tip = "Only for classes that have this buff. Off by default because it is only needed some of the time.", tab = "Reminders" }
end
defs[#defs + 1] = { key = "r_fromparty", default = true, kind = "check", label = "Buffs I lack", tip = "Reminders: buffs I lack. A line when you are missing a group buff that someone in your group can cast on you (for example Fortitude with a priest nearby). Only people alive, online and in range count.", tab = "Reminders" }
defs[#defs + 1] = { key = "r_empty", default = false, kind = "check", label = "Empty slots", tip = "Reminders: empty gear slots. From level 15: slots with nothing equipped.", tab = "Reminders" }
defs[#defs + 1] = { key = "r_stats", default = true, kind = "check", label = "Wrong stats", tip = "Reminders: wrong stats. A line for each worn piece whose stats your class does not use (casters with Strength, melee with Intellect). Hybrid classes are left alone.", tab = "Reminders" }
defs[#defs + 1] = { key = "supply", default = true, kind = "check", label = "Supplies card", tip = "A docked card for low food, water, ammo, bandages, class reagents, bag space and repair. It checks at vendors, inns and after bag changes. Off: nothing runs.", tab = "Supplies" }
defs[#defs + 1] = { key = "r_level", default = true, kind = "check", label = "Level-up", tip = "Reminders: level-up note. A line for a few minutes after you level up.", tab = "Reminders" }
defs[#defs + 1] = { key = "bar", default = true, kind = "check", label = "Show the Ready? bar", tip = "A small movable bar with one coloured chip per line: red needs attention, yellow soon, green fine. Click a chip for detail, right-click to snooze.", tab = "Bar" }
defs[#defs + 1] = { key = "barLayout", default = "grid", kind = "choice", choices = { { "grid", "Grid" }, { "row", "One row" }, { "column", "One column" } }, label = "Bar layout", tip = "How the Ready? chips are arranged: a grid six across, a single row, or a single column.", tab = "Bar" }
defs[#defs + 1] = { key = "barScale", default = 1, kind = "slider", min = .6, max = 2, step = .1, label = "Bar chip size", tip = "Makes the Ready? chips smaller or bigger.", tab = "Bar" }
defs[#defs + 1] = { key = "problemsOnly", default = false, kind = "check", label = "Bar: problems only", tip = "Hide the green chips and show only lines that need attention.", tab = "Bar" }
S.Define("checks", defs)
S.OnChange("checks", "checks.bar", function() if C.bar and C.bar:IsShown() then C.Bar(true) end end)
ns.Mark("Helpers/Checks")

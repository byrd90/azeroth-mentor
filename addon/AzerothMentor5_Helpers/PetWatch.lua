-- PetWatch (ported from the 4.6 PetWatch): for Hunters and Warlocks. A card when your pet is dead or not out, a Hunter care card (feed it when it is not Happy, mend it when it is hurt),
-- a line on enemy tooltips before you pull, pet-food lines on item tooltips, and the Feed Pet macro (you pick which foods and in what order).
-- Everything here only reads. The macro is written out of combat and you press it yourself. Nothing runs between events except one 60-second look for a Hunter's pet mood.
local ns = AzerothMentor5NS
local W = {}
ns.PetWatch = W
local S, A = ns.Settings, ns.Api
local I = "Interface\\Icons\\"
local MACRO = "MentorFeed"
local function get(k) return S.Get("pet", k) end
local function say(t) if ns.Say then ns.Say(t) end end
local function class() local _, c = A.Safe(_G.UnitClass, "player"); return A.Str(c) end
local function level() return A.Num(A.Safe(_G.UnitLevel, "player")) or 1 end
local function exists() return A.Yes(_G.UnitExists, "pet") end
local function dead() return A.Yes(_G.UnitIsDead, "pet") end
local function db() AzerothMentor5DB.m = AzerothMentor5DB.m or {}; local d = AzerothMentor5DB.m.petFeed or {}; AzerothMentor5DB.m.petFeed = d; d.allow = d.allow or {}; d.order = d.order or {}; return d end

-- ---------- what each family eats (WoW Forever pet data, reported by the game's own pet list) ----------
local DIET = {
  Wolf = { "Meat" }, Cat = { "Fish", "Meat" }, Spider = { "Meat" }, Bear = { "Bread", "Cheese", "Fish", "Fruit", "Fungus", "Meat" }, Boar = { "Bread", "Cheese", "Fish", "Fruit", "Fungus", "Meat" },
  Crocolisk = { "Fish", "Meat" }, ["Carrion Bird"] = { "Fish", "Meat" }, Crab = { "Bread", "Fish", "Fruit", "Fungus" }, Gorilla = { "Fruit", "Fungus" }, Raptor = { "Meat" },
  Tallstrider = { "Cheese", "Fruit", "Fungus" }, Scorpid = { "Meat" }, Turtle = { "Fish", "Fruit", "Fungus" }, Bat = { "Fruit", "Fungus" }, Hyena = { "Fruit", "Meat" },
  ["Bird of Prey"] = { "Meat" }, ["Wind Serpent"] = { "Bread", "Cheese", "Fish" }, ["Core Hound"] = { "Meat" }, Fox = { "Meat" },
}
-- the game does not label food by pet diet: the item NAME decides, so the card says "looks like"
local KEYS = {
  Meat = { "meat", "steak", "haunch", "chop", "ribs", "jerky", "sausage", "wing", "drumstick", "brisket", "tenderloin", "roast", "bacon", "venison", "mutton", "lean" },
  Fish = { "fish", "bass", "trout", "salmon", "snapper", "mackerel", "cod", "catfish", "mudfish", "eel", "lobster", "crab", "clam", "oyster", "shrimp", "calamari", "tuna", "sturgeon" },
  Bread = { "bread", "roll", "loaf", "biscuit", "bun", "muffin", "cracker", "pretzel", "strudel", "bagel" },
  Cheese = { "cheese", "bleu", "swiss", "cheddar", "brie", "dalaran sharp", "dwarven mild", "sharp" },
  Fruit = { "apple", "banana", "melon", "pear", "grape", "berry", "berries", "orange", "peach", "plum", "cherry", "fruit", "pumpkin", "coconut" },
  Fungus = { "mushroom", "shroom", "truffle", "fungus", "toadstool" },
}
local ORDER = { "Fungus", "Fruit", "Cheese", "Bread", "Fish", "Meat" }
local ALL = { "Meat", "Fish", "Bread", "Cheese", "Fruit", "Fungus" }
function W.Diet(fam) return DIET[fam] or {} end
function W.EatenBy(t) local out = {}; for n, d in pairs(DIET) do for _, w in ipairs(d) do if w == t then out[#out + 1] = n end end end table.sort(out) return out end
-- class 0 sub 5 = food and drink, class 7 sub 8 = raw meat (trade goods)
local function foodKind(name, classID, subID)
  if type(name) ~= "string" then return nil end
  if not ((classID == 0 and subID == 5) or (classID == 7 and subID == 8)) then return nil end
  local n = name:lower()
  for _, t in ipairs(ORDER) do for _, k in ipairs(KEYS[t]) do if n:find(k, 1, true) then return t end end end
  if classID == 7 then return "Meat" end   -- raw meat: pets eat it whatever its name is (Goretusk Liver, Boar Ribs)
  return nil
end
W.FoodType = foodKind

-- ---------- the pet ----------
-- "dead" | "none" | nil (fine, or nothing to say), and the class
function W.State()
  local cls, lv = class(), level()
  if cls ~= "HUNTER" and cls ~= "WARLOCK" then return nil end
  if cls == "HUNTER" and (lv < 10 or not A.SpellKnown(883)) then return nil end   -- Call Pet
  if cls == "WARLOCK" and lv < 2 then return nil end
  if A.Yes(_G.UnitIsDeadOrGhost, "player") or A.Yes(_G.UnitOnTaxi, "player") or A.Yes(_G.UnitInVehicle, "player") then return nil end
  if exists() and dead() then return "dead", cls end
  if not exists() then return "none", cls end
  return nil
end
function W.PetDiet()
  if class() ~= "HUNTER" or not exists() then return nil end
  local name, fam = A.Str(A.Safe(_G.UnitName, "pet")), A.Str(A.Safe(_G.UnitCreatureFamily, "pet"))
  if not name and not fam then return nil end
  local diet = {}
  if _G.GetPetFoodTypes then for _, x in ipairs({ A.Safe(_G.GetPetFoodTypes) }) do if type(x) == "string" then diet[#diet + 1] = x end end end
  if #diet == 0 and fam then for _, w in ipairs(W.Diet(fam)) do diet[#diet + 1] = w end end
  return { name = name or "Your pet", family = fam, diet = diet }
end
-- food in the bags that a pet with this diet would eat: { { name, count, type, icon, quality, id } }
function W.BagFood(diet)
  local out, by = {}, {}
  A.EachBagSlot(function(_, _, info)
    local it = A.ItemInfo(info.link); if not it then return end
    local t = foodKind(it.name, it.classID, it.subID)
    if t then
      local ok = false; for _, d in ipairs(diet) do if d == t then ok = true end end
      if ok then
        local e = by[it.name]
        if e then e.count = e.count + (info.count or 1) else e = { name = it.name, count = info.count or 1, type = t, icon = it.icon, quality = it.quality, id = info.id }; by[it.name] = e; out[#out + 1] = e end
      end
    end
  end)
  table.sort(out, function(a, b) return a.name < b.name end)
  return out
end
-- a Hunter's pet that needs feeding (mood below Happy) or mending (under half health, not in a fight)
function W.Care()
  if class() ~= "HUNTER" or not exists() or dead() then return nil end
  local name, fam = A.Str(A.Safe(_G.UnitName, "pet")), A.Str(A.Safe(_G.UnitCreatureFamily, "pet"))
  local hp, mx = A.Num(A.Safe(_G.UnitHealth, "pet")), A.Num(A.Safe(_G.UnitHealthMax, "pet"))
  local pct = (hp and mx and mx > 0) and hp / mx or nil
  local hap, dmg; if _G.GetPetHappiness then hap, dmg = A.Safe(_G.GetPetHappiness) end
  local pd = W.PetDiet()
  local feed = type(hap) == "number" and hap < 3
  local hurt = pct and pct < .5 and not A.Yes(_G.UnitAffectingCombat, "player")
  if not (feed or hurt) then return nil end
  local diet = pd and pd.diet or {}
  return { name = name or "Your pet", family = fam, pct = pct, hap = hap, dmg = dmg, diet = diet, feed = feed, hurt = hurt, food = (feed and #diet > 0) and W.BagFood(diet) or {} }
end

-- ---------- the cards ----------
local state, careSig
local DEMONS = { "Felhunter", "Succubus", "Voidwalker", "Imp" }   -- the best one you know comes first
local SHARD = 6265
local function known(name) return name and A.SpellName(name) ~= nil end
-- which demon for a dungeon: what each is good for, and the pick for how you are grouped
local WHY = {
  Voidwalker = "tanks for you when the group has no tank (Torment, Sacrifice shield)",
  Succubus = "Seduction crowd-controls one humanoid",
  Felhunter = "Spell Lock and Devour Magic against casters",
  Imp = "Blood Pact gives the whole group Stamina; stays out of melee",
}
local function groupHasTank()
  if not (_G.IsInGroup and A.Yes(_G.IsInGroup)) then return false, false end
  local unknown = true
  for i = 1, 4 do
    local r = A.Str(A.Safe(_G.UnitGroupRolesAssigned, "party" .. i))
    if r == "TANK" then return true, false end
    if r and r ~= "NONE" then unknown = false end
  end
  return false, unknown
end
-- { pick, why, rows } for a Warlock, nil for anyone else
function W.DungeonAdvice()
  if class() ~= "WARLOCK" then return nil end
  local DP = ns.DemonPick
  if DP then local pick, why, rows = DP.Advise(); if pick then return pick, why, rows end end      -- the group- and dungeon-aware pick (DemonPick.lua); the plain rules below are the fallback
  local have = {}
  for _, n in ipairs({ "Voidwalker", "Succubus", "Felhunter", "Imp" }) do if n == "Imp" or known("Summon " .. n) then have[#have + 1] = n end end
  local function has(n) for _, h in ipairs(have) do if h == n then return true end end return false end
  local tank, unknown = groupHasTank()
  local grouped = _G.IsInGroup and A.Yes(_G.IsInGroup)
  local pick, why
  if (not grouped or (not tank and not unknown)) and has("Voidwalker") then pick, why = "Voidwalker", grouped and "your group has no tank, so it tanks" or "you are on your own, so it tanks"
  else pick, why = "Imp", tank and "your group has a tank, so the Stamina buff helps most" or "the group-wide Stamina buff (Blood Pact)" end
  local rows = {}
  for _, n in ipairs(have) do if n ~= pick then rows[#rows + 1] = n .. ": " .. WHY[n] .. "." end end
  return pick, why, rows
end
local lastSig
-- on a roster change inside a dungeon: the card comes back once when another demon would suit the new group better than the one out (a "switch" reminder)
function W.GroupChanged()
  if class() ~= "WARLOCK" or not ns.Modules.IsOn("pet") or get("dungeonSwitch") == false or get("dungeonCard") == false then return end
  local inI, typ = A.Safe(_G.IsInInstance); if inI ~= true or (typ ~= "party" and typ ~= "raid") then return end
  if A.Yes(_G.InCombatLockdown) then W.groupPending = true; return end
  W.groupPending = nil
  local pick = W.DungeonAdvice(); if not pick then return end
  local fam = A.Str(A.Safe(_G.UnitCreatureFamily, "pet"))
  if exists() and not dead() and fam == pick then lastSig = nil; return end      -- the right one is out: nothing to say
  W.DungeonCard(false, true)
end
-- 5.0.854: a Warlock with the demons on the Stones bar has no demon card on the dock: the icon there glows when none is out and shows which one suits
local function onBar() return class() == "WARLOCK" and ns.Stones and ns.Stones.TakesDemons and ns.Stones.TakesDemons() or false end
function W.DungeonCard(force, switch)
  if not force and onBar() then ns.Dock.Remove("dpet"); return end
  if not ns.Modules.IsOn("pet") or (get("dungeonCard") == false and not force) then return end
  local pick, why, others = W.DungeonAdvice(); if not pick then return end
  if not force then
    local inI, typ = A.Safe(_G.IsInInstance)
    if inI ~= true or (typ ~= "party" and typ ~= "raid") then return end
    local DP = ns.DemonPick
    local sig = pick .. "|" .. tostring(select(1, DP and DP.Dungeon() or nil)) .. "|" .. tostring(DP and DP.Group().size or 1) .. "|" .. tostring(A.Str(A.Safe(_G.UnitCreatureFamily, "pet")))
    if sig == lastSig then return end      -- the same advice for the same group and demon: said once
    lastSig = sig
  end
  local rows = { { type = "pick", text = (switch and "Switch to your " or "Bring your ") .. pick .. ": " .. why .. "." } }
  if exists() and not dead() then
    local fam = A.Str(A.Safe(_G.UnitCreatureFamily, "pet"))
    if fam and fam ~= pick then rows[#rows + 1] = { type = "swap", text = "You have a " .. fam .. " out. Summoning another costs a Soul Shard." } end
  end
  for _, t in ipairs(others) do rows[#rows + 1] = { type = "other", text = t } end
  ns.Dock.Show("dpet", { force = force, icon = I .. "Spell_Shadow_SummonVoidWalker", title = "Demon", w = 340, rows = rows,
    cast = get("castBtn") ~= false and { label = "Summon " .. pick, spell = "Summon " .. pick } or nil,
    tip = "Which demon suits this dungeon, from how you are grouped and what you know. Right-click to snooze.",
    lineTypes = { { key = "pick", label = "Best here" }, { key = "swap", label = "Now out" }, { key = "other", label = "Others" } } })
  ns.Sched.After(180, function() ns.Dock.Remove("dpet") end)
end
-- remember the pet you had out, so the card can say which one to bring back
local function remember()
  if not exists() or dead() then return end
  local d = db(); local name, fam = A.Str(A.Safe(_G.UnitName, "pet")), A.Str(A.Safe(_G.UnitCreatureFamily, "pet"))
  if name then d.lastName = name end
  if fam then d.lastFam = fam end
end
-- { spell, icon, label, lines } for the card: the spell that fixes it, its picture, and what you had last
local function advice(st, cls)
  local d = db(); local hunter = cls == "HUNTER"
  local out = { rows = {} }
  if hunter then
    out.spell = A.SpellName(st == "dead" and 982 or 883) or (st == "dead" and "Revive Pet" or "Call Pet")
    if d.lastName then out.rows[#out.rows + 1] = { type = "pet", text = "Last pet: " .. d.lastName .. (d.lastFam and (" the " .. d.lastFam) or "") .. "." } end
  else
    local pick
    if d.lastFam and known("Summon " .. d.lastFam) then pick = "Summon " .. d.lastFam end
    if not pick then for _, n in ipairs(DEMONS) do if known("Summon " .. n) then pick = "Summon " .. n; break end end end
    out.spell = pick
    if d.lastFam then out.rows[#out.rows + 1] = { type = "pet", text = "Last demon: " .. (d.lastName and (d.lastName .. " the ") or "") .. d.lastFam .. "." } end
    if get("dungeonRow") ~= false then
      local dp, dwhy = W.DungeonAdvice()
      if dp then out.rows[#out.rows + 1] = { type = "dungeon", text = "In a dungeon: " .. dp .. " (" .. dwhy .. ")." } end
    end
    if pick and pick ~= "Summon Imp" then
      local n = A.ItemCount(SHARD)
      out.rows[#out.rows + 1] = { type = "shards", text = n > 0 and ("This summon uses a Soul Shard. You carry " .. n .. ".") or "This summon uses a Soul Shard and you carry none. Summon an Imp, or kill something and drain its soul." }
    end
  end
  out.icon = out.spell and A.SpellIcon(out.spell) or nil
  return out
end
function W.Check(force)
  if not ns.Modules.IsOn("pet") then return end
  remember()
  local st, cls = W.State()
  if get("deadCard") == false then st = nil end
  if onBar() then ns.Dock.Remove("pet"); state = nil; return end
  if not st then if state then ns.Dock.Remove("pet"); state = nil end return end
  if st == state and not force then return end
  state = st
  local hunter = cls == "HUNTER"
  local d = db()
  local title = st == "dead" and ((d.lastName and (d.lastName .. " is dead")) or "Your pet is dead") or "No pet out"
  local body
  if st == "dead" then body = hunter and "Cast Revive Pet to bring it back." or "Summon your demon again."
  else body = hunter and "Cast Call Pet to bring one out." or "Summon a demon with your summon spell." end
  local ad = advice(st, cls)
  local rows = { { type = "state", text = title .. ". " .. body } }
  for _, r in ipairs(ad.rows) do rows[#rows + 1] = r end
  ns.Dock.Show("pet", { icon = ad.icon or (st == "dead" and (I .. "Spell_Holy_Resurrection") or hunter and (I .. "Ability_Hunter_BeastCall") or (I .. "Spell_Shadow_SummonImp")), title = "Pet", w = 300,
    rows = rows, cast = (get("castBtn") ~= false and ad.spell) and { label = ad.spell, spell = ad.spell } or nil,
    tip = "Tells you before a fight when your pet is dead or not out, and which spell brings it back. The button casts it. Right-click to snooze.",
    lineTypes = { { key = "state", label = "What to do" }, { key = "pet", label = "Your last pet" }, { key = "shards", label = "Soul Shards (Warlock)" }, { key = "dungeon", label = "Dungeon demon (Warlock)" } } })
end
local FOODWORD = { Meat = "meat", Fish = "fish", Bread = "bread", Cheese = "cheese", Fruit = "fruit", Fungus = "fungus" }
function W.CareLines(c)
  local rows = {}
  local mood = c.hap == 1 and "Unhappy" or c.hap == 2 and "Content" or "Happy"
  if c.feed then
    rows[#rows + 1] = { type = "mood", text = c.name .. " is " .. mood .. (type(c.dmg) == "number" and (" (does " .. math.floor(c.dmg * 100 + .5) .. "% damage)") or "") .. ". Feed it." }
    if #c.diet > 0 then rows[#rows + 1] = { type = "diet", text = "It eats: " .. table.concat(c.diet, ", ") .. "." } end
    if #c.food > 0 then
      local parts = {}
      for i, f in ipairs(c.food) do if i <= 4 then parts[#parts + 1] = f.count .. " " .. f.name .. " (" .. (FOODWORD[f.type] or f.type) .. ")" end end
      rows[#rows + 1] = { type = "food", text = "In your bags it looks like it would eat: " .. table.concat(parts, ", ") .. "." }
      rows[#rows + 1] = { type = "how", text = "Cast Feed Pet, then click the food. Stay still while it eats." }
    else
      rows[#rows + 1] = { type = "food", text = "Nothing that matches in your bags. Buy " .. (c.family == "Bat" and "fruit or fungus" or "bread, fruit or cheese") .. ", or keep meat you loot." }
    end
  end
  if c.hurt then rows[#rows + 1] = { type = "hurt", text = c.name .. " is at " .. math.floor(c.pct * 100 + .5) .. "% health. Cast Mend Pet or let it rest." } end
  return rows
end
function W.CheckCare(force)
  if not ns.Modules.IsOn("pet") then return end
  local c = get("careCard") ~= false and W.Care() or nil
  if not c then if careSig then ns.Dock.Remove("petcare"); careSig = nil end return end
  local sig = table.concat({ c.feed and "f" or "", c.hurt and "h" or "", tostring(c.hap), tostring(c.pct and math.floor(c.pct * 10) or ""), #c.food }, "|")
  if sig == careSig and not force then return end
  careSig = sig
  ns.Dock.Show("petcare", { icon = c.feed and (I .. "Ability_Hunter_BeastTraining") or (I .. "Ability_Hunter_MendPet"), title = "Care", w = 340,
    rows = (function() local rr = W.CareLines(c); table.insert(rr, 1, { type = "mood", text = c.feed and ("Feed your " .. (c.family or "pet")) or (c.name .. " is hurt") }); return rr end)(), buttons = { { "Feed macro", function() W.Open() end } },
    tip = "A Hunter's pet does less damage when it is not Happy. This says when to feed it and with what. Right-click to snooze.",
    lineTypes = { { key = "mood", label = "Mood" }, { key = "diet", label = "What it eats" }, { key = "food", label = "Food in your bags" }, { key = "how", label = "How to feed" }, { key = "hurt", label = "Health" } } })
end
function W.Refresh(force) W.Check(force); W.CheckCare(force) end

-- ---------- tooltips ----------
-- before you pull: a line on a mob you could attack when your pet is dead or not out
ns.Tips.Add("unit", "pet", function(tt, _, out)
  if get("tip") == false then return end
  if not A.Yes(_G.UnitCanAttack, "player", "mouseover") or A.Yes(_G.UnitIsDead, "mouseover") or A.Yes(_G.UnitIsPlayer, "mouseover") then return end
  local st, cls = W.State(); if not st then return end
  local hunter = cls == "HUNTER"
  if st == "dead" then ns.Tips.Line(out, "Mentor: your pet is dead. " .. (hunter and "Cast Revive Pet" or "Summon your demon again") .. " before you pull.", nil, 1, .4, .35)
  else ns.Tips.Line(out, "Mentor: you have no pet out. " .. (hunter and "Cast Call Pet" or "Summon your demon") .. " before you pull.", nil, 1, .75, .3) end
end)
-- on pet food in any bag or vendor: which pets eat it, and whether yours does
function W.FoodLines(name, classID, subID, id)
  local t = foodKind(name, classID, subID); if not t then return nil end
  local out = {}
  if class() ~= "HUNTER" then   -- not a hunter: only worth a line when one of your other characters is a hunter
    local hs; for _, r in pairs(AzerothMentor5DB.alts or {}) do if type(r) == "table" and r.classKey == "HUNTER" and r.name then hs = hs or {}; hs[#hs + 1] = ns.Api.ClassText(r.name .. " (Hunter)", "HUNTER") end end
    if not hs then return nil end
    table.sort(hs)
    out[1] = { "Pet food (" .. t:lower() .. "): " .. table.concat(hs, ", ") .. " can feed this to a pet. Send it by mail if it is not soulbound.", .85, .75, 1 }
    return out
  end
  local eaters = W.EatenBy(t)
  local shown = {}; for i = 1, math.min(#eaters, 8) do shown[i] = eaters[i] end
  out[#out + 1] = { "Pet food (" .. t:lower() .. "): hunter pets that eat it: " .. table.concat(shown, ", ") .. (#eaters > 8 and (" and " .. (#eaters - 8) .. " more") or "") .. ".", .85, .75, 1 }
  local pd = W.PetDiet()
  if pd then
    local eats = false; for _, d in ipairs(pd.diet) do if d == t then eats = true end end
    local who = pd.name .. (pd.family and (" the " .. pd.family) or "")
    if eats then
      local have = id and A.ItemCount(id) or 0
      out[#out + 1] = { who .. " eats this. Keep some for feeding" .. (have > 0 and (" (you carry " .. have .. ").") or "."), .5, 1, .6 }
    else out[#out + 1] = { who .. " does not eat " .. t:lower() .. ". Do not keep it for your pet.", 1, .6, .5 } end
  end
  return out
end
ns.Tips.Add("item", "pet", function(tt, data, out)
  if get("foodTip") == false or not data or not data.link then return end
  if ns.Tips.Shows("pet food", tt) then return end
  local id, _, _, _, _, classID, subID = A.ItemFast(data.link)
  if classID ~= 0 and classID ~= 7 then return end
  local it = A.ItemInfo(data.link); if not it then return end
  local lines = W.FoodLines(it.name, classID, subID, id); if not lines then return end
  for _, l in ipairs(lines) do ns.Tips.Line(out, l[1], nil, l[2], l[3], l[4]) end
end)

-- ---------- the Feed Pet macro ----------
-- foods your pet eats that you carry (or every kind when no pet is out), best first by your own order
function W.FeedList()
  local f = db()
  local pd = W.PetDiet()
  local bag = W.BagFood((pd and #pd.diet > 0) and pd.diet or ALL)
  local rank = {}
  for i, n in ipairs(f.order) do rank[n] = i end
  for _, e in ipairs(bag) do
    if not rank[e.name] then f.order[#f.order + 1] = e.name; rank[e.name] = #f.order end
    e.allowed = f.allow[e.name] ~= false; e.rank = rank[e.name]
  end
  table.sort(bag, function(a, b) return a.rank < b.rank end)
  return bag, pd
end
function W.FeedBody()
  local bag = W.FeedList()
  for _, e in ipairs(bag) do if e.allowed and e.count > 0 then return "#showtooltip Feed Pet\n/cast Feed Pet\n/use " .. e.name, e end end
  return "#showtooltip Feed Pet\n/cast Feed Pet", nil
end
local function inCombat() return A.Yes(_G.InCombatLockdown) end
function W.FeedUpdate(talk)
  if class() ~= "HUNTER" or inCombat() or not (_G.GetMacroIndexByName and _G.EditMacro) then return end
  local idx = A.Safe(_G.GetMacroIndexByName, MACRO)
  if type(idx) ~= "number" or idx <= 0 then return end
  local body, pick = W.FeedBody()
  if A.Safe(_G.GetMacroBody, idx) ~= body then
    A.Safe(_G.EditMacro, idx, MACRO, nil, body)
    if talk then say("Feed macro now uses " .. (pick and pick.name or "no food (none allowed in your bags)") .. ".") end
  end
end
function W.FeedMake()
  if inCombat() then say("You are in combat. Make the macro after the fight."); return end
  if not _G.CreateMacro then say("This game cannot make macros from here. Copy the text instead."); return end
  local body = W.FeedBody()
  local idx = A.Safe(_G.GetMacroIndexByName, MACRO)
  if type(idx) == "number" and idx > 0 then A.Safe(_G.EditMacro, idx, MACRO, nil, body); say("Updated macro " .. MACRO .. ".")
  else
    local _, nc = A.Safe(_G.GetNumMacros)
    if (tonumber(nc) or 0) >= (_G.MAX_CHARACTER_MACROS or 18) then say("Your character macro tab is full. Delete one first."); return end
    local ok, res = pcall(_G.CreateMacro, MACRO, 134400, body, true)
    if not ok then say("Could not make the macro: " .. tostring(res)); return end
    idx = res; say("Made macro " .. MACRO .. " (character tab).")
  end
  if _G.PickupMacro and type(idx) == "number" then A.Safe(_G.ClearCursor); if pcall(_G.PickupMacro, idx) then say("The macro is on your cursor. Click an action bar slot to drop it there.") end end
end

-- ---------- the window: your foods, in order ----------
local win, ROWS, RH = nil, 8, 24
local function swap(bag, i, j)
  local f = db(); local a, b = bag[i] and bag[i].name, bag[j] and bag[j].name; if not a or not b then return end
  local ia, ib; for k, n in ipairs(f.order) do if n == a then ia = k elseif n == b then ib = k end end
  if ia and ib then f.order[ia], f.order[ib] = f.order[ib], f.order[ia] end
  W.FeedUpdate(); W.Paint()
end
function W.Paint()
  if not (win and win:IsShown()) then return end
  local bag, pd = W.FeedList()
  win.head:SetText("")
  local use, food = 0, 0; for _, e in ipairs(bag) do if e.allowed then use = use + 1; food = food + (tonumber(e.count) or 0) end end
  local _, pick = W.FeedBody()
  ns.Window.Banner(win, { icon = pick and pick.icon or "Interface\\Icons\\Ability_Hunter_BeastTraining", tint = { .67, .83, .45 }, a = pd and (tostring(pd.name) .. (pd.family and (" the " .. pd.family) or "")) or "No pet out", b = pd and ("Eats " .. table.concat(pd.diet, ", "):lower()) or "Every pet food you carry", bar = #bag > 0 and use / #bag or 0, barl = pick and ("Next: " .. pick.name) or "No food to use", barr = food > 0 and (food .. " pieces") or "" })
  for i = 1, ROWS do
    local r, e = win.rows[i], bag[i]
    if e then
      r.ic:SetTexture(e.icon); r.nm:SetText(("|cff9aa0ae%d|r  %s  |cff9aa0aex%d  %s|r"):format(i, e.name, e.count, FOODWORD[e.type] or e.type)); ns.Window.Dress(r, { i = i, edge = e.allowed and { .4, .9, .5 } or { .42, .44, .5 }, glow = pick and pick.name == e.name and { .4, .9, .5 } or nil }); r.ic:SetDesaturated(not e.allowed)
      r.tog.label:SetText(e.allowed and "Allowed" or "Not used")
      r.tog:SetScript("OnClick", function() local f = db(); if e.allowed then f.allow[e.name] = false else f.allow[e.name] = nil end W.FeedUpdate(); W.Paint() end)
      r.up:SetScript("OnClick", function() swap(bag, i, i - 1) end); r.dn:SetScript("OnClick", function() swap(bag, i, i + 1) end)
      r:Show()
    else r:Hide() end
  end
  win.none:SetShown(#bag == 0)
  win.macro:ClearAllPoints(); win.macro:SetPoint("TOPLEFT", 8, -110 - math.max(1, math.min(ROWS, #bag)) * RH)
  win.fullH = 236 + math.max(1, math.min(ROWS, #bag)) * RH; win:Apply()      -- as tall as your foods
  win.macro:SetText((W.FeedBody()))
end
function W.Open()
  if not win then
    local Wn = ns.Window
    local f = Wn.New({ key = "petfeed", title = "Pet: feed macro", w = 520, h = 70 + ROWS * RH + 196 }); win = f; f.rows = {}
    f.head = Wn.text(f.body, "GameFontHighlightSmall", "text"); f.head:SetPoint("TOPLEFT", 4, -2); f.head:SetPoint("RIGHT", f.body, "RIGHT", -6, 0); f.head:SetJustifyH("LEFT")
    f.none = Wn.text(f.body, "GameFontDisableSmall", "text"); f.none:SetPoint("TOPLEFT", 4, -108); f.none:SetText("No pet food in your bags. Buy or loot food your pet eats and it shows here."); f.none:Hide()
    for i = 1, ROWS do
      local r = CreateFrame("Frame", nil, f.body); r:SetHeight(RH); r:SetPoint("TOPLEFT", 0, -102 - (i - 1) * RH); r:SetPoint("RIGHT", f.body, "RIGHT", -2, 0)
      r.ic = r:CreateTexture(nil, "ARTWORK"); r.ic:SetSize(18, 18); r.ic:SetPoint("LEFT", 7, 0)
      r.dn = Wn.Button(r, "Lower", nil, 56, 20); r.dn:SetPoint("RIGHT", r, "RIGHT", -6, 0)      -- the buttons hang from the right edge, so they always fit; the name takes what is left
      r.up = Wn.Button(r, "Higher", nil, 62, 20); r.up:SetPoint("RIGHT", r.dn, "LEFT", -4, 0)
      r.tog = Wn.Button(r, "Allowed", nil, 78, 20); r.tog:SetPoint("RIGHT", r.up, "LEFT", -4, 0); r.tog.label = r.tog.label or r.tog.text or r.tog:GetFontString()
      r.nm = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); r.nm:SetPoint("LEFT", 31, 0); r.nm:SetPoint("RIGHT", r.tog, "LEFT", -8, 0); r.nm:SetJustifyH("LEFT"); r.nm:SetWordWrap(false)
      f.rows[i] = r
    end
    f.macro = Wn.text(f.body, "GameFontDisableSmall", "text"); f.macro:SetWidth(490); f.macro:SetJustifyH("LEFT")
    local mk = Wn.Button(f.body, "Make macro", function() W.FeedMake(); W.Paint() end, 170, 22); mk:SetPoint("BOTTOMLEFT", 2, 4)
    local cp = Wn.Button(f.body, "Copy text", function() ns.TestWin.Copy((W.FeedBody())) end, 130, 22); cp:SetPoint("LEFT", mk, "RIGHT", 6, 0)
  end
  win:Show(); W.Paint()
end

-- ---------- reports, preview, events ----------
function W.Status()
  local st, cls = W.State(); local c = W.Care(); local pd = W.PetDiet()
  local lines = { "Pet care | class " .. tostring(class()) .. " level " .. level() .. " | module " .. ns.Modules.StatusText("pet"),
    "pet state: " .. tostring(st) .. (cls and (" (" .. cls .. ")") or "") .. " | pet out: " .. tostring(exists()) .. " | dead: " .. tostring(exists() and dead()),
    "diet: " .. (pd and (table.concat(pd.diet, ", ") .. " (" .. tostring(pd.family) .. ")") or "none"),
    "care now: " .. (c and ((c.feed and "feed " or "") .. (c.hurt and "mend" or "")) or "nothing"), (cls == "HUNTER" or class() == "HUNTER") and "feed macro:" or "feed macro: Hunter only" }
  if class() == "HUNTER" then for l in (W.FeedBody() .. "\n"):gmatch("(.-)\n") do lines[#lines + 1] = "  " .. l end end
  local bag = class() == "HUNTER" and W.FeedList() or {}
  for i, e in ipairs(bag) do lines[#lines + 1] = ("  food %d: %s x%d (%s) %s"):format(i, e.name, e.count, e.type, e.allowed and "allowed" or "not used") end
  return table.concat(lines, "\n")
end
function W.Preview()
  ns.Preview.Show("pet", "Pet care preview", function(p)
    p:Box(0, 0, 320, 90, .09, .09, .12, .96); p:Icon(6, 6, 24, I .. "Ability_Hunter_BeastTraining"); p:Text(36, 6, "Feed your Wolf", 1, 1, 1)
    p:Text(36, 26, "Rex is Content (does 100% damage). Feed it.", .8, .8, .85, 270); p:Text(36, 44, "It eats: Meat.", .7, .7, .75, 270); p:Text(36, 62, "In your bags: 12 Tough Jerky (meat).", .7, .7, .75, 270)
  end)
end
function W.OnLogin()
  local cls = class(); if cls ~= "HUNTER" and cls ~= "WARLOCK" then return end
  for _, e in ipairs({ "UNIT_PET", "PLAYER_ALIVE", "PLAYER_UNGHOST", "PLAYER_REGEN_ENABLED", "PLAYER_ENTERING_WORLD" }) do
    ns.Ev.On(e, "pet", function(ev, unit) if ev == "UNIT_PET" and unit ~= "player" then return end ns.Ev.Coalesce("petwatch", 1.5, function() W.Refresh(ev == "PLAYER_REGEN_ENABLED"); if ev == "PLAYER_ENTERING_WORLD" and cls == "WARLOCK" then lastSig = nil; W.DungeonCard() end if ev == "PLAYER_REGEN_ENABLED" and W.groupPending then W.GroupChanged() end end) end)
  end
  if cls == "WARLOCK" then ns.Ev.On("GROUP_ROSTER_UPDATE", "pet", function() ns.Ev.Coalesce("petgroup", 2, W.GroupChanged) end) end
  if cls == "HUNTER" then
    ns.Ev.On("BAG_UPDATE_DELAYED", "pet", function() ns.Ev.Coalesce("petfeed", 2, function() if get("feedAuto") ~= false then W.FeedUpdate() end if win and win:IsShown() then W.Paint() end end) end)
    ns.Sched.Every("pet-care", 60, function() if ns.Modules.IsOn("pet") then W.CheckCare() end end)   -- the mood slowly drops with no event
  end
  ns.Sched.After(7, function() W.Refresh() end)
end
function W.OnEvent() end

S.Define("pet", {
  { key = "deadCard", default = true, kind = "check", label = "Pet missing", tip = "Card: pet dead or not out. A card when your pet is dead or not out (Hunters and Warlocks).", tab = "Cards" },
  { key = "dungeonCard", default = true, class = "WARLOCK", kind = "check", label = "Dungeon demon", tip = "Card: demon for the dungeon (Warlock). When you enter a dungeon or raid: which demon to bring, from how you are grouped (a tank in the group or not) and what you know. The button summons it.", tab = "Cards" },
  { key = "dungeonRow", default = true, class = "WARLOCK", kind = "check", label = "Demon line", tip = "Dungeon demon on the pet card. A line on the pet card that says which demon suits a dungeon.", tab = "Cards" },
  { key = "castBtn", default = true, kind = "check", label = "Summon button", tip = "Summon button on the card. A button on the pet card that casts the spell to bring your pet back (the demon you last had, for a Warlock). Works out of combat.", tab = "Cards" },
  { key = "careCard", default = true, class = "HUNTER", kind = "check", label = "Pet care", tip = "Card: feed and mend (Hunter). A card when your Hunter pet is not Happy or is under half health out of combat, with the food in your bags that it eats.", tab = "Cards" },
  { key = "tip", default = true, kind = "check", label = "Enemy warning", tip = "Warn on enemy tooltips. On a monster you could attack: a line when your pet is dead or not out, before you pull.", tab = "Tooltips" },
  { key = "foodTip", default = true, kind = "check", label = "Pet food", tip = "Pet food lines on item tooltips. On food: which pet families eat it, and whether yours does. Mentor reads the item name to guess the kind, so it is a guess.", tab = "Tooltips" },
  { key = "feedAuto", default = true, kind = "check", label = "Feed macro", tip = "Keep the Feed Pet macro up to date. When your bags change, the macro MentorFeed (if you made it) switches to the next allowed food you carry. Never in combat.", tab = "Feed macro" },
})
ns.Mark("Helpers/PetWatch")

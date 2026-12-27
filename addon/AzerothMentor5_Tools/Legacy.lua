-- Forever guides: Camping and the Legacy System (ported from the 4.6 Legacy.lua). Facts come from public Forever guides and a client reference; they are not checked in game.
-- Progress is read from what Mentor has seen on this account: the best level of each class and the best skill in each craft come from the character records Mentor already keeps
-- (Items > Alts), so nothing extra runs. Spelunker ticks come from your own achievement progress when the game shares it.
-- Differs from 4.6: one window with tabs (4.6 drew two pages inside its Home page); records come from the alts list at login and bag changes, not from level-up and skill events.
local ns = AzerothMentor5NS
local L = {}
ns.Legacy = L
local A = ns.Api

L.SOURCE = "Public WoW Forever guides (warcrafttavern.com). Not checked in game yet, so numbers may differ."
L.CAMP_TIERS = {
  { name = "Basic Campfire", skill = "Cooking 1 (no training needed)", wood = "Simple Wood", slots = 3 },
  { name = "Journeyman Campfire", skill = "Cooking 140", wood = "Star Wood", slots = 5 },
  { name = "Expert Campfire", skill = "Cooking 220", wood = "Thick Logs", slots = 10 },
}
L.CAMP_OBJECTS = {
  { "Alchemy", "Mana Well", "more mana regeneration" }, { "Blacksmithing", "Sharpening Wheel", "more Strength" }, { "Enchanting", "Enchanted Lute", "more primary stats and resistances" },
  { "First Aid", "First Aid Kit", "more Stamina" }, { "Fishing", "Fish Bowl", "more primary stats" }, { "Herbalism", "Incense Candle", "more Intellect" },
  { "Leatherworking", "Camp Tent", "more experience gained" }, { "Mining", "Lodestone", "more Attack Power" }, { "Skinning", "Camp Chair", "more Critical Strike" },
  { "Tailoring", "Faction Banner", "more Spirit" },
  { "Cooking", "Basic Campfire Kit (the Tier 1 campfire itself)", "no separate extra Tier 1 cooking object; Cookie's Feast and Iron Oven are later objects" },
  { "Engineering", "Reagent Bot", "a vendor in camp; later a Repair Bot" },
}
L.CAMP_RULES = {
  "Each campfire is used once. Place it from your bags. It burns for 15 minutes, and placing one has a 5 minute cooldown.",
  "Each character can add one object per camp, then waits 1 hour. Different characters can add to the same camp and everyone shares the benefits.",
  "Sit (/sit) inside the fire's radius for at least 1 minute to get the buffs.",
  "Camp buffs are a bit weaker than class buffs and do not stack with them. Effects from different objects combine, and resting again adds new ones.",
  "Cozy Sleeping Bag (a quest reward) gives Well-Rested, which stacks with camp buffs. Most cooked food also gives an experience bonus that stacks.",
  "Legacy talents help: Field Guide shortens object cooldowns, Permanence lengthens camp buffs, and Reagent Economy makes basic objects free to craft.",
}
L.CLASSES = { "DRUID", "HUNTER", "MAGE", "PALADIN", "PRIEST", "ROGUE", "SHAMAN", "WARLOCK", "WARRIOR" }
L.CLASS_NAMES = { DRUID = "Druid", HUNTER = "Hunter", MAGE = "Mage", PALADIN = "Paladin", PRIEST = "Priest", ROGUE = "Rogue", SHAMAN = "Shaman", WARLOCK = "Warlock", WARRIOR = "Warrior" }
L.CLASS_STEPS = { 25, 45, 60 }
L.TRADES = { "Alchemy", "Blacksmithing", "Enchanting", "Engineering", "Leatherworking", "Tailoring" }
L.TRADE_STEPS = { 150, 225, 300 }
L.OTHER = {
  { "PvP (12 points)", "PvP ranks 3, 7, 10, 13 and 14; Exalted with the four battleground factions; Field of Honor Journey weeks 4, 7 and 10. Mentor does not track these." },
  { "Adventure (2 points)", "The Explore Azeroth achievement, and the quest chain from An Earnest Proposition to Saving the Best for Last (ends with Lord Valthalak)." },
  { "Raids (3 points)", "Clear Hyjal Summit, Barrow Deeps, and Onyxia's Lair." },
}
L.REWARDS = { { 15, "Holstered Replica Ironforge Air Rifle (toy)" }, { 25, "Spectral Bear Cub (pet)" }, { 40, "Spectral Bear Tabard" }, { 55, "Reins of the Spectral Bear (mount)" } }

-- best class level and best craft skill seen across the characters Mentor knows (this one is read live)
function L.Seen()
  local cls, trade = {}, {}
  for _, r in pairs(AzerothMentor5DB.alts or {}) do
    if type(r) == "table" then
      local k = type(r.classKey) == "string" and r.classKey:upper() or nil
      if k and (tonumber(r.level) or 0) > (cls[k] or 0) then cls[k] = tonumber(r.level) end
      if type(r.trades) == "table" then for t, rank in pairs(r.trades) do if (tonumber(rank) or 0) > (trade[t] or 0) then trade[t] = tonumber(rank) end end end
    end
  end
  local P = ns.State.Player()
  local k = type(P.classKey) == "string" and P.classKey:upper() or nil
  if k and (tonumber(P.level) or 0) > (cls[k] or 0) then cls[k] = tonumber(P.level) end
  for t, v in pairs(ns.State.Professions()) do if (tonumber(v.rank) or 0) > (trade[t] or 0) then trade[t] = v.rank end end
  return cls, trade
end
-- earned points from what Mentor has seen: classPoints, classTotal, tradePoints, tradeTotal
function L.Progress()
  local cls, trade = L.Seen()
  local cp, tp = 0, 0
  for _, c in ipairs(L.CLASSES) do for _, st in ipairs(L.CLASS_STEPS) do if (cls[c] or 0) >= st then cp = cp + 1 end end end
  for _, t in ipairs(L.TRADES) do for _, st in ipairs(L.TRADE_STEPS) do if (trade[t] or 0) >= st then tp = tp + 1 end end end
  return cp, #L.CLASSES * #L.CLASS_STEPS, tp, #L.TRADES * #L.TRADE_STEPS
end

-- live progress of a Spelunker achievement: { [description] = "yes" | "no" | "unknown" } or nil when the client will not say. Matched by criterion ID, else by the English text.
local function spelunkerProgress(ids)
  if not (_G.GetAchievementNumCriteria and _G.GetAchievementCriteriaInfo) then return nil end
  local W = ns.Data.FOREVERWORLD
  for _, id in ipairs(ids) do
    local n = A.Safe(_G.GetAchievementNumCriteria, id)
    if type(n) == "number" and n > 0 and n < 60 then
      local byID = (W and W.spelunkerCrit and W.spelunkerCrit[id]) or {}
      local out, any = {}, false
      for i = 1, n do
        local r = { A.Safe(_G.GetAchievementCriteriaInfo, id, i) }
        local desc, done, cid = r[1], r[3], r[10]
        local name = (type(cid) == "number" and byID[cid]) or (type(desc) == "string" and desc) or nil
        if name then out[name] = (done == true) and "yes" or (done == false) and "no" or "unknown"; any = true end
      end
      if any then return out, id end
    end
  end
end

local function H(t) return { head = true, a = t } end
local function wrap(text, tip) return { a = text, tip = tip } end
local rows = {
  legacy = function()
    local cp, ct, tp, tt = L.Progress()
    local out = { H("What Mentor has seen on this account"),
      { a = "Class levels (25, 45, 60 on each class)", b = cp .. " / " .. ct }, { a = "Tradeskills (150, 225, 300 in six crafts)", b = tp .. " / " .. tt },
      wrap("Mentor only knows characters it has seen since this version. The Legacy window (Y) is the real score.") }
    out[#out + 1] = H("Classes")
    local cls, trade = L.Seen()
    for _, c in ipairs(L.CLASSES) do
      local best, done = cls[c] or 0, 0
      for _, st in ipairs(L.CLASS_STEPS) do if best >= st then done = done + 1 end end
      out[#out + 1] = { a = L.CLASS_NAMES[c], b = done .. " / 3", tip = best > 0 and ("Best level seen: " .. best .. ". Next: " .. (done >= 3 and "all three done" or ("level " .. L.CLASS_STEPS[done + 1]))) or "Not seen yet." }
    end
    out[#out + 1] = H("Tradeskills")
    for _, t in ipairs(L.TRADES) do
      local best, done = trade[t] or 0, 0
      for _, st in ipairs(L.TRADE_STEPS) do if best >= st then done = done + 1 end end
      out[#out + 1] = { a = t, b = done .. " / 3", tip = best > 0 and ("Best skill seen: " .. best .. ". Next: " .. (done >= 3 and "all three done" or ("skill " .. L.TRADE_STEPS[done + 1]))) or "Not seen yet." }
    end
    out[#out + 1] = H("Other challenges (not tracked)")
    for _, o in ipairs(L.OTHER) do out[#out + 1] = { a = o[1], tip = o[2] } end
    out[#out + 1] = H("Rewards by total points")
    for _, r in ipairs(L.REWARDS) do out[#out + 1] = { a = r[2], b = r[1] .. " points" } end
    out[#out + 1] = wrap("The guide says the cap is 16 points to spend at launch. The system unlocks with your first point (level 25, or 150 skill in a non-gathering profession).")
    out[#out + 1] = wrap(L.SOURCE)
    return out
  end,
  camp = function()
    local out = { H("Campfires") }
    for _, t in ipairs(L.CAMP_TIERS) do out[#out + 1] = { a = t.name, b = t.slots .. " slots", tip = "Needs: " .. t.skill .. ". Wood: " .. t.wood .. " (plus Flint and Tinder)." } end
    out[#out + 1] = H("How it works")
    for _, r in ipairs(L.CAMP_RULES) do out[#out + 1] = { a = r, tip = r } end
    out[#out + 1] = H("Objects by profession (Tier 1)")
    for _, o in ipairs(L.CAMP_OBJECTS) do out[#out + 1] = { a = o[1] .. ": " .. o[2], tip = o[3] } end
    out[#out + 1] = wrap(L.SOURCE)
    return out
  end,
  camp2 = function()
    local W, out = ns.Data.FOREVERWORLD, {}
    if not (W and W.camp) then return { wrap("No Tier 2 and 3 data in this game.") } end
    for tier = 2, 3 do
      out[#out + 1] = H("Tier " .. tier .. " objects")
      if tier == 2 then out[#out + 1] = wrap("Skill numbers are from a client reference (build 70862). Not checked in game. Buffs on the same profession replace its Tier 1 piece.") end
      for _, o in ipairs(W.camp) do
        if o[2] == tier then
          local tip = { o[4] }
          if o[5] ~= "" then tip[#tip + 1] = "Benefit: " .. o[5] .. (o[6] ~= "" and (" (builds on " .. o[6] .. ")") or "") end
          local sk = {}
          if o[7] then sk[#sk + 1] = "learn at " .. o[7] end
          if o[8] then sk[#sk + 1] = "use at " .. o[8] end
          if o[9] then sk[#sk + 1] = "official Nov 6 hotfix: " .. o[9] end
          if #sk > 0 then tip[#tip + 1] = o[3] .. " skill: " .. table.concat(sk, ", ") end
          out[#out + 1] = { a = o[1], b = o[3], tip = table.concat(tip, "\n") }
        end
      end
    end
    out[#out + 1] = wrap("Not known yet: blueprint sellers, extra quest gates, exact buff times and radius.")
    return out
  end,
  spel = function()
    local W, out = ns.Data.FOREVERWORLD, {}
    if not (W and W.spelunker) then return { wrap("No Spelunker data in this game.") } end
    out[#out + 1] = wrap("One point for each group (3 points). Ticks come from your own achievement progress when the game shares it. Ragefire Chasm or Hall of Thanes counts as one: do either.")
    for _, g in ipairs(W.spelunker) do
      local prog = spelunkerProgress(g.ids)
      local done, unk = 0, 0
      if prog then for _, e in ipairs(g.list) do local p = prog[e[1]]; if p == "yes" then done = done + 1 elseif p ~= "no" then unk = unk + 1 end end end
      out[#out + 1] = { head = true, a = g.tier .. " Spelunker", b = prog and (done .. " / " .. #g.list) or "not readable" }
      for _, e in ipairs(g.list) do
        local p = prog and prog[e[1]]
        out[#out + 1] = { a = (prog and (p == "yes" and "[done] " or p == "no" and "[ ] " or "[?] ") or "- ") .. e[1] }
      end
    end
    return out
  end,
}
local win
rows.pick = function() return L.Pick and L.Pick.PickRows(L.Paint) or { { a = "Coming soon." } } end
rows.perks = function() return L.Pick and L.Pick.PerksRows(L.Paint) or { { a = "Coming soon." } } end
rows.start = function() return L.CampGuide and L.CampGuide.StartRows() or { { a = "Coming soon." } } end
rows.bag = function() return L.CampGuide and L.CampGuide.BagRows() or { { a = "Coming soon." } } end
rows.fire = function() return L.CampGuide and L.CampGuide.FireRows() or { { a = "Coming soon." } } end
rows.obj = function() return L.CampGuide and L.CampGuide.ObjRows(L.Paint) or { { a = "Coming soon." } } end
function L.PageRows() return rows.legacy() end
function L.Paint()
  if not win then return end
  local ok, list = pcall(rows[win.tab] or rows.legacy)
  if not ok then ns.Err("legacy window", list); list = { { a = "Mentor could not build this page. The error was saved (Dev tools)." } } end
  win:Set(list, 0)
end
function L.Open(tab)
  if not ns.Modules.IsOn("legacy") then return end
  if not win then
    win = ns.LineWin.New({ key = "legacy", title = "Camping and Legacy", w = 960, rows = 16, aw = 660, empty = "Nothing to show.",
      tabs = { { "legacy", "Legacy", "Interface\\Icons\\INV_Misc_Book_09" }, { "pick", "Pick", "Interface\\Icons\\INV_Misc_QuestionMark" }, { "perks", "Perks", "Interface\\Icons\\INV_Misc_Gem_01" }, { "start", "Start", "Interface\\Icons\\INV_Misc_Map_01" }, { "bag", "Bag", "Interface\\Icons\\INV_Misc_Bag_08" }, { "fire", "Fire", "Interface\\Icons\\Spell_Fire_Fire" }, { "obj", "Objects", "Interface\\Icons\\INV_Hammer_20" }, { "camp", "Rules", "Interface\\Icons\\INV_Misc_Note_01" }, { "camp2", "Tiers", "Interface\\Icons\\INV_Misc_Rune_01" }, { "spel", "Spelunker", "Interface\\Icons\\INV_Pick_02" } }, onTab = function(k) win.tab = k; L.Paint() end })
    win:HookScript("OnShow", L.Paint)
  end
  if tab then win.tab = tab end
  win:Show(); win:Raise(); L.Paint()
end
function L.Report()
  local extra = (L.Pick and ("\n" .. L.Pick.Report()) or "") .. (L.CampGuide and ("\n" .. L.CampGuide.Report()) or "")
  local cp, ct, tp, tt = L.Progress()
  local cls, trade = L.Seen()
  local W = ns.Data.FOREVERWORLD
  local n1, n2 = 0, 0; for _ in pairs(cls) do n1 = n1 + 1 end; for _ in pairs(trade) do n2 = n2 + 1 end
  return ("Forever guides check\nModule on: %s\nLegacy points seen: classes %d/%d, trades %d/%d (%d classes and %d crafts seen)\nCamp data: %s. Spelunker data: %s\nSpelunker progress readable: %s\nNot ported: the 4.6 Home-page version of these pages."):format(
    tostring(ns.Modules.IsOn("legacy")), cp, ct, tp, tt, n1, n2, tostring(W and W.camp and #W.camp or 0), tostring(W and W.spelunker and #W.spelunker or 0),
    tostring(W and W.spelunker and W.spelunker[1] and spelunkerProgress(W.spelunker[1].ids) ~= nil or false)) .. extra
end
function L.Preview()
  ns.Preview.Show("legacy", "Camping and Legacy preview", function(p)
    p:Box(0, 0, 330, 64, .09, .09, .12, .96); p:Text(8, 6, "Class levels (25, 45, 60 on each class)    7 / 27", 1, .82, .3, 316); p:Text(8, 24, "Tradeskills (150, 225, 300)    3 / 18", .9, .9, .9, 316); p:Text(8, 42, "Mage   2 / 3      Mining kit: Lodestone", .7, .85, 1, 316)
  end)
end

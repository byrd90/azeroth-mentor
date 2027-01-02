-- UI/StatTips: the tooltip of each number on Me > Equipment (Health, Mana, Strength ... Armor, Item level): what you have and where it comes from, what the stat does,
-- what it is worth to your class, and which worn items give it. Checked for Forever in 5.0.834.
local ns = AzerothMentor5NS
local A = ns.Api
local T = {}
ns.StatTips = T

local ABBR = { Strength = "STR", Agility = "AGI", Stamina = "STA", Intellect = "INT", Spirit = "SPI", Armor = "ARMOR" }
local IDX = { Strength = 1, Agility = 2, Stamina = 3, Intellect = 4, Spirit = 5 }
local SLOTNAME = { "Head", "Neck", "Shoulders", "Shirt", "Chest", "Waist", "Legs", "Feet", "Wrist", "Hands", "Ring", "Ring", "Trinket", "Trinket", "Back", "Main hand", "Off hand", "Ranged", "Tabard" }

local function classKey() local _, k = A.Safe(_G.UnitClass, "player"); return type(k) == "string" and k or "" end
local function level() return tonumber((A.Safe(_G.UnitLevel, "player"))) or 1 end
local function hasMana() local pt = tonumber((A.Safe(_G.UnitPowerType, "player"))) or 0; return pt == 0 end

local DESC = {
  Strength = function(k)
    local ap = (k == "WARRIOR" or k == "PALADIN" or k == "SHAMAN" or k == "DRUID") and 2 or 1
    return ("Melee attack power: %d per point%s. Also raises how much a shield blocks (1 per 20 points)."):format(ap, k == "DRUID" and " (Bear and Cat)" or "")
  end,
  Agility = function(k)
    local per = k == "HUNTER" and 53 or k == "ROGUE" and 29 or 20
    local ap = k == "HUNTER" and "Attack power: 1 per point, ranged 2. " or k == "ROGUE" and "Attack power: 1 per point. " or k == "DRUID" and "Attack power: 1 per point in Cat Form. " or "No melee attack power for your class. "
    return ap .. ("About %d points give 1%% crit. Also 2 armor per point, and dodge."):format(per)
  end,
  Stamina = function() return "Health: 10 per point (the first 20 points of your base stamina count 1 each)." end,
  Intellect = function(k)
    if hasMana() then
      local more = k == "SHAMAN" and " Enhancement: a talent turns it into attack power." or k == "PALADIN" and " Retribution: a talent turns part of it into spell damage." or k == "HUNTER" and " Marksmanship: a talent turns it into attack power." or k == "MAGE" and " Arcane wants it most: it feeds Arcane Blast." or ""
      return "Mana: 15 per point (the first 20 count 1). About 60 points give 1% spell crit. Healers want it most." .. more
    end
    return "Your class uses no mana, so intellect does almost nothing for you."
  end,
  Spirit = function() return "Health and mana regeneration while out of combat and during the five-second rule. Casters and healers value it most; melee classes barely." end,
  Armor = function() return "Cuts the physical damage you take. It matters most for tanks and for anyone who gets hit a lot." end,
}

-- items: { { slotName, itemName, amount } } for a stat key (STR, AGI ...), biggest first
local function sources(abbr)
  local out = {}
  local ok, G = pcall(function() return ns.Gear end)
  if not (ok and G and G.Read and _G.GetInventoryItemLink) then return out, false end
  local pending = false
  for slot = 1, 19 do
    local link = A.Safe(_G.GetInventoryItemLink, "player", slot)
    if type(link) == "string" then
      local st, info = G.Read(link)
      if st == nil and info == "pending" then pending = true end
      local v = st and tonumber(st[abbr])
      if v and v > 0 then
        local name = link:match("%[(.-)%]") or "item"
        out[#out + 1] = { SLOTNAME[slot] or "Slot", name, v }
      end
    end
  end
  table.sort(out, function(a, b) return a[3] > b[3] end)
  return out, pending
end
local function worth(abbr)
  local ok, w, class, goal = pcall(function() return ns.Gear and ns.Gear.Weights and ns.Gear.Weights() end)
  if not (ok and type(w) == "table") then return nil end
  local top = 0; for _, a in ipairs({ "STR", "AGI", "STA", "INT", "SPI" }) do top = math.max(top, tonumber(w[a]) or 0) end
  local mine = tonumber(w[abbr]) or 0
  local word = mine <= 0 and "none" or (top > 0 and mine / top >= .66) and "high" or (top > 0 and mine / top >= .33) and "medium" or "low"
  return word, goal
end

function T.Lines(name)
  local L, k, lv = {}, classKey(), level()
  local function add(text, r, g, b) L[#L + 1] = { text, r or .8, g or .85, b or .95 } end
  if IDX[name] then
    local base, eff, pos, neg = A.Safe(_G.UnitStat, "player", IDX[name])
    base, eff, pos, neg = tonumber(base), tonumber(eff), tonumber(pos) or 0, tonumber(neg) or 0
    if eff then
      add(("You have %d: %d base%s%s."):format(eff, base or eff, pos ~= 0 and (", +" .. pos .. " from gear and buffs") or "", neg ~= 0 and (", " .. neg .. " lost to debuffs") or ""), 1, 1, 1)
      if name == "Stamina" then add(("Worth about %d health right now."):format(math.max(0, eff - 20) * 10 + math.min(eff, 20))) end
      if name == "Intellect" and hasMana() then add(("Worth about %d mana right now."):format(math.max(0, eff - 20) * 15 + math.min(eff, 20))) end
      if name == "Agility" then add(("Gives you %d armor."):format(eff * 2)) end
    end
  elseif name == "Armor" then
    local _, ar = A.Safe(_G.UnitArmor, "player"); ar = tonumber(ar)
    if ar then
      local red = ar / (ar + 85 * lv + 400)
      add(("You have %d armor."):format(ar), 1, 1, 1)
      add(("That is about %.1f%% less physical damage from enemies of your level."):format(red * 100))
    end
  elseif name == "Health" then
    local hp = tonumber((A.Safe(_G.UnitHealthMax, "player")))
    if hp then add(("You have %d health."):format(hp), 1, 1, 1) end
    add("It comes from your level, your class and Stamina (10 per point). Healing and bandages refill it; Reinforce in the Legacy perks lowers what dying costs.")
    local _, eff = A.Safe(_G.UnitStat, "player", 3); eff = tonumber(eff)
    if eff then add(("About %d of it comes from Stamina."):format(math.max(0, eff - 20) * 10 + math.min(eff, 20))) end
  elseif name == "Mana" or name == "Rage" or name == "Energy" or name == "Power" then
    local pt = tonumber((A.Safe(_G.UnitPowerType, "player"))) or 0
    local pm = tonumber((A.Safe(_G.UnitPowerMax, "player", pt)))
    if pm then add(("You have %d %s at most."):format(pm, name:lower()), 1, 1, 1) end
    if pt == 0 then
      add("Mana pays for spells. It comes from your level and Intellect (15 per point). Spirit speeds its regeneration, and drinking refills it.")
      local _, eff = A.Safe(_G.UnitStat, "player", 4); eff = tonumber(eff)
      if eff then add(("About %d of it comes from Intellect."):format(math.max(0, eff - 20) * 15 + math.min(eff, 20))) end
    elseif pt == 1 then add("Rage is not raised by gear. You build it by hitting and being hit, and it fades out of combat.")
    elseif pt == 3 then add("Energy is always 100 and refills by itself; gear does not raise it.")
    end
  elseif name == "Item level" then
    local oa, eq = A.Safe(_G.GetAverageItemLevel); eq = tonumber(eq) or tonumber(oa)
    if eq then add(("Your worn items average item level %d."):format(math.floor(eq + .5)), 1, 1, 1) end
    add("A quick measure of your gear. It does not know your class or stats, so check the stat lines and enchants beside each slot as well.")
  end
  if DESC[name] then add(DESC[name](k)) end
  local abbr = ABBR[name]
  if abbr then
    local word, goal = worth(abbr)
    if word then
      local r, g, b = .8, .85, .95
      if word == "high" then r, g, b = .5, .9, .5 elseif word == "none" then r, g, b = 1, .5, .45 end
      add(("For your class%s: %s value."):format(goal and (" (" .. tostring(goal):lower() .. " goal)") or "", word), r, g, b)
    end
    local src, pending = sources(abbr)
    if #src > 0 then
      add("From your gear:", 1, .82, 0)
      for i = 1, math.min(#src, 5) do add(("  %s: %s +%d"):format(src[i][1], src[i][2], src[i][3]), .85, .9, .85) end
    elseif not pending then add("No worn item gives it directly.", .6, .6, .65) end
  end
  return L
end
function T.Show(owner, name)
  if not (GameTooltip and owner and name) then return end
  GameTooltip:SetOwner(owner, "ANCHOR_RIGHT"); GameTooltip:SetText(name, 1, .82, 0)
  local ok, lines = pcall(T.Lines, name)
  if ok then for _, l in ipairs(lines) do GameTooltip:AddLine(l[1], l[2], l[3], l[4], true) end else GameTooltip:AddLine("No details yet.", .6, .6, .65) end
  GameTooltip:Show()
end
function T.Report()
  local t = { "Stat tooltips:" }
  for _, n in ipairs({ "Health", "Mana", "Strength", "Agility", "Stamina", "Intellect", "Spirit", "Armor", "Item level" }) do
    local ok, lines = pcall(T.Lines, n); t[#t + 1] = n .. ": " .. (ok and (#lines .. " lines") or ("ERROR " .. tostring(lines)))
  end
  return table.concat(t, "\n")
end
ns.Mark("UI/StatTips")

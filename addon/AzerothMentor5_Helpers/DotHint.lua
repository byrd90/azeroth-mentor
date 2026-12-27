-- Dot next (ported from the 4.6 DotHint): while you fight several mobs, a small panel lists which of them are missing YOUR damage-over-time spells
-- (Corruption and Curse of Agony for a warlock, Shadow Word: Pain for a priest, Serpent Sting for a hunter), so you know which one to switch to next.
-- It only reads the mobs' debuffs and never targets for you. It checks only while you are in combat, about twice a second.
-- Where the game hides a mob's debuffs it says so; for your own target it also trusts your own cast timers.
local ns = AzerothMentor5NS
local D = {}
ns.DotHint = D
local S, A = ns.Settings, ns.Api
local function get(k) return S.Get("dothint", k) end
local function db() AzerothMentor5DB.m = AzerothMentor5DB.m or {}; local d = AzerothMentor5DB.m.dothint or {}; AzerothMentor5DB.m.dothint = d; return d end
D.DOTS = { WARLOCK = { "Corruption", "Curse of Agony" }, PRIEST = { "Shadow Word: Pain" }, HUNTER = { "Serpent Sting" }, DRUID = { "Moonfire", "Insect Swarm" } }
local CAT, NONE = { "Rake" }, {}
local SHORT = { ["Curse of Agony"] = "Agony", ["Shadow Word: Pain"] = "Pain", ["Serpent Sting"] = "Sting", ["Insect Swarm"] = "Swarm" }
local ALT = { ["Curse of Agony"] = { "Bane of Agony" } }
local DUR = { ["Corruption"] = 18, ["Curse of Agony"] = 24, ["Bane of Agony"] = 24, ["Shadow Word: Pain"] = 18, ["Serpent Sting"] = 15, ["Moonfire"] = 12, ["Insect Swarm"] = 12, ["Rake"] = 9 }
local function classTok() local _, t = A.Safe(_G.UnitClass, "player"); return type(t) == "string" and t or nil end
function D.Spells()
  local c = classTok()
  if c == "DRUID" then      -- 5.0.749: by form. A bear and a healer have better things to do than keep dots up
    local p = A.Num((A.Safe(_G.UnitPowerType, "player"))); if p == 3 then return CAT end
    if p == 1 or A.Safe(_G.UnitGroupRolesAssigned, "player") == "HEALER" then return NONE end
  end
  return D.DOTS[c] or NONE
end
function D.Applies() return D.DOTS[classTok()] ~= nil end
local function known1(name) local C = _G.C_Spell; local i = C and C.GetSpellInfo and A.Safe(C.GetSpellInfo, name); return type(i) == "table" and i.spellID and A.SpellKnown(i.spellID) or false end
local function known(spell) if known1(spell) then return true end for _, a in ipairs(ALT[spell] or {}) do if known1(a) then return true end end return false end
local casts = {}
local function onCast(_, unit, _, id)
  if type(id) ~= "number" or A.IsSecret(id) then return end
  local nm = A.SpellName(id); if not (nm and DUR[nm]) then return end
  local g = A.Safe(_G.UnitGUID, "target"); casts[nm] = { t = A.Now(), guid = (type(g) == "string" and not A.IsSecret(g)) and g or nil }
end
local function castRecently(unit, spell)
  if not A.Yes(_G.UnitIsUnit, unit, "target") then return false end
  local g = A.Safe(_G.UnitGUID, "target"); if type(g) ~= "string" or A.IsSecret(g) then return false end
  for _, nm in ipairs({ spell, unpack(ALT[spell] or {}) }) do
    local c = casts[nm]; if c and c.guid == g and DUR[nm] and A.Now() - c.t < DUR[nm] then return true end
  end
  return false
end
local function plain(n) return (tostring(n):gsub("%s*%(Rank %d+%)", ""):gsub("^%s+", ""):gsub("%s+$", "")):lower() end
local function ownSource(src) return src == nil or src == "player" or src == "pet" or src == "vehicle" end
local function mineAura(unit, spell)
  local want = plain(spell)
  local C = _G.C_UnitAuras
  if C and C.GetAuraDataBySpellName then
    local ok, d = pcall(C.GetAuraDataBySpellName, unit, spell, "HARMFUL|PLAYER")
    if ok and type(d) == "table" and not A.IsSecret(d) then return true end
  end
  if _G.AuraUtil and AuraUtil.FindAuraByName then
    local ok, r = pcall(AuraUtil.FindAuraByName, spell, unit, "HARMFUL|PLAYER")
    if ok and not A.IsSecret(r) and r ~= nil then return true end
  end
  if C and C.GetAuraDataByIndex then
    for i = 1, 60 do
      local ok, d = pcall(C.GetAuraDataByIndex, unit, i, "HARMFUL")
      if not ok then return nil end
      if d == nil then return false end
      if type(d) ~= "table" or A.IsSecret(d.name) then return nil end
      if plain(d.name) == want and ownSource(d.sourceUnit) then return true end
    end
    return false
  end
  if _G.UnitAura or _G.UnitDebuff then
    local f = _G.UnitDebuff or _G.UnitAura
    for i = 1, 60 do
      local ok, name, _, _, _, _, _, src = pcall(f, unit, i, (f == _G.UnitAura) and "HARMFUL" or nil)
      if not ok then return nil end
      if name == nil then return false end
      if A.IsSecret(name) then return nil end
      if plain(name) == want and ownSource(src) then return true end
    end
    return false
  end
  return nil
end
local function mine(unit, spell)
  local has = mineAura(unit, spell)
  for _, a in ipairs(ALT[spell] or {}) do if has ~= true then local h2 = mineAura(unit, a); if h2 == true then has = true elseif has == nil and h2 == false then has = nil end end end
  if has ~= true and castRecently(unit, spell) then return true end
  return has
end
local function plates()
  local out, P = {}, _G.C_NamePlate
  local list = P and P.GetNamePlates and A.Safe(P.GetNamePlates)
  if type(list) ~= "table" then return out end
  for i = 1, 60 do local p = list[i]; if type(p) ~= "table" then break end local u = p.namePlateUnitToken or (p.UnitFrame and p.UnitFrame.unit); if type(u) == "string" then out[#out + 1] = u end end
  return out
end
local function lowHealth(u)
  if not get("skipLow") then return false end
  local h, m = A.Num(A.Safe(_G.UnitHealth, u)), A.Num(A.Safe(_G.UnitHealthMax, u))
  return h ~= nil and m ~= nil and m > 0 and h / m < 0.25
end
function D.Scan()
  local spells = D.Spells(); local out, blind = {}, false
  if #spells == 0 then return out, false end
  for _, u in ipairs(plates()) do
    if A.Yes(_G.UnitCanAttack, "player", u) and not A.Yes(_G.UnitIsDead, u) and A.Yes(_G.UnitAffectingCombat, u) and not lowHealth(u) then
      local miss, unknown = {}, false
      for _, s in ipairs(spells) do if known(s) then local has = mine(u, s); if has == nil then unknown = true elseif not has then miss[#miss + 1] = s end end end
      if unknown then blind = true end
      if #miss > 0 then
        local nm = A.Safe(_G.UnitName, u); nm = (type(nm) == "string" and not A.IsSecret(nm)) and nm or "Mob"
        out[#out + 1] = { name = nm, miss = miss, target = A.Yes(_G.UnitIsUnit, u, "target") }
      end
    end
  end
  table.sort(out, function(a, b) if #a.miss ~= #b.miss then return #a.miss > #b.miss end return a.name < b.name end)
  return out, blind
end
local panel
local function ensure()
  if panel then return panel end
  local W = ns.Window
  local f = W.New({ key = "dothint", title = "Dot next", w = 250, h = 70 })
  f.fs = W.text(f.body, "GameFontHighlightSmall", "text"); f.fs:SetPoint("TOPLEFT", 0, 0); f.fs:SetWidth(232); f.fs:SetJustifyH("LEFT"); f.fs:SetWordWrap(true)
  panel = f; return f
end
local function show(text)
  local f = ensure(); f.fs:SetText(text); f.fullH = 44 + math.ceil(f.fs:GetStringHeight() or 14); f:Apply(); f:Show()
end
function D.Update()
  if not (ns.Modules.IsOn("dothint") and D.Applies()) or not A.Yes(_G.UnitAffectingCombat, "player") then if panel then panel:Hide() end return end
  local list, blind = D.Scan()
  if #list == 0 then if panel then panel:Hide() end return end
  local L = {}
  for i, e in ipairs(list) do
    if i > 4 then L[#L + 1] = ("|cffa8adb8+ %d more|r"):format(#list - 4); break end
    local names = {}; for _, s in ipairs(e.miss) do names[#names + 1] = SHORT[s] or s end
    L[#L + 1] = ("%s%s|r  |cffff8866needs %s|r"):format(e.target and "|cffa8adb8" or "|cffffffff", e.name .. (e.target and " (target)" or ""), table.concat(names, ", "))
  end
  if blind then L[#L + 1] = "|cffa8adb8The game hides some debuffs here.|r" end
  show(table.concat(L, "\n"))
end
function D.Sample()
  show("|cffffffffSample Mob|r  |cffff8866needs Corruption, Agony|r\n|cffa8adb8Sample Mob 2 (target)|r  |cffff8866needs Agony|r\n|cffa8adb8Drag the header to move it.|r")
  ns.Sched.After(12, function() if panel and not A.Yes(_G.UnitAffectingCombat, "player") then panel:Hide() end end)
end
local on = false
function D.Apply()
  local want = ns.Modules.IsOn("dothint") and D.Applies() and get("on") == true
  if want and not on then
    on = true
    ns.Ev.On("PLAYER_REGEN_DISABLED", "dothint", function() ns.Sched.Every("dothint", .6, D.Update) end)
    ns.Ev.On("PLAYER_REGEN_ENABLED", "dothint", function() ns.Sched.Stop("dothint"); if panel then panel:Hide() end end)
    ns.Ev.OnUnit("UNIT_SPELLCAST_SUCCEEDED", "player", "dothint", onCast)
  elseif not want and on then
    on = false; ns.Sched.Stop("dothint"); ns.Ev.Off("PLAYER_REGEN_DISABLED", "dothint"); ns.Ev.Off("PLAYER_REGEN_ENABLED", "dothint"); ns.Ev.Off("UNIT_SPELLCAST_SUCCEEDED", "dothint")
    if panel then panel:Hide() end
  end
end
function D.OnLogin() D.Apply(); if ns.Dies then ns.Dies.Apply() end end
-- what the game shows on a unit's debuffs, by every method (for the Dot next check: shows the real names and who cast them)
local function debuffNames(unit)
  local out = {}
  local C = _G.C_UnitAuras
  if C and C.GetAuraDataByIndex then
    for i = 1, 40 do local ok, d = pcall(C.GetAuraDataByIndex, unit, i, "HARMFUL"); if not ok or type(d) ~= "table" then break end out[#out + 1] = (A.IsSecret(d.name) and "?" or tostring(d.name)) .. "<" .. tostring(A.IsSecret(d.sourceUnit) and "?" or d.sourceUnit) .. ">" end
  else
    local f = _G.UnitDebuff or _G.UnitAura
    if f then for i = 1, 40 do local ok, name, _, _, _, _, _, src = pcall(f, unit, i, (f == _G.UnitAura) and "HARMFUL" or nil); if not ok or name == nil then break end out[#out + 1] = tostring(A.IsSecret(name) and "?" or name) .. "<" .. tostring(src) .. ">" end end
  end
  return #out > 0 and table.concat(out, ", ") or "none readable"
end
function D.Status()
  local sp = D.Spells(); local pl = plates()
  local L = { ("dot next: class %s, dots %s, switched on %s, listening %s, nameplates %d"):format(classTok() or "?", #sp > 0 and table.concat(sp, ", ") or "none for this class", tostring(get("on") == true), tostring(on), #pl) }
  for _, u in ipairs(pl) do
    local nm = A.Safe(_G.UnitName, u); local parts = {}
    for _, s in ipairs(sp) do local h = mine(u, s); parts[#parts + 1] = s .. "=" .. (h == nil and "?" or tostring(h)) end
    L[#L + 1] = ("  %s: attackable=%s  %s"):format((type(nm) == "string" and not A.IsSecret(nm)) and nm or "?", tostring(A.Safe(_G.UnitCanAttack, "player", u)), table.concat(parts, " "))
  end
  if ns.Dies then L[#L + 1] = ns.Dies.Report() end
  L[#L + 1] = "target debuffs: " .. debuffNames("target")
  return table.concat(L, "\n")
end
function D.Preview()
  ns.Preview.Show("dothint", "Dot next preview", function(p)
    p:Box(0, 0, 230, 66, .05, .06, .08, .9)
    p:Text(6, 4, "Mentor: dot next", 1, .82, 0)
    p:Text(6, 22, "Sample Mob  needs Corruption, Agony", 1, 1, 1); p:Text(6, 40, "Sample Mob 2 (target)  needs Agony", .66, .68, .72)
  end)
end
S.Define("dothint", {
  { key = "on", default = true, kind = "check", class = { WARLOCK = true, PRIEST = true, HUNTER = true, DRUID = true }, label = "Panel", tip = "Show which mobs are missing my damage-over-time spells. On by default, as in 4.6. While you fight, a small panel lists mobs that lack your Corruption, Agony, Pain, Sting, Moonfire, Swarm or Rake. It never targets for you and checks only in combat.", tab = "Panel", preview = true },
  { key = "skipLow", default = true, kind = "check", class = { WARLOCK = true, PRIEST = true, HUNTER = true, DRUID = true }, label = "Skip dying mobs", tip = "Skip mobs below 25% health. A dot on a mob that dies in a few seconds wastes mana.", tab = "Panel" },
  { key = "dies", default = true, kind = "check", class = { WARLOCK = true, PRIEST = true, HUNTER = true, DRUID = true, MAGE = true, ROGUE = true, SHAMAN = true, WARRIOR = true }, label = "Dies", tip = "A green tick on every mob that your damage-over-time spells will kill by themselves, so you can move on. Heals on the mob are not counted.", tab = "Dies" },
  { key = "dieSkull", default = true, kind = "check", class = { WARLOCK = true, PRIEST = true, HUNTER = true, DRUID = true, MAGE = true, ROGUE = true, SHAMAN = true, WARRIOR = true }, label = "Icon", tip = "The tick itself. Off: only the line on the health bar.", tab = "Dies" },
  { key = "dieBand", default = true, kind = "check", class = { WARLOCK = true, PRIEST = true, HUNTER = true, DRUID = true, MAGE = true, ROGUE = true, SHAMAN = true, WARRIOR = true }, label = "Line", tip = "A thin line on the health bar at the damage still to come. When the health is below the line, the mob dies.", tab = "Dies" },
  { key = "dieText", default = true, kind = "check", class = { WARLOCK = true, PRIEST = true, HUNTER = true, DRUID = true, MAGE = true, ROGUE = true, SHAMAN = true, WARRIOR = true }, label = "Number", tip = "The damage still to come, as a number.", tab = "Dies" },
  { key = "diePlates", default = true, kind = "check", class = { WARLOCK = true, PRIEST = true, HUNTER = true, DRUID = true, MAGE = true, ROGUE = true, SHAMAN = true, WARRIOR = true }, label = "Nameplates", tip = "Mark mobs on their nameplates.", tab = "Dies" },
  { key = "dieFrame", default = true, kind = "check", class = { WARLOCK = true, PRIEST = true, HUNTER = true, DRUID = true, MAGE = true, ROGUE = true, SHAMAN = true, WARRIOR = true }, label = "Target", tip = "Mark your target's frame too.", tab = "Dies" },
  { key = "dieIcon", default = "done", kind = "choice", class = { WARLOCK = true, PRIEST = true, HUNTER = true, DRUID = true, MAGE = true, ROGUE = true, SHAMAN = true, WARRIOR = true }, label = "Picture", choices = { { "done", "Tick" }, { "cross", "Cross" }, { "coin", "Coin" } }, tip = "Which picture marks a mob that will die.", tab = "Dies" },
  { key = "dieSide", default = "left", kind = "choice", class = { WARLOCK = true, PRIEST = true, HUNTER = true, DRUID = true, MAGE = true, ROGUE = true, SHAMAN = true, WARRIOR = true }, label = "Place", choices = { { "left", "Left" }, { "right", "Right" }, { "top", "Top" } }, tip = "Where the tick sits beside the health bar.", tab = "Dies" },
  { key = "dieSize", default = 22, kind = "slider", min = 12, max = 48, step = 1, class = { WARLOCK = true, PRIEST = true, HUNTER = true, DRUID = true, MAGE = true, ROGUE = true, SHAMAN = true, WARRIOR = true }, label = "Size", tip = "How big the tick is.", tab = "Dies" },
  { key = "locked", default = false, kind = "check", class = { WARLOCK = true, PRIEST = true, HUNTER = true, DRUID = true }, label = "Lock its place", tip = "Stops dragging.", tab = "Panel" },
})
S.OnChange("dothint", "dothint", function() D.Apply(); if ns.Dies then ns.Dies.Apply() end end)
ns.Mark("Helpers/DotHint")

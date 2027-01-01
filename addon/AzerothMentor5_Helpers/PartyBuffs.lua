-- Party buffs card: lists buffs your group members are missing (Well-Rested from the sleeping bag, Well Fed, and the class group buffs
-- when a class that casts them is in the group). Click a line and it asks in party chat. Auras are only read out of combat, on events
-- (nothing runs while you are alone or in a fight).
local ns = AzerothMentor5NS
local P = {}
ns.PartyBuffs = P
local S, A = ns.Settings, ns.Api
local function get(k) return S.Get("partybuffs", k) end
-- key, label, icon, aura name parts (lower case), source: "any" = shown when someone in the group has it, or a class that casts it; skip = classes that cannot use it
local LIST = {
  { key = "rested", label = "Well-Rested", icon = "Interface\\Icons\\INV_Misc_Bag_10", names = { "well-rested", "cozy sleeping bag", "sleeping bag" }, src = "any", ask = "%s, you are missing the Well-Rested (sleeping bag) buff.", askAll = "Missing Well-Rested (sleeping bag): %s." },
  { key = "fed", label = "Well Fed", icon = "Interface\\Icons\\INV_Misc_Food_15", names = { "well fed" }, src = "any", ask = "%s, you are missing the Well Fed buff.", askAll = "Missing Well Fed: %s." },
  { key = "fort", label = "Fortitude", icon = "Interface\\Icons\\Spell_Holy_WordFortitude", names = { "fortitude" }, src = "PRIEST", spell = "Power Word: Fortitude", item = "Scroll of Stamina", ask = "%s, you are missing Fortitude.", askAll = "Missing Fortitude: %s. Priest, could you?" },
  { key = "mark", label = "Mark of the Wild", icon = "Interface\\Icons\\Spell_Nature_Regeneration", names = { "mark of the wild", "gift of the wild" }, src = "DRUID", spell = "Mark of the Wild", ask = "%s, you are missing Mark of the Wild.", askAll = "Missing Mark of the Wild: %s. Druid, could you?" },
  { key = "thorns", label = "Thorns", icon = "Interface\\Icons\\Spell_Nature_Thorns", names = { "thorns" }, src = "DRUID", tank = true, spell = "Thorns", ask = "%s, you are missing Thorns.", askAll = "Missing Thorns: %s. Druid, could you?" },      -- 5.0.749: only the tank needs it
  { key = "int", label = "Arcane Intellect", icon = "Interface\\Icons\\Spell_Holy_MagicalSentry", names = { "arcane intellect", "arcane brilliance" }, src = "MAGE", skip = { WARRIOR = true, ROGUE = true }, spell = "Arcane Intellect", item = "Scroll of Intellect", ask = "%s, you are missing Arcane Intellect.", askAll = "Missing Arcane Intellect: %s. Mage, could you?" },
  { key = "soul", label = "Soulstone", icon = "Interface\\Icons\\Spell_Shadow_SoulGem", names = { "soulstone" }, src = "WARLOCK", once = true, items = { "Major Soulstone", "Greater Soulstone", "Soulstone", "Lesser Soulstone", "Minor Soulstone" }, ask = "Nobody has a soulstone on them yet.", askAll = "Nobody has a soulstone on them yet." },
  { key = "bless", label = "Blessing", icon = "Interface\\Icons\\Spell_Holy_GreaterBlessingofKings", names = { "blessing of", "greater blessing" }, src = "PALADIN", spell = "Blessing of Might", ask = "%s, you are missing a Blessing.", askAll = "Missing a Blessing: %s. Paladin, could you?" },
}
local LT = {}
for _, b in ipairs(LIST) do LT[#LT + 1] = { key = b.key, label = b.label } end
local function units()
  local u = { "player" }
  if A.Yes(_G.IsInRaid) then for i = 1, A.Num(A.Safe(_G.GetNumGroupMembers)) or 0 do u[#u + 1] = "raid" .. i end
  else for i = 1, 4 do u[#u + 1] = "party" .. i end end
  return u
end
-- the lower-case names of a unit's helpful auras, or nil when they cannot be read
local function auraNames(unit)
  local C = _G.C_UnitAuras; local get1 = C and C.GetAuraDataByIndex
  if not get1 then return nil end
  local out = {}
  for i = 1, 40 do
    local ok, d = pcall(get1, unit, i, "HELPFUL")
    if not ok then return nil end
    if type(d) ~= "table" then break end
    local nm = d.name
    if type(nm) == "string" and not A.IsSecret(nm) then out[#out + 1] = nm:lower() end
  end
  return out
end
local function has(list, parts) for _, n in ipairs(list) do for _, p in ipairs(parts) do if n:find(p, 1, true) then return true end end end return false end
local function say(msg)
  local ch = (A.Yes(_G.IsInRaid) and "RAID") or ((not A.Yes(_G.IsInGroup, 1) and A.Yes(_G.IsInGroup, 2)) and "INSTANCE_CHAT") or "PARTY"
  local fn = (_G.C_ChatInfo and _G.C_ChatInfo.SendChatMessage) or ns.Api.Old.SendChatMessage
  if fn then local ok, e = pcall(fn, "[Azeroth Mentor] " .. msg, ch); if not ok then ns.Err("partybuffs say", e) end end
end
-- who is missing what: { {b = def, who = {names}} }
function P.Scan()
  local res = {}
  if not A.Yes(_G.IsInGroup) or A.InCombat() then return res end
  local people = {}
  for _, u in ipairs(units()) do
    if A.Yes(_G.UnitExists, u) and A.Yes(_G.UnitIsConnected, u) and not A.Yes(_G.UnitIsDeadOrGhost, u) and (u == "player" or A.Safe(_G.UnitIsVisible, u) ~= false) then
      local au = auraNames(u)
      if au then local _, cl = A.Safe(_G.UnitClass, u); local role = A.Str(A.Safe(_G.UnitGroupRolesAssigned, u)); people[#people + 1] = { name = A.Str(A.Safe(_G.UnitName, u)) or "?", class = cl, aura = au, unit = u, tank = role == "TANK" or ((role == nil or role == "NONE") and cl == "WARRIOR") } end
    end
  end
  for _, b in ipairs(LIST) do
    if get("b_" .. b.key) ~= false then
      local anyHas, caster, cnames = false, false, {}
      for _, p in ipairs(people) do if has(p.aura, b.names) then anyHas = true end if b.src == p.class then caster = true; cnames[#cnames + 1] = (p.unit == "player") and "You" or p.name end end
      if (b.src == "any" and anyHas) or caster then
        local who, units2 = {}, {}
        if b.once then
          if not anyHas then res[#res + 1] = { b = b, who = { "nobody" }, units = {}, casters = cnames } end
        else
        local hv = {}
        for _, p in ipairs(people) do if not (b.skip and b.skip[p.class]) and (p.tank or not b.tank) and p.name ~= "?" then if has(p.aura, b.names) then hv[#hv + 1] = p.name else who[#who + 1] = p.name; units2[#units2 + 1] = p.unit end end end
        if #who > 0 then res[#res + 1] = { b = b, who = who, units = units2, have = hv, casters = cnames } end
        end
      end
    end
  end
  return res
end
local CLASSNAME = { PRIEST = "Priest", DRUID = "Druid", MAGE = "Mage", WARLOCK = "Warlock", PALADIN = "Paladin" }
local function rows(res)
  local r = {}
  for _, e in ipairs(res) do
    local names = table.concat(e.who, ", ")      -- 5.0.529: every name, not just the first four
    local hv = e.have and #e.have > 0 and ("Has it: " .. table.concat(e.have, ", ") .. ".") or nil
    local b, who = e.b, e.who
    if b.src == "any" then      -- 5.0.495: food and the sleeping bag cannot be cast by anyone in the group, so these lines only inform and never ask in chat
      r[#r + 1] = { type = b.key, icon = b.icon, text = "|cffc8c8c8" .. b.label .. " missing:|r " .. names,
        tip = { b.label .. " missing", "Group members without this buff: " .. table.concat(who, ", ") .. ".", "Nobody in the group can cast it, so there is nothing to ask for.", hv } }
    else
      local by = (e.casters and #e.casters > 0) and (" |cffa0c0ff(" .. (CLASSNAME[b.src] or b.src) .. ": " .. table.concat(e.casters, ", ") .. ")|r") or ""      -- 5.0.550: who in the group can cast it
      r[#r + 1] = { type = b.key, icon = b.icon, text = "|cffffd060" .. b.label .. " missing:|r " .. names .. by,
        click = function() if #who == 1 then say(b.ask:format(who[1])) else say(b.askAll:format(table.concat(who, ", "))) end end, clickTip = "Click: ask in party chat.",
        tip = { b.label .. " missing", "Group members without this buff: " .. table.concat(who, ", ") .. ".", (e.casters and #e.casters > 0) and ("Can cast it: " .. table.concat(e.casters, ", ") .. ".") or "Nobody in the group has the class that casts it.", "Click to ask them in party chat.", hv } }
    end
  end
  return r
end
-- 5.0.496: the card's button applies the next buff you can: cast the spell you know on the first member who lacks it (in range), or use a scroll from your bags on yourself
local function knownSpell(name)
  local C = _G.C_Spell; local i = C and C.GetSpellInfo and A.Safe(C.GetSpellInfo, name)
  local id = type(i) == "table" and i.spellID or (ns.Api.Old.GetSpellInfo and select(7, A.Safe(ns.Api.Old.GetSpellInfo, name)))
  return type(id) == "number" and A.SpellKnown(id) == true
end
local function haveItem(name) local n = ns.Api.Old.GetItemCount and A.Safe(ns.Api.Old.GetItemCount, name); return type(n) == "number" and n > 0 end
function P.NextCast(res)
  if get("apply") == false then return nil end
  for _, e in ipairs(res) do
    local b = e.b
    if b.src ~= "any" then
      if b.spell and knownSpell(b.spell) then
        for i, u in ipairs(e.units or {}) do
          local near = A.Safe(_G.UnitInRange, u); if A.IsSecret(near) or near ~= false then return { label = "Cast " .. b.label .. " on " .. e.who[i], spell = b.spell, unit = u } end
        end
      end
      if b.item and haveItem(b.item) then
        for i, u in ipairs(e.units or {}) do if u == "player" then return { label = "Use " .. b.item, item = b.item } end end
      end
    end
  end
  return nil
end
-- 5.0.502: target a friendly player and the card lists what you can cast or use on them that they lack (a soulstone only if nobody in the group already has one)
local function findItem(b)
  if b.item and haveItem(b.item) then return b.item end
  for _, n in ipairs(b.items or {}) do if haveItem(n) then return n end end
end
function P.TargetMissing()
  if A.InCombat() or not A.Yes(_G.UnitExists, "target") or not A.Yes(_G.UnitIsPlayer, "target") or not A.Yes(_G.UnitIsFriend, "player", "target") or A.Yes(_G.UnitIsDeadOrGhost, "target") then return nil end
  local au = auraNames("target"); if not au then return nil end
  local _, cl = A.Safe(_G.UnitClass, "target")
  local groupHas
  local out = {}
  for _, b in ipairs(LIST) do
    if b.src ~= "any" and get("b_" .. b.key) ~= false and not (b.skip and b.skip[cl]) and not has(au, b.names) then
      local how
      if b.spell and knownSpell(b.spell) then how = { label = "Cast " .. b.label, spell = b.spell, unit = "target" }
      else local it = findItem(b); if it then how = { label = "Use " .. it, item = it, unit = "target" } end end
      if how and b.once then
        if groupHas == nil then groupHas = false; for _, u in ipairs(units()) do local a2 = A.Yes(_G.UnitExists, u) and auraNames(u); if a2 and has(a2, b.names) then groupHas = true end end end
        if groupHas then how = nil end
      end
      if how then out[#out + 1] = { b = b, how = how } end
    end
  end
  return out, A.Str(A.Safe(_G.UnitName, "target")) or "target"
end
local function updateTarget()
  if not ns.Modules.IsOn("partybuffs") or get("on") == false or get("target") == false then ns.Dock.Hide("partytarget"); return end
  local out, name = P.TargetMissing()
  if not out or #out == 0 then ns.Dock.Hide("partytarget"); return end
  local r = {}
  for _, e in ipairs(out) do r[#r + 1] = { type = e.b.key, icon = e.b.icon, text = "|cffffd060" .. e.b.label .. "|r " .. e.how.label:lower():gsub("^%a", string.upper), tip = { e.b.label .. " missing on " .. name, "You can apply it: " .. e.how.label .. ".", "Use the button under the card." } } end
  ns.Dock.Show("partytarget", { cast = out[1].how, title = name, icon = out[1].b.icon, w = 240, rows = r, lineTypes = LT, fit = true, tip = "What you can cast or use on your target that they do not have. Right-click to snooze." })
end
local function active() return ns.Modules.IsOn("partybuffs") and get("on") ~= false end
local function update()
  if not active() then ns.Dock.Hide("partybuffs"); return end
  local res = P.Scan()
  if #res == 0 then ns.Dock.Hide("partybuffs"); return end
  local cast = P.NextCast(res)
  ns.Dock.Show("partybuffs", { cast = cast, title = "Party buffs", icon = "Interface\\Icons\\Spell_Holy_PrayerOfFortitude", w = 270, rows = rows(res), lineTypes = LT, fit = true,
    tip = "Buffs your group members are missing. Click a line to ask for it in party chat. Right-click to snooze." })
end
function P.Apply()
  if active() then
    local f = function() ns.Ev.Coalesce("partybuffs", 1, update) end
    ns.Ev.On("UNIT_AURA", "partybuffs", function(_, unit) if type(unit) == "string" and (unit:find("^party") or unit:find("^raid") or unit == "player") then f() end end)
    ns.Ev.On("GROUP_ROSTER_UPDATE", "partybuffs", f); ns.Ev.On("PLAYER_REGEN_ENABLED", "partybuffs", f); ns.Ev.On("PLAYER_ENTERING_WORLD", "partybuffs", f)
    f()
    local g = function() ns.Ev.Coalesce("partytarget", 0.3, updateTarget) end
    ns.Ev.On("PLAYER_TARGET_CHANGED", "partytarget", g); ns.Ev.On("PLAYER_REGEN_ENABLED", "partytarget", g)
    ns.Ev.On("UNIT_AURA", "partytarget", function(_, unit) if unit == "target" then g() end end)
    g()
  else ns.Ev.Off("PLAYER_TARGET_CHANGED", "partytarget"); ns.Ev.Off("PLAYER_REGEN_ENABLED", "partytarget"); ns.Ev.Off("UNIT_AURA", "partytarget"); ns.Dock.Hide("partytarget")
    ns.Ev.Off("UNIT_AURA", "partybuffs"); ns.Ev.Off("GROUP_ROSTER_UPDATE", "partybuffs"); ns.Ev.Off("PLAYER_REGEN_ENABLED", "partybuffs"); ns.Ev.Off("PLAYER_ENTERING_WORLD", "partybuffs"); ns.Dock.Hide("partybuffs") end
end
function P.OnLogin() S.OnChange("partybuffs", "partybuffs", function() P.Apply() end); P.Apply() end
function P.Sample()
  ns.Dock.Show("partybuffs", { title = "Party buffs (sample)", icon = "Interface\\Icons\\Spell_Holy_PrayerOfFortitude", w = 270, lineTypes = LT, fit = true,
    rows = rows({ { b = LIST[1], who = { "Tam" } }, { b = LIST[3], who = { "Tam", "Rook" }, casters = { "Mira" } } }), tip = "A sample of the card." })
end
function P.Report()
  local L = { ("Party buffs check: module %s, switch %s, in group %s, in combat %s"):format(tostring(ns.Modules.IsOn("partybuffs")), tostring(get("on") ~= false), tostring(A.Yes(_G.IsInGroup)), tostring(A.InCombat())) }
  for _, u in ipairs(units()) do
    if A.Yes(_G.UnitExists, u) then
      local au = auraNames(u)
      L[#L + 1] = ("  %s (%s): %s"):format(tostring(A.Str(A.Safe(_G.UnitName, u))), u, au and (#au .. " buffs: " .. table.concat(au, ", ")) or "buffs not readable")
    end
  end
  if P.Quick then L[#L + 1] = P.Quick.Status() end
  local res = P.Scan(); L[#L + 1] = "Missing now: " .. (#res == 0 and "nothing" or "")
  for _, e in ipairs(res) do L[#L + 1] = "  " .. e.b.label .. ": " .. table.concat(e.who, ", ") end
  return table.concat(L, "\n")
end
function P.Preview()
  ns.Preview.Show("partybuffs", "Party buffs preview", function(p)
    p:Box(0, 0, 270, 62, .05, .06, .08, .9)
    p:Text(8, 8, "Well-Rested: Tam", 1, .82, .38, 250); p:Text(8, 30, "Fortitude: Tam, Rook", 1, .82, .38, 250)
  end)
end
-- ---------- 5.0.806: Buff, a button and a key for buffing the people you meet ----------
-- Point at a friendly player (or target one) and the button shows the first buff you can cast that they lack. Click it, or press your Buff key with the mouse still on them, and it is
-- cast on them; the button then moves to the next one they lack. One press, one cast, by you (a secure button). It is worked out only when your mouse or target lands on a player,
-- never in a fight. A PvP-flagged player is skipped while you are not flagged (buffing them would flag you), unless you allow it.
local QB = {}; P.Quick = QB
local qb, qs = nil, {}
local MANA = { PRIEST = true, MAGE = true, WARLOCK = true, DRUID = true, SHAMAN = true, PALADIN = true, HUNTER = true }
local function qdb() AzerothMentor5DB.m = AzerothMentor5DB.m or {}; local d = AzerothMentor5DB.m.partybuffs or {}; AzerothMentor5DB.m.partybuffs = d; return d end
-- the buffs I can cast: { { b = def, spell = name } }
function QB.Mine()
  local out = {}
  for _, b in ipairs(LIST) do if b.spell and get("b_" .. b.key) ~= false and knownSpell(b.spell) then out[#out + 1] = { b = b, spell = b.spell } end end
  return out
end
local function validUnit(u)
  return A.Yes(_G.UnitExists, u) and A.Yes(_G.UnitIsPlayer, u) and A.Yes(_G.UnitIsFriend, "player", u) and not A.Yes(_G.UnitIsDeadOrGhost, u) and not A.Yes(_G.UnitIsUnit, u, "player")
end
-- what this player lacks that I can cast, in order; or nil and why
function QB.Missing(u)
  if not validUnit(u) then return nil, "nobody" end
  if get("quickPvp") ~= true and A.Yes(_G.UnitIsPVP, u) and not A.Yes(_G.UnitIsPVP, "player") then return nil, "pvp" end
  local au = auraNames(u); if not au then return nil, "hidden" end
  local _, cl = A.Safe(_G.UnitClass, u)
  local out = {}
  for _, m in ipairs(QB.Mine()) do
    local b = m.b
    if not (b.skip and b.skip[cl]) and not has(au, b.names) then
      local sp = m.spell
      if b.key == "bless" and MANA[cl] and cl ~= "HUNTER" and knownSpell("Blessing of Wisdom") then sp = "Blessing of Wisdom" end
      out[#out + 1] = { b = b, spell = sp }
    end
  end
  return out
end
local function qplace()
  if not qb or qb.am5drag then return end
  local p = qdb().qpos; qb:ClearAllPoints()
  if p and p.p then qb:SetPoint(p.p, _G.UIParent, p.r or p.p, p.x or 0, p.y or 0) else qb:SetPoint("CENTER", _G.UIParent, "CENTER", 0, -150) end
end
local function qbuild()
  if qb then return qb end
  local ok, b = pcall(CreateFrame, "Button", "AM5BuffBtn", _G.UIParent, "SecureActionButtonTemplate"); if not ok or not b then return nil end
  qb = b; b:SetSize(38, 38); b:SetFrameStrata("MEDIUM"); b:SetMovable(true); b:SetClampedToScreen(true); b:RegisterForClicks("AnyDown", "AnyUp"); b:RegisterForDrag("LeftButton")
  b:SetAttribute("type1", "macro"); b:SetAttribute("macrotext1", "/stopmacro")
  b.ring = b:CreateTexture(nil, "BACKGROUND"); b.ring:SetPoint("TOPLEFT", -2, 2); b.ring:SetPoint("BOTTOMRIGHT", 2, -2); b.ring:SetColorTexture(.25, .75, .3, 1)
  b.bg = b:CreateTexture(nil, "BORDER"); b.bg:SetAllPoints(); b.bg:SetColorTexture(.05, .06, .08, 1)
  b.icon = b:CreateTexture(nil, "ARTWORK"); b.icon:SetPoint("TOPLEFT", 2, -2); b.icon:SetPoint("BOTTOMRIGHT", -2, 2); b.icon:SetTexCoord(.08, .92, .08, .92)
  b.hl = b:CreateTexture(nil, "HIGHLIGHT"); b.hl:SetAllPoints(); b.hl:SetColorTexture(1, 1, 1, .12)
  b.key = b:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall"); b.key:SetPoint("TOPRIGHT", -2, -2)
  b.n = b:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall"); b.n:SetPoint("BOTTOMRIGHT", -2, 2)
  b.who = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall"); b.who:SetPoint("TOP", b, "BOTTOM", 0, -3); b.who:SetTextColor(.45, .95, .55)
  b:SetScript("OnDragStart", function(x) if not A.InCombat() and get("quickLock") ~= true then x.am5drag = true; A.Drag(x) end end)
  b:SetScript("OnDragStop", function(x) if not x.am5drag then return end x:StopMovingOrSizing(); x.am5drag = nil; local p, _, r, px, py = x:GetPoint(); qdb().qpos = { p = p, r = r, x = px, y = py } end)
  b:SetScript("OnEnter", function(x)
    local GT = _G.GameTooltip; if not GT then return end
    GT:SetOwner(x, "ANCHOR_TOP"); GT:AddLine("Buff", 1, 1, 1)
    if qs.lit then GT:AddLine(("%s lacks: %s"):format(qs.name or "They", table.concat(qs.labels or {}, ", ")), .45, .95, .55, true); GT:AddLine("Click: cast " .. tostring(qs.spell) .. " on them.", .6, .9, .6, true)
    elseif qs.why == "pvp" then GT:AddLine("That player is flagged for PvP and you are not. Buffing them would flag you, so it is skipped (setting: PvP).", 1, .6, .4, true)
    else GT:AddLine("Point at a friendly player, or target one. If they lack a buff you can cast, this lights up.", .8, .8, .8, true) end
    local k = get("quickKey"); k = type(k) == "string" and k:gsub("%s", ""):upper() or ""
    GT:AddLine(k ~= "" and ("Key: " .. k .. ". Press it with your mouse on the player.") or "No key yet. Set one in Party buffs, Buff tab: then you never have to target anyone.", .6, .6, .6, true)
    GT:AddLine("Drag to move (not in a fight).", .6, .6, .6, true); GT:Show()
  end)
  b:SetScript("OnLeave", function() if _G.GameTooltip then _G.GameTooltip:Hide() end end)
  return b
end
local function qkey()
  if not qb or A.InCombat() or not _G.SetOverrideBindingClick then return end
  pcall(_G.ClearOverrideBindings, qb)
  local k = get("quickKey"); k = type(k) == "string" and k:gsub("%s", ""):upper() or ""
  qs.key = nil
  if k ~= "" and qs.on then if pcall(_G.SetOverrideBindingClick, qb, false, k, "AM5BuffBtn", "LeftButton") then qs.key = k end end
  qb.key:SetText(qs.key or "")
end
function QB.Update()
  if A.InCombat() then return end
  local mine = QB.Mine()
  local want = ns.Modules.IsOn("partybuffs") and get("quick") ~= false and #mine > 0
  if not want then qs.on = false; if qb then qkey(); qb:Hide() end return end
  if not qbuild() then return end
  if not qs.on then qs.on = true; qkey() end
  local unit, list, why
  for _, u in ipairs({ "mouseover", "target" }) do
    local l, w = QB.Missing(u)
    if l and #l > 0 then unit, list = u, l; break end
    why = why or (w ~= "nobody" and w or nil)
  end
  qs.unit, qs.why = unit, why
  if unit then
    local e = list[1]
    qs.lit, qs.spell, qs.name = true, e.spell, A.Str(A.Safe(_G.UnitName, unit)) or "them"
    qs.labels = {}; for _, x in ipairs(list) do qs.labels[#qs.labels + 1] = x.b.label end
    qb:SetAttribute("macrotext1", "/cast [@" .. unit .. ",help,nodead] " .. e.spell)
    qb.icon:SetTexture(A.SpellIcon(e.spell) or e.b.icon); qb.icon:SetDesaturated(false); qb.icon:SetAlpha(1)
    qb.ring:SetColorTexture(.25, .8, .35, 1); qb.who:SetText(qs.name); qb.n:SetText(#list > 1 and tostring(#list) or "")
  else
    local e = mine[1]
    qs.lit, qs.spell, qs.name, qs.labels = false, e.spell, nil, nil
    qb:SetAttribute("macrotext1", why == "pvp" and "/stopmacro" or ("/cast [@mouseover,help,nodead][@target,help,nodead] " .. e.spell))
    qb.icon:SetTexture(A.SpellIcon(e.spell) or e.b.icon); qb.icon:SetDesaturated(true); qb.icon:SetAlpha(.6)
    if why == "pvp" then qb.ring:SetColorTexture(.9, .35, .25, 1); qb.who:SetText("|cffff8866PvP|r") else qb.ring:SetColorTexture(.25, .27, .32, 1); qb.who:SetText("") end
    qb.n:SetText("")
  end
  qb:SetScale((tonumber(get("quickScale")) or 100) / 100); qplace()
  qb:SetShown(qs.lit or why == "pvp" or get("quickShow") == "always")
  if unit == "mouseover" or why == "pvp" then ns.Sched.Every("buffquick", .5, QB.Update, function() return qs.on and (qs.unit == "mouseover" or qs.why == "pvp") and not A.InCombat() end) end      -- the game does not say when the mouse leaves a player
end
function QB.Apply()
  local want = ns.Modules.IsOn("partybuffs") and get("quick") ~= false
  if want and not qs.hooked then
    qs.hooked = true
    local go = function() QB.Update() end
    ns.Ev.On("UPDATE_MOUSEOVER_UNIT", "buffquick", go); ns.Ev.On("PLAYER_TARGET_CHANGED", "buffquick", go); ns.Ev.On("PLAYER_REGEN_ENABLED", "buffquick", go); ns.Ev.On("SPELLS_CHANGED", "buffquick", go)
    ns.Ev.On("UNIT_AURA", "buffquick", function() if qs.lit then ns.Ev.Coalesce("buffquick", .25, QB.Update) end end)
  elseif not want and qs.hooked then
    qs.hooked = nil
    for _, e in ipairs({ "UPDATE_MOUSEOVER_UNIT", "PLAYER_TARGET_CHANGED", "PLAYER_REGEN_ENABLED", "SPELLS_CHANGED", "UNIT_AURA" }) do ns.Ev.Off(e, "buffquick") end
  end
  if qs.on and not A.InCombat() then qkey() end
  QB.Update()
end
function QB.ResetPlace() qdb().qpos = nil; if qb and not A.InCombat() then qplace() end end
function QB.Status()
  local t = {}; for _, m in ipairs(QB.Mine()) do t[#t + 1] = m.spell end
  local l, w = QB.Missing("target")
  return ("Buff button: setting %s, key %s (bound %s), show %s, PvP allowed %s | buffs you can cast: %s | lit %s on %s (%s) | your target: %s"):format(tostring(get("quick") ~= false), tostring(get("quickKey")), tostring(qs.key or "no"), tostring(get("quickShow")), tostring(get("quickPvp") == true),
    #t > 0 and table.concat(t, ", ") or "none", tostring(qs.lit == true), tostring(qs.name or "nobody"), tostring(qs.spell), l and (#l .. " missing") or tostring(w))
end
do local base = P.Apply; P.Apply = function() base(); QB.Apply() end end
local defs = { { key = "quick", default = true, kind = "check", label = "Buff", tip = "A Buff button for the people you meet. Point at a friendly player or target one: if they lack a buff you can cast, the button lights up with their name. Click it, or press your Buff key with the mouse on them, and it is cast; then it moves to the next buff they lack.", tab = "Buff" },
  { key = "quickKey", default = "", kind = "input", label = "Key", tip = "The key that presses the Buff button, for example F or SHIFT-B. With a key you never have to target anyone: put your mouse on the player and press it. Empty = no key.", tab = "Buff" },
  { key = "quickShow", default = "need", kind = "choice", label = "Show", choices = { { "need", "When needed" }, { "always", "Always" } }, tip = "When needed: the button appears only while a player under your mouse or in your target lacks a buff. Always: it stays on screen, dim when there is nothing to do.", tab = "Buff" },
  { key = "quickPvp", default = false, kind = "check", label = "PvP", tip = "Also buff players flagged for PvP while you are not. Off by default, because buffing them flags you too.", tab = "Buff" },
  { key = "quickScale", default = 100, kind = "slider", min = 60, max = 180, step = 5, label = "Size", tip = "How big the Buff button is, in percent.", tab = "Buff" },
  { key = "quickLock", default = false, kind = "check", label = "Lock", tip = "The Buff button cannot be dragged.", tab = "Buff" },
  { key = "target", default = true, kind = "check", label = "Target", tip = "Target a friendly player and a card lists the buffs you can cast or use on them that they lack. A soulstone is only offered when nobody in the group has one." }, { key = "apply", default = true, kind = "check", label = "Apply button", tip = "A button on the card that casts the next buff you can on the party member who lacks it, or uses a scroll from your bags on yourself. One click is one cast.", tab = "Card" }, { key = "on", default = true, kind = "check", label = "Party buffs card", tip = "A card listing buffs your group members are missing. Click a line to ask in party chat; the button applies a buff you can cast.", tab = "Card", preview = true } }
for _, b in ipairs(LIST) do
  defs[#defs + 1] = { key = "b_" .. b.key, default = true, kind = "check", label = b.label, tip = (b.src == "any") and ("Shown when someone in the group has " .. b.label .. " and others do not.") or ("Shown when a " .. b.src:lower() .. " is in the group and someone lacks " .. b.label .. "."), tab = "Buffs", preview = true }
end
S.Define("partybuffs", defs)
-- ---------- Revive (5.0.741): somebody in your party dies, a button to bring them back opens ----------
-- One button per party member, made outside a fight and shown by the GAME itself the moment that member is dead (a "visibility" rule), so it also works in a fight for the one spell that can be
-- cast there. Nothing runs while everybody is alive. If you cannot revive, a card says who died, who in the group can help and leads you to the body.
do
  local R = {}; ns.Revive = R
  local function rg(k) return S.Get("revive", k) end
  -- class: spells, best first; fight = can be cast in a fight
  local SPELLS = { PRIEST = { { "Resurrection" } }, PALADIN = { { "Redemption" } }, SHAMAN = { { "Ancestral Spirit" } }, DRUID = { { "Revive" }, { "Rebirth", fight = true } } }
  local FROM = { PRIEST = 10, PALADIN = 12, SHAMAN = 12, DRUID = 20 }
  local CABLES = { 18587, 7148 }      -- Goblin Jumper Cables XL, Goblin Jumper Cables
  local hold, btns, watch, sampleOn = nil, {}, {}, false
  local function pos() local d = AzerothMentor5DB; d.m = d.m or {}; d.m.revive = d.m.revive or {}; return d.m.revive end
  local function nameOf(u) return A.Str(A.Safe(_G.UnitName, u)) or u end
  local function classOf(u) local _, c = A.Safe(_G.UnitClass, u); return A.Str(c) end
  -- what you can revive with now: { calm = spell, fight = spell, item = id }
  function R.Mine()
    local out, _, c = {}, A.Safe(_G.UnitClass, "player")
    for _, s in ipairs(SPELLS[A.Str(c) or ""] or {}) do if knownSpell(s[1]) then if s.fight then out.fight = out.fight or s[1] else out.calm = out.calm or s[1] end end end
    if not (out.calm or out.fight) then for _, id in ipairs(CABLES) do if (A.ItemCount(id) or 0) > 0 then out.item = id; break end end end
    return (out.calm or out.fight or out.item) and out or nil
  end
  function R.Rule(u, can) return ("[@player,dead] hide; [@%s,noexists] hide; [@%s,dead%s] show; hide"):format(u, u, (can and not can.fight) and ",nocombat" or "") end
  local function place()
    if not hold then return end
    local p = pos().pos; hold:ClearAllPoints(); hold:SetScale((tonumber(rg("scale")) or 100) / 100)
    if type(p) == "table" then hold:SetPoint(p[1] or "CENTER", _G.UIParent, p[2] or "CENTER", p[3] or 0, p[4] or 0) else hold:SetPoint("CENTER", _G.UIParent, "CENTER", 0, 170) end
  end
  -- 5.0.748: near enough? Somebody who released is a ghost on the way back, so the game measures to the ghost. Where they fell is noted at that moment and measured instead
  local fell, spots = {}, {}
  local function at(u) local y, x, _, i = A.Safe(_G.UnitPosition, u); y, x, i = A.Num(y), A.Num(x), A.Num(i); if y and x and i and not (y == 0 and x == 0) then return y, x, i end end
  function R.Fell(u)
    local g = A.Str(A.Safe(_G.UnitGUID, u)); if not g or A.Yes(_G.UnitIsGhost, u) then return end
    local y, x, i = at(u); fell[u] = y and { g = g, y = y, x = x, i = i } or nil
  end
  local function reach(b)      -- how far the spell or the cables go, in yards
    local i = b.spell and _G.C_Spell and _G.C_Spell.GetSpellInfo and A.Safe(_G.C_Spell.GetSpellInfo, b.spell); local m = type(i) == "table" and A.Num(i.maxRange) or nil
    return m and m > 0 and m or b.spell and 30 or 5
  end
  -- true = you can reach them, false = too far, nil = cannot tell; then the yards to the body when known
  function R.Near(b)
    local u, f = b.unit, fell[b.unit]
    if A.Yes(_G.UnitIsGhost, u) and f and f.g == A.Str(A.Safe(_G.UnitGUID, u)) then
      local y, x, i = at("player"); if y and i == f.i then local d = math.sqrt((y - f.y) ^ 2 + (x - f.x) ^ 2); return d <= reach(b), d end
    end
    local v
    if b.spell then v = A.Safe(_G.C_Spell and _G.C_Spell.IsSpellInRange or _G.IsSpellInRange, b.spell, u)
    elseif b.item and not A.InCombat() then v = A.Safe(_G.C_Item and _G.C_Item.IsItemInRange or _G.IsItemInRange, b.item, u) end
    if A.IsSecret(v) or v == nil then return nil end
    return v == true or v == 1
  end
  -- 5.0.756: true = not enough mana for the revive you would cast now, false = enough, nil = cannot tell; then what it costs. The game hides how much mana you have, but says whether a spell lacks it, in a fight too.
  function R.NoMana(b)
    local sp = A.InCombat() and b.fight or b.spell; if not sp or b.item then return nil end
    local C = _G.C_Spell; local f = C and C.IsSpellUsable or _G.IsUsableSpell; if not f then return nil end
    local ok, usable, short = pcall(f, sp); if not ok or A.IsSecret(usable) or A.IsSecret(short) or type(short) ~= "boolean" then return nil end
    local cost
    if short and C and C.GetSpellPowerCost then
      local t = A.Safe(C.GetSpellPowerCost, sp)
      if type(t) == "table" and not A.IsSecret(t) then for _, e in ipairs(t) do if type(e) == "table" and A.Num(e.type) == 0 then local c = A.Num(e.cost); if c and c > 0 then cost = c end end end end
    end
    return short, cost
  end
  local function paint(b)
    local green, dry = false, false
    local u = b.unit; local nm, cl = sampleOn and "Tamsin" or nameOf(u), sampleOn and "PRIEST" or classOf(u)
    b.name:SetText(A.ClassText(nm, cl))
    local sub = "Click to revive"
    if A.Yes(_G.UnitHasIncomingResurrection, u) then sub = "|cff8fd18fbeing revived|r"
    else
      local near, yd = R.Near(b)
      if near then green = true; sub = "|cff7dff8ain range, click to revive|r"
      elseif A.Yes(_G.UnitIsGhost, u) then sub = yd and ("|cffe9b949released, body %d yd away|r"):format(yd) or "|cffe9b949released, go to the body|r"
      elseif near == false then sub = "|cffff7766too far away|r" end
      if rg("mana") ~= false then
        local no, cost = R.NoMana(b)
        if no then dry, green = true, false; sub = "|cff9fd0ff" .. (near and "in range, " or near == false and "too far, " or "") .. (cost and ("needs %d mana|r"):format(cost) or "not enough mana|r") end
      end
    end
    if sampleOn then
      green, dry = b.look == 1, b.look == 2
      sub = green and "|cff7dff8ain range, click to revive|r" or dry and "|cff9fd0ffin range, needs 611 mana|r" or "|cffe9b949released, body 64 yd away|r"
    end
    b.dry:SetShown(dry); b.ic:SetDesaturated(dry)
    if green and rg("green") ~= false then b.ok:Show() else b.ok:Hide() end
    b.sub:SetText(sub)
  end
  R.Paint = paint
  local function tick() local any = false; for _, b in ipairs(btns) do if b:IsShown() then any = true; paint(b) end end if not any then ns.Sched.Stop("revive") end end
  local function build()
    if hold then return end
    hold = CreateFrame("Frame", "AM5Revive", _G.UIParent); hold:SetSize(190, 4 * 40); hold:SetFrameStrata("HIGH"); hold:SetMovable(true); hold:SetClampedToScreen(true)
    for i = 1, 4 do
      local b = CreateFrame("Button", "AM5ReviveButton" .. i, hold, "SecureActionButtonTemplate"); btns[i] = b; b.unit = "party" .. i
      b:SetSize(190, 36); b:SetPoint("TOPLEFT", 0, -(i - 1) * 40); b:RegisterForClicks("AnyUp", "AnyDown"); b:RegisterForDrag("LeftButton")
      b.bg = ns.Window.fill(b, "BACKGROUND", "panel", nil, "panel"); b.bg:SetAllPoints()
      b.ok = ns.Window.fill(b, "BORDER", { .09, .40, .19 }, 1, "panel"); b.ok:SetAllPoints(); b.ok:Hide()      -- green: you can reach them
      b.dry = ns.Window.fill(b, "BORDER", { .10, .22, .46 }, 1, "panel"); b.dry:SetAllPoints(); b.dry:Hide()      -- blue: not enough mana for it
      b.ic = b:CreateTexture(nil, "ARTWORK"); b.ic:SetSize(28, 28); b.ic:SetPoint("LEFT", 5, 0); b.ic:SetTexCoord(.08, .92, .08, .92)
      b.name = b:CreateFontString(nil, "OVERLAY", "GameFontNormal"); b.name:SetPoint("TOPLEFT", 40, -5)
      b.sub = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); b.sub:SetPoint("BOTTOMLEFT", 40, 5)
      b.cd = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate"); b.cd:SetAllPoints(b.ic)
      b:SetScript("OnDragStart", function() if rg("lock") ~= true and not A.InCombat() then hold.drag = true; A.Drag(hold, b) end end)
      b:SetScript("OnDragStop", function() if not hold.drag then return end hold.drag = nil; hold:StopMovingOrSizing(); local p, _, r, x, y = hold:GetPoint(); pos().pos = { p, r, x, y } end)
      b:HookScript("OnShow", function(s)
        paint(s); ns.Sched.Every("revive", .5, tick)
        if s.spell and _G.C_Spell and C_Spell.GetSpellCooldownDuration == nil and ns.Api.Old.GetSpellCooldown then local st, d = A.Safe(ns.Api.Old.GetSpellCooldown, s.spell); if A.Num(st) and A.Num(d) and A.Num(d) > 2 then pcall(s.cd.SetCooldown, s.cd, st, d) else pcall(s.cd.Clear, s.cd) end end
        if not sampleOn and rg("sound") ~= false and _G.PlaySound then pcall(_G.PlaySound, 8959, "Master") end
      end)
      ns.Window.Tip(b, "Revive", "Green: near enough, click to cast it on them. Blue: not enough mana for it yet. Drag to move (not in a fight).", "ANCHOR_TOP")
      if b.Hide then b:Hide() end
    end
    place()
  end
  -- who in the group can revive: names with class
  function R.Helpers(dead)
    local out = {}
    for i = 1, 4 do local u = "party" .. i; if A.Yes(_G.UnitExists, u) and not (dead and dead[u]) then local c = classOf(u); local lv = A.Num(A.Safe(_G.UnitLevel, u)) or 0; if c and FROM[c] and lv >= FROM[c] then out[#out + 1] = A.ClassText(nameOf(u), c) end end end
    return out
  end
  function R.Card()
    if R.Mine() or rg("card") == false or not ns.Modules.IsOn("revive") then ns.Dock.Remove("revive"); return end
    local dead, n = {}, 0; for i = 1, 4 do local u = "party" .. i; if A.Yes(_G.UnitExists, u) and A.Yes(_G.UnitIsDeadOrGhost, u) then dead[u] = true; n = n + 1 end end
    if n == 0 then ns.Dock.Remove("revive"); return end
    local rows, help = {}, R.Helpers(dead)
    for i = 1, 4 do local u = "party" .. i
      if dead[u] then
        rows[#rows + 1] = { type = "dead", text = A.ClassText(nameOf(u), classOf(u)) .. (A.Yes(_G.UnitIsGhost, u) and "  |cff9a9a9areleased|r" or "  |cffff7766dead|r"), clickTip = "Click: an arrow to them (outside dungeons).",
          click = function() if ns.Load("world") ~= false and ns.Places then local m = ns.Places.Here(); if m then ns.Places.Lead({ label = nameOf(u), map = m, get = function() return ns.Places.UnitPos(u, m) end }) end end end }
      end
    end
    rows[#rows + 1] = { type = "help", text = #help > 0 and ("Can revive: " .. table.concat(help, ", ")) or "|cff9a9a9aNobody here can revive|r" }
    ns.Dock.Show("revive", { title = "Revive", icon = "Interface\\Icons\\Spell_Holy_Resurrection", w = 240, fit = true, rows = rows, lineTypes = { { key = "dead", label = "Who died" }, { key = "help", label = "Who can help" } },
      buttons = #help > 0 and { { "Ask", function() local t = {}; for u in pairs(dead) do t[#t + 1] = nameOf(u) end; say("Can someone revive " .. table.concat(t, " and ") .. "?") end } } or nil,
      tip = "Somebody in your party died and you cannot revive. Right-click to snooze." })
  end
  local set
  function R.Setup()
    if A.InCombat() then R.after = true; return end
    R.after = nil
    local want = ns.Modules.IsOn("revive"); local can = want and R.Mine() or nil
    local reg, un = _G.RegisterStateDriver, _G.UnregisterStateDriver
    if not reg then return end
    if can then build() end
    for i = 1, 4 do
      local u, b = "party" .. i, btns[i]
      if can then
        pcall(b.SetAttribute, b, "unit", u)
        if can.item then b:SetAttribute("type", "item"); b:SetAttribute("item", "item:" .. can.item)
        elseif can.calm and can.fight then b:SetAttribute("type", "macro"); b:SetAttribute("macrotext", ("/cast [combat,@%s] %s; [@%s] %s"):format(u, can.fight, u, can.calm))
        else b:SetAttribute("type", "spell"); b:SetAttribute("spell", can.calm or can.fight) end
        b.spell, b.fight, b.item = can.calm or can.fight, can.fight, can.item
        local tex = can.item and (A.ItemInfo(can.item) or {}).icon or (_G.C_Spell and _G.C_Spell.GetSpellTexture and A.Safe(_G.C_Spell.GetSpellTexture, b.spell)) or "Interface\\Icons\\Spell_Holy_Resurrection"
        b.ic:SetTexture(tex or "Interface\\Icons\\Spell_Holy_Resurrection"); reg(b, "visibility", R.Rule(u, can))
        local w = spots[i]; if not w then w = CreateFrame("Frame", nil, _G.UIParent); w:Hide(); spots[i] = w; w:HookScript("OnShow", function() R.Fell(u) end) end      -- empty, shown by the game the moment they die, in a fight too
        reg(w, "visibility", ("[@%s,exists,dead] show; hide"):format(u))
      elseif b then un(b, "visibility"); b:Hide() end
      if not can and spots[i] then un(spots[i], "visibility"); spots[i]:Hide() end
      -- no way to revive: an empty frame the game shows when they die, which opens the card
      if want and not can then
        local w = watch[i]; if not w then w = CreateFrame("Frame", nil, _G.UIParent); w:Hide(); watch[i] = w; local function ch() ns.Ev.Coalesce("revivecard", .3, R.Card) end; w:HookScript("OnShow", ch); w:HookScript("OnHide", ch) end
        reg(w, "visibility", R.Rule(u))
      elseif watch[i] then un(watch[i], "visibility"); watch[i]:Hide() end
    end
    set = can; if can then ns.Dock.Remove("revive") end
  end
  function R.Sample()
    if A.InCombat() then ns.Say("Not in a fight."); return end
    build(); local b = btns[1]; if sampleOn then sampleOn = false; b:Hide(); R.Setup(); return end
    if _G.UnregisterStateDriver then _G.UnregisterStateDriver(b, "visibility") end
    sampleOn = true; b:SetAttribute("type", nil); b.ic:SetTexture("Interface\\Icons\\Spell_Holy_Resurrection"); b:Show(); paint(b)
    b.look = 0; paint(b); for t = 3, 18, 3 do ns.Sched.After(t, function() if sampleOn then b.look = ((b.look or 0) + 1) % 3; paint(b) end end) end      -- shows every look in turn
    ns.Sched.After(20, function() if sampleOn and not A.InCombat() then sampleOn = false; b:Hide(); R.Setup() end end)
  end
  function R.ResetPlace() pos().pos = nil; if not A.InCombat() then place() end end
  local on
  function R.Apply()
    local want = ns.Modules.IsOn("revive")
    if want and not on then
      on = true; local function later() ns.Ev.Coalesce("revivesetup", 2, R.Setup) end
      for _, e in ipairs({ "SPELLS_CHANGED", "PLAYER_ENTERING_WORLD" }) do ns.Ev.On(e, "revive", later) end
      ns.Ev.On("PLAYER_REGEN_ENABLED", "revive", function() if R.after then later() end end)
      ns.Ev.On("GROUP_ROSTER_UPDATE", "revive", function() if not set then ns.Ev.Coalesce("revivecard", .5, R.Card) end end)
    elseif not want and on then on = nil; for _, e in ipairs({ "SPELLS_CHANGED", "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED", "GROUP_ROSTER_UPDATE" }) do ns.Ev.Off(e, "revive") end ns.Dock.Remove("revive") end
    R.Setup(); if hold and not A.InCombat() then place() end
  end
  function R.OnLogin() S.OnChange("revive", "revive", R.Apply); R.Apply() end
  function R.Report()
    local c = R.Mine(); local L = { "Revive check", ("on %s, state rules available %s, in combat %s"):format(tostring(ns.Modules.IsOn("revive")), tostring(_G.RegisterStateDriver ~= nil), tostring(A.InCombat())),
      "you revive with: " .. (c and ("%s%s%s"):format(c.calm or "", c.fight and ((c.calm and " / " or "") .. c.fight .. " (also in a fight)") or "", c.item and ("item " .. c.item) or "") or "nothing (the card is used)"), "enough mana: " .. (function() local b = btns[1]; if not b then return "?" end local no, c = R.NoMana(b); return no == nil and "the game does not say" or no and ("no, it costs " .. tostring(c or "?")) or "yes" end)() }
    for i = 1, 4 do local u = "party" .. i; if A.Yes(_G.UnitExists, u) then L[#L + 1] = ("  %s %s: dead %s, ghost %s, button shown %s, near %s, body noted %s"):format(u, nameOf(u), tostring(A.Yes(_G.UnitIsDead, u)), tostring(A.Yes(_G.UnitIsGhost, u)), tostring(btns[i] and btns[i]:IsShown() or false), btns[i] and table.concat({ tostring((R.Near(btns[i]))), tostring(select(2, R.Near(btns[i])) or "") }, " ") or "?", tostring(fell[u] ~= nil)) end end
    L[#L + 1] = "can revive in the group: " .. (table.concat(R.Helpers(), ", "):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
    return table.concat(L, "\n")
  end
  function R.Preview() ns.Preview.Show("revive", "Revive preview", function(p) local g = rg("green") ~= false; p:Box(0, 0, 200, 38, g and .1 or .09, g and .5 or .09, g and .22 or .12, .96); p:Text(40, 5, "Tamsin", 1, 1, 1, 150); p:Text(40, 21, "in range, click to revive", .49, 1, .54, 150)
    if rg("mana") ~= false then p:Box(0, 44, 200, 38, .10, .22, .46, .96); p:Text(40, 49, "Tamsin", 1, 1, 1, 150); p:Text(40, 65, "in range, needs 611 mana", .62, .82, 1, 150) end end) end
  S.Define("revive", {
    { key = "card", default = true, kind = "check", label = "Card", tip = "When you cannot revive: a card says who died and who in the group can help, with a click for an arrow to them and an Ask button.", preview = true },
    { key = "green", default = true, kind = "check", label = "Green", tip = "The button turns green when you are near enough to revive them. After they release it measures to where they fell.", preview = true },
    { key = "mana", default = true, kind = "check", label = "Mana", tip = "The button turns blue and says so while you do not have the mana to revive. It turns back by itself when you do.", preview = true },
    { key = "sound", default = true, kind = "check", label = "Sound", tip = "A sound when the revive button opens." },
    { key = "lock", default = false, kind = "check", label = "Lock", tip = "The button cannot be dragged." },
    { key = "scale", default = 100, kind = "slider", min = 60, max = 180, step = 5, label = "Size", tip = "How big the revive button is, in percent.", preview = true },
  })
end
ns.Mark("Helpers/PartyBuffs")

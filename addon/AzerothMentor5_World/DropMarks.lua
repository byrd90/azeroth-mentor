-- Drop icons: a small picture over a creature's nameplate when it can drop something worth knowing about: a pet, a mount, a recipe, or a legendary, epic or rare item.
-- The picture is the item's own icon in a frame coloured by kind. Like the name marks it is Mentor's own small frame above the plate; the plate itself is never touched.
-- What a creature drops comes from the same data as the tooltip's Drops lines (shipped data, your own loots, ForeverDB).
local ns = AzerothMentor5NS
local M = {}
ns.DropMarks = M
local S, A = ns.Settings, ns.Api
local function get(k) return S.Get("nameplates", k) end
local ORDER = { "legend", "mount", "pet", "epic", "recipe", "rare" }
local SET = { legend = "d_legend", mount = "d_mount", pet = "d_pet", epic = "d_epic", recipe = "d_recipe", rare = "d_rare" }
local LABEL = { legend = "Legendary", mount = "Mount", pet = "Pet", epic = "Epic item", recipe = "Recipe", rare = "Rare item" }
local COL = { legend = { 1, .5, 0 }, mount = { 1, .82, .2 }, pet = { .3, .9, .7 }, epic = { .64, .21, .93 }, recipe = { .8, .7, .5 }, rare = { 0, .44, .87 } }
local SAMPLE = { legend = "Interface\\Icons\\INV_Misc_Gem_Variety_02", mount = "Interface\\Icons\\Ability_Mount_RidingHorse", pet = "Interface\\Icons\\INV_Box_PetCarrier_01", epic = "Interface\\Icons\\INV_Misc_Gem_Amethyst_02", recipe = "Interface\\Icons\\INV_Scroll_03", rare = "Interface\\Icons\\INV_Misc_Gem_Sapphire_01" }
local DEFAULTON = { legend = true, mount = true, pet = true, epic = true, recipe = false, rare = false }
local function wanted(kind) local v = get(SET[kind]); if v == nil then return DEFAULTON[kind] end return v == true end
local pool, byPlate, active = {}, {}, false
local function creatureId(guid)
  if type(guid) ~= "string" or A.IsSecret(guid) then return nil end
  local kind, _, _, _, _, id = strsplit("-", guid)
  if kind ~= "Creature" then return nil end
  return tonumber(id)
end
local function plateOf(unit) local p = _G.C_NamePlate and A.Safe(_G.C_NamePlate.GetNamePlateForUnit, unit); if type(p) == "table" or type(p) == "userdata" then return p end end
local function newIcon()
  local f = CreateFrame("Frame", nil, UIParent); f:SetSize(20, 20)
  f.bg = f:CreateTexture(nil, "BACKGROUND"); f.bg:SetAllPoints(f)
  f.tex = f:CreateTexture(nil, "ARTWORK"); f.tex:SetPoint("TOPLEFT", 2, -2); f.tex:SetPoint("BOTTOMRIGHT", -2, 2); f.tex:SetTexCoord(.08, .92, .08, .92)
  f:SetScript("OnEnter", function(s)
    local e = s.info; if not (e and get("d_tips") == true and _G.GameTooltip) then return end
    local c = COL[e.kind]
    GameTooltip:SetOwner(s, "ANCHOR_TOP"); GameTooltip:AddLine(LABEL[e.kind], c[1], c[2], c[3])
    if e.name then local q = _G.ITEM_QUALITY_COLORS and _G.ITEM_QUALITY_COLORS[e.q or 1]; GameTooltip:AddLine(e.name, q and q.r or 1, q and q.g or 1, q and q.b or 1) end
    if e.pc then GameTooltip:AddLine((e.pc < 1 and "%.1f%%" or "%d%%"):format(e.pc < 1 and e.pc or math.floor(e.pc + .5)) .. " of kills", .8, .8, .85) end
    GameTooltip:AddLine("Azeroth Mentor drop icon. Turn this tooltip off in Settings > Screen > Nameplates.", .6, .6, .65, true); GameTooltip:Show()
  end)
  f:SetScript("OnLeave", function() if _G.GameTooltip then GameTooltip:Hide() end end)
  return f
end
local function release(plate)
  local set = byPlate[plate]
  if set then for _, f in ipairs(set) do f:Hide(); f:ClearAllPoints(); f:SetParent(UIParent); pool[#pool + 1] = f end byPlate[plate] = nil end
end
local function place(f, plate, i, n, s)
  local dx = (i - (n + 1) / 2) * (s + 2)
  local x, y = (tonumber(get("d_x")) or 0) + dx, (tonumber(get("d_y")) or 4)
  f:ClearAllPoints()
  local pos = get("d_pos")
  if pos == "below" then f:SetPoint("TOP", plate, "BOTTOM", x, -y)
  elseif pos == "left" then f:SetPoint("RIGHT", plate, "LEFT", x - 2, y - 4)
  elseif pos == "right" then f:SetPoint("LEFT", plate, "RIGHT", x + 2, y - 4)
  else
    local uf = plate.unitFrame; local nm = ns.PlateStyle and ns.PlateStyle.NameOf(plate) or type(uf) == "table" and uf.unitName or nil
    if nm and nm.GetTop and nm:IsShown() then f:SetPoint("BOTTOM", nm, "TOP", x, y + 2) else f:SetPoint("BOTTOM", plate, "TOP", x, y) end
  end
end
local function unitTip()
  if not ns.UnitTip and ns.Load then pcall(ns.Load, "helpers") end
  return ns.UnitTip
end
function M.For(unit)
  if type(unit) ~= "string" or get("d_on") == false then return nil end
  if A.Yes(_G.UnitIsPlayer, unit) or not A.Yes(_G.UnitCanAttack, "player", unit) or A.Yes(_G.UnitIsDead, unit) then return nil end
  local id = creatureId(A.Safe(_G.UnitGUID, unit)); if not id then return nil end
  local U = unitTip(); if not (U and U.Notable) then return nil end
  local k, miss = U.Notable(id); if not k then return nil, miss end
  local out = {}
  local max = tonumber(get("d_max")) or 3
  for _, kind in ipairs(ORDER) do
    if k[kind] and wanted(kind) and #out < max then local e = k[kind]; out[#out + 1] = { kind = kind, id = e.id, q = e.q, name = e.name, pc = e.pc, icon = e.icon } end
  end
  if #out == 0 then return nil end
  return out
end
function M.Apply(unit)
  local plate = plateOf(unit); if not plate then return end
  release(plate)
  local list, miss = M.For(unit)
  if not list then
    if miss and miss > 0 and ns.Sched then ns.Sched.After(1, function() if active and A.Safe(_G.UnitExists, unit) then ns.Try("dropmarks apply", M.Apply, unit) end end) end   -- item names still loading: look again in a moment
    return
  end
  local s = tonumber(get("d_size")) or 20
  local set = {}; byPlate[plate] = set
  for i, e in ipairs(list) do
    local f = table.remove(pool) or newIcon()
    f:SetParent(UIParent); f:SetFrameStrata("MEDIUM"); f:SetSize(s, s); f:SetAlpha(tonumber(get("d_alpha")) or 1); f.info = e
    local c = COL[e.kind]; f.bg:SetColorTexture(c[1], c[2], c[3], 1)
    f.tex:SetTexture(e.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
    f:EnableMouse(get("d_tips") == true); if not pcall(place, f, plate, i, #list, s) then f:Hide(); f:ClearAllPoints() else f:Show() end; set[#set + 1] = f
  end
end
function M.Refresh()
  for plate in pairs(byPlate) do release(plate) end
  if not active then return end
  local list = _G.C_NamePlate and A.Safe(_G.C_NamePlate.GetNamePlates)
  if type(list) ~= "table" then return end
  for _, p in ipairs(list) do local unit = p.namePlateUnitToken or (p.UnitFrame and p.UnitFrame.unit); if type(unit) == "string" then ns.Try("dropmarks apply", M.Apply, unit) end end
end
function M.Apply_()
  local want = ns.Modules.IsOn("nameplates") and get("d_on") ~= false
  if want and not active then
    active = true
    ns.Ev.On("NAME_PLATE_UNIT_ADDED", "dropmarks", function(_, unit) ns.Try("dropmarks apply", M.Apply, unit) end)
    ns.Ev.On("NAME_PLATE_UNIT_REMOVED", "dropmarks", function(_, unit) local p = plateOf(unit); if p then release(p) end end)
    ns.Ev.On("LOOT_CLOSED", "dropmarks", function() if ns.UnitTip and ns.UnitTip.NotableReset then ns.UnitTip.NotableReset() end ns.Ev.Coalesce("dropmarks_loot", 2, M.Refresh) end)
    M.Refresh()
  elseif not want and active then
    active = false
    for _, e in ipairs({ "NAME_PLATE_UNIT_ADDED", "NAME_PLATE_UNIT_REMOVED", "LOOT_CLOSED" }) do ns.Ev.Off(e, "dropmarks") end
    for plate in pairs(byPlate) do release(plate) end
  end
end
function M.OnLogin()
  S.OnChange("nameplates", "dropmarks", function(key) if tostring(key):find("^d_") then M.Apply_(); if active then M.Refresh() end end end)
  M.Apply_()
end
-- the sample row in the nameplate preview: the kinds that are switched on
function M.Stage(plate)      -- the settings preview, on a stand-in plate
  plate.am5dr = plate.am5dr or {}; for _, f in ipairs(plate.am5dr) do f:Hide() end
  if get("d_on") == false then return end
  local l, s = {}, tonumber(get("d_size")) or 20; for _, kind in ipairs(ORDER) do if wanted(kind) and #l < (tonumber(get("d_max")) or 3) then l[#l + 1] = kind end end
  for i, kind in ipairs(l) do
    local f = plate.am5dr[i] or newIcon(); plate.am5dr[i] = f; f:SetParent(plate); f:EnableMouse(false); f:SetSize(s, s); f:SetAlpha(tonumber(get("d_alpha")) or 1)
    local c = COL[kind]; f.bg:SetColorTexture(c[1], c[2], c[3], 1); f.tex:SetTexture(SAMPLE[kind]); place(f, plate, i, #l, s); f:SetFrameLevel((tonumber(plate:GetFrameLevel()) or 1) + 3); f:Show()
  end
end
function M.Sample(p, x, y)
  local s = tonumber(get("d_size")) or 20
  for _, kind in ipairs(ORDER) do
    if wanted(kind) then local c = COL[kind]; p:Box(x, y, s, s, c[1], c[2], c[3], 1); p:Icon(x + 2, y + 2, s - 4, SAMPLE[kind])
      if p.Hover then p:Hover(x, y, s, s, { { LABEL[kind], c[1], c[2], c[3] }, { "Sample item", .9, .9, .9 }, { "12% of kills", .8, .8, .85 }, { "Azeroth Mentor drop icon. Turn this tooltip off in Settings > Screen > Nameplates.", .6, .6, .65 } }) end
      x = x + s + 4 end
  end
end
function M.Status()
  local n = 0; for _ in pairs(byPlate) do n = n + 1 end
  local on = {}; for _, kind in ipairs(ORDER) do if wanted(kind) then on[#on + 1] = kind end end
  local out = { ("drop icons: %s, switch %s, plates with icons now %d, kinds shown: %s, helpers loaded %s"):format(active and "listening" or "off", tostring(get("d_on")), n, table.concat(on, ", "), tostring(ns.UnitTip ~= nil)) }
  local list = _G.C_NamePlate and A.Safe(_G.C_NamePlate.GetNamePlates)
  if type(list) == "table" and ns.UnitTip and ns.UnitTip.Notable then
    for i, pl in ipairs(list) do
      if i > 12 then break end
      local unit = pl.namePlateUnitToken or (pl.UnitFrame and pl.UnitFrame.unit)
      local id = type(unit) == "string" and creatureId(A.Safe(_G.UnitGUID, unit))
      if id then
        local k, miss = ns.UnitTip.Notable(id)
        local ks = {}; if k then for kind, e in pairs(k) do ks[#ks + 1] = kind .. "=" .. tostring(e.name) end end
        out[#out + 1] = ("%s | npc %d | attackable %s | notable [%s] | names still loading %s"):format(tostring(A.Safe(_G.UnitName, unit)), id, tostring(A.Safe(_G.UnitCanAttack, "player", unit)), table.concat(ks, "; "), tostring(miss or 0))
      end
    end
  end
  return table.concat(out, "\n")
end
local ch = {}
for _, k in ipairs({ { "above", "Above", "Interface\\Buttons\\Arrow-Up-Up" }, { "below", "Below", "Interface\\Buttons\\Arrow-Down-Up" }, { "left", "Left", "Interface\\Buttons\\UI-SpellbookIcon-PrevPage-Up" }, { "right", "Right", "Interface\\Buttons\\UI-SpellbookIcon-NextPage-Up" } }) do ch[#ch + 1] = k end
S.Define("nameplates", {
  { key = "d_on", default = true, kind = "check", label = "Drop icons", tip = "A small picture over a creature's nameplate when it can drop a pet, a mount, a recipe or a legendary, epic or rare item. It is the item's own icon in a frame coloured by kind. Mentor draws its own small frame and never changes the plate. Uses the same drop data as the tooltip, so it knows what Mentor has seen drop or the shipped data lists.", tab = "Drop icons", preview = true },
  { key = "d_pet", default = true, kind = "check", label = "Pets", tip = "Companion pets (teal frame).", tab = "Drop icons", preview = true },
  { key = "d_mount", default = true, kind = "check", label = "Mounts", tip = "Mounts (gold frame).", tab = "Drop icons", preview = true },
  { key = "d_legend", default = true, kind = "check", label = "Legendary", tip = "Legendary items (orange frame).", tab = "Drop icons", preview = true },
  { key = "d_epic", default = true, kind = "check", label = "Epic", tip = "Epic items (purple frame).", tab = "Drop icons", preview = true },
  { key = "d_recipe", default = false, kind = "check", label = "Recipes", tip = "Recipes, patterns and plans (tan frame).", tab = "Drop icons", preview = true },
  { key = "d_rare", default = false, kind = "check", label = "Rare", tip = "Rare (blue) items. Many creatures drop one, so this is off until you want it.", tab = "Drop icons", preview = true },
  { key = "d_max", default = 3, kind = "slider", min = 1, max = 6, step = 1, label = "Most icons", tip = "How many icons one plate shows (legendary first, then mounts, pets, epics).", tab = "Drop icons", preview = true },
  { key = "d_tips", default = false, kind = "check", label = "Hover text", tip = "Hover an icon to read the item and how often it drops. Off by default because the icon then catches the mouse and blocks a click on the creature under it.", tab = "Drop icons" },
  { key = "d_size", default = 20, kind = "slider", min = 12, max = 40, step = 1, label = "Icon size", tip = "How big each icon is.", tab = "Drop icons", preview = true },
  { key = "d_alpha", default = 1, kind = "slider", min = .3, max = 1, step = .1, label = "See-through", tip = "1 is solid, lower is fainter.", tab = "Drop icons" },
  { key = "d_pos", default = "above", kind = "choice", label = "Place", tip = "Where the icons sit on the plate.", choices = ch, tab = "Drop icons" },
  { key = "d_x", default = 0, kind = "slider", min = -60, max = 60, step = 1, label = "Move sideways", tip = "Nudge the icons left or right.", tab = "Drop icons" },
  { key = "d_y", default = 4, kind = "slider", min = -30, max = 60, step = 1, label = "Move up or down", tip = "Nudge the icons up or down.", tab = "Drop icons" },
})
ns.Mark("World/DropMarks")

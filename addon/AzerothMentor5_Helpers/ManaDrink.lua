-- Mana drinks (ported from the 4.6 ManaDrink): a real game macro ("Mentor Mana") and a key button that always use the right item from your bags:
-- a drink out of combat, a mana potion (or mana gem) in combat. The macro text is rebuilt when your bags change, so it keeps working after a stack runs out.
-- Every press is one item use by you; nothing is used automatically. Macro lines and the button only change out of combat.
local ns = AzerothMentor5NS
local M = {}
ns.ManaDrink = M
local S, A = ns.Settings, ns.Api
local MACRO, BTN = "Mentor Mana", "AM5ManaButton"
local function get(k) return S.Get("manadrink", k) end
local function db() AzerothMentor5DB.m = AzerothMentor5DB.m or {}; local d = AzerothMentor5DB.m.manadrink or {}; AzerothMentor5DB.m.manadrink = d; return d end
local DRINK = { "Water", "Juice", "Nectar", "Milk", "Dew", "Refreshment", "Mana Biscuit", "Tea" }
local POTION = { "Mana Potion", "Mageblood", "Restore Mana", "Mana Agate", "Mana Jade", "Mana Citrine", "Mana Ruby", "Mana Emerald", "Mana Sapphire", "Mana Gem" }
local function kindOf(n)
  for _, p in ipairs(POTION) do if n:find(p, 1, true) then return "potion" end end
  for _, p in ipairs(DRINK) do if n:find("%f[%a]" .. p .. "%f[%A]") then return "drink" end end
end
local function macroIndex() return _G.GetMacroIndexByName and tonumber((A.Safe(_G.GetMacroIndexByName, MACRO))) or 0 end
function M.HasMacro() return macroIndex() > 0 end
-- one of your own macros that already uses water or a mana potion (then Mentor does not rewrite its own on its own)
function M.MacroDoes()
  if not (_G.GetNumMacros and _G.GetMacroInfo) then return false end
  local a, c = A.Safe(_G.GetNumMacros); a, c = tonumber(a) or 0, tonumber(c) or 0
  local function scan(from, to)
    for i = from, to do
      local nm, _, body = A.Safe(_G.GetMacroInfo, i)
      if type(body) == "string" and not A.IsSecret(body) and nm ~= MACRO and (body:find("Mana Potion", 1, true) or body:find("Conjured Water", 1, true) or body:find("Refreshing Spring Water", 1, true)) then return true end
    end
  end
  return scan(1, a) or scan(121, 120 + c)
end
local function bagItems()
  local lvl = A.Num(A.Safe(_G.UnitLevel, "player")) or 1
  local custom = {}; for _, e in ipairs(db().custom or {}) do custom[e] = true end
  local seen, list = {}, {}
  A.EachBagSlot(function(bag, slot, info)
    local id = info.id or tonumber(tostring(info.link or ""):match("item:(%d+)"))
    if id and not seen[id] then
      seen[id] = true
      local i = A.ItemInfo(info.link)
      if i and type(i.name) == "string" then
        local kind = (i.classID == nil or i.classID == 0) and kindOf(i.name) or nil   -- consumables only (an essence of water is not a drink)
        if not kind and (custom[id] or custom[i.name]) then kind = "custom" end
        local ml = tonumber(i.minLevel) or 0
        if kind and ml <= lvl then
          local cnt = A.ItemCount(id) or 0
          if cnt > 0 then list[#list + 1] = { id = id, name = i.name, count = cnt, kind = kind, lvl = ml } end
        end
      end
    end
  end)
  return list
end
function M.Pick()
  local all, off = bagItems(), db().off or {}
  local function best(kind)
    local pool = {}
    for _, it in ipairs(all) do if (it.kind == kind or (kind == "potion" and it.kind == "custom")) and not off[it.id] then pool[#pool + 1] = it end end
    table.sort(pool, function(a, b) if a.lvl ~= b.lvl then if get("lowFirst") then return a.lvl < b.lvl end return a.lvl > b.lvl end return a.id < b.id end)
    return pool[1]
  end
  return get("drinks") and best("drink") or nil, get("potions") and best("potion") or nil, all
end
local function lines(d, p)
  local L = {}
  if d then L[#L + 1] = "/use [nocombat] item:" .. d.id end
  if p then L[#L + 1] = (get("potionsCombatOnly") and "/use [combat] item:" or "/use item:") .. p.id end
  return L
end
function M.Body() local d, p = M.Pick(); local L = lines(d, p); if #L == 0 then return "#showtooltip\n/stopmacro" end return "#showtooltip\n" .. table.concat(L, "\n") end
local btn
local function makeButton()
  if btn then return btn end
  local ok, b = pcall(CreateFrame, "Button", BTN, _G.UIParent, "SecureActionButtonTemplate")
  if not ok or not b then return nil end
  b:SetSize(1, 1); b:SetPoint("BOTTOM", _G.UIParent, "BOTTOM", 0, -200); b:RegisterForClicks("AnyDown", "AnyUp"); b:SetAttribute("type1", "macro"); b:SetAttribute("macrotext1", "/stopmacro")
  btn = b; return b
end
_G["BINDING_NAME_CLICK " .. BTN .. ":LeftButton"] = "Use mana drink / potion"
local function icon(d, p) local it = d or p; return (it and ns.Api.Old.GetItemIcon and A.Safe(ns.Api.Old.GetItemIcon, it.id)) or "INV_Drink_04" end
function M.Refresh()
  if A.InCombat() or not ns.Modules.IsOn("manadrink") then return end
  local d, p = M.Pick(); local L = lines(d, p)
  local b = makeButton(); if b then b:SetAttribute("macrotext1", #L > 0 and table.concat(L, "\n") or "/stopmacro") end
  local i = macroIndex()
  if i > 0 and get("auto") and _G.EditMacro and not (get("defer") and M.MacroDoes()) then
    local body = M.Body(); local _, _, cur = A.Safe(_G.GetMacroInfo, i)
    if cur ~= body then pcall(_G.EditMacro, i, MACRO, icon(d, p), body) end
  end
  M.pick = { d = d, p = p }
end
function M.CreateMacro()
  if A.InCombat() then return false, "Not in combat." end
  if macroIndex() > 0 then M.Refresh(); return true end
  if not _G.CreateMacro then return false, "This game cannot create macros from here." end
  local d, p = M.Pick()
  local ok, id = pcall(_G.CreateMacro, MACRO, icon(d, p), M.Body(), true)
  if not ok or not id then ok, id = pcall(_G.CreateMacro, MACRO, icon(d, p), M.Body(), false) end
  if not ok or not id then return false, "Could not create the macro (the macro list may be full)." end
  M.Refresh(); return true
end
function M.AddCursorItem()
  local kind, id = A.Safe(_G.GetCursorInfo)
  if kind == "item" and type(id) == "number" then
    local c = db(); c.custom = c.custom or {}; local seen = false; for _, e in ipairs(c.custom) do if e == id then seen = true end end
    if not seen then c.custom[#c.custom + 1] = id end
    A.Safe(_G.ClearCursor); M.Refresh(); return true
  end
  return false
end
function M.ClearOwn() db().custom = nil; M.Refresh() end
local on = false
function M.Apply()
  local want = ns.Modules.IsOn("manadrink")
  if want and not on then
    on = true
    local go = function() ns.Ev.Coalesce("manadrink", .5, M.Refresh) end
    for _, e in ipairs({ "BAG_UPDATE_DELAYED", "PLAYER_REGEN_ENABLED", "PLAYER_LEVEL_UP" }) do ns.Ev.On(e, "manadrink", go) end
    makeButton(); go()
  elseif not want and on then
    on = false
    for _, e in ipairs({ "BAG_UPDATE_DELAYED", "PLAYER_REGEN_ENABLED", "PLAYER_LEVEL_UP" }) do ns.Ev.Off(e, "manadrink") end
  end
end
function M.OnLogin() M.Apply() end
function M.Report()
  local d, p, all = M.Pick()
  local L = { "=== Mana drinks report ===", ("macro exists=%s auto=%s other macro uses mana items=%s"):format(tostring(M.HasMacro()), tostring(get("auto")), tostring(M.MacroDoes())), M.Body() }
  for _, it in ipairs(all) do L[#L + 1] = ("%s x%d (%s, level %d)"):format(it.name, it.count, it.kind, it.lvl) end
  return table.concat(L, "\n")
end
function M.Preview()
  ns.Preview.Show("manadrink", "Mana drink preview", function(p)
    local d, po = M.Pick(); p:Box(0, 0, 260, 76, .05, .06, .08, .9)
    p:Text(8, 6, d and ("Out of combat: " .. d.name .. "  x" .. d.count) or "Out of combat: no drink in your bags", .8, 1, .8)
    p:Text(8, 28, po and ("In combat: " .. po.name .. "  x" .. po.count) or "In combat: no mana potion in your bags", .8, .9, 1)
    p:Text(8, 52, "One press = one item use by you", .6, .65, .7)
  end)
end
S.Define("manadrink", {
  { key = "drinks", default = true, kind = "check", label = "Drinks", tip = "Drinks (out of combat). Water, juice, milk and other drinks. Used when you are not in combat.", tab = "Items" },
  { key = "potions", default = true, kind = "check", label = "Potions", tip = "Mana potions and gems (in combat). Mana potions, Mageblood and mana gems.", tab = "Items" },
  { key = "potionsCombatOnly", default = true, kind = "check", label = "Combat potions", tip = "Potions only in combat. On: a potion is never wasted out of combat. Off: it is used out of combat too.", tab = "Items" },
  { key = "lowFirst", default = false, kind = "check", label = "Lowest first", tip = "Use the lowest level first. Off: the best (highest level) drink and potion. On: use up the cheap ones first.", tab = "Items" },
  { key = "auto", default = true, kind = "check", label = "Auto-update", tip = "Keep the macro up to date. AUTOMATIC: when your bags change, out of combat, Mentor rewrites the lines of its own macro 'Mentor Mana' (only that macro, only if you made it). Off: the macro stays as it is.", tab = "Macro" },
  { key = "defer", default = true, kind = "check", label = "Keep my macros", tip = "Let my own macros win. On: when one of your other macros already uses water or a mana potion, Mentor does not rewrite its macro by itself.", tab = "Macro" },
})
S.OnChange("manadrink", "manadrink", function() M.Refresh() end)
ns.Mark("Helpers/ManaDrink")

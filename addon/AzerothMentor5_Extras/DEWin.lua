-- Disenchant window: opens when you press Disenchant (the spell) or from the Disenchant page, and stays open until you close it. It lists every item in your bags that can be disenchanted,
-- the ones worth more as mats first. Left-click an item to disenchant it, right-click to use it (equip it, open it). Each row has a secure button laid over it, so the clicks work in the
-- same way as an action bar; the list only changes out of combat. Events are listened to only while the window is open.
local ns = AzerothMentor5NS
local DW = {}
ns.DEWin = DW
local A, S = ns.Api, ns.Settings
local SPELL_ID = 13262
local MAXR = 10
local win, ov, pendingFill = nil, {}, false
local items = {}
local showIgnored = false
local mats, matOrder, casts = {}, {}, 0      -- what Disenchant gave you this session (kept until you log out or reload)
local fill

local function spellName() local n = (_G.C_Spell and _G.C_Spell.GetSpellName and A.Safe(_G.C_Spell.GetSpellName, SPELL_ID)) or (ns.Api.Old.GetSpellInfo and (A.Safe(ns.Api.Old.GetSpellInfo, SPELL_ID))) return type(n) == "string" and n or "Disenchant" end
local function icon(link) local _, _, _, _, _, _, _, _, _, ic = A.Safe(ns.Api.Old.GetItemInfo, link); return ic end

function DW.List()
  local out = {}
  local DE = ns.Disenchant
  if not (DE and DE.Can) then return out end
  A.EachBagSlot(function(bag, slot, info)
    if not DE.Can(info.link) then return end
    if DE.Keep and DE.Keep(info.link) then return end      -- upgrades and empty slots are never listed
    local vd, v, _, f, sell = DE.Verdict(info.link)
    out[#out + 1] = { ah = ns.Verdict and ns.Verdict.AH and ns.Verdict.AH(info.link) or nil, link = info.link, bag = bag, slot = slot, vd = vd, v = v, sell = sell or (f and f.sell) or 0, name = f and f.name or info.link:match("%[(.-)%]") or "Item", ilvl = f and f.ilvl or 0 }
  end)
  table.sort(out, function(a, b)
    local ga, gb = a.vd == "de" and ((a.v or 0) - a.sell) or -1, b.vd == "de" and ((b.v or 0) - b.sell) or -1
    if ga ~= gb then return ga > gb end
    return (a.ilvl or 0) < (b.ilvl or 0)
  end)
  return out
end

-- one word for what the item is good for (its strongest stat for your class), and the upgrade % when it beats what you wear
local WORD = { STR = "Strength", AGI = "Agility", STA = "Stamina", INT = "Intellect", SPI = "Spirit", ARMOR = "Armor", AP = "Power", RAP = "Power", SP = "Spellpower", HEAL = "Healing", CRIT = "Crit", HIT = "Hit", SCRIT = "Crit", SHIT = "Hit", HASTE = "Haste", EXP = "Expertise", MP5 = "Mana", DEF = "Defense", DODGE = "Dodge", PARRY = "Parry", BLOCK = "Block", DPS = "Damage", RDPS = "Damage", HP = "Health" }
local function extras(it)
  local G = ns.Gear; if not (G and G.Read and G.Weights and G.Compare) then return end
  local ok, st = pcall(G.Read, it.link); if not ok or type(st) ~= "table" then return end
  local okw, w = pcall(G.Weights); if not okw or type(w) ~= "table" then return end
  local best, bv = nil, 0
  for k, v in pairs(st) do local x = (w[k] or 0) * v; if x > bv and WORD[k] then best, bv = k, x end end
  it.word = best and WORD[best] or nil
  local okc, c = pcall(G.Compare, it.link)
  if okc and type(c) == "table" then
    local k = c.kind; it.kind = k
    it.use = (k == "cant" and "|cffff5050Can't use|r") or (k == "later" and "|cffffb040Later|r") or (k == "downgrade" and "|cffff8060Not for you|r") or ((k == "upgrade" or k == "empty") and "|cff40ff60Upgrade|r") or ((k == "equal" or k == "beaten" or k == "skip") and "|cffc8c8c8Usable|r") or nil
  end
  if okc and type(c) == "table" and (c.kind == "upgrade" or c.kind == "empty") then it.up = c.kind == "empty" and "New" or ("+" .. math.floor((tonumber(c.pct) or 0) + .5) .. "%") end
end
local function tipFor(it)
  local t = {}
  if it.why then t[#t + 1] = it.why end
  if it.up then t[#t + 1] = "Upgrade for you: " .. it.up .. (it.word and (", best stat " .. it.word) or "")
  elseif it.word then t[#t + 1] = "Best stat for you: " .. it.word end
  t[#t + 1] = it.ah and ("Auction House: about " .. A.Money(it.ah, "colour")) or "No Auction House price known yet (Auctionator, TSM or a Mentor scan gives one)"
  t[#t + 1] = it.vd == "de" and ("Disenchanting is worth about " .. A.Money(it.v or 0, "colour") .. ", selling about " .. A.Money(it.sell or 0, "colour")) or ("Vendor price " .. A.Money(it.sell or 0, "colour"))
  t[#t + 1] = "|cff9a9a9aRight-click: get Disenchant ready. Left-click: disenchant it. Alt-click: ignore it.|r"
  return t
end
local function rowsFor(list)
  local rows = {}
  for i, it in ipairs(list) do
    if i > MAXR then rows[#rows + 1] = { head = true, a = ("+ %d more in your bags"):format(#list - MAXR) }; break end
    extras(it)
    -- the verdict first: keep it, disenchant it, or sell it
    local best = math.max(it.v or 0, it.ah or 0, it.sell or 0)
    local verdict, why
    if it.kind == "upgrade" or it.kind == "empty" then verdict, why = "|cff40ff60Keep|r", "It is an upgrade for you."
    elseif it.kind == "later" then verdict, why = "|cffffb040Keep|r", "You can use it later."
    elseif (it.ah or 0) > (it.v or 0) * 1.15 and (it.ah or 0) >= (it.sell or 0) then verdict, why = "|cff6fb7ffSell AH|r", "It sells for more at the Auction House than its mats."
    elseif (it.sell or 0) > (it.v or 0) * 1.15 and (it.sell or 0) > 0 then verdict, why = "|cffc8c8c8Vendor|r", "The vendor pays more than the mats."
    else verdict, why = "|cff60d060Disenchant|r", "You can't use it, and the mats are worth about as much or more." end
    it.why = why
    local parts = { verdict, it.use or "", it.word and ("|cffc8c8c8" .. it.word .. "|r") or "", it.v and ("|cff60d060Mats " .. A.Money(it.v, "colour") .. "|r") or "", it.ah and ("|cff6fb7ffAH " .. A.Money(it.ah, "colour") .. "|r") or ("|cffa0a0a0Vendor " .. A.Money(it.sell or 0, "colour") .. "|r") }
    if it.up then parts[2] = "|cff40ff60Upgrade " .. it.up .. "|r" end
    local keep = {}; for _, x in ipairs(parts) do if x ~= "" then keep[#keep + 1] = x end end
    local b = table.concat(keep, "  ")
    rows[#rows + 1] = { a = it.link:gsub("|H.-|h(%[.-%])|h", "%1"), b = b, icon = icon(it.link), link = it.link,
      tip = tipFor(it) }
  end
  return rows
end

local function ignoredRows()
  local rows = {}
  for _, e in ipairs(ns.Disenchant.IgnoreList()) do
    local id = e.id
    rows[#rows + 1] = { a = e.name, b = "|cffa0a0a0Click to list again|r", icon = (select(10, A.Safe(ns.Api.Old.GetItemInfo, id))), tip = { e.name, "On your ignore list: it is not offered here, on tooltips or at vendors. Click to remove it from the list." }, click = function() ns.Disenchant.Ignore(id, false); fill() end }
  end
  if #rows == 0 then rows[1] = { head = true, a = "Nothing is ignored. Alt-click an item to ignore it." } end
  return rows
end
local function matRows()      -- 5.0.441: the mats are part of the window (icon, name, quantity), not a tab; nothing shows until something was disenchanted
  local rows = {}
  if #matOrder == 0 then return rows end
  rows[#rows + 1] = { head = true, a = ("Mats from %d disenchant%s this session"):format(casts, casts == 1 and "" or "s") }
  for k, id in ipairs(matOrder) do
    if k > 6 then rows[#rows + 1] = { head = true, a = ("+ %d more kinds"):format(#matOrder - 6) }; break end
    local m = mats[id]
    rows[#rows + 1] = { a = m.link:gsub("|H.-|h(%[.-%])|h", "%1"), b = "|cff60d060x" .. m.n .. "|r", icon = icon(m.link), link = m.link, tip = { m.name or "Mats", ("%d from disenchanting this session."):format(m.n) } }
  end
  return rows
end
-- the secure buttons: one per row, laid over it
local function overlay(i)
  local r = win.rows[i]; if not r then return nil end
  local b = ov[i]
  if not b then
    local ok, nb = pcall(CreateFrame, "Button", nil, r, "SecureActionButtonTemplate")
    if not ok or not nb then return nil end
    b = nb; ov[i] = b
    b:SetAllPoints(r); b:SetFrameLevel((tonumber(r:GetFrameLevel()) or 1) + 4); b:RegisterForClicks("AnyUp", "AnyDown")      -- the game fires secure clicks on key down or up by its setting; both are registered, it acts on one
    b:SetAttribute("type1", "macro"); b:SetAttribute("type2", "macro")
    b:SetAttribute("alt-type1", "macro"); b:SetAttribute("alt-macrotext1", "")      -- Alt-click only adds the item to the ignore list (the hook below), it casts nothing
    b:HookScript("PostClick", function(s, btn) if btn == "LeftButton" and _G.IsAltKeyDown and _G.IsAltKeyDown() and s.it then ns.Disenchant.Ignore(s.it.link, true); ns.Sched.After(.1, fill) end end)
    -- 5.0.411: when the cast did not start (the game was still "busy looting"), the /use line would try to EQUIP the item and a bind popup stayed on screen.
    -- Our click never means "equip": close that popup and drop the stuck cursor
    b:HookScript("PostClick", function(s, btn)
      if btn == "LeftButton" and not (_G.IsAltKeyDown and _G.IsAltKeyDown()) then ns.Sched.After(.25, function() DW.Unstick(true) end) end
    end)
    b:SetScript("OnEnter", function() local h = r:GetScript("OnEnter"); if h then h(r) end end)
    b:SetScript("OnLeave", function() local h = r:GetScript("OnLeave"); if h then h(r) end end)
  end
  return b
end
local function inCombat() return _G.InCombatLockdown and _G.InCombatLockdown() end
-- close what a failed cast leaves behind: the equip-bind popup (only that one), a stuck spell cursor, and with "busy looting" the loot window that is still open
function DW.Unstick(popupOnly)
  if _G.StaticPopup_Hide and _G.StaticPopup_Visible and _G.StaticPopup_Visible("EQUIP_BIND") then pcall(_G.StaticPopup_Hide, "EQUIP_BIND") end
  if popupOnly then return end
  if _G.SpellIsTargeting and _G.SpellIsTargeting() and _G.SpellStopTargeting then pcall(_G.SpellStopTargeting) end
  if _G.CloseLoot then pcall(_G.CloseLoot) end
  if _G.ClearCursor then pcall(_G.ClearCursor) end
end
function fill()
  if not (win and win:IsShown()) then return end
  if inCombat() then pendingFill = true; return end
  pendingFill = false
  if showIgnored then
    items = {}; win:Set(ignoredRows(), 0); win:Apply()
    for i = 1, MAXR do local b = ov[i]; if b then b:Hide() end end
    if win.footBtns and win.footBtns[1] then win.footBtns[1]:SetLabel("Back") end
    return
  end
  if win.footBtns and win.footBtns[1] then win.footBtns[1]:SetLabel("Ignored") end
  items = DW.List()
  local rows = rowsFor(items)
  for _, mr in ipairs(matRows()) do rows[#rows + 1] = mr end
  win:Set(rows, 0); win:Apply()
  local sp = spellName()
  for i = 1, MAXR do
    local b = overlay(i); local it = items[i]
    if b then
      if it and i <= MAXR and rows[i] and not rows[i].head then
        b:SetAttribute("macrotext1", "/stopspelltarget\n/cast " .. sp .. "\n/use " .. it.bag .. " " .. it.slot)
        b:SetAttribute("macrotext2", "/cast " .. sp)      -- right-click: get Disenchant ready, then left-click the item
        b.it = it
        b:Show()
      else b:Hide() end
    end
  end
  if win.empty then win.empty:SetText(DW.Enchanter() and "Nothing in your bags can be disenchanted." or "Your character does not have Enchanting.") end
end
function DW.Enchanter() return ns.Disenchant and ns.Disenchant.IsEnchanter and ns.Disenchant.IsEnchanter() end

local function watching(on)
  if on then
    ns.Ev.On("BAG_UPDATE_DELAYED", "dewin", function() fill() end)
    ns.Ev.On("PLAYER_REGEN_ENABLED", "dewin", function() if pendingFill then fill() end end)
    ns.Ev.On("UI_ERROR_MESSAGE", "dewin", function(_, a, b)      -- "You are busy looting": close the loot window the full bags left open, so the next click works
      local m = type(b) == "string" and b or (type(a) == "string" and a) or ""
      if m:lower():find("busy looting", 1, true) then DW.Unstick(false); if ns.Say then ns.Say("The loot window was still open: closed it. Click the item again.") end end
    end)
  else ns.Ev.Off("BAG_UPDATE_DELAYED", "dewin"); ns.Ev.Off("PLAYER_REGEN_ENABLED", "dewin"); ns.Ev.Off("UI_ERROR_MESSAGE", "dewin") end
end
function DW.Show()
  if not win then
    win = ns.LineWin.New({ key = "dewin", title = "Disenchant", banner = { icon = "Interface\\Icons\\INV_Enchant_Disenchant", noun = "item", b = "What your bags would turn into", tint = { .75, .55, 1 } }, w = 720, rows = MAXR + 9, grow = 2, fit = true, rh = 22, over = 40, aw = 200, empty = "Nothing in your bags can be disenchanted.", resize = false,
      foot = { { "Ignored", function() showIgnored = not showIgnored; fill() end } } })
    win:HookScript("OnHide", function() watching(false) end)
  end
  if ns.Load then pcall(ns.Load, "items") end      -- the gear comparison for the stat word and the upgrade tag
  win:Show(); win:Raise(); watching(true); fill()
end
function DW.Hide() if win then win:Hide() end end
function DW.Shown() return win and win:IsShown() or false end
function DW.Toggle() if DW.Shown() then DW.Hide() else DW.Show() end end
-- pressing the Disenchant spell (spellbook or action bar) opens it; the spell then waits for an item, and a click on a row picks it
function DW.OnSpell()
  if not (ns.Modules.IsOn("disenchant") and S.Get("disenchant", "window")) then return end
  if DW.Shown() then return end
  local ic = _G.IsCurrentSpell
  -- the Disenchant spell is waiting for an item: found by its id or its name, or as any spell that is looking for an item to act on (the cursor then shows the item pointer)
  local hit = ic and (A.Yes(ic, SPELL_ID) or A.Yes(ic, spellName()))
  if hit then DW.Show() return end
  -- any other spell that waits for an item (the cursor shows the item pointer) counts only for a character that can disenchant, and never right after an item was used:
  -- a Firestone, sharpening stone, poison or enchant scroll also makes the game wait for an item to apply it to, and that is not Disenchant. Looked at again a moment later,
  -- because the item-use hook runs after the game has already announced the change.
  if not (A.SpellKnown and A.SpellKnown(SPELL_ID)) then return end
  ns.Sched.After(.15, function()
    if DW.Shown() or (DW.itemUsedAt and _G.GetTime and _G.GetTime() - DW.itemUsedAt < 1) then return end
    if _G.SpellIsTargeting and A.Yes(_G.SpellIsTargeting) and _G.SpellCanTargetItem and A.Safe(_G.SpellCanTargetItem) and (A.Yes(ic, SPELL_ID) or A.Yes(ic, spellName())) then DW.Show() end
  end)
end
-- the press itself: an action bar button, a spellbook click or a Disenchant by name. These hooks start when this file loads (at login), not when the character is found to be an enchanter,
-- because the skills are not always known yet at that moment. Each hook only compares one name and does nothing for any other spell.
local function isDE(id) if tonumber(id) == SPELL_ID then return true end local n = id and ((_G.C_Spell and _G.C_Spell.GetSpellName and A.Safe(_G.C_Spell.GetSpellName, id)) or (ns.Api.Old.GetSpellInfo and (A.Safe(ns.Api.Old.GetSpellInfo, id)))); return type(n) == "string" and n == spellName() end
local function pressed() ns.Sched.After(.05, function() if ns.Modules.IsOn("disenchant") and S.Get("disenchant", "window") and not DW.Shown() then DW.Show() end end) end
if _G.hooksecurefunc then
  local function used() DW.itemUsedAt = _G.GetTime and _G.GetTime() or 0 end      -- an item was just used from a bag or the action bar
  if _G.C_Container and _G.C_Container.UseContainerItem then pcall(_G.hooksecurefunc, _G.C_Container, "UseContainerItem", used) end
  if _G.UseContainerItem then pcall(_G.hooksecurefunc, "UseContainerItem", used) end
  if _G.UseAction and _G.GetActionInfo then pcall(_G.hooksecurefunc, "UseAction", function(slot) local t, id = _G.GetActionInfo(slot); if t == "spell" and isDE(id) then pressed() end end) end
  if _G.CastSpellByName then pcall(_G.hooksecurefunc, "CastSpellByName", function(n) if type(n) == "string" and n:gsub("%(.*", "") == spellName() then pressed() end end) end
  if _G.CastSpell then pcall(_G.hooksecurefunc, "CastSpell", function(i, book) local n = _G.GetSpellBookItemName and _G.GetSpellBookItemName(i, book); if n == spellName() then pressed() end end) end
  if _G.C_Spell and _G.C_Spell.CastSpell then pcall(_G.hooksecurefunc, _G.C_Spell, "CastSpell", function(id) if isDE(id) then pressed() end end) end
end
ns.Ev.On("CURRENT_SPELL_CAST_CHANGED", "dewin", function() DW.OnSpell() end)
-- mats tally: a finished Disenchant cast opens a 5 second listen for your own loot messages; nothing else listens
local function onLoot(_, msg)
  if type(msg) ~= "string" or not msg:find("^You receive loot") then return end
  local link = msg:match("(|c%x+|Hitem:.-|h%[.-%]|h|r)"); if not link then return end
  local id = tonumber(link:match("|Hitem:(%d+)")); if not id then return end
  local n = tonumber(msg:match("|rx(%d+)")) or 1
  local m = mats[id]; if not m then m = { n = 0, link = link, name = link:match("%[(.-)%]") }; mats[id] = m; matOrder[#matOrder + 1] = id end
  m.n = m.n + n
  if win and win:IsShown() then fill() end
end
ns.Ev.On("UNIT_SPELLCAST_SUCCEEDED", "dewinmats", function(_, unit, _, spell)
  if unit ~= "player" or tonumber(spell) ~= SPELL_ID or not ns.Modules.IsOn("disenchant") then return end
  casts = casts + 1
  ns.Ev.On("CHAT_MSG_LOOT", "dewinmats", onLoot)
  ns.Sched.After(5, function() ns.Ev.Off("CHAT_MSG_LOOT", "dewinmats") end)
end)
function DW.MatsReport() local t = {}; for _, id in ipairs(matOrder) do t[#t + 1] = id .. "x" .. mats[id].n end return ("Disenchant mats: %d casts, %s"):format(casts, #t > 0 and table.concat(t, " ") or "none yet") end
ns.Mark("Extras/DEWin")

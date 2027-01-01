-- FishButton: one button (and, if you want, one key) that equips your fishing pole, puts on the best lure, casts, and lets the same key reel in.
-- It is a secure button, so it only changes out of combat; a macro cannot interact with the bobber, so while you are fishing the key is given back to the game's
-- Interact action (that is what reels the fish in). Mentor never changes or saves your key bindings: the keys are temporary overrides that exist only while a pole is
-- equipped and you are out of combat. Nothing runs until the Fishing module is on and a pole is in your bags or in your hand.
local ns = AzerothMentor5NS
local B = {}
ns.FishButton = B
local S, A, W = ns.Settings, ns.Api, ns.Window
local FISHING = { 7620, 7731, 7732, 18248, 33095, 51294 }
-- lures: item id, name, skill bonus, fishing skill needed
local LURES = { { 6529, "Shiny Bauble", 25, 1 }, { 6530, "Nightcrawlers", 50, 50 }, { 6811, "Aquadynamic Fish Lens", 50, 50 }, { 6532, "Bright Baubles", 75, 100 },
  { 7307, "Flesh Eating Worm", 75, 100 }, { 6533, "Aquadynamic Fish Attractor", 100, 100 } }
local AUTO = { "SHIFT-=", "CTRL-=", "ALT-=", "SHIFT-BUTTON3", "CTRL-BUTTON3", "ALT-F12", "CTRL-F12" }
local function db() AzerothMentor5DB.m = AzerothMentor5DB.m or {}; local d = AzerothMentor5DB.m.fishbutton or {}; AzerothMentor5DB.m.fishbutton = d; return d end
-- the weapons to put back are this character's own (5.0.718: they were shared between characters)
local function own() local d = db(); local g = _G.UnitGUID and _G.UnitGUID("player") or "?"; d.chars = d.chars or {}; d.chars[g] = d.chars[g] or {}; return d.chars[g] end
local function on() return ns.Modules.IsOn("fishing") and S.Get("fishing", "button") == true end
local function spellName()
  for _, id in ipairs(FISHING) do local n = A.SpellName(id); if n then return n end end
  return "Fishing"
end
local function knows() for _, id in ipairs(FISHING) do if A.SpellKnown(id) then return true end end return false end
local function count(id) return A.ItemCount(id) or 0 end
local function skill()
  if _G.GetProfessions and _G.GetProfessionInfo then
    local list = { A.Safe(_G.GetProfessions) }
    for i = 1, 6 do
      local idx = list[i]
      if type(idx) == "number" then
        local ok, name, _, rank, _, _, _, line = pcall(_G.GetProfessionInfo, idx)   -- pcall: A.Safe keeps only four results
        if not ok then name, rank, line = nil, nil, nil end
        if type(rank) == "number" and (line == 356 or name == "Fishing") then return rank end
      end
    end
  end
  return 1
end
local function isPole(id)
  if not id then return false end
  local f = _G.C_Item and C_Item.GetItemInfoInstant or ns.Api.Old.GetItemInfoInstant
  if type(f) ~= "function" then return false end
  local ok, _, _, _, _, _, class, sub = pcall(f, id)    -- (A.Safe keeps only four results; the class is the sixth)
  return ok and class == 2 and sub == 20
end
local function equippedPole() local id = A.Safe(_G.GetInventoryItemID, "player", 16); if id and isPole(id) then return id end end
local function bagPole()
  local found
  A.EachBagSlot(function(_, _, info) if not found and info.id and isPole(info.id) then found = info.id end end)
  return found
end
local function hasLure() local a = A.Safe(_G.GetWeaponEnchantInfo); return a == true or a == 1 end
local function bestLure(sk)
  local pk = db().pick
  if pk then for _, l in ipairs(LURES) do if l[1] == pk and sk >= l[4] and count(l[1]) > 0 then return l end end end
  local best
  for _, l in ipairs(LURES) do if sk >= l[4] and count(l[1]) > 0 and (not best or l[3] > best[3]) then best = l end end
  return best
end
-- remember what you were holding before the pole went on, so one click can put it back
function B.Track()
  if A.InCombat() or equippedPole() then return end
  local m, o = A.Safe(_G.GetInventoryItemID, "player", 16), A.Safe(_G.GetInventoryItemID, "player", 17)
  if m or o then own().last = { main = m, off = o } end
end
-- what one press does now: "learn" | "reel" | "equip" | "nopole" | "lure" | "cast"
function B.Plan()
  if not knows() then return "learn" end
  local ch = A.Safe(_G.UnitChannelInfo, "player")
  if type(ch) == "string" and (ch == spellName() or ch:find("Fishing", 1, true)) then return "reel" end
  if not equippedPole() then local bp = bagPole(); if bp then return "equip", bp end return "nopole" end
  if S.Get("fishing", "lure") ~= false and not db().skip and not hasLure() then local l = bestLure(skill()); if l then return "lure", l end end
  return "cast"
end
local LABEL = { equip = "Equip pole", lure = "Put on lure", cast = "Cast", reel = "Reel in", learn = "Learn Fishing", nopole = "No pole" }
function B.Macro()
  local plan, arg = B.Plan()
  if plan == "equip" then return "/equipslot 16 item:" .. arg, plan end
  if plan == "lure" then return "/use item:" .. arg[1] .. "\n/use 16", plan end
  if plan == "cast" then return "/cast " .. spellName(), plan end
  return "/stopmacro", plan    -- reel: a macro cannot interact with the bobber and casting again would pull it in; learn / nopole: nothing to do
end
function B.RestoreMacro()
  local l = own().last; if not (l and (l.main or l.off)) then return nil end
  local m = {}
  if l.main then m[#m + 1] = "/equipslot 16 item:" .. l.main end
  if l.off then m[#m + 1] = "/equipslot 17 item:" .. l.off end
  return table.concat(m, "\n")
end
-- the keys that fish: the game's own Interact key(s), plus a spare unused one only when there is no Interact key
function B.Keys()
  local out, seen = {}, {}
  local function add(k, why) if type(k) == "string" and k ~= "" and not seen[k] then seen[k] = true; out[#out + 1] = { key = k, why = why } end end
  local mine = S.Get("fishing", "key")
  if type(mine) == "string" and mine:match("%S") then add((mine:gsub("%s", ""):upper()), "your key") end
  if #out == 0 and S.Get("fishing", "interact") ~= false then local k1, k2 = A.Safe(_G.GetBindingKey, "INTERACTTARGET"); add(k1, "game Interact key"); add(k2, "game Interact key") end
  if #out == 0 then
    local c = db()
    if c.autoKey then add(c.autoKey, "picked by Mentor")
    else for _, k in ipairs(AUTO) do local a = A.Safe(_G.GetBindingAction, k); if a == nil or a == "" then c.autoKey = k; add(k, "picked by Mentor"); break end end end
  end
  return out
end
function B.KeyText() local t = {}; for _, k in ipairs(B.Keys()) do t[#t + 1] = k.key end return #t > 0 and table.concat(t, ", ") or "none" end

-- ---------- the secure button and the window around it ----------
local bar, btn, owner
local function barIcon()
  local t = _G.GetInventoryItemTexture and A.Safe(_G.GetInventoryItemTexture, "player", 16)
  if equippedPole() and t then return t end
  local bp = bagPole()
  local f = _G.C_Item and _G.C_Item.GetItemIconByID or ns.Api.Old.GetItemIcon
  local i = bp and f and A.Safe(f, bp)
  return i or "Interface\\Icons\\Trade_Fishing"
end
-- a 1 px frame around a button (4.6 chrome, drawn in the 5.0 theme)
local function chrome(f)
  f.edge = W.fill(f, "BACKGROUND", "line"); f.edge:SetPoint("TOPLEFT", -1, 1); f.edge:SetPoint("BOTTOMRIGHT", 1, -1)
  f.bg = W.fill(f, "BORDER", "bg"); f.bg:SetAllPoints()
  f.hl = f:CreateTexture(nil, "HIGHLIGHT"); f.hl:SetAllPoints(); f.hl:SetColorTexture(1, 1, 1, .08)
end
local function framedIcon(f, size)
  f.iconBd = W.fill(f, "ARTWORK", { 0, 0, 0 }); f.iconBd:SetSize(size + 2, size + 2)
  f.icon = f:CreateTexture(nil, "OVERLAY"); f.icon:SetSize(size, size); f.icon:SetTexCoord(.07, .93, .07, .93)
end
local function ensure()
  if bar then return end
  owner = CreateFrame("Frame", nil, UIParent)
  btn = CreateFrame("Button", "AM5FishButton", UIParent, "SecureActionButtonTemplate")   -- the key presses this one
  btn:SetSize(1, 1); btn:SetPoint("CENTER"); btn:RegisterForClicks("AnyDown", "AnyUp"); btn:SetAttribute("type", "macro"); btn:SetAttribute("macrotext", "/stopmacro")
  bar = CreateFrame("Button", "AM5FishBar", UIParent, "SecureActionButtonTemplate")
  bar:SetFrameStrata("MEDIUM"); bar:SetSize(214, 36)
  local p = db().bar
  if type(p) == "table" and p.x then bar:SetPoint(p.point or "CENTER", UIParent, p.rel or "CENTER", p.x, p.y) else bar:SetPoint("CENTER", UIParent, "CENTER", 0, -160) end
  bar:RegisterForClicks("AnyDown", "AnyUp"); bar:SetAttribute("type1", "macro"); bar:SetAttribute("macrotext1", "/stopmacro")
  chrome(bar)
  bar.accent = W.fill(bar, "OVERLAY", "accent"); bar.accent:SetPoint("TOPLEFT", 1, -1); bar.accent:SetPoint("BOTTOMLEFT", 1, 1); bar.accent:SetWidth(3)
  framedIcon(bar, 26); bar.icon:SetPoint("LEFT", 9, 0); bar.iconBd:SetPoint("CENTER", bar.icon, "CENTER")
  bar.fs = W.text(bar, "GameFontNormal", "text"); bar.fs:SetPoint("TOPLEFT", bar.icon, "TOPRIGHT", 8, -1); bar.fs:SetPoint("RIGHT", -6, 0); bar.fs:SetJustifyH("LEFT"); bar.fs:SetWordWrap(false)
  bar.sub = W.text(bar, "GameFontHighlightSmall", "dim"); bar.sub:SetPoint("BOTTOMLEFT", bar.icon, "BOTTOMRIGHT", 8, 1); bar.sub:SetPoint("RIGHT", -6, 0); bar.sub:SetJustifyH("LEFT"); bar.sub:SetWordWrap(false)
  -- put your weapons back
  local rb = CreateFrame("Button", "AM5FishRestore", bar, "SecureActionButtonTemplate")
  rb:SetSize(36, 36); rb:SetPoint("LEFT", bar, "RIGHT", 4, 0); rb:RegisterForClicks("AnyDown", "AnyUp"); rb:SetAttribute("type1", "macro"); rb:SetAttribute("macrotext1", "/stopmacro")
  chrome(rb); framedIcon(rb, 24); rb.icon:SetPoint("CENTER"); rb.iconBd:SetPoint("CENTER")
  rb:SetScript("OnEnter", function(s)
    if not GameTooltip then return end
    local l = own().last or {}
    local function nm(id) local n = id and A.Safe(ns.Api.Old.GetItemInfo, id); return type(n) == "string" and n or "your item" end
    GameTooltip:SetOwner(s, "ANCHOR_TOP"); GameTooltip:AddLine("Mentor: put your gear back", 1, 1, 1)
    GameTooltip:AddLine("Takes the fishing pole off and puts back " .. (l.main and nm(l.main) or "nothing in the main hand") .. (l.off and (" and " .. nm(l.off)) or "") .. ".", .8, .8, .8, true)
    GameTooltip:Show()
  end)
  rb:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
  bar.restore = rb
  -- a button that brings the fishing window back (Esc or the x can close it)
  local pb = CreateFrame("Button", nil, bar); pb:SetSize(36, 36); pb:SetPoint("LEFT", rb, "RIGHT", 4, 0); pb:RegisterForClicks("AnyUp")
  chrome(pb); framedIcon(pb, 24); pb.icon:SetPoint("CENTER"); pb.iconBd:SetPoint("CENTER"); pb.icon:SetTexture("Interface\\Icons\\INV_Misc_Book_09")
  pb:SetScript("OnClick", function() if ns.FishPanel then ns.FishPanel.Open() end end)
  pb:SetScript("OnEnter", function(s) if GameTooltip then GameTooltip:SetOwner(s, "ANCHOR_TOP"); GameTooltip:AddLine("Mentor: fishing window", 1, 1, 1); GameTooltip:AddLine("Opens the fishing window again (catches, value, lure).", .8, .8, .8, true); GameTooltip:Show() end end)
  pb:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
  pb:Hide(); bar.panelB = pb
  bar:SetMovable(true); bar:SetClampedToScreen(true); bar:RegisterForDrag("LeftButton")
  bar:SetScript("OnDragStart", function(s) if not A.InCombat() then s.am5drag = true; A.Drag(s) end end)
  local function dragDone(s)
    s:StopMovingOrSizing()
    local point, _, rel, x, y = s:GetPoint(); db().bar = { point = point, rel = rel, x = x, y = y }
  end
  bar.dragDone = dragDone
  bar:SetScript("OnDragStop", function(s) if not s.am5drag then return end s.am5drag = nil; if A.InCombat() then s.pendingStop = true else dragDone(s) end end)      -- the bar is a secure button: the game refuses to stop its move in combat (and logs "blocked"), so that waits until combat ends
  bar:SetScript("OnEnter", function(s)
    if not GameTooltip then return end
    local sk = skill(); local bl = bestLure(sk)
    GameTooltip:SetOwner(s, "ANCHOR_TOP"); GameTooltip:AddLine("Mentor: fishing", 1, 1, 1)
    GameTooltip:AddLine(("Skill %s. Lure: %s."):format(tostring(sk), hasLure() and "on" or (bl and (bl[2] .. " ready") or "none in bags")), .8, .8, .8, true)
    GameTooltip:AddLine("Click: does the next step (equip a pole, put on your best lure, cast). While the bobber is out, press " .. B.KeyText() .. " to reel in.", .8, .8, .8, true)
    GameTooltip:AddLine("If the key does not reel in: Options > Controls > Enable Interact Key.", 1, .8, .2, true)
    GameTooltip:AddLine("Drag to move. Fishing key: Fishing page, Fishing key.", .6, .6, .6, true)
    GameTooltip:Show()
  end)
  bar:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
end
local COL = { cast = { .25, .75, .4 }, lure = { .35, .6, 1 }, reel = { 1, .72, .15 }, equip = { .25, .75, .4 }, learn = { .6, .6, .6 }, nopole = { .6, .6, .6 } }
local function paintBar(plan, m)
  local equipped = equippedPole() ~= nil
  local want = S.Get("fishing", "window") ~= false and knows() and (equipped or bagPole())
  if not want then if bar then bar:Hide() end return end
  ensure()
  local col = COL[plan] or COL.cast
  bar.icon:SetTexture(barIcon())
  if equipped then
    bar.fs:Show(); bar.sub:Show(); bar.accent:Show()
    local txt = LABEL[plan] or "Cast"
    if plan == "reel" then local ks = B.Keys()[1]; txt = "Reel in: press " .. (ks and ks.key or "Interact") end
    bar.fs:SetText(txt)
    local sk = skill(); local bl = bestLure(sk)
    bar.sub:SetText(("Skill %s  -  %s"):format(tostring(sk), hasLure() and "lure on" or (bl and (bl[2] .. " ready") or "no lure")))
    local need = 9 + 26 + 8 + math.max(bar.fs:GetStringWidth() or 0, bar.sub:GetStringWidth() or 0) + 12
    bar:SetSize(math.max(214, math.ceil(need)), 36)
    bar.accent:SetColorTexture(col[1], col[2], col[3], 1)
    bar.icon:ClearAllPoints(); bar.icon:SetPoint("LEFT", 9, 0)
  else
    bar:SetSize(40, 40); bar.fs:Hide(); bar.sub:Hide(); bar.accent:Hide()   -- just the icon: click to equip the pole
    bar.icon:ClearAllPoints(); bar.icon:SetPoint("CENTER")
  end
  bar:SetAttribute("macrotext1", m)
  local l = own().last; local rb = bar.restore
  if equipped and l and (l.main or l.off) and S.Get("fishing", "restore") ~= false then
    local ic = l.main and ns.Api.Old.GetItemIcon and A.Safe(ns.Api.Old.GetItemIcon, l.main) or (l.off and ns.Api.Old.GetItemIcon and A.Safe(ns.Api.Old.GetItemIcon, l.off))
    rb.icon:SetTexture(ic or "Interface\\Icons\\INV_Sword_04")
    rb:SetAttribute("macrotext1", B.RestoreMacro() or "/stopmacro"); rb:Show()
  else rb:Hide() end
  bar:Show(); B.PanelBtn()
end
-- the game's Interact key must be switched on for it to reach the bobber (soft targeting); auto-loot while a pole is equipped (both from 4.6)
local function cvars()
  local d = db()
  if _G.GetCVar and _G.SetCVar and equippedPole() then      -- whichever key you use, reeling in goes through the game's Interact, so the switch is turned on for you while a pole is held
    local cur = A.Safe(_G.GetCVar, "SoftTargetInteract")
    if cur ~= nil and cur ~= "3" and not d.softSet then d.softSet = cur; pcall(_G.SetCVar, "SoftTargetInteract", "3") end
  elseif d.softSet and _G.SetCVar and not equippedPole() then pcall(_G.SetCVar, "SoftTargetInteract", d.softSet); d.softSet = nil end
  -- the bobber floats well past the game's normal interact distance (10 yards): while a pole is on, the reach is raised so the Interact key finds it; your own value comes back when the pole comes off
  if _G.GetCVar and _G.SetCVar then
    local rng = A.Safe(_G.GetCVar, "SoftTargetInteractRange")
    if equippedPole() then
      if rng ~= nil and (tonumber(rng) or 0) < 40 and not d.rangeSet then d.rangeSet = rng; pcall(_G.SetCVar, "SoftTargetInteractRange", "40") end
    elseif d.rangeSet then pcall(_G.SetCVar, "SoftTargetInteractRange", d.rangeSet); d.rangeSet = nil end
  end
  if S.Get("fishing", "autoloot") == true and _G.GetCVar and _G.SetCVar then
    local want = equippedPole() and "1"
    local saved = d.lootSet
    if want and not saved then d.lootSet = A.Safe(_G.GetCVar, "autoLootDefault") or "0"; pcall(_G.SetCVar, "autoLootDefault", "1")
    elseif not want and saved then pcall(_G.SetCVar, "autoLootDefault", saved); d.lootSet = nil end
  elseif d.lootSet and _G.SetCVar then pcall(_G.SetCVar, "autoLootDefault", d.lootSet); d.lootSet = nil end
end
-- the open-window button shows only while the fishing window is closed
function B.PanelBtn()
  local pb = bar and bar.panelB; if not pb then return end
  local want = S.Get("fishing", "panel") ~= false and S.Get("fishing", "log") ~= false and not (ns.FishPanel and ns.FishPanel.Shown()) and (bar.restore:IsShown() or equippedPole() ~= nil)
  pb:SetShown(want and true or false)
end
function B.Refresh()
  if bar and bar.pendingStop and not A.InCombat() then bar.pendingStop = nil; pcall(bar.dragDone, bar) end
  if ns.FishPanel then ns.FishPanel.Paint() end
  if not on() then
    if owner and not A.InCombat() then pcall(_G.ClearOverrideBindings, owner) end
    if bar and not A.InCombat() then bar:Hide() end
    return
  end
  if A.InCombat() then B.dirty = true; return end
  B.Track()
  local m, plan = B.Macro()
  B.macro, B.plan = m, plan
  ensure()
  pcall(paintBar, plan, m)
  pcall(cvars)
  -- keys: only while a pole is equipped; reel in with Interact while the line is out
  pcall(_G.ClearOverrideBindings, owner)
  if not equippedPole() then return end
  btn:SetAttribute("macrotext", m)
  for _, k in ipairs(B.Keys()) do
    if plan == "reel" then pcall(_G.SetOverrideBinding, owner, true, k.key, "INTERACTTARGET")
    else pcall(_G.SetOverrideBindingClick, owner, true, k.key, "AM5FishButton") end
  end
end
function B.Status()
  local rng = _G.GetCVar and A.Safe(_G.GetCVar, "SoftTargetInteractRange"); local sti = _G.GetCVar and A.Safe(_G.GetCVar, "SoftTargetInteract"); local al = _G.GetCVar and A.Safe(_G.GetCVar, "autoLootDefault")
  return ("interact cvar %s, reach %s, auto-loot cvar %s | button %s, plan %s, key(s) %s, pole equipped %s, pole in bags %s, Fishing known %s, macro: %s"):format(tostring(sti), tostring(rng), tostring(al), on() and "ON" or "off", tostring(B.plan or B.Plan()), B.KeyText(),
    tostring(equippedPole() ~= nil), tostring(bagPole() ~= nil), tostring(knows()), (B.macro or ""):gsub("\n", " / "))
end
local EV = { "PLAYER_EQUIPMENT_CHANGED", "BAG_UPDATE_DELAYED", "UNIT_SPELLCAST_CHANNEL_START", "UNIT_SPELLCAST_CHANNEL_STOP", "PLAYER_REGEN_ENABLED", "UNIT_INVENTORY_CHANGED" }
function B.OnLogin()
  for _, e in ipairs(EV) do
    local unitEv = e:find("^UNIT_")
    local fn = function(_, unit) if unitEv and unit and unit ~= "player" then return end if unitEv and ns.FishExtras then ns.FishExtras.OnChannel(e) end ns.Ev.Coalesce("fishbutton", 0.3, B.Refresh) end
    if unitEv then ns.Ev.OnUnit(e, "player", "fishbutton", fn) else ns.Ev.On(e, "fishbutton", fn) end
  end
  B.Refresh()
end
-- what the fishing panel needs
function B.Skill() return skill() end
function B.Knows() return knows() end
function B.Pole() return equippedPole() ~= nil end
function B.CastMacro() return "/cast " .. spellName() end
function B.Wanted(sk) return bestLure(sk or skill()) end
function B.LureList()
  local out, sk = {}, skill()
  for _, l in ipairs(LURES) do
    local n = count(l[1])
    if n > 0 then out[#out + 1] = { id = l[1], name = l[2], bonus = l[3], needs = l[4], n = n, ok = sk >= l[4], icon = (ns.Api.Old.GetItemIcon and A.Safe(ns.Api.Old.GetItemIcon, l[1])) or "Interface\\Icons\\INV_Misc_Orb_03" } end
  end
  return out
end
function B.SetLure(id) db().pick = id; db().skip = nil; B.Refresh() end
function B.Skip(on) db().skip = on and true or nil; B.Refresh() end
function B.Skipping() return db().skip == true end
function B.Show()
  ns.Load("helpers"); S.Set("fishing", "button", true); B.Refresh()
  if ns.FishPanel and S.Get("fishing", "panel") ~= false then ns.FishPanel.Paint(true) end
end
-- key capture (from 4.6 Fishing.lua): press the key or a mouse button; Esc cancels, Delete clears. It hides itself before it calls back and gives the keyboard up after ten seconds at most.
local cap
function B.CaptureKey(done)
  if not cap then
    cap = CreateFrame("Frame", "AM5FishKeyCapture", UIParent); cap:SetSize(300, 70); cap:SetPoint("CENTER"); cap:SetClampedToScreen(true); cap:SetFrameStrata("FULLSCREEN_DIALOG"); cap:EnableMouse(true); cap:Hide()
    cap.bg = W.fill(cap, "BACKGROUND", { 0, 0, 0 }, .9); cap.bg:SetAllPoints()
    cap.fs = W.text(cap, "GameFontNormal", "text"); cap.fs:SetPoint("CENTER"); cap.fs:SetWidth(280)
    cap.fs:SetText("Press the key (or mouse button) for fishing.\nEsc cancels, Delete clears.")
    local function take(key)
      cap:EnableKeyboard(false); cap:Hide()
      if cap.done then local f = cap.done; cap.done = nil; ns.Try("fishing key", f, key) end
    end
    cap:SetScript("OnKeyDown", function(_, k)
      if k == "LSHIFT" or k == "RSHIFT" or k == "LCTRL" or k == "RCTRL" or k == "LALT" or k == "RALT" then return end
      if k == "ESCAPE" then cap.done = nil; cap:EnableKeyboard(false); cap:Hide(); return end
      if k == "DELETE" then take(""); return end
      local p = ((_G.IsAltKeyDown and _G.IsAltKeyDown()) and "ALT-" or "") .. ((_G.IsControlKeyDown and _G.IsControlKeyDown()) and "CTRL-" or "") .. ((_G.IsShiftKeyDown and _G.IsShiftKeyDown()) and "SHIFT-" or "")
      take(p .. k)
    end)
    cap:SetScript("OnMouseDown", function(_, b) if b == "MiddleButton" then take("BUTTON3") elseif b == "Button4" then take("BUTTON4") elseif b == "Button5" then take("BUTTON5") end end)
    cap:SetScript("OnHide", function(s) s:EnableKeyboard(false) end)
  end
  cap.done = done or function(k) S.Set("fishing", "key", k or ""); B.Refresh() end
  cap:Show(); cap:EnableKeyboard(true)
  ns.Sched.After(10, function() if cap and cap:IsShown() then cap.done = nil; cap:Hide() end end)
end
ns.Mark("Helpers/FishButton")

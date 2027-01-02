-- Health items (ported from the 4.6 Healing): one button and one key that use a healthstone first, then your health potions, in the order you choose.
-- Every press is one item use by you (a secure button). The button holds one macro line per item and moves to the next line after each press inside the game's
-- secure code, so the order keeps working in combat; out of combat it starts again at the first item. Nothing here is used automatically.
local ns = AzerothMentor5NS
local S, A, W = ns.Settings, ns.Api, ns.Window
-- 5.0.285: one builder, three buttons: Health items (healthstone, potions), Mana items (mana potions, gems, runes, drinks) and Food (everything you eat).
-- Each takes its items from your bags by itself and has its own order / skip window (right-click the button).
-- 5.0.345: border and name colour by kind: health red, mana and drinks blue, food green
local COLS = { heal = { .9, .3, .3 }, manaitems = { .35, .6, 1 }, food = { .4, .85, .4 } }
local function build(cfg)
local H = {}
ns[cfg.api] = H
H.Label, H.Mod = cfg.label, cfg.mod
local MOD = cfg.mod
local BTN = cfg.btn
local ACTION = "CLICK " .. BTN .. ":LeftButton"
local function itemIcon(id)   -- GetItemIcon can answer nothing for an item the game has not cached yet; the instant lookup and C_Item do not need the cache
  local ic = ns.Api.Old.GetItemIcon and A.Safe(ns.Api.Old.GetItemIcon, id)
  if not ic and _G.C_Item and _G.C_Item.GetItemIconByID then ic = A.Safe(_G.C_Item.GetItemIconByID, id) end
  if not ic then local _, _, _, _, tex = A.ItemFast(id); ic = tex end
  return ic or "Interface\\Icons\\INV_Misc_QuestionMark"
end
local function get(k) return S.Get(MOD, k) end
local function db() AzerothMentor5DB.m = AzerothMentor5DB.m or {}; local d = AzerothMentor5DB.m[MOD] or {}; AzerothMentor5DB.m[MOD] = d; return d end
local function isStr(x) return type(x) == "string" and x ~= "" and not A.IsSecret(x) end
local function say(t) if ns.Say then ns.Say(t) end end

-- another addon or one of your own macros already uses a healthstone or health potion
function H.MacroDoes()
  if not (_G.GetNumMacros and _G.GetMacroBody) then return false end
  local a, c = A.Safe(_G.GetNumMacros); a, c = tonumber(a) or 0, tonumber(c) or 0
  local function scan(from, to)
    for i = from, to do
      local b = A.Safe(_G.GetMacroBody, i)
      if isStr(b) then for _, w in ipairs(cfg.macroWords or {}) do if b:find(w, 1, true) then return true end end end
    end
  end
  return scan(1, a) or scan(121, 120 + c)
end
function H.Other()
  if not get("defer") then return nil end
  if cfg.detect and ns.Detect and ns.Detect.First then local f = ns.Detect.First(cfg.detect); if f then return f end end
  return nil
end

local waiting, tries = 0, 0      -- 5.0.732: items whose name the game had not loaded yet when the bags were read
local function bagItems()
  waiting = 0
  local custom = {}; for _, e in ipairs(db().custom or {}) do custom[e] = true end
  local seen, list = {}, {}
  A.EachBagSlot(function(_, _, info)
    local id = info.id or tonumber(tostring(info.link or ""):match("item:(%d+)"))
    if id and not seen[id] then
      local i = A.ItemInfo(info.link or id)
      if not i then local _, _, _, _, _, cl = A.ItemFast(id); if cl == nil or cl == 0 then waiting = waiting + 1 end end      -- a consumable without its name yet
      if i and isStr(i.name) then
        local kind = cfg.classify(i)
        if not kind and (custom[id] or custom[i.name]) then kind = "custom" end
        if kind then
          local cnt = A.ItemCount(id)
          if cnt > 0 then seen[id] = true; list[#list + 1] = { id = id, name = i.name, count = cnt, kind = kind, lvl = tonumber(i.minLevel) or 0 } end
        end
      end
    end
  end)
  return list
end
function H.Ordered() local o = db().order; return o and #o > 0 or false end
-- the list in the order the button uses it: your own order first, then healthstone, strongest potion, your extra items. Returns used, all
function H.List()
  local d = db(); local items = bagItems()
  d.names = d.names or {}
  for _, it in ipairs(items) do d.names[it.id] = it.name end
  local pos = {}; for i, id in ipairs(d.order or {}) do pos[id] = i end
  local low = get("weakFirst")
  local function key(it)
    if pos[it.id] then return pos[it.id] end
    local base = cfg.rank(it, low)
    return 1000 + base
  end
  table.sort(items, function(a, b) local ka, kb = key(a), key(b); if ka ~= kb then return ka < kb end return a.id < b.id end)
  local use = {}
  for _, it in ipairs(items) do if not (d.off and d.off[it.id]) then use[#use + 1] = it end end
  return use, items
end

-- ---------- the button ----------
local btn
local function makeSecure()
  if btn then return btn end
  local ok, b = pcall(CreateFrame, "Button", BTN, _G.UIParent, "SecureActionButtonTemplate,SecureHandlerBaseTemplate")
  if not ok or not b then ok, b = pcall(CreateFrame, "Button", BTN, _G.UIParent, "SecureActionButtonTemplate") end
  if not ok or not b then return nil end
  btn = b
  b:SetSize(40, 40); b:SetPoint("BOTTOM", _G.UIParent, "BOTTOM", cfg.dx, 150)   -- off the middle of the screen: a click-taking button there blocks turning with the mouse
  b:RegisterForClicks("AnyDown", "AnyUp"); b:SetAttribute("type1", "macro"); b:SetAttribute("macrotext1", "/stopmacro")
  b:SetAttribute("idx", 1); b:SetAttribute("count", 0)
  if _G.SecureHandlerWrapScript then
    pcall(_G.SecureHandlerWrapScript, b, "OnClick", b,
      [[ local i = self:GetAttribute("idx") or 1; local m = self:GetAttribute("m" .. i); if m then self:SetAttribute("macrotext1", m) end ]],
      [[ if not down then local i = self:GetAttribute("idx") or 1; local n = self:GetAttribute("count") or 1; i = i + 1; if i > n then i = 1 end; self:SetAttribute("idx", i) end ]])
  end
  return b
end
_G["BINDING_NAME_" .. ACTION] = cfg.bindName

local function coolOf(id)
  local f = (_G.C_Container and _G.C_Container.GetItemCooldown) or _G.GetItemCooldown
  if not f then return 0, 0 end
  local s, d = A.Safe(f, id)
  return tonumber(s) or 0, tonumber(d) or 0
end
local visual
local function fillTex(f, layer) local t = f:CreateTexture(nil, layer or "BACKGROUND"); t:SetTexture("Interface\\Buttons\\WHITE8X8"); return t end
local function makeVisual()
  if visual then return end
  local b = makeSecure(); if not b then return end
  b.bg = fillTex(b); b.bg:SetAllPoints(); b.bg:SetVertexColor(.06, .07, .09, .94)
  b.bd = {}
  for i = 1, 4 do b.bd[i] = fillTex(b, "OVERLAY"); local c = COLS[cfg.mod] or { .25, .55, .3 }; b.bd[i]:SetVertexColor(c[1], c[2], c[3], 1) end
  b.bd[1]:SetPoint("TOPLEFT"); b.bd[1]:SetPoint("TOPRIGHT"); b.bd[1]:SetHeight(1)
  b.bd[2]:SetPoint("BOTTOMLEFT"); b.bd[2]:SetPoint("BOTTOMRIGHT"); b.bd[2]:SetHeight(1)
  b.bd[3]:SetPoint("TOPLEFT"); b.bd[3]:SetPoint("BOTTOMLEFT"); b.bd[3]:SetWidth(1)
  b.bd[4]:SetPoint("TOPRIGHT"); b.bd[4]:SetPoint("BOTTOMRIGHT"); b.bd[4]:SetWidth(1)
  b.icon = b:CreateTexture(nil, "ARTWORK"); b.icon:SetSize(30, 30); b.icon:SetPoint("CENTER"); b.icon:SetTexCoord(.07, .93, .07, .93)
  b.cnt = b:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall"); b.cnt:SetPoint("BOTTOMRIGHT", -3, 3)
  b.nm = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); b.nm:SetPoint("TOP", b, "BOTTOM", 0, -1)
  do local c = COLS[cfg.mod]; if c then b.nm:SetTextColor(c[1], c[2], c[3]) end end
  b.nm:SetWidth(50); b.nm:SetWordWrap(false); b.nm:SetJustifyH("CENTER")      -- 5.0.287: long names are cut to the button, so buttons side by side never overlap (the tooltip has the full name)
  b.hl = b:CreateTexture(nil, "HIGHLIGHT"); b.hl:SetAllPoints(); b.hl:SetColorTexture(1, 1, 1, .1)
  pcall(function() b.cd = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate"); b.cd:SetAllPoints(b.icon) end)
  b:SetMovable(true); b:SetClampedToScreen(true); b:RegisterForDrag("LeftButton")
  b:SetScript("OnDragStart", function(s) if not A.InCombat() and not get("locked") then s.am5drag = true; A.Drag(s) end end)
  b:SetScript("OnDragStop", function(s) if not s.am5drag then return end s:StopMovingOrSizing(); s.am5drag = nil; local p, _, r, x, y = s:GetPoint(); db().pos = { p = p, r = r, x = x, y = y } end)
  b:HookScript("OnClick", function(_, which) if which == "RightButton" then H.Order() end end)
  b:HookScript("PostClick", function() ns.Sched.After(.1, function() H.Paint() end) end)
  -- 5.0.814: the button shows the item's own tooltip (what it gives, its cooldown, and what other features add to it), then Mentor's part: what a click does, how much of you it fills, what comes after it
  local GOLDT, GRN, GRY = { 1, .82, .3 }, { .5, .95, .55 }, { .6, .6, .65 }
  local function tip(s)
    local GT = _G.GameTooltip; if not GT then return end
    local use = H.List(); local nxt = tonumber((s:GetAttribute("idx"))) or 1; if nxt > #use then nxt = 1 end
    local it = use[nxt]; local full = get("itemTip") ~= false
    GT:SetOwner(s, "ANCHOR_TOP")
    if it and full then
      local bag, slot; A.EachBagSlot(function(bg, sl, info) if not bag and info and info.id == it.id then bag, slot = bg, sl end end)
      local ok = bag and GT.SetBagItem and pcall(GT.SetBagItem, GT, bag, slot)      -- from the bag: the game adds the cooldown that is running
      if not ok or (tonumber(GT:NumLines()) or 0) == 0 then if not pcall(GT.SetHyperlink, GT, "item:" .. it.id) then GT:SetText(it.name, 1, 1, 1) end end
      GT:AddLine(" ")
    else GT:AddLine("Mentor: " .. cfg.label:lower(), 1, 1, 1); if it then GT:AddDoubleLine(it.name, "x" .. it.count, 1, 1, .4, 1, 1, 1) end end
    if not it then GT:AddLine(cfg.none .. " in your bags.", .8, .8, .8, true)
    else
      local food = it.kind == "food" or it.kind == "drink" or MOD == "food"
      local x = ns.UseMenu and ns.UseMenu.Facts and A.Safe(ns.UseMenu.Facts, it.id); local t = {}
      if type(x) == "table" then
        local hm, mm = A.Num(A.Safe(_G.UnitHealthMax, "player")), A.Num(A.Safe(_G.UnitPowerMax, "player", 0))
        if x.hp and hm and hm > 0 then t[#t + 1] = ("%d%% health"):format(math.min(100, x.hp / hm * 100 + .5)) end
        if x.mp and mm and mm > 0 then t[#t + 1] = ("%d%% mana"):format(math.min(100, x.mp / mm * 100 + .5)) end
      end
      GT:AddDoubleLine("Click: " .. (it.kind == "drink" and "drink it" or food and "eat it" or "use it") .. (food and A.InCombat() and " (not in a fight)" or ""), #t > 0 and ("fills " .. table.concat(t, ", ")) or ("x" .. it.count), GRN[1], GRN[2], GRN[3], .8, .83, .9)
      if #use > 1 then
        local t = {}; for k = 1, math.min(3, #use - 1) do local e = use[(nxt - 1 + k) % #use + 1]; t[#t + 1] = e.name .. " x" .. e.count end
        GT:AddLine("Next press: " .. table.concat(t, ", ") .. (#use > 4 and (" +" .. (#use - 4)) or ""), .8, .8, .8, true)
      end
    end
    local k1 = _G.GetBindingKey and A.Safe(_G.GetBindingKey, ACTION)
    -- 5.0.815 compact: the key and two words; how the button works waits behind Shift
    local has = type(k1) == "string" and k1 ~= ""; local mk = get("menu"); local mw = mk == "ctrl" and "Ctrl" or mk == "shift" and "Shift" or nil
    if _G.IsShiftKeyDown and _G.IsShiftKeyDown() then
      GT:AddLine(has and ("Key: " .. k1) or ("No key yet: Set key in the " .. cfg.label .. " settings."), GRY[1], GRY[2], GRY[3], true)
      if mw then GT:AddLine(mw .. ": a menu of everything you carry.", GRY[1], GRY[2], GRY[3], true) end
      GT:AddLine("Right-click: order, turn items on or off. Drag: move.", GRY[1], GRY[2], GRY[3], true)
    else GT:AddDoubleLine(has and ("Key: " .. k1) or "No key", (mw == "Ctrl" and "Ctrl: menu  " or "") .. "Shift: " .. (mw == "Shift" and "menu" or "help"), GRY[1], GRY[2], GRY[3], GRY[1], GRY[2], GRY[3]) end
    GT.am5more = true
    GT:Show(); s.tipN = tonumber(GT:NumLines()) or 0
  end
  H.Tip = tip
  local function mine(s) local GT = _G.GameTooltip; return GT and GT:IsShown() and GT:GetOwner() == s and GT end
  b:SetScript("OnEnter", function(s)
    if ns.UseMenu and ns.UseMenu.Enter(H, s) then return end
    tip(s)
    -- 5.0.420: wrapped lines are measured after the first Show, so the box was a line too short; sized again a moment later. When the item's data arrives late the game rebuilds its tooltip without Mentor's lines: then it is written once more
    ns.Sched.After(0, function() local GT = mine(s); if GT then GT:Show() end end)
    ns.Sched.After(.4, function() local GT = mine(s); if GT and (tonumber(GT:NumLines()) or 0) < (s.tipN or 0) then tip(s); ns.Sched.After(0, function() local g = mine(s); if g then g:Show() end end) end end)
  end)
  b:HookScript("PostClick", function(s) ns.Sched.After(.15, function() if mine(s) then tip(s) end end) end)      -- after a press it shows the item that is next now
  b:SetScript("OnLeave", function() if ns.UseMenu then ns.UseMenu.Leave() end if _G.GameTooltip then GameTooltip:Hide() end end)
  visual = true
end
local function defaultPlace()
  btn:ClearAllPoints()
  local prev = cfg.after and ns[cfg.after] and ns[cfg.after].Button and ns[cfg.after].Button()
  if prev then btn:SetPoint("LEFT", prev, "RIGHT", 10, 0)      -- 5.0.285: until you move it, it sits right beside the button before it
  else btn:SetPoint("BOTTOM", _G.UIParent, "BOTTOM", cfg.dx, 150) end
end
local function place()
  if not btn or btn.am5drag then return end      -- 5.0.735: not while you drag it
  local p = db().pos
  if p and p.p then btn:ClearAllPoints(); btn:SetPoint(p.p, _G.UIParent, p.r or p.p, p.x or 0, p.y or 0) else defaultPlace() end
end
function H.Button() return btn end
function H.ResetPlace() db().pos = nil; if btn and not A.InCombat() then defaultPlace() end end

-- rebuild the macro lines (out of combat only) and repaint
function H.Paint()
  if A.InCombat() or not ns.Modules.IsOn(MOD) then return end   -- a secure frame: no attribute, size, show/hide or move in combat
  local b = makeSecure(); if not b then return end
  local use = H.List()
  if waiting == 0 then tries = 0
  elseif tries < 20 then tries = tries + 1; ns.Ev.Coalesce(MOD .. "wait", tries < 5 and 1 or 3, H.Paint) end      -- 5.0.732: look again until the names are there (right after a login the button stayed hidden until a bag changed)
  for i = 1, math.max(#use, tonumber((b:GetAttribute("count"))) or 0) do b:SetAttribute("m" .. i, use[i] and cfg.line(use[i]) or nil) end
  b:SetAttribute("count", #use); b:SetAttribute("idx", 1)
  b:SetAttribute("macrotext1", use[1] and cfg.line(use[1]) or "/stopmacro")
  local want = get("panel") and #use > 0 and not H.Other()
  if not want then b:SetAlpha(0); b:SetSize(1, 1) return end   -- the button still exists so a key binding keeps working
  makeVisual(); if not visual then return end
  place(); b:SetSize(40, 40); b:SetAlpha(1)
  local idx = tonumber((b:GetAttribute("idx"))) or 1
  local it = use[idx] or use[1]
  b.icon:SetTexture(itemIcon(it.id))
  b.cnt:SetText(it.count > 1 and tostring(it.count) or "")
  b.nm:SetText(get("label") and it.name or "")
  if b.cd then local s, d = coolOf(it.id); if d > 1.5 then b.cd:SetCooldown(s, d) else b.cd:SetCooldown(0, 0) end end
  b:Show()
end
H.Refresh = H.Paint

-- ---------- order and items window (right-click the button, or Order in the module's actions) ----------
local ord
local function ordPaint()
  local f = ord; if not (f and f:IsShown()) then return end
  local use, all = H.List()
  local have = {}; for _, it in ipairs(all) do have[it.id] = true end
  local rows = {}
  for _, it in ipairs(all) do rows[#rows + 1] = { id = it.id, name = it.name, count = it.count } end
  for _, id in ipairs(db().order or {}) do if not have[id] then rows[#rows + 1] = { id = id, name = (db().names or {})[id] or ("item " .. id), count = 0 } end end
  local n = math.min(#rows, #f.rows)
  f.empty:SetShown(#rows == 0)
  for i = 1, #f.rows do
    local r, d = f.rows[i], rows[i]
    if d and i <= n then
      r.d = d; r.i = i
      r.tex:SetTexture(itemIcon(d.id))
      r.txt:SetText(("%d. %s%s"):format(i, d.name, d.count > 0 and ("  x" .. d.count) or "  (not in bags)"))
      r.use:SetText((db().off and db().off[d.id]) and "Skipped" or "Used")
      r:Show()
    else r:Hide() end
  end
  f.fullH = 96 + n * 24 + 40; f:Apply()
end
local function moveRow(i, dir)
  local d = db(); local all = select(2, H.List())
  local ids, have = {}, {}
  for _, it in ipairs(all) do ids[#ids + 1] = it.id; have[it.id] = true end
  for _, id in ipairs(d.order or {}) do if not have[id] then ids[#ids + 1] = id end end
  local j = i + dir; if j < 1 or j > #ids then return end
  ids[i], ids[j] = ids[j], ids[i]; d.order = ids
  H.Paint(); ordPaint()
end
function H.Order()
  if not ord then
    local f = W.New({ key = MOD .. "order", title = cfg.label, w = 360, h = 200 }); ord = f
    f.head = W.text(f.body, "GameFontNormalSmall", "accent"); f.head:SetPoint("TOPLEFT", 0, 0); f.head:SetWidth(340); f.head:SetJustifyH("LEFT"); f.head:SetWordWrap(true)
    f.head:SetText("Top of the list is used first. Each press uses the next item; out of combat it starts again at the first.")
    f.empty = W.text(f.body, "GameFontHighlightSmall", "text"); f.empty:SetPoint("TOPLEFT", 0, -40); f.empty:SetWidth(340); f.empty:SetJustifyH("LEFT")
    f.empty:SetText(cfg.none .. " in your bags yet. " .. (cfg.hint or ""))
    f.rows = {}
    for i = 1, 12 do
      local r = CreateFrame("Frame", nil, f.body); r:SetSize(340, 22); r:SetPoint("TOPLEFT", 0, -(38 + (i - 1) * 24))
      r.tex = r:CreateTexture(nil, "ARTWORK"); r.tex:SetSize(18, 18); r.tex:SetPoint("LEFT", 0, 0); r.tex:SetTexCoord(.07, .93, .07, .93)
      r.txt = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); r.txt:SetPoint("LEFT", 24, 0); r.txt:SetWidth(170); r.txt:SetJustifyH("LEFT"); r.txt:SetWordWrap(false)
      r.dn = W.Button(r, "Down", function() moveRow(r.i, 1) end, 40, 20); r.dn:SetPoint("RIGHT", 0, 0)
      r.up = W.Button(r, "Up", function() moveRow(r.i, -1) end, 34, 20); r.up:SetPoint("RIGHT", r.dn, "LEFT", -3, 0)
      r.use = W.Button(r, "Used", function() local d = db(); d.off = d.off or {}; d.off[r.d.id] = (not d.off[r.d.id]) or nil; H.Paint(); ordPaint() end, 58, 20); r.use:SetPoint("RIGHT", r.up, "LEFT", -3, 0)
      W.Tip(r.use, "Used or skipped", "Click to skip this item (the button will not use it) or use it again.")
      f.rows[i] = r
    end
    f.add = W.Button(f.body, "Add the item on my cursor", function() if not H.AddCursorItem() then say("Pick an item up from your bags first, then click this.") end ordPaint() end, 170, 22)
    f.add:SetPoint("BOTTOMLEFT", 0, 0)
    f.clear = W.Button(f.body, "Clear my own items", function() H.ClearOwn(); ordPaint() end, 130, 22); f.clear:SetPoint("LEFT", f.add, "RIGHT", 6, 0)
  end
  ord:Show(); ord:Raise(); ordPaint()
end
function H.AddCursorItem()
  local kind, id = A.Safe(_G.GetCursorInfo)
  if kind == "item" and type(id) == "number" then
    local d = db(); d.custom = d.custom or {}; local seen = false; for _, e in ipairs(d.custom) do if e == id then seen = true end end
    if not seen then d.custom[#d.custom + 1] = id end
    A.Safe(_G.ClearCursor); H.Paint(); return true
  end
  return false
end
function H.ClearOwn() db().custom = nil; H.Paint() end

-- ---------- the key ----------
local function keysNow() local a, b; if _G.GetBindingKey then a, b = _G.GetBindingKey(ACTION) end; return a, b end
local cap
local function capture(done)
  if not cap then
    cap = CreateFrame("Frame", nil, _G.UIParent); cap:SetSize(320, 70); cap:SetPoint("CENTER"); cap:SetClampedToScreen(true); cap:SetFrameStrata("FULLSCREEN_DIALOG"); cap:EnableKeyboard(true); cap:EnableMouse(true)
    cap.bg = fillTex(cap); cap.bg:SetAllPoints(); cap.bg:SetVertexColor(0, 0, 0, .9)
    cap.fs = cap:CreateFontString(nil, "OVERLAY", "GameFontNormal"); cap.fs:SetPoint("CENTER"); cap.fs:SetWidth(300)
    cap.fs:SetText("Press the key (or mouse button) for " .. cfg.label:lower() .. ".\nEsc cancels.")
    local function take(key) if key then cap:Hide(); if cap.done then cap.done(key) end end end
    cap:SetScript("OnKeyDown", function(_, k)
      if k == "LSHIFT" or k == "RSHIFT" or k == "LCTRL" or k == "RCTRL" or k == "LALT" or k == "RALT" then return end
      if k == "ESCAPE" then cap:Hide() return end
      take((_G.IsAltKeyDown() and "ALT-" or "") .. (_G.IsControlKeyDown() and "CTRL-" or "") .. (_G.IsShiftKeyDown() and "SHIFT-" or "") .. k)
    end)
    cap:SetScript("OnMouseDown", function(_, b) if b == "MiddleButton" then take("BUTTON3") elseif b == "Button4" then take("BUTTON4") elseif b == "Button5" then take("BUTTON5") end end)
  end
  cap.done = done; cap:Show()
end
local function bind(k)
  local old = _G.GetBindingAction and _G.GetBindingAction(k)
  if isStr(old) and old ~= "" and old ~= ACTION then say("That key is already used for " .. tostring(A.Safe(_G.GetBindingName, old) or old) .. ". Pick a free key, or free it in Game Menu > Key Bindings.") return end
  if A.InCombat() then say("Not in combat.") return end
  if _G.SetBinding and A.Safe(_G.SetBinding, k, ACTION) then
    if _G.SaveBindings and _G.GetCurrentBindingSet then pcall(_G.SaveBindings, _G.GetCurrentBindingSet()) end
    say(cfg.label .. " key: " .. k)
  end
end
function H.SetKey() capture(bind) end
function H.MiddleMouse() bind("BUTTON3") end
function H.ClearKey()
  if A.InCombat() then say("Not in combat.") return end
  for _, k in ipairs({ keysNow() }) do pcall(_G.SetBinding, k) end
  if _G.SaveBindings and _G.GetCurrentBindingSet then pcall(_G.SaveBindings, _G.GetCurrentBindingSet()) end
end

local on = false
function H.Apply()
  local want = ns.Modules.IsOn(MOD)
  if want and not on then
    on = true
    local go = function() ns.Ev.Coalesce(MOD, .3, H.Paint) end
    for _, e in ipairs({ "BAG_UPDATE_DELAYED", "PLAYER_REGEN_ENABLED", "BAG_UPDATE_COOLDOWN" }) do ns.Ev.On(e, MOD, go) end
    makeSecure(); go()
  elseif not want and on then
    on = false
    for _, e in ipairs({ "BAG_UPDATE_DELAYED", "PLAYER_REGEN_ENABLED", "BAG_UPDATE_COOLDOWN" }) do ns.Ev.Off(e, MOD) end
    if btn and not A.InCombat() then btn:SetAlpha(0); btn:SetSize(1, 1) end
  end
end
function H.OnLogin() H.Apply() end
function H.Report()
  local use, all = H.List()
  local k1, k2 = keysNow()
  local L = { "=== " .. cfg.label .. " report ===", ("button=%s key=%s other addon=%s macro of yours uses one=%s"):format(btn and "yes" or "no", tostring(k1) .. (k2 and (", " .. k2) or ""), tostring(H.Other()), tostring(H.MacroDoes())) }
  for i, it in ipairs(all) do L[#L + 1] = ("%d. %s x%d (%s, level %d)%s"):format(i, it.name, it.count, it.kind, it.lvl, (db().off and db().off[it.id]) and " [skipped]" or "") end
  local why = not ns.Modules.IsOn(MOD) and "the feature is off" or not get("panel") and "Show the button is off" or H.Other() and ("another addon does this: " .. tostring(H.Other())) or #use == 0 and (waiting > 0 and "the game has not loaded the item names yet" or #all > 0 and "every item is set to Skipped" or cfg.none .. " in your bags") or nil
  L[#L + 1] = why and ("HIDDEN because: " .. why) or "should be showing"
  if btn then local x, y = btn:GetCenter(); L[#L + 1] = ("place: %s, %s | see-through %s | width %s | in combat %s | names still loading %d"):format(tostring(x and math.floor(x)), tostring(y and math.floor(y)), tostring(btn:GetAlpha()), tostring(btn:GetWidth()), tostring(A.InCombat()), waiting) end
  L[#L + 1] = ("used by the button: %d, current line: %s"):format(#use, btn and tostring(btn:GetAttribute("macrotext1")) or "none")
  if ns.UseMenu then L[#L + 1] = ns.UseMenu.Report(H) end
  return table.concat(L, "\n")
end
function H.Preview()
  ns.Preview.Show(MOD, cfg.label .. " preview", function(p)
    local use = H.List(); p:Box(0, 0, 260, 24 + math.max(1, #use) * 18, .05, .06, .08, .9)
    if #use == 0 then p:Text(8, 6, cfg.none .. " in your bags", .8, .8, .8) end
    for i, it in ipairs(use) do p:Text(8, 6 + (i - 1) * 18, ("%d. %s  x%d"):format(i, it.name, it.count), .8, 1, .8) end
  end)
end
S.Define(MOD, {
  { key = "panel", default = true, kind = "check", label = "Show the button", tip = "A small movable icon showing the next item it will use, with its count and cooldown. It takes its items from your bags by itself and shows only when you carry one. Off: no icon, the key still works.", tab = "Button", preview = true },
  { key = "label", default = true, kind = "check", label = "Item name", tip = "Item name under the icon. Off: only the icon, count and cooldown.", tab = "Button", preview = true },
  { key = "itemTip", default = true, kind = "check", label = "Item tooltip", tip = "Pointing at the button shows the item's own tooltip with Mentor's lines under it. Off: only Mentor's lines.", tab = "Button" },
  { key = "locked", default = false, kind = "check", label = "Lock", tip = "Lock the button's place. On: dragging does nothing.", tab = "Button" },
  { key = "menu", default = "ctrl", kind = "choice", label = "Menu", choices = { { "ctrl", "Ctrl" }, { "shift", "Shift" }, { "hover", "Hover" }, { "off", "Off" } }, tip = "A menu of everything you carry of this kind, with what each one gives. Ctrl or Shift: hold it while pointing at the button (Shift then opens the menu instead of the tooltip's details). Hover: opens as soon as you point at it.", tab = "Menu" },
  { key = "menuKeys", default = true, kind = "check", label = "Numbers", tip = "While the menu is open, the keys 1 to 9 use its rows. They go back to your bars when it closes.", tab = "Menu" },
  { key = "defer", default = cfg.detect ~= nil, kind = "check", label = "Detect", tip = "Let other addons win. On: when another addon or one of your own macros already does the same job, Mentor's icon stays hidden. The key still works.", tab = "Button" },
  { key = "weakFirst", default = false, kind = "check", label = "Weakest first", tip = "Off: the strongest item first. On: use up the cheap ones first. Your own order from the Order window always wins.", tab = "Order", preview = true },
})
S.OnChange(MOD, MOD, function() H.Paint() end)
return H
end

-- ---------- the three buttons ----------
local HEALPAT = { { "Healthstone", "stone" }, { "Healing Potion", "potion" }, { "Health Potion", "potion" }, { "Healing Draught", "potion" }, { "Healing Tonic", "potion" } }
local function use(it) return "/use item:" .. it.id end
build({ mod = "heal", api = "Heal", btn = "AM5HealButton", dx = -300, label = "Health items", detect = "heal", macroWords = { "Healthstone", "Healing Potion" },
  bindName = "Use health item (healthstone, then potions)", none = "No healthstone or health potion", hint = "Warlocks make healthstones; potions come from alchemists and vendors.",
  classify = function(i) for _, p in ipairs(HEALPAT) do if i.name:find(p[1], 1, true) then return p[2] end end end,
  rank = function(it, low) return it.kind == "stone" and 1000 or it.kind == "potion" and (low and 2000 + it.lvl or 2000 - it.lvl) or 3000 end,
  line = use })
local MANAPOT = { "Mana Potion", "Mageblood", "Restore Mana", "Mana Agate", "Mana Jade", "Mana Citrine", "Mana Ruby", "Mana Emerald", "Mana Sapphire", "Mana Gem", "Dark Rune", "Demonic Rune" }
local DRINK = { "Water", "Juice", "Nectar", "Milk", "Dew", "Refreshment", "Mana Biscuit", "Tea", "Drink" }
local function isDrink(n) for _, p in ipairs(DRINK) do if n:find("%f[%a]" .. p .. "%f[%A]") then return true end end end
build({ mod = "manaitems", api = "ManaItems", btn = "AM5ManaItemsButton", dx = -255, after = "Heal", label = "Mana items", macroWords = { "Mana Potion", "Conjured Water" },
  bindName = "Use mana item (drink, potion, gem, rune)", none = "No drink, mana potion or mana gem", hint = "Drinks, mana potions, mana gems and runes you carry show up by themselves.",
  classify = function(i)
    if i.classID ~= nil and i.classID ~= 0 then return nil end
    for _, p in ipairs(MANAPOT) do if i.name:find(p, 1, true) then return (i.name:find("Gem", 1, true) or i.name:find("Mana A", 1, true) or i.name:find("Mana J", 1, true) or i.name:find("Mana C", 1, true) or i.name:find("Mana R", 1, true) or i.name:find("Mana E", 1, true) or i.name:find("Mana S", 1, true)) and "gem" or i.name:find("Rune", 1, true) and "rune" or "potion" end end
    if isDrink(i.name) then return "drink" end
  end,
  rank = function(it, low) local l = low and it.lvl or -it.lvl; return it.kind == "drink" and 1000 + l or it.kind == "potion" and 2000 + l or it.kind == "gem" and 3000 or it.kind == "rune" and 4000 or 5000 end,
  line = function(it) return (it.kind == "drink") and ("/use [nocombat] item:" .. it.id) or use(it) end })
build({ mod = "food", api = "FoodItems", btn = "AM5FoodItemsButton", dx = -210, after = "ManaItems", label = "Food", macroWords = { "Conjured Muffin", "Conjured Bread" },
  bindName = "Eat food", none = "No food", hint = "Anything you can eat shows up by itself (drinks are in Mana items).",
  classify = function(i)
    if i.classID ~= nil and i.classID ~= 0 then return nil end
    local sub = tostring(i.sub or "")
    if not (sub:find("Food", 1, true) or i.subID == 5) then return nil end
    if isDrink(i.name) then return nil end
    return "food"
  end,
  rank = function(it, low) return 1000 + (low and it.lvl or -it.lvl) end,
  line = function(it) return "/use [nocombat] item:" .. it.id end })
-- ---------- Stones (5.0.795): a Warlock bar. One icon each for Healthstone, Soulstone, Firestone and Spellstone, and your soul shard count ----------
-- Click: with none in your bags it makes one (the highest rank you know); with one it uses it (Healthstone), puts it on a friend or you (Soulstone), or on your weapon (Firestone, Spellstone).
-- Right-click always makes a new one. Every press is one action by you (secure buttons): nothing is made or used by itself, and the buttons change only out of combat.
do
  local T = {}
  ns.Stones = T
  local MOD = "stones"
  local I = "Interface\\Icons\\"
  local KINDS = {
    { key = "health", word = "Healthstone", spell = "Create Healthstone", icon = I .. "INV_Stone_04", col = { .9, .3, .3 }, does = "use it (heals you)" },
    { key = "soul", word = "Soulstone", spell = "Create Soulstone", icon = I .. "Spell_Shadow_SoulGem", col = { .72, .45, 1 }, does = "put it on the friend under your mouse, your friendly target, or you" },
    { key = "fire", word = "Firestone", spell = "Create Firestone", icon = I .. "INV_Ammo_FireTar", col = { 1, .55, .15 }, weapon = true, does = "put it on your weapon" },
    { key = "spell", word = "Spellstone", spell = "Create Spellstone", icon = I .. "INV_Misc_Gem_Sapphire_01", col = { .35, .65, 1 }, weapon = true, does = "put it on your weapon" },
  }
  local SUF = { " (Major)", " (Greater)", "", " (Lesser)", " (Minor)" }      -- the stone spells are named by rank on some clients; the plain name finds the highest rank on the others
  local SHARD = 6265
  local SIZE, GAP, GRIP = 34, 3, 24
  local bar, btns, on = nil, {}, false
  local function get(k) return S.Get(MOD, k) end
  local function db() AzerothMentor5DB.m = AzerothMentor5DB.m or {}; local d = AzerothMentor5DB.m[MOD] or {}; AzerothMentor5DB.m[MOD] = d; return d end
  local function isWarlock() local _, c = A.Safe(_G.UnitClass, "player"); return c == "WARLOCK" end
  local function spellOf(k) for _, suf in ipairs(SUF) do local n = k.spell .. suf; if A.SpellName(n) ~= nil then return n end end end
  -- the stones in your bags: per kind the count and the best one (highest level)
  local function scan()
    local out = {}
    A.EachBagSlot(function(_, _, info)
      local name = tostring(info.link):match("%[(.-)%]"); if not name then return end
      for _, k in ipairs(KINDS) do
        if name:find(k.word, 1, true) then
          local i = A.ItemInfo(info.link); local lvl = i and math.max(tonumber(i.minLevel) or 0, tonumber(i.ilvl) or 0) or 0
          local o = out[k.key]; if not o then o = { n = 0, lvl = -1 }; out[k.key] = o end
          o.n = o.n + (tonumber(info.count) or 1)
          local id = tonumber(info.id) or tonumber(tostring(info.link):match("item:(%d+)"))
          if id and lvl > o.lvl then
            o.lvl, o.id, o.name, o.icon, o.link = lvl, id, name, info.icon, info.link
            o.equip = (i and type(i.loc) == "string" and i.loc:find("^INVTYPE_") and i.loc ~= "INVTYPE_NON_EQUIP_IGNORE") and true or false      -- an off-hand stone is equipped; the other kind is used on the weapon
          end
          return
        end
      end
    end)
    return out
  end
  local function useLine(k, it)
    if k.key == "soul" then return "/use [@mouseover,help,nodead][help,nodead][@player] item:" .. it.id end
    if k.weapon then return it.equip and ("/equip item:" .. it.id) or ("/use item:" .. it.id .. "\n/use 16") end
    return "/use item:" .. it.id
  end
  local function weaponOn(k, it)
    if it and it.equip then return A.Safe(_G.GetInventoryItemID, "player", 17) == it.id end
    local has = _G.GetWeaponEnchantInfo and A.Safe(_G.GetWeaponEnchantInfo)
    return (has == true or has == 1) and db().last == k.key
  end
  local function fill(f, layer, r, g, b, a) local t = f:CreateTexture(nil, layer or "BACKGROUND"); t:SetColorTexture(r, g, b, a or 1); return t end
  local function edge(f, c)
    f.bd = {}
    for i = 1, 4 do f.bd[i] = fill(f, "OVERLAY", c[1], c[2], c[3], 1) end
    f.bd[1]:SetPoint("TOPLEFT"); f.bd[1]:SetPoint("TOPRIGHT"); f.bd[1]:SetHeight(1)
    f.bd[2]:SetPoint("BOTTOMLEFT"); f.bd[2]:SetPoint("BOTTOMRIGHT"); f.bd[2]:SetHeight(1)
    f.bd[3]:SetPoint("TOPLEFT"); f.bd[3]:SetPoint("BOTTOMLEFT"); f.bd[3]:SetWidth(1)
    f.bd[4]:SetPoint("TOPRIGHT"); f.bd[4]:SetPoint("BOTTOMRIGHT"); f.bd[4]:SetWidth(1)
  end
  -- 5.0.805: this bar replaces the old Stones card, so its borders now say what the card said: green = you have it (carried, on your weapon, on you or the group), yellow = carried but not put on yet
  -- (or only a few shards), red = missing. The states come from the same checks the card used.
  local STC = { good = { .25, .75, .3 }, warn = { 1, .8, .25 }, bad = { 1, .25, .25 } }
  local function tint(f, c, thick) for i = 1, 4 do f.bd[i]:SetColorTexture(c[1], c[2], c[3], 1) end f.bd[1]:SetHeight(thick or 2); f.bd[2]:SetHeight(thick or 2); f.bd[3]:SetWidth(thick or 2); f.bd[4]:SetWidth(thick or 2) end
  local function plain(t) return (tostring(t or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
  local lastState = {}
  local function states()
    local st = {}
    local CK = ns.Checks
    if CK and CK.Run then
      local ok, lines = pcall(CK.Run, function(k) return k == "shards" or k == "healthstone" or k == "soulself" or k == "soulparty" or k == "wlweapon" end)
      if ok and type(lines) == "table" then for _, l in ipairs(lines) do st[l.key] = l end end
    end
    return st
  end
  -- state and words for one stone
  local function stateOf(k, it, st)
    if k.key == "health" then return it and "good" or "bad", it and "You carry one." or "None. Make one before the pull." end
    if k.key == "soul" then
      local me, grp = st.soulself, st.soulparty
      if not me and not grp then return lastState.soul or (it and "warn" or "bad"), it and "You carry one." or "None made." end      -- the buff cannot be read right now (a fight)
      if (me and me.state == "good") or (grp and grp.state == "good") then return "good", plain((me and me.state == "good" and me.text) or grp.text) end
      return it and "warn" or "bad", it and "You carry one, but it is on nobody." or plain((me and me.text) or (grp and grp.text) or "No soulstone on anyone.")
    end
    local w = st.wlweapon
    if (w and w.state == "good") or weaponOn(k, it) then
      local last = db().last
      if not last or last == k.key or (it and it.equip) then return "good", "A stone is on your weapon." end
      return it and "warn" or "bad", "The other stone is on your weapon."
    end
    return it and "warn" or "bad", it and "You carry one, but nothing is on your weapon. Click to put it on." or "Nothing on your weapon and none carried."
  end
  -- 5.0.815 which weapon stone is better now. On Forever both are weapon effects: Firestone = spell critical strike + Fire damage, Spellstone = spell haste + Shadow damage, so it depends on what you really cast.
  -- After each fight the game's own damage meter is read once: how much of your damage was Fire and how much was Shadow (pets left out, newer fights count more, kept per character).
  local FIRE = { Immolate = 0, Incinerate = 1, ["Searing Pain"] = 1, ["Soul Fire"] = 1, Conflagrate = 0, ["Rain of Fire"] = 0, Hellfire = 0, ["Hellfire Effect"] = 0 }      -- 1 = a cast or channel that haste makes faster
  local SHADOW = { ["Shadow Bolt"] = 1, Corruption = 0, ["Bane of Agony"] = 0, ["Bane of Doom"] = 0, ["Siphon Life"] = 0, ["Death Coil"] = 0, Shadowburn = 0, ["Drain Life"] = 1, ["Drain Soul"] = 1, Wrack = 1 }
  local function mine() local d = db(); d.mix = d.mix or {}; local id = A.Str(A.Safe(_G.UnitGUID, "player")) or "?"; return d.mix, id end
  function T.Record()
    local M, E = _G.C_DamageMeter, _G.Enum; local ses, kind = E and E.DamageMeterSessionType, E and E.DamageMeterType
    if A.InCombat() or not isWarlock() or not (M and M.GetCombatSessionSourceFromType and ses and ses.Current and kind and kind.DamageDone) then return false end
    local mix, id = mine(); local ok, d = pcall(M.GetCombatSessionSourceFromType, ses.Current, kind.DamageDone, id); if not ok or type(d) ~= "table" or type(d.combatSpells) ~= "table" then return false end
    local f, sh, c = 0, 0, 0
    for i = 1, math.min(#d.combatSpells, 40) do
      local sp = d.combatSpells[i]; local sid, n = type(sp) == "table" and A.Num(sp.spellID), type(sp) == "table" and A.Num(sp.totalAmount)
      local pet = type(sp) == "table" and not A.IsSecret(sp.creatureName) and A.Str(sp.creatureName)
      local nm = sid and n and n > 0 and (not pet or pet == "") and A.SpellName(sid)
      if nm and FIRE[nm] then f = f + n; c = c + n * FIRE[nm] elseif nm and SHADOW[nm] then sh = sh + n; c = c + n * SHADOW[nm] end
    end
    if f + sh <= 0 then return false end
    local m = mix[id] or { f = 0, s = 0, c = 0, n = 0 }; local key = f .. ":" .. sh; if m.key == key then return false end      -- the same fight is not counted twice
    m.f, m.s, m.c, m.n, m.key = m.f * .9 + f, m.s * .9 + sh, m.c * .9 + c, math.min(99, m.n + 1), key; mix[id] = m
    return true
  end
  -- the stone's own numbers from the game's text: percent (crit or haste) and damage; nil when the text cannot be read
  local function power(k, it)
    local C = _G.C_Spell; local id
    if it and it.id then local _, sid = A.Safe((_G.C_Item and _G.C_Item.GetItemSpell) or _G.GetItemSpell, it.id); id = tonumber(sid) end
    for _, x in ipairs({ id or false, spellOf(k) or false }) do
      if x then
        if type(x) == "string" then local i = C and C.GetSpellInfo and A.Safe(C.GetSpellInfo, x); x = type(i) == "table" and A.Num(i.spellID) or nil end
        local t = x and A.Str(A.Safe((C and C.GetSpellDescription) or _G.GetSpellDescription, x))
        if t then local p, d = tonumber(t:match("(%d+%.?%d*)%%")), tonumber(t:match("by up to (%d+)")); if p and d then return p, d end end
      end
    end
  end
  local NEED = { fire = 28, spell = 36 }
  -- -> { best = "fire"|"spell", why, a, b (estimated gain in percent: Firestone, Spellstone), only }
  function T.Better(have)
    have = have or scan(); local K = {}; for _, k in ipairs(KINDS) do K[k.key] = k end
    local mix, id = mine(); local m = mix[id]; local R = {}
    local f, sh, cast
    if m and m.n >= 1 and m.f + m.s > 0 then
      f = m.f / (m.f + m.s); sh, cast = 1 - f, m.c / (m.f + m.s)
      R.why = ("%d%% of your damage is %s (last %s)."):format(math.floor(math.max(f, sh) * 100 + .5), f > sh and "Fire" or "Shadow", m.n == 1 and "fight" or (math.min(m.n, 10) .. " fights"))
    else
      local fire = A.SpellName("Incinerate") ~= nil; f = fire and .8 or .2; sh, cast = 1 - f, .5      -- no fight read yet: what you know how to cast
      R.why = fire and "You know Incinerate, a Fire build. It is checked against your real damage after your next fight." or "Your main spells are Shadow. It is checked against your real damage after your next fight."
    end
    local fp, fd = power(K.fire, have.fire); local sp, sd = power(K.spell, have.spell)
    if fp and sp then
      local hit = math.max(60, (tonumber(A.Safe(_G.UnitLevel, "player")) or 60) * 7)      -- about what one cast of your main spell does at this level
      local ruin = A.SpellName("Ruin") ~= nil and 1 or .5
      R.a = fp * ruin + fd * .85 / hit * 100 * f; R.b = sp * cast + sd * .85 / hit * 100 * sh
      R.fp, R.fd, R.sp, R.sd = fp, fd, sp, sd
      R.best = R.a > R.b and "fire" or "spell"
    else R.best = f > .5 and "fire" or "spell" end
    local function can(k) return have[k] ~= nil or spellOf(K[k]) ~= nil end
    if not can(R.best) then local o = R.best == "fire" and "spell" or "fire"; if can(o) then R.only = R.best; R.best = o end end
    return R
  end
  local function advice(GT, k)
    local R = T.Better(); local o = k.key == "fire" and "spell" or "fire"; local word = { fire = "Firestone", spell = "Spellstone" }
    local mineBest = R.best == k.key
    GT:AddLine(mineBest and "Better now: this one" or ("Better now: " .. word[R.best]), mineBest and .35 or 1, mineBest and .9 or .8, mineBest and .45 or .25, true)
    if R.only then GT:AddLine(("%s would suit you more, but you do not know it yet (a Warlock trainer teaches it from level %d)."):format(word[R.only], NEED[R.only]), .8, .8, .8, true) else GT:AddLine(R.why, .8, .8, .8, true) end
    if R.a then
      local p, d = k.key == "fire" and R.fp or R.sp, k.key == "fire" and R.fd or R.sd
      GT:AddLine(("Gives +%s%% %s and up to +%d %s damage."):format(tostring(p), k.key == "fire" and "spell crit" or "spell haste", d, k.key == "fire" and "Fire" or "Shadow"), .8, .8, .8, true)
      if GT.AddDoubleLine then
        for _, x in ipairs({ { "fire", R.a }, { "spell", R.b } }) do local c = x[1] == R.best and { .35, .9, .45 } or { .7, .74, .82 }; GT:AddDoubleLine(word[x[1]], ("about +%.1f%% damage"):format(x[2]), c[1], c[2], c[3], c[1], c[2], c[3]) end
      end
    end
  end
  local ends, short = {}, nil      -- when each effect ends; see the timers below
  local function itemCool(id)
    local f = (_G.C_Container and _G.C_Container.GetItemCooldown) or _G.GetItemCooldown
    if not f then return 0, 0 end
    local s, d = A.Safe(f, id); return A.Num(s) or 0, A.Num(d) or 0
  end
  local function tipFor(b)
    local GT = _G.GameTooltip; if not GT then return end
    local k, it, sp = b.kind, b.it, b.sp
    GT:SetOwner(b, "ANCHOR_TOP"); GT:AddLine(k.word, k.col[1], k.col[2], k.col[3])
    if it then GT:AddLine(("In your bags: %s%s"):format(it.name, it.n > 1 and (" x" .. it.n) or ""), 1, 1, 1, true) else GT:AddLine("None in your bags.", .8, .8, .8, true) end
    if b.stWord then local c = STC[b.st or "bad"] or STC.bad; GT:AddLine(b.stWord, c[1], c[2], c[3], true) end
    T.Times()
    if b.timeLeft then GT:AddDoubleLine(k.key == "soul" and ("Time left on " .. (ends.soulWho or "?")) or "Time left on your weapon", short(b.timeLeft), 1, .82, .1, 1, 1, 1) end
    if b.cdLeft then GT:AddDoubleLine("Ready again in", short(b.cdLeft), 1, .9, .35, 1, 1, 1) end
    if k.weapon and get("advice") ~= false then local okA, eA = pcall(advice, GT, k); if not okA then ns.Err("stone advice", eA) end end
    local shards = A.ItemCount(SHARD)
    if it then GT:AddLine("Click: " .. k.does .. ".", .6, .9, .6, true)
    elseif sp then GT:AddLine(("Click: make one (%s). It needs a soul shard; you have %d."):format(sp, shards), shards > 0 and .6 or 1, shards > 0 and .9 or .5, shards > 0 and .6 or .4, true) end
    if sp then GT:AddLine("Right-click: make a new one.", .6, .9, .6, true) else GT:AddLine("You do not know " .. k.spell .. " yet, so right-click does nothing.", .6, .6, .6, true) end
    GT:AddLine("Border: green = have it, yellow = carried but not on, red = missing." .. (k.weapon and get("advice") ~= false and " Green dot = the better stone now." or ""), .6, .6, .6, true)
    GT:AddLine("Changes only out of combat. Move the bar by dragging the shard.", .6, .6, .6, true)
    GT:Show()
    ns.Sched.After(0, function() if GT:IsShown() and GT:GetOwner() == b then GT:Show() end end)
  end
  local function place()
    if not bar or bar.am5drag then return end
    local p = db().pos; bar:ClearAllPoints()
    if p and p.p then bar:SetPoint(p.p, _G.UIParent, p.r or p.p, p.x or 0, p.y or 0) else bar:SetPoint("BOTTOM", _G.UIParent, "BOTTOM", 0, 205) end
  end
  local function ensure()
    if bar then return bar end
    local ok, f = pcall(CreateFrame, "Frame", "AM5StoneBar", _G.UIParent); if not ok or not f then return nil end
    f:SetSize(GRIP, SIZE); f:SetMovable(true); f:SetClampedToScreen(true); f:SetFrameStrata("MEDIUM")
    -- the grip: your soul shards. Drag it to move the bar.
    local g = CreateFrame("Button", nil, f); g:SetSize(GRIP, SIZE); g:SetPoint("TOPLEFT"); g:RegisterForDrag("LeftButton"); g:RegisterForClicks("AnyUp")
    g.bg = fill(g, "BACKGROUND", .06, .07, .09, .94); g.bg:SetAllPoints(); edge(g, { .45, .3, .7 })
    g.icon = g:CreateTexture(nil, "ARTWORK"); g.icon:SetSize(16, 16); g.icon:SetPoint("TOP", 0, -3); g.icon:SetTexCoord(.07, .93, .07, .93); g.icon:SetTexture(I .. "INV_Misc_Gem_Amethyst_02")
    g.n = g:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall"); g.n:SetPoint("BOTTOM", 0, 3)
    g.hl = g:CreateTexture(nil, "HIGHLIGHT"); g.hl:SetAllPoints(); g.hl:SetColorTexture(1, 1, 1, .08)
    g:SetScript("OnDragStart", function() if not A.InCombat() and not get("locked") then f.am5drag = true; A.Drag(f, g) end end)
    g:SetScript("OnDragStop", function() if not f.am5drag then return end f:StopMovingOrSizing(); f.am5drag = nil; local p, _, r, x, y = f:GetPoint(); db().pos = { p = p, r = r, x = x, y = y } end)
    g:SetScript("OnClick", function(_, which) if which == "RightButton" and ns.Shell and ns.Shell.OpenModule then pcall(ns.Shell.OpenModule, MOD) end end)
    g:SetScript("OnEnter", function(s)
      local GT = _G.GameTooltip; if not GT then return end
      local n = A.ItemCount(SHARD)
      GT:SetOwner(s, "ANCHOR_TOP"); GT:AddLine("Soul shards: " .. n, .72, .45, 1)
      GT:AddLine("Every stone you make costs one. Kill something that gives experience with Drain Soul to get more.", .8, .8, .8, true)
      GT:AddLine("Drag: move the bar. Right-click: Stones settings.", .6, .6, .6, true); GT:Show()
    end)
    g:SetScript("OnLeave", function() if _G.GameTooltip then _G.GameTooltip:Hide() end end)
    f.grip = g
    for i, k in ipairs(KINDS) do
      local ok2, b = pcall(CreateFrame, "Button", "AM5Stone" .. i, f, "SecureActionButtonTemplate")
      if ok2 and b then
        b:SetSize(SIZE, SIZE); b:RegisterForClicks("AnyDown", "AnyUp"); b.kind = k
        b:SetAttribute("type1", "macro"); b:SetAttribute("macrotext1", "/stopmacro"); b:SetAttribute("type2", "macro"); b:SetAttribute("macrotext2", "/stopmacro")
        b.bg = fill(b, "BACKGROUND", .06, .07, .09, .94); b.bg:SetAllPoints(); edge(b, k.col)
        b.icon = b:CreateTexture(nil, "ARTWORK"); b.icon:SetSize(SIZE - 6, SIZE - 6); b.icon:SetPoint("CENTER"); b.icon:SetTexCoord(.07, .93, .07, .93)
        b.cnt = b:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall"); b.cnt:SetPoint("BOTTOMRIGHT", -3, 3)
        b.plus = b:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge"); b.plus:SetPoint("CENTER", 0, 0); b.plus:SetText("+"); b.plus:SetTextColor(.45, 1, .55)      -- none in your bags: a click makes one
        b.pip = fill(b, "OVERLAY", .35, .9, .45, 1); b.pip:SetSize(6, 6); b.pip:SetPoint("TOPLEFT", 3, -3); b.pip:Hide()      -- on your weapon
        b.nm = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); b.nm:SetPoint("TOP", b, "BOTTOM", 0, -1); b.nm:SetTextColor(k.col[1], k.col[2], k.col[3]); b.nm:SetWidth(SIZE + GAP); b.nm:SetWordWrap(false)
        b.hl = b:CreateTexture(nil, "HIGHLIGHT"); b.hl:SetAllPoints(); b.hl:SetColorTexture(1, 1, 1, .1)
        pcall(function() b.cd = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate"); b.cd:SetAllPoints(b.icon) end)
        b:HookScript("PostClick", function(s, which)
          if which ~= "RightButton" and s.kind.weapon and s.it and not A.InCombat() then db().last = s.kind.key end
          ns.Sched.After(.3, T.Paint)
        end)
        b:SetScript("OnEnter", tipFor)
        b:SetScript("OnLeave", function() if _G.GameTooltip then _G.GameTooltip:Hide() end end)
        btns[i] = b
      end
    end
    bar = f; return f
  end
  -- ---- cooldowns and time left (5.0.825). A cooldown: a dark sweep with the seconds or minutes on the icon. Time left: how long the stone's effect still runs (the soulstone on you or a friend, the stone on your weapon),
  -- under the icon, or at its lower edge when something sits below it. End times are remembered, so the count goes on in a fight, when the game hides them. Nothing ticks while there is nothing to count.
  local tickOn, dbtnT = false, nil
  local function now() return A.Num(A.Safe(_G.GetTime)) or 0 end
  function short(v) if v >= 5400 then return ("%d h"):format(math.floor(v / 3600 + .5)) elseif v >= 60 then return ("%d m"):format(math.ceil(v / 60)) end return ("%d s"):format(math.max(0, math.ceil(v))) end
  T.Short = short
  local function soulOn(u)
    local C = _G.C_UnitAuras; local d = C and C.GetAuraDataBySpellName and A.Safe(C.GetAuraDataBySpellName, u, "Soulstone Resurrection", "HELPFUL"); if type(d) ~= "table" then return nil end
    local e = A.Num(d.expirationTime); return e and e > 0 and e or nil
  end
  -- read out of combat only: who has the soulstone and until when, and when the weapon stone runs out
  local function readEnds()
    if A.InCombat() then return end
    ends.soul, ends.soulWho = nil, nil
    local raid = A.Yes(_G.IsInRaid); local n = A.Yes(_G.IsInGroup) and (A.Num(A.Safe(_G.GetNumGroupMembers)) or 0) or 0
    local e = soulOn("player"); if e then ends.soul, ends.soulWho = e, "you" end
    if not e then for i = 1, math.min(40, raid and n or n - 1) do
      local u = (raid and "raid" or "party") .. i; local x = A.Yes(_G.UnitExists, u) and soulOn(u) or nil
      if x and (not ends.soul or x > ends.soul) then ends.soul, ends.soulWho = x, A.Str(A.Safe(_G.UnitName, u)) or "a friend" end
    end end
    ends.fire, ends.spell = nil, nil
    if _G.GetWeaponEnchantInfo then
      local has, ms = A.Safe(_G.GetWeaponEnchantInfo); ms = A.Num(ms); local last = db().last
      if (has == true or has == 1) and ms and ms > 0 and (last == "fire" or last == "spell") then ends[last] = now() + ms / 1000 end
    end
  end
  local function parts(b)
    if b.tm then return end
    if not b.cd then pcall(function() b.cd = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate"); b.cd:SetAllPoints(b.icon) end) end
    if b.cd then b.cd.noCooldownCount = true; if b.cd.SetHideCountdownNumbers then b.cd:SetHideCountdownNumbers(true) end; if b.cd.SetDrawEdge then b.cd:SetDrawEdge(false) end; if b.cd.EnableMouse then b.cd:EnableMouse(false) end end
    local o = CreateFrame("Frame", nil, b); o:SetAllPoints(b); o:SetFrameLevel((b:GetFrameLevel() or 1) + 6); o:EnableMouse(false)      -- over the sweep
    b.tm = o:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall"); b.tm:SetWordWrap(false)
    b.cdn = o:CreateFontString(nil, "OVERLAY", "NumberFontNormal"); b.cdn:SetPoint("CENTER", 0, 1); b.cdn:SetTextColor(1, .9, .35)
  end
  -- s, d: a running cooldown (or nothing); e: when the effect ends (or nothing). -> seconds to the nearest thing that counts in seconds
  local function paintTimes(b, s, d, e, t, under)
    parts(b); local left = s and d and d > 1.5 and s + d - t or 0; local run = left > 0 and get("cds") ~= false
    if b.cd then local key = run and (s .. ":" .. d) or ""; if b.cdKey ~= key then b.cdKey = key; if run then b.cd:SetCooldown(s, d) else b.cd:SetCooldown(0, 0) end end end
    b.cdLeft = left > 0 and left or nil; b.cdn:SetText(run and (left >= 100 and short(left):gsub(" ", "") or tostring(math.ceil(left))) or "")
    local rem = e and e - t or 0; b.timeLeft = rem > 0 and rem or nil
    if rem > 0 and get("times") ~= false then
      b.tm:ClearAllPoints(); if under then b.tm:SetPoint("TOP", b, "BOTTOM", 0, -1) else b.tm:SetPoint("BOTTOM", b, "BOTTOM", 0, 3) end
      b.tm:SetText(short(rem)); if rem < 60 then b.tm:SetTextColor(1, .35, .3) elseif rem < 300 then b.tm:SetTextColor(1, .65, .2) else b.tm:SetTextColor(1, .82, .1) end
    else b.tm:SetText("") end
    local m; for _, v in ipairs({ left, rem }) do if v > 0 then local w = v <= 61 and 1 or v % 60 + .1; if w < 1 then w = 1 end; if not m or w < m then m = w end end end
    return m
  end
  local coolOf = itemCool
  function T.Times()
    if not (on and bar and bar:IsShown()) then return end
    local t = now(); local nxt; local mode = get("demonRow"); local under = get("dir") ~= "col" and get("label") ~= true and mode ~= "two" and mode ~= "stack"
    local ids = db().ids or {}
    local function near(v) if v and (not nxt or v < nxt) then nxt = v end end
    for i, k in ipairs(KINDS) do
      local b = btns[i]
      if b and b:IsShown() then
        local id = b.it and b.it.id or ids[k.key]; local s, d = 0, 0; if id then s, d = coolOf(id) end
        near(paintTimes(b, s, d, ends[k.key], t, under)); b.plus:SetShown(b.it == nil and b.sp ~= nil and (b.cdn:GetText() or "") == ""); b.plus:ClearAllPoints(); b.plus:SetPoint("CENTER", 0, (not under and (b.tm:GetText() or "") ~= "") and 6 or 0)
      end
    end
    -- Fel Domination (a fast, free call of a demon): its cooldown is on the demons as time, without the sweep, because calling one the normal way still works
    local M = dbtnT and dbtnT.M
    if M and M:IsShown() then
      local fe; if A.SpellName("Fel Domination") ~= nil then local s, d = A.Safe(ns.Api.Old.GetSpellCooldown, "Fel Domination"); s, d = A.Num(s), A.Num(d); if s and d and d > 1.5 and s + d > t then fe = s + d; ends.fd = fe elseif s then ends.fd = nil else fe = ends.fd end end
      near(paintTimes(M, 0, 0, fe, t, under)); if fe then M.tm:SetTextColor(.72, .6, 1) end
    end
    if nxt and not tickOn then tickOn = true; ns.Sched.After(nxt, function() tickOn = false; T.Times() end) end
  end
  function T.Ends() return ends end
  -- ---- your demons (5.0.820): one icon per demon you know, after the stones. Click: summon it (nothing happens when it is out already, so no shard is wasted). Right-click: with Fel Domination when you know it, also to
  -- call the same one again. The clicks are fixed out of combat and work in a fight; the colours follow your pet at any time (they are only textures). Which one suits you now comes from the demon picker.
  local DEMONS = {
    { key = "d_imp", fam = "Imp", icon = I .. "Spell_Shadow_SummonImp", free = true }, { key = "d_void", fam = "Voidwalker", icon = I .. "Spell_Shadow_SummonVoidWalker" }, { key = "d_succ", fam = "Succubus", icon = I .. "Spell_Shadow_SummonSuccubus" },
    { key = "d_inc", fam = "Incubus", icon = I .. "Spell_Shadow_SummonSuccubus" }, { key = "d_felh", fam = "Felhunter", icon = I .. "Spell_Shadow_SummonFelHunter" },
  }
  local dbtn = {}; dbtnT = dbtn
  local _, lastFam, pickFam, pickWhy = {}, nil, nil, nil
  local FD = "Fel Domination"
  function T.Demons()
    local out = {}; if get("demons") == false then return out end
    for i, d in ipairs(DEMONS) do if get(d.key) ~= false and A.SpellName("Summon " .. d.fam) ~= nil then out[#out + 1] = { d = d, i = i } end end
    return out
  end
  local function famNow()
    local ex = A.Safe(_G.UnitExists, "pet"); if ex == nil or A.IsSecret(ex) then return lastFam end
    if not ex or A.Yes(_G.UnitIsDead, "pet") then return nil end
    local f = A.Str(A.Safe(_G.UnitCreatureFamily, "pet")); return f or lastFam      -- hidden in a fight: what it was
  end
  -- 5.0.854: no demon out: a light that breathes round the icon to summon. The game runs the movement itself, nothing ticks. Quiet while you are dead, mounted or on a flight, where you have no demon anyway
  function T.NoDemon() return lastFam == nil and not A.Yes(_G.UnitIsDeadOrGhost, "player") and not A.Yes(_G.UnitOnTaxi, "player") and not A.Yes(_G.IsMounted) and not A.Yes(_G.UnitInVehicle, "player") end
  local function light(b, on2)
    if on2 and not b.am5lit then
      local t = b:CreateTexture(nil, "OVERLAY", nil, 3); t:SetTexture("Interface\\Buttons\\UI-ActionButton-Border"); if t.SetBlendMode then t:SetBlendMode("ADD") end t:SetPoint("CENTER"); t:SetSize(SIZE * 2.05, SIZE * 2.05); t:SetVertexColor(.82, .45, 1); b.am5lit = t
      if t.CreateAnimationGroup then pcall(function() local g2 = t:CreateAnimationGroup(); g2:SetLooping("BOUNCE"); local an = g2:CreateAnimation("Alpha"); an:SetFromAlpha(.25); an:SetToAlpha(1); an:SetDuration(.7); if an.SetSmoothing then an:SetSmoothing("IN_OUT") end t.g = g2 end) end
    end
    local t = b.am5lit; if not t or t.up == (on2 or false) then return end
    t.up = on2 or false; t:SetShown(t.up); if t.g then if t.up then t.g:Play() else t.g:Stop() end end
  end
  function T.DemonState()
    lastFam = famNow()
    do      -- the single icon, or in the other layouts the demon that suits you best
      local lit = get("demonGlow") ~= false and T.NoDemon(); local one = dbtn.M and dbtn.M:IsShown() and "M" or nil
      if lit and not one then for key, b in pairs(dbtn) do if key ~= "M" and b.d and b:IsShown() and (b.d.fam == pickFam or one == nil or type(one) == "number" and key < one and not (dbtn[one].d.fam == pickFam)) then one = key end end end
      for key, b in pairs(dbtn) do light(b, lit and key == one) end
    end
    for key, b in pairs(dbtn) do
      if b.d and key == "M" then      -- 5.0.824: the single icon: the best one now. Green border: it is out. Yellow: something else (small picture in the corner) or nothing is out
        local out = lastFam == b.d.fam; b.out = out; b.icon:SetDesaturated(false); b.icon:SetAlpha(1); b.pip:Hide()
        tint(b, out and STC.good or STC.warn, 2)
        local ic; if not out and lastFam then for _, d in ipairs(DEMONS) do if d.fam == lastFam then ic = A.SpellIcon("Summon " .. d.fam) or d.icon end end end
        b.mini:SetShown(ic ~= nil); b.miniBg:SetShown(ic ~= nil); if ic then b.mini:SetTexture(ic) end
      elseif b.d then
        local out = lastFam == b.d.fam; local pick = pickFam == b.d.fam and get("demonPick") ~= false
        b.out = out; b.icon:SetDesaturated(not out and lastFam ~= nil); b.icon:SetAlpha(out and 1 or lastFam and .6 or .9)
        tint(b, out and STC.good or (not lastFam and pick) and STC.warn or { .36, .28, .55 }, out and 2 or 1); b.pip:SetShown(pick)
      end
    end
  end
  local function advise() if ns.DemonPick and ns.DemonPick.Advise then local ok, pk, why = pcall(ns.DemonPick.Advise); pickFam, pickWhy = ok and pk or nil, ok and why or nil end end
  local function demonTip(b)
    local GT = _G.GameTooltip; if not GT then return end
    advise(); T.DemonState(); if b == dbtn.M and pickFam and pickFam ~= b.d.fam and get("demonPick") ~= false then ns.Ev.Coalesce(MOD, .3, T.Paint) end      -- asked again now: somebody may have gone into bear form or got a role since
    local d = b.d; local DP = ns.DemonPick; local sh = A.ItemCount(SHARD)
    GT:SetOwner(b, "ANCHOR_TOP"); GT:AddLine(d.fam, .72, .5, 1)
    if b.out then GT:AddLine("Out now.", STC.good[1], STC.good[2], STC.good[3]) else GT:AddLine(lastFam and ("Not out. You have your " .. lastFam .. ".") or "No demon out.", .8, .8, .8) end
    local base = DP and DP.BASE[d.fam == "Incubus" and "Succubus" or d.fam]; if base then GT:AddLine(base[2]:sub(1, 1):upper() .. base[2]:sub(2) .. ".", .85, .88, .95, true) end
    if pickFam and get("demonPick") ~= false then
      if pickFam == d.fam then GT:AddLine("Better now: this one", .35, .9, .45) else GT:AddLine("Better now: " .. pickFam, 1, .8, .25) end
      if pickWhy then GT:AddLine(pickWhy:sub(1, 1):upper() .. pickWhy:sub(2) .. ".", .8, .8, .8, true) end
    end
    if b.out then GT:AddLine("Click: nothing, it is out already.", .6, .6, .6, true)
    elseif d.free then GT:AddLine("Click: summon it. No soul shard needed.", .6, .9, .6, true)
    else GT:AddLine(("Click: summon it. It needs a soul shard; you have %d."):format(sh), sh > 0 and .6 or 1, sh > 0 and .9 or .5, sh > 0 and .6 or .4, true) end
    GT:AddLine(A.SpellName(FD) ~= nil and "Right-click: Fel Domination first, so it comes fast. Also calls the same one again." or "Right-click: summon it again, even when it is out.", .6, .9, .6, true)
    if ends.fd and ends.fd > now() then GT:AddDoubleLine("Fel Domination ready in", short(ends.fd - now()), .72, .6, 1, 1, 1, 1) end
    if b == dbtn.M then GT:AddLine("Point here: your other demons open beside it. Border: green = out, yellow = not out.", .6, .6, .6, true)
    else GT:AddLine("Border: green = out. Green dot = suits you best now.", .6, .6, .6, true) end
    GT:Show()
    ns.Sched.After(0, function() if GT:IsShown() and GT:GetOwner() == b then GT:Show() end end)
  end
  -- 5.0.824: the other demons sit in a tray that opens while you point at the single icon. The game's own secure code opens and closes it, so it also works in a fight; where that is missing, Mentor opens it out of combat.
  local tray
  local function trayOver() return A.Yes(tray.IsMouseOver, tray, 6, -6, -6, 6) or A.Yes(dbtn.M.IsMouseOver, dbtn.M, 6, -6, -6, 6) end
  local function trayWatch()
    if not (tray and tray.soft and tray:IsShown()) then return end
    if not A.InCombat() and not trayOver() then tray.soft = nil; tray:Hide() return end
    ns.Sched.After(.3, trayWatch)
  end
  local function trayOpen() if tray and (tray.n or 0) > 0 and not tray:IsShown() and not A.InCombat() then tray.soft = true; tray:Show(); ns.Sched.After(.4, trayWatch) end end
  T.TrayOpen = trayOpen; function T.Tray() return tray, dbtn end
  local demonBtn
  local function mainBtn()
    if dbtn.M then return dbtn.M end
    local b = demonBtn("M"); if not b then return nil end
    b.miniBg = fill(b, "OVERLAY", 0, 0, 0, 1); b.miniBg:SetSize(15, 15); b.miniBg:SetPoint("BOTTOMRIGHT", -1, 1)
    b.mini = b:CreateTexture(nil, "OVERLAY", nil, 2); b.mini:SetSize(13, 13); b.mini:SetPoint("CENTER", b.miniBg); b.mini:SetTexCoord(.07, .93, .07, .93); b.mini:Hide(); b.miniBg:Hide()
    local ok, t = pcall(CreateFrame, "Frame", "AM5DemonTray", bar, "SecureHandlerBaseTemplate"); if not ok or not t then t = CreateFrame("Frame", "AM5DemonTray", bar) end
    tray = t; t:Hide(); t:EnableMouse(true); t.bg = fill(t, "BACKGROUND", .06, .07, .09, .92); t.bg:SetAllPoints(); t:SetFrameLevel((bar:GetFrameLevel() or 1) + 12)
    if b.SetFrameRef then
      pcall(b.SetFrameRef, b, "tray", t)
      b:SetAttribute("_onenter", [[ local t = self:GetFrameRef("tray"); if t and (self:GetAttribute("am5n") or 0) > 0 then t:Show(); t:RegisterAutoHide(0.35); t:AddToAutoHide(self) end ]])
    end
    b:HookScript("OnEnter", trayOpen)
    return b
  end
  function demonBtn(i)
    local b = dbtn[i]; if b then return b end
    local ok, nb = pcall(CreateFrame, "Button", "AM5Demon" .. i, bar, i == "M" and "SecureActionButtonTemplate,SecureHandlerEnterLeaveTemplate" or "SecureActionButtonTemplate"); if not ok or not nb then return nil end
    b = nb; b:SetSize(SIZE, SIZE); b:RegisterForClicks("AnyDown", "AnyUp"); b.d = DEMONS[i == "M" and 1 or i]
    b:SetAttribute("type1", "macro"); b:SetAttribute("type2", "macro")
    b.bg = fill(b, "BACKGROUND", .06, .07, .09, .94); b.bg:SetAllPoints(); edge(b, { .36, .28, .55 })
    b.icon = b:CreateTexture(nil, "ARTWORK"); b.icon:SetSize(SIZE - 6, SIZE - 6); b.icon:SetPoint("CENTER"); b.icon:SetTexCoord(.07, .93, .07, .93)
    b.pip = fill(b, "OVERLAY", .35, .9, .45, 1); b.pip:SetSize(6, 6); b.pip:SetPoint("TOPLEFT", 3, -3); b.pip:Hide()
    b.nm = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); b.nm:SetPoint("TOP", b, "BOTTOM", 0, -1); b.nm:SetTextColor(.72, .5, 1); b.nm:SetWidth(SIZE + GAP); b.nm:SetWordWrap(false)
    b.hl = b:CreateTexture(nil, "HIGHLIGHT"); b.hl:SetAllPoints(); b.hl:SetColorTexture(1, 1, 1, .1)
    local sc = i == "M" and b.HookScript or b.SetScript      -- the single icon keeps the template's own hover code
    sc(b, "OnEnter", demonTip); sc(b, "OnLeave", function() if _G.GameTooltip then _G.GameTooltip:Hide() end end)
    dbtn[i] = b; return b
  end
  -- what would show: { kind, index, spell known, stone in bags }
  function T.List()
    local have, out = scan(), {}
    for i, k in ipairs(KINDS) do
      local sp, it = spellOf(k), have[k.key]
      if get(k.key) ~= false and (sp or it) then out[#out + 1] = { k = k, i = i, sp = sp, it = it } end
    end
    return out
  end
  function T.Paint()
    if A.InCombat() then return end      -- secure buttons: no attribute, show, hide or move in combat; it is painted again when combat ends
    if not ns.Modules.IsOn(MOD) or get("bar") == false or not isWarlock() then if bar then bar:Hide() end return end
    local list = T.List()
    local dl = T.Demons()
    if #list == 0 and #dl == 0 then if bar then bar:Hide() end return end
    if not ensure() then return end
    local col = get("dir") == "col"
    local st = states()
    local best; if get("advice") ~= false then local okB, R = pcall(T.Better); best = okB and R.best or nil end
    for _, b in pairs(btns) do b:Hide() end; for _, b in pairs(dbtn) do b:Hide() end; local keep = tray and tray:IsShown() and trayOver(); if tray then tray:Hide() end      -- a refresh while you point at the demons does not close them
    for n, e in ipairs(list) do
      local b = btns[e.i]
      if b then
        b.it, b.sp = e.it, e.sp
        local make = e.sp and ("/cast " .. e.sp) or "/stopmacro"
        b:SetAttribute("macrotext1", e.it and useLine(e.k, e.it) or make); b:SetAttribute("macrotext2", make)
        b:ClearAllPoints()
        if col then b:SetPoint("TOPLEFT", bar, "TOPLEFT", 0, -(SIZE + GAP) - (n - 1) * (SIZE + GAP)) else b:SetPoint("TOPLEFT", bar, "TOPLEFT", GRIP + GAP + (n - 1) * (SIZE + GAP), 0) end
        b.icon:SetTexture((e.it and (e.it.icon or (ns.Api.Old.GetItemIcon and A.Safe(ns.Api.Old.GetItemIcon, e.it.id)))) or (e.sp and A.SpellIcon(e.sp)) or e.k.icon)
        b.icon:SetDesaturated(e.it == nil); b.icon:SetAlpha(e.it and 1 or .5)
        b.cnt:SetText(e.it and e.it.n > 1 and tostring(e.it.n) or ""); b.plus:SetShown(e.it == nil and e.sp ~= nil)
        b.pip:SetShown(e.k.weapon and best == e.k.key or false)      -- the better weapon stone now
        b.st, b.stWord = stateOf(e.k, e.it, st); if e.k.key == "soul" then lastState.soul = b.st end
        tint(b, STC[b.st] or STC.bad)
        b.nm:SetText(get("label") and e.k.word:gsub("stone$", "") or "")
        if e.it then local d = db(); d.ids = d.ids or {}; d.ids[e.k.key] = e.it.id end      -- remembered: the cooldown goes on after the last one is used up
        b:Show()
      end
    end
    local g = bar.grip
    g:SetSize(col and SIZE or GRIP, SIZE)
    local mode = get("demonRow"); local len, two, stack = #list * (SIZE + GAP), mode == "two" and #list > 0, mode == "stack"; local single = mode == "single"      -- the demons: after the stones with a small gap, or in a row (column) of their own
    if #dl > 0 then
      advise()
      local fd = A.SpellName(FD) ~= nil; local start = two and 0 or len + (#list > 0 and 7 or 0); local side = two and (SIZE + GAP + ((get("label") and not col) and 12 or 0)) or 0
      local top      -- single: the best one now; without a pick, the one that is out, else the first
      if single then
        lastFam = famNow()
        for _, e in ipairs(dl) do if get("demonPick") ~= false and e.d.fam == pickFam then top = e end end
        for _, e in ipairs(dl) do if not top and e.d.fam == lastFam then top = e end end
        top = top or dl[1]; local o = { { d = top.d, i = "M" } }; for _, e in ipairs(dl) do if e ~= top then o[#o + 1] = e end end
        if mainBtn() then dl = o; dbtn.M.d = top.d; dbtn.M:SetAttribute("am5n", #o - 1); tray.n = #o - 1 else single = false end
      end
      for n, e in ipairs(dl) do
        local b = demonBtn(e.i)
        if b then
          local sp = "Summon " .. e.d.fam
          b:SetAttribute("macrotext1", "/cast [nopet:" .. e.d.fam .. "] " .. sp); b:SetAttribute("macrotext2", (fd and ("/cast " .. FD .. "\n") or "") .. "/cast " .. sp)
          b.icon:SetTexture(A.SpellIcon(sp) or e.d.icon); b.nm:SetText(get("label") and ({ Voidwalker = "Void", Succubus = "Succ", Incubus = "Inc", Felhunter = "Felh", Felguard = "Felg" })[e.d.fam] or get("label") and e.d.fam or "")
          local at = start + (n - 1) * (SIZE + GAP); b:ClearAllPoints()
          local par = single and n > 1 and tray or bar; if b:GetParent() ~= par then b:SetParent(par) end
          if single and n > 1 then      -- in the tray: a column from the icon (a row when the bar itself is a column)
            local lab = get("label") and 12 or 0
            if col then b:SetPoint("TOPLEFT", tray, "TOPLEFT", 3 + (n - 2) * (SIZE + GAP), -3) else b:SetPoint("TOPLEFT", tray, "TOPLEFT", 3, -3 - (n - 2) * (SIZE + GAP + lab)) end
          elseif stack then      -- one on top of the other, hanging from the bar's shard (beside it when the bar itself is a column)
            local lab = get("label") and 12 or 0
            if col then b:SetPoint("TOPLEFT", bar, "TOPLEFT", n * (SIZE + GAP), 0) else b:SetPoint("TOPLEFT", bar, "TOPLEFT", GRIP + GAP, -n * (SIZE + GAP + lab)) end
          elseif col then b:SetPoint("TOPLEFT", bar, "TOPLEFT", side, -(SIZE + GAP) - at) else b:SetPoint("TOPLEFT", bar, "TOPLEFT", GRIP + GAP + at, -side) end
          b:Show()
        end
      end
      if single then
        local m, lab = #dl - 1, get("label") and 12 or 0; local M = dbtn.M; tray:ClearAllPoints()
        local sw, sh = _G.UIParent:GetWidth() or 1600, _G.UIParent:GetHeight() or 900; local sc = tonumber(get("scale")) or 1
        if col then
          tray:SetSize(6 + m * (SIZE + GAP) - GAP, SIZE + 6 + lab); local r = (M:GetRight() or 0) * sc
          if r + (m * (SIZE + GAP) + 10) * sc > sw then tray:SetPoint("TOPRIGHT", M, "TOPLEFT", -2, 3) else tray:SetPoint("TOPLEFT", M, "TOPRIGHT", 2, 3) end
        else
          tray:SetSize(SIZE + 6, 6 + m * (SIZE + GAP + lab) - GAP); local bt = (M:GetBottom() or sh) * sc
          if bt - (m * (SIZE + GAP + lab) + 10) * sc < 0 then tray:SetPoint("BOTTOMLEFT", M, "TOPLEFT", -3, 2) else tray:SetPoint("TOPLEFT", M, "BOTTOMLEFT", -3, -2 - lab) end
        end
        side = 0; len = start + SIZE + GAP; if keep and m > 0 then ns.Sched.After(0, trayOpen) end
      elseif stack then local m = #dl * (SIZE + GAP + ((get("label") and not col) and 12 or 0)); side = m; len = math.max(len, col and 0 or SIZE + GAP) else len = math.max(len, start + #dl * (SIZE + GAP)) end
      T.DemonState()
      if col then bar:SetSize(SIZE + side, SIZE + len) else bar:SetSize(GRIP + len, SIZE + side) end
    elseif col then bar:SetSize(SIZE, (#list + 1) * (SIZE + GAP) - GAP) else bar:SetSize(GRIP + #list * (SIZE + GAP), SIZE) end
    local shards = A.ItemCount(SHARD); g.n:SetText(tostring(shards)); if shards > 0 then g.n:SetTextColor(.85, .7, 1) else g.n:SetTextColor(1, .35, .35) end
    tint(g, STC[(st.shards and st.shards.state) or (shards >= 5 and "good" or shards >= 2 and "warn" or "bad")] or STC.bad)
    bar:SetScale(tonumber(get("scale")) or 1); place(); bar:Show(); readEnds(); T.Times()
  end
  function T.TakesDemons() return ns.Modules.IsOn(MOD) and get("bar") ~= false and isWarlock() and #T.Demons() > 0 end      -- the demons are on this bar: no demon card on the dock
  function T.Takes() return ns.Modules.IsOn(MOD) and get("bar") ~= false and isWarlock() end      -- this bar is up, so the old Stones card stays away
  function T.ResetPlace() db().pos = nil; if bar and not A.InCombat() then place() end end
  local EVS = { "BAG_UPDATE_DELAYED", "PLAYER_REGEN_ENABLED", "BAG_UPDATE_COOLDOWN", "SPELLS_CHANGED", "LEARNED_SPELL_IN_TAB", "PLAYER_EQUIPMENT_CHANGED", "GROUP_ROSTER_UPDATE", "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA" }
  function T.Apply()
    local want = ns.Modules.IsOn(MOD) and isWarlock()
    local go = function() ns.Ev.Coalesce(MOD, .3, T.Paint) end
    if want and not on then
      on = true
      for _, e in ipairs(EVS) do ns.Ev.On(e, MOD, go) end
      ns.Ev.OnUnit("UNIT_INVENTORY_CHANGED", "player", MOD, go)
      ns.Ev.On("PLAYER_REGEN_DISABLED", MOD .. "tray", function() if tray and tray.soft and not A.InCombat() then tray.soft = nil; tray:Hide() end end)      -- opened by Mentor and not by the game's own code: it could not be closed in the fight
      ns.Ev.On("BAG_UPDATE_COOLDOWN", MOD .. "cd", function() ns.Ev.Coalesce(MOD .. "cd", .2, T.Times) end)      -- also in a fight: only texts and the sweep
      ns.Ev.OnUnit("UNIT_PET", "player", MOD .. "pet", function() T.DemonState(); T.Times(); ns.Sched.After(.5, T.DemonState); if get("demonRow") == "single" then go() end end)
      for _, e in ipairs({ "PLAYER_MOUNT_DISPLAY_CHANGED", "PLAYER_CONTROL_GAINED", "PLAYER_CONTROL_LOST", "PLAYER_DEAD", "PLAYER_ALIVE", "PLAYER_UNGHOST" }) do ns.Ev.On(e, MOD .. "glow", function() T.DemonState(); ns.Sched.After(1, T.DemonState) end) end
      ns.Ev.On("PLAYER_REGEN_ENABLED", MOD .. "mix", function() ns.Sched.After(2, function() if on and T.Record() then T.Paint() end end) end)      -- the meter shows its numbers a moment after the fight
      ns.Ev.On("UNIT_AURA", MOD, function(_, unit) if A.InCombat() then return end if unit == "player" or tostring(unit):find("^party") or tostring(unit):find("^raid") then ns.Ev.Coalesce(MOD .. "aura", 2, T.Paint) end end)      -- a soulstone going on or off someone
      go()
    elseif not want and on then
      on = false
      for _, e in ipairs(EVS) do ns.Ev.Off(e, MOD) end
      ns.Ev.Off("UNIT_AURA", MOD); ns.Ev.Off("PLAYER_REGEN_ENABLED", MOD .. "mix"); ns.Ev.Off("UNIT_PET", MOD .. "pet"); for _, e in ipairs({ "PLAYER_MOUNT_DISPLAY_CHANGED", "PLAYER_CONTROL_GAINED", "PLAYER_CONTROL_LOST", "PLAYER_DEAD", "PLAYER_ALIVE", "PLAYER_UNGHOST" }) do ns.Ev.Off(e, MOD .. "glow") end ns.Ev.Off("BAG_UPDATE_COOLDOWN", MOD .. "cd"); ns.Ev.Off("PLAYER_REGEN_DISABLED", MOD .. "tray")
      if bar and not A.InCombat() then bar:Hide() end
    elseif want then go() end
  end
  function T.OnLogin()
    local d = db(); if not d.single824 then d.single824 = true; if get("demonRow") ~= "single" then S.Set(MOD, "demonRow", "single") end end      -- once: everybody starts on the single icon; a layout picked after that stays
    T.Apply()
  end
  do local base = T.Apply; T.Apply = function() base(); if ns.Checks and ns.Checks.StonesCard then ns.Sched.After(.5, function() pcall(ns.Checks.StonesCard) end) end if ns.PetWatch and ns.PetWatch.Refresh then ns.Sched.After(.6, function() pcall(ns.PetWatch.Refresh, true) end) end end end      -- the old card leaves (or comes back) with this bar
  function T.Report()
    local L = { "=== Stones report ===", ("warlock %s, feature on %s, bar setting %s, in combat %s, soul shards %d, last weapon stone %s"):format(tostring(isWarlock()), tostring(ns.Modules.IsOn(MOD)), tostring(get("bar")), tostring(A.InCombat()), A.ItemCount(SHARD), tostring(db().last)) }
    local have = scan()
    for i, k in ipairs(KINDS) do
      local sp, it, b = spellOf(k), have[k.key], btns[i]
      L[#L + 1] = ("%s: setting %s | make spell %s | in bags %s | on weapon %s | click: %s | right-click: %s"):format(k.word, tostring(get(k.key)), tostring(sp), it and (("%s x%d (item %d%s)"):format(it.name, it.n, it.id, it.equip and ", equipped kind" or "")) or "none",
        tostring(k.weapon and weaponOn(k, it) or false), b and tostring(b:GetAttribute("macrotext1")):gsub("\n", " / ") or "no button yet", b and tostring(b:GetAttribute("macrotext2")) or "no button yet")
    end
    do local t = {}; for _, e in ipairs(T.Demons()) do local b = dbtn[e.i]; t[#t + 1] = e.d.fam .. " (" .. (b and tostring(b:GetAttribute("macrotext2")):gsub("\n", " / ") or "no button yet") .. ")" end
      L[#L + 1] = ("demons: %s | out now: %s | pick: %s"):format(#t > 0 and table.concat(t, ", ") or "none known or off", tostring(famNow()), tostring(pickFam))
      L[#L + 1] = ("glow: setting %s, no demon out %s, lit now %s"):format(tostring(get("demonGlow") ~= false), tostring(T.NoDemon()), (function() for k, b in pairs(dbtn) do if b.am5lit and b.am5lit.up then return tostring(b.d.fam) end end return "no" end)())
      if dbtn.M then L[#L + 1] = ("single icon: %s | %d more in its tray | opens in a fight: %s | layout %s"):format(dbtn.M.d.fam, tray and tray.n or 0, dbtn.M.SetFrameRef and "yes" or "no, only out of combat", tostring(get("demonRow"))) end end
    do local R = T.Better(have); local mix, id = mine(); local m = mix[id]
      L[#L + 1] = ("better weapon stone: %s | %s | estimate Firestone %s, Spellstone %s | read: fire %s%% %s, shadow %s%% %s | tally: %s"):format(tostring(R.best), R.why, R.a and ("%.2f%%"):format(R.a) or "?", R.b and ("%.2f%%"):format(R.b) or "?", tostring(R.fp), tostring(R.fd), tostring(R.sp), tostring(R.sd), m and ("fire %d shadow %d casts %d fights %d"):format(m.f, m.s, m.c, m.n) or "no fight read yet") end
    local list = T.List()
    L[#L + 1] = (not isWarlock()) and "HIDDEN because: this character is not a Warlock" or (not ns.Modules.IsOn(MOD)) and "HIDDEN because: the feature is off (or another addon does this)" or get("bar") == false and "HIDDEN because: Bar is off"
      or #list == 0 and #T.Demons() == 0 and "HIDDEN because: you know no stone or demon spell and carry no stone" or ("should be showing %d button(s)"):format(#list)
    if bar then local x, y = bar:GetCenter(); L[#L + 1] = ("place: %s, %s | shown %s | scale %s"):format(tostring(x and math.floor(x)), tostring(y and math.floor(y)), tostring(bar:IsShown()), tostring(bar:GetScale())) end
    return table.concat(L, "\n")
  end
  function T.Preview()
    ns.Preview.Show(MOD, "Stones and demons preview", function(p)
      local list = T.List(); local dl = T.Demons(); if get("demonRow") == "single" then advise(); local t = dl[1]; for _, e in ipairs(dl) do if e.d.fam == pickFam then t = e end end; dl = { t } end
      for _, e in ipairs(dl) do list[#list + 1] = { sp = "Summon " .. e.d.fam, k = e.d } end; local n = math.max(1, #list)
      p:Box(0, 0, GRIP + n * (SIZE + GAP) + 8, SIZE + 8, .05, .06, .08, .9)
      p:Icon(8, 6, 16, I .. "INV_Misc_Gem_Amethyst_02"); p:Text(10, 24, tostring(A.ItemCount(SHARD)), .85, .7, 1)
      if #list == 0 then p:Text(GRIP + 8, 12, "No stone spell known", .8, .8, .8) end
      for i, e in ipairs(list) do p:Icon(4 + GRIP + GAP + (i - 1) * (SIZE + GAP), 4, SIZE - 4, (e.it and e.it.icon) or (e.sp and A.SpellIcon(e.sp)) or e.k.icon) end
      if get("times") ~= false and #list > 1 then p:Text(4 + GRIP + GAP + (SIZE + GAP), SIZE - 8, "22 m", 1, .82, .1) end; if get("cds") ~= false and #list > 0 then p:Text(4 + GRIP + GAP + 8, 14, "1m", 1, .9, .35) end
    end)
  end
  S.Define(MOD, {
    { key = "bar", default = true, kind = "check", label = "Bar", tip = "A small movable bar for Warlocks: your soul shards, one icon per stone, then your demons. Click an icon to make the stone, or to use the one you carry. Right-click always makes a new one.", tab = "Bar", preview = true },
    { key = "health", default = true, kind = "check", label = "Healthstone", tip = "Show the Healthstone icon. Click: use the one you carry, or make one.", tab = "Stones", preview = true },
    { key = "soul", default = true, kind = "check", label = "Soulstone", tip = "Show the Soulstone icon. Click: put it on the friend under your mouse, your friendly target or you; or make one.", tab = "Stones", preview = true },
    { key = "fire", default = true, kind = "check", label = "Firestone", tip = "Show the Firestone icon. Click: put it on your weapon, or make one.", tab = "Stones", preview = true },
    { key = "spell", default = true, kind = "check", label = "Spellstone", tip = "Show the Spellstone icon. Click: put it on your weapon, or make one.", tab = "Stones", preview = true },
    { key = "cds", default = true, kind = "check", label = "Cooldowns", tip = "A dark sweep with the time on a stone that is cooling down. It also runs in a fight, and when you carry none.", tab = "Bar", preview = true },
    { key = "times", default = true, kind = "check", label = "Timers", tip = "Time left: the soulstone on you or a friend, and the stone on your weapon. On the demon icon, in purple: when Fel Domination is ready again.", tab = "Bar", preview = true },
    { key = "demons", default = true, kind = "check", label = "Demons", tip = "Your demons on the bar: the best one for your group and dungeon, or one icon for each (see Layout). Click: summon it. Right-click: with Fel Domination when you know it. Works in a fight.", tab = "Demons", preview = true },
    { key = "demonPick", default = true, kind = "check", label = "Pick", tip = "The single icon shows the demon that suits your group and dungeon best. In the other layouts: a green dot on the demon that suits your group and dungeon best, with the reason in its tooltip.", tab = "Demons" },
    { key = "demonGlow", default = true, kind = "check", label = "Glow", tip = "The demon icon glows while you have no demon out. Not while you are dead, mounted or on a flight.", tab = "Demons" },
    { key = "demonRow", default = "single", kind = "choice", label = "Layout", choices = { { "single", "Single" }, { "two", "Under" }, { "stack", "Stack" }, { "one", "Same row" } }, tip = "Single: one icon with the best demon for your group and dungeon; point at it and the others open. Under: the demons in a row of their own under the stones. Stack: one on top of the other. Same row: after the stones, which makes a long bar.", tab = "Demons", preview = true },
    { key = "tank", default = "auto", kind = "choice", label = "Tank", choices = { { "auto", "Auto" }, { "yes", "Yes" }, { "no", "No" } }, tip = "Is there a tank in your group? Auto: the one marked as tank, a druid in bear form, else a Warrior, Paladin or Druid who is not the healer. Set it yourself when Mentor gets it wrong.", tab = "Demons" },
    { key = "d_imp", default = true, kind = "check", label = "Imp", tip = "Show the Imp.", tab = "Demons", preview = true },
    { key = "d_void", default = true, kind = "check", label = "Voidwalker", tip = "Show the Voidwalker.", tab = "Demons", preview = true },
    { key = "d_succ", default = true, kind = "check", label = "Succubus", tip = "Show the Succubus.", tab = "Demons", preview = true },
    { key = "d_inc", default = true, kind = "check", label = "Incubus", tip = "Show the Incubus.", tab = "Demons", preview = true },
    { key = "d_felh", default = true, kind = "check", label = "Felhunter", tip = "Show the Felhunter.", tab = "Demons", preview = true },
    { key = "advice", default = true, kind = "check", label = "Advice", tip = "The Firestone and Spellstone tooltips say which one is better for you now, from the Fire and Shadow damage you did in your last fights and what each stone gives. A green dot marks it on the bar.", tab = "Stones" },
    { key = "label", default = false, kind = "check", label = "Names", tip = "A short name under each icon.", tab = "Bar" },
    { key = "dir", default = "row", kind = "choice", label = "Layout", choices = { { "row", "Row" }, { "col", "Column" } }, tip = "Icons side by side, or stacked.", tab = "Bar" },
    { key = "scale", default = 1, kind = "slider", min = .6, max = 1.8, step = .1, label = "Scale", tip = "Size of the whole bar.", tab = "Bar" },
    { key = "locked", default = false, kind = "check", label = "Lock", tip = "Lock the bar's place. On: dragging the shard does nothing.", tab = "Bar" },
  })
  S.OnChange(MOD, MOD, function() T.Apply() end)
end
ns.Mark("Helpers/Heal")

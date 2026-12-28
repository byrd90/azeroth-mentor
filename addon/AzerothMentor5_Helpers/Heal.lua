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
  b:SetScript("OnDragStart", function(s) if not A.InCombat() and not get("locked") then s.am5drag = true; s:StartMoving() end end)
  b:SetScript("OnDragStop", function(s) s:StopMovingOrSizing(); s.am5drag = nil; local p, _, r, x, y = s:GetPoint(); db().pos = { p = p, r = r, x = x, y = y } end)
  b:HookScript("OnClick", function(_, which) if which == "RightButton" then H.Order() end end)
  b:HookScript("PostClick", function() ns.Sched.After(.1, function() H.Paint() end) end)
  b:SetScript("OnEnter", function(s)
    if ns.UseMenu and ns.UseMenu.Enter(H, s) then return end
    if not _G.GameTooltip then return end
    local use = H.List()
    GameTooltip:SetOwner(s, "ANCHOR_TOP"); GameTooltip:AddLine("Mentor: " .. cfg.label:lower(), 1, 1, 1)
    if #use == 0 then GameTooltip:AddLine(cfg.none .. " in your bags.", .8, .8, .8, true)
    else
      GameTooltip:AddLine("Each press uses the next item, in this order (out of combat it starts again at the first):", .8, .8, .8, true)
      local nxt = tonumber((s:GetAttribute("idx"))) or 1
      for i, it in ipairs(use) do GameTooltip:AddLine(("%s%d. %s  x%d"):format(i == nxt and "> " or "   ", i, it.name, it.count), i == nxt and 1 or .7, i == nxt and 1 or .7, i == nxt and .4 or .7) end
    end
    GameTooltip:AddLine("Key: Game Menu > Key Bindings > AddOns, or Set key in the " .. cfg.label .. " settings.", .6, .9, .6, true)
    if get("menu") == "shift" then GameTooltip:AddLine("Hold Shift: a menu of everything you carry.", .6, .9, .6, true) end
    GameTooltip:AddLine("Drag to move. Right-click: priority, turn items on or off.", .6, .6, .6, true)
    GameTooltip:Show()
    -- 5.0.420: wrapped lines are measured after the first Show, so the box was a line too short and the last line hung outside it; sized again a moment later
    ns.Sched.After(0, function() if GameTooltip:IsShown() and GameTooltip:GetOwner() == s then GameTooltip:Show() end end)
  end)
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
  { key = "locked", default = false, kind = "check", label = "Lock", tip = "Lock the button's place. On: dragging does nothing.", tab = "Button" },
  { key = "menu", default = "shift", kind = "choice", label = "Menu", choices = { { "shift", "Shift" }, { "hover", "Hover" }, { "off", "Off" } }, tip = "A menu of everything you carry of this kind, with what each one gives. Shift: hold Shift while pointing at the button. Hover: opens as soon as you point at it.", tab = "Menu" },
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
ns.Mark("Helpers/Heal")

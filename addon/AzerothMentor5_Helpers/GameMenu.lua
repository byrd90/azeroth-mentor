-- Azeroth Mentor in the game's own places: the Esc menu (one split button: left = Azeroth Mentor, right = the addon manager, placed with the other addons'
-- buttons) and the addon compartment (the minimap addon list). Turn off in Settings > Addons > Options.
local ns = AzerothMentor5NS
local GM = {}; ns.GameMenu = GM
local S = ns.Settings
local function on() return ns.Modules.IsOn("gamemenu") and S.Get("gamemenu", "btn") ~= false end
local function split() return S.Get("gamemenu", "split") ~= false end
GM.On = on
local function closeMenu() if _G.HideUIPanel and _G.GameMenuFrame then pcall(_G.HideUIPanel, _G.GameMenuFrame) end end
local function openCore() closeMenu(); ns.Shell.Toggle() end
local function openAddons() closeMenu(); ns.AddonMgr.Open() end
GM.OpenCore, GM.OpenAddons = openCore, openAddons

local MYTEXT = "Azeroth Mentor 5"
local BLIZ = {}
for _, k in ipairs({ "OPTIONS", "BLIZZARD_STORE", "ADDONS", "EDIT_MODE", "HUD_EDIT_MODE_MENU", "HELP_BUTTON", "MACROS", "LOG_OUT", "EXIT_GAME", "RETURN_TO_GAME", "SETTINGS", "GAMEMENU_OPTIONS", "GAMEMENU_SUPPORT", "GAMEMENU_HELP", "KEY_BINDINGS" }) do
  local t = _G[k]; if type(t) == "string" then BLIZ[t] = true end
end
local legacyBtn
local function actives(self)
  local out = {}
  local pool = self.buttonPool
  if pool and pool.EnumerateActive then for b in pool:EnumerateActive() do out[#out + 1] = b end end
  -- 5.0.404: addons such as Polestar add their own button frames to the menu (not from the game's pool); they count for the overlap check too
  local seen = {}; for _, b in ipairs(out) do seen[b] = true end
  if self.GetChildren then
    for _, c in ipairs({ self:GetChildren() }) do
      if not seen[c] and c.IsObjectType and c:IsObjectType("Button") and c.IsShown and c:IsShown() and (c:GetWidth() or 0) > 60 and (c:GetHeight() or 0) > 14 and c ~= legacyBtn then out[#out + 1] = c end
    end
  end
  return out
end
local function text(b) return b.GetText and b:GetText() or nil end

-- the split button: the game's own button stays as the frame; two click areas sit on it. The text uses the same font object as the game's other buttons
-- (reading the font off our own button gave a stray default font), and the left half carries the addon's icon.
local function fontFrom(btn, act)
  -- face, size and flags of a sibling button's own text, so ours matches the game's (and the classic red buttons)
  local function gf(b) local f = b and ((b.GetFontString and b:GetFontString()) or b.Text); if f and f.GetFont then local face, size, fl = f:GetFont(); if face and size then return face, size, fl end end end
  for _, b in ipairs(act or {}) do if b ~= btn then local face, size, fl = gf(b); if face then return face, size, fl end end end
  local face, size, fl = gf(btn); if face then return face, size, fl end
  local o = _G.GameFontHighlight or _G.GameFontNormal
  if o and o.GetFont then return o:GetFont() end
end
-- shrink a half's text until it fits (never below 9 pt)
local function fit(h, face, size, fl, avail)
  local sz = size
  h.t:SetFont(face, sz, fl or "")
  while sz > 9 and (h.t:GetStringWidth() or 0) > avail do sz = sz - 1; h.t:SetFont(face, sz, fl or "") end
end
local function makeSplit(btn, act)
  local face, size, fl = fontFrom(btn, act)
  local s = btn.am5Split
  if not s then
    s = {}
    s.left = CreateFrame("Button", nil, btn); s.right = CreateFrame("Button", nil, btn)
    for _, h in ipairs({ s.left, s.right }) do
      h:SetFrameLevel((btn:GetFrameLevel() or 1) + 2)
      h.t = h:CreateFontString(nil, "OVERLAY"); h.t:SetPoint("CENTER")
      h.hl = h:CreateTexture(nil, "HIGHLIGHT"); h.hl:SetAllPoints(); h.hl:SetColorTexture(1, 1, 1, .12)
    end
    s.icon = s.left:CreateTexture(nil, "OVERLAY"); s.icon:SetSize(16, 16); s.icon:SetPoint("LEFT", 10, 0); s.icon:Hide()
    s.div = btn:CreateTexture(nil, "OVERLAY"); s.div:SetColorTexture(1, 1, 1, .22); s.div:SetWidth(1)
    s.left:SetScript("OnClick", openCore); s.right:SetScript("OnClick", openAddons)
    for _, h in ipairs({ s.left, s.right }) do
      h:SetScript("OnEnter", function(self) if GameTooltip then GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); GameTooltip:SetText(self.tt, 1, .82, 0); GameTooltip:AddLine(self.td, 1, 1, 1, true); GameTooltip:Show() end end)
      h:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    end
    s.left.tt, s.left.td = "Azeroth Mentor core", "Opens the Azeroth Mentor window."
    s.right.tt, s.right.td = "Addons", "Right half: opens Azeroth Mentor's addon manager: turn addons on and off in sections, CPU and memory, errors and performance."
    btn.am5Split = s
  end
  local w = btn:GetWidth() or 200
  local lw = math.floor(w * .6)
  s.left:ClearAllPoints(); s.left:SetPoint("TOPLEFT", 1, -1); s.left:SetPoint("BOTTOMLEFT", 1, 1); s.left:SetWidth(lw)
  s.right:ClearAllPoints(); s.right:SetPoint("TOPRIGHT", -1, -1); s.right:SetPoint("BOTTOMRIGHT", -1, 1); s.right:SetWidth(w - lw - 2)
  s.div:ClearAllPoints(); s.div:SetPoint("TOP", btn, "TOPLEFT", lw + 1, -5); s.div:SetPoint("BOTTOM", btn, "BOTTOMLEFT", lw + 1, 5)
  if btn.SetText then btn:SetText("") end
  for _, h in ipairs({ s.left, s.right }) do h.t:SetTextColor(1, 1, 1, 1) end
  local ic = nil   -- no icon on the Esc button (it looked busy next to the other buttons)
  -- a text without a font is invisible, so every half gets a font first (the game's own, else a stock one), then the size is tuned
  local stock = _G.GameFontHighlight or _G.GameFontNormal
  for _, h in ipairs({ s.left, s.right }) do
    local ok = face and pcall(h.t.SetFont, h.t, face, math.max(10, (size or 13) - 2), fl or "")
    if not (ok and h.t:GetFont()) and stock then h.t:SetFontObject(stock) end
  end
  s.left.t:SetText("|cffe6a673AM|r Core"); s.right.t:SetText("Addons")   -- the tan part matches how the other addon buttons colour their names
  if face then
    pcall(function()
      local base = math.max(10, (size or 13) - 2)   -- a little smaller than the other buttons so both halves fit
      fit(s.left, face, base, fl, lw - (ic and 34 or 14)); fit(s.right, face, base, fl, (w - lw - 2) - 14)
      local _, a = s.left.t:GetFont(); local _, b2 = s.right.t:GetFont(); local m = math.min(a or base, b2 or base)
      s.left.t:SetFont(face, m, fl or ""); s.right.t:SetFont(face, m, fl or "")
    end)
  end
  s.icon:Hide(); s.left.t:ClearAllPoints(); s.left.t:SetPoint("CENTER")
  s.left:Show(); s.right:Show(); s.div:Show()
end
local function clearSplit(btn)
  local s = btn.am5Split
  if s then s.left:Hide(); s.right:Hide(); s.div:Hide() end
end

-- Azeroth Mentor 4.6 (when it is installed too) adds its own "Azeroth Mentor" button to this same menu and marks the pooled button with its own amSplit field.
-- 5.0 uses a different caption and its own field, hides the 4.6 button, and drops the 4.6 compartment entry, so only one entry shows.
local function hideOld(act, mine)
  for _, b in ipairs(act) do
    if b ~= mine and (rawget(b, "amSplit") ~= nil or text(b) == "Azeroth Mentor") then
      local o = rawget(b, "amSplit"); if type(o) == "table" then for _, k in ipairs({ "left", "right", "div" }) do if o[k] and o[k].Hide then o[k]:Hide() end end end
      if b.SetText then b:SetText("") end
      b:Hide(); b.layoutIndex = nil
    end
  end
end
-- Skin addons (EllesmereUI and others) strip the game's red button art from every button in the menu from their own hook on InitButtons. That hook runs
-- before ours, so our button was added after it and showed the red art the first time the menu opened. When a button next to ours has its art hidden,
-- hide ours the same way (the texture parts of our own button only; never the game's menu code).
local function matchSkin(mine, act)
  local skinned
  for _, b in ipairs(act) do
    if b ~= mine and b.Left and b.Left.GetAlpha and (b.Left:GetAlpha() or 1) < .1 then skinned = true; break end
  end
  -- a skinned menu draws its own flat fill and hairline on every button; ours had its art hidden but nothing drawn instead, so it looked borderless and touching the button above.
  -- draw the same flat look (dark fill, 1px lighter edge) behind the two halves
  if skinned and not mine.am5Flat then
    mine.am5Flat = {}
    local e = mine:CreateTexture(nil, "BACKGROUND", nil, 1); e:SetAllPoints(); e:SetColorTexture(.2, .2, .21, 1)
    local f = mine:CreateTexture(nil, "BACKGROUND", nil, 2); f:SetPoint("TOPLEFT", 1, -1); f:SetPoint("BOTTOMRIGHT", -1, 1); f:SetColorTexture(.12, .12, .13, 1)
    mine.am5Flat.e, mine.am5Flat.f = e, f
  end
  if mine.am5Flat then local on = skinned and true or false; mine.am5Flat.e:SetShown(on); mine.am5Flat.f:SetShown(on) end
  if not skinned or mine.am5Matched then return end
  mine.am5Matched = true
  local fsr = mine.GetFontString and mine:GetFontString()
  local own = mine.am5Split and mine.am5Split.div
  for _, r in ipairs({ mine:GetRegions() }) do
    if r and r.IsObjectType and r:IsObjectType("Texture") and r ~= fsr and r ~= own and not (mine.am5Flat and (r == mine.am5Flat.e or r == mine.am5Flat.f)) and r.SetAlpha then pcall(r.SetAlpha, r, 0) end
  end
  for _, k in ipairs({ "Left", "Middle", "Right" }) do
    local t = mine[k]
    if t and t.SetAlpha then
      pcall(t.SetAlpha, t, 0)
      if _G.hooksecurefunc and not t.am5Hook then t.am5Hook = true; pcall(hooksecurefunc, t, "SetAlpha", function(self, a) if a > 0 and mine.am5Matched then self:SetAlpha(0) end end) end
    end
  end
end
-- 5.0.276: skin and list addons (EllesmereUI, Polestar) can place the menu's buttons themselves, after the game's layout, and then our button sat on top of the one
-- above it with an empty slot left below. If our button overlaps another shown button, put it straight under the addon button it belongs after.
local function overlaps(a, b)
  local at, ab, al, ar = a:GetTop(), a:GetBottom(), a:GetLeft(), a:GetRight()
  local bt, bb, bl, br = b:GetTop(), b:GetBottom(), b:GetLeft(), b:GetRight()
  if not (at and ab and al and ar and bt and bb and bl and br) then return false end
  return at - 2 > bb and bt - 2 > ab and ar > bl and br > al
end
local function unoverlap(mine, after, act)
  if not (mine and mine:IsShown()) then return end
  local clash
  for _, b in ipairs(act) do if b ~= mine and b:IsShown() and overlaps(mine, b) then clash = true; break end end
  if not clash then return end
  local gap = 4
  local rows = {}
  for _, b in ipairs(act) do if b ~= mine and b:IsShown() and b:GetTop() then rows[#rows + 1] = b end end
  table.sort(rows, function(x, y) return x:GetTop() > y:GetTop() end)
  for i = 1, #rows - 1 do local g = (rows[i]:GetBottom() or 0) - (rows[i + 1]:GetTop() or 0); if g > 0 and g < 12 then gap = g; break end end
  local anchor = after
  if not (anchor and anchor:IsShown()) then anchor = nil end
  for _, b in ipairs(rows) do      -- the lowest addon button wins when it sits below the preferred one (a skin addon's own button, e.g. Polestar)
    if text(b) ~= _G.ADDONS and not BLIZ[text(b) or ""] and (not anchor or (b:GetBottom() or 0) < (anchor:GetBottom() or 0)) then anchor = b end
  end
  if not anchor then return end
  mine:ClearAllPoints(); mine:SetPoint("TOP", anchor, "BOTTOM", 0, -gap)
end
local function build(self)
  if not on() then return end
  local mine
  pcall(self.AddButton, self, MYTEXT, openCore)
  local act = actives(self)
  for _, b in ipairs(act) do if text(b) == MYTEXT then mine = b end end
  hideOld(act, mine)
  for _, b in ipairs(act) do if b ~= mine and b.am5Split then clearSplit(b) end end   -- pooled buttons are reused: take the split off any that held ours earlier
  if mine then
    -- place it with the other addons' buttons: after the last button that is not one of the game's own, before the game's AddOns button
    local addons, after
    for _, b in ipairs(act) do
      if b ~= mine then
        local t = text(b)
        if t == _G.ADDONS then addons = b end
      end
    end
    for _, b in ipairs(act) do
      if b ~= mine and b.layoutIndex and addons and addons.layoutIndex and b.layoutIndex < addons.layoutIndex and not BLIZ[text(b) or ""] then
        if not after or b.layoutIndex > after.layoutIndex then after = b end
      end
    end
    if after then mine.layoutIndex = after.layoutIndex + 0.01
    elseif addons and addons.layoutIndex then mine.layoutIndex = addons.layoutIndex - 0.5 end
    if split() then local ok, err = pcall(makeSplit, mine, act); GM.lastErr = (not ok) and tostring(err) or nil else clearSplit(mine) end
  end
  if mine then pcall(matchSkin, mine, act); ns.Sched.After(0, function() pcall(matchSkin, mine, actives(self)) end) end
  if mine then
    local aft
    for _, b in ipairs(act) do if b ~= mine and b.layoutIndex and mine.layoutIndex and b.layoutIndex < mine.layoutIndex and not BLIZ[text(b) or ""] and (not aft or b.layoutIndex > aft.layoutIndex) then aft = b end end
    for _, d in ipairs({ 0, .15, .3, .6, 1 }) do ns.Sched.After(d, function() pcall(unoverlap, mine, aft, actives(self)) end) end
  end
  if self.Layout then pcall(self.Layout, self) end
  if mine and split() then local ok, err = pcall(makeSplit, mine, act); GM.lastErr = (not ok) and tostring(err) or GM.lastErr end   -- sizes are final after the layout
  -- NOTE: this used to call the game's own InitButtons a second time from a timer. That ran the game's menu code from this addon, which marks the
  -- menu buttons as tainted, and the game then blocked Log Out ("blocked from an action only available to the Blizzard UI"). Never call the game's own
  -- menu functions from here; only hook after them.
end

local function legacy(gm)
  local anchor = _G.GameMenuButtonAddons
  if not (anchor and anchor.GetPoint and CreateFrame) then return end
  if not legacyBtn then
    legacyBtn = CreateFrame("Button", "AzerothMentorGameMenuButton", gm, "GameMenuButtonTemplate")
    legacyBtn:SetText(MYTEXT); legacyBtn:SetScript("OnClick", openCore)
    for _, c in ipairs({ gm:GetChildren() }) do
      if c ~= legacyBtn and c.GetPoint then
        local p, rel, rp, x, y = c:GetPoint(1)
        if rel == anchor then
          legacyBtn:ClearAllPoints(); legacyBtn:SetPoint("TOP", anchor, "BOTTOM", 0, -1); legacyBtn:SetSize(anchor:GetWidth(), anchor:GetHeight())
          c:ClearAllPoints(); c:SetPoint(p, legacyBtn, rp, x, y)
          gm:SetHeight(gm:GetHeight() + anchor:GetHeight() + 1)
          break
        end
      end
    end
  end
  legacyBtn:SetShown(on())
end

local done
function GM.Hook()
  if done then return end
  local gm = _G.GameMenuFrame
  if type(gm) ~= "table" or not gm.GetObjectType then return end
  done = true
  if gm.AddButton and _G.hooksecurefunc then pcall(hooksecurefunc, gm, "InitButtons", function(self) pcall(build, self) end)
  else pcall(legacy, gm); if gm.HookScript then pcall(gm.HookScript, gm, "OnShow", function(self) pcall(legacy, self) end) end end
end
function GM.Refresh() if legacyBtn then legacyBtn:SetShown(on()) end end

-- the addon compartment (the little addon list by the minimap)
function GM.Compartment()
  local C = _G.AddonCompartmentFrame
  if GM.compDone or type(C) ~= "table" or not C.RegisterAddon then return end
  GM.compDone = true
  local reg = rawget(C, "registeredAddons")
  if type(reg) == "table" and C.UnregisterAddon then for _, e in ipairs({ unpack(reg) }) do if type(e) == "table" and e.text == "Azeroth Mentor" then pcall(C.UnregisterAddon, C, e) end end end
  local icon = (_G.C_AddOns and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata("AzerothMentor5", "IconTexture")) or (_G.GetAddOnMetadata and _G.GetAddOnMetadata("AzerothMentor5", "IconTexture"))
  pcall(C.RegisterAddon, C, {
    text = "Azeroth Mentor 5", icon = icon, notCheckable = true, registerForAnyClick = true,
    func = function(_, _, _, _, mouse) if mouse == "RightButton" then openAddons() else ns.Shell.Toggle() end end,
    funcOnEnter = function(btn) if GameTooltip then GameTooltip:SetOwner(btn, "ANCHOR_LEFT"); GameTooltip:SetText("Azeroth Mentor", 1, .82, 0); GameTooltip:AddLine("Left-click: open Azeroth Mentor.\nRight-click: open the addon manager.", 1, 1, 1, true); GameTooltip:Show() end end,
    funcOnLeave = function() if GameTooltip then GameTooltip:Hide() end end,
  })
end
-- 5.0.405: an "Azeroth Mentor" page in the game's Options > AddOns list (like the other addons), with buttons that open Mentor and its addon manager
function GM.OptionsPage()
  if GM.optDone then return end
  local St = _G.Settings
  if type(St) ~= "table" or not St.RegisterCanvasLayoutCategory or not St.RegisterAddOnCategory or not CreateFrame then return end
  GM.optDone = true
  local pf = CreateFrame("Frame", nil, UIParent); pf:Hide()
  local t = pf:CreateFontString(nil, "ARTWORK", "GameFontNormalHuge"); t:SetPoint("TOPLEFT", 16, -16); t:SetText("|cffe6a673AM|r Azeroth Mentor")
  local d = pf:CreateFontString(nil, "ARTWORK", "GameFontHighlight"); d:SetPoint("TOPLEFT", t, "BOTTOMLEFT", 0, -10); d:SetWidth(520); d:SetJustifyH("LEFT")
  d:SetText("Everything is in Azeroth Mentor's own window.")
  local function btn(label, y, fn, tip)
    local b = CreateFrame("Button", nil, pf, "UIPanelButtonTemplate"); b:SetSize(200, 26); b:SetPoint("TOPLEFT", d, "BOTTOMLEFT", 0, y); b:SetText(label)
    b:SetScript("OnClick", function() if _G.HideUIPanel and _G.SettingsPanel then pcall(HideUIPanel, _G.SettingsPanel) end fn() end)
    b:SetScript("OnEnter", function(self) if GameTooltip then GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); GameTooltip:SetText(label, 1, .82, 0); GameTooltip:AddLine(tip, 1, 1, 1, true); GameTooltip:Show() end end)
    b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
  end
  btn("Open Mentor", -14, openCore, "Opens the Azeroth Mentor window (its Settings page has every option).")
  btn("Addons", -48, openAddons, "Opens Azeroth Mentor's addon manager: turn addons on and off, CPU and memory, errors.")
  local ok, cat = pcall(St.RegisterCanvasLayoutCategory, pf, "Azeroth Mentor")
  if ok and cat then pcall(St.RegisterAddOnCategory, cat) end
end
function GM.OnLogin()
  GM.Hook(); GM.Refresh(); pcall(GM.OptionsPage)
  local function try() GM.tries = (GM.tries or 0) + 1; GM.Compartment(); if not GM.compDone and GM.tries <= 8 then ns.Sched.After(5, try) end end
  ns.Sched.After(5, try)
end
function GM.Status() return ("Esc menu entry: on %s, split %s, hooked %s, compartment %s, last error %s"):format(tostring(on()), tostring(split()), tostring(done == true), tostring(GM.compDone == true), tostring(GM.lastErr)) end
function GM.Preview()
  ns.Preview.Show("gamemenu", "Esc menu preview", function(p)
    p:Box(0, 0, 160, 66, .08, .08, .1, .95); p:Box(10, 8, 140, 22, .2, .12, .1, 1); p:Text(22, 12, "AM Core", 1, .75, .45); p:Text(100, 12, "Addons", 1, 1, 1); p:Box(88, 10, 1, 18, 1, 1, 1, .3)
    p:Box(10, 36, 140, 22, .15, .15, .18, 1); p:Text(40, 40, "Options", .9, .9, .9)
  end)
end
S.Define("gamemenu", {
  { key = "btn", default = true, kind = "check", label = "Show", tip = "Show Azeroth Mentor in the Esc menu and the minimap addon list. Adds one button to the game menu (left half opens Mentor, right half the addon manager).", tab = "Menu", preview = true },
  { key = "split", default = true, kind = "check", label = "Split", tip = "Split the button in two (Core | Addons). Off: one plain button that opens Mentor.", tab = "Menu" },
})
S.OnChange("gamemenu", "gamemenu", function() GM.Refresh() end)
ns.Mark("Helpers/GameMenu")

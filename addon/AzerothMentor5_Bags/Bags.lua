-- Bags: compact bags. One tile per kind of item (drinks, food, potions, reagents, professions, quest items...): the icon of the item you carry most of
-- and the total count. Hover a tile: a card listing what you have. Click it: a card of real bag slots for that kind (right-click uses, drag moves,
-- Shift-click links, like the game's own bag slots).
-- Look: the Prism mock-up (design-options.html frames 3A-3D): tiles like the Home "Bags" tile, icon squares like the dock, rows like "In your bags";
-- the hover list is the dock popup and the slot list is the floating card. Every colour and size is in LOOK below (CSS values), so a draft can be
-- swapped in one place.
-- Combat: the slot buttons are secure action buttons. They are made, given their items, moved, shown and hidden ONLY out of combat; anything asked for in
-- combat waits for PLAYER_REGEN_ENABLED. In combat the slots you already opened keep working (an item stays usable), and their pictures and counts update.
-- Nothing is used, sold or deleted by Mentor: every use is your own right-click.
local ns = AzerothMentor5NS
local B = ns.Bags
local W, S, A = ns.Window, ns.Settings, ns.Api

-- ====================================================================================================================================================
-- LOOK: the visual constants, one table, taken from the Prism mock-up (design-options.html, frames 3A-3D, read with getComputedStyle).
--   pal: the Prism colours (CSS hex). mix: how much of a kind's colour goes over the window colour (0 = window, 1 = full colour), e.g. a tile fill is
--   8 % of the kind's colour (Prism: #241F1B for orange #F0A05A over #13141B). Sizes are CSS pixels; fonts are the game font at the CSS size.
--   LOOK.drafts holds the three drafts (Settings > Compact bags > Look picks one); win, card, tip and slot are shared.
-- ====================================================================================================================================================
local function hex(h) return { tonumber(h:sub(1, 2), 16) / 255, tonumber(h:sub(3, 4), 16) / 255, tonumber(h:sub(5, 6), 16) / 255 } end
local LOOK = {
  draft = "tiles",                                         -- the default draft
  pal = {
    win = hex("13141B"), head = hex("181A23"), winEdge = hex("2F3344"),         -- window body, title bar, window outline
    card = hex("1B1D27"), cardEdge = hex("343849"), row = hex("232634"),        -- cards and the rows inside them
    btn = hex("2A2D3C"), popup = hex("15161E"), hint = hex("1F2029"),           -- buttons, the hover card, its hint pill
    text = hex("ECEEF6"), soft = hex("D5D8E4"), dim = hex("A2A7BA"), white = hex("FFFFFF"),
    bags = hex("F0A05A"), low = hex("EF8B7B"),                                  -- the Bags area colour (orange); bags nearly full (combat red)
  },
  mix = { fill = .08, edge = .20, hot = .45, chip = .18, track = .18, slot = .18, slotEdge = .32, headTint = .08, cardEdge = .25, badgeText = .18 },
  font = { title = 14, cardTitle = 15, big = 16, name = 13, label = 12, value = 13, small = 11, hint = 12 },
  drafts = {
    -- A. Prism tiles (3A "Bags" Home tile): chip with the item icon top left, big count top right in the kind's colour, name bottom left, 5 px bar under it
    tiles = { label = "Prism tiles", w = 100, pad = 8, radius = 10, chipPad = 4, chipR = 8, gap = 6, bar = 4, barGap = 4, name = true },
    -- B. Icon squares (3C dock): just the coloured chip and the icon, a count badge on its corner, a 2 px ring on the open kind. The most compact.
    icons = { label = "Icon squares", square = true, pad = 5, radius = 12, chipPad = 6, chipR = 9, gap = 5, badge = 16, badgeR = 5, ring = 2 },
    -- C. Rows (3D "In your bags"): slot chip with the count, the name, tag pills under it. Reads best with many kinds.
    rows = { label = "Rows", row = true, w = 228, pad = 8, radius = 10, chipPad = 8, chipR = 8, gap = 8, pill = 17, pillR = 5, pillPad = 6 },
  },
  win  = { radius = 10, head = 34, chip = 22, chipR = 6, pad = 12, bar = 5 },
  card = { radius = 12, pad = 10, head = 40, chip = 26, chipR = 8, close = 24, closeR = 7, pill = 20, pillR = 6, strata = "DIALOG", secHead = 18 },
  tip  = { w = 282, radius = 12, padX = 12, padY = 11, chip = 24, chipR = 7, bar = 6, rowH = 24, icon = 16, max = 20, hint = 28, hintR = 8 },
  slot = { gap = 6, radius = 8, inset = 3 },
}
B.LOOK = LOOK
local P, MX, FT = LOOK.pal, LOOK.mix, LOOK.font

-- ---------- colours ----------
local function kc(c) return c or P.bags end
local function mix(c, k, base) c, base = kc(c), base or P.win; return base[1] + (c[1] - base[1]) * k, base[2] + (c[2] - base[2]) * k, base[3] + (c[3] - base[3]) * k end
local function rgb(c) return c[1], c[2], c[3] end

-- ---------- text: the mock-up's fonts (Nunito Sans, Outfit for titles; bundled in AzerothMentor5\Media\Fonts) at the Prism size ----------
-- the game font is the fallback when a bundled font will not load (Core/Fonts)
local FONT = _G.STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
local ROLE = { [FT.title] = "head", [FT.cardTitle] = "head", [FT.big] = "headBold", [FT.value] = "semi", [FT.small] = "bold", [FT.label] = "semi" }
local function setf(fs, size, role)
  if not (fs and fs.SetFont) then return end
  fs.am5keep = true      -- this text picks its own font: the theme's font skin leaves it alone
  if ns.Fonts and ns.Fonts.Set then ns.Fonts.Set(fs, role or ROLE[size] or "body", size, "") else fs:SetFont(FONT, size, "") end
end
B.SetFont = setf
local function txt(parent, size, col, layer, role)
  local fs = parent:CreateFontString(nil, layer or "OVERLAY", "GameFontHighlight")
  setf(fs, size, role)
  if col then fs:SetTextColor(rgb(col)) end
  fs:SetJustifyH("LEFT"); if fs.SetWordWrap then fs:SetWordWrap(false) end
  return fs
end

-- ---------- rounded boxes: corner.tga quarter discs + three rectangles that do not overlap (so a see-through fill stays even) ----------
-- box(fr, R, sub) -> b; b:Paint(fill rgb, fill alpha, edge rgb or nil, edge width). The edge sits outside the box, under the fill.
-- top = true: only the top corners are round (a card's head band).
local CORNER = "Interface\\AddOns\\AzerothMentor5\\Core\\corner.tga"
local FLIP = { TOPLEFT = { 0, 1, 0, 1 }, TOPRIGHT = { 1, 0, 0, 1 }, BOTTOMLEFT = { 0, 1, 1, 0 }, BOTTOMRIGHT = { 1, 0, 1, 0 } }
local function shape(fr, layer, sub, R, x, top)
  local s, r = {}, R + x
  local function tex() local t = fr:CreateTexture(nil, layer, nil, sub); s[#s + 1] = t; return t end
  local c = tex(); c:SetPoint("TOPLEFT", r - x, x); c:SetPoint("BOTTOMRIGHT", fr, "BOTTOMRIGHT", -(r - x), -x)        -- centre column, full height
  local l = tex(); l:SetPoint("TOPLEFT", -x, -(r - x)); l:SetPoint("BOTTOMRIGHT", fr, "BOTTOMLEFT", r - x, top and -x or (r - x))
  local rt = tex(); rt:SetPoint("TOPRIGHT", x, -(r - x)); rt:SetPoint("BOTTOMLEFT", fr, "BOTTOMRIGHT", -(r - x), top and -x or (r - x))
  s.rects = 3
  for _, p in ipairs(top and { "TOPLEFT", "TOPRIGHT" } or { "TOPLEFT", "TOPRIGHT", "BOTTOMLEFT", "BOTTOMRIGHT" }) do
    local d = tex(); d:SetTexture(CORNER); d:SetSize(r, r); local f4 = FLIP[p]; d:SetTexCoord(f4[1], f4[2], f4[3], f4[4])
    local dx = (p:find("LEFT") and -x or x); local dy = (p:find("TOP") and x or -x); d:SetPoint(p, fr, p, dx, dy)
  end
  return s
end
local function box(fr, R, sub, top, layer)
  layer, sub = layer or "BACKGROUND", sub or 0
  local b = { fr = fr, R = R, top = top, fill = shape(fr, layer, math.min(7, sub + 1), R, 0, top), layer = layer, sub = sub }
  function b:Paint(f, fa, e, ew)
    for i, t in ipairs(self.fill) do if i <= 3 then t:SetColorTexture(f[1], f[2], f[3], fa or 1) else t:SetVertexColor(f[1], f[2], f[3], fa or 1) end end
    if e then
      ew = ew or 1
      if not self.edge or self.ew ~= ew then
        if self.edge then for _, t in ipairs(self.edge) do t:Hide() end end
        self.edge, self.ew = shape(self.fr, self.layer, self.sub, self.R, ew, self.top), ew
      end
      for i, t in ipairs(self.edge) do t:Show(); if i <= 3 then t:SetColorTexture(e[1], e[2], e[3], 1) else t:SetVertexColor(e[1], e[2], e[3], 1) end end
    elseif self.edge then for _, t in ipairs(self.edge) do t:Hide() end end
  end
  function b:Show(on) for _, t in ipairs(self.fill) do t:SetShown(on) end if self.edge then for _, t in ipairs(self.edge) do t:SetShown(on) end end end
  return b
end
local function C3(r, g, b) return { r, g, b } end
-- a thin rounded bar: track in the kind's soft colour, fill in the kind's colour. bar:Set(share, c)
local function newBar(parent, h)
  local bar = CreateFrame("Frame", nil, parent); bar:SetHeight(h)
  bar.track = box(bar, math.floor(h / 2), 0, false, "ARTWORK")
  bar.fg = CreateFrame("Frame", nil, bar); bar.fg:SetPoint("TOPLEFT"); bar.fg:SetPoint("BOTTOMLEFT"); bar.fg.b = box(bar.fg, math.floor(h / 2), 2, false, "ARTWORK")
  function bar:Set(share, c, w)
    self.track:Paint(C3(mix(c, MX.track))); self.fg.b:Paint(kc(c))
    self.fg:SetWidth(math.max(h, (w or self:GetWidth() or 0) * math.max(0, math.min(1, share or 0)))); self.fg:SetShown((share or 0) > 0)
  end
  return bar
end
local function short(n) n = tonumber(n) or 0; if n >= 10000 then return ("%dk"):format(math.floor(n / 1000)) elseif n >= 1000 then return ("%.1fk"):format(n / 1000) end return tostring(n) end
local function get(k) return S.Get("bags", k) end
local function say(t) if _G.UIErrorsFrame then UIErrorsFrame:AddMessage("Compact bags: " .. t, 1, .82, .3) end end
local function draft() local d = LOOK.drafts[get("look") or LOOK.draft]; return d or LOOK.drafts[LOOK.draft] end

-- ====================================================================================================================================================
-- the hover card (Prism 3C "Bags" dock popup): chip, title, count in the kind's colour, a 6 px bar, label / value rows, a hint pill
-- ====================================================================================================================================================
local tip
local function tipCard()
  if tip then return tip end
  local L = LOOK.tip
  tip = CreateFrame("Frame", "AM5BagsTip", UIParent); tip:SetFrameStrata("TOOLTIP"); tip:SetClampedToScreen(true); tip:Hide()
  tip.box = box(tip, L.radius, -8)
  tip.chip = CreateFrame("Frame", nil, tip); tip.chip:SetSize(L.chip, L.chip); tip.chip:SetPoint("TOPLEFT", L.padX, -L.padY); tip.chip.b = box(tip.chip, L.chipR, 0, false, "ARTWORK")
  tip.ico = tip.chip:CreateTexture(nil, "OVERLAY"); tip.ico:SetSize(L.chip - 6, L.chip - 6); tip.ico:SetPoint("CENTER"); tip.ico:SetTexCoord(.08, .92, .08, .92)
  tip.title = txt(tip, FT.title, P.text); tip.title:SetPoint("LEFT", tip.chip, "RIGHT", 8, 0)
  tip.big = txt(tip, FT.value); tip.big:SetPoint("RIGHT", tip, "TOPRIGHT", -L.padX, -(L.padY + L.chip / 2)); tip.big:SetJustifyH("RIGHT")
  tip.bar = newBar(tip, L.bar); tip.bar:SetPoint("TOPLEFT", L.padX, -(L.padY + L.chip + 6)); tip.bar:SetWidth(L.w - 2 * L.padX)
  tip.rows = {}
  tip.hint = CreateFrame("Frame", nil, tip); tip.hint:SetHeight(L.hint); tip.hint.b = box(tip.hint, L.hintR, 0, false, "ARTWORK")
  tip.hint.t = txt(tip.hint, FT.hint, P.dim); tip.hint.t:SetPoint("LEFT", 8, 0); tip.hint.t:SetPoint("RIGHT", -8, 0)
  return tip
end
-- one rule for the hover card and the slot card: a kind is split into sections when its items carry a sub-group (the professions kind: Cloth,
-- Cooking, Enchanting, ... Other), in the order Scan sorted them, the heading in the kind's colour
local function hasSubs(cat) return cat and cat.base == "prof" and cat.key == "prof" end
B.HasSubs = hasSubs
local function tipRow(i)
  local r = tip.rows[i]; if r then return r end
  local L = LOOK.tip
  r = CreateFrame("Frame", nil, tip); r:SetHeight(18)
  r.icon = r:CreateTexture(nil, "ARTWORK"); r.icon:SetSize(L.icon, L.icon); r.icon:SetPoint("LEFT", 0, 0); r.icon:SetTexCoord(.08, .92, .08, .92)
  r.name = txt(r, FT.value, P.dim)
  r.n = txt(r, FT.value, P.text); r.n:SetPoint("RIGHT", 0, 0); r.n:SetJustifyH("RIGHT")
  tip.rows[i] = r; return r
end
function B.ShowTip(owner, cat)
  local f, L = tipCard(), LOOK.tip
  local c, innerW = cat.c, L.w - 2 * L.padX
  f.box:Paint(P.popup, .95, C3(mix(c, MX.edge)))
  f.chip.b:Paint(C3(mix(c, MX.chip))); f.ico:SetTexture(cat.icon)
  f.title:SetText(cat.label); f.title:SetWidth(innerW - L.chip - 8 - 50)
  f.big:SetText(short(cat.total)); f.big:SetTextColor(rgb(kc(c)))
  local _, total = ns.State.Bags()
  total = tonumber(total) or 0
  f.bar:Set(total > 0 and (cat.slotsUsed or 0) / total or 0, c, innerW)       -- how much of your bag space this kind takes
  local y, n, lastSub, shown = -(L.padY + L.chip + 6 + L.bar + 8), 0, nil, 0
  for _, it in ipairs(cat.items) do
    if shown >= L.max then break end
    if hasSubs(cat) and it.sub ~= lastSub then   -- one heading per profession kind (cloth, herbs, metal and stone...)
      lastSub = it.sub; n = n + 1; local h = tipRow(n)
      h.icon:Hide(); h.name:ClearAllPoints(); h.name:SetPoint("LEFT", 0, 0); h.name:SetWidth(innerW); h.name:SetText(it.sub or ""); h.name:SetTextColor(rgb(kc(c))); h.n:SetText("")
      h:ClearAllPoints(); h:SetPoint("TOPLEFT", L.padX, y); h:SetWidth(innerW); h:Show(); y = y - L.rowH
    end
    n = n + 1; local r = tipRow(n); shown = shown + 1
    r.icon:SetTexture(it.icon); r.icon:Show(); r.name:ClearAllPoints(); r.name:SetPoint("LEFT", L.icon + 8, 0); r.name:SetWidth(innerW - L.icon - 8 - 48)
    local qc = it.quality and _G.ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[it.quality]
    r.name:SetText(it.name or "?"); if qc and it.quality ~= 1 then r.name:SetTextColor(qc.r, qc.g, qc.b) else r.name:SetTextColor(rgb(P.dim)) end
    r.n:SetText(short(it.count))
    r:ClearAllPoints(); r:SetPoint("TOPLEFT", L.padX, y); r:SetWidth(innerW); r:Show(); y = y - L.rowH
  end
  for i = n + 1, #f.rows do f.rows[i]:Hide() end
  local more = #cat.items - shown
  f.hint:ClearAllPoints(); f.hint:SetPoint("TOPLEFT", L.padX, y - 2); f.hint:SetWidth(innerW); f.hint.b:Paint(P.hint)
  -- beta457: the hint never runs out of its pill ("right-click fo..."): the longest wording that fits, "+N more" first
  local avail = innerW - 16
  local pre = more > 0 and ("+" .. more .. " more  ·  ") or ""
  local chosen
  for _, w in ipairs({ "Click to open  ·  right-click for settings", "Click: open  ·  Right-click: settings", "Click: open  ·  Right: settings", "Click: open" }) do
    f.hint.t:SetText(pre .. w); chosen = pre .. w
    if (tonumber(f.hint.t:GetStringWidth()) or 0) <= avail then break end
  end
  if (tonumber(f.hint.t:GetStringWidth()) or 0) > avail and pre ~= "" then f.hint.t:SetText("+" .. more .. " more  ·  Click: open"); chosen = f.hint.t:GetText() end
  f.hintText = chosen
  f:SetSize(L.w, -y + 2 + L.hint + L.padY)
  f:ClearAllPoints(); f:SetPoint("TOPLEFT", owner, "TOPRIGHT", 8, 0); f:Show()
end
function B.HideTip() if tip then tip:Hide() end end

-- ====================================================================================================================================================
-- the slot card (flyout, Prism 3C floating card): a head band tinted with the kind's colour (chip, title, count pill, close), then real bag slots
-- styled as the 3D bag slots. Secure: built and moved only out of combat. Not anchored to the window (an anchor would make the window protected
-- too, and then Esc could not close it in combat): placed by screen position instead.
-- ====================================================================================================================================================
local fly, slots, pending = nil, {}, {}
B.flyKey = nil
local function inCombat() return A.InCombat() end
local function pickup(bag, slot) local f = (_G.C_Container and _G.C_Container.PickupContainerItem) or _G.PickupContainerItem; if f and bag and slot then A.Safe(f, bag, slot) end end
local function slotInfo(bag, slot)
  local C = _G.C_Container
  if C and C.GetContainerItemInfo then local r = A.Safe(C.GetContainerItemInfo, bag, slot); if type(r) == "table" then return r.iconFileID, A.Num(r.stackCount) or 1, r.hyperlink, A.Num(r.quality) end return nil end
  local icon, count, _, quality, _, _, link = A.Safe(_G.GetContainerItemInfo, bag, slot); return icon, A.Num(count) or 1, link, A.Num(quality)
end
local function makeFly()
  if fly then return fly end
  local ok, f = pcall(CreateFrame, "Frame", "AM5BagsFlyout", UIParent, "SecureHandlerBaseTemplate")
  if not ok or not f then f = CreateFrame("Frame", "AM5BagsFlyout", UIParent) end
  local C = LOOK.card
  f:SetFrameStrata(C.strata); f:SetClampedToScreen(true); f:EnableMouse(true); f:Hide()
  f.box = box(f, C.radius, -8)
  f.band = CreateFrame("Frame", nil, f); f.band:SetPoint("TOPLEFT"); f.band:SetPoint("TOPRIGHT"); f.band:SetHeight(C.head); f.band.b = box(f.band, C.radius, -6, true)
  f.chip = CreateFrame("Frame", nil, f.band); f.chip:SetSize(C.chip, C.chip); f.chip:SetPoint("LEFT", C.pad, 0); f.chip.b = box(f.chip, C.chipR, 0, false, "ARTWORK")
  f.ico = f.chip:CreateTexture(nil, "OVERLAY"); f.ico:SetSize(C.chip - 6, C.chip - 6); f.ico:SetPoint("CENTER"); f.ico:SetTexCoord(.08, .92, .08, .92)
  f.title = txt(f.band, FT.cardTitle, P.text); f.title:SetPoint("LEFT", f.chip, "RIGHT", 9, 0)
  f.pill = CreateFrame("Frame", nil, f.band); f.pill:SetHeight(C.pill); f.pill:SetPoint("RIGHT", -(C.pad + C.close + 8), 0); f.pill.b = box(f.pill, C.pillR, 0, false, "ARTWORK")
  f.pill.t = txt(f.pill, FT.label); f.pill.t:SetPoint("CENTER")
  -- close: a secure click handler, so the card can be closed in combat too
  local okc, x = pcall(CreateFrame, "Button", "AM5BagsFlyoutClose", f.band, "SecureHandlerClickTemplate")
  if okc and x then
    x:SetFrameRef("fly", f); x:SetAttribute("_onclick", [[ local fl = self:GetFrameRef("fly"); if fl then fl:Hide() end ]])
  else x = CreateFrame("Button", nil, f.band); x:SetScript("OnClick", function() if not inCombat() then f:Hide() end end) end
  x:SetSize(C.close, C.close); x:SetPoint("RIGHT", -C.pad + 2, 0); x:RegisterForClicks("AnyUp")
  x.b = box(x, C.closeR, 0, false, "ARTWORK"); x.b:Paint(P.btn)
  x.t = txt(x, FT.value, P.dim); x.t:SetPoint("CENTER", 0, 1); x.t:SetText("x")
  x:SetScript("OnEnter", function(s) s.t:SetTextColor(rgb(P.text)); if GameTooltip then GameTooltip:SetOwner(s, "ANCHOR_RIGHT"); GameTooltip:SetText("Close"); GameTooltip:AddLine("Closes this list. Works in combat too.", 1, 1, 1, true); W.Skin(GameTooltip); GameTooltip:Show() end end)
  x:SetScript("OnLeave", function(s) s.t:SetTextColor(rgb(P.dim)); if GameTooltip then GameTooltip:Hide() end end)
  f.x = x
  f:SetScript("OnHide", function() B.flyKey = nil; pending.layout = nil; if B.win and B.win:IsShown() then B.Draw() end end)
  fly = f; return f
end
local function paintFly(cat)
  local c, C = cat.c, LOOK.card
  fly.box:Paint(P.card, .95, C3(mix(c, MX.cardEdge, P.card)))
  fly.band.b:Paint(C3(mix(c, MX.headTint, P.card)))
  fly.chip.b:Paint(C3(mix(c, .20))); fly.ico:SetTexture(cat.icon)
  fly.pill.t:SetText(short(cat.total)); fly.pill.t:SetTextColor(rgb(kc(c))); fly.pill.b:Paint(C3(mix(c, .20)))
  fly.pill:SetWidth(math.max(C.pill, (tonumber(fly.pill.t:GetStringWidth()) or 0) + 14))
  fly.title:SetText(cat.label); fly.title:ClearAllPoints(); fly.title:SetPoint("LEFT", fly.chip, "RIGHT", 9, 0); fly.title:SetPoint("RIGHT", fly.pill, "LEFT", -6, 0)
end
local function slotButton(i)
  local b = slots[i]; if b then return b end
  local ok
  ok, b = pcall(CreateFrame, "Button", "AM5BagsSlot" .. i, fly, "SecureActionButtonTemplate")
  if not ok or not b then return nil end
  b:RegisterForClicks("AnyDown", "AnyUp"); b:RegisterForDrag("LeftButton")
  b:SetAttribute("type2", "item")                                  -- right-click uses the item, exactly as a bag slot (at a vendor: sells it)
  b.box = box(b, LOOK.slot.radius, -6)
  local n = LOOK.slot.inset
  b.icon = b:CreateTexture(nil, "ARTWORK"); b.icon:SetPoint("TOPLEFT", n, -n); b.icon:SetPoint("BOTTOMRIGHT", -n, n); b.icon:SetTexCoord(.08, .92, .08, .92)
  b.count = txt(b, FT.small, P.white); b.count:SetPoint("BOTTOMRIGHT", -3, 3); b.count:SetJustifyH("RIGHT")
  local okc, cd = pcall(CreateFrame, "Cooldown", nil, b, "CooldownFrameTemplate"); if okc and cd then cd:SetPoint("TOPLEFT", n, -n); cd:SetPoint("BOTTOMRIGHT", -n, n); b.cd = cd end
  b.hl = b:CreateTexture(nil, "HIGHLIGHT"); b.hl:SetPoint("TOPLEFT", n, -n); b.hl:SetPoint("BOTTOMRIGHT", -n, n); b.hl:SetColorTexture(1, 1, 1, .10)
  b:SetScript("OnEnter", function(s)
    s.hot = true; B.PaintSlot(s)
    if GameTooltip and type(s.bag) == "number" and type(s.slot) == "number" then GameTooltip:SetOwner(s, "ANCHOR_RIGHT"); A.Safe(GameTooltip.SetBagItem, GameTooltip, s.bag, s.slot); GameTooltip:AddLine("Right-click: use.  Drag: move.  Shift-click: link.", .6, .8, 1, true); GameTooltip:Show() end
  end)
  b:SetScript("OnLeave", function(s) s.hot = nil; B.PaintSlot(s); if GameTooltip then GameTooltip:Hide() end end)
  b:SetScript("OnDragStart", function(s) pickup(s.bag, s.slot) end)
  b:SetScript("OnReceiveDrag", function(s) pickup(s.bag, s.slot) end)
  -- left-click (plain Lua, after the secure handler, which does nothing on the left button): link / dress up with a modifier, else pick up or drop like a bag slot
  b:HookScript("OnClick", function(s, btn, down)
    if btn ~= "LeftButton" or down then return end
    local _, _, link = slotInfo(s.bag, s.slot)
    if link and _G.HandleModifiedItemClick and HandleModifiedItemClick(link) then return end
    if _G.IsModifiedClick and IsModifiedClick() then return end
    pickup(s.bag, s.slot)
  end)
  slots[i] = b; return b
end
-- the picture, count, outline and cooldown of one slot button from what the bag holds NOW (safe in combat: no attribute, size, point or show changes)
function B.PaintSlot(b)
  local cat = b.cat; local merge = get("merge")
  local icon, count, _, quality = nil, nil, nil, nil
  if b.bag then icon, count, _, quality = slotInfo(b.bag, b.slot) end
  if merge and b.id then count = ns.State.Has(b.id); icon = icon or b.itIcon end
  b.icon:SetTexture(icon or b.itIcon); b.icon:SetDesaturated((count or 0) == 0)
  b.count:SetText((count or 0) > 1 and short(count) or ((count or 0) == 0 and "0" or ""))
  local c = cat and cat.c
  local qc = quality and quality >= 2 and _G.ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality]
  local edge = b.hot and C3(mix(c, MX.hot)) or (qc and C3(qc.r, qc.g, qc.b)) or C3(mix(c, MX.slotEdge))
  b.box:Paint(C3(mix(c, MX.slot)), 1, edge)
  if b.cd and b.bag then
    local CC = _G.C_Container
    local st, du, en = A.Safe((CC and CC.GetContainerItemCooldown) or _G.GetContainerItemCooldown, b.bag, b.slot)
    st, du = A.Num(st), A.Num(du)                                   -- a secret cooldown (Forever restrictions) is left alone
    if st and du and du > 0 and (en == 1 or en == true) then b.cd:SetCooldown(st, du) elseif st then b.cd:SetCooldown(0, 0) end
  end
end
function B.PaintSlots()
  if not (fly and fly:IsShown()) then return end
  local cat = B.flyKey and B.Find(B.flyKey)
  for _, b in ipairs(slots) do
    if b:IsShown() then
      b.cat = cat or b.cat
      if get("merge") and b.id and cat then   -- the stack may have moved or run out: point drag and tooltip at a slot that still holds it (plain fields, fine in combat)
        for _, it in ipairs(cat.items) do if it.id == b.id and it.slots[1] then b.bag, b.slot = it.slots[1].bag, it.slots[1].slot end end
      end
      B.PaintSlot(b)
    end
  end
end
-- where the card goes: beside the window (right if it fits, else left), its top level with the tile's top. Screen units, no anchor to the window.
local function place(tile, fw, fh)
  local us = UIParent:GetEffectiveScale() or 1
  local win = B.win
  local ws = win:GetEffectiveScale() or us
  local l, r = (win:GetLeft() or 0) * ws / us, (win:GetRight() or 0) * ws / us
  local top = ((tile and tile:GetTop()) or win:GetTop() or 0) * ((tile and tile:GetEffectiveScale()) or ws) / us
  local x = r + 6; if x + fw > (UIParent:GetWidth() or 1920) then x = l - 6 - fw end
  fly:ClearAllPoints(); fly:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x, math.max(fh, top))
end
-- build the card for one kind: OUT OF COMBAT ONLY (secure attributes, sizes, points, show)
function B.Layout(key, tile)
  if inCombat() then pending.open, pending.tile = key, tile; return false end
  local cat = B.Find(key)
  if not cat then if fly then fly:Hide() end return false end
  makeFly()
  local merge, size, cols, gap, C = get("merge"), tonumber(get("slotSize")) or 34, math.max(1, tonumber(get("flyCols")) or 8), LOOK.slot.gap, LOOK.card
  local top = C.head + C.pad
  local list = {}
  for _, it in ipairs(cat.items) do
    if merge then list[#list + 1] = { it = it, bag = it.slots[1].bag, slot = it.slots[1].slot }
    else for _, s in ipairs(it.slots) do list[#list + 1] = { it = it, bag = s.bag, slot = s.slot } end end
  end
  -- beta457: sections like the hover card (Cloth, Cooking, Enchanting, ... Other): a small heading, then that section's slots in a wrapped grid
  local split = hasSubs(cat)
  local secs = {}
  for _, e in ipairs(list) do
    local skey = split and (e.it.sub or "Other") or ""
    local sc = secs[#secs]
    if not sc or sc.label ~= skey then sc = { label = skey, list = {} }; secs[#secs + 1] = sc end
    sc.list[#sc.list + 1] = e
  end
  fly.heads = fly.heads or {}
  local n, y, hn, widest = 0, top, 0, 0
  for si, sc in ipairs(secs) do
    if split then
      hn = hn + 1
      local h = fly.heads[hn]; if not h then h = txt(fly, FT.label, nil, "OVERLAY", "semi"); fly.heads[hn] = h end
      if si > 1 then y = y + 4 end
      h:ClearAllPoints(); h:SetPoint("TOPLEFT", fly, "TOPLEFT", C.pad + 1, -y); h:SetText(sc.label); h:SetTextColor(rgb(kc(cat.c))); h:Show()
      y = y + LOOK.card.secHead
    end
    for j, e in ipairs(sc.list) do
      local b = slotButton(n + 1)
      if not b then break end
      n = n + 1
      b.cat, b.id, b.itIcon, b.bag, b.slot, b.sec = cat, e.it.id, e.it.icon, e.bag, e.slot, split and sc.label or nil
      local locked = ns.Items and ns.Items.Locked(e.it.id); b.lockd = locked
      if locked and ns.Items.ShopOpen() then b:SetAttribute("item", nil) else b:SetAttribute("item", merge and ("item:" .. e.it.id) or (e.bag .. " " .. e.slot)) end   -- merged: any stack of it (keeps working in combat when a stack runs out). A locked item cannot be right-clicked while a vendor or the mail is open
      b:SetSize(size, size); b:ClearAllPoints()
      b:SetPoint("TOPLEFT", fly, "TOPLEFT", C.pad + ((j - 1) % cols) * (size + gap), -(y + math.floor((j - 1) / cols) * (size + gap)))
      b:Show(); B.PaintSlot(b)
    end
    widest = math.max(widest, math.min(cols, #sc.list))
    y = y + math.ceil(#sc.list / cols) * (size + gap) - gap
  end
  for i = hn + 1, #fly.heads do fly.heads[i]:Hide() end
  for i = n + 1, #slots do local b = slots[i]; b:Hide(); b:SetAttribute("item", nil); b.id, b.bag, b.slot, b.sec = nil, nil, nil, nil end
  fly.sections = secs
  local cw = math.max(1, widest)
  local fw = math.max(250, 2 * C.pad + cw * size + (cw - 1) * gap)
  local fh = (n > 0 and y or (top + size)) + C.pad
  fly:SetSize(fw, fh); paintFly(cat)
  place(tile, fw, fh)
  B.flyKey = key; pending.open, pending.tile, pending.layout, pending.hide = nil, nil, nil, nil
  fly:Show(); if B.win and B.win:IsShown() then B.Draw() end
  return true
end
function B.CloseFly()
  if not (fly and fly:IsShown()) then pending.open = nil; return end
  if inCombat() then pending.hide = true; return end
  fly:Hide()
end
function B.ToggleFly(key, tile)
  B.HideTip()
  if inCombat() then
    if B.flyKey == key then say("this list closes with its x, or when combat ends."); pending.hide = true
    else pending.open, pending.tile = key, tile; say("the list opens when combat ends (bag slots can't be built in combat).") end
    return
  end
  if B.flyKey == key and fly and fly:IsShown() then fly:Hide() else B.Layout(key, tile) end
end
-- combat ended: do what was asked for during it
ns.Ev.On("PLAYER_REGEN_ENABLED", "bags", function()
  if pending.hide or (not (B.win and B.win:IsShown()) and fly and fly:IsShown()) then pending.hide = nil; pending.open = nil; if fly then fly:Hide() end return end
  if pending.open then B.Layout(pending.open, pending.tile) elseif pending.layout and B.flyKey then B.Layout(B.flyKey, B.flyTile) end
end)
ns.Ev.On("BAG_UPDATE_COOLDOWN", "bags", function() if fly and fly:IsShown() then B.PaintSlots() end end)

-- ====================================================================================================================================================
-- the window: one tile per kind, in the draft picked in the settings
-- ====================================================================================================================================================
local tiles = {}
local function draftKey() local k = get("look") or LOOK.draft; return LOOK.drafts[k] and k or LOOK.draft end
local function newPill(parent)
  local p = CreateFrame("Frame", nil, parent); p:SetHeight(LOOK.drafts.rows.pill); p.b = box(p, LOOK.drafts.rows.pillR, 0, false, "ARTWORK")
  p.t = txt(p, FT.small); p.t:SetPoint("CENTER", 0, 0)
  function p:Set(text, fg, bg) self.t:SetText(text); self.t:SetTextColor(rgb(fg)); self.b:Paint(bg); self:SetWidth((tonumber(self.t:GetStringWidth()) or 0) + 2 * LOOK.drafts.rows.pillPad); self:Show() end
  return p
end
local function newTile(i)
  local t = CreateFrame("Button", nil, B.win.body); t:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  t.boxes, t.chips = {}, {}
  t.chip = CreateFrame("Frame", nil, t)
  t.ico = t.chip:CreateTexture(nil, "OVERLAY"); t.ico:SetTexCoord(.08, .92, .08, .92); t.ico:SetPoint("CENTER")
  t.big = txt(t, FT.big); t.big:SetJustifyH("RIGHT")                 -- tiles: the big count, top right
  t.name = txt(t, FT.name, P.text); t.name:SetWordWrap(false)
  t.bar = newBar(t, LOOK.drafts.tiles.bar)
  t.badge = CreateFrame("Frame", nil, t.chip); t.badge:SetFrameLevel((tonumber(t.chip:GetFrameLevel()) or 1) + 3); t.badge.b = box(t.badge, LOOK.drafts.icons.badgeR, 0, false, "ARTWORK")
  t.badge.t = txt(t.badge, FT.small); t.badge.t:SetPoint("CENTER", 0, 0)
  t.cnt = txt(t.chip, FT.small, P.white); t.cnt:SetPoint("BOTTOMRIGHT", -3, 3); t.cnt:SetJustifyH("RIGHT")   -- rows: the count inside the slot chip
  t.p1, t.p2 = newPill(t), newPill(t)
  t:SetScript("OnEnter", function(s) s.hot = true; if s.cat then B.PaintTile(s); B.ShowTip(s, s.cat) end end)
  t:SetScript("OnLeave", function(s) s.hot = nil; B.HideTip(); B.PaintTile(s) end)
  t:SetScript("OnClick", function(s, btn)
    if btn == "RightButton" then B.HideTip(); ns.Shell.OpenModule("bags") return end
    if s.cat then B.flyTile = s; B.ToggleFly(s.cat.key, s) end
  end)
  tiles[i] = t; return t
end
-- size of one tile for the current draft and icon size -> width, height, chip size
local function tileSize()
  local d, s = draft(), tonumber(get("size")) or 28
  local chip = s + d.chipPad
  if d.square then return chip, chip, chip end
  if d.row then return d.w, chip + 2 * d.pad, chip end
  return math.max(d.w, chip + 60), d.pad + chip + 12 + FT.name + 2 + d.barGap + d.bar + d.pad, chip
end
function B.PaintTile(t)
  local cat, d, key = t.cat, draft(), draftKey(); if not cat then return end
  local c = cat.c
  local tw, _, chip = tileSize(); local s = tonumber(get("size")) or 28
  local open = (B.flyKey == cat.key)
  for k, bx in pairs(t.boxes) do if k ~= key then bx:Show(false) end end
  for k, bx in pairs(t.chips) do if k ~= key then bx:Show(false) end end
  local tb = t.boxes[key]; if not tb and not d.square then tb = box(t, d.radius, -6); t.boxes[key] = tb end
  local cb = t.chips[key]; if not cb then cb = box(t.chip, d.chipR, 0, false, "ARTWORK"); t.chips[key] = cb end
  if tb then
    tb:Show(true)
    local e = open and kc(c) or (t.hot and C3(mix(c, MX.hot))) or nil
    if d.row then tb:Paint(P.card, 1, e)                                                    -- 3D bag row: a plain card, outlined only when hot or open
    else tb:Paint(C3(mix(c, MX.fill)), 1, e or C3(mix(c, MX.edge))) end                   -- 3A tile: 8 % tint, 20 % hairline
  end
  cb:Show(true)
  if d.square then cb:Paint(C3(mix(c, MX.chip)), 1, (open and kc(c)) or (t.hot and C3(mix(c, MX.hot))) or nil, d.ring)   -- 3C dock: the open kind gets a 2 px ring
  elseif d.row then cb:Paint(C3(mix(c, MX.slot)), 1, C3(mix(c, MX.slotEdge)))
  else cb:Paint(C3(mix(c, MX.chip))) end
  t.chip:SetSize(chip, chip); t.chip:ClearAllPoints()
  t.ico:SetTexture(cat.icon); t.ico:SetSize(s, s)
  t.big:Hide(); t.name:Hide(); t.bar:Hide(); t.badge:Hide(); t.cnt:Hide(); t.p1:Hide(); t.p2:Hide()
  t.big:ClearAllPoints(); t.name:ClearAllPoints(); t.bar:ClearAllPoints(); t.badge:ClearAllPoints(); t.p1:ClearAllPoints(); t.p2:ClearAllPoints()
  if d.square then
    t.chip:SetPoint("TOPLEFT", 0, 0)
    t.badge.t:SetText(short(cat.total)); t.badge.t:SetTextColor(kc(c)[1] * MX.badgeText, kc(c)[2] * MX.badgeText, kc(c)[3] * MX.badgeText)
    t.badge:SetSize(math.max(d.badge, (tonumber(t.badge.t:GetStringWidth()) or 0) + 8), d.badge); t.badge.b:Paint(kc(c))
    t.badge:SetPoint("TOPRIGHT", t.chip, "TOPRIGHT", 4, 5); t.badge:Show()
  elseif d.row then
    t.chip:SetPoint("LEFT", d.pad, 0)
    t.cnt:SetText(short(cat.total)); t.cnt:Show()
    setf(t.name, FT.value, "bold"); t.name:SetPoint("TOPLEFT", t.chip, "TOPRIGHT", 10, -1); t.name:SetWidth(tw - chip - 2 * d.pad - 10); t.name:SetText(cat.label); t.name:Show()
    local kinds = #cat.items
    t.p1:Set(kinds .. (kinds == 1 and " item" or " items"), kc(c), C3(mix(c, MX.chip))); t.p1:SetPoint("BOTTOMLEFT", t.chip, "BOTTOMRIGHT", 10, 1)
    t.p2:Set((cat.slotsUsed or 0) .. ((cat.slotsUsed or 0) == 1 and " slot" or " slots"), P.dim, P.row); t.p2:SetPoint("LEFT", t.p1, "RIGHT", 6, 0)
  else
    t.chip:SetPoint("TOPLEFT", d.pad, -d.pad)
    t.big:SetText(short(cat.total)); t.big:SetTextColor(rgb(kc(c))); t.big:SetPoint("RIGHT", t, "TOPRIGHT", -d.pad, -(d.pad + chip / 2)); t.big:Show()
    setf(t.name, FT.name, "bold"); t.name:SetPoint("BOTTOMLEFT", d.pad, d.pad + d.bar + d.barGap); t.name:SetWidth(tw - 2 * d.pad); t.name:SetText(cat.label); t.name:SetShown(d.name and get("names") ~= false)
    t.bar:SetPoint("BOTTOMLEFT", d.pad, d.pad); t.bar:SetWidth(tw - 2 * d.pad)
    t.bar:Set((B.maxSlots or 0) > 0 and (t.slotsUsed or 0) / B.maxSlots or 0, c, tw - 2 * d.pad); t.bar:Show()   -- this kind's bag space against the kind that takes the most
  end
end
function B.Draw()
  local f = B.win; if not f then return end
  local cats, d = B.Scan(), draft()
  local tw, th = tileSize()
  local cols = math.max(1, math.min(tonumber(get("cols")) or 4, math.max(1, #cats)))
  if d.row then cols = math.max(1, math.min(cols, 3)) end
  local gap = d.gap
  local ox = d.square and d.pad or 0                                  -- icon squares sit in a dock strip (3C): 5 px inside it
  B.maxSlots = 0
  for _, cat in ipairs(cats) do local n = 0; for _, it in ipairs(cat.items) do n = n + #it.slots end; cat.slotsUsed = n; if n > B.maxSlots then B.maxSlots = n end end
  for i, cat in ipairs(cats) do
    local t = tiles[i] or newTile(i)
    t.cat, t.slotsUsed = cat, cat.slotsUsed
    t:SetSize(tw, th); t:ClearAllPoints(); t:SetPoint("TOPLEFT", ox + ((i - 1) % cols) * (tw + gap), -(ox + math.floor((i - 1) / cols) * (th + gap)))
    B.PaintTile(t); t:Show()
  end
  for i = #cats + 1, #tiles do tiles[i]:Hide(); tiles[i].cat = nil end
  if B.flyKey and not B.Find(B.flyKey) then B.CloseFly() end                       -- the kind ran out
  local rows = math.max(1, math.ceil(#cats / cols))
  local gridW = math.max(1, cols * (tw + gap) - gap) + 2 * ox
  local gridH = (#cats > 0) and (rows * (th + gap) - gap + 2 * ox) or 20
  f.strip:SetShown(d.square and #cats > 0); f.strip:SetSize(gridW, gridH); f.strip.b:Paint(P.card, .9, P.cardEdge)
  f.empty:SetShown(#cats == 0); f.emptyTip:SetShown(#cats == 0)
  -- footer (3A "Bags" tile): free slots, a 5 px bar of how full the bags are in the Bags colour (red when nearly full), the All bags button
  local used, total, free = ns.State.Bags()
  local showFree = get("showFree") ~= false
  local fw = math.max(200, gridW)
  f.foot:SetShown(showFree); f.fbar:SetShown(showFree)
  f.foot:ClearAllPoints(); f.foot:SetPoint("TOPLEFT", 0, -(gridH + 14))
  if showFree then
    f.foot:SetText(("%d free of %d"):format(free or 0, total or 0))
    f.fbar:ClearAllPoints(); f.fbar:SetPoint("TOPLEFT", 0, -(gridH + 14 + 30)); f.fbar:SetWidth(fw)
    f.fbar:Set((total or 0) > 0 and (used or 0) / total or 0, (free or 0) < 4 and P.low or P.bags, fw)
  end
  f.allBtn:ClearAllPoints(); f.allBtn:SetPoint("TOPRIGHT", f.body, "TOPLEFT", fw, -(gridH + 10))
  local Wl = LOOK.win
  f.fitWidth = fw + 2 * Wl.pad
  f.fullH = Wl.head + 10 + gridH + 10 + 24 + (showFree and (6 + Wl.bar) or 0) + Wl.pad
  f:Apply()
end
-- the window chrome (3A "Small window"): #13141B body, #2F3344 hairline, 10 px corners, a 34 px #181A23 title band with a Bags chip
local function prismWindow(f)
  if f.am5rw then return end
  f.am5rw = true
  local Wl = LOOK.win
  f.pbox = box(f, Wl.radius, -8); f.pbox:Paint(P.win, 1, P.winEdge)
  f.bg:SetAlpha(0); f.edge:SetAlpha(0); f.headBg:SetAlpha(0); if f.headLn then f.headLn:SetAlpha(0) end
  f.head:SetHeight(Wl.head)
  f.hbox = box(f.head, Wl.radius, -6, true); f.hbox:Paint(P.head)
  f.hchip = CreateFrame("Frame", nil, f.head); f.hchip:SetSize(Wl.chip, Wl.chip); f.hchip:SetPoint("LEFT", 10, 0); f.hchip.b = box(f.hchip, Wl.chipR, 0, false, "ARTWORK"); f.hchip.b:Paint(C3(mix(P.bags, .20)))
  local hi = f.hchip:CreateTexture(nil, "OVERLAY"); hi:SetSize(Wl.chip - 6, Wl.chip - 6); hi:SetPoint("CENTER"); hi:SetTexture("Interface\\Icons\\INV_Misc_Bag_08"); hi:SetTexCoord(.08, .92, .08, .92)
  f.title:ClearAllPoints(); f.title:SetPoint("LEFT", f.hchip, "RIGHT", 8, 0); setf(f.title, FT.title + 1, "head"); f.title:SetTextColor(rgb(P.text))
  f.OnApply = function(s)
    local c = W.cfg(s.key)
    if c.nobg then f.pbox:Show(false) else f.pbox:Show(true); f.pbox:Paint(P.win, 1, (not c.noborder) and P.winEdge or nil) end
    local nt = c.notitle
    s.body:ClearAllPoints(); s.body:SetPoint("TOPLEFT", Wl.pad, nt and -Wl.pad or -(Wl.head + 10)); s.body:SetPoint("BOTTOMRIGHT", -Wl.pad, Wl.pad)
    if (c.mini or c.collapsed) and not nt then s:SetHeight(Wl.head) elseif nt then s:SetHeight(s.fullH - (Wl.head + 10 - Wl.pad)) else s:SetHeight(s.fullH) end
  end
end
local function makeWin()
  if B.win then return B.win end
  local f = W.New({ key = "bags", title = "Bags", w = 470, h = 260 })
  prismWindow(f)
  f.fitW = function(s) return s.fitWidth end
  f.strip = CreateFrame("Frame", nil, f.body); f.strip:SetPoint("TOPLEFT"); f.strip.b = box(f.strip, LOOK.drafts.icons.radius, -6); f.strip:Hide()
  f.empty = txt(f.body, FT.value, P.dim); f.empty:SetPoint("TOPLEFT", 0, -2); f.empty:SetPoint("TOPRIGHT", 0, -2); f.empty:SetJustifyH("LEFT"); f.empty:SetWordWrap(false); f.empty:SetText("Nothing to show")
  f.emptyTip = CreateFrame("Frame", nil, f.body); f.emptyTip:SetAllPoints(f.empty); f.emptyTip:EnableMouse(true); W.Tip(f.emptyTip, "Nothing to show", "Your bags are empty, or every kind is switched off in the settings.", "ANCHOR_TOP")
  f.foot = txt(f.body, FT.label, P.dim)
  f.fbar = newBar(f.body, LOOK.win.bar)
  local ab = CreateFrame("Button", nil, f.body); ab:SetSize(76, 24); ab.b = box(ab, 7, 0, false, "ARTWORK"); ab.b:Paint(P.btn)
  ab.t = txt(ab, FT.label, P.text); ab.t:SetPoint("CENTER"); ab.t:SetText("All bags")
  ab:SetScript("OnClick", function() B.GameBags() end)
  ab:HookScript("OnEnter", function(s) s.b:Paint(P.btn, 1, C3(mix(P.bags, MX.hot))) end); ab:HookScript("OnLeave", function(s) s.b:Paint(P.btn) end)
  f.allBtn = ab
  W.Tip(f.allBtn, "All bags", "Opens the game's own bag windows (or your bag addon's), as the bag key does without compact bags.")
  f:HookScript("OnHide", function() B.HideTip(); B.CloseFly() end)
  f.head:HookScript("OnDragStop", function() if fly and fly:IsShown() and not inCombat() and B.flyKey then B.Layout(B.flyKey, B.flyTile) end end)   -- the card follows the window
  B.win = f
  return f
end
function B.Open()
  if get("enabled") == false then say("switched off. Turn it on in Settings > Compact bags."); return end
  local f = makeWin(); B.dirty = true; f:Show(); f:Raise(); B.Draw()
end
function B.Close() if B.win then B.win:Hide() end end
function B.Toggle() if B.win and B.win:IsShown() then B.Close() else B.Open() end end
function B.Redraw()
  if B.win and B.win:IsShown() then B.Draw() end
  if fly and fly:IsShown() then if inCombat() then B.PaintSlots(); pending.layout = true elseif B.flyKey then B.Layout(B.flyKey, B.flyTile) end end
end
ns.State.OnChange("bags", "bags", function() B.dirty = true; B.Redraw() end)

-- ====================================================================================================================================================
-- the bag key: off (only /am5 bags and the key binding), with the game's bags, or instead of them
-- ====================================================================================================================================================
local passing, closing, hooked = false, false, false
local intents = {}
function B.GameBags() passing = true; A.Safe(_G.ToggleAllBags); passing = false end
local function resolve()
  local mode = get("bagKey"); local t = intents; intents = {}
  if mode == "off" or get("enabled") == false then return end
  if t.toggle then
    B.Toggle()
    if mode == "instead" then closing = true; A.Safe(_G.CloseAllBags); closing = false end
  elseif mode == "with" then
    if t.close and not t.open then B.Close() elseif t.open then B.Open() end
  end
end
local function note(kind) if passing or closing then return end intents[kind] = true; ns.Ev.Coalesce("bagskey", 0.01, resolve) end   -- one game key press can call several of these; act once
function B.Apply()
  if hooked or get("bagKey") == "off" or not _G.hooksecurefunc then return end
  hooked = true
  for _, n in ipairs({ "ToggleAllBags", "ToggleBackpack" }) do if type(_G[n]) == "function" then hooksecurefunc(n, function() note("toggle") end) end end
  if type(_G.OpenAllBags) == "function" then hooksecurefunc("OpenAllBags", function() note("open") end) end     -- the game opens the bags at a vendor, bank or mailbox
  if type(_G.CloseAllBags) == "function" then hooksecurefunc("CloseAllBags", function() note("close") end) end
end
function B.OnLogin() B.Apply() end

-- ====================================================================================================================================================
-- report (Compact bags check) and settings
-- ====================================================================================================================================================
function B.Report()
  local L = { "=== Compact bags report ===", ("enabled=%s bagKey=%s look=%s merge=%s profSplit=%s combat=%s open=%s pending=%s/%s/%s"):format(tostring(get("enabled")), tostring(get("bagKey")), tostring(get("look")),
    tostring(get("merge")), tostring(get("profSplit")), tostring(inCombat()), tostring(B.flyKey), tostring(pending.open), tostring(pending.layout), tostring(pending.hide)) }
  B.dirty = true
  for _, c in ipairs(B.Scan()) do
    local names = {}; for i, it in ipairs(c.items) do if i <= 8 then names[#names + 1] = ("%s x%d"):format(it.name, it.count) end end
    L[#L + 1] = ("%-18s %4d  %s%s"):format(c.label, c.total, table.concat(names, ", "), #c.items > 8 and ", ..." or "")
  end
  return table.concat(L, "\n")
end
function B.Preview() B.Open() end

local DRAFTS = { { "tiles", "Prism tiles" }, { "icons", "Icon squares" }, { "rows", "Rows" } }
local specs = {
  { key = "enabled", default = true, kind = "check", label = "Compact bags", tip = "Shows your bags as one tile per kind of item. Off: /am5 bags and the bag key leave your bags as they are.", tab = "Bags" },
  { key = "bagKey", default = "off", kind = "choice", label = "Bag key", tip = "Open with the bag key. Off: open it with /am5 bags or its own key binding. With my bags: it opens and closes beside the game's bags. Instead of my bags: the bag key opens only the compact bags (the All bags button still opens the others).",
    choices = { { "off", "Off" }, { "with", "With my bags" }, { "instead", "Instead of my bags" } }, tab = "Bags" },
  { key = "look", default = LOOK.draft, kind = "choice", label = "Look", tip = "Prism tiles: name, big count and a thin bar. Icon squares: the smallest. Rows: easy to read with many kinds.", choices = DRAFTS, tab = "Bags" },
  { key = "size", default = 24, kind = "slider", min = 16, max = 48, step = 2, label = "Icon size", tip = "How big the item picture on each tile is.", tab = "Bags" },
  { key = "cols", default = 5, kind = "slider", min = 1, max = 10, step = 1, label = "Tiles per row", tip = "How many tiles sit side by side before a new row starts.", tab = "Bags" },
  { key = "names", default = true, kind = "check", label = "Names on tiles", tip = "Shows the kind's name (Drinks, Food...) on each tile. Icon squares never show names.", tab = "Bags" },
  { key = "showFree", default = true, kind = "check", label = "Free slots line", tip = "A line under the tiles with your free bag slots and a thin bar of how full your bags are.", tab = "Bags" },
  { key = "slotSize", default = 34, kind = "slider", min = 24, max = 48, step = 2, label = "Slot size", tip = "Slot size in the list. How big the item slots are in the list that opens when you click a tile.", tab = "List" },
  { key = "flyCols", default = 8, kind = "slider", min = 2, max = 12, step = 1, label = "Per row", tip = "Slots per row in the list. How many item slots sit side by side in the list.", tab = "List" },
  { key = "merge", default = true, kind = "check", label = "One slot per item", tip = "On: stacks of the same item share one slot with the total count, and right-click uses any stack of it (keeps working in combat when a stack runs out). Off: one slot per bag slot, like your real bags.", tab = "List" },
  { key = "profSplit", default = false, kind = "check", label = "Split professions", tip = "A tile per profession kind. On: cloth, herbs, metal and stone, leather, recipes and so on each get their own tile. Off: one Professions tile, with headings in its list.", tab = "Kinds" },
}
for _, c in ipairs(B.CATS) do specs[#specs + 1] = { key = "show_" .. c.key, default = true, kind = "check", label = c.label, tip = "Show a tile for " .. c.label:lower() .. ". " .. c.tip, tab = "Kinds" } end
S.Define("bags", specs)
S.OnChange("bags", "bags", function(key) B.dirty = true; if key == "bagKey" then B.Apply() end; if key == "enabled" and get("enabled") == false then B.Close() end; B.Redraw() end)
ns.Mark("Bags/Bags")

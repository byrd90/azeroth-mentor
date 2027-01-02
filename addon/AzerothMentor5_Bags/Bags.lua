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
    tiles = { label = "Prism tiles", w = 104, pad = 9, radius = 10, chipPad = 3, chipR = 5, gap = 7, bar = 5, barGap = 5, name = true },
    -- B. Icon squares (3C dock): just the coloured chip and the icon, a count badge on its corner, a 2 px ring on the open kind. The most compact.
    icons = { label = "Icon squares", square = true, pad = 5, radius = 12, chipPad = 6, chipR = 9, gap = 5, badge = 16, badgeR = 5, ring = 2 },
    -- C. Rows (3D "In your bags"): slot chip with the count, the name, tag pills under it. Reads best with many kinds.
    rows = { label = "Rows", row = true, w = 228, pad = 8, radius = 10, chipPad = 8, chipR = 8, gap = 8, pill = 17, pillR = 5, pillPad = 6 },
  },
  win  = { radius = 10, head = 36, chip = 24, chipR = 6, pad = 12, bar = 8 },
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
  -- 5.0.848: the same box, lighter at the top: every piece takes its part of one fade, so the round corners stay whole
  function b:PaintV(hi, lo, e, ew, h)
    self:Paint(lo, 1, e, ew); h = math.max(2 * R + 1, tonumber(h) or tonumber(self.fr:GetHeight()) or 40)
    local function at(k) return lo[1] + (hi[1] - lo[1]) * k, lo[2] + (hi[2] - lo[2]) * k, lo[3] + (hi[3] - lo[3]) * k end
    local k = R / h
    for i, t in ipairs(self.fill) do
      if i <= 3 then local a1, a2, a3 = at((i == 1 or self.top) and 0 or k); local z1, z2, z3 = at(i == 1 and 1 or 1 - k); W.Grad(t, "V", a1, a2, a3, 1, z1, z2, z3, 1)
      else local x1, x2, x3 = at(i <= 5 and 1 - k / 2 or k / 2); t:SetVertexColor(x1, x2, x3, 1) end
    end
  end
  function b:Show(on) for _, t in ipairs(self.fill) do t:SetShown(on) end if self.edge then for _, t in ipairs(self.edge) do t:SetShown(on) end end end
  return b
end
local function C3(r, g, b) return { r, g, b } end
local function halo(parent, over, layer, sub)      -- a soft light around a square picture
  local t = parent:CreateTexture(nil, layer or "ARTWORK", nil, sub); t:SetTexture("Interface\\Buttons\\UI-ActionButton-Border"); if t.SetBlendMode then t:SetBlendMode("ADD") end t:SetPoint("CENTER", over); return t
end
-- a thin rounded bar: track in the kind's soft colour, fill in the kind's colour. bar:Set(share, c)
local function newBar(parent, h)
  local bar = CreateFrame("Frame", nil, parent); bar:SetHeight(h)
  bar.track = box(bar, math.floor(h / 2), 0, false, "ARTWORK")
  bar.fg = CreateFrame("Frame", nil, bar); bar.fg:SetPoint("TOPLEFT"); bar.fg:SetPoint("BOTTOMLEFT"); bar.fg.b = box(bar.fg, math.floor(h / 2), 2, false, "ARTWORK")
  bar.shine = bar.fg:CreateTexture(nil, "OVERLAY", nil, 1); bar.shine:SetPoint("TOPLEFT", 1, 0); bar.shine:SetPoint("TOPRIGHT", -1, 0); bar.shine:SetHeight(math.max(1, math.floor(h / 2))); W.Grad(bar.shine, "V", 1, 1, 1, .05, 1, 1, 1, .38)
  bar.spark = bar.fg:CreateTexture(nil, "OVERLAY", nil, 2); bar.spark:SetTexture("Interface\\CastingBar\\UI-CastingBar-Spark"); if bar.spark.SetBlendMode then bar.spark:SetBlendMode("ADD") end bar.spark:SetSize(h * 2 + 4, h * 3 + 4); bar.spark:SetPoint("CENTER", bar.fg, "RIGHT", -1, 0)
  function bar:Set(share, c, w)
    self.spark:SetShown((share or 0) > .02 and (share or 0) < .995); local kk = kc(c); self.spark:SetVertexColor(kk[1], kk[2], kk[3], .9)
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
  fly.box:Paint(P.card, .97, C3(mix(c, .55, P.card)))
  fly.band.b:PaintV(C3(mix(c, .5, P.card)), C3(mix(c, .12, P.card)), nil, nil, C.head)
  fly.chip.b:Paint(C3(mix(c, .8))); fly.ico:SetTexture(cat.icon); fly.ico:SetSize(C.chip - 3, C.chip - 3)
  local kk = kc(c)
  if not fly.halo then fly.halo = halo(fly.band, fly.chip, "ARTWORK", 1); fly.halo:SetSize(C.chip * 1.9, C.chip * 1.9); fly.ln = fly.band:CreateTexture(nil, "ARTWORK", nil, 2); fly.ln:SetHeight(2); fly.ln:SetPoint("BOTTOMLEFT", 1, -1); fly.ln:SetPoint("BOTTOMRIGHT", -1, -1) end
  fly.halo:SetVertexColor(kk[1], kk[2], kk[3], .7); W.Grad(fly.ln, "H", kk[1], kk[2], kk[3], 1, kk[1], kk[2], kk[3], .05)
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
  b.q = halo(b, b, "OVERLAY", -1); b.q:Hide()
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
  b.box:PaintV(C3(mix(c, b.hot and .5 or .32)), C3(mix(c, .08)), edge, 1)
  b.q:SetShown(qc and true or false); if qc then local sz = (tonumber(b:GetWidth()) or 34) * 1.75; b.q:SetSize(sz, sz); b.q:SetVertexColor(qc.r, qc.g, qc.b, .5) end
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
B.Smart = {}      -- 5.0.843: the smart bags window (at the end of this file)
function B.IsSmart() return get("view") ~= "tiles" end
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
  t.ghost = t:CreateTexture(nil, "BORDER"); t.ghost:SetTexCoord(.08, .92, .08, .92)      -- the same picture, big and faint, at the right
  t.lite = t:CreateTexture(nil, "ARTWORK", nil, 3); t.lite:SetHeight(2); t.lite:SetPoint("TOPLEFT", 10, 0); t.lite:SetPoint("TOPRIGHT", -10, 0)
  t.halo = halo(t, t.chip, "ARTWORK", -2)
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
    else tb:PaintV(C3(mix(c, open and .58 or t.hot and .5 or .36)), C3(mix(c, open and .16 or .06)), e or C3(mix(c, .42)), open and 2 or 1, select(2, tileSize())) end                   -- 3A tile: 8 % tint, 20 % hairline
  end
  cb:Show(true)
  if d.square then cb:Paint(C3(mix(c, MX.chip)), 1, (open and kc(c)) or (t.hot and C3(mix(c, MX.hot))) or nil, d.ring)   -- 3C dock: the open kind gets a 2 px ring
  elseif d.row then cb:Paint(C3(mix(c, MX.slot)), 1, C3(mix(c, MX.slotEdge)))
  else cb:Paint(C3(mix(c, .75)), 1) end
  t.chip:SetSize(chip, chip); t.chip:ClearAllPoints()
  t.ico:SetTexture(cat.icon); t.ico:SetSize(s, s)
  local plain = d.square or d.row; local kk = kc(c)
  t.halo:SetShown(not d.row); t.halo:SetSize(chip * 1.95, chip * 1.95); t.halo:SetVertexColor(kk[1], kk[2], kk[3], (open or t.hot) and 1 or .55)
  t.ghost:SetShown(not plain); t.lite:SetShown(not plain)
  if not plain then
    local gs = math.floor(select(2, tileSize()) * .62); t.ghost:SetTexture(cat.icon); t.ghost:SetSize(gs, gs); t.ghost:ClearAllPoints(); t.ghost:SetPoint("RIGHT", -6, -4); t.ghost:SetAlpha((open or t.hot) and .24 or .13)
    W.Grad(t.lite, "H", kk[1], kk[2], kk[3], 1, kk[1], kk[2], kk[3], .15)
  end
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
    setf(t.big, FT.big + 4, "headBold"); t.big:SetText(short(cat.total)); t.big:SetTextColor(kk[1] + (1 - kk[1]) * .45, kk[2] + (1 - kk[2]) * .45, kk[3] + (1 - kk[3]) * .45); if t.big.SetShadowOffset then t.big:SetShadowOffset(1, -1); t.big:SetShadowColor(0, 0, 0, .9); t.name:SetShadowOffset(1, -1); t.name:SetShadowColor(0, 0, 0, .9) end t.big:SetPoint("RIGHT", t, "TOPRIGHT", -d.pad, -(d.pad + chip / 2)); t.big:Show()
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
    local low = (free or 0) < 4; f.foot:SetText(("|cff%s%d|r free of %d   %s"):format(low and "ff8b7b" or "ffb870", free or 0, total or 0, A.Money(tonumber(A.Safe(_G.GetMoney)) or 0, "icons")))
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
  f.hbox = box(f.head, Wl.radius, -6, true); f.hbox:PaintV(C3(mix(P.bags, .34)), C3(mix(P.bags, .08)), nil, nil, Wl.head)
  f.hline = f.head:CreateTexture(nil, "ARTWORK", nil, 2); f.hline:SetHeight(2); f.hline:SetPoint("BOTTOMLEFT", 1, -1); f.hline:SetPoint("BOTTOMRIGHT", -1, -1); W.Grad(f.hline, "H", P.bags[1], P.bags[2], P.bags[3], 1, P.bags[1], P.bags[2], P.bags[3], .05)
  f.sky = f:CreateTexture(nil, "BORDER"); f.sky:SetPoint("TOPLEFT", f.head, "BOTTOMLEFT", 1, -1); f.sky:SetPoint("TOPRIGHT", f.head, "BOTTOMRIGHT", -1, -1); f.sky:SetHeight(70); W.Grad(f.sky, "V", P.bags[1], P.bags[2], P.bags[3], 0, P.bags[1], P.bags[2], P.bags[3], .13)
  f.hchip = CreateFrame("Frame", nil, f.head); f.hchip:SetSize(Wl.chip, Wl.chip); f.hchip:SetPoint("LEFT", 10, 0); f.hchip.b = box(f.hchip, Wl.chipR, 0, false, "ARTWORK"); f.hchip.b:Paint(C3(mix(P.bags, .8))); local hh = halo(f.head, f.hchip, "ARTWORK", 1); hh:SetSize(Wl.chip * 1.9, Wl.chip * 1.9); hh:SetVertexColor(P.bags[1], P.bags[2], P.bags[3], .6)
  local hi = f.hchip:CreateTexture(nil, "OVERLAY"); hi:SetSize(Wl.chip - 3, Wl.chip - 3); hi:SetPoint("CENTER"); hi:SetTexture("Interface\\Icons\\INV_Misc_Bag_08"); hi:SetTexCoord(.08, .92, .08, .92)
  f.title:ClearAllPoints(); f.title:SetPoint("LEFT", f.hchip, "RIGHT", 8, 0); setf(f.title, FT.title + 1, "head"); f.title:SetTextColor(rgb(P.text))
  f.OnApply = function(s)
    local c = W.cfg(s.key)
    f.sky:SetShown(not (c.nobg or c.notitle or c.mini or c.collapsed)); if c.nobg then f.pbox:Show(false) else f.pbox:Show(true); f.pbox:Paint(P.win, 1, (not c.noborder) and P.winEdge or nil) end
    local nt = c.notitle
    s.body:ClearAllPoints(); s.body:SetPoint("TOPLEFT", Wl.pad, nt and -Wl.pad or -(Wl.head + 10)); s.body:SetPoint("BOTTOMRIGHT", -Wl.pad, Wl.pad)
    if (c.mini or c.collapsed) and not nt then s:SetHeight(Wl.head) elseif nt then s:SetHeight(s.fullH - (Wl.head + 10 - Wl.pad)) else s:SetHeight(s.fullH) end
  end
end
local function makeWin()
  if B.win then return B.win end
  local f = W.New({ key = "bags", title = "AM Bags", w = 470, h = 260 })
  prismWindow(f)
  f.fitW = function(s) return s.fitWidth end
  f.strip = CreateFrame("Frame", nil, f.body); f.strip:SetPoint("TOPLEFT"); f.strip.b = box(f.strip, LOOK.drafts.icons.radius, -6); f.strip:Hide()
  f.empty = txt(f.body, FT.value, P.dim); f.empty:SetPoint("TOPLEFT", 0, -2); f.empty:SetPoint("TOPRIGHT", 0, -2); f.empty:SetJustifyH("LEFT"); f.empty:SetWordWrap(false); f.empty:SetText("Nothing to show")
  f.emptyTip = CreateFrame("Frame", nil, f.body); f.emptyTip:SetAllPoints(f.empty); f.emptyTip:EnableMouse(true); W.Tip(f.emptyTip, "Nothing to show", "Your bags are empty, or every kind is switched off in the settings.", "ANCHOR_TOP")
  f.foot = txt(f.body, FT.label, P.dim)
  f.fbar = newBar(f.body, LOOK.win.bar)
  local ab = CreateFrame("Button", nil, f.body); ab:SetSize(94, 26); ab.b = box(ab, 7, 0, false, "ARTWORK"); local function abp(hot) ab.b:PaintV(C3(mix(P.bags, hot and .7 or .5)), C3(mix(P.bags, hot and .34 or .2)), C3(mix(P.bags, .8)), 1, 26) end abp()
  ab.i = ab:CreateTexture(nil, "OVERLAY"); ab.i:SetSize(16, 16); ab.i:SetPoint("LEFT", 8, 0); ab.i:SetTexture("Interface\\Icons\\INV_Misc_Bag_08"); ab.i:SetTexCoord(.08, .92, .08, .92)
  ab.t = txt(ab, FT.label, P.text); ab.t:SetPoint("LEFT", ab.i, "RIGHT", 6, 0); ab.t:SetText("All bags")
  ab:SetScript("OnClick", function() B.All() end)
  ab:HookScript("OnEnter", function() abp(true) end); ab:HookScript("OnLeave", function() abp() end)
  f.allBtn = ab
  W.Tip(f.allBtn, "All bags", "Everything you carry in one window, grouped by what to do with it.")
  f:HookScript("OnHide", function() B.HideTip(); B.CloseFly() end)
  f.head:HookScript("OnDragStop", function() if fly and fly:IsShown() and not inCombat() and B.flyKey then B.Layout(B.flyKey, B.flyTile) end end)   -- the card follows the window
  B.win = f
  return f
end
function B.Open()
  if get("enabled") == false then say("switched off. Turn it on in Settings > Compact bags."); return end
  if B.IsSmart() then if B.win then B.win:Hide() end B.Smart.Open(); return end
  local f = makeWin(); B.dirty = true; f:Show(); f:Raise(); B.Draw()
end
function B.All()      -- the All bags button: the full window, from the small one
  if get("enabled") == false then return end
  B.HideTip(); if B.win then B.win:Hide() end B.Smart.Open()
end
function B.Close() B.auto = nil; if B.win then B.win:Hide() end if B.Smart.win then B.Smart.win:Hide() end end
function B.Shown() return (B.win and B.win:IsShown()) or (B.Smart.win and B.Smart.win:IsShown()) or false end
function B.Toggle() if B.Shown() then B.Close() else B.Open() end end
function B.Redraw()
  B.Smart.Soon()
  if B.win and B.win:IsShown() then B.Draw() end
  if fly and fly:IsShown() then if inCombat() then B.PaintSlots(); pending.layout = true elseif B.flyKey then B.Layout(B.flyKey, B.flyTile) end end
end
ns.State.OnChange("bags", "bags", function() B.dirty = true; B.Redraw() end)

-- ====================================================================================================================================================
-- the bag key: off (only /am5 bags and the key binding), with the game's bags, or instead of them
-- ====================================================================================================================================================
local passing, closing, hooked = false, false, false
local intents = {}
local RIVALS = { "EllesmereUIBags", "Bagnon", "BagBrother", "Baganator", "BetterBags", "AdiBags", "ArkInventory", "OneBag3", "LiteBag", "Sorted", "TBag" }
function B.Rival() for _, n in ipairs(RIVALS) do if A.AddonLoaded(n) then return n end end end
-- 5.0.848: your bag key, the bag buttons, the keyring and what the game opens at a vendor or mailbox all open AM Bags. Another bag addon keeps them until you say so
function B.KeyMode()
  if get("enabled") == false or not ns.Modules.IsOn("bags") then return "off" end
  local d = AzerothMentor5DB.m and AzerothMentor5DB.m.bags; local v = type(d) == "table" and d.bagKey
  return v or (B.Rival() and "off" or "instead")
end
function B.Asked() local d = AzerothMentor5DB.m and AzerothMentor5DB.m.bags; return type(d) == "table" and d.bagKey ~= nil end
function B.GameBags() passing = true; A.Safe(_G.ToggleAllBags); passing = false end
local function resolve()
  local mode = B.KeyMode(); local t = intents; intents = {}
  if mode == "off" then return end
  if t.open then if not B.Shown() then B.Open(); B.auto = true end      -- a vendor, mailbox, bank or the Auction House opened them: they close with it
  elseif t.toggle then B.Toggle()
  elseif t.close and (B.auto or mode == "with") then B.Close() end
end
local function note(kind)
  if passing or closing then return end
  local mode = B.KeyMode(); if mode == "off" then return end
  if mode == "instead" and kind ~= "close" then closing = true; A.Safe(_G.CloseAllBags); closing = false end      -- at once, so the game's bags never flash up
  intents[kind] = true; ns.Ev.Coalesce("bagskey", 0.01, resolve) end   -- one game key press can call several of these; act once
function B.Apply()
  if hooked or B.KeyMode() == "off" or not _G.hooksecurefunc then return end
  hooked = true
  for _, n in ipairs({ "ToggleAllBags", "ToggleBackpack" }) do if type(_G[n]) == "function" then hooksecurefunc(n, function() note("toggle") end) end end
  if type(_G.ToggleBag) == "function" then hooksecurefunc("ToggleBag", function(id) id = A.Num(id); if id and id >= -1 and id <= A.TOPBAG then note("toggle") end end) end      -- one bag button; a bank bag still opens as it is
  if type(_G.OpenAllBags) == "function" then hooksecurefunc("OpenAllBags", function() note("open") end) end     -- the game opens the bags at a vendor, bank or mailbox
  if type(_G.CloseAllBags) == "function" then hooksecurefunc("CloseAllBags", function() note("close") end) end
end
function B.OnLogin()
  local m = AzerothMentor5DB.m; if type(m) == "table" and not m.bagKey848 then m.bagKey848 = true; if type(m.bags) == "table" and m.bags.bagKey == "off" then m.bags.bagKey = nil end end      -- asked again once: every bag opens AM Bags now
  B.Apply()
end

-- ====================================================================================================================================================
-- report (Compact bags check) and settings
-- ====================================================================================================================================================
function B.Report()
  local L = { "=== Compact bags report ===", ("enabled=%s bagKey=%s look=%s merge=%s profSplit=%s combat=%s open=%s pending=%s/%s/%s"):format(tostring(get("enabled")), tostring(get("bagKey")), tostring(get("look")),
    tostring(get("merge")), tostring(get("profSplit")), tostring(inCombat()), tostring(B.flyKey), tostring(pending.open), tostring(pending.layout), tostring(pending.hide)) }
  if B.IsSmart() then L[#L + 1] = B.Smart.Report() end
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
  { key = "view", default = "smart", kind = "choice", label = "View", tip = "Smart: every item as a real bag slot, grouped by what to do with it next (Turn in, Wear, an alt's name, Auction...). Tiles: one tile per kind, click it for its items.", choices = { { "smart", "Smart" }, { "tiles", "Tiles" } }, tab = "Smart" },
  { key = "smSize", default = 36, kind = "slider", min = 24, max = 52, step = 2, label = "Icons", tip = "Item size in the smart view.", tab = "Smart" },
  { key = "smCols", default = 13, kind = "slider", min = 7, max = 24, step = 1, label = "Width", tip = "How many items fit side by side in the smart view.", tab = "Smart" },
  { key = "smStack", default = true, kind = "check", label = "Stack", tip = "Stacks of the same item share one slot with the total. At a vendor, mailbox, bank, trade or the Auction House every stack shows on its own.", tab = "Smart" },
  { key = "smBadge", default = true, kind = "check", label = "Numbers", tip = "Quest progress, item level and the level you need, on the item.", tab = "Smart" },
  { key = "smKeys", default = true, kind = "check", label = "Keys", tip = "Show your keyring too, under Keep.", tab = "Smart" },
  { key = "smNew", default = true, kind = "check", label = "New", tip = "A light around items you just got, until you point at them.", tab = "Smart" },
  { key = "smAct", default = true, kind = "check", label = "Buttons", tip = "Sell, Mail and Delete buttons beside a group when you are at the right place. Nothing happens without your click.", tab = "Smart" },
  { key = "enabled", default = true, kind = "check", label = "Compact bags", tip = "Shows your bags as one tile per kind of item. Off: /am5 bags and the bag key leave your bags as they are.", tab = "Bags" },
  { key = "bagKey", default = "instead", kind = "choice", label = "Bag key", tip = "What your bag key, the bag buttons and a vendor or mailbox open. AM Bags: this window. Both: this beside the bags you have. Off: they stay as they are; open this with /am5 bags. With another bag addon on, they stay as they are until you choose.",
    choices = { { "instead", "AM Bags" }, { "with", "Both" }, { "off", "Off" } }, tab = "Bags" },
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
for _, s in ipairs(B.SECS) do specs[#specs + 1] = { key = "sec_" .. s.key, default = true, kind = "check", label = s.label, tip = "Show this section. " .. s.tip, tab = "Sections" } end
S.Define("bags", specs)
S.OnChange("bags", "bags", function(key) B.dirty = true; if key == "view" and B.Shown() then B.Close(); B.Open() end; if key == "bagKey" then B.Apply() end; if key == "enabled" and get("enabled") == false then B.Close() end; B.Redraw() end)

-- ====================================================================================================================================================
-- 5.0.843 Smart bags: the window. Every item is the game's own bag button (ContainerFrameItemButtonTemplate), so a click does exactly what it does in the game's bags:
-- use, sell, mail, trade, bank, link, split, drag; also in combat. The window itself holds nothing protected, so it opens and closes in a fight.
-- Which item goes where is decided in Sort.lua (B.SmartScan).
-- ====================================================================================================================================================
local X = B.Smart
local GAP, BAND, LAB = 4, 22, 17
local pool, sel, query, folds = {}, nil, "", nil
local function foldsDb() AzerothMentor5DB.m = AzerothMentor5DB.m or {}; local d = AzerothMentor5DB.m.bagFolds; if type(d) ~= "table" then d = {}; AzerothMentor5DB.m.bagFolds = d end return d end
local function up(n) local f = _G[n]; return type(f) == "table" and f.IsShown and f:IsShown() == true end
local function atVendor() return up("MerchantFrame") end
local function atMail() return up("MailFrame") end
local function counter() return atVendor() or atMail() or up("BankFrame") or up("TradeFrame") or up("AuctionHouseFrame") or up("AuctionFrame") end

local function cursorItem() if not _G.GetCursorInfo then return nil end local k, id = _G.GetCursorInfo(); return k == "item" and tonumber(id) or nil end
-- ---------- one button per bag slot, made the first time it is needed ----------
-- what an item says when the mouse is on it. Ours and not the game's: the game's version also runs again and again while it is up and dropped the lines Mentor adds
local function slotTip(s)
  local GT = _G.GameTooltip; if not GT then return end
  local bag, slot, C = s.am5bag, s.am5slot, _G.C_Container
  GT:SetOwner(s, "ANCHOR_NONE"); GT:ClearAllPoints()
  local right = tonumber(s:GetRight()); local half = (tonumber(_G.GetScreenWidth and _G.GetScreenWidth()) or 1900) / 2
  if right and right < half then GT:SetPoint("BOTTOMLEFT", s, "TOPRIGHT") else GT:SetPoint("BOTTOMRIGHT", s, "TOPLEFT") end
  pcall(GT.SetBagItem, GT, bag, slot)
  if (tonumber(GT.NumLines and GT:NumLines()) or 1) == 0 and s.am5e then pcall(GT.SetHyperlink, GT, s.am5e.rec.link) end
  local e = s.am5e
  if e then
    GT:AddLine(" "); GT:AddLine((e.sec and e.sec.label or "") .. ": " .. (e.g and e.g.label or "") .. (e.x.quest and ("  |cffffffff" .. e.x.quest .. "|r") or ""), e.c[1], e.c[2], e.c[3], true)
    if e.x.text then GT:AddLine(e.x.text, .8, .84, .9, true) end
    if e.g and e.g.g and atMail() then GT:AddLine("Click: put it in a letter to " .. tostring(e.g.name) .. ".", .4, 1, .5, true) end
    GT:AddLine("Drag it onto a heading to keep it there.", .5, .53, .6, true)
  end
  GT:Show()
  local U = _G.TooltipUtil; if U and U.ShouldDoItemComparison and A.Yes(U.ShouldDoItemComparison, GT) and _G.GameTooltip_ShowCompareItem then pcall(_G.GameTooltip_ShowCompareItem, GT) end
  if atVendor() and C and C.ShowContainerSellCursor and not A.Yes(_G.SpellIsTargeting) then pcall(C.ShowContainerSellCursor, bag, slot) end
end
-- the game's button always starts on layer 10, whatever it sits in: the window above it then took the mouse, so no tooltip and no click
local function lift(b, par) local l = (tonumber(par:GetFrameLevel()) or 1) + 2; if (tonumber(b:GetFrameLevel()) or 0) ~= l then b:SetFrameLevel(l); if b.am5top then b.am5top:SetFrameLevel(l + 4) end end end
local function slotBtn(bag, slot)
  local k = bag * 100 + slot; local b = pool[k]; if b then return b end
  local f = X.win; local par = f.bag[bag]
  if not par then par = CreateFrame("Frame", nil, f.area); par:SetAllPoints(f.area); par:SetID(bag); f.bag[bag] = par end
  local ok; ok, b = pcall(CreateFrame, "ItemButton", "AM5Bag" .. bag .. "Slot" .. slot, par, "ContainerFrameItemButtonTemplate")
  if not (ok and b) then ok, b = pcall(CreateFrame, "Button", "AM5Bag" .. bag .. "Slot" .. slot, par, "ContainerFrameItemButtonTemplate") end
  if not (ok and b) then b = CreateFrame("Button", nil, par) end
  b:SetID(slot); b.am5bag, b.am5slot = bag, slot
  if type(b.SetBagID) == "function" then pcall(b.SetBagID, b, bag) end
  b.am5own = not (b.GetScript and b:GetScript("OnClick"))
  if b.am5own then      -- this client has no such template: the plain version of the same
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp"); b:RegisterForDrag("LeftButton")
    b:SetScript("OnClick", function(s, btn)
      local _, _, link = slotInfo(s.am5bag, s.am5slot)
      if link and _G.HandleModifiedItemClick and HandleModifiedItemClick(link) then return end
      if btn == "RightButton" then local C = _G.C_Container; A.Safe((C and C.UseContainerItem) or _G.UseContainerItem, s.am5bag, s.am5slot) else pickup(s.am5bag, s.am5slot) end
    end)
    b:SetScript("OnDragStart", function(s) pickup(s.am5bag, s.am5slot) end); b:SetScript("OnReceiveDrag", function(s) pickup(s.am5bag, s.am5slot) end)
    b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
  end
  lift(b, par)
  -- our own look over the game's button. Its shop highlight (a blue frame) is on until somebody hides it
  for _, k in ipairs({ "BattlepayItemTexture", "BagIndicator", "ExtendedSlot", "UpgradeIcon", "JunkIcon", "IconOverlay", "IconOverlay2" }) do local x = b[k]; if type(x) == "table" and x.Hide then x:Hide() end end
  for _, k in ipairs({ "NewItemTexture", "flash" }) do local x = b[k]; if type(x) == "table" and x.SetAlpha then x:SetAlpha(0) end end
  local nt = b.GetNormalTexture and b:GetNormalTexture(); if type(nt) == "table" and nt.SetAlpha then nt:SetAlpha(0) end
  b.am5bg = W.RTex(b, "BACKGROUND", -2, "small"); b.am5bg:SetPoint("TOPLEFT", -1, 1); b.am5bg:SetPoint("BOTTOMRIGHT", 1, -1)
  local ic = b.icon or b.Icon; if type(ic) ~= "table" then ic = b:CreateTexture(nil, "BORDER"); b.icon = ic end
  ic:ClearAllPoints(); ic:SetPoint("TOPLEFT", 1, -1); ic:SetPoint("BOTTOMRIGHT", -1, 1); b.am5ic = ic; if b.am5own then ic:SetTexCoord(.07, .93, .07, .93) end
  if b.am5own then b.am5hl = b:CreateTexture(nil, "HIGHLIGHT"); b.am5hl:SetAllPoints(ic); b.am5hl:SetColorTexture(1, 1, 1, .15) end
  b.am5top = CreateFrame("Frame", nil, b); b.am5top:SetAllPoints(); b.am5top:SetFrameLevel((tonumber(b:GetFrameLevel()) or 1) + 4); local t = b.am5top
  b.am5sh = t:CreateTexture(nil, "BACKGROUND"); b.am5sh:SetPoint("BOTTOMLEFT", ic, "BOTTOMLEFT"); b.am5sh:SetPoint("BOTTOMRIGHT", ic, "BOTTOMRIGHT"); b.am5sh:SetHeight(13); W.Grad(b.am5sh, "V", 0, 0, 0, .8, 0, 0, 0, 0)
  b.am5sq = t:CreateTexture(nil, "BACKGROUND"); b.am5sq:SetPoint("TOPLEFT", ic, "TOPLEFT"); b.am5sq:SetPoint("TOPRIGHT", ic, "TOPRIGHT"); b.am5sq:SetHeight(14); W.Grad(b.am5sq, "V", 0, 0, 0, 0, 0, 0, 0, .85)
  b.am5n = t:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall"); b.am5n:SetPoint("BOTTOMRIGHT", -3, 3); b.am5n:SetJustifyH("RIGHT")
  b.am5q = t:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall"); b.am5q:SetPoint("TOPLEFT", 3, -3); b.am5q:SetJustifyH("LEFT")
  b.am5gl = halo(t, ic, "BORDER"); b.am5gl:Hide()
  b.am5new = t:CreateTexture(nil, "OVERLAY"); b.am5new:SetPoint("TOPLEFT", -6, 6); b.am5new:SetPoint("BOTTOMRIGHT", 6, -6); b.am5new:SetTexture("Interface\\Buttons\\UI-ActionButton-Border"); if b.am5new.SetBlendMode then b.am5new:SetBlendMode("ADD") end b.am5new:SetVertexColor(.4, 1, .5, .7); b.am5new:Hide()
  b.UpdateTooltip = nil
  b:SetScript("OnEnter", function(s)
    s.am5new:Hide(); local N = _G.C_NewItems; if N and N.RemoveNewItem then pcall(N.RemoveNewItem, s.am5bag, s.am5slot) end
    slotTip(s)
  end)
  -- at a mailbox a click on something for one of your characters starts the letter to it and puts the item in. The game's own click runs in between, so this only prepares and finishes
  b:SetScript("PreClick", function(s)
    s.am5mail = nil; local e = s.am5e; local g = e and e.g and e.g.g
    if not g or not ns.MailAlts or not atMail() or A.Yes(_G.IsModifierKeyDown) or cursorItem() then return end
    local to, why = ns.MailAlts.Start(g); s.am5mail = { to = to, n = ns.MailAlts.Used() }
    if not to then ns.Say(why); local had = {}; for i = 1, (tonumber(_G.ATTACHMENTS_MAX_SEND) or 12) do local nm = _G.GetSendMailItem and A.Safe(_G.GetSendMailItem, i); had[i] = type(nm) == "string" and nm ~= "" or nil end s.am5mail.had = had end
  end)
  b:SetScript("PostClick", function(s, btn)
    local m = s.am5mail; s.am5mail = nil; if not m then return end
    if btn ~= "RightButton" and cursorItem() then      -- the left click picked it up: into the letter with it, or back where it was
      if m.to and m.n < (tonumber(_G.ATTACHMENTS_MAX_SEND) or 12) and _G.ClickSendMailItemButton then pcall(_G.ClickSendMailItemButton) end
      if cursorItem() and _G.ClearCursor then _G.ClearCursor() end
    elseif m.had then ns.Sched.After(.15, function() for i = 1, (tonumber(_G.ATTACHMENTS_MAX_SEND) or 12) do local nm = _G.GetSendMailItem and A.Safe(_G.GetSendMailItem, i); if type(nm) == "string" and nm ~= "" and not m.had[i] and _G.ClickSendMailItemButton then pcall(_G.ClickSendMailItemButton, i, true) end end end) end
  end)
  pool[k] = b; return b
end
local function cool(b)
  local cd = b.Cooldown or b.cooldown; local CC = _G.C_Container
  if type(cd) ~= "table" or not cd.SetCooldown then return end
  local st, du, en = A.Safe((CC and CC.GetContainerItemCooldown) or _G.GetContainerItemCooldown, b.am5bag, b.am5slot); st, du = A.Num(st), A.Num(du)
  if st and du and du > 0 and (en == 1 or en == true) then cd:SetCooldown(st, du) elseif st then cd:SetCooldown(0, 0) end
end
local function paintBtn(b, e, size)
  local rec, x, c = e.rec, e.x, e.c; b.am5e = e
  local li = _G.C_Container and A.Safe(_G.C_Container.GetContainerItemInfo, rec.bag, rec.slot); local lock = type(li) == "table" and li.isLocked == true
  local N = _G.C_NewItems; local new = get("smNew") ~= false and N and N.IsNewItem and A.Yes(N.IsNewItem, rec.bag, rec.slot) or false
  -- the same picture as last time: nothing to draw (one looted item used to redraw every button)
  local sig = table.concat({ tostring(rec.link), tostring(rec.icon), e.count, size, tostring(e.hit), e.g.key, tostring(x.n), tostring(x.m), tostring(x.lv), tostring(x.ilvl), tostring(lock), tostring(new), ns.State.Player().level or 0, tostring(get("smBadge")) }, ";")
  if b.am5sig == sig and b:IsShown() then return end
  b.am5sig = sig
  b:SetSize(size, size)
  if b.IconBorder and b.IconBorder.SetAlpha then b.IconBorder:SetAlpha(0) end
  if b.IconQuestTexture and b.IconQuestTexture.Hide then b.IconQuestTexture:Hide() end
  b.am5ic:SetTexture(rec.icon or "Interface\\Icons\\INV_Misc_QuestionMark"); b.am5ic:Show()
  local qc = rec.quality and rec.quality ~= 1 and _G.ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[rec.quality]
  if qc then b.am5bg:SetColorTexture(qc.r, qc.g, qc.b, .95) else b.am5bg:SetColorTexture(.30 + c[1] * .15, .32 + c[2] * .15, .38 + c[3] * .15, .95) end
  b.am5gl:SetShown(qc and rec.quality >= 2 and e.hit or false); if qc then b.am5gl:SetSize(size * 1.8, size * 1.8); b.am5gl:SetVertexColor(qc.r, qc.g, qc.b, rec.quality >= 3 and .75 or .4) end
  b.am5ic:SetDesaturated(lock or e.g.key == "sell.junk")
  b.am5n:SetText(e.count > 1 and short(e.count) or ""); b.am5sh:SetShown(e.count > 1)
  local q, r1, g1, b1 = "", 1, .85, .3
  if get("smBadge") ~= false then
    if x.n and x.m then q = x.n .. "/" .. x.m; if x.n >= x.m then r1, g1, b1 = .4, 1, .45 end
    elseif e.g.key == "quest.turnin" then q = "!"; r1, g1, b1 = .4, 1, .45
    elseif x.lv and (x.lv > (ns.State.Player().level or 0)) then q = "L" .. x.lv; r1, g1, b1 = .75, .8, 1
    elseif x.ilvl and x.ilvl > 1 then q = tostring(x.ilvl); r1, g1, b1 = .9, .92, 1 end
  end
  b.am5q:SetText(q); b.am5sq:SetShown(q ~= ""); b.am5q:SetTextColor(r1, g1, b1)
  b.am5new:SetShown(new)
  b:SetAlpha(e.hit and 1 or .18); cool(b); b:Show()
end

-- ---------- what a heading can do ----------
local function dropOn(key)      -- an item let go on a heading stays in that group from now on
  local id = cursorItem(); if not id then return false end
  if _G.ClearCursor then _G.ClearCursor() end
  if key == "keep.locked" then AzerothMentor5DB.m.itemsData = AzerothMentor5DB.m.itemsData or {}; AzerothMentor5DB.m.itemsData.keep = AzerothMentor5DB.m.itemsData.keep or {}; AzerothMentor5DB.m.itemsData.keep[id] = "keep"; B.Pins()[id] = nil
  else B.Pins()[id] = key end
  if ns.Items then ns.Items.dirty = true end
  B.Forget(nil, id); X.Paint(); return true
end
local function unpin(key) local n = 0; for id, k in pairs(B.Pins()) do if k == key then B.Pins()[id] = nil; B.Forget(nil, id); n = n + 1 end end if n > 0 then X.Paint() end return n end
local mailing
local function mailTo(grp)
  if not grp.g.g or not atMail() or mailing or not ns.MailAlts then return end
  local to, why = ns.MailAlts.Start(grp.g.g); if not to then ns.Say(why); return end
  local C = _G.C_Container; local use = (C and C.UseContainerItem) or _G.UseContainerItem; if not use then return end
  local todo = {}; for _, it in ipairs(grp.items) do if not (ns.Items and ns.Items.Locked(it.rec.id)) then todo[#todo + 1] = it.rec end end
  local i = 0; mailing = true
  local function used() local n = 0; for k = 1, (_G.ATTACHMENTS_MAX_SEND or 12) do local nm = _G.GetSendMailItem and A.Safe(_G.GetSendMailItem, k); if type(nm) == "string" and nm ~= "" then n = n + 1 end end return n end
  local function step()
    i = i + 1; local r = todo[i]; if not r or not atMail() then mailing = nil; return end
    local _, _, link = slotInfo(r.bag, r.slot)
    if link == r.link then
      if used() < (_G.ATTACHMENTS_MAX_SEND or 12) then pcall(use, r.bag, r.slot) elseif ns.MailSend and ns.MailSend.Stage then ns.MailSend.Stage(r.bag, r.slot) end
    end
    ns.Sched.After(.2, step)
  end
  step()
end
-- delete: one item for each click, in a window that names it. Only quest items whose quest is done here, bound to you, that sell for nothing
local toss
local function tossNext()
  local f = toss; f.at = f.at + 1; local r = f.list[f.at]
  if not r then f:Hide(); return end
  f.ico:SetTexture(r.icon); f.t:SetText(r.link or "?"); f.s:SetText(("%d of %d"):format(f.at, #f.list))
end
function X.Toss(grp)
  if not toss then
    local f = W.New({ key = "bagtoss", title = "Delete", w = 300, h = 124 }); toss = f
    f.ico = f.body:CreateTexture(nil, "ARTWORK"); f.ico:SetSize(32, 32); f.ico:SetPoint("TOPLEFT", 4, -4)
    f.t = W.text(f.body, "GameFontNormal", "text"); f.t:SetPoint("TOPLEFT", 44, -4); f.t:SetWidth(230); f.t:SetJustifyH("LEFT"); f.t:SetWordWrap(false)
    f.s = W.text(f.body, "GameFontHighlightSmall", "dim"); f.s:SetPoint("TOPLEFT", 44, -22)
    local d = W.Button(f.body, "Delete", function()
      local r = f.list[f.at]; if not r then return end
      local _, _, link = slotInfo(r.bag, r.slot)
      if link == r.link and not (ns.Items and ns.Items.Locked(r.id)) and _G.DeleteCursorItem then
        if _G.ClearCursor then _G.ClearCursor() end
        pickup(r.bag, r.slot)
        if cursorItem() == r.id then A.Safe(_G.DeleteCursorItem) else if _G.ClearCursor then _G.ClearCursor() end end
      end
      tossNext()
    end, 90, 22); d:SetPoint("BOTTOMLEFT", 0, 0); d:SetColor({ .5, .15, .15 })
    W.Tip(d, "Delete", "Deletes this one item for good. The game cannot give it back here.", "ANCHOR_TOP")
    local k = W.Button(f.body, "Keep", function() local r = f.list[f.at]; if r then B.Pins()[r.id] = "keep.keep"; B.Forget(nil, r.id) end tossNext(); X.Paint() end, 90, 22); k:SetPoint("LEFT", d, "RIGHT", 6, 0)
    W.Tip(k, "Keep", "Keeps it and moves it to Keep.", "ANCHOR_TOP")
  end
  toss.list, toss.at = {}, 0; for _, it in ipairs(grp.items) do toss.list[#toss.list + 1] = it.rec end
  toss:Show(); toss:Raise(); tossNext()
end
local function actOf(grp)      -- the button beside a group, when you stand at the right place -> label, tip, fn
  if get("smAct") == false then return nil end
  local a = grp.g.act
  if a == "sell" and atVendor() then return "Sell", "Sells this group. Locked items stay.", function() local l = {}; for _, it in ipairs(grp.items) do l[#l + 1] = it.rec end ns.Items.Sell(nil, l) end end
  if a == "mail" and atMail() and grp.g.name then return "Mail", ("Writes %s on the letter and puts these on it. You press Send."):format(grp.g.name), function() mailTo(grp) end end
  if a == "toss" and not A.InCombat() then return "Delete", "Shows them one by one and asks.", function() X.Toss(grp) end end
end

-- ---------- the headings ----------
local function band(f, i)
  local b = f.bands[i]; if b then return b end
  b = CreateFrame("Button", nil, f.area); b:SetHeight(BAND); b:RegisterForClicks("LeftButtonUp", "RightButtonUp"); f.bands[i] = b
  b.bg = W.RTex(b, "BACKGROUND", nil, "small"); b.bg:SetAllPoints()
  b.wash = b:CreateTexture(nil, "BACKGROUND", nil, 2); b.wash:SetPoint("TOPLEFT", 2, -1); b.wash:SetPoint("BOTTOMLEFT", 2, 1)
  b.edge = b:CreateTexture(nil, "BORDER"); b.edge:SetPoint("TOPLEFT", 0, -3); b.edge:SetPoint("BOTTOMLEFT", 0, 3); b.edge:SetWidth(3)
  b.ic = b:CreateTexture(nil, "ARTWORK"); b.ic:SetSize(16, 16); b.ic:SetPoint("LEFT", 8, 0); b.ic:SetTexCoord(.08, .92, .08, .92)
  b.t = W.text(b, "GameFontNormal", "text"); b.t:SetPoint("LEFT", 29, 0)
  b.n = W.text(b, "GameFontHighlightSmall", "dim"); b.n:SetPoint("LEFT", b.t, "RIGHT", 7, 0)
  b.r = W.text(b, "GameFontHighlightSmall", "dim"); b.r:SetPoint("RIGHT", -8, 0); b.r:SetJustifyH("RIGHT")
  b.hl = b:CreateTexture(nil, "HIGHLIGHT"); b.hl:SetAllPoints(); b.hl:SetColorTexture(1, 1, 1, .05)
  b:SetScript("OnClick", function(s) if s.sec then local d = foldsDb(); d[s.sec.key] = not d[s.sec.key] or nil; X.Paint() end end)
  b:SetScript("OnEnter", function(s) if s.sec and GameTooltip then GameTooltip:SetOwner(s, "ANCHOR_TOPLEFT"); GameTooltip:SetText(s.sec.label, s.sec.c[1], s.sec.c[2], s.sec.c[3]); GameTooltip:AddLine(s.sec.tip, 1, 1, 1, true); GameTooltip:AddLine("Click: fold or open.", .6, .65, .75, true); GameTooltip:Show() end end)
  b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
  return b
end
local function label(f, i)
  local l = f.labels[i]; if l then return l end
  l = CreateFrame("Button", nil, f.area); l:SetHeight(LAB); l:RegisterForClicks("LeftButtonUp", "RightButtonUp"); l:RegisterForDrag("LeftButton"); f.labels[i] = l
  l.ic = l:CreateTexture(nil, "ARTWORK"); l.ic:SetSize(13, 13); l.ic:SetPoint("LEFT", 1, 0); l.ic:SetTexCoord(.08, .92, .08, .92)
  l.t = W.text(l, "GameFontHighlightSmall", "text"); l.t:SetJustifyH("LEFT"); l.t:SetWordWrap(false)
  l.ln = l:CreateTexture(nil, "BACKGROUND"); l.ln:SetPoint("BOTTOMLEFT", 0, 1); l.ln:SetPoint("BOTTOMRIGHT", -2, 1); l.ln:SetHeight(1)
  l.act = W.Button(l, "", function() if l.fn then l.fn() end end, 40, 15); l.act.noIcon = true; l.act:SetPoint("LEFT", l.t, "RIGHT", 5, 0); W.Tip(l.act, "", "", "ANCHOR_TOP")
  l.act:HookScript("OnEnter", function(s) if l.actTip and GameTooltip then GameTooltip:SetOwner(s, "ANCHOR_TOP"); GameTooltip:SetText(l.actName or ""); GameTooltip:AddLine(l.actTip, 1, 1, 1, true); GameTooltip:Show() end end)
  l:SetScript("OnReceiveDrag", function(s) dropOn(s.grp.g.key) end)
  l:SetScript("OnClick", function(s, btn) if cursorItem() then dropOn(s.grp.g.key) elseif btn == "RightButton" then unpin(s.grp.g.key) end end)
  l:SetScript("OnEnter", function(s)
    local g = s.grp.g; if not GameTooltip then return end
    GameTooltip:SetOwner(s, "ANCHOR_TOPLEFT"); GameTooltip:SetText(g.label, s.c[1], s.c[2], s.c[3]); if g.tip then GameTooltip:AddLine(g.tip, 1, 1, 1, true) end
    GameTooltip:AddLine("Drop an item here to keep it in this group. Right-click: take back what you put here.", .6, .65, .75, true); GameTooltip:Show()
  end)
  l:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
  return l
end

-- ---------- the window ----------
local function build()
  if X.win then return X.win end
  local f = W.New({ key = "smartbags", title = "AM Bags", w = 540, h = 400 }); X.win = f
  f.sky = f.body:CreateTexture(nil, "BACKGROUND", nil, -8); f.sky:SetPoint("TOPLEFT", -6, 6); f.sky:SetPoint("TOPRIGHT", 6, 6); f.sky:SetHeight(80); W.Grad(f.sky, "V", P.bags[1], P.bags[2], P.bags[3], 0, P.bags[1], P.bags[2], P.bags[3], .15)
  f.fitW = function(s) return s.fitWidth end
  f.bag, f.bands, f.labels, f.chips = {}, {}, {}, {}
  local b = f.body
  -- the top row: one picture per section (click: only that one), and the search box
  for i, s in ipairs(B.SECS) do
    local c = CreateFrame("Button", nil, b); c:SetSize(30, 24); f.chips[i] = c; c.sec = s
    c.bg = W.RTex(c, "BACKGROUND", nil, "btn"); c.bg:SetAllPoints()
    c.ic = c:CreateTexture(nil, "ARTWORK"); c.ic:SetSize(16, 16); c.ic:SetPoint("CENTER"); c.ic:SetTexCoord(.08, .92, .08, .92); c.ic:SetTexture(s.icon)
    c.on = c:CreateTexture(nil, "OVERLAY"); c.on:SetPoint("BOTTOMLEFT", 5, 1); c.on:SetPoint("BOTTOMRIGHT", -5, 1); c.on:SetHeight(2); c.on:SetColorTexture(s.c[1], s.c[2], s.c[3], 1)
    c:SetScript("OnClick", function(x) sel = sel ~= x.sec.key and x.sec.key or nil; X.Paint() end); W.Tip(c, s.label, s.tip .. " Click: show only this.", "ANCHOR_TOP")
  end
  local e = CreateFrame("EditBox", nil, b); e:SetAutoFocus(false); e:SetFontObject("GameFontHighlightSmall"); e:SetTextInsets(22, 6, 0, 0); e:SetHeight(22); e:SetMaxLetters(40); f.search = e
  e.bg = W.fill(e, "BACKGROUND", "inset"); e.bg:SetAllPoints()
  e.ic = e:CreateTexture(nil, "ARTWORK"); e.ic:SetSize(13, 13); e.ic:SetPoint("LEFT", 5, -1); e.ic:SetTexture("Interface\\Common\\UI-Searchbox-Icon"); e.ic:SetVertexColor(.7, .74, .85)
  e.hint = W.text(e, "GameFontDisableSmall", "dim"); e.hint:SetPoint("LEFT", 22, 0); e.hint:SetText("Search")
  e:SetScript("OnEscapePressed", function(x) x:SetText(""); x:ClearFocus() end); e:SetScript("OnEnterPressed", function(x) x:ClearFocus() end)
  e:SetScript("OnTextChanged", function(x) local t = (x:GetText() or ""):lower(); x.hint:SetShown(t == ""); if t ~= query then query = t; X.Paint() end end)
  -- asked once: should your bag key open this?
  f.ask = CreateFrame("Frame", nil, b); f.ask:SetHeight(24); f.ask.bg = W.fill(f.ask, "BACKGROUND", "panel", 1, "card"); f.ask.bg:SetAllPoints()
  f.ask.t = W.text(f.ask, "GameFontHighlightSmall", "text"); f.ask.t:SetPoint("LEFT", 8, 0); f.ask.t:SetText(B.Rival() and "Open with your bag key?" or "Your bag key opens this.")
  local last = f.ask.t
  for _, o in ipairs({ { B.Rival() and "Yes" or "OK", "instead", "Your bag key, the bag buttons, vendors and mailboxes open this window instead of the other bags." }, { "Both", "with", "Your bag key opens this beside the bags you have now." }, { B.Rival() and "No" or "Off", "off", "Your bag key stays as it is. Open this with /am5 bags." } }) do
    local y = W.Button(f.ask, o[1], function() S.Set("bags", "bagKey", o[2]); f.ask.done = true; X.Paint() end, 46, 18); y.noIcon = true; y:SetPoint("LEFT", last, "RIGHT", last == f.ask.t and 10 or 4, 0); W.Tip(y, o[1], o[3], "ANCHOR_TOP"); last = y
  end
  f.sf = CreateFrame("ScrollFrame", nil, b); f.area = CreateFrame("Frame", nil, f.sf); f.area:SetSize(10, 10); f.sf:SetScrollChild(f.area); f.sf:EnableMouseWheel(true)
  f.sf:SetScript("OnMouseWheel", function(s, d) local mx = math.max(0, (f.areaH or 0) - (f.viewH or 0)); f.off = math.max(0, math.min(mx, (f.off or 0) - d * 60)); s:SetVerticalScroll(f.off); f.bar:SetShown(mx > 0); X.Bar() end)
  f.bar = b:CreateTexture(nil, "OVERLAY"); f.bar:SetWidth(4); ns.Theme.Fill(f.bar, "accent", .9); f.bar:Hide()
  f.none = W.text(b, "GameFontHighlightSmall", "dim"); f.none:SetText("Nothing here")
  -- the foot: a free slot to drop things in, how full the bags are, your money
  f.foot = CreateFrame("Frame", nil, b); f.foot:SetPoint("BOTTOMLEFT"); f.foot:SetPoint("BOTTOMRIGHT"); f.foot:SetHeight(26)
  f.free = CreateFrame("Button", nil, f.foot); f.free:SetSize(26, 26); f.free:SetPoint("LEFT"); f.free:RegisterForDrag("LeftButton")
  f.free.bg = W.RTex(f.free, "BACKGROUND", nil, "small"); f.free.bg:SetAllPoints(); f.free.n = f.free:CreateFontString(nil, "OVERLAY", "NumberFontNormal"); f.free.n:SetPoint("CENTER")
  local function put() if not cursorItem() then return end local C = _G.C_Container; for bag = 0, (tonumber(_G.NUM_TOTAL_EQUIPPED_BAG_SLOTS) or 4) do for s = 1, tonumber(C and C.GetContainerNumSlots and A.Safe(C.GetContainerNumSlots, bag)) or 0 do if not slotInfo(bag, s) then pickup(bag, s); return end end end end
  f.free:SetScript("OnReceiveDrag", put); f.free:SetScript("OnClick", put); W.Tip(f.free, "Free slots", "Drop an item here to put it in your bags.", "ANCHOR_TOP")
  f.fbar = newBar(f.foot, 8); f.fbar:SetPoint("LEFT", f.free, "RIGHT", 8, 0)
  f.money = W.text(f.foot, "GameFontHighlightSmall", "text"); f.money:SetJustifyH("RIGHT")
  f.tog = W.Button(f.foot, "Tiles", function() if get("view") == "tiles" then X.win:Hide(); B.Open() else S.Set("bags", "view", "tiles") end end, 46, 20); f.tog.noIcon = true; f.tog:SetPoint("RIGHT"); W.Tip(f.tog, "Tiles", "The small view: one tile for each kind.", "ANCHOR_TOP")
  f.game = W.Button(f.foot, "Game", function() B.GameBags() end, 46, 20); f.game.noIcon = true; f.game:SetPoint("RIGHT", f.tog, "LEFT", -4, 0); W.Tip(f.game, "Game", "Opens the game's own bags, or your bag addon's.", "ANCHOR_TOP"); f.money:SetPoint("RIGHT", f.game, "LEFT", -10, 0)
  local EVS = { "QUEST_LOG_UPDATE", "EQUIPMENT_SETS_CHANGED", "MERCHANT_SHOW", "MERCHANT_CLOSED", "MAIL_SHOW", "MAIL_CLOSED", "AUCTION_HOUSE_SHOW", "AUCTION_HOUSE_CLOSED", "BANKFRAME_OPENED", "BANKFRAME_CLOSED", "TRADE_SHOW", "TRADE_CLOSED", "PLAYER_EQUIPMENT_CHANGED", "PLAYER_LEVEL_UP", "PLAYER_MONEY", "ITEM_LOCK_CHANGED", "GET_ITEM_INFO_RECEIVED" }
  f:HookScript("OnShow", function()
    for _, ev in ipairs(EVS) do ns.Ev.On(ev, "smartbags", function()
      if ev == "QUEST_LOG_UPDATE" then X.questDirty = true elseif ev == "PLAYER_EQUIPMENT_CHANGED" or ev == "PLAYER_LEVEL_UP" or ev == "EQUIPMENT_SETS_CHANGED" then B.Forget() elseif ev == "GET_ITEM_INFO_RECEIVED" and not B.waiting then return end
      X.Soon(ev == "QUEST_LOG_UPDATE" and .5 or .1)
    end) end
    ns.Ev.On("BAG_UPDATE_COOLDOWN", "smartbagcd", function() for _, b2 in pairs(pool) do if b2:IsShown() then cool(b2) end end end)
  end)
  f:HookScript("OnHide", function() for _, ev in ipairs(EVS) do ns.Ev.Off(ev, "smartbags") end ns.Ev.Off("BAG_UPDATE_COOLDOWN", "smartbagcd"); if toss then toss:Hide() end end)
  return f
end
function X.Bar()
  local f = X.win; local h, v = f.areaH or 1, f.viewH or 1; local mx = h - v; f.bar:SetShown(mx > 0); if mx <= 0 then return end
  local bh = math.max(24, v * v / h); f.bar:SetHeight(bh); f.bar:ClearAllPoints(); f.bar:SetPoint("TOPRIGHT", f.sf, "TOPRIGHT", 7, -(v - bh) * (f.off or 0) / mx)
end
function X.Soon(sec) if X.win and X.win:IsShown() then ns.Ev.Coalesce("smartbags", sec or .08, function() if X.win:IsShown() then X.Paint() end end) end end
function X.Paint()
  local f = X.win; if not f or X.busy then return end
  X.busy = true; local ok, err = pcall(X.Draw); X.busy = nil; if not ok then ns.Err("smart bags", err) end
end
function X.Draw()
  local f = X.win
  if X.questDirty then X.questDirty = nil; B.Forget("quest") end
  B.waiting = nil
  local secs, pending = B.SmartScan(14)
  if pending then ns.Sched.After(.01, function() if f:IsShown() then X.Paint() end end) end
  local size, cols = tonumber(get("smSize")) or 36, tonumber(get("smCols")) or 13
  local cell = size + GAP; local wide = cols * cell - GAP; local merge = get("smStack") ~= false and not counter()
  for _, b in pairs(pool) do b.am5live = nil end
  local y, nb, nl, money = 0, 0, 0, 0
  local seenN = {}; for _, s in ipairs(secs) do seenN[s.sec.key] = s.n end
  if sel and not seenN[sel] then sel = nil end
  for _, s in ipairs(secs) do
    if (not sel or sel == s.sec.key) and (sel or get("sec_" .. s.sec.key) ~= false) then
      nb = nb + 1; local c = s.sec.c; local bd = band(f, nb); bd.sec = s.sec; local fold = foldsDb()[s.sec.key] and not sel and query == ""
      bd:ClearAllPoints(); bd:SetPoint("TOPLEFT", 0, -y); bd:SetWidth(wide); bd.bg:SetColorTexture(ns.Theme.C("panel")); if not bd.halo then bd.halo = halo(bd, bd.ic, "ARTWORK", -1); bd.halo:SetSize(36, 36); bd.gls = bd:CreateTexture(nil, "ARTWORK", nil, 1); bd.gls:SetPoint("TOPLEFT", 4, -1); bd.gls:SetPoint("TOPRIGHT", -4, -1); bd.gls:SetHeight(9); W.Grad(bd.gls, "V", 1, 1, 1, 0, 1, 1, 1, .09) end bd.halo:SetVertexColor(c[1], c[2], c[3], .8); bd.wash:SetWidth(wide * .7); W.Grad(bd.wash, "H", c[1], c[2], c[3], .6, c[1], c[2], c[3], .02); bd.edge:SetColorTexture(c[1], c[2], c[3], 1)
      bd.ic:SetTexture(s.sec.icon); bd.t:SetText(s.sec.label); bd.n:SetText(tostring(s.n)); bd:Show()
      local val = 0; if s.sec.key == "sell" then for _, g in ipairs(s.groups) do for _, it in ipairs(g.items) do local i = A.ItemInfo(it.rec.link); val = val + ((i and not it.rec.noValue and i.sell or 0) * (it.rec.count or 1)) end end end
      bd.r:SetText(fold and "+" or val > 0 and A.Money(val, "icons") or "")
      y = y + BAND + 3
      if not fold then
        local cx, rowH = 0, 0
        for _, g in ipairs(s.groups) do
          local list, at = {}, {}
          for _, it in ipairs(g.items) do
            local r = it.rec; local nm = type(r.link) == "string" and r.link:match("%[(.-)%]") or ""
            local hit = query == "" or (nm .. " " .. g.g.label .. " " .. s.sec.label .. " " .. (it.x.quest or "")):lower():find(query, 1, true) ~= nil
            local m = merge and at[r.link or r.id]
            if m then m.count = m.count + (r.count or 1) else m = { rec = r, x = it.x, g = g.g, sec = s.sec, c = g.g.c or c, count = r.count or 1, hit = hit }; list[#list + 1] = m; at[r.link or r.id] = m end
          end
          nl = nl + 1; local l = label(f, nl); l.grp = g; l.c = g.g.c or c
          l.ic:SetShown(g.g.icon ~= nil); if g.g.icon then l.ic:SetTexture(g.g.icon) end
          l.t:ClearAllPoints(); l.t:SetPoint("LEFT", g.g.icon and 17 or 1, 0); l.t:SetWidth(0); l.t:SetText(g.g.label .. "  |cff8d92a0" .. #g.items .. "|r"); l.t:SetTextColor(l.c[1], l.c[2], l.c[3]); l.ln:SetColorTexture(l.c[1], l.c[2], l.c[3], .35)
          local an, at2, fn = actOf(g); l.fn, l.actTip, l.actName = fn, at2, an; l.act:SetShown(an ~= nil); local aw = 0; if an then l.act:SetLabel(an); aw = (W.FitButton(l.act, 34, 12) or 44) + 6 end
          local need = (tonumber(l.t:GetStringWidth()) or 40) + (g.g.icon and 17 or 1) + aw + 6
          -- the block: as wide as its items, at least as wide as its name; it goes beside the one before it when it fits, in two or three short rows if that saves a line
          local n = #list; local left = math.floor((wide - cx + GAP) / cell); local min = math.max(1, math.ceil((need + GAP) / cell))
          local w = math.max(n, min)
          if cx > 0 and w > left then if left >= min and math.ceil(n / left) * cell + LAB <= math.max(rowH, 2 * cell + LAB) then w = left else y = y + rowH + 5; cx, rowH = 0, 0; w = math.min(w, cols) end end
          w = math.min(w, cols)
          l:ClearAllPoints(); l:SetPoint("TOPLEFT", cx, -y); l:SetWidth(w * cell - GAP); l:Show()
          for i, m in ipairs(list) do
            local b = slotBtn(m.rec.bag, m.rec.slot); b.am5live = true; local bx, by = cx + ((i - 1) % w) * cell, -(y + LAB + 2 + math.floor((i - 1) / w) * cell); if b.am5x ~= bx or b.am5y ~= by then b.am5x, b.am5y = bx, by; b:ClearAllPoints(); b:SetPoint("TOPLEFT", f.area, "TOPLEFT", bx, by) end lift(b, f.bag[m.rec.bag]); paintBtn(b, m, size)
          end
          rowH = math.max(rowH, LAB + 2 + math.ceil(n / w) * cell); cx = cx + w * cell + 8
          if cx >= wide then y = y + rowH + 5; cx, rowH = 0, 0 end
        end
        if rowH > 0 then y = y + rowH + 5 end
      end
      y = y + 2
    end
  end
  for _, b in pairs(pool) do if not b.am5live then if b.am5e or b:IsShown() then b:Hide() end b.am5e, b.am5sig = nil, nil end end
  for i = nb + 1, #f.bands do f.bands[i]:Hide() end
  for i = nl + 1, #f.labels do f.labels[i]:Hide() end
  -- top row
  local tx = 0
  for i, c in ipairs(f.chips) do local n = seenN[c.sec.key] or 0; c:ClearAllPoints(); c:SetPoint("TOPLEFT", tx, 0); tx = tx + 33; c.on:SetShown(sel == c.sec.key); local k = c.sec.c; local on = sel == c.sec.key; c.bg:SetColorTexture(mix(k, n == 0 and .08 or on and .6 or .26)); c.ic:SetDesaturated(n == 0); c:SetAlpha(n == 0 and .4 or 1) end
  f.search:ClearAllPoints(); f.search:SetPoint("TOPRIGHT", 0, -1); f.search:SetWidth(math.max(80, math.min(170, wide - tx - 8)))
  local top = 31; local ask = not f.ask.done and not B.Asked()
  f.ask:SetShown(ask); if ask then f.ask:ClearAllPoints(); f.ask:SetPoint("TOPLEFT", 0, -top); f.ask:SetWidth(wide); top = top + 29 end
  local maxH = (tonumber(UIParent:GetHeight()) or 768) * .82 / (tonumber(f:GetScale()) or 1) - 120
  f.areaH = math.max(20, y); f.viewH = math.min(f.areaH, math.max(160, maxH)); f.area:SetSize(wide, f.areaH)
  f.off = math.max(0, math.min(f.off or 0, f.areaH - f.viewH))
  f.sf:ClearAllPoints(); f.sf:SetPoint("TOPLEFT", 0, -top); f.sf:SetSize(wide, f.viewH); f.sf:SetVerticalScroll(f.off); X.Bar()
  f.none:ClearAllPoints(); f.none:SetPoint("TOPLEFT", 4, -top - 4); f.none:SetShown(nb == 0)
  local used, total, free = ns.State.Bags(); used, total, free = tonumber(used) or 0, tonumber(total) or 0, tonumber(free) or 0
  f.free.n:SetText(tostring(free)); f.free.n:SetTextColor(rgb(free < 4 and P.low or P.text)); f.free.bg:SetColorTexture(ns.Theme.C("inset"))
  f.money:SetText(A.Money(tonumber(A.Safe(_G.GetMoney)) or 0, "icons")); local mw = tonumber(f.money:GetStringWidth()) or 60
  local bw = math.max(30, wide - 34 - 96 - 10 - mw - 14); f.fbar:SetWidth(bw); f.fbar:Set(total > 0 and used / total or 0, free < 4 and P.low or P.bags, bw)
  f.fitWidth = wide + 16 + (f.areaH > f.viewH and 8 or 0); f.fullH = top + f.viewH + 8 + 26 + 40; f:Apply()
end
function X.Open()
  for _, n in ipairs({ "items", "extras" }) do pcall(ns.Load, n) end
  local f = build(); X.questDirty = true; f.off = 0; f:Show(); f:Raise(); X.Paint()
end
function X.Report()
  local L = { "=== Smart bags ===" }
  for _, s in ipairs((B.SmartScan())) do for _, g in ipairs(s.groups) do local t = {}; for _, it in ipairs(g.items) do t[#t + 1] = (type(it.rec.link) == "string" and it.rec.link:match("%[(.-)%]") or tostring(it.rec.id)) .. " x" .. (it.rec.count or 1) .. (it.x.quest and (" <" .. it.x.quest .. ">") or "") end L[#L + 1] = s.sec.label .. " / " .. g.g.label .. ": " .. table.concat(t, ", ") end end
  local own, n = 0, 0; for _, b in pairs(pool) do n = n + 1; if b.am5own then own = own + 1 end end
  local low, blue = 0, 0; for _, b in pairs(pool) do if b:IsShown() then if (tonumber(b:GetFrameLevel()) or 0) <= (tonumber(X.win:GetFrameLevel()) or 0) then low = low + 1 end if b.BattlepayItemTexture and b.BattlepayItemTexture:IsShown() then blue = blue + 1 end end end
  L[#L + 1] = ("buttons under the window (no mouse): %d, with the shop highlight: %d"):format(low, blue)
  L[#L + 1] = ("buttons: %d, of them without the game's template: %d"):format(n, own); return table.concat(L, "\n")
end
ns.Mark("Bags/Bags")

-- Core/Window: one window factory. Every 5.0 window is made here so it gets the same behaviour: drag to move (position saved),
-- close button, scale, opacity, Minimal (title only) and Lock, all from one small options row. Plain frames and textures only (works on every client).
local _, ns = ...
local W = {}
ns.Window = W

local function db() AzerothMentor5DB = AzerothMentor5DB or {}; AzerothMentor5DB.ui = AzerothMentor5DB.ui or {}; return AzerothMentor5DB.ui end
local function cfg(key) local d = db(); d[key] = d[key] or {}; return d[key] end
W.cfg = cfg

-- ---------- rounded shapes (Prism) ----------
-- W.RTex(parent, layer, sub, kind, opts) -> a texture that is square in the other themes and has the mock-up's rounded corners while Prism is on.
-- It is a real texture (anchor it, size it, show it, colour it with SetColorTexture like any other); in Prism the texture itself turns see-through and
-- seven pieces anchored to it draw the shape: three rectangles that do not overlap (a see-through colour stays even) and four quarter discs (Core\corner.tga).
-- kind = a Theme.Radius kind ("card", "tile", "btn", ...). opts.always = the radius in every theme (the main window keeps its 7 px corners),
-- opts.plus = added to the radius (an outline 1 px outside its fill), opts.corners = { TOPLEFT = true, ... } = only those corners are round.
local CORNER = "Interface\\AddOns\\AzerothMentor5\\Core\\corner.tga"
local FLIP = { TOPLEFT = { 0, 1, 0, 1 }, TOPRIGHT = { 1, 0, 0, 1 }, BOTTOMLEFT = { 0, 1, 1, 0 }, BOTTOMRIGHT = { 1, 0, 1, 0 } }
local CORNERS = { "TOPLEFT", "TOPRIGHT", "BOTTOMLEFT", "BOTTOMRIGHT" }
W.CORNER, W.FLIP = CORNER, FLIP
-- beta456: the shape IS the real texture (its own methods are wrapped on the instance), never a Lua stand-in table,
-- so it can be an anchor (SetPoint(..., shape, ...)), SetAllPoints(shape) target or SetParent argument like any texture.
-- (beta455 returned a Lua proxy table here; the game rejects a non-region as an anchor, which broke the dock and windows in every theme.)
local RT = {}
local function O(t, k) return t.am5o[k] end      -- the texture's own (game) method
function RT.Radius(p)
  local R = ns.Theme.Radius and ns.Theme.Radius(p.kind) or 0
  if (not R or R <= 0) and p.opts.always then R = p.opts.always end
  if not R or R <= 0 then return 0 end
  R = R + (p.opts.plus or 0)
  local w, h = tonumber((O(p, "GetWidth")(p))) or 0, tonumber((O(p, "GetHeight")(p))) or 0
  if w > 1 and h > 1 then R = math.min(R, math.floor(math.min(w, h) / 2)) end
  return math.max(0, R)
end
function RT.Build(p)
  if p.pieces then return end
  local s = {}
  for i = 1, 7 do
    local t = p.parent:CreateTexture(nil, p.layer, nil, p.sub); s[i] = t
    if t.SetSnapToPixelGrid then pcall(t.SetSnapToPixelGrid, t, false) end          -- no 1 px jitter between the pieces at fractional UI scales
    if t.SetTexelSnappingBias then pcall(t.SetTexelSnappingBias, t, 0) end
  end
  p.pieces = s
end
function RT.Place(p, R)
  local s = p.pieces
  local c, l, r = s[1], s[2], s[3]
  c:ClearAllPoints(); c:SetPoint("TOPLEFT", p, "TOPLEFT", R, 0); c:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", -R, 0)
  l:ClearAllPoints(); l:SetPoint("TOPLEFT", p, "TOPLEFT", 0, -R); l:SetPoint("BOTTOMRIGHT", p, "BOTTOMLEFT", R, R)
  r:ClearAllPoints(); r:SetPoint("TOPLEFT", p, "TOPRIGHT", -R, -R); r:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", 0, R)
  for i, cn in ipairs(CORNERS) do
    local d = s[3 + i]; d:ClearAllPoints(); d:SetPoint(cn, p, cn, 0, 0); d:SetSize(R, R)
    local round = not p.opts.corners or p.opts.corners[cn]
    d.round = round
    if round then d:SetTexture(CORNER); local f4 = FLIP[cn]; d:SetTexCoord(f4[1], f4[2], f4[3], f4[4]) end
  end
  p.R = R
end
function RT.Paint(p)
  local col = p.c or { 0, 0, 0, 0 }
  local R = 0
  local ok, r0 = pcall(RT.Radius, p); if ok then R = r0 end
  if R > 0 then
    RT.Build(p); if p.R ~= R then RT.Place(p, R) end
    O(p, "SetColorTexture")(p, 0, 0, 0, 0)
    -- beta457: one alpha per piece, set LAST. On a texture SetAlpha and the alpha of SetVertexColor are the same value, so the old order
    -- (vertex colour with the fill's alpha, then SetAlpha(1)) made see-through corners solid: black corner marks on the menu, "ears" round buttons.
    -- A fully see-through shape hides its pieces instead of drawing them.
    local a = (col[4] or 1) * (p.alpha or 1)
    local vis = (p.shown and a > .003) and true or false
    for i, t in ipairs(p.pieces) do
      if i > 3 and t.round then t:SetVertexColor(col[1], col[2], col[3], 1) else t:SetColorTexture(col[1], col[2], col[3], 1) end
      t:SetAlpha(a); t:SetShown(vis)
    end
    p.round = true
  else
    O(p, "SetColorTexture")(p, col[1], col[2], col[3], col[4])
    if p.pieces then for _, t in ipairs(p.pieces) do t:Hide() end end
    p.round, p.R = false, nil
  end
end
local WRAP = {
  SetColorTexture = function(p, r, g, b, a) p.c = { r or 0, g or 0, b or 0, a or 1 }; RT.Paint(p) end,
  SetAlpha = function(p, a) p.alpha = a; O(p, "SetAlpha")(p, a); if p.pieces and p.round then RT.Paint(p) end end,
  Show = function(p) p.shown = true; O(p, "Show")(p); if p.round and p.pieces then RT.Paint(p) end end,
  Hide = function(p) p.shown = false; O(p, "Hide")(p); if p.pieces then for _, t in ipairs(p.pieces) do t:Hide() end end end,
  SetShown = function(p, on) if on then p:Show() else p:Hide() end end,
  SetDrawLayer = function(p, layer, sub) p.layer, p.sub = layer, sub; O(p, "SetDrawLayer")(p, layer, sub); if p.pieces then for _, t in ipairs(p.pieces) do t:SetDrawLayer(layer, sub) end end end,
  SetSize = function(p, w, h) O(p, "SetSize")(p, w, h); if p.round then RT.Relayout(p) end end,
  SetWidth = function(p, w) O(p, "SetWidth")(p, w); if p.round then RT.Relayout(p) end end,
  SetHeight = function(p, h) O(p, "SetHeight")(p, h); if p.round then RT.Relayout(p) end end,
  SetKind = function(p, kind) if p.kind ~= kind then p.kind = kind; RT.Paint(p) end end,
  SetRadiusOpts = function(p, o) for k, v in pairs(o) do p.opts[k] = v end; p.R = nil; RT.Paint(p) end,
  Relayout = function(p) RT.Relayout(p) end,
}
function RT.Relayout(p) p.R = nil; RT.Paint(p) end
W.RT = RT
function W.RTex(parent, layer, sub, kind, opts)
  local tex = parent:CreateTexture(nil, layer or "BACKGROUND", nil, sub)
  tex.am5o = {}
  for k in pairs(WRAP) do local f = tex[k]; if type(f) == "function" then tex.am5o[k] = f end end
  tex.am5o.GetWidth, tex.am5o.GetHeight = tex.GetWidth, tex.GetHeight
  for k, f in pairs(WRAP) do tex[k] = f end
  tex.parent, tex.layer, tex.sub, tex.kind, tex.opts, tex.shown, tex.alpha, tex.am5rtex = parent, layer or "BACKGROUND", sub, kind or "card", opts or {}, true, 1, true
  if parent.HookScript and type(rawget(parent, "am5rtHook")) ~= "table" then      -- a shape follows its frame's size (the radius never gets bigger than half the side)
    parent.am5rtHook = {}
    parent:HookScript("OnSizeChanged", function(fr) for _, x in ipairs(fr.am5rtHook) do if x.round then pcall(RT.Relayout, x) end end end)
  end
  local hk = rawget(parent, "am5rtHook"); if type(hk) == "table" then hk[#hk + 1] = tex end
  ns.Theme.Watch(tex, function(x) RT.Paint(x) end)
  return tex
end

-- a texture painted from a theme token ("bg", "panel", "btn" ...) or a fixed colour table; repainted by Theme.Refresh
-- kind (optional) = a rounded shape in Prism (W.RTex)
local function fill(parent, layer, token, a, kind, opts)
  local t = kind and W.RTex(parent, layer or "BACKGROUND", nil, kind, opts) or parent:CreateTexture(nil, layer or "BACKGROUND")
  if type(token) == "table" then t:SetColorTexture(token[1], token[2], token[3], a or 1) else ns.Theme.Fill(t, token, a) end
  return t
end
W.fill = fill
-- a texture that fades from one colour to another. dir "H": left to right, "V": bottom to top
function W.Grad(t, dir, r, g, b, a, r2, g2, b2, a2)
  t:SetColorTexture(1, 1, 1, 1); t.am5g = true; local o = dir == "V" and "VERTICAL" or "HORIZONTAL"
  if t.SetGradient and _G.CreateColor and pcall(t.SetGradient, t, o, _G.CreateColor(r, g, b, a), _G.CreateColor(r2, g2, b2, a2)) then return end
  if t.SetGradientAlpha and pcall(t.SetGradientAlpha, t, o, r, g, b, a, r2, g2, b2, a2) then return end
  t:SetColorTexture((r + r2) / 2, (g + g2) / 2, (b + b2) / 2, (a + a2) / 2)
end
-- 5.0.752 the class-colour styles on every window: a two-colour line under the title, and a soft wash or a bar at the left. Plain textures, painted once per theme change
function W.Deco(f)
  local st = ns.Theme.Style(); local d = f.am5deco
  if not st then if d then d.l1:Hide(); d.l2:Hide(); d.wash:Hide(); d.bar:Hide() end return end
  if not d then
    d = { l1 = f.head:CreateTexture(nil, "ARTWORK"), l2 = f.head:CreateTexture(nil, "ARTWORK"), wash = f:CreateTexture(nil, "BORDER"), bar = f:CreateTexture(nil, "ARTWORK") }; f.am5deco = d
    d.l1:SetHeight(2); d.l1:SetPoint("BOTTOMLEFT", 1, 0); d.l1:SetPoint("BOTTOMRIGHT", f.head, "BOTTOM", 0, 0); d.l2:SetHeight(2); d.l2:SetPoint("BOTTOMLEFT", f.head, "BOTTOM", 0, 0); d.l2:SetPoint("BOTTOMRIGHT", -1, 0)
    d.wash:SetPoint("TOPLEFT", f.head, "BOTTOMLEFT", 1, 0); d.wash:SetPoint("TOPRIGHT", f.head, "BOTTOMRIGHT", -1, 0); d.wash:SetHeight(46)
    d.bar:SetWidth(4); d.bar:SetPoint("TOPLEFT", 0, -9); d.bar:SetPoint("BOTTOMLEFT", 0, 9)
  end
  local r, g, b = ns.Theme.C("accent"); local r2, g2, b2 = ns.Theme.Second()
  W.Grad(d.l1, "H", r, g, b, 1, r2, g2, b2, 1); W.Grad(d.l2, "H", r2, g2, b2, 1, r2, g2, b2, 0); d.l1:Show(); d.l2:Show()
  local small = f.key ~= "shell"; d.wash:SetShown(small and (st == "aurora" or st == "banner")); if small then W.Grad(d.wash, "V", r, g, b, 0, r, g, b, st == "aurora" and .16 or .12) end
  d.bar:SetColorTexture(r, g, b, 1); d.bar:SetShown(st == "edge")
end
-- 5.0.751 W.TextCards(parent, text, width): a long text as rounded cards, one per part. Parts are separated by an empty line; the first line of a part is its name (over a rule). Returns the height.
function W.TextCards(p, text, w)
  p.am5tc = p.am5tc or {}; local n, y, part = 0, 0, {}
  local function flush()
    if #part == 0 then return end
    n = n + 1; local c = p.am5tc[n]
    if not c then
      c = { bg = W.RTex(p, "BACKGROUND", nil, "card"), ln = p:CreateTexture(nil, "ARTWORK"), h = p:CreateFontString(nil, "OVERLAY", "GameFontNormal"), t = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall") }
      for _, x in ipairs({ c.h, c.t }) do x:SetJustifyH("LEFT"); x:SetJustifyV("TOP") end; c.t:SetSpacing(3); p.am5tc[n] = c
    end
    if ns.Fonts and ns.Fonts.Skin then pcall(ns.Fonts.Skin, c.h); pcall(ns.Fonts.Skin, c.t) end
    local r, g, b = ns.Theme.C("accent")
    local head = part[1]; local whole = head:match("^|cff%x%x%x%x%x%x([^|]+)|r$"); if whole then head = whole end      -- a plain coloured name takes the theme's colour; one with an icon or a state keeps its own
    local first = 1
    if #part > 1 and (whole or head:find("^|T")) then first = 2; c.h:SetTextColor(r, g, b); c.h:SetWidth(w - 20); c.h:SetText(head); c.h:ClearAllPoints(); c.h:SetPoint("TOPLEFT", 10, -y - 8); c.h:Show() else c.h:Hide() end
    local top = y + 8
    if first == 2 then
      top = top + (tonumber(c.h:GetStringHeight()) or 12) + 5
      c.ln:ClearAllPoints(); c.ln:SetPoint("TOPLEFT", 10, -top); c.ln:SetSize(w - 20, 2); c.ln:SetColorTexture(r, g, b, .4); c.ln:Show(); top = top + 8
    else c.ln:Hide() end
    local body = table.concat(part, "\n", first)
    c.t:SetTextColor(ns.Theme.C("text")); c.t:SetWidth(w - 20); c.t:SetText(body); c.t:ClearAllPoints(); c.t:SetPoint("TOPLEFT", 10, -top); c.t:SetShown(body ~= "")
    local bottom = top + (body ~= "" and (tonumber(c.t:GetStringHeight()) or 12) or 0) + 9
    c.bg:ClearAllPoints(); c.bg:SetPoint("TOPLEFT", 0, -y); c.bg:SetSize(w, bottom - y); c.bg:SetColorTexture(ns.Theme.C("panel")); c.bg:Show()
    y = bottom + 8; part = {}
  end
  for line in (tostring(text or "") .. "\n"):gmatch("(.-)\n") do if line:find("^%s*$") then flush() else part[#part + 1] = line end end
  flush()
  for i = n + 1, #p.am5tc do local c = p.am5tc[i]; c.bg:Hide(); c.ln:Hide(); c.h:Hide(); c.t:Hide() end
  return math.max(0, y - 8)
end
-- the title bar height: 34 in Prism (the mock-up), 26 in the other themes
function W.HeadH() local p = ns.Theme.Prism(); return p and p.headH or 26 end
local function lk() local d = AzerothMentor5DB; return d and d.look or {} end
local function text(parent, template, token, role)
  local fs = parent:CreateFontString(nil, "OVERLAY", template or "GameFontHighlightSmall")
  fs.am5role = role
  ns.Theme.Text(fs, token or "text")      -- the colour, and in Prism the Prism font (Core/Fonts)
  if ns.Fonts and ns.Fonts.Skin then ns.Fonts.Skin(fs) end      -- the Look window's font and text size
  return fs
end
W.text = text

-- a flat text button; returns the button (b.text is its label)
-- W.Flow(buttons, x, y, maxWidth, gap, rowHeight): lays a row of buttons out left to right at the width of their own text, wrapping to a new row when the row is full.
-- Hidden buttons are skipped and leave no gap. Returns the y just below the last row. Use it instead of hand-placed x offsets so labels never overlap or leave holes.
function W.Flow(list, x0, y0, maxW, gap, rowH, minW, pad)
  gap, rowH, minW = gap or 6, rowH or 20, minW or 60
  local x, y = 0, y0
  for _, b in ipairs(list) do
    if b:IsShown() then
      local lb = b.place and b.text.SetText and b.text:GetText(); if type(lb) == "string" then b:SetWidth(400); b:SetLabel(lb) end
      local tw = (b.text and b.text.GetStringWidth and tonumber(b.text:GetStringWidth())) or 0
      if tw <= 0 then tw = #tostring(b.text and b.text.GetText and b.text:GetText() or "") * 6.5 end
      local w = math.min(maxW, math.max(minW, math.ceil(tw) + (pad or 20)))
      if x > 0 and x + w > maxW then x = 0; y = y - rowH - gap end
      b.flowW = w; b:SetWidth(w); b:ClearAllPoints(); b:SetPoint("TOPLEFT", x0 + x, y)
      x = x + w + gap
    end
  end
  return y - rowH
end
-- A button whose label has one of these words gets a small game icon before the text (buttons narrower than 64 keep text only)
local IK = "seen=Spyglass_02 fights=Ability_DualWield deaths=Bone_HumanSkull_01 died=Bone_HumanSkull_01 killed=Bone_HumanSkull_01 compare=INV_Scroll_03 rotation=Ability_Warrior_BattleShout defensives=Ability_Defend heals=Spell_Holy_FlashHeal upgrades=INV_Chest_Plate04 supplies=Food_15 flasks=INV_Potion_54 potions=INV_Potion_54 enchants=Trade_Engraving crafted=Trade_BlackSmithing craft=Trade_BlackSmithing craftable=Trade_BlackSmithing crafts=Trade_BlackSmithing deals=Coin_01 gold=Coin_02 sell=Coin_03 farm=Ability_DualWield gather=Trade_Herbalism ideas=Book_09 alts=Head_Human_01 path=Map_01 goals=INV_BannerPVP_02 ahead=Spyglass_02 quests=Note_01 materials=INV_Fabric_Wool_02 gear=INV_Chest_Chain_05 consumables=INV_Potion_54 consumable=INV_Potion_54 stats=INV_Scroll_03 economy=Coin_02 groups=INV_Misc_GroupLooking group=Head_Human_01 world=Map_01 overview=Map_01 levels=Spell_Holy_InnerFire progress=Spell_Holy_InnerFire loot=Bag_10 pvp=INV_BannerPVP_01 improve=Ability_Hunter_SniperShot fun=Gift_02 buffs=Spell_Holy_WordFortitude characters=Head_Human_01 bags=Bag_10 possible=Ability_Hunter_BeastTaming spotted=Spyglass_02 big=Spell_Fire_FlameBolt press=Ability_Warrior_BattleShout mana=Spell_Holy_MagicalSentry leveling=Spell_Holy_InnerFire solo=Spell_Holy_InnerFire damage=Spell_Fire_FlameBolt tank=Ability_Defend style=Gear_01 scan=Spyglass_02 rescan=Spyglass_02 invite=Head_Human_01 whole=Map_01 route=Map_01 undo=Spell_Nature_Reincarnation event=Spyglass_02 probe=Spyglass_02 hitch=PocketWatch_01 recorder=PocketWatch_01 idle=PocketWatch_01 onupdate=PocketWatch_01 window=Map_01 windows=Map_01 problem=Spyglass_02 check=Spyglass_02 login=Key_14 cost=Bag_10 troubleshoot=Gear_01 profiler=Gear_01 leak=Spyglass_02 copy=Note_01 export=Note_01 report=Note_05 save=Book_09 saved=Book_09 delete=Bone_HumanSkull_01 remove=Bone_HumanSkull_01 clear=Spell_Shadow_SacrificialShield undo=Spell_Nature_TimeStop reset=Spell_Nature_TimeStop restart=Spell_Nature_TimeStop start=Gear_01 send=Note_06 mail=Note_06 inbox=Note_06 collect=Bag_10 take=Bag_10 refresh=Spell_Nature_TimeStop reload=Spell_Nature_TimeStop open=Map_01 close=Spell_Shadow_SacrificialShield move=Map_01 layout=Map_01 arrange=Map_01 add=Gem_Pearl_03 import=Book_09 share=Note_06 tour=Map_01 back=Map_01 next=Map_01 keys=Key_14 bindings=Key_14 plan=Book_09 look=Gem_Pearl_03 theme=Gem_Pearl_03 general=Gear_01 settings=Gear_01 options=Gear_01 cards=Note_06 tooltips=Note_05 dev=Wrench_01 debug=Wrench_01 test=Spyglass_02 find=Spyglass_02 measure=Spyglass_02 read=Spyglass_02 memory=Gear_01 cpu=Gear_01 fps=Gear_01 fold=Map_01 lower=Gear_01 draw=Gem_Pearl_03 done=Spell_ChargePositive finished=Spell_ChargePositive complete=Spell_ChargePositive cancel=Spell_ChargeNegative all=Bag_10 full=Bag_10 lab=Spyglass_02 setup=Gear_01 run=Spell_ChargePositive stop=Spell_ChargeNegative select=Gem_Pearl_03 set=Gear_01 default=Gear_01 sort=Map_01 sections=Map_01 rows=Map_01 sets=Gear_01 char=Gem_Pearl_03 track=Spyglass_02 learn=Book_09 preview=Spyglass_02 key=Key_14 session=PocketWatch_01 party=Gem_Pearl_03 arrow=Map_01 use=Gear_01 area=Map_01 turn=Gear_01 return=Note_06 got=Spell_ChargePositive remind=PocketWatch_01 later=PocketWatch_01 asking=Spell_ChargeNegative now=Spell_ChargeNegative needs=Spyglass_02 retest=Spell_Nature_TimeStop todo=Note_05 new=Note_05 centre=Map_01 spot=Map_01 content=Book_09 blizzard=Gear_01 hidden=Spyglass_02 detect=Spyglass_02 down=Map_01 up=Map_01 used=Spell_ChargePositive item=Bag_10 count=Bag_10 buff=Gem_Pearl_03 anywhere=Map_01 where=Map_01 who=Gem_Pearl_03 comment=Note_01 box=Bag_10 picture=Gem_Pearl_03 history=Book_09 guide=Book_09 report=Note_05 load=Gear_01 list=Book_09 show=Spyglass_02 hide=Spell_ChargeNegative on=Spell_ChargePositive looks=Gem_Pearl_03 dock=Map_01 nameplates=Map_01 combat=Gear_01 text=Note_05 professions=Book_09 automation=Gear_01 features=Gear_01"
local ikMap
local function icoFor(label)
  if not ikMap then ikMap = {}; for w, p in IK:gmatch("(%a+)=(%S+)") do ikMap[w] = "Interface\\Icons\\" .. ((p:find("^Spell_") or p:find("^Ability_") or p:find("^Trade_") or p:find("^INV_")) and "" or "INV_Misc_") .. p end end
  for w in tostring(label):lower():gmatch("%a+") do if ikMap[w] then return ikMap[w] end end
end
-- W.FitButton(b, minW, pad): a button as wide as its label at its full font size (beta457: "Mo..." on the title bar in Prism). Out of combat only for secure buttons.
function W.FitButton(b, minW, pad)
  local t = b and b.text; if not t then return end
  t:SetWidth(0)
  if ns.Fonts and ns.Fonts.Skin then pcall(ns.Fonts.Skin, t) end
  local tw = tonumber(t:GetStringWidth()) or 0
  if tw <= 0 then tw = #tostring(t:GetText() or "") * 7 end
  local w = math.max(minW or 40, math.ceil(tw) + (pad or 16))
  if math.abs((tonumber(b:GetWidth()) or 0) - w) >= 1 then b:SetWidth(w) end
  if b.place then pcall(b.place, b) end      -- the label centred on the new width at once
  return w
end
function W.Button(parent, label, onClick, w, h)
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(w or 90, h or 20)
  b.edge = W.RTex(b, "BACKGROUND", nil, "btn", { plus = 1 }); b.edge:SetAllPoints()      -- 1 px outline: the fill sits 1 px inside it. Rounded in Prism (8 px, 7 px on small buttons)
  b.bg = W.RTex(b, "BORDER", nil, "btn"); b.bg:SetPoint("TOPLEFT", 1, -1); b.bg:SetPoint("BOTTOMRIGHT", -1, 1)
  b.text = text(b, "GameFontHighlightSmall", "text", "btn"); b.text:SetText(label or "")
  -- centre the label on whole pixels (a centred label on an odd-sized button lands between pixels and looks blurry)
  -- A label is centred on whole pixels (a centred label on an odd-sized button lands between pixels and looks blurry) and is never wider than its button:
  -- too long a label shrinks its font down to 8 pt, and past that it is cut with an ellipsis. This is the one rule for every button in Mentor.
  local f0 = b.text.am5f0 or { b.text:GetFont() }      -- the label's own font (before any Prism font)
  local face0, size00, flags00 = f0[1], f0[2], f0[3]
  local function place(s)
    local w, h = tonumber((s:GetWidth())) or 0, tonumber((s:GetHeight())) or 0
    local t = s.text
    t:SetWidth(0)                                   -- measure the whole label, not a clipped one
    -- from the label's own font to the one it should show (Prism font, then the font picked in Looks), and measured in that one. It used to be set back to the game's font here, so a relabelled button stood out.
    if face0 then t.am5u = nil; pcall(t.SetFont, t, face0, size00 or 12, flags00 or "") end
    if ns.Fonts and ns.Fonts.Skin then pcall(ns.Fonts.Skin, t) end
    local face, size0, flags0 = t:GetFont()
    if type(size0) == "number" and s.fontAdd then size0 = size0 + s.fontAdd end                                 -- a button may ask for a slightly bigger label (card buttons)
    if face and size0 and w > 12 then
      pcall(t.SetFont, t, face, size0, flags0 or "")
      local tw = tonumber(t:GetStringWidth()) or 0
      local sz = size0
      while tw > w - 8 and sz > 8 do sz = sz - 1; pcall(t.SetFont, t, face, sz, flags0 or ""); tw = tonumber(t:GetStringWidth()) or 0 end
    end
    if t.am5u then t.am5u[4], t.am5u[5] = t:GetFont() end      -- a shrunk label still knows its full size
    t:SetWordWrap(false); t:SetWidth(math.max(8, w - 4))
    local tw, th = math.min(tonumber(t:GetStringWidth()) or 0, w - 4), tonumber(t:GetStringHeight()) or 0
    local es = tonumber((s:GetEffectiveScale())) or 1; if es <= 0 then es = 1 end
    local ph = 768; if _G.GetPhysicalScreenSize then local _, h2 = _G.GetPhysicalScreenSize(); ph = tonumber(h2) or 768 end
    local k = es * ph / 768                                          -- real screen pixels per unit of this button
    local function px(v) return math.floor(v * k + .5) / k end       -- whole real screen pixels
    local L, T = tonumber((s:GetLeft())), tonumber((s:GetTop()))          -- where the button really sits on screen (it may itself be on a half pixel)
    local x, y = (w - tw) / 2, (h - th) / 2
    if L and T then x = px(L + x) - L; y = T - px(T - y) else x = px(x); y = px(y) end
    local tx = t:GetText(); local ic = w >= 64 and type(tx) == "string" and #tx > 2 and not s.noIcon and not tx:find("^%[[x ]%]") and tw + 30 <= w and icoFor(tx)      -- 5.0.751: 15 for the icon, and air at both ends
    if ic then x = x + 7 end
    if s.alignLeft then x = s.alignLeft end      -- a list row (Prism settings sections): the label starts after its chip
    t:SetJustifyH("LEFT"); t:SetWidth(math.max(math.ceil(tw) + 1, w - (ic and 24 or 8)))   -- room to spare: the game draws some fonts wider than it measures, so the label was cut to "..." (Bug repo..., Errors and log t...)
    t:ClearAllPoints(); t:SetPoint("TOPLEFT", s, "TOPLEFT", x, -y)
    if ic then if not s.ico then s.ico = s:CreateTexture(nil, "OVERLAY"); s.ico:SetSize(12, 12); s.ico:SetTexCoord(.08, .92, .08, .92) end s.ico:SetTexture(ic); s.ico:ClearAllPoints(); s.ico:SetPoint("RIGHT", t, "LEFT", -3, 0); s.ico:Show() elseif s.ico then s.ico:Hide() end
  end
  b.place = place; pcall(place, b)
  b:HookScript("OnSizeChanged", place); b:HookScript("OnShow", place)
  b:HookScript("OnShow", function(s) place(s); if not s.onScreen and not s.flat then s.onScreen = true; if s.paint then pcall(s.paint, s, s.hot) end end end)
  local function paint(s, hot)
    local r, g, bl
    local P = ns.Theme.Prism()
    if P then      -- Prism buttons (3B / 3C): flat rounded fills, no outline; selected = the accent at 20 % with accent text; primary = solid accent, dark text
      local h0 = tonumber((s:GetHeight())) or 20
      s.bg:SetKind(h0 <= 26 and "small" or "btn"); s.edge:SetKind(h0 <= 26 and "small" or "btn")
      if s.primary then r, g, bl = ns.Theme.C("accent"); if hot then r, g, bl = math.min(1, r + .06), math.min(1, g + .06), math.min(1, bl + .06) end
      elseif s.custom then r, g, bl = s.custom[1], s.custom[2], s.custom[3]; if hot then r, g, bl = math.min(1, r + .08), math.min(1, g + .08), math.min(1, bl + .08) end
      elseif s.sel then r, g, bl = ns.Theme.C("sel"); if hot then r, g, bl = math.min(1, r + .04), math.min(1, g + .04), math.min(1, bl + .04) end
      else r, g, bl = ns.Theme.C(hot and "btnHot" or "btn") end
      if s.down then r, g, bl = r * .85, g * .85, bl * .85 end
      local a = (s.flat and not hot and not s.sel) and 0 or 1
      s.bg:SetColorTexture(r, g, bl, a); s.edge:SetColorTexture(r, g, bl, 0)
      if s.primary then s.text:SetTextColor(ns.Theme.C("onAccent")) elseif s.sel and not s.custom then s.text:SetTextColor(ns.Theme.C("accent")) elseif s.flat and not hot then s.text:SetTextColor(ns.Theme.C("dim")) else s.text:SetTextColor(ns.Theme.C("text")) end
      if s.fgCol then s.text:SetTextColor(s.fgCol[1], s.fgCol[2], s.fgCol[3]) end      -- a row in its area's colour (Prism settings sections)
      return
    end
    if s.primary then r, g, bl = ns.Theme.C("accent"); if hot then r, g, bl = math.min(1, r + .1), math.min(1, g + .1), math.min(1, bl + .1) end
    elseif s.custom then r, g, bl = s.custom[1], s.custom[2], s.custom[3]; if hot then r, g, bl = math.min(1, r + .1), math.min(1, g + .1), math.min(1, bl + .1) end
    else r, g, bl = ns.Theme.C(hot and "btnHot" or (s.sel and "sel" or "btn")) end
    if s.down then r, g, bl = r * .78, g * .78, bl * .78 end
    local a = (s.flat and not hot) and 0 or 1; s.bg:SetColorTexture(r, g, bl, a)
    s.edge:SetColorTexture(ns.Theme.C(s.sel and not s.custom and "accent" or "btnHot")); s.edge:SetAlpha(a)
    if s.primary then s.text:SetTextColor(.1, .06, .08) elseif s.sel and not s.custom then s.text:SetTextColor(ns.Theme.C("accent")) else s.text:SetTextColor(ns.Theme.C("text")) end
  end
  -- 5.0.774: a button lights up under the mouse: a soft sheen from its top edge and a line of the accent colour along its foot.
  -- Made only when a button is first pointed at (or is a primary one), so the thousands of buttons nobody touches cost nothing.
  local paint0 = paint
  paint = function(s, hot)
    paint0(s, hot)
    local lit = hot or s.primary or (s.sel and not s.custom)      -- 5.0.779: a picked button (a tab, a choice) stays lit, with the accent line along its foot
    -- 5.0.828: a button that is on screen has a soft light from the top all the time (made when it is first shown, so a closed window costs nothing); a picked one glows in the accent colour
    local calm = not lit and s.onScreen and not s.flat
    if (lit or calm) and not s.sheen then
      s.sheen = s:CreateTexture(nil, "ARTWORK", nil, -1); s.sheen:SetPoint("TOPLEFT", 3, -2); s.sheen:SetPoint("TOPRIGHT", -3, -2)
      s.foot = s:CreateTexture(nil, "ARTWORK", nil, -1); s.foot:SetPoint("BOTTOMLEFT", 5, 1); s.foot:SetPoint("BOTTOMRIGHT", -5, 1); s.foot:SetHeight(1)
    end
    if s.sheen then
      local h0 = tonumber((s:GetHeight())) or 20
      if calm and h0 >= 14 then
        s.sheen:SetHeight(math.max(4, math.floor(h0 * .55))); W.Grad(s.sheen, "V", 1, 1, 1, 0, 1, 1, 1, s.custom and .14 or .085); s.sheen:Show(); s.foot:SetColorTexture(0, 0, 0, .28); s.foot:Show()
      elseif lit and h0 >= 14 then
        s.sheen:SetHeight(math.max(4, math.floor(h0 * .5))); W.Grad(s.sheen, "V", 1, 1, 1, 0, 1, 1, 1, s.down and .04 or (hot and .13 or (s.sel and not s.custom and not s.primary) and .06 or .08)); s.sheen:Show()
        local ar, ag, ab = ns.Theme.C("accent")
        if s.sel and not s.custom and not s.primary then s.sheen:SetHeight(h0 - 4); W.Grad(s.sheen, "V", ar, ag, ab, .30, ar, ag, ab, .04) end
        s.foot:SetColorTexture(ar, ag, ab, s.primary and 0 or (s.sel and not s.custom) and 1 or .85); s.foot:Show()
      else s.sheen:Hide(); s.foot:Hide() end
    end
  end
  b.paint = paint
  ns.Theme.Watch(b, function(s) paint(s, s.hot); pcall(place, s) end)      -- a theme switch can change the label's font: centre it again
  -- 5.0.383: every button has a tooltip. This one comes from its label and is shown first; a button with its own tooltip (W.Tip or a hook) sets the owner again and replaces it.
  local function fallbackTip(s)
    if s.noFallbackTip or not _G.GameTooltip then return end
    local lab = s.text and s.text:GetText()
    if type(lab) ~= "string" or lab == "" then return end
    lab = lab:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("^%[[x ]%]%s*", ""):gsub("^%s+", ""):gsub("%s+$", "")
    if lab == "" then return end
    local title, line = lab, "Click to " .. lab:lower() .. "."
    if lab == "x" or lab == "X" then title, line = "Close", "Close this window." elseif lab == "-" or lab == "+" then title, line = (lab == "+" and "Bigger" or "Smaller"), "Click to change it." end
    if s.sel ~= nil or (s.GetChecked and false) then line = "Click to show " .. lab:lower() .. "." end
    if s.tipLine then line = s.tipLine end      -- a card button that says what it does
    GameTooltip:SetOwner(s, "ANCHOR_RIGHT"); GameTooltip:SetText(title); GameTooltip:AddLine(line, 1, 1, 1, true)
    if W.Skin then pcall(W.Skin, GameTooltip) end
    GameTooltip:Show()
  end
  b:SetScript("OnEnter", function(s) s.hot = true; paint(s, true); fallbackTip(s) end)
  b:SetScript("OnLeave", function(s) s.hot = nil; s.down = nil; paint(s, false); if _G.GameTooltip and GameTooltip:GetOwner() == s then GameTooltip:Hide() end end)
  b:HookScript("OnMouseDown", function(s) s.down = true; paint(s, s.hot) end); b:HookScript("OnMouseUp", function(s) s.down = nil; paint(s, s.hot) end)
  b:SetScript("OnClick", function(s) if onClick then onClick(s) end end)
  function b:SetLabel(t) self.text:SetText(t); self.place(self) end
  b.SetText = b.SetLabel                                          -- a button has no native label of its own here: SetText means SetLabel
  function b:SetColor(c) self.custom = c; paint(self, self.hot) end     -- a fixed colour (for example Works / Broken); nil goes back to the theme
  function b:SetSelected(on) self.sel = on and true or nil; paint(self, self.hot) end
  return b
end

-- 5.0.828 the one look for rows in Mentor's own lists. W.Dress(row, { i, head, rgb, edge, glow, meter }):
-- head: a band in the colour (or the accent) that fades to the right, with a bar and a rule. A row: every second one a soft stripe; edge: a coloured bar at the left;
-- glow: a wash in that colour (the row that matters now); meter: 0-1, a soft bar behind the text, as long as its share. Rows with the mouse on light up in the accent colour.
function W.Dress(r, o)
  local d = r.am5dr
  if not d then
    d = {}; r.am5dr = d
    d.wash = r:CreateTexture(nil, "BACKGROUND", nil, 1); d.wash:SetPoint("TOPLEFT", 0, -1); d.wash:SetPoint("BOTTOMRIGHT", 0, 1)
    d.bar = r:CreateTexture(nil, "ARTWORK", nil, 1); d.bar:SetWidth(3); d.bar:SetPoint("TOPLEFT", 0, -1); d.bar:SetPoint("BOTTOMLEFT", 0, 1)
    d.rule = r:CreateTexture(nil, "BORDER"); d.rule:SetHeight(1); d.rule:SetPoint("BOTTOMLEFT", 2, 0); d.rule:SetPoint("BOTTOMRIGHT", -2, 0)
    d.met = r:CreateTexture(nil, "BACKGROUND", nil, 2); d.met:SetPoint("TOPLEFT", 0, -1); d.met:SetPoint("BOTTOMLEFT", 0, 1)
    d.hl = r:CreateTexture(nil, "BACKGROUND", nil, 3); d.hl:SetPoint("TOPLEFT", 0, -1); d.hl:SetPoint("BOTTOMRIGHT", 0, 1); d.hl:Hide()
    if r.HookScript then
      r:HookScript("OnEnter", function() if not d.head then local x, y, z = ns.Theme.C("accent"); W.Grad(d.hl, "H", x, y, z, .24, x, y, z, .02); d.hl:Show() end end)
      r:HookScript("OnLeave", function() d.hl:Hide() end)
    end
  end
  local c = o.rgb or { ns.Theme.C("accent") }
  d.head = o.head and true or nil; d.rule:SetShown(d.head ~= nil); d.bar:SetShown(o.head or o.edge ~= nil); d.met:Hide()
  if o.head then
    W.Grad(d.wash, "H", c[1], c[2], c[3], .28, c[1], c[2], c[3], 0); d.wash:Show(); W.Grad(d.rule, "H", c[1], c[2], c[3], .7, c[1], c[2], c[3], 0); d.bar:SetColorTexture(c[1], c[2], c[3], 1)
  else
    if o.glow then local g = o.glow; W.Grad(d.wash, "H", g[1], g[2], g[3], .34, g[1], g[2], g[3], .03); d.wash:Show()
    elseif (o.i or 0) % 2 == 0 then W.Grad(d.wash, "H", 1, 1, 1, .06, 1, 1, 1, .012); d.wash:Show() else d.wash:Hide() end
    if o.edge then d.bar:SetColorTexture(o.edge[1], o.edge[2], o.edge[3], 1) end
    if o.meter then
      local m = o.edge or c; d.met:SetWidth(math.max(2, (tonumber(r:GetWidth()) or 300) * math.max(0, math.min(1, o.meter)))); W.Grad(d.met, "H", m[1], m[2], m[3], .05, m[1], m[2], m[3], .30); d.met:Show()
    end
  end
end
-- small squares for ranks: n of max filled in the colour. Drawn from the right edge x of the row
function W.Pips(r, x, n, max, c)
  local p = r.am5pips; if not p then p = {}; r.am5pips = p end
  for i = 1, math.max(#p, max) do
    local t = p[i]; if not t and i <= max then t = { b = r:CreateTexture(nil, "ARTWORK", nil, 1), f = r:CreateTexture(nil, "ARTWORK", nil, 2) }; p[i] = t; t.b:SetSize(9, 9); t.f:SetSize(7, 7); t.f:SetPoint("CENTER", t.b) end
    if t then
      if i <= max then
        t.b:ClearAllPoints(); t.b:SetPoint("LEFT", r, "LEFT", x + (i - 1) * 11, 0); t.b:SetColorTexture(c[1] * .6, c[2] * .6, c[3] * .6, .9); t.b:Show()
        if i <= n then t.f:SetColorTexture(c[1], c[2], c[3], 1) else t.f:SetColorTexture(.06, .065, .09, 1) end t.f:Show()
      else t.b:Hide(); t.f:Hide() end
    end
  end
end
-- the banner of a window of Mentor's own (100 px kept free at win.headTop): see PL.Hero
function W.Banner(win, spec)
  if not (win and win.body and type(spec) == "table") then return end
  if not ns.PageList and ns.Load then pcall(ns.Load, "ui") end
  local PLs = ns.PageList; if not (PLs and PLs.Hero) then return end
  local hh = win.lwHero; if not hh then hh = CreateFrame("Frame", nil, win.body); win.lwHero = hh
    win:HookScript("OnSizeChanged", function(s2) if s2.lwSpec and not s2.lwBusy then s2.lwBusy = true; pcall(W.Banner, s2, s2.lwSpec); s2.lwBusy = nil end end) end      -- a window that fits itself to its lines takes its banner along
  win.lwSpec = spec
  local w = math.max(300, (tonumber(win:GetWidth()) or 500) - 24)
  hh:ClearAllPoints(); hh:SetPoint("TOPLEFT", 4, -(win.headTop or 0) - 2); hh:SetSize(w, 94); hh:Show()
  pcall(PLs.Hero, hh, spec, w, spec.tint)
end
W.ClassIcon = function(c) return type(c) == "string" and #c > 2 and ("Interface\\Icons\\ClassIcon_" .. c:sub(1, 1):upper() .. c:sub(2):lower()) or nil end
W.ClassRGB = function(c) local k = type(c) == "string" and _G.RAID_CLASS_COLORS and _G.RAID_CLASS_COLORS[c:upper()]; return k and { k.r or 1, k.g or 1, k.b or 1 } or nil end
W.IcoFor = icoFor

-- windows must not overlap: a window with no saved position opens in the first free spot (scan from the top left); a moved window keeps its place
W.all = W.all or {}
-- reading windows that open as a tab of the main window (each can be pulled out into its own window)
W.tabKeys = { classguide = true, guides = true, lessonlist = true, reminders = true }
local function box(fr)
  local l, b, w, h = fr:GetLeft(), fr:GetBottom(), fr:GetWidth(), fr:GetHeight()
  if type(l) ~= "number" or type(b) ~= "number" or type(w) ~= "number" or type(h) ~= "number" then return nil end
  local sc = fr:GetScale(); if type(sc) ~= "number" then sc = 1 end
  return l * sc, b * sc, w * sc, h * sc
end
local function overlaps(f, others)
  local l, b, w, h = box(f); if not l then return false end
  for _, r in ipairs(others) do
    if l < r[1] + r[3] and l + w > r[1] and b < r[2] + r[4] and b + h > r[2] then return true end
  end
  return false
end
local function shownBoxes(f)
  local others = {}
  for _, o in ipairs(W.all) do if o ~= f and o:IsShown() then local l, b, ow, oh = box(o); if l then others[#others + 1] = { l, b, ow, oh } end end end
  return others
end
function W.PlaceFree(f)
  local sw, sh = UIParent:GetWidth(), UIParent:GetHeight()
  local w, h = f:GetWidth(), f:GetHeight()
  if type(sw) ~= "number" or type(sh) ~= "number" or type(w) ~= "number" or type(h) ~= "number" then return end
  local sc = f:GetScale(); if type(sc) ~= "number" then sc = 1 end
  w, h = w * sc, h * sc
  local others = shownBoxes(f)
  if #others == 0 then return end
  local function free(x, y)       -- x = left, y = top (UIParent units)
    if x < 0 or y > sh or x + w > sw or y - h < 0 then return false end
    for _, r in ipairs(others) do
      if x < r[1] + r[3] and x + w > r[1] and y > r[2] and y - h < r[2] + r[4] then return false end
    end
    return true
  end
  local function put(x, y) f:ClearAllPoints(); f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x / sc, y / sc) end
  -- 1) next to an open window (right, then left, then below, then above), 2) any free spot on a grid
  for _, r in ipairs(others) do
    local top = r[2] + r[4]
    local c = { { r[1] + r[3] + 8, top }, { r[1] - w - 8, top }, { r[1], r[2] - 8 }, { r[1], top + h + 8 } }
    for _, p in ipairs(c) do if free(p[1], p[2]) then put(p[1], p[2]); return end end
  end
  for y = sh - 20, h, -20 do
    for x = 0, sw - w, 20 do if free(x, y) then put(x, y); return end end
  end
  -- 3) no room anywhere: the spot beside an open window, kept on the screen, that covers the least
  local bx, by, bc
  for _, r in ipairs(others) do
    local top = r[2] + r[4]
    for _, p in ipairs({ { r[1] + r[3] + 8, top }, { r[1] - w - 8, top }, { r[1], r[2] - 8 }, { r[1], top + h + 8 } }) do
      local x, y = math.max(0, math.min(p[1], sw - w)), math.min(sh, math.max(p[2], h)); local cov = 0
      for _, q in ipairs(others) do cov = cov + math.max(0, math.min(x + w, q[1] + q[3]) - math.max(x, q[1])) * math.max(0, math.min(y, q[2] + q[4]) - math.max(y - h, q[2])) end
      if not bc or cov < bc then bx, by, bc = x, y, cov end
    end
  end
  if bx then put(bx, by) end
end
function W.Covers(f, o)      -- does window f lie over window o?
  if not (o and o:IsShown()) then return false end
  local l, b, w, h = box(o); return l and overlaps(f, { { l, b, w, h } }) or false
end
-- after a drag: if the window lands on another, slide it to the nearest free edge beside that window
function W.Resolve(f)
  local o = shownBoxes(f); if #o == 0 or not overlaps(f, o) then return false end
  local l, b, w, h = box(f)
  local sw, sh = UIParent:GetWidth(), UIParent:GetHeight()
  if type(sw) ~= "number" or type(sh) ~= "number" then return false end
  local best, bd
  local function try(x, y)       -- x = left, y = bottom
    if x < 0 or y < 0 or x + w > sw or y + h > sh then return end
    for _, r in ipairs(o) do if x < r[1] + r[3] and x + w > r[1] and y < r[2] + r[4] and y + h > r[2] then return end end
    local d = (x - l) ^ 2 + (y - b) ^ 2
    if not bd or d < bd then best, bd = { x, y }, d end
  end
  for _, r in ipairs(o) do
    try(r[1] - w, b); try(r[1] + r[3], b); try(l, r[2] - h); try(l, r[2] + r[4])
  end
  local sc = f:GetScale(); if type(sc) ~= "number" then sc = 1 end
  if best then f:ClearAllPoints(); f:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", best[1] / sc, best[2] / sc) else W.PlaceFree(f) end
  return true
end

-- relay every open window that overlaps another (the saved position stays, it only changes until you drag it)
function W.Tidy()
  for _, f in ipairs(W.all) do if f:IsShown() then local o = shownBoxes(f); if #o > 0 and overlaps(f, o) then W.PlaceFree(f) end end end
end

-- snap a dragged frame's top-left to the layout grid (W.snap = grid size in screen units; nil = off)
function W.Snap(f)
  local g = W.snap; if not g then return end
  local l, t, sc = f:GetLeft(), f:GetTop(), f:GetScale()
  if type(l) ~= "number" or type(t) ~= "number" then return end
  sc = type(sc) == "number" and sc or 1
  l, t = l * sc, t * sc
  l, t = math.floor(l / g + .5) * g, math.floor(t / g + .5) * g
  f:ClearAllPoints(); f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", l / sc, t / sc)
end

-- Put a window that hangs from the screen (not from another window) on whole real screen pixels, so its text and icons are crisp
-- (a card placed at a fractional offset blurs everything in it), then centre its buttons' labels again.
function W.PixelSnap(f)
  if not f or not f.GetPoint then return end
  local ok = pcall(function()
    -- one unit of the window = a whole number of real screen pixels, so every offset inside it lands on a pixel (a fractional scale blurs text and icons)
    local ph0 = 768; if _G.GetPhysicalScreenSize then local _, h3 = _G.GetPhysicalScreenSize(); ph0 = tonumber(h3) or 768 end
    local base = (tonumber((UIParent:GetEffectiveScale())) or 1) * ph0 / 768
    local sc0 = tonumber((f:GetScale())) or 1
    if base > 0 and sc0 > 0 then
      local n = math.max(1, math.floor(base * sc0 + .5)); local ns0 = n / base
      if math.abs(ns0 - sc0) > .002 and math.abs(ns0 - sc0) / sc0 <= .12 and not f.dragging then
        local l0, t0 = tonumber((f:GetLeft())), tonumber((f:GetTop()))
        local _, rel0 = f:GetPoint()
        f:SetScale(ns0)
        if l0 and t0 and (rel0 == UIParent or rel0 == nil) then f:ClearAllPoints(); f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", l0 * sc0 / ns0, t0 * sc0 / ns0) end      -- a card hanging in a stack keeps its anchor to the card above
      end
    end
    local p, rel = f:GetPoint()
    if p and (rel == UIParent or rel == nil) then
      local l, t = tonumber((f:GetLeft())), tonumber((f:GetTop()))
      local es = tonumber((f:GetEffectiveScale())) or 1; if es <= 0 then es = 1 end
      local ph = 768; if _G.GetPhysicalScreenSize then local _, h2 = _G.GetPhysicalScreenSize(); ph = tonumber(h2) or 768 end
      local k = es * ph / 768
      if l and t and k > 0 then
        l, t = math.floor(l * k + .5) / k, math.floor(t * k + .5) / k
        f:ClearAllPoints(); f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", l, t)
      end
    end
  end)
  local function again(x)
    if x.place and x.text then pcall(x.place, x) end
    if x.GetChildren then for _, c in ipairs({ x:GetChildren() }) do again(c) end end
  end
  pcall(again, f)
  return ok
end

-- wipe a window's saved settings IN PLACE (the window keeps its reference to the table)
function W.ResetConfig(key)
  local c = cfg(key); for k in pairs(c) do c[k] = nil end
end
-- Esc closes a window unless its options say it should not (cfg.noesc; true/false = chosen, nil = the window's own default: o.noesc). Adds or takes the window out of the game's close-on-Esc list.
function W.EscSync(f)
  local nm = f and f.GetName and f:GetName(); if not nm then return end
  local c = cfg(f.key); local no = c.noesc; if no == nil then no = f.am5noesc and true or false end
  local at; for i, n in ipairs(UISpecialFrames) do if n == nm then at = i; break end end
  if no and at then table.remove(UISpecialFrames, at) elseif not no and not at then tinsert(UISpecialFrames, nm) end
end
function W.EscClosed(f) local c = cfg(f.key); local no = c.noesc; if no == nil then no = f.am5noesc and true or false end return not no end

-- resize = "both" (5.0.669): the corner pulls the width too, smaller as well as bigger (down to minW x minH); saved as extraW and extraH.
-- W.New{ key, title, w, h } -> frame f with f.body (the content area under the title) and f.head
-- the taller-window corner (resize = true): drag up or down for more rows, double-click for normal height; saved as extraH. Runs only while dragging.
function W.Grip(f, c, both)
    local g = CreateFrame("Button", nil, f); g:SetSize(12, 12); g:SetPoint("BOTTOMRIGHT", 0, 0); g:SetFrameLevel((tonumber(f:GetFrameLevel()) or 1) + 40)
    g.t = g:CreateTexture(nil, "OVERLAY"); g.t:SetAllPoints(); g.t:SetTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up"); g.t:SetVertexColor(.8, .8, .85)
    local function maxExtra() local ph = tonumber(UIParent:GetHeight()) or 768; local k = tonumber(f:GetScale()) or 1; return math.max(0, ph * .94 / k - f.fullH - 30) end
    local function maxWide() local pw = tonumber(UIParent:GetWidth()) or 1024; local k = tonumber(f:GetScale()) or 1; return math.max(0, pw * .94 / k - both.w) end
    g:SetScript("OnEnter", function(s) if GameTooltip then GameTooltip:SetOwner(s, "ANCHOR_LEFT"); GameTooltip:SetText(both and "Resize" or "Taller window"); GameTooltip:AddLine(both and "Drag to change the width and height. Double-click: normal size." or "Drag up or down to show more at once. Double-click: normal height.", .8, .85, .95, true); GameTooltip:Show() end end)
    g:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    g:SetScript("OnMouseDown", function(s, btn)
      if btn ~= "LeftButton" then return end
      local now = _G.GetTime and GetTime() or 0
      if s.lastDown and now - s.lastDown < .4 then c.extraH, c.extraW = nil, nil; f:Apply(); if f.OnResize then f.OnResize(f) end return end
      s.lastDown = now
      if both then      -- held by its top left corner, so the corner you pull stays under the mouse
        local l, t = tonumber(f:GetLeft()), tonumber(f:GetTop())
        if l and t then c.point, c.rel, c.x, c.y = "TOPLEFT", "BOTTOMLEFT", l, t; f:Apply() end
      end
      local cx, cy = GetCursorPosition(); s.x0, s.w0 = cx, c.extraW or 0; s.y0, s.e0 = cy, c.extraH or 0; s.acc = 0; f.gripping = true
      s:SetScript("OnUpdate", function(self, el)
        self.acc = self.acc + (tonumber(el) or 0); if self.acc < .03 then return end; self.acc = 0
        local x, y = GetCursorPosition(); local k = (tonumber(f:GetEffectiveScale()) or 1); if k <= 0 then k = 1 end
        local e = math.max(both and both.minH - f.fullH or 0, math.min(maxExtra(), self.e0 + (self.y0 - y) / k)); e = math.floor(e / 4 + .5) * 4
        local w = both and math.floor(math.max(both.minW - both.w, math.min(maxWide(), self.w0 + (x - self.x0) / k)) / 4 + .5) * 4 or 0
        if e ~= (c.extraH or 0) or w ~= (c.extraW or 0) then c.extraH = e ~= 0 and e or nil; c.extraW = w ~= 0 and w or nil; f:Apply(); if f.OnResize then f.OnResize(f) end end
      end)
    end)
    g:SetScript("OnMouseUp", function(s) s:SetScript("OnUpdate", nil); f.gripping = nil end)
    g:SetScript("OnHide", function(s) s:SetScript("OnUpdate", nil); f.gripping = nil end)
    f.grip = g
end
-- ---------- 5.0.298: text options on every window: a font and a size for the title, for the content, and for any text group a window names (f.textGroups) ----------
local TFONTS = { { nil, "Default" }, { "body", "Nunito Sans" }, { "bold", "Nunito Bold" }, { "head", "Outfit" }, { "headBold", "Outfit Bold" }, { "Fonts\\FRIZQT__.TTF", "Friz Quadrata" }, { "Fonts\\ARIALN.TTF", "Arial Narrow" }, { "Fonts\\MORPHEUS.TTF", "Morpheus" }, { "Fonts\\SKURRI.TTF", "Skurri" } }
W.TextFonts = TFONTS
function W.TextGroups(f)
  local g = { { key = "title", label = "Title" }, { key = "content", label = "Text" } }
  for _, x in ipairs(f.textGroups or {}) do if #g < 4 then g[#g + 1] = x end end
  return g
end
local function fsList(f, g)
  if g.key == "title" then return { f.title } end
  if g.get then local t = g.get() or {}; for _, fs in ipairs(t) do fs.am5grp = g.key end return t end
  local out, n = {}, 0
  local function walk(fr, d)
    if n > 400 or d > 7 then return end
    for _, r in ipairs({ fr:GetRegions() }) do
      if r.GetObjectType and r:GetObjectType() == "FontString" and r ~= f.title and not r.am5grp then out[#out + 1] = r; n = n + 1 end
    end
    for _, ch in ipairs({ fr:GetChildren() }) do walk(ch, d + 1) end
  end
  if f.body then walk(f.body, 0) end
  return out
end
function W.ApplyText(f)
  local c = cfg(f.key)
  local any = false
  for _, g in ipairs(W.TextGroups(f)) do if c["tx_" .. g.key .. "_f"] or c["tx_" .. g.key .. "_s"] then any = true end end
  if not (any or f.am5textOn) then return end
  local F = ns.Fonts
  for _, g in ipairs(W.TextGroups(f)) do if g.get then pcall(fsList, f, g) end end      -- tag the named groups first, so "Text" leaves them alone
  local touched = false
  for _, g in ipairs(W.TextGroups(f)) do
    local key, scale = c["tx_" .. g.key .. "_f"], tonumber(c["tx_" .. g.key .. "_s"]) or 1
    local ok, list = pcall(fsList, f, g)
    if ok then for _, fs in ipairs(list) do
      local p, sz, fl = fs:GetFont()
      if p then
        local a = fs.am5app
        if not (a and a.p == p and math.abs((a.s or 0) - sz) < .01) then fs.am5base = { p = p, s = sz, fl = fl or "" } end
        local b = fs.am5base
        if b then
          if key or scale ~= 1 then
            local size = math.max(6, math.floor(b.s * scale * 2 + .5) / 2)
            if F and F.Set then F.Set(fs, key or b.p, size, b.fl) else pcall(fs.SetFont, fs, b.p, size, b.fl) end
            local p2, s2 = fs:GetFont(); fs.am5app = { p = p2, s = s2 }; touched = true
          elseif a then pcall(fs.SetFont, fs, b.p, b.s, b.fl); fs.am5app = nil end
        end
      end
    end end
  end
  f.am5textOn = touched
end

function W.New(o)
  local c = cfg(o.key)
  if o.freshH then c.extraH = nil end   -- 5.0.191: a window pulled taller lasts for the session only, so it never loads at full screen height
  local f = CreateFrame("Frame", "AM5Win_" .. o.key, UIParent)
  f.key, f.fullH = o.key, o.h or 400
  f:SetSize(o.w or 480, f.fullH); f:SetFrameStrata(W.forceTop or "HIGH"); f:SetClampedToScreen(true)
  f:SetMovable(true); f:EnableMouse(true)
  -- the window's outline, body and title bar are rounded shapes: square in the other themes, the mock-up's 10 px corners in Prism
  f.edge = fill(f, "BACKGROUND", "line", nil, "window", { plus = 1 }); f.edge:SetPoint("TOPLEFT", -1, 1); f.edge:SetPoint("BOTTOMRIGHT", 1, -1); if f.edge.SetDrawLayer then f.edge:SetDrawLayer("BACKGROUND", -8) end   -- the outline sits under the body (same layer, so it was drawn over it)
  f.bg = fill(f, "BACKGROUND", "bg", nil, "window"); f.bg:SetAllPoints()
  f.head = CreateFrame("Frame", nil, f); f.head:SetPoint("TOPLEFT"); f.head:SetPoint("TOPRIGHT"); f.head:SetHeight(W.HeadH())
  f.headBg = fill(f.head, "BACKGROUND", "head", nil, "window", { corners = { TOPLEFT = true, TOPRIGHT = true } }); f.headBg:SetAllPoints()
  f.headLn = fill(f.head, "BORDER", "accent"); f.headLn:SetPoint("BOTTOMLEFT"); f.headLn:SetPoint("BOTTOMRIGHT"); f.headLn:SetHeight(2); f.headLn:SetAlpha(.6)   -- a thicker accent underline
  ns.Theme.Watch(f.edge, function(t) local e = ns.Theme.Style() == "edge"; t:SetColorTexture(ns.Theme.C(e and "accent" or "line")) end)
  ns.Theme.Watch(f.head, function() W.Deco(f) end)
  ns.Theme.Watch(f.headLn, function(t) local r, g, b = ns.Theme.C("accent"); t:SetColorTexture(r, g, b, 1); t:SetAlpha(ns.Theme.Prism() and 0 or .6) end)   -- Prism title bars have no underline (3A)
  f.title = text(f.head, "GameFontNormal", "text", "title"); f.title:SetPoint("LEFT", ns.Theme.Prism() and 10 or 8, 0); f.title:SetText(o.title or o.key)
  f.head:EnableMouse(true); f.head:RegisterForDrag("LeftButton")
  -- a window that holds secure buttons (Fishing panel) is protected: the game refuses to start or stop its move in combat and logs "blocked", so that waits until combat ends
  local function guarded() return _G.InCombatLockdown and _G.InCombatLockdown() and f.IsProtected and f:IsProtected() end
  -- 5.0.753: the game also refuses to close such a window in a fight, even one that is closed already. It closes when the fight ends.
  local rawHide = f.Hide
  f.Hide = function(self)
    if not guarded() then f.hideWait = nil; return rawHide(self) end
    if not f:IsShown() or f.hideWait then return end
    f.hideWait = true
    local id = "hidewait" .. tostring(o.key)
    ns.Ev.On("PLAYER_REGEN_ENABLED", id, function() ns.Ev.Off("PLAYER_REGEN_ENABLED", id); if f.hideWait then f.hideWait = nil; pcall(rawHide, f) end end)
  end
  local dragStop
  -- the window follows the cursor itself (not the game's StartMoving, which stuck on one axis for some windows). It also ends the drag as soon as the
  -- mouse button is up, so a missed drag-stop can never leave the window "dragging" and deaf to refreshes.
  local function dragWatch()
    f.dragWatch = (f.dragWatch or 0) + 1; local id = f.dragWatch
    local wf = f.dragFrame; if not wf then wf = CreateFrame("Frame", nil, f); f.dragFrame = wf end      -- its own little frame, so no window's own OnUpdate is touched
    local us = tonumber(UIParent:GetEffectiveScale()) or 1; if us <= 0 then us = 1 end
    local fs = tonumber(f:GetEffectiveScale()) or us; if fs <= 0 then fs = us end
    local l0, t0 = tonumber(f:GetLeft()), tonumber(f:GetTop())
    if not (l0 and t0) then f.dragging = nil; return end
    local lu, tu = l0 * fs / us, t0 * fs / us                  -- the window's top-left corner in UIParent units
    local cx0, cy0 = GetCursorPosition()
    wf:SetScript("OnUpdate", function(self)
      if not f.dragging or f.dragWatch ~= id then self:SetScript("OnUpdate", nil); return end
      if _G.IsMouseButtonDown and not _G.IsMouseButtonDown("LeftButton") then self:SetScript("OnUpdate", nil); dragStop(); return end
      local cx, cy = GetCursorPosition()
      local sw, sh = tonumber(UIParent:GetWidth()) or 1024, tonumber(UIParent:GetHeight()) or 768
      local wu, hu = (tonumber(f:GetWidth()) or 100) * fs / us, (tonumber(f:GetHeight()) or 100) * fs / us
      local x = lu + (cx - cx0) / us; local y = tu + (cy - cy0) / us
      x = math.max(0, math.min(x, math.max(0, sw - wu))); y = math.max(math.min(hu, sh), math.min(y, sh))
      f:ClearAllPoints(); f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x * us / fs, y * us / fs)
    end)
  end
  local function dragStart() if not c.locked and not guarded() then f.dragging = true; dragWatch() end end
  local function finishStop()
    f.dragging = nil; f.am5free = nil; f:StopMovingOrSizing(); W.Snap(f)
    local p, _, rp, x, y = f:GetPoint(); c.point, c.rel, c.x, c.y = p, rp, x, y
  end
  function dragStop()
    if f.dragFrame then f.dragFrame:SetScript("OnUpdate", nil) end
    if guarded() then
      if not f.stopWait then f.stopWait = true; ns.Ev.On("PLAYER_REGEN_ENABLED", "dragstop" .. tostring(f:GetName() or o.key), function() if f.stopWait then f.stopWait = nil; if f.dragging then pcall(finishStop) end end end) end
      return
    end
    finishStop()
  end
  f.head:SetScript("OnDragStart", dragStart); f.head:SetScript("OnDragStop", dragStop)
  f:RegisterForDrag("LeftButton")                      -- with the title bar hidden, the window is moved by its body and its options open with a right-click
  f:SetScript("OnDragStart", function() if c.notitle then dragStart() end end); f:SetScript("OnDragStop", function() if f.dragging then dragStop() end end)
  f:HookScript("OnMouseUp", function(s, btn) if btn == "RightButton" and c.notitle then W.Options(s) end end)
  f.close = W.Button(f.head, "x", function() f:Hide(); if f.hideWait and ns.Say then ns.Say("The game keeps this window open in a fight. It closes when the fight ends.") end end, 22, 18); f.close:SetPoint("RIGHT", -4, 0); f.close.flat = true
  f.opt = W.Button(f.head, "", function() W.Options(f) end, 26, 18); f.opt:SetPoint("RIGHT", f.close, "LEFT", -4, 0); f.opt.flat = true
  f.opt.cog = f.opt:CreateTexture(nil, "OVERLAY"); f.opt.cog:SetSize(14, 14); f.opt.cog:SetPoint("CENTER"); f.opt.cog:SetTexture("Interface\\Buttons\\UI-OptionsButton"); f.opt.cog:SetVertexColor(.75, .77, .85)      -- the same cog as the dock
  f.opt:HookScript("OnEnter", function(s) s.cog:SetVertexColor(1, 1, 1) end); f.opt:HookScript("OnLeave", function(s) s.cog:SetVertexColor(.75, .77, .85) end)
  W.Tip(f.opt, "Options", "Size, opacity, title bar, lock and reset for this window. Right-click the window for the same.", "ANCHOR_BOTTOM")
  f.close.text.am5role = "value"
  -- 5.0.430: Dev/Debug only: a "what is wrong / improvement" button on every window; its box lives in the Tools add-on
  f.fb = W.Button(f.head, "?", function() if ns.Load and ns.Load("tools") and ns.Feedback then ns.Feedback.Open(f, o.key, o.title) end end, 20, 18); f.fb.flat = true; f.fb:Hide()
  W.Tip(f.fb, "What is wrong", "Opens a note box for this window: log a note or take a screenshot.", "ANCHOR_BOTTOM")
  local function fbPlace()   -- 5.0.551: the title buttons sit in one row, right to left: close, cogwheel, [Move], stack button, card button, fold button, then the Dev/Debug note button; none on top of another
    local prev = rawget(f, "move") or f.opt
    for _, k in ipairs({ "stkb", "hbtn", "stkc", "autoBtn", "plainBtn" }) do
      local b = rawget(f, k)
      if b and b:IsShown() then
        if b.am5Prev ~= prev then b:ClearAllPoints(); b:SetPoint("RIGHT", prev, "LEFT", -4, 0); b.am5Prev = prev end
        prev = b
      end
    end
    if not (ns.DebugUI and ns.DebugUI()) then f.fb:Hide(); return true end
    if f.fb.am5At ~= prev then f.fb:ClearAllPoints(); f.fb:SetPoint("RIGHT", prev, "LEFT", -4, 0); f.fb.am5At = prev end
    f.fb:Show(); return true
  end
  f.PlaceFb = function() f.fb.am5At = nil; pcall(fbPlace) end
  function f.HeadLeft()      -- the leftmost button in the title bar: text of a window's own goes to the left of it
    if f.fb:IsShown() then return f.fb end
    for _, k in ipairs({ "plainBtn", "autoBtn", "stkc", "hbtn", "stkb" }) do local b = rawget(f, k); if b and b:IsShown() then return b end end
    return rawget(f, "move") or f.opt
  end
  -- guarded, and tried once more a moment later: the first open of a window (the mailbox opens one from a game event) raised "attempt to call a nil value" here
  f:HookScript("OnShow", function() if not pcall(fbPlace) and ns.Sched and ns.Sched.After then ns.Sched.After(0.2, function() f.fb.am5At = nil; pcall(fbPlace) end) end end)
  if o.key == "shell" then   -- the Move button is on the main window only; every other window is moved by its title
    f.move = W.Button(f.head, "Move", function() if ns.Layout then ns.Layout.Move(true) end end, 40, 18); f.move:SetPoint("RIGHT", f.opt, "LEFT", -4, 0); f.move.flat = true
    f.move:HookScript("OnEnter", function(s) if GameTooltip then GameTooltip:SetOwner(s, "ANCHOR_BOTTOM"); GameTooltip:SetText("Move windows"); GameTooltip:AddLine("Shows every window on a grid so you can move them, snap them, and turn them on or off. Also /am5 layout.", 1, 1, 1, true); GameTooltip:Show() end end)
    f.move:HookScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
  end
  -- with the title bar off the cogwheel would be gone: a small one stays in the corner (a right-click on the window opens the same options, and Settings > Windows has them too)
  f.cog2 = CreateFrame("Button", nil, f); f.cog2:SetSize(16, 16); f.cog2:SetPoint("TOPRIGHT", -2, -2); f.cog2:SetAlpha(.55); f.cog2:Hide()
  f.cog2:SetFrameStrata("FULLSCREEN_DIALOG")      -- 5.0.423: its own strata, so nothing on the card (icons, secure buttons, tiles) can sit over it or take the mouse from it
  f.cog2:SetFrameLevel((tonumber(f:GetFrameLevel()) or 1) + 40)      -- above the tiles and rows of the card: under them it flickered (the tile under it took the mouse) and the click never reached it
  f.cog2.t = f.cog2:CreateTexture(nil, "OVERLAY"); f.cog2.t:SetAllPoints(); f.cog2.t:SetTexture("Interface\\Buttons\\UI-OptionsButton"); f.cog2.t:SetVertexColor(.8, .82, .9)
  f.cog2:RegisterForClicks("AnyUp")
  f.cog2:SetScript("OnClick", function() local ok, e = pcall(W.Options, f); if not ok and ns.Say then ns.Say("Options could not open: " .. tostring(e)) end end)
  f.cog2:SetScript("OnEnter", function(s) s:SetAlpha(1); if GameTooltip then GameTooltip:SetOwner(s, "ANCHOR_LEFT"); GameTooltip:SetText("Options"); GameTooltip:AddLine("Size, opacity, title bar, reset. Right-click the window for the same.", 1, 1, 1, true); GameTooltip:Show() end end)
  -- 5.0.423: hides a moment after the mouse has really left both the card and the cog (no flicker while it moves between icons), and sits next to the card's content, not at the far corner
  local function leaveCheck() ns.Sched.After(.3, function() if f.cog2:IsShown() and not (ns.Api.Over(f) or ns.Api.Over(f.cog2)) then f.cog2:Hide() end end) end
  f.cog2:SetScript("OnLeave", function(s) s:SetAlpha(.55); if GameTooltip then GameTooltip:Hide() end; leaveCheck() end)
  function f:PlaceCog()
    local l = tonumber(self:GetLeft()); local top = tonumber(self:GetTop()); if not (l and top) then return end
    local maxR
    local kids = {}; if self.body then kids = { self.body:GetChildren() } end      -- 5.0.661: "{ body and body:GetChildren() }" kept only the FIRST child (a hidden button), so the cog always went to the far corner
    for _, ch in ipairs(kids) do
      if ch.IsShown and ch:IsShown() and ch.GetRight and ch ~= self.cog2 then local r = tonumber(ch:GetRight()); if r and (not maxR or r > maxR) then maxR = r end end
    end
    self.cog2:ClearAllPoints()
    if maxR and maxR > l and maxR - l < (tonumber(self:GetWidth()) or 0) - 10 then self.cog2:SetPoint("TOPLEFT", self, "TOPLEFT", maxR - l + 2, -2) else self.cog2:SetPoint("TOPRIGHT", self, "TOPRIGHT", -2, -2) end
  end
  -- it only shows while the mouse is over the window, so a bare window (the arrow) looks clean
  f:HookScript("OnEnter", function() if c.notitle then pcall(f.PlaceCog, f); f.cog2:Show() end end)
  f:HookScript("OnLeave", function() if f.cog2:IsShown() then leaveCheck() end end)
  f.body = CreateFrame("Frame", nil, f); f.body:SetPoint("TOPLEFT", 8, -(W.HeadH() + 6)); f.body:SetPoint("BOTTOMRIGHT", -8, 8)
  f:HookScript("OnShow", function(s)   -- Look window > Fades: a short fade-in, run by the engine (nothing runs while idle)
    if not lk().fade then return end
    if not s.fadeAg then s.fadeAg = s:CreateAnimationGroup(); local an = s.fadeAg:CreateAnimation("Alpha"); an:SetFromAlpha(0); an:SetToAlpha(1); an:SetDuration(.14) end
    s.fadeAg:Play()
  end)
  function f:Apply()
    if self.dragging then return end
    self:SetScale(c.scale or 1); self:SetAlpha(c.alpha or 1)
    if self.noLook or W.Big(self.key) then c.notitle, c.mini, c.icons = nil, nil, nil end      -- big menus have no Minimal / Icons / Title bar switches; a window that draws its own full-size content has no Background / Border either
    if self.noLook then c.nobg, c.noborder = nil, nil end
    local nt = c.notitle
    local HH, P = W.HeadH(), ns.Theme.Prism()
    if c.headH then HH = c.headH                                   -- 5.0.301: a title bar height of your own, or one that follows the title text size
    elseif c.tx_title_s then HH = math.max(18, math.min(48, math.floor(HH * c.tx_title_s + .5))) end
    self.bg:SetShown(not c.nobg); self.edge:SetShown(not c.noborder); self.head:SetShown(not nt)
    if self.cog2 then if not nt then self.cog2:Hide() end; self.cog2:SetFrameLevel((tonumber(self:GetFrameLevel()) or 1) + 60) end
    -- Prism: the 28 px title bar (the window grows by the 2 px, so its content keeps its room), 20 px round buttons in it
    self.head:SetHeight(HH); local extra = HH - 26
    if self.close then local bs = P and 20 or nil; self.close:SetSize(bs or 22, bs or 18); self.opt:SetSize(bs or 26, bs or 18); local mv = rawget(self, "move"); if mv then mv:SetHeight(bs or 18) end
      self.close:ClearAllPoints(); self.close:SetPoint("RIGHT", P and -6 or -4, 0) end
    local bi = self.bodyInset and self.bodyInset(self) or nil      -- a window can ask for its own body insets (the main window in Prism: edge to edge)
    self.body:ClearAllPoints()
    if bi then self.body:SetPoint("TOPLEFT", bi[1], nt and -bi[1] or -(HH + bi[2])); self.body:SetPoint("BOTTOMRIGHT", -bi[3], bi[4])
    else self.body:SetPoint("TOPLEFT", 8, nt and -8 or -(HH + 6)); self.body:SetPoint("BOTTOMRIGHT", -8, 8) end
    local ms = rawget(self, "mstrip"); local showStrip = ms and ms.has and c.mini and not c.collapsed and not nt
    if ms then ms:SetShown(showStrip and true or false); if showStrip then ms:ClearAllPoints(); ms:SetPoint("TOPLEFT", 8, -(HH + 3)) end end      -- 5.0.326: Minimal on a card keeps a thin strip of its line icons
    if (c.mini or c.collapsed) and not nt then self.body:Hide(); self:SetHeight(HH + (showStrip and 26 or 0)) else self.body:Show(); self:SetHeight(self.fullH + extra - (nt and 24 or 0) + (o.resize and (c.extraH or 0) or 0)) end
    if o.resize == "both" then self:SetWidth((o.w or 480) + (c.extraW or 0)) end
    if self.fitW and c.autofit ~= false then local fw = self.fitW(self); if type(fw) == "number" then self:SetWidth(fw) end end   -- auto-fit width (default on) for windows that know their content width
    if self.OnApply then self.OnApply(self) end
    pcall(W.ApplyText, self)
    if self.dragging then return end           -- a refresh while you hold the title bar must not snap the window back
    self:ClearAllPoints()
    if self.am5free then self:SetPoint(unpack(self.am5free)) elseif c.point then self:SetPoint(c.point, UIParent, c.rel or c.point, c.x or 0, c.y or 0) else
      local sp = db().spot
      if sp and type(sp.x) == "number" then local k = c.scale or 1; self:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", sp.x / k, sp.y / k)
      else self:SetPoint("CENTER", UIParent, "CENTER", o.x or 0, o.y or 0) end
    end
  end
  if o.resize then W.Grip(f, c, o.resize == "both" and { w = o.w or 480, minW = o.minW or 240, minH = o.minH or 160 } or nil) end
  -- the spot is kept: a window hidden in the middle of a drag still saves where it was let go
  f:HookScript("OnHide", function() if f.dragging then pcall(dragStop) end end)
  f.am5noesc = o.noesc      -- o.noesc: an always-on window (party arrows) that Esc does not close unless its options say so
  W.EscSync(f)
  W.all[#W.all + 1] = f; f.am5 = true
  f:HookScript("OnShow", function() local k = ns.DebugUI() and AzerothMentor5DB and AzerothMentor5DB.askKeys; if k then local b = o.key:gsub("^card_", ""); if (k[b] or k[b:match("^[a-z]+_") or ""]) and ns.Load("tools") then ns.TestWin.Ask(o.key) end end end)   -- test windows: ask "did this work?" the first time a window you still have to test opens
  -- windows may overlap, but the one in front is solid: its own band of frame levels (so nothing of a window below shows through) and it comes to the front when clicked
  W.z = (W.z or 10) + 20; f:SetFrameLevel(W.z); f:SetToplevel(true)
  f:SetScript("OnMouseDown", function(s) s:Raise() end)
  f.head:SetScript("OnMouseDown", function() f:Raise() end)
  -- 5.0.652: a window (not a card) comes to the front when it opens too, so one opened over another is never half under it
  if not o.key:find("^card_") and not o.noesc then f:HookScript("OnShow", function(s) if not (_G.InCombatLockdown and _G.InCombatLockdown()) then pcall(s.Raise, s) end end) end
  -- 5.0.699: a window you never moved opens beside the main window, not on top of it (a spot you dragged it to always wins)
  if o.key ~= "shell" and not o.key:find("^card_") and not o.noesc then
    f:HookScript("OnHide", function(s) s.am5free = nil end)
    f:HookScript("OnShow", function(s)
      local main = ns.Shell and ns.Shell.win; local sd = ns.ShippedDefaults and ns.ShippedDefaults["win_" .. o.key]; local own = c.point and not (sd and sd["ui." .. o.key .. ".x"] == c.x and sd["ui." .. o.key .. ".y"] == c.y)      -- the spot it was shipped with is not your choice
      if own or s.am5free or s.dragging or not main or not main:IsShown() or s:GetParent() ~= UIParent or guarded() then return end
      if W.Covers(s, main) then W.PlaceFree(s); local p, _, rp, x, y = s:GetPoint(); if p then s.am5free = { p, UIParent, rp, x, y } end end
    end)
  end
  -- Prism fonts on whatever the window shows (text made after it opens too: looked at again a moment later)
  f:HookScript("OnShow", function(s)
    if ns.Fonts and (ns.Theme.Prism() or s.am5skinLater) then
      s.am5skinLater = nil; ns.Fonts.SkinTree(s)
      if ns.Sched then ns.Sched.After(.05, function() if s:IsShown() then ns.Fonts.SkinTree(s) end end) end
    end
  end)
  f.am5look = ns.Theme.ThemeKey()
  ns.Theme.Watch(f.head, function() if f.am5look ~= ns.Theme.ThemeKey() then f.am5look = ns.Theme.ThemeKey(); if f.Apply and not f.dragging then pcall(f.Apply, f) end end end)   -- a theme switch re-lays the title bar
  f:Apply(); f:Hide()
  if W.tabKeys[o.key] and ns.Load("ui") and ns.Tabs then ns.Tabs.Adopt(f, o) end      -- opens as a tab of the main window (UI/Tabs)
  return f
end

-- is this line type switched on for this window? (the options popup lists f.lineTypes = { { key, label } ... }, each with its own on/off)
-- one tooltip helper for any frame: W.Tip(frame, "Title", "what it does", "ANCHOR_RIGHT")
-- Mentor tooltips: flat themed panel + thin edge (Look window: Tooltips); undone when the tooltip hides so game tooltips stay untouched
-- Prism: the tooltip is a rounded 10 px card (3D "Item tooltip"), card colour with the 1 px rule edge, its lines in Nunito Sans / Outfit (put back when it hides)
-- the compare tooltips ("Equipped"): the game and other addons fill their last lines in after everyone has been told, and build them again several times a second while you hover an item.
-- Their rows keep Mentor's font from one build to the next (5.0.713): given back at every clearing, the late lines were drawn in the game's font for a moment, again and again.
local function isCompare(t) return t ~= nil and (t == _G.ShoppingTooltip1 or t == _G.ShoppingTooltip2) end
local function tipLines(t, fn)
  local n = t.GetName and t:GetName(); if not n then return end
  for i = 1, isCompare(t) and 60 or (tonumber(t.NumLines and t:NumLines()) or 0) do      -- a compare tooltip: every row it owns, also the ones not in use yet
    if i > 8 and not _G[n .. "TextLeft" .. i] then break end
    for _, side in ipairs({ "TextLeft", "TextRight" }) do local fs = _G[n .. side .. i]; if fs then fn(fs, i) end end
  end
end
local function tipRestore(s, force)
  if not force and isCompare(s) and ns.Theme.Prism() and not (AzerothMentor5DB and AzerothMentor5DB.look and AzerothMentor5DB.look.tip == "game") then return end
  if s.am5fonts then for fs in pairs(s.am5fonts) do if fs.am5f0 then local o = fs.am5f0
      if (tonumber(o[2]) or 12) < 9 and _G.GameTooltipText and s == _G.GameTooltip then pcall(fs.SetFontObject, fs, fs == _G.GameTooltipTextLeft1 and _G.GameTooltipHeaderText or _G.GameTooltipText)      -- 5.0.488: another addon's small label font is not carried on into the next tooltip (a row came out tiny)
      else pcall(fs.SetFont, fs, o[1], o[2] or 12, o[3] or "") end; fs.am5f0, fs.am5fp, fs.am5pf = nil, nil, nil end; fs.am5u = nil end; s.am5fonts = nil end
end
function W.TipRestore(t) if t and t.am5fonts then tipRestore(t, true) end end
function W.Skin(t)
  local k = AzerothMentor5DB and AzerothMentor5DB.look or {}; if k.tip == "game" or not t then return end
  if not (t.am5e and t.am5bg and t.am5hk) then   -- all three or none: a half-built skin (one part failed once) is rebuilt, never left with a nil part
    if t.am5e then t.am5e:Hide() end if t.am5bg then t.am5bg:Hide() end
    t.am5e = W.RTex(t, "BACKGROUND", -8, "tip", { plus = 1 }); t.am5e:SetAllPoints()
    t.am5bg = W.RTex(t, "BACKGROUND", -7, "tip"); t.am5bg:SetPoint("TOPLEFT", 1, -1); t.am5bg:SetPoint("BOTTOMRIGHT", -1, 1)
    t.am5hk = true
    t:HookScript("OnHide", function(s) if s.am5e then s.am5e:Hide() end if s.am5bg then s.am5bg:Hide() end if s.am5glow then s.am5glow:Hide() end local n = s.NineSlice; if type(n) == "table" then n:SetAlpha(1) end s.am5n = nil; tipRestore(s) end)
    if t.HasScript and t:HasScript("OnTooltipCleared") then t:HookScript("OnTooltipCleared", function(s) s.am5n = 0; tipRestore(s) end) end   -- reused for a game tooltip: game fonts back at once
    ns.Theme.Watch(t.am5bg, function(bg)
      local T, d = ns.Theme, AzerothMentor5DB and AzerothMentor5DB.look or {}; local a, m = d.tipA or .95, d.tipB or "line"
      local r, g, b = T.C("panel"); bg:SetColorTexture(r, g, b, a)
      if m ~= "off" then r, g, b = T.C(m == "accent" and "accent" or (T.Prism() and "rule" or "line")) end
      t.am5e:SetColorTexture(r, g, b, a)
    end)
  end
  t.am5e:Show(); t.am5bg:Show(); local n = t.NineSlice; if type(n) == "table" then n:SetAlpha(0) end
  -- 5.0.775: a soft light in the accent colour falls from the tooltip's top edge (Mentor's skin only; hidden with it)
  if not t.am5glow then t.am5glow = t:CreateTexture(nil, "BACKGROUND", nil, -6); t.am5glow:SetPoint("TOPLEFT", 3, -2); t.am5glow:SetPoint("TOPRIGHT", -3, -2); t.am5glow:SetHeight(22) end
  do local ar, ag, ab = ns.Theme.C("accent"); W.Grad(t.am5glow, "V", ar, ag, ab, 0, ar, ag, ab, .16); t.am5glow:Show() end
  if ns.Fonts and ns.Theme.Prism() then
    t.am5fonts = t.am5fonts or {}
    tipLines(t, function(fs, i)
      local _, sz0 = fs:GetFont()      -- 5.0.487: a tooltip line left at a sliver size (3) by an earlier squeeze gets the normal game font back before it is skinned
      if type(sz0) == "number" and sz0 < 6 and _G.GameTooltipText and t == _G.GameTooltip then pcall(fs.SetFontObject, fs, i == 1 and _G.GameTooltipHeaderText or _G.GameTooltipText); fs.am5f0, fs.am5fp = nil, nil end
    end)
    -- 5.0.623: ONE size for tooltip text. The theme set its own sizes here (15 / 13) while Unit tips > Text size set another (16 / 14) a moment later, and each
    -- undid the other: the tooltip resized three times on every mouseover. When a Text size is set, the theme uses it too, so the two always agree.
    local ts = 0
    do local S = ns.Settings; if S and ns.Modules and ns.Modules.IsOn("unittip") and S.Get("unittip", "fontall") ~= false then ts = tonumber(S.Get("unittip", "fontsize")) or 0 end end
    local small = {}; if type(t.am5small) == "table" then for _, f in ipairs(t.am5small) do small[f] = true end end
    tipLines(t, function(fs, i) fs.am5tip = true; if not fs.am5f0 then fs.am5role = (i == 1) and "cardTitle" or "body" end; pcall(ns.Fonts.Skin, fs); t.am5fonts[fs] = true
      if ts > 0 and not small[fs] and not fs.am5fine and not fs.am5spacer and not fs.am5sq then
        local f, s0, o = fs:GetFont(); local want = ts + ((i == 1) and 2 or 0)
        if f and type(s0) == "number" and math.abs(s0 - want) > 0.05 then pcall(fs.SetFont, fs, f, want, o or "") end
      end
    end)
  end
  t.am5n = tonumber(t.NumLines and t:NumLines()) or 0      -- how many lines have been given the font
end
-- Prism: every tooltip a Mentor window or dock shows gets the Prism card, also the ones that did not ask for it
function W.IsMentor(fr)
  local n = 0
  while fr and n < 12 do if fr.am5 or fr.am5dock then return true end fr = fr.GetParent and fr:GetParent(); n = n + 1 end
  return false
end
if _G.GameTooltip and _G.GameTooltip.HookScript then
  _G.GameTooltip:HookScript("OnShow", function(t)
    local ow = t.GetOwner and t:GetOwner()
    if not (ow and W.IsMentor(ow)) then return end
    if ns.Theme.Prism() then pcall(W.Skin, t) end
    if ns.Tidy then pcall(ns.Tidy.Tip, t) end
  end)
  _G.GameTooltip:HookScript("OnHide", function(t) t.am5tidy = nil end)
  -- 5.0.628: the compare tooltips (the "Equipped" ones beside an item) get the same panel as the main tooltip whenever the main one has it,
  -- so the set matches (they kept the game's look, and showed the world through them)
  for _, nm in ipairs({ "ShoppingTooltip1", "ShoppingTooltip2" }) do
    local st = _G[nm]
    if st and st.HookScript then
      st:HookScript("OnShow", function(t)
        local g = _G.GameTooltip
        if g and g.am5bg and g.am5bg.IsShown and g.am5bg:IsShown() then pcall(W.Skin, t) end
      end)
    end
  end
end
-- 5.0.676: setting a tooltip's title shows it at once, and the panel and font were put on at that moment, so every line added after the title kept the game's font.
-- When the tooltip is shown again with more lines than were styled, the rest is styled too, before anything is drawn (no second look, no flicker).
if _G.hooksecurefunc and _G.GameTooltip and _G.GameTooltip.Show then
  local busy
  pcall(_G.hooksecurefunc, _G.GameTooltip, "Show", function(t)
    if busy or not t.am5n or not (t.am5bg and t.am5bg:IsShown()) then return end
    local n = tonumber(t:NumLines()) or 0; if n <= t.am5n then return end
    busy = true; pcall(W.Skin, t); pcall(t.Show, t); busy = nil
  end)
end
function W.Tip(b, title, text, anchor)
  if not (b and b.HookScript) then return end
  b:HookScript("OnEnter", function(s) if GameTooltip then GameTooltip:SetOwner(s, anchor or "ANCHOR_RIGHT"); GameTooltip:SetText(title or ""); if text and text ~= "" then GameTooltip:AddLine(text, 1, 1, 1, true) end W.Skin(GameTooltip); GameTooltip:Show() end end)
  b:HookScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
end
function W.LineOn(key, line) local c = db()[key]; return not (c and c.hide and c.hide[line]) end

-- the small options row under the title: Size, Opacity, Minimal, Lock, Reset (the same on every window)
-- put a popup next to its window without letting any part of it leave the screen: below the window if it fits, else above, else beside; shifted back inside at the edges
-- the big menus (tabbed windows, tools, reports): Minimal, Icons / titles only and Title bar make no sense there, so their ... options do not offer them
local BIG = " winmgr shell lab tests requests defaults notes look roadmap guide setup reports reports_list history classguide fishguide profiles addons addonspecs keys talents combat places professions custom bagreview makeroom upgrades gfx layout preview resetcard autoask party mailbox journal gearwin "
function W.Big(k) return BIG:find(" " .. k .. " ", 1, true) or tostring(k):find("^debug_") end
function W.KeepOnScreen(o, f)
  o:SetClampedToScreen(true)
  o:ClearAllPoints(); o:SetPoint("TOPLEFT", f, "BOTTOMLEFT", 0, -4)
  local us = UIParent:GetEffectiveScale() or 1
  local os_ = o:GetEffectiveScale() or us
  local fl, fb, ft, fr = f:GetLeft(), f:GetBottom(), f:GetTop(), f:GetRight()
  if not (fl and fb and ft and fr) then return end
  local fs_ = f:GetEffectiveScale() or us
  local ow, oh = (o:GetWidth() or 0) * os_ / us, (o:GetHeight() or 0) * os_ / us
  local L, B, T, R = fl * fs_ / us, fb * fs_ / us, ft * fs_ / us, fr * fs_ / us
  local sw, sh = UIParent:GetWidth(), UIParent:GetHeight()
  local x, y                                     -- the popup's top-left corner in UIParent units
  if B - 4 - oh >= 0 then x, y = L, B - 4        -- fits below
  elseif T + 4 + oh <= sh then x, y = L, T + 4 + oh   -- fits above
  else x, y = R + 4, math.min(T, sh) end       -- beside the window
  if x + ow > sw then x = sw - ow end
  if x < 0 then x = 0 end
  if y > sh then y = sh end
  if y - oh < 0 then y = oh end
  o:ClearAllPoints(); o:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x * us / os_, y * us / os_)
end
function W.Options(f)
  local o = W.opt
  local c = cfg(f.key)
  if not o then
    o = CreateFrame("Frame", "AM5WinOptions", UIParent); o:SetSize(220, 120); o:SetFrameStrata("TOOLTIP"); o:EnableMouse(true)
    o:SetMovable(true); o:RegisterForDrag("LeftButton"); o:SetScript("OnDragStart", o.StartMoving); o:SetScript("OnDragStop", function(s) s:StopMovingOrSizing(); s.moved = true end)      -- drag the popup by its empty parts
    o.bg = fill(o, "BACKGROUND", "panel"); o.bg:SetAllPoints()
    o.t = text(o, "GameFontNormal", "accent"); o.t:SetPoint("TOPLEFT", 8, -6)
    o.bar = fill(o, "ARTWORK", "accent", .45); o.bar:SetPoint("TOPLEFT", 8, -24); o.bar:SetPoint("TOPRIGHT", -8, -24); o.bar:SetHeight(3)
    o.x = W.Button(o, "x", function() o:Hide() end, 20, 16); o.x:SetPoint("TOPRIGHT", -4, -4)
    local function step(field, d, lo, hi) return function() local cc = cfg(o.key); cc[field] = math.max(lo, math.min(hi, math.floor(((cc[field] or 1) + d) * 20 + .5) / 20)); o.win:Apply(); o.paint() end end
    o.size = text(o); o.size:SetPoint("TOPLEFT", 8, -32)
    o.sm = W.Button(o, "-", step("scale", -.1, .3, 4), 24, 18); o.sm:SetPoint("TOPRIGHT", -36, -30)
    o.sp = W.Button(o, "+", step("scale", .1, .3, 4), 24, 18); o.sp:SetPoint("LEFT", o.sm, "RIGHT", 4, 0)
    o.op = text(o); o.op:SetPoint("TOPLEFT", 8, -56)
    o.om = W.Button(o, "-", step("alpha", -.1, .3, 1), 24, 18); o.om:SetPoint("TOPRIGHT", -36, -54)
    o.opl = W.Button(o, "+", step("alpha", .1, .3, 1), 24, 18); o.opl:SetPoint("LEFT", o.om, "RIGHT", 4, 0)
    o.mini = W.Button(o, "", function() local cc = cfg(o.key); cc.mini = (not cc.mini) or nil; o.win:Apply(); o.paint() end, 100, 20); o.mini:SetPoint("TOPLEFT", 8, -80)
    o.lock = W.Button(o, "", function() local cc = cfg(o.key); cc.locked = (not cc.locked) or nil; o.paint() end, 100, 20); o.lock:SetPoint("LEFT", o.mini, "RIGHT", 6, 0)
    o.icons = W.Button(o, "", function() local cc = cfg(o.key); cc.icons = (not cc.icons) or nil; o.win:Apply(); o.paint() end, 206, 20); o.icons:SetPoint("TOPLEFT", 8, -104)
    o.defset = W.Button(o, "Set default", function() if ns.Load("tools") then ns.Defaults.FromOptions(o.key) end; o.paint() end, 100, 20)
    o.defrst = W.Button(o, "", function() if ns.Load("tools") then ns.Defaults.FromOptions(o.key, true) end; o.paint() end, 100, 20); o.defrst:SetPoint("LEFT", o.defset, "RIGHT", 6, 0); o.defset:SetColor({ .30, .12, .44 }); o.defrst:SetColor({ .30, .12, .44 })      -- violet: Dev mode only
    o.collapse = W.Button(o, "", function() local cc = cfg(o.key); cc.collapsed = (not cc.collapsed) or nil; o.win:Apply(); o.paint() end, 100, 20); o.collapse:SetPoint("TOPLEFT", 8, -128)
    o.fit = W.Button(o, "", function() local cc = cfg(o.key); if cc.autofit == false then cc.autofit = nil else cc.autofit = false end o.win:Apply(); o.paint() end, 100, 20); o.fit:SetPoint("LEFT", o.collapse, "RIGHT", 6, 0)
    o.reset = W.Button(o, "Reset window", function() W.ResetConfig(o.key); W.EscSync(o.win); o.win:Apply(); o.paint() end, 100, 20); o.reset:SetPoint("TOPLEFT", 8, -152)
    o.esc = W.Button(o, "", function() local cc = cfg(o.key); cc.noesc = W.EscClosed(o.win); W.EscSync(o.win); o.paint() end, 100, 20); o.esc:SetPoint("LEFT", o.reset, "RIGHT", 6, 0)
    local function flip(field) return function() local cc = cfg(o.key); cc[field] = (not cc[field]) or nil; o.win:Apply(); o.paint(); if not o.moved then W.KeepOnScreen(o, o.win) end end end
    o.nobg = W.Button(o, "", flip("nobg"), 100, 20); o.nobg:SetPoint("TOPLEFT", 8, -176)
    o.nobd = W.Button(o, "", flip("noborder"), 100, 20); o.nobd:SetPoint("LEFT", o.nobg, "RIGHT", 6, 0)
    o.nott = W.Button(o, "", flip("notitle"), 100, 20); o.nott:SetPoint("TOPLEFT", 8, -200)
    o.bare = W.Button(o, "Content only", function() local cc = cfg(o.key); local on = not (cc.nobg and cc.noborder and cc.notitle); cc.nobg, cc.noborder, cc.notitle = on or nil, on or nil, on or nil; o.win:Apply(); o.paint() end, 100, 20); o.bare:SetPoint("LEFT", o.nott, "RIGHT", 6, 0)
    for _, b in ipairs({ o.nobg, o.nobd, o.nott, o.bare }) do b:SetScript("OnEnter", function(s) if GameTooltip then GameTooltip:SetOwner(s, "ANCHOR_RIGHT"); GameTooltip:SetText("Window look"); GameTooltip:AddLine("Background, border and title bar can each be hidden. With the title bar hidden, drag the window by its body and right-click it to open these options again. Content only hides all three.", 1, 1, 1, true); GameTooltip:Show() end end); b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end) end
    o.hb = { txt = text(o), m = W.Button(o, "-", function() local cc = cfg(o.key); local base = cc.headH or W.HeadH(); cc.headH = math.max(16, base - 2); o.win:Apply(); o.paint(); if not o.moved then W.KeepOnScreen(o, o.win) end end, 24, 18),
      p = W.Button(o, "+", function() local cc = cfg(o.key); local base = cc.headH or W.HeadH(); cc.headH = math.min(48, base + 2); o.win:Apply(); o.paint(); if not o.moved then W.KeepOnScreen(o, o.win) end end, 24, 18),
      auto = W.Button(o, "Auto", function() local cc = cfg(o.key); cc.headH = nil; o.win:Apply(); o.paint() end, 44, 18) }
    o.tg = {}
    for i = 1, 4 do
      local function step(d) return function() local g = W.TextGroups(o.win)[i]; if not g then return end local cc = cfg(o.key); local k = "tx_" .. g.key .. "_s"; local v = math.max(.5, math.min(2.5, math.floor(((cc[k] or 1) + d) * 20 + .5) / 20)); cc[k] = (v ~= 1) and v or nil; o.win:Apply(); o.paint(); if not o.moved then W.KeepOnScreen(o, o.win) end end end
      o.tg[i] = {
        font = W.Button(o, "", function() local g = W.TextGroups(o.win)[i]; if not g then return end local cc = cfg(o.key); local k = "tx_" .. g.key .. "_f"; local cur = 1
          for n, e in ipairs(TFONTS) do if e[1] == cc[k] then cur = n end end
          cc[k] = TFONTS[cur % #TFONTS + 1][1]; o.win:Apply(); o.paint() end, 150, 20),
        m = W.Button(o, "-", step(-.1), 24, 18), p = W.Button(o, "+", step(.1), 24, 18),
      }
    end
    o.xb = {}
    for i = 1, 10 do o.xb[i] = W.Button(o, "", function() local ex = o.win.extraOpts and o.win.extraOpts[i]; if ex then ex.click(); o.win:Apply(); o.paint() end end, 206, 20) end
    o.lines, o.hd = {}, {}
    for i = 1, 8 do
      local b = W.Button(o, "", function() local lt = o.win.lineTypes; local k = lt and lt[i] and lt[i].key; if not k then return end local cc = cfg(o.key); cc.hide = cc.hide or {}; cc.hide[k] = (not cc.hide[k]) or nil; if next(cc.hide) == nil then cc.hide = nil end o.win:Apply(); o.paint() end, 100, 20)
      b:SetPoint("TOPLEFT", 8 + ((i - 1) % 2) * 106, -224 - math.floor((i - 1) / 2) * 22); o.lines[i] = b
    end
    o.paint = function()
      local cc = cfg(o.key)
      o.t:SetText(o.win.title:GetText() or "")
      o.size:SetText(("Size  %d%%"):format(math.floor((cc.scale or 1) * 100 + .5)))
      o.op:SetText(("Opacity  %d%%"):format(math.floor((cc.alpha or 1) * 100 + .5)))
      o.icons:SetLabel(cc.icons and "Icons / titles only: On" or "Icons / titles only: Off")
      o.collapse:SetLabel(cc.collapsed and "Collapsed" or "Collapse")
      if o.win.fitW then o.fit:Show(); o.fit:SetLabel(cc.autofit == false and "Auto-fit: Off" or "Auto-fit: On") else o.fit:Hide() end
      local ec = W.EscClosed(o.win); o.esc:SetLabel(ec and "Esc closes: On" or "Esc closes: Off"); o.esc:SetSelected(ec)
      local lt = o.win.lineTypes or {}
      local nl, big = o.win.noLook, W.Big(o.key)
      local y, nh = 30, 0
      local function head(txt)      -- a section name in the accent colour with a thin rule, so the popup reads in groups
        nh = nh + 1; local h = o.hd[nh]
        if not h then h = { fs = text(o, "GameFontNormalSmall", "accent"), ln = fill(o, "ARTWORK", "rule") }; o.hd[nh] = h end
        h.fs:ClearAllPoints(); h.fs:SetPoint("TOPLEFT", 8, -y); h.fs:SetText(txt:upper()); h.fs:Show()
        local tw = tonumber(h.fs:GetStringWidth()) or (#txt * 6)
        h.ln:ClearAllPoints(); h.ln:SetPoint("TOPLEFT", 14 + tw, -(y + 6)); h.ln:SetPoint("TOPRIGHT", -8, -(y + 6)); h.ln:SetHeight(1); h.ln:Show(); y = y + 16
      end
      local function put(b, yy, x) b:ClearAllPoints(); b:SetPoint("TOPLEFT", x or 8, -yy) end
      local function pair(l, r) put(l, y); if r then r:ClearAllPoints(); r:SetPoint("LEFT", l, "RIGHT", 6, 0) end y = y + 24 end
      for _, h in ipairs(o.hd) do h.fs:Hide(); h.ln:Hide() end
      head("View")
      o.size:ClearAllPoints(); o.size:SetPoint("TOPLEFT", 8, -(y + 3)); o.sm:ClearAllPoints(); o.sm:SetPoint("TOPRIGHT", -36, -y); y = y + 22
      o.op:ClearAllPoints(); o.op:SetPoint("TOPLEFT", 8, -(y + 3)); o.om:ClearAllPoints(); o.om:SetPoint("TOPRIGHT", -36, -y); y = y + 24
      head("Behaviour")
      o.mini:SetShown(not big); o.icons:SetShown(not big)
      if big then put(o.lock, y); y = y + 24 else pair(o.mini, o.lock); put(o.icons, y); y = y + 24 end
      pair(o.collapse, o.win.fitW and o.fit or nil)
      o.nobg:SetShown(not nl); o.nobd:SetShown(not nl); o.nott:SetShown(not (nl or big)); o.bare:SetShown(not (nl or big))
      if not nl then head("Appearance"); pair(o.nobg, o.nobd) end
      if not (nl or big) then pair(o.nott, o.bare) end
      head("Text")
      for i = 1, 4 do
        local t, g = o.tg[i], W.TextGroups(o.win)[i]
        if g then
          t.font:Show(); t.m:Show(); t.p:Show(); put(t.font, y)
          t.m:ClearAllPoints(); t.m:SetPoint("LEFT", t.font, "RIGHT", 4, 0); t.p:ClearAllPoints(); t.p:SetPoint("LEFT", t.m, "RIGHT", 4, 0)
          local fk = cc["tx_" .. g.key .. "_f"]; local fnm = "Default"
          for _, e in ipairs(TFONTS) do if e[1] == fk then fnm = e[2] end end
          t.font:SetLabel(("%s: %s %d%%"):format(g.label, fnm, math.floor((tonumber(cc["tx_" .. g.key .. "_s"]) or 1) * 100 + .5)))
          y = y + 24
        else t.font:Hide(); t.m:Hide(); t.p:Hide() end
      end
      do
        local hb = o.hb
        local HH0 = W.HeadH(); local cur = cc.headH or (cc.tx_title_s and math.max(18, math.min(48, math.floor(HH0 * cc.tx_title_s + .5)))) or HH0
        hb.txt:ClearAllPoints(); hb.txt:SetPoint("TOPLEFT", 8, -(y + 3)); hb.txt:SetText(("Title bar  %d px%s"):format(cur, cc.headH and "" or "  (auto)"))
        hb.m:ClearAllPoints(); hb.m:SetPoint("TOPRIGHT", -36, -y); hb.p:ClearAllPoints(); hb.p:SetPoint("LEFT", hb.m, "RIGHT", 4, 0)
        hb.txt:Show(); hb.m:Show(); hb.p:Show(); hb.auto:Hide(); y = y + 24
      end
      local base = y
      local long = false
      for i = 1, math.min(#lt, 8) do if #tostring(lt[i].label) > 12 then long = true end end
      if #lt > 0 then head("Lines shown"); base = y end
      for i = 1, 8 do
        local b = o.lines[i]
        if lt[i] then
          b:Show(); b:SetLabel(((cc.hide and cc.hide[lt[i].key]) and "[ ] " or "[x] ") .. lt[i].label)
          b:SetWidth(long and 206 or 100); b:ClearAllPoints()
          if long then b:SetPoint("TOPLEFT", 8, -base - (i - 1) * 22) else b:SetPoint("TOPLEFT", 8 + ((i - 1) % 2) * 106, -base - math.floor((i - 1) / 2) * 22) end
        else b:Hide() end
      end
      local endY = base + (long and math.min(#lt, 8) or math.ceil(math.min(#lt, 8) / 2)) * 22 + 2
      local ex = o.win.extraOpts or {}
      y = endY; if ex[1] then head("This window"); endY = y end
      for i = 1, 10 do local b = o.xb[i]; if ex[i] then b:Show(); b:SetLabel(ex[i].label()); b:ClearAllPoints(); b:SetPoint("TOPLEFT", 8, -endY); endY = endY + 24 else b:Hide() end end
      o.reset:ClearAllPoints(); o.reset:SetPoint("TOPLEFT", 8, -(endY + 4)); endY = endY + 28
      local dev = ns.DevUI and ns.DevUI()
      o.defset:ClearAllPoints(); o.defset:SetPoint("TOPLEFT", 8, -endY)
      if dev then o.defset:Show(); o.defrst:Show(); o:SetSize(222, endY + 28); if ns.Load("tools") then ns.Defaults.Paint(o) end else o.defset:Hide(); o.defrst:Hide(); o:SetSize(222, endY + 4) end
      o.nobg:SetLabel(cc.nobg and "Background: Off" or "Background: On"); o.nobd:SetLabel(cc.noborder and "Border: Off" or "Border: On"); o.nott:SetLabel(cc.notitle and "Title bar: Off" or "Title bar: On")
      o.nobg:SetSelected(not cc.nobg); o.nobd:SetSelected(not cc.noborder); o.nott:SetSelected(not cc.notitle); o.bare:SetSelected(cc.nobg and cc.noborder and cc.notitle)
      o.mini:SetLabel(cc.mini and "Minimal: On" or "Minimal: Off"); o.lock:SetLabel(cc.locked and "Locked" or "Lock")
      o.mini:SetSelected(cc.mini); o.lock:SetSelected(cc.locked); o.icons:SetSelected(cc.icons); o.collapse:SetSelected(cc.collapsed); o.fit:SetSelected(cc.autofit ~= false)
    end
    tinsert(UISpecialFrames, "AM5WinOptions")
    W.opt = o
  end
  if o:IsShown() and o.win == f then o:Hide(); return end      -- the ... button toggles it
  o.win, o.key = f, f.key
  if not f.optHook then f.optHook = true; f:HookScript("OnHide", function() if W.opt and W.opt.win == f then W.opt:Hide() end end) end
  o.paint(); o:Show()
  o.moved = nil; W.KeepOnScreen(o, f)
end

-- a read-only text window with a scroll box and a selectable text (click, Ctrl+A, Ctrl+C): W.TextWindow(key, title, w, h) -> f; f:SetText(text)
-- a template scroll frame's bar made flat: no arrow buttons, a thin accent thumb
function W.SkinScroll(sf)
  local n = sf and sf.GetName and sf:GetName(); local sb = sf and (sf.ScrollBar or (n and _G[n .. "ScrollBar"])); if type(sb) ~= "table" then return end
  for _, k in ipairs({ "ScrollUpButton", "ScrollDownButton" }) do local b = sb[k] or (n and _G[n .. "ScrollBar" .. k]); if type(b) == "table" then b:SetAlpha(0); b:EnableMouse(false); b:SetSize(1, 1) end end
  local th = sb.GetThumbTexture and sb:GetThumbTexture(); if type(th) == "table" then ns.Theme.Watch(th, function(t) t:SetColorTexture(ns.Theme.C("accent")); t:SetAlpha(.8) end); th:SetSize(6, 40) end
end
function W.TextWindow(key, title, w, h, readable)
  local c = W.New({ key = key, title = title, w = w or 560, h = h or 420 })
  c.scroll = CreateFrame("ScrollFrame", "AM5Scroll_" .. key, c.body, "UIPanelScrollFrameTemplate")
  c.scroll:SetPoint("TOPLEFT", 0, -26); c.scroll:SetPoint("BOTTOMRIGHT", -24, 0); W.SkinScroll(c.scroll)
  c.edit = CreateFrame("EditBox", nil, c.scroll); c.edit:SetMultiLine(true); c.edit:SetAutoFocus(false); c.edit:SetFontObject("ChatFontNormal"); c.edit:SetWidth((w or 560) - 56); ns.Theme.Watch(c.edit, function(e) local r, g, b = ns.Theme.C("text"); if e.SetTextColor then e:SetTextColor(r, g, b) end end)
  c.inset = fill(c.scroll, "BACKGROUND", "inset"); c.inset:SetAllPoints()
  c.edit:SetScript("OnEscapePressed", function(s) s:ClearFocus() end)
  c.scroll:SetScrollChild(c.edit)
  c.bar = CreateFrame("Frame", nil, c.body); c.bar:SetPoint("TOPLEFT", 0, 0); c.bar:SetPoint("TOPRIGHT", 0, 0); c.bar:SetHeight(22)   -- a row for the window's own buttons
  -- Read: the text laid out as a page (ns.Tidy.Page: headings, steps, label and value). Copy: the plain text in the box, selected, ready for Ctrl+C. Look > Tidy: Off keeps only the box.
  if not readable then
    function c:SetText(t) self.edit:SetText(t or ""); self.edit:SetCursorPosition(0) end
    function c:Select() self.edit:SetFocus(); self.edit:HighlightText() end
    return c
  end
  c.rs = CreateFrame("ScrollFrame", "AM5ScrollR_" .. key, c.body, "UIPanelScrollFrameTemplate"); c.rs:SetPoint("TOPLEFT", 0, -26); c.rs:SetPoint("BOTTOMRIGHT", -24, 0); W.SkinScroll(c.rs)
  c.rin = fill(c.rs, "BACKGROUND", "inset"); c.rin:SetAllPoints()
  c.rc = CreateFrame("Frame", nil, c.rs); c.rc:SetSize((w or 560) - 56, 10); c.rs:SetScrollChild(c.rc)
  c.rt = c.rc:CreateFontString(nil, "OVERLAY", "ChatFontNormal"); c.rt:SetPoint("TOPLEFT", 6, -4); c.rt:SetWidth((w or 560) - 68); c.rt:SetJustifyH("LEFT"); c.rt:SetSpacing(3)
  c.mode = W.Button(c.bar, "Copy text", function() c:Mode(not c.copying) end, 80, 20); c.mode:SetPoint("LEFT", 0, 0)
  function c:Mode(copy)
    local tidy = ns.Tidy and not (AzerothMentor5DB and AzerothMentor5DB.look and AzerothMentor5DB.look.plain)
    self.copying = copy or not tidy
    if self.copying then self.rs:Hide(); self.scroll:Show(); self.mode:SetText("Read"); self.edit:SetFocus(); self.edit:HighlightText()
    else self.scroll:Hide(); self.rs:Show(); self.mode:SetText("Copy text") end
    self.mode:SetShown(tidy and true or false)
  end
  function c:SetText(t)
    self.raw = t or ""; self.edit:SetText(self.raw); self.edit:SetCursorPosition(0)
    local ok, pg = pcall(function() return ns.Tidy and ns.Tidy.Page(self.raw) or self.raw end)
    self.rt:SetText(ok and pg or self.raw); self.rc:SetHeight((tonumber(self.rt:GetStringHeight()) or 100) + 14); self:Mode(false)
  end
  function c:Select() self:Mode(true) end
  return c
end
ns.Mark("Core/Window")

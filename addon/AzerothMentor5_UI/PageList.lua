-- PageList: the main content of a feature page as a real list on the page (rows like the feature's own window: heading rows, label ... value, hover for details, mouse wheel scrolls).
-- It reads the same text the page providers (PageText.lua) already give: a line starting with the gold heading colour is a heading, "label  value" in grey is a label and a value.
local ns = AzerothMentor5NS
local PL = {}
ns.PageList = PL
local RH = 22
local HH, GAP = 30, 10      -- 5.0.751: a heading row, and the space between two groups

function PL.Rows(txt)
  local rows = {}
  for line in tostring(txt):gmatch("[^\n]+") do
    local h = line:match("^|cffe0c070(.-)|r$"); if h and h:find("|r", 1, true) then h = nil end      -- "term  what it means" on one line is a row, not a heading
    if h then rows[#rows + 1] = { head = true, a = h }
    else
      local a, b = line:match("^(.-)  |cff9a9a9a(.-)|r$")
      if a then rows[#rows + 1] = { a = a, b = b, tip = { a, b } }
      else
        local dim = line:match("^|cff9a9a9a(.-)|r$")
        rows[#rows + 1] = { a = dim or line, dim = dim ~= nil, tip = { dim or line } }
      end
    end
  end
  return rows
end

-- ---------- 5.0.764, the look of every page: a hero banner row, richer cards, headings with a fading rule, soft meters ----------
-- e.hero = true (give it h = 100): a banner with a round picture and a breathing glow, a big title (a), a line under it (b), up to four chips
--   (e.chips = { { "LABEL", "value", {r,g,b} }, ... }) and an optional bar (e.bar = 0-1, e.barl = text left, e.barr = text right). e.tint colours it.
-- e.meter = { 0-1, {r,g,b} }: a soft bar behind an ordinary row, as long as its share.
local function round(tex) return (pcall(function() local m = tex:GetParent():CreateMaskTexture(); m:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE"); m:SetAllPoints(tex); tex:AddMaskTexture(m) end)) end
local function pulse(tex, lo, hi, secs) if not tex.CreateAnimationGroup then return end pcall(function() local ag = tex:CreateAnimationGroup(); local an = ag:CreateAnimation("Alpha"); an:SetFromAlpha(hi); an:SetToAlpha(lo); an:SetDuration(secs); ag:SetLooping("BOUNCE"); ag:Play() end) end
local function big(parent, font, size) local t = parent:CreateFontString(nil, "OVERLAY", font); if size and t.GetFont and t.SetFont then local f, _, fl = t:GetFont(); if f then pcall(t.SetFont, t, f, size, fl or "") end end t:SetWordWrap(false); t:SetJustifyH("LEFT"); return t end
PL.Round, PL.Pulse = round, pulse
local function heroOf(r)
  local h = r.hero; if h then return h end
  h = CreateFrame("Frame", nil, r); r.hero = h; h:SetAllPoints()
  h.bg = ns.Window.RTex(h, "BACKGROUND", -3, "card"); h.bg:SetAllPoints()
  h.wash = h:CreateTexture(nil, "BACKGROUND", nil, -2); h.wash:SetPoint("TOPLEFT", 2, -2); h.wash:SetPoint("BOTTOMLEFT", 2, 2); h.wash:SetWidth(360)
  h.top = h:CreateTexture(nil, "BORDER"); h.top:SetPoint("TOPLEFT", 8, -1); h.top:SetPoint("TOPRIGHT", -8, -1); h.top:SetHeight(2)
  h.anchor = CreateFrame("Frame", nil, h); h.anchor:SetSize(8, 8); h.anchor:SetPoint("CENTER", h, "LEFT", 50, 0)
  h.discs = {}
  for i, o in ipairs({ { 96, .08, 2.4 }, { 78, .12, 1.9 }, { 62, .18, 1.5 } }) do
    local t = h:CreateTexture(nil, "ARTWORK", nil, i); t:SetSize(o[1], o[1]); t:SetPoint("CENTER", h.anchor, "CENTER"); if t.SetBlendMode then t:SetBlendMode("ADD") end
    t.a = o[2]; if round(t) then pulse(t, .45, 1, o[3]) else t.off = true; t:Hide() end
    h.discs[i] = t
  end
  h.ico = h:CreateTexture(nil, "OVERLAY"); h.ico:SetSize(48, 48); h.ico:SetPoint("CENTER", h.anchor, "CENTER"); h.icoRound = round(h.ico)
  h.t = big(h, "GameFontNormalHuge", 22); h.s = big(h, "GameFontHighlightSmall")
  h.chips = {}
  h.track = ns.Window.RTex(h, "BORDER", 1, "card"); h.track:SetHeight(12)
  h.fill = h:CreateTexture(nil, "ARTWORK", nil, 5); h.fill:SetHeight(8)
  h.spark = h:CreateTexture(nil, "OVERLAY", nil, 6); h.spark:SetTexture("Interface\\CastingBar\\UI-CastingBar-Spark"); if h.spark.SetBlendMode then h.spark:SetBlendMode("ADD") end h.spark:SetSize(20, 28)
  h.bl = big(h, "GameFontHighlightSmall"); h.br = big(h, "GameFontDisableSmall"); h.br:SetJustifyH("RIGHT")
  return h
end
local function paintHero(r, e, W, rgb)
  local h = heroOf(r); local c = e.tint or rgb; h:Show()
  h.bg:SetColorTexture(ns.Theme.C("panel"))
  ns.Window.Grad(h.wash, "H", c[1], c[2], c[3], .20, c[1], c[2], c[3], 0); ns.Window.Grad(h.top, "H", c[1], c[2], c[3], .95, c[1], c[2], c[3], 0)
  for _, d in ipairs(h.discs) do if not d.off then d:SetColorTexture(c[1], c[2], c[3], d.a) end end
  h.ico:SetShown(e.icon ~= nil); if e.icon then h.ico:SetTexture(e.icon); if not h.icoRound then h.ico:SetTexCoord(.08, .92, .08, .92) end end
  local hasBar = type(e.bar) == "number"
  local tx = e.icon and 100 or 16
  h.t:ClearAllPoints(); h.t:SetPoint("TOPLEFT", tx, hasBar and -12 or -22); h.t:SetText(e.a or ""); h.t:SetTextColor(1, 1, 1)
  h.s:ClearAllPoints(); h.s:SetPoint("TOPLEFT", tx + 2, hasBar and -40 or -52); h.s:SetHeight(18); if h.s.SetJustifyV then h.s:SetJustifyV("TOP") end; h.s:SetText(e.b or ""); h.s:SetTextColor(ns.Theme.C("dim"))
  local chips = e.chips or {}; local n = math.min(4, #chips); local cw = 104
  for i = 1, n do
    local f = h.chips[i]
    if not f then
      f = CreateFrame("Frame", nil, h); h.chips[i] = f; f:SetSize(cw - 6, 46)
      f.bg = ns.Window.RTex(f, "BORDER", 2, "card"); f.bg:SetAllPoints(); f.bg:SetColorTexture(0, 0, 0, .28)
      f.edge = f:CreateTexture(nil, "ARTWORK"); f.edge:SetPoint("TOPLEFT", 6, -1); f.edge:SetPoint("TOPRIGHT", -6, -1); f.edge:SetHeight(2)
      f.l = big(f, "GameFontDisableSmall"); f.l:SetPoint("TOP", 0, -8); f.l:SetJustifyH("CENTER"); f.v = big(f, "GameFontHighlight"); f.v:SetPoint("BOTTOM", 0, 8); f.v:SetJustifyH("CENTER")
      f:EnableMouse(true)
      f:SetScript("OnEnter", function(sf) if sf.tipT and GameTooltip then GameTooltip:SetOwner(sf, "ANCHOR_TOP"); GameTooltip:SetText(tostring(sf.tipT[1] or ""), 1, .82, .3); for j = 2, #sf.tipT do GameTooltip:AddLine(tostring(sf.tipT[j]), .85, .85, .85, true) end GameTooltip:Show() end end)
      f:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
      f:SetScript("OnMouseUp", function(sf) if sf.fn then sf.fn() end end)      -- a chip can be clicked: chips[i][5]
    end
    local cc = chips[i][3] or c; f.fn = chips[i][5]
    f:ClearAllPoints(); f:SetPoint("TOPRIGHT", -10 - (n - i) * cw, hasBar and -10 or -26); f.l:SetText(tostring(chips[i][1] or ""):upper()); f.v:SetText(tostring(chips[i][2] or "")); f.edge:SetColorTexture(cc[1], cc[2], cc[3], .95); f.tipT = chips[i][4]; f:Show()
  end
  for i = n + 1, #h.chips do h.chips[i]:Hide() end
  h.t:SetWidth(math.max(80, W - tx - n * cw - 24)); h.s:SetWidth(math.max(80, W - tx - n * cw - 24))
  h.track:SetShown(hasBar); h.fill:SetShown(hasBar); h.spark:SetShown(hasBar); h.bl:SetShown(hasBar); h.br:SetShown(hasBar)
  if hasBar then
    local bw = W - tx - 22; local p = math.max(0, math.min(1, e.bar))
    h.track:ClearAllPoints(); h.track:SetPoint("BOTTOMLEFT", tx, 22); h.track:SetWidth(bw); h.track:SetColorTexture(0, 0, 0, .35)
    h.fill:ClearAllPoints(); h.fill:SetPoint("LEFT", h.track, "LEFT", 2, 0); h.fill:SetWidth(math.max(2, (bw - 4) * p)); ns.Window.Grad(h.fill, "H", c[1] * .7, c[2] * .7, c[3] * .7, 1, math.min(1, c[1] * 1.15), math.min(1, c[2] * 1.15), math.min(1, c[3] * 1.15), 1)
    h.spark:ClearAllPoints(); h.spark:SetPoint("CENTER", h.fill, "RIGHT", 0, 0)
    h.bl:ClearAllPoints(); h.bl:SetPoint("BOTTOMLEFT", tx + 2, 6); h.bl:SetText(e.barl or (math.floor(p * 100) .. "%")); h.br:ClearAllPoints(); h.br:SetPoint("BOTTOMRIGHT", -14, 6); h.br:SetText(e.barr or "")
  end
end

-- any page can show the banner in a frame of its own: PL.Hero(holder frame, { icon, a, b, chips, bar, barl, barr, tint }, width, {r,g,b})
function PL.Hero(holder, e, w, rgb) paintHero(holder, e, w, rgb or { ns.Theme.C("accent") }) end

-- 5.0.769: a feature page whose list has no banner of its own gets one made from the list: how many entries (in the page's own word), what the feature is for in
-- one line, and a chip for each of its first three groups with how many it holds. A short list (fewer than 4 entries) stays as it is.
local NOUN = { account = "item", collector = "record", mail = "letter", stats = "number", profiles = "profile", track = "material", dropup = "upgrade", loot = "drop", party = "member",
  custom = "reminder", gear = "item", talents = "talent", bestfor = "pick", coach = "tip", improve = "idea", legacy = "perk", combat = "record", trainer = "spell", vendor = "item",
  crafts = "craft", worth = "creature", ledger = "entry", history = "player", fish = "catch", upgrades = "upgrade", wanted = "item", thanks = "player", tames = "pet" }
function PL.Banner(key, d, rows)
  if type(rows) ~= "table" or #rows == 0 or rows[1].hero or rows[1].empty then return rows end
  local n, secs, cur = 0, {}, nil
  for _, e in ipairs(rows) do
    if e.head then cur = { (tostring(e.a or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")), 0 }; secs[#secs + 1] = cur
    elseif not e.embed and not (e.dim and not e.b) then n = n + 1; if cur then cur[2] = cur[2] + 1 end end
  end
  if n < 4 then return rows end
  local noun = NOUN[key] or "line"
  local chips = {}
  for _, sc in ipairs(secs) do
    if sc[2] > 0 and #chips < 3 then local lab = sc[1]:match("^(%S+%s?%S*)") or sc[1]; if #lab > 12 then lab = sc[1]:match("^(%S+)") or lab end
      chips[#chips + 1] = { lab:sub(1, 12), tostring(sc[2]), nil, { sc[1], sc[2] .. " in this group." } } end
  end
  local ft = ns.FeatureText and ns.FeatureText[key]
  local out = { { hero = true, h = 100, icon = type(d) == "table" and d.icon or nil, a = n .. " " .. noun .. (n == 1 and "" or (noun:sub(-1) == "y" and noun ~= "key" and "" or "s")),
    b = type(ft) == "table" and type(ft[1]) == "string" and ft[1] or "", chips = chips } }
  if noun:sub(-1) == "y" and noun ~= "key" and n ~= 1 then out[1].a = n .. " " .. noun:sub(1, -2) .. "ies" end
  for _, e in ipairs(rows) do out[#out + 1] = e end
  return out
end

local function newRow(p)
  local r = CreateFrame("Frame", nil, p); r:SetHeight(RH); r:EnableMouse(true)
  r.bg = r:CreateTexture(nil, "BACKGROUND"); r.bg:SetAllPoints()
  r.ico = r:CreateTexture(nil, "ARTWORK"); r.ico:SetSize(RH - 4, RH - 4); r.ico:SetPoint("LEFT", 4, 0); r.ico:SetTexCoord(.07, .93, .07, .93)
  r.tag = r:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall"); r.tag:SetPoint("RIGHT", -6, 0); r.tag:SetJustifyH("RIGHT")
  r.a = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); r.a:SetJustifyH("LEFT"); r.a:SetWordWrap(false)
  r.b = r:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); r.b:SetJustifyH("LEFT"); r.b:SetWordWrap(false)
  r.dot = ns.Window.RTex(r, "ARTWORK", nil, "knob"); r.dot:SetSize(6, 6); r.dot:SetPoint("LEFT", 9, 0); r.dot:Hide()      -- a row without an icon starts with a small dot in the page's colour
  r.ln = r:CreateTexture(nil, "BORDER"); r.ln:SetHeight(1); r.ln:SetPoint("BOTTOMLEFT", 6, 0); r.ln:SetPoint("BOTTOMRIGHT", -6, 0); r.ln:Hide()
  r:HookScript("OnEnter", function(s) if s.e and not s.e.head and not s.e.card then s.bg:SetColorTexture(1, 1, 1, .07) end end); r:HookScript("OnLeave", function(s) if s.e and not s.e.head and not s.e.card then s.bg:SetColorTexture(1, 1, 1, s.e.hot and .12 or 0) end end)
  r.edge = r:CreateTexture(nil, "ARTWORK"); r.edge:SetWidth(3); r.edge:SetPoint("TOPLEFT", 0, 0); r.edge:SetPoint("BOTTOMLEFT", 0, 0); r.edge:Hide()
  r.barBg = r:CreateTexture(nil, "ARTWORK"); r.barBg:SetHeight(4); r.barBg:Hide()
  r.barFg = r:CreateTexture(nil, "OVERLAY"); r.barFg:SetHeight(4); r.barFg:Hide()
  r:SetScript("OnEnter", function(s)
    local e = s.e; if not (e and GameTooltip and (e.tip or e.link or e.hint)) then return end
    GameTooltip:SetOwner(s, "ANCHOR_RIGHT")
    local tip = type(e.tip) == "string" and { e.tip } or e.tip
    if e.link then pcall(GameTooltip.SetHyperlink, GameTooltip, e.link) elseif tip then GameTooltip:SetText(tostring(tip[1] or ""), 1, 1, 1) end
    if tip then for j = (e.link and 1 or 2), #tip do GameTooltip:AddLine(tostring(tip[j]), .8, .85, .95, true) end end
    if e.hint then GameTooltip:AddLine(e.hint, .4, 1, .4, true) end
    GameTooltip:Show()
  end)
  r:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
  r:SetScript("OnMouseUp", function(s, btn) local e = s.e; if e and not e.head then if btn == "RightButton" and e.rclick then e.rclick() elseif btn ~= "RightButton" and e.click then e.click() end end end)
  return r
end

-- 5.0.441: rows can be taller (a character card is 40 px, a row with a bar 24) and carry a coloured edge, a tint and a progress bar; the list is laid out by the rows' own heights
-- a plain row whose text does not fit gets as many lines as it needs, instead of ending in "..."
local cur
local function tagW(e)      -- the room the word at the right needs, measured, at most 45% of the row (then it wraps)
  if not e.tag then return 4 end
  local W = cur and cur.w or 400; if e.tw and e.tww == W then return e.tw end
  local m = cur and cur.tmeas; if cur and not m then m = cur:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall"); m:SetAlpha(0); m:SetPoint("TOPLEFT"); cur.tmeas = m end
  local n = 0; if m then if ns.Fonts and ns.Fonts.Skin then pcall(ns.Fonts.Skin, m) end; m:SetWidth(0); m:SetText(tostring(e.tag)); n = tonumber(m:GetStringWidth()) or 0; m:SetText("") end
  e.tw, e.tww = 14 + math.min(math.floor(W * .45), math.ceil(n)), W; return e.tw
end
local function tall(e)
  local W = cur and cur.w or 400; if e.mw == W then return e.mh end
  local m = cur.meas; if not m then m = cur:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); m:SetWordWrap(true); m:SetAlpha(0); m:SetPoint("TOPLEFT"); cur.meas = m end
  local function hh(font, t, w) m:SetFontObject(font); if ns.Fonts and ns.Fonts.Skin then pcall(ns.Fonts.Skin, m) end; m:SetWidth(math.max(20, w)); m:SetText(tostring(t or "")); return tonumber(m:GetStringHeight()) or 0 end
  local ix = RH + 6; local aw = math.floor(W * (cur.split or .5))
  local h = hh("GameFontHighlightSmall", e.a, e.b and (aw - ix) or (W - 20 - ix - (e.tag and tagW(e) or 0)))
  if e.b then h = math.max(h, hh("GameFontDisableSmall", e.b, W - 8 - aw - 8 - tagW(e))) end
  m:SetText(""); e.mw, e.mh = W, h > 34 and math.ceil(h) + 18 or h > 18 and math.ceil(h) + 12 or RH; return e.mh      -- a row of three lines or more gets more air above and below
end
local function hOf(e) return e and (e.empty and 64 or e.h or (e.head and HH) or (e.card and 48 or (e.bar and 28 or (not e.head and cur and tall(e) or RH)))) or RH end
local function fitFrom(list, off, avail)
  local y, n = 0, 0
  for k = off, #list do local h = hOf(list[k]) + (list[k].gap or 0) + ((k > off and list[k].head) and GAP or 0); if y + h > avail and n > 0 then break end y = y + h; n = n + 1 end
  return n
end
function PL.Paint(box)
  local list = box.list or {}; cur = box
  if box.splitFor ~= list then box.splitFor, box.split = list, nil; for _, e in ipairs(list) do if not (e.card or e.bar or e.head) and #tostring(e.b or "") > 60 then box.split = .32; break end end end      -- a list of explanations gives them the wide column
  local avail = (box.hh or 200) - 14
  if box.embed then box.embed:Hide(); box.embed = nil end
  local maxOff = 0
  for o = #list, 1, -1 do if fitFrom(list, o, avail) >= (#list - o + 1) then maxOff = o - 1 else break end end
  box.off = math.max(0, math.min(box.off or 0, maxOff))
  local y, i = 2, 0
  -- 5.0.751: every heading and its rows sit on one rounded card, like the Character and Equipment cards on the Me page
  box.pan = box.pan or {}; local np, top0 = 0, nil
  local rgb = box.rgb or { ns.Theme.C("accent") }
  local function close(to) if not top0 then return end np = np + 1; local p = box.pan[np]; if not p then p = ns.Window.RTex(box, "BACKGROUND", -4, "card"); box.pan[np] = p end
    p:ClearAllPoints(); p:SetPoint("TOPLEFT", box, "TOPLEFT", 0, -top0); p:SetSize(box.w or 400, math.max(8, to - top0 + 4)); p:SetColorTexture(ns.Theme.C("panel")); p:Show(); top0 = nil end
  for k = box.off + 1, #list do
    local e = list[k]; local h = hOf(e)
    if e.head and i > 0 then close(y); y = y + GAP end
    if y + h > avail + 2 and i > 0 then if e.head then y = y - GAP end break end
    if e.card or e.embed or e.hero then close(y) elseif not top0 then top0 = y - 2 end
    i = i + 1
    local r = box.pool[i]; if not r then r = newRow(box); box.pool[i] = r end
    r:SetHeight(h); r:ClearAllPoints(); r:SetPoint("TOPLEFT", box, "TOPLEFT", 4, -y); r:SetPoint("RIGHT", box, "RIGHT", -4, 0)
    r.e = e; y = y + h + (e.gap or 0)
    local W = (box.w or 400)
    r:Show()
    local isz = e.card and 28 or math.min(RH - 4 + (e.bar and 8 or 0), h - 4); local wr = not (e.card or e.head or e.bar or e.h); r.a:SetWordWrap(wr); r.b:SetWordWrap(wr)
    local ix = e.icon and (isz + 10) or 8
    if e.embed then      -- 5.0.702: a frame of its own in the list (the paperdoll of a character); only tall as the row says
      local ok, fr = pcall(e.embed, r, W - 8); if ok and fr then fr:ClearAllPoints(); fr:SetPoint("TOPLEFT", r, "TOPLEFT", 0, 0); box.embed = fr elseif not ok then ns.Err("list row", fr) end
    end
    r.ico:SetShown(e.icon ~= nil); r.ico:ClearAllPoints(); r.ico:SetSize(isz, isz)
    if e.icon then r.ico:SetTexture(e.icon); if e.card then r.ico:SetPoint("LEFT", 8, 0) else r.ico:SetPoint("LEFT", 4, e.bar and 4 or 0) end end
    if e.card then ix = e.icon and 44 or 10 end
    r.tag:ClearAllPoints(); if e.card then r.tag:SetPoint("TOPRIGHT", -8, -7) else r.tag:SetPoint("RIGHT", -6, e.bar and 4 or 0) end
    r.tag:SetWidth(e.tag and tagW(e) - 8 or 0); r.tag:SetWordWrap(false); r.tag:SetText(e.tag or ""); if e.tagc then r.tag:SetTextColor(e.tagc[1], e.tagc[2], e.tagc[3]) else r.tag:SetTextColor(1, .82, 0) end
    r.a:ClearAllPoints(); r.b:ClearAllPoints()
    r.edge:Hide(); r.barBg:Hide(); r.barFg:Hide(); r.ln:SetHeight(1); r.ln:Hide(); r.dot:Hide(); r.a:SetJustifyH("LEFT"); r.b:SetJustifyH("LEFT")
    if not (e.head or e.card or e.embed or e.icon or e.empty) then ix = isz + 10; if not e.none then r.dot:SetColorTexture(rgb[1], rgb[2], rgb[3], e.dim and .35 or .75); r.dot:Show() end end
    if list[k + 1] and not (e.head or e.card or e.embed or e.empty or list[k + 1].head or list[k + 1].card or list[k + 1].embed) then r.ln:SetColorTexture(1, 1, 1, .05); r.ln:Show() end
    if r.hero then r.hero:Hide() end
    if r.cbg then r.cbg:Hide(); r.ring:Hide(); r.cpan:Hide() end
    if r.rule then r.rule:Hide() end
    if r.meter then r.meter:Hide() end
    if e.hero then
      r.ico:Hide(); r.dot:Hide(); r.ln:Hide(); r.tag:SetText(""); r.a:SetText(""); r.b:SetText(""); r.bg:SetColorTexture(0, 0, 0, 0)
      paintHero(r, e, W - 8, rgb)
    elseif e.head then
      -- a heading: its name in the page's colour over a thick rule
      r.a:SetPoint("LEFT", 8, 2); r.a:SetWidth(W - 90); r.ico:Hide(); r.tag:SetText(""); r.a:SetFontObject("GameFontNormal")
      r.a:SetText(((e.a or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))); r.a:SetTextColor(rgb[1], rgb[2], rgb[3]); r.bg:SetColorTexture(0, 0, 0, 0)
      r.b:SetFontObject("GameFontDisableSmall"); r.b:SetText(e.b or ""); r.b:SetTextColor(ns.Theme.C("dim")); r.b:SetWidth(76); r.b:SetPoint("RIGHT", -8, 2); r.b:SetJustifyH("RIGHT")
      if not r.rule then r.rule = r:CreateTexture(nil, "BORDER"); r.rule:SetHeight(2); r.rule:SetPoint("BOTTOMLEFT", 6, 0); r.rule:SetPoint("BOTTOMRIGHT", -6, 0) end      -- the rule fades out to the right
      ns.Window.Grad(r.rule, "H", rgb[1], rgb[2], rgb[3], .9, rgb[1], rgb[2], rgb[3], .05); r.rule:Show(); r.ln:Hide()
    elseif e.empty then      -- the whole page has nothing to show: one calm card, never a lone line of text
      r.ico:SetSize(30, 30); r.ico:ClearAllPoints(); r.ico:SetPoint("LEFT", 14, 0); if box.icon then r.ico:SetTexture(box.icon) end; r.ico:SetShown(box.icon ~= nil)
      local tx = box.icon and 56 or 14; r.bg:SetColorTexture(0, 0, 0, 0); r.tag:SetText("")
      r.a:SetFontObject("GameFontNormal"); r.a:SetTextColor(ns.Theme.C("text")); r.a:SetPoint("TOPLEFT", tx, -14); r.a:SetWidth(W - tx - 14); r.a:SetText(e.a or "")
      r.b:SetFontObject("GameFontDisableSmall"); r.b:SetTextColor(ns.Theme.C("dim")); r.b:SetPoint("TOPLEFT", tx, -33); r.b:SetWidth(W - tx - 14); r.b:SetText(e.b or "It fills in by itself while you play.")
    elseif e.card then
      local c = e.tint or { .6, .6, .7 }
      -- 5.0.764: a card is a rounded panel with a wash of its colour fading to the right, and a soft glow behind its picture
      if not r.cbg then
        r.cpan = ns.Window.RTex(r, "BACKGROUND", 1, "card"); r.cpan:SetPoint("TOPLEFT", 0, -1); r.cpan:SetPoint("BOTTOMRIGHT", 0, 1)
        r.cbg = r:CreateTexture(nil, "BACKGROUND", nil, 2); r.cbg:SetPoint("TOPLEFT", 3, -3); r.cbg:SetPoint("BOTTOMLEFT", 3, 3)
        r.ring = r:CreateTexture(nil, "ARTWORK", nil, -1); r.ring:SetTexture("Interface\\Buttons\\UI-ActionButton-Border"); if r.ring.SetBlendMode then r.ring:SetBlendMode("ADD") end
      end
      r.cpan:SetColorTexture(ns.Theme.C("panel")); r.cpan:Show()
      r.cbg:SetWidth(math.min(420, W * .6)); ns.Window.Grad(r.cbg, "H", c[1], c[2], c[3], .24, c[1], c[2], c[3], 0); r.cbg:Show()
      r.bg:SetColorTexture(0, 0, 0, 0); r.edge:SetColorTexture(c[1], c[2], c[3], .95); r.edge:Show()
      if e.icon then r.ico:SetSize(32, 32); r.ico:ClearAllPoints(); r.ico:SetPoint("LEFT", 10, 0); r.ring:SetSize(60, 60); r.ring:ClearAllPoints(); r.ring:SetPoint("CENTER", r.ico, "CENTER"); if r.ring.SetVertexColor then r.ring:SetVertexColor(c[1], c[2], c[3], .7) end r.ring:Show(); ix = 52 end
      r.tag:SetFontObject("GameFontNormal"); r.tag:SetWidth(0)
      r.a:SetFontObject("GameFontNormal"); r.a:SetPoint("TOPLEFT", ix, -8); r.a:SetWidth(W - ix - 130); r.a:SetText((e.c or "") .. (e.a or "") .. (e.c and "|r" or ""))
      r.b:SetFontObject("GameFontDisableSmall"); r.b:SetTextColor(ns.Theme.C("dim")); r.b:SetPoint("TOPLEFT", ix, -25); r.b:SetWidth(W - ix - 16); r.b:SetText((e.bc or "") .. (e.b or "") .. (e.bc and "|r" or ""))
      if e.bar then
        r.barBg:ClearAllPoints(); r.barBg:SetPoint("BOTTOMLEFT", ix, 5); r.barBg:SetWidth(W - ix - 16); r.barBg:SetHeight(4); r.barBg:SetColorTexture(1, 1, 1, .10); r.barBg:Show()
        r.barFg:ClearAllPoints(); r.barFg:SetPoint("BOTTOMLEFT", ix, 5); r.barFg:SetWidth(math.max(1, (W - ix - 16) * math.max(0, math.min(1, e.bar)))); r.barFg:SetColorTexture(c[1], c[2], c[3], 1); r.barFg:Show()
      end
    else
      local aw = math.floor(W * (box.split or .5))
      r.a:SetFontObject("GameFontHighlightSmall"); r.b:SetFontObject("GameFontDisableSmall"); r.b:SetTextColor(ns.Theme.C("dim"))
      r.a:SetPoint("LEFT", ix, e.bar and 4 or 0); r.a:SetWidth(e.b and (aw - ix) or (W - 20 - ix - (e.tag and tagW(e) or 0))); r.a:SetText(e.dim and ("|cff9a9a9a" .. e.a .. "|r") or ((e.c or "") .. e.a .. (e.c and "|r" or "")))
      r.b:SetPoint("LEFT", aw + 8, e.bar and 4 or 0); if wr then r.b:SetWidth(math.max(20, W - 8 - aw - 8 - tagW(e))) else r.b:SetWidth(0); r.b:SetPoint("RIGHT", -tagW(e), e.bar and 4 or 0) end; r.b:SetText((e.bc or e.c or "") .. (e.b or "") .. ((e.bc or e.c) and "|r" or ""))
      r.bg:SetColorTexture(1, 1, 1, e.hot and .12 or 0); r.a:SetTextColor(ns.Theme.C("text")); r.tag:SetFontObject("GameFontNormalSmall")
      if e.meter then
        if not r.meter then r.meter = r:CreateTexture(nil, "BACKGROUND", nil, 1); r.meter:SetPoint("TOPLEFT", 0, -1); r.meter:SetPoint("BOTTOMLEFT", 0, 1) end
        local mc = e.meter[2] or rgb
        r.meter:SetWidth(math.max(2, (W - 8) * math.max(0, math.min(1, tonumber(e.meter[1]) or 0)))); ns.Window.Grad(r.meter, "H", mc[1], mc[2], mc[3], .04, mc[1], mc[2], mc[3], .28); r.meter:Show()
      end
      if box.short and e.b and not e.bar then r.b:SetJustifyH("RIGHT"); if wr then r.b:SetWidth(math.max(20, W - 24 - aw - tagW(e))) end end
      if e.bar then
        local c = e.barc or { .6, .6, .8 }
        r.barBg:ClearAllPoints(); r.barBg:SetPoint("BOTTOMLEFT", ix, 3); r.barBg:SetPoint("BOTTOMRIGHT", -8, 3); r.barBg:SetColorTexture(1, 1, 1, .10); r.barBg:Show()
        r.barFg:ClearAllPoints(); r.barFg:SetPoint("BOTTOMLEFT", ix, 3); r.barFg:SetWidth(math.max(1, (W - ix - 8) * math.max(0, math.min(1, e.bar)))); r.barFg:SetColorTexture(c[1], c[2], c[3], 1); r.barFg:Show()
      end
    end
  end
  close(y); for k = np + 1, #box.pan do box.pan[k]:Hide() end
  for k = i + 1, #box.pool do box.pool[k]:Hide() end
  box.n = i
  box.count:SetText(#list > i and ("%d-%d of %d"):format(box.off + 1, math.min(#list, box.off + i), #list) or "")
end

-- place the list inside parent mp: left x, top y (negative), width w, height h; rows is the list of { a, b, head, tip }
function PL.Show(mp, rows, y, w, h)
  local box = mp.plist
  if not box then
    box = CreateFrame("Frame", nil, mp); box.pool = {}; box:EnableMouseWheel(true)
    box.count = box:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); box.count:SetPoint("BOTTOMRIGHT", -6, 2)
    box:SetScript("OnMouseWheel", function(s, d) s.off = (s.off or 0) - d * 2; PL.Paint(s) end)
    mp.plist = box
  end
  box:ClearAllPoints(); box:SetPoint("TOPLEFT", mp, "TOPLEFT", 0, y); box:SetSize(w, h)
  -- a heading with nothing under it says so; a page that is one lone heading is an empty page
  local out = {}
  for i, e in ipairs(rows) do
    local nx = rows[i + 1]
    -- a long heading with nothing of its own under it is a remark ("Last scan 13 days ago"): it is written as one
    if e.head and not e.embed and #rows > 1 and (nx == nil or nx.head) and #tostring(e.a or "") > 28 then e = { a = (tostring(e.a):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")), dim = true } end
    out[#out + 1] = e
    if e.head and not e.embed and (nx == nil or nx.head) then if #rows == 1 then out[1] = { empty = true, a = e.a, b = e.hint } else out[#out + 1] = { a = "Nothing here right now", dim = true, none = true } end end
  end
  out.first = rows.first; rows = out
  local short = true; for _, e in ipairs(rows) do if e.b and not e.head and not e.card and not e.empty and #(tostring(e.b):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) > 26 then short = false end end
  box.short, box.rgb, box.icon = short, mp.rgb, mp.icon      -- short values stand in one line at the right edge
  box.w, box.hh, box.list, box.off = w, h, rows, math.max(0, (rows.first or 1) - 1); box:Show(); PL.Paint(box)
end
function PL.Hide(mp) if mp.plist then mp.plist:Hide() end end
ns.Mark("UI/PageList")

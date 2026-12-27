-- PageList: the main content of a feature page as a real list on the page (rows like the feature's own window: heading rows, label ... value, hover for details, mouse wheel scrolls).
-- It reads the same text the page providers (PageText.lua) already give: a line starting with the gold heading colour is a heading, "label  value" in grey is a label and a value.
local ns = AzerothMentor5NS
local PL = {}
ns.PageList = PL
local RH = 20

function PL.Rows(txt)
  local rows = {}
  for line in tostring(txt):gmatch("[^\n]+") do
    local h = line:match("^|cffe0c070(.-)|r$")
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

local function newRow(p)
  local r = CreateFrame("Frame", nil, p); r:SetHeight(RH); r:EnableMouse(true)
  r.bg = r:CreateTexture(nil, "BACKGROUND"); r.bg:SetAllPoints()
  r.ico = r:CreateTexture(nil, "ARTWORK"); r.ico:SetSize(RH - 4, RH - 4); r.ico:SetPoint("LEFT", 4, 0); r.ico:SetTexCoord(.07, .93, .07, .93)
  r.tag = r:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall"); r.tag:SetPoint("RIGHT", -6, 0); r.tag:SetJustifyH("RIGHT")
  r.a = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); r.a:SetJustifyH("LEFT"); r.a:SetWordWrap(false)
  r.b = r:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); r.b:SetJustifyH("LEFT"); r.b:SetWordWrap(false)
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
  local ix = e.icon and (RH + 6) or 8; local aw = math.floor(W * (cur.split or .5))
  local h = hh("GameFontHighlightSmall", e.a, e.b and (aw - ix) or (W - 20 - ix - (e.tag and tagW(e) or 0)))
  if e.b then h = math.max(h, hh("GameFontDisableSmall", e.b, W - 8 - aw - 8 - tagW(e))) end
  m:SetText(""); e.mw, e.mh = W, h > 16 and math.ceil(h) + 10 or RH; return e.mh
end
local function hOf(e) return e and (e.h or (e.card and 40 or (e.bar and 28 or (not e.head and cur and tall(e) or RH)))) or RH end
local function fitFrom(list, off, avail)
  local y, n = 0, 0
  for k = off, #list do local h = hOf(list[k]) + (list[k].gap or 0); if y + h > avail and n > 0 then break end y = y + h; n = n + 1 end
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
  local y, i = 0, 0
  for k = box.off + 1, #list do
    local e = list[k]; local h = hOf(e)
    if y + h > avail and i > 0 then break end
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
    r.edge:Hide(); r.barBg:Hide(); r.barFg:Hide()
    if e.head then
      r.a:SetPoint("LEFT", 8, 0); r.a:SetWidth(W - 20); r.ico:Hide(); r.tag:SetText(""); r.a:SetFontObject("GameFontHighlightSmall")
      r.a:SetText("|cffffd24d" .. (e.a or "") .. "|r"); r.b:SetText(""); r.bg:SetColorTexture(1, 1, 1, .08)
    elseif e.card then
      local c = e.tint or { .6, .6, .7 }
      r.bg:SetColorTexture(c[1], c[2], c[3], .10); r.edge:SetColorTexture(c[1], c[2], c[3], .9); r.edge:Show()
      r.a:SetFontObject("GameFontNormal"); r.a:SetPoint("TOPLEFT", ix, -6); r.a:SetWidth(W - ix - 120); r.a:SetText((e.c or "") .. (e.a or "") .. (e.c and "|r" or ""))
      r.b:SetFontObject("GameFontDisableSmall"); r.b:SetTextColor(ns.Theme.C("dim")); r.b:SetPoint("TOPLEFT", ix, -22); r.b:SetWidth(W - ix - 16); r.b:SetText((e.bc or "") .. (e.b or "") .. (e.bc and "|r" or ""))
      if e.bar then
        r.barBg:ClearAllPoints(); r.barBg:SetPoint("BOTTOMLEFT", ix, 4); r.barBg:SetWidth(W - ix - 16); r.barBg:SetColorTexture(1, 1, 1, .10); r.barBg:Show()
        r.barFg:ClearAllPoints(); r.barFg:SetPoint("BOTTOMLEFT", ix, 4); r.barFg:SetWidth(math.max(1, (W - ix - 16) * math.max(0, math.min(1, e.bar)))); r.barFg:SetColorTexture(c[1], c[2], c[3], 1); r.barFg:Show()
      end
    else
      local aw = math.floor(W * (box.split or .5))
      r.a:SetFontObject("GameFontHighlightSmall"); r.b:SetFontObject("GameFontDisableSmall"); r.b:SetTextColor(ns.Theme.C("dim"))
      r.a:SetPoint("LEFT", ix, e.bar and 4 or 0); r.a:SetWidth(e.b and (aw - ix) or (W - 20 - ix - (e.tag and tagW(e) or 0))); r.a:SetText(e.dim and ("|cff9a9a9a" .. e.a .. "|r") or ((e.c or "") .. e.a .. (e.c and "|r" or "")))
      r.b:SetPoint("LEFT", aw + 8, e.bar and 4 or 0); if wr then r.b:SetWidth(math.max(20, W - 8 - aw - 8 - tagW(e))) else r.b:SetWidth(0); r.b:SetPoint("RIGHT", -tagW(e), e.bar and 4 or 0) end; r.b:SetText((e.bc or e.c or "") .. (e.b or "") .. ((e.bc or e.c) and "|r" or ""))
      r.bg:SetColorTexture(1, 1, 1, e.hot and .14 or ((i % 2 == 0) and .04 or 0))
      if e.bar then
        local c = e.barc or { .6, .6, .8 }
        r.barBg:ClearAllPoints(); r.barBg:SetPoint("BOTTOMLEFT", ix, 3); r.barBg:SetPoint("BOTTOMRIGHT", -8, 3); r.barBg:SetColorTexture(1, 1, 1, .10); r.barBg:Show()
        r.barFg:ClearAllPoints(); r.barFg:SetPoint("BOTTOMLEFT", ix, 3); r.barFg:SetWidth(math.max(1, (W - ix - 8) * math.max(0, math.min(1, e.bar)))); r.barFg:SetColorTexture(c[1], c[2], c[3], 1); r.barFg:Show()
      end
    end
  end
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
  box.w, box.hh, box.list, box.off = w, h, rows, math.max(0, (rows.first or 1) - 1); box:Show(); PL.Paint(box)
end
function PL.Hide(mp) if mp.plist then mp.plist:Hide() end end
ns.Mark("UI/PageList")

-- Preview: the live preview window beside a settings page. A module hands in a draw function that uses the REAL code of the thing it shows
-- (for a tooltip: the same provider that adds the lines in game), so what you see is what you get. The window fits its content (auto-fit width, default on).
--   ns.Preview.Show("tips", "Tooltip preview", function(p) p:Tooltip({ { "Worn Dagger" }, { "Upgrade +12%", .3, 1, .4 } }) end)
--   p:Text(x, y, str, r, g, b)   p:Icon(x, y, size, texture)   p:Box(x, y, w, h, r, g, b, a)   p:Tooltip(lines)  (lines = { { text, r, g, b } ... })
-- ns.Preview.Refresh() redraws the open preview; Settings changes call it.
local ns = AzerothMentor5NS
local P = {}
ns.Preview = P
local W = ns.Window

local function reset(f) for _, x in ipairs(f.am5plates or f.body and f.body.am5plates or {}) do x:Hide() end f.pool = f.pool or { fs = {}, tex = {} }; f.nfs, f.ntex = 0, 0; for _, s in ipairs(f.pool.fs) do s:Hide() end for _, t in ipairs(f.pool.tex) do t:Hide() end f.maxW, f.maxH = 0, 0; f.nhv = 0; if f.pool.hv then for _, h in ipairs(f.pool.hv) do h:Hide() end end end
local api = {}
api.__index = api
local function grow(f, w, h) if w > f.maxW then f.maxW = w end if h > f.maxH then f.maxH = h end end
function api:Text(x, y, str, r, g, b, wrapW, just, font)
  local f = self.f; f.nfs = f.nfs + 1; local pool = f.pool
  local s = pool.fs[f.nfs]; if not s then s = f.body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); s:SetJustifyH("LEFT"); pool.fs[f.nfs] = s end
  s:SetFontObject(_G[font or "GameFontHighlightSmall"] or _G.GameFontHighlightSmall)      -- 5.0.356: a tooltip preview draws in the tooltip's own fonts
  s:ClearAllPoints(); s:SetPoint("TOPLEFT", x, -y); s:SetText(str or ""); s:SetTextColor(r or 1, g or 1, b or 1); s:SetWidth(wrapW or 0); s:SetJustifyH(just or "LEFT"); s:Show()      -- a pooled line forgot nothing before: it kept the width an earlier preview gave it, so lines showed as "A" and "B..." 
  local sw, sh = s:GetStringWidth(), s:GetStringHeight()
  -- 5.0.357: measure on a plain probe line that has only this font and text (the pooled line can still report the width of its last font, which put values touching their labels)
  local pr = pool.probe; if not pr then pr = f.body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); pr:SetAlpha(0); pool.probe = pr end
  pr:SetFontObject(_G[font or "GameFontHighlightSmall"] or _G.GameFontHighlightSmall); pr:SetWidth(0); pr:SetText(str or ""); local pw = pr:GetStringWidth(); if type(pw) == "number" and pw > 0 then sw = pw end
  if type(sw) ~= "number" then sw = #tostring(str) * 6 end
  if wrapW and wrapW > 0 and sw > wrapW then sw = wrapW end      -- a wrapped line is never wider than its wrap width (the game reports the unwrapped width, which made a long line stretch the whole window)
  if type(sh) ~= "number" then sh = 14 end
  grow(f, x + sw, y + sh); return sh, sw
end
function api:Box(x, y, w, h, r, g, b, a)
  local f = self.f; f.ntex = f.ntex + 1; local pool = f.pool
  local t = pool.tex[f.ntex]; if not t then t = f.body:CreateTexture(nil, "BACKGROUND"); pool.tex[f.ntex] = t end
  t:ClearAllPoints(); t:SetPoint("TOPLEFT", x, -y); t:SetSize(w, h); t:SetColorTexture(r or 0, g or 0, b or 0, a or 1); t:Show(); grow(f, x + w, y + h)
end
function api:Icon(x, y, size, tex)
  local f = self.f; f.ntex = f.ntex + 1; local pool = f.pool
  local t = pool.tex[f.ntex]; if not t then t = f.body:CreateTexture(nil, "ARTWORK"); pool.tex[f.ntex] = t end
  t:ClearAllPoints(); t:SetPoint("TOPLEFT", x, -y); t:SetSize(size, size); t:SetTexture(tex); t:SetVertexColor(1, 1, 1); if t.SetBlendMode then t:SetBlendMode("BLEND") end t:Show(); grow(f, x + size, y + size)
  return t      -- so a preview can tint it
end
-- 5.0.350: hover a sample and the game tooltip shows what the real thing says. lines = { { text, r, g, b }, ... } (the first is the title). Same tooltip the real icon gives.
function api:Hover(x, y, w, h, lines)
  local f = self.f; f.nhv = (f.nhv or 0) + 1; local pool = f.pool; pool.hv = pool.hv or {}
  local fr = pool.hv[f.nhv]
  if not fr then fr = CreateFrame("Frame", nil, f.body); fr:EnableMouse(true); pool.hv[f.nhv] = fr
    fr:SetScript("OnEnter", function(s) local GT = _G.GameTooltip; if not (GT and s.lines) then return end
      GT:SetOwner(s, "ANCHOR_RIGHT")
      for i, l in ipairs(s.lines) do if i == 1 then GT:SetText(l[1], l[2] or 1, l[3] or 1, l[4] or 1) else GT:AddLine(l[1], l[2] or .8, l[3] or .8, l[4] or .85, true) end end
      GT:Show() end)
    fr:SetScript("OnLeave", function() if _G.GameTooltip then GameTooltip:Hide() end end)
  end
  fr.lines = lines; fr:ClearAllPoints(); fr:SetPoint("TOPLEFT", f.body, "TOPLEFT", x, -y); fr:SetSize(w, h); fr:SetFrameLevel((f.body:GetFrameLevel() or 1) + 5); fr:Show()
end
-- a mock game tooltip: dark box, first line bigger
-- the game tooltip's real font sizes, so a preview line is as tall as a real one (5.0.356)
function P.TipSizes()
  local function sz(n) local o = _G[n]; local _, h = o and o.GetFont and o:GetFont(); return (type(h) == "number" and h > 0) and h or 12 end
  return sz("GameTooltipHeaderText"), sz("GameTooltipText")
end
-- a mock game tooltip: same fonts, same padding (10) and line spacing (2) as the real one; first line is the header font
function api:Tooltip(lines)
  local hs, ts = P.TipSizes()
  local y = 10
  local boxIdx = self.f.ntex + 1
  self:Box(0, 0, 10, 10, .06, .06, .1, .96)       -- sized after the text is placed
  local f = self.f; local startW = f.maxW
  for i, l in ipairs(lines) do
    local h = self:Text(10, y, l[1], l[2] or 1, l[3] or 1, l[4] or 1, 300, nil, i == 1 and "GameTooltipHeaderText" or "GameTooltipText")
    y = y + h + 2
  end
  local bw = math.min(340, math.max(100, f.maxW + 10))
  local t = f.pool.tex[boxIdx]; if t then t:SetSize(bw, y + 8) end
  grow(f, bw, y + 8)
end


-- 5.0.432: the game's own tooltip for an item link, shown beside the preview, so what you see is exactly what the game and Mentor's lines produce (fonts, border, colours)
function api:RealTip(link)
  local GT = _G.GameTooltip
  if not (GT and type(link) == "string") then return false end
  local host = self.f.body or self.f
  if not host.am5tipHook and host.HookScript then host.am5tipHook = true; host:HookScript("OnHide", function() if GT:GetOwner() == host then GT:Hide() end end) end
  GT:SetOwner(host, "ANCHOR_NONE"); GT:ClearAllPoints(); GT:SetPoint("TOPLEFT", host, "TOPRIGHT", 8, 0)
  local ok = pcall(GT.SetHyperlink, GT, link)
  if not ok then GT:Hide(); return false end
  GT:Show(); return true
end
function P.Draw()
  local f = P.win; if not f or not P.draw then return end
  reset(f)
  local p = setmetatable({ f = f }, api)
  local ok, e = pcall(P.draw, p); if not ok then ns.Err("preview " .. tostring(P.key), e) end
  f.contentW, f.contentH = math.max(180, f.maxW + 16), math.max(60, f.maxH + 16)
  f.fullH = f.contentH + 40
  f:Apply()
end
-- the same preview, drawn inside a settings panel: Capture runs a module's preview function and keeps the draw function instead of opening the window; DrawInto draws it in a host { body = frame }
function P.Capture(fn)
  P.capture = true
  local ok = pcall(fn)
  local c = P.capture; P.capture = nil
  if ok and type(c) == "table" then return c end
end
function P.DrawInto(host, drawFn)
  reset(host)
  local p = setmetatable({ f = host }, api)
  local ok, e = pcall(drawFn, p); if not ok then ns.Err("preview panel", e) end
  return host.maxW, host.maxH
end
-- the frame a moving preview should draw in: its own window while that is open, else the panel in Settings that shows it
function P.Body(key)
  if P.win and P.win:IsShown() and P.key == key then return P.win.body end
  local e = P.embed; if e and e.key == key and e.body:IsVisible() then return e.body end
end
function P.Show(key, title, drawFn)
  if P.capture then P.capture = { title = title, draw = drawFn, key = key }; return end
  local f = P.win
  if not f then
    f = W.New({ key = "preview", title = title or "Preview", w = 300, h = 160 })
    f.fitW = function(s) return s.contentW end          -- auto-fit width (default on, switch off in the ... options)
    P.win = f
  end
  P.key, P.draw = key, drawFn
  f.title:SetText(title or "Preview")
  f:Show(); f:Raise(); P.Draw()
end
function P.Refresh() if P.win and P.win:IsShown() then P.Draw() end end
ns.Mark("Core/Preview")

-- Look defaults (Dev mode): change the colour of any page, of the greeting card or of any tile on its own, and replace any icon, page by page.
--   Colours tab: Pages (the area colour: menu entry, page head, tiles of that page), the Hello card, and every tile painted so far.
--   Icons tab:   every icon painted so far (menu entries, tiles, rows). Pick a line glyph (line style) and / or a game icon (game style) for it.
-- Stored account-wide in look.col[id] and look.iconOv[id]; Defaults > Look carries both into ShippedDefaults.lua. Nothing runs while the windows are closed.
local ns = AzerothMentor5NS
local LD = {}
ns.LookDef = LD
local W = ns.Window
local ATLAS = "Interface\\AddOns\\AzerothMentor5_UI\\glyphs"
local ICONS = "Interface\\Icons\\"

local function look() AzerothMentor5DB = AzerothMentor5DB or {}; AzerothMentor5DB.look = AzerothMentor5DB.look or {}; return AzerothMentor5DB.look end
local function sh() ns.Load("ui"); return ns.Shell end
local function accLabel(k) for _, a in ipairs(ns.Theme.accents) do if a.key == k then return (a.label:gsub(" %(.*$", "")) end end return tostring(k) end
local function hex(k) local c = ns.Theme.AccentRGB(k); return ("|cff%02x%02x%02x"):format(math.floor(c[1] * 255 + .5), math.floor(c[2] * 255 + .5), math.floor(c[3] * 255 + .5)) end
local function redraw()
  local S = sh(); if S and S.win and S.Layout then pcall(S.Layout) end
  if LD.win and LD.win:IsShown() then LD.Fill() end
end
local function setTable(name, id, v)
  local L = look(); local t = L[name] or {}; t[id] = v
  if next(t) then L[name] = t else L[name] = nil end
  redraw()
end
function LD.SetColor(id, key) setTable("col", id, key) end
function LD.SetIcon(id, ov) if ov and not (ov.line or ov.game) then ov = nil end setTable("iconOv", id, ov) end
local function iconLabel(id)
  if id:find("^a:") then return "Page: " .. id:sub(3) end
  if id:find("^i:") then return "Tile: " .. id:sub(3) end
  return (id:match("([^\\/]+)$") or id)
end

-- ---------- the list window ----------
function LD.Rows()
  local S = sh(); local L = look(); local out = {}
  if not S then return out end
  if LD.tab == "icons" then
    local ids = {}
    for id in pairs(S.seenIcons or {}) do ids[#ids + 1] = id end
    table.sort(ids, function(a, b) return iconLabel(a):lower() < iconLabel(b):lower() end)
    out[#out + 1] = { head = true, a = "Every icon painted so far (open more pages to list more). Click one to change it." }
    for _, id in ipairs(ids) do
      local ov = L.iconOv and L.iconOv[id]; local seen = S.seenIcons[id]
      local txt = ov and ("|cff66ff80changed|r" .. (ov.line and ("  line " .. ov.line) or "") .. (ov.game and "  game" or "")) or "|cff9a9aa6default|r"
      out[#out + 1] = { a = iconLabel(id), b = txt, icon = (seen and type(seen.path) == "string" and seen.path:find("^Interface") and not seen.path:find("glyphs")) and seen.path or nil, tip = { iconLabel(id), "Click: pick another line glyph and / or game icon for it.", "Right-click: put the default back." }, click = function() LD.PickIcon(id) end, rclick = function() LD.SetIcon(id, nil) end }
    end
  else
    out[#out + 1] = { head = true, a = "Pages (the page colour, its menu entry and tiles)" }
    for _, a in ipairs(S.AREAS or {}) do
      local k = L.col and L.col[a.key]
      out[#out + 1] = { a = a.label, b = k and (hex(k) .. accLabel(k) .. "|r") or "|cff9a9aa6default|r", tip = { a.label, "Click: pick a colour for this whole page.", "Right-click: put the default back." }, click = function() LD.PickColor(a.key, a.label) end, rclick = function() LD.SetColor(a.key, nil) end }
    end
    out[#out + 1] = { head = true, a = "Cards and tiles (a tile's own colour wins over its page)" }
    local ids = {}
    for id, title in pairs(S.seenTiles or {}) do ids[#ids + 1] = { id = id, title = title } end
    table.sort(ids, function(a, b) return a.title:lower() < b.title:lower() end)
    for _, e in ipairs(ids) do
      local k = L.col and L.col[e.id]
      out[#out + 1] = { a = e.title, b = k and (hex(k) .. accLabel(k) .. "|r") or "|cff9a9aa6default|r", tip = { e.title, "Click: pick a colour for just this tile.", "Right-click: put the default back." }, click = function() LD.PickColor(e.id, e.title) end, rclick = function() LD.SetColor(e.id, nil) end }
    end
  end
  return out
end
function LD.Fill() if LD.win then LD.win:Set(LD.Rows()) end end
function LD.Show(tab)
  ns.Load("ui")
  LD.tab = tab or LD.tab or "colors"
  local f = LD.win
  if not f then
    f = ns.LineWin.New({ key = "lookdef", title = "Look defaults", w = 460, rows = 15, aw = 230, tabs = { { "colors", "Colours" }, { "icons", "Icons" } },
      onTab = function(k) LD.tab = k; LD.Fill() end, empty = "Open some pages first: every page, tile and icon is listed once it has been painted.",
      foot = { { "Reset all", function() local L = look(); if LD.tab == "icons" then L.iconOv = nil else L.col = nil end redraw() end }, { "Defaults", function() ns.Defaults.Show() end } } })
    LD.win = f
  end
  f.tab = LD.tab
  f:Show(); f:Raise(); LD.Fill()
end

-- ---------- the picker ----------
local CELL = 36
local function cellButton(parent, i)
  local b = CreateFrame("Button", nil, parent); b:SetSize(CELL, CELL)
  b.bg = W.fill(b, "BACKGROUND", "btn", 1); b.bg:SetAllPoints()
  b.t = b:CreateTexture(nil, "ARTWORK"); b.t:SetPoint("TOPLEFT", 3, -3); b.t:SetPoint("BOTTOMRIGHT", -3, 3)
  b:SetScript("OnEnter", function(s) if GameTooltip and s.tip then GameTooltip:SetOwner(s, "ANCHOR_RIGHT"); GameTooltip:SetText(s.tip); GameTooltip:Show() end end)
  b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
  b:SetScript("OnClick", function(s) if s.pick then s.pick() end end)
  return b
end
local function picker()
  local f = LD.pick
  if f then return f end
  f = W.New({ key = "lookpick", title = "Pick", w = 400, h = 360 })
  f.cells, f.btns = {}, {}
  f.bLine = W.Button(f.body, "Line icons", function() f.mode = "line"; LD.Paint() end, 96, 20); f.bLine:SetPoint("TOPLEFT", 0, 0)
  f.bGame = W.Button(f.body, "Game icons", function() f.mode = "game"; f.page = 1; LD.Paint() end, 96, 20); f.bGame:SetPoint("LEFT", f.bLine, "RIGHT", 4, 0)
  f.bClear = W.Button(f.body, "Default", function() if f.kind == "color" then LD.SetColor(f.id, nil) else local o = look().iconOv and look().iconOv[f.id]; if o then o = { line = o.line, game = o.game }; if f.mode == "line" then o.line = nil else o.game = nil end LD.SetIcon(f.id, o) end end LD.Paint() end, 80, 20); f.bClear:SetPoint("TOPRIGHT", -2, 0)
  f.prev = W.Button(f.body, "<", function() f.page = math.max(1, (f.page or 1) - 1); LD.Paint() end, 30, 20); f.prev:SetPoint("BOTTOMLEFT", 0, 0)
  f.next = W.Button(f.body, ">", function() f.page = (f.page or 1) + 1; LD.Paint() end, 30, 20); f.next:SetPoint("LEFT", f.prev, "RIGHT", 4, 0)
  f.pg = f.body:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); f.pg:SetPoint("LEFT", f.next, "RIGHT", 8, 0)
  local e = CreateFrame("EditBox", nil, f.body); e:SetAutoFocus(false); e:SetFontObject("GameFontHighlightSmall"); e:SetTextInsets(6, 6, 0, 0); e:SetHeight(22); e:SetWidth(180); e:SetMaxLetters(120)
  e.bg = W.fill(e, "BACKGROUND", "inset"); e.bg:SetAllPoints(); e:SetPoint("BOTTOMRIGHT", -2, 0)
  e.hint = e:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); e.hint:SetPoint("LEFT", 8, 0); e.hint:SetText("Icon name, path or file id + Enter")
  e:SetScript("OnTextChanged", function(s) s.hint:SetShown(s:GetText() == "") end)
  e:SetScript("OnEscapePressed", function(s) s:SetText(""); s:ClearFocus() end)
  e:SetScript("OnEnterPressed", function(s)
    local t = (s:GetText() or ""):gsub("^%s+", ""):gsub("%s+$", ""); s:ClearFocus()
    if t == "" then return end
    local v = tonumber(t) or (t:find("[\\/]") and t or (ICONS .. t))
    local o = look().iconOv and look().iconOv[f.id] or {}; LD.SetIcon(f.id, { line = o.line, game = v }); s:SetText(""); LD.Paint()
  end)
  f.edit = e
  LD.pick = f
  return f
end
local function macroIcons()
  if LD.macro then return LD.macro end
  local t = {}
  if _G.GetMacroIcons then pcall(_G.GetMacroIcons, t) end
  if #t == 0 and _G.GetLooseMacroIcons then pcall(_G.GetLooseMacroIcons, t) end
  for i, v in ipairs(t) do if type(v) == "string" and not v:find("[\\/]") then t[i] = ICONS .. v end end
  LD.macro = t; return t
end
function LD.Paint()
  local f = LD.pick; if not f then return end
  local L = look()
  local cols = 10
  local list = {}
  if f.kind == "color" then
    f.bLine:Hide(); f.bGame:Hide(); f.edit:Hide(); f.prev:Hide(); f.next:Hide(); f.pg:SetText("")
    local cur = L.col and L.col[f.id]
    for _, a in ipairs(ns.Theme.accents) do list[#list + 1] = { key = a.key, tip = a.label, color = ns.Theme.AccentRGB(a.key), on = cur == a.key, pick = function() LD.SetColor(f.id, a.key); LD.Paint() end } end
    cols = 6
  else
    f.bLine:Show(); f.bGame:Show(); f.edit:SetShown(f.mode == "game"); f.bLine:SetSelected(f.mode == "line"); f.bGame:SetSelected(f.mode == "game")
    local o = L.iconOv and L.iconOv[f.id] or {}
    if f.mode == "line" then
      f.prev:Hide(); f.next:Hide(); f.pg:SetText("")
      for i = 1, 24 do local x = (i - 1) % 8 / 8; local y = math.floor((i - 1) / 8) / 8
        list[#list + 1] = { tex = ATLAS, tc = { x, x + .125, y, y + .125 }, tip = "Line glyph " .. i, on = o.line == i, pick = function() local g = look().iconOv and look().iconOv[f.id] or {}; LD.SetIcon(f.id, { line = i, game = g.game }); LD.Paint() end } end
      cols = 8
    else
      local m = macroIcons(); local per = 40; local pages = math.max(1, math.ceil(#m / per))
      f.page = math.max(1, math.min(f.page or 1, pages))
      f.prev:Show(); f.next:Show(); f.pg:SetText(("Page %d of %d  (%d icons)"):format(f.page, pages, #m))
      for i = (f.page - 1) * per + 1, math.min(#m, f.page * per) do local v = m[i]
        list[#list + 1] = { tex = v, tc = { .08, .92, .08, .92 }, tip = tostring(v):match("([^\\/]+)$") or tostring(v), on = o.game == v, pick = function() local g = look().iconOv and look().iconOv[f.id] or {}; LD.SetIcon(f.id, { line = g.line, game = v }); LD.Paint() end } end
      cols = 8
    end
  end
  for i, e in ipairs(list) do
    local b = f.cells[i]; if not b then b = cellButton(f.body, i); f.cells[i] = b end
    b:ClearAllPoints(); b:SetPoint("TOPLEFT", ((i - 1) % cols) * (CELL + 4), -32 - math.floor((i - 1) / cols) * (CELL + 4))
    b.tip, b.pick = e.tip, e.pick
    if e.color then b.t:SetColorTexture(e.color[1], e.color[2], e.color[3], 1) else b.t:SetTexture(e.tex); b.t:SetTexCoord(e.tc[1], e.tc[2], e.tc[3], e.tc[4]); b.t:SetVertexColor(1, 1, 1) end
    if e.on then b.bg:SetColorTexture(ns.Theme.C("accent")) else b.bg:SetColorTexture(ns.Theme.C("btn")) end
    b:Show()
  end
  for i = #list + 1, #f.cells do f.cells[i]:Hide() end
end
local function open(kind, id, label)
  ns.Load("ui")
  local f = picker(); f.kind, f.id = kind, id
  if kind == "icon" then f.mode = f.mode or ((sh() and sh().IconStyle() == "game") and "game" or "line") end
  if f.title then f.title:SetText((kind == "color" and "Colour for " or "Icon for ") .. tostring(label)) end
  f:Show(); f:Raise(); LD.Paint()
end
function LD.PickColor(id, label) open("color", id, label) end
function LD.PickIcon(id) open("icon", id, iconLabel(id)) end

-- a report for the copy window: what is overridden now
function LD.Report()
  local L, out = look(), { "Look defaults (account-wide)" }
  local c, i = 0, 0
  for id, k in pairs(L.col or {}) do c = c + 1; out[#out + 1] = ("  colour %s = %s"):format(id, k) end
  for id, o in pairs(L.iconOv or {}) do i = i + 1; out[#out + 1] = ("  icon %s = line %s, game %s"):format(id, tostring(o.line), tostring(o.game)) end
  out[1] = out[1] .. (": %d colours, %d icons changed"):format(c, i)
  return table.concat(out, "\n")
end
ns.Mark("Tools/LookDefaults")

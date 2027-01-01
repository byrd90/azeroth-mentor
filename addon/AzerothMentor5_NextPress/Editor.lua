-- NextPress rotation editor (ported from the 4.6 NextPress options: rotation, defensives and heal lists).
-- One window with three lists (rotation per spec, defensives, heals). Each row can move up or down, be switched off, or be removed;
-- you can add a spell by name, edit the whole list as text, export it, import one, or go back to the built-in list.
-- Nothing here runs unless the window is open.
local ns = AzerothMentor5NS
local NP = ns.NP
local Pr, API = NP.Profiles, NP.API
local Ed = {}
NP.Editor = Ed

local ROWS, RH = 10, 24
local win, tw
local mode, specKey, page = "rot", nil, 1

local function invalidate() if NP.Engine then NP.Engine.Invalidate() end end
local function spec() return specKey or Pr.ActiveSpecKey() end

-- the three lists the window can edit
local MODES = {
  rot = { label = "Rotation",
    get = function() return Pr.Rules(spec()) end, edit = function() return Pr.EditRules(spec()) end,
    set = function(l) Pr.SetRules(spec(), l) end, reset = function() Pr.ResetRules(spec()) end, custom = function() return Pr.IsCustom(spec()) end,
    head = function() return "NP2ROT:" .. tostring(NP.FLAVOR) .. ":" .. tostring(Pr.Class()) .. ":" .. tostring(spec()) end },
  def = { label = "Defensives",
    get = Pr.Defensives, edit = Pr.EditDefensives, set = Pr.SetDefensives, reset = Pr.ResetDefensives, custom = Pr.IsCustomDefensives,
    head = function() return "NP2DEF:" .. tostring(NP.FLAVOR) .. ":" .. tostring(Pr.Class()) end },
  heal = { label = "Heals",
    get = Pr.Heals, edit = Pr.EditHeals, set = Pr.SetHeals, reset = Pr.ResetHeals,
    custom = function() return NP.db.heals[NP.FLAVOR][Pr.Class()] ~= nil end,
    head = function() return "NP2HEAL:" .. tostring(NP.FLAVOR) .. ":" .. tostring(Pr.Class()) end },
}
local ORDER = { "rot", "def", "heal" }

-- ---------- text edit / import / export ----------
local function textWin()
  if tw then return tw end
  tw = ns.Window.TextWindow("nptext", "NextPress: list as text", 560, 440)
  tw.msg = tw.body:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall"); tw.msg:SetPoint("BOTTOMLEFT", 2, 4); tw.msg:SetWidth(380); tw.msg:SetJustifyH("LEFT")
  tw.save = ns.Window.Button(tw.bar, "Save", function()
    local m = tw.mode and MODES[tw.mode]; if not m then return end
    local txt = tw.edit:GetText() or ""
    -- an exported text starts with a header line; it is a comment to the parser, but a wrong list kind is caught here
    local head = txt:match("^%s*%-%-%s*(NP2%u+):")
    if head and tw.mode and not (m.head():find("^" .. head)) then tw.msg:SetText("This text is for another list (" .. head .. ")."); return end
    local ok, list = pcall(Pr.FromText, txt)
    if not ok then tw.msg:SetText((tostring(list):gsub("^.-:%d+: ", ""))); return end
    if #list == 0 then tw.msg:SetText("No rules found. Nothing saved."); return end
    m.set(list); invalidate(); tw.msg:SetText("Saved " .. #list .. " rules."); Ed.Paint()
  end, 70, 20)
  tw.save:SetPoint("LEFT", 0, 0); tw.save.primary = true; tw.save:paint(false)
  tw.sel = ns.Window.Button(tw.bar, "Select all", function() tw:Select() end, 80, 20); tw.sel:SetPoint("LEFT", tw.save, "RIGHT", 6, 0)
  return tw
end
function Ed.ShowText(modeKey, title, text)
  local f = textWin(); f.mode = modeKey; f.title:SetText(title); f.msg:SetText(""); f:SetText(text); f:Show(); f:Raise()
end
function Ed.Export()
  local m = MODES[mode]
  return Pr.ToText(m.get(), m.head())
end
function Ed.EditText() local m = MODES[mode]; Ed.ShowText(mode, "NextPress: edit " .. m.label:lower() .. " as text", Pr.ToText(m.get(), m.head()) .. "\n") end
function Ed.Import() local m = MODES[mode]; Ed.ShowText(mode, "NextPress: import " .. m.label:lower(), "-- paste an exported list here, then press Save\n") end

-- ---------- list actions ----------
local function swap(i, j)
  local l = MODES[mode].edit(); if not l[i] or not l[j] then return end
  l[i], l[j] = l[j], l[i]; invalidate(); Ed.Paint()
end
local function remove(i) local l = MODES[mode].edit(); table.remove(l, i); invalidate(); Ed.Paint() end
local function toggle(i) local l = MODES[mode].edit(); if l[i] then l[i].off = (not l[i].off) or nil; invalidate(); Ed.Paint() end end
function Ed.Add(name)
  name = (name or ""):gsub("^%s+", ""):gsub("%s+$", "")
  if name == "" then return "Type a spell name first." end
  if name ~= "@blizzard" and not API.ID(name) and not tonumber(name) then return "No spell called \"" .. name .. "\" was found. Check the spelling." end
  local l = MODES[mode].edit()
  local r = { spell = name }
  if mode == "heal" then r.tier = "b" end
  l[#l + 1] = r; invalidate(); page = math.max(1, math.ceil(#l / ROWS)); Ed.Paint()
  return "Added " .. name .. " at the end."
end

-- ---------- window ----------
local function lbl(parent, size, w)
  local t = parent:CreateFontString(nil, "OVERLAY", size or "GameFontHighlightSmall"); t:SetJustifyH("LEFT"); t:SetWordWrap(false); if w then t:SetWidth(w) end
  return t
end
function Ed.Paint()
  local f = win; if not f or not f:IsShown() then return end
  local m = MODES[mode]
  for _, k in ipairs(ORDER) do f.modeBtn[k]:SetSelected(k == mode) end
  -- spec buttons: only for the rotation list
  local specs = Pr.Specs()
  for i, b in ipairs(f.specBtn) do
    local s = (mode == "rot") and specs[i] or nil
    if s then b:SetLabel(s.name); b:SetSelected(s.key == spec()); b:Show(); b.key = s.key else b:Hide() end
  end
  f.specLbl:SetShown(mode == "rot" and #specs > 0)
  local list = m.get()
  local pages = math.max(1, math.ceil(#list / ROWS)); if page > pages then page = pages end
  for i = 1, ROWS do
    local idx, r, row = (page - 1) * ROWS + i, nil, f.rows[i]
    r = list[idx]
    if r then
      local nm = r.spell or (r.item and ("item " .. tostring(type(r.item) == "table" and r.item[1] or r.item))) or "?"
      row.n:SetText(idx); row.ic:SetTexture((r.spell and r.spell ~= "@blizzard" and API.Icon(r.spell)) or "Interface\\Icons\\INV_Misc_QuestionMark")
      local known = (r.spell == "@blizzard") or (not r.spell) or API.Known(r.spell)
      row.nm:SetText(nm); if r.off then row.nm:SetTextColor(.5, .5, .5) elseif known then row.nm:SetTextColor(ns.Theme.C("text")) else row.nm:SetTextColor(1, .5, .4) end
      local sm = Pr.Summary(r); row.sm:SetText((r.off and "(off) " or "") .. (known and "" or "not learned yet. ") .. sm)
      row.up.idx, row.dn.idx, row.tg.idx, row.del.idx = idx, idx, idx, idx
      local ec = r.off and { .5, .52, .6 } or known and { .42, .85, .5 } or { 1, .45, .4 }      -- green: you have it, red: not learned yet, grey: switched off
      ns.Window.Dress(row, { i = i, edge = ec }); row.ie:SetColorTexture(ec[1], ec[2], ec[3], .9); row.ic:SetDesaturated(r.off and true or false)
      row.tg:SetLabel(r.off and "Off" or "On"); row.tg:SetColor(r.off and { .45, .2, .2 } or { .17, .36, .22 })
      row:Show()
    else row:Hide() end
  end
  f.empty:SetShown(#list == 0)
  f.pg:SetText(("Page %d of %d | %d rules | %s"):format(page, pages, #list, m.custom() and "your own list" or "built-in list"))
  f.reset:SetShown(m.custom() and true or false)
end
function Ed.Open()
  if not win then
    local Wn = ns.Window
    local f = Wn.New({ key = "nprot", title = "NextPress: rotation editor", w = 600, h = 82 + ROWS * RH + 100 }); win = f
    f.modeBtn = {}
    local x = 0
    for _, k in ipairs(ORDER) do
      local b = Wn.Button(f.body, MODES[k].label, function() mode = k; page = 1; Ed.Paint() end, 96, 22); b:SetPoint("TOPLEFT", x, 0); x = x + 100; f.modeBtn[k] = b
    end
    f.specLbl = lbl(f.body, "GameFontDisableSmall"); f.specLbl:SetPoint("TOPLEFT", 0, -30); f.specLbl:SetText("Spec:")
    f.specBtn = {}
    for i = 1, 4 do
      local b = Wn.Button(f.body, "", function(s) specKey = s.key; page = 1; Ed.Paint() end, 110, 20)
      b:SetPoint("TOPLEFT", 40 + (i - 1) * 114, -28); f.specBtn[i] = b
    end
    f.rows = {}
    for i = 1, ROWS do
      local r = CreateFrame("Frame", nil, f.body); r:SetHeight(RH); r:SetPoint("TOPLEFT", 0, -54 - (i - 1) * RH); r:SetPoint("RIGHT", f.body, "RIGHT", 0, 0)
      r.n = lbl(r, "GameFontDisableSmall", 22); r.n:SetPoint("LEFT", 8, 0)
      r.ic = r:CreateTexture(nil, "ARTWORK"); r.ic:SetSize(18, 18); r.ic:SetPoint("LEFT", 28, 0); r.ic:SetTexCoord(.08, .92, .08, .92); r.ie = r:CreateTexture(nil, "BORDER"); r.ie:SetSize(20, 20); r.ie:SetPoint("CENTER", r.ic)
      r.nm = lbl(r, "GameFontHighlightSmall", 130); r.nm:SetPoint("LEFT", 54, 0)
      r.sm = lbl(r, "GameFontDisableSmall", 196); r.sm:SetPoint("LEFT", 184, 0)
      r.up = Wn.Button(r, "Up", function(s) swap(s.idx, s.idx - 1) end, 30, 20); r.up:SetPoint("RIGHT", -102, 0)
      r.dn = Wn.Button(r, "Dn", function(s) swap(s.idx, s.idx + 1) end, 30, 20); r.dn:SetPoint("LEFT", r.up, "RIGHT", 2, 0)
      r.tg = Wn.Button(r, "On", function(s) toggle(s.idx) end, 34, 20); r.tg:SetPoint("LEFT", r.dn, "RIGHT", 2, 0)
      r.del = Wn.Button(r, "x", function(s) remove(s.idx) end, 22, 20); r.del:SetPoint("LEFT", r.tg, "RIGHT", 2, 0)
      f.rows[i] = r
    end
    f.empty = lbl(f.body, "GameFontDisableSmall"); f.empty:SetPoint("TOPLEFT", 4, -60); f.empty:SetText("This list is empty for your class. Add a spell below."); f.empty:Hide()
    local y = 54 + ROWS * RH + 4
    f.prev = Wn.Button(f.body, "<", function() page = math.max(1, page - 1); Ed.Paint() end, 24, 20); f.prev:SetPoint("TOPLEFT", 0, -y)
    f.next = Wn.Button(f.body, ">", function() page = page + 1; Ed.Paint() end, 24, 20); f.next:SetPoint("LEFT", f.prev, "RIGHT", 2, 0)
    f.pg = lbl(f.body, "GameFontDisableSmall"); f.pg:SetPoint("LEFT", f.next, "RIGHT", 8, 0); f.pg:SetWidth(360)
    f.eb = CreateFrame("EditBox", nil, f.body); f.eb:SetSize(220, 20); f.eb:SetPoint("BOTTOMLEFT", 2, 30); f.eb:SetAutoFocus(false); f.eb:SetFontObject("ChatFontNormal"); f.eb:SetMaxLetters(60); f.eb:SetTextInsets(4, 4, 0, 0)
    f.ebBg = f.eb:CreateTexture(nil, "BACKGROUND"); f.ebBg:SetAllPoints(); ns.Theme.Watch(f.eb, function(e) local r, g, b = ns.Theme.C("inset"); f.ebBg:SetColorTexture(r, g, b, 1); r, g, b = ns.Theme.C("text"); e:SetTextColor(r, g, b) end)
    f.add = Wn.Button(f.body, "Add spell", function() f.msg:SetText(Ed.Add(f.eb:GetText())); f.eb:SetText(""); f.eb:ClearFocus() end, 80, 20); f.add:SetPoint("LEFT", f.eb, "RIGHT", 6, 0)
    f.eb:SetScript("OnEnterPressed", function() f.add:Click() end); f.eb:SetScript("OnEscapePressed", function(s) s:ClearFocus() end)
    f.msg = lbl(f.body, "GameFontDisableSmall"); f.msg:SetPoint("LEFT", f.add, "RIGHT", 8, 0); f.msg:SetWidth(240)
    f.txt = Wn.Button(f.body, "Edit as text", Ed.EditText, 90, 22); f.txt:SetPoint("BOTTOMLEFT", 0, 2)
    f.exp = Wn.Button(f.body, "Export", function() ns.TestWin.Copy(Ed.Export()) end, 64, 22); f.exp:SetPoint("LEFT", f.txt, "RIGHT", 6, 0)
    f.imp = Wn.Button(f.body, "Import", Ed.Import, 64, 22); f.imp:SetPoint("LEFT", f.exp, "RIGHT", 6, 0)
    f.reset = Wn.Button(f.body, "Back to built-in list", function() MODES[mode].reset(); invalidate(); Ed.Paint() end, 150, 22); f.reset:SetPoint("LEFT", f.imp, "RIGHT", 14, 0)
    f:HookScript("OnShow", function() Ed.Paint() end)
  end
  win:Show(); win:Raise(); Ed.Paint()
end
function Ed.Status()
  local m = MODES[mode]
  return ("NextPress editor | list %s | spec %s | %d rules | %s"):format(m.label, tostring(spec()), #m.get(), m.custom() and "custom" or "built-in")
end
ns.Mark("NextPress/Editor")

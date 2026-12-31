-- Glossary (ported from the 4.6 Learn > Dictionary): WoW words in plain language, by group, with a search box. Hover a row for the whole text.
-- One list window (LineWin). The words load from the ZoneData folder only when the window opens; nothing runs while it is closed.
-- Differs from 4.6: Retail-only words are left out (Forever is a Classic client). Words inside text show their meaning in a tooltip when you hover the card (Learn guides); other Mentor windows do not yet.
local ns = AzerothMentor5NS
local G = {}
ns.Gloss = G
local win
local function data() ns.Load("zd"); return ns.GlossData end
local function first(s) s = tostring(s or ""); local f = s:match("^(.-[%.%?!])%s") or s; return f end
function G.List()
  local D = data(); if not D then return {} end
  local out, q, cat = {}, ((win and win.q) or ""):lower(), win and win.tab or "all"
  for _, e in ipairs(D.For()) do
    if (cat == "all" or e.cat == cat) and (q == "" or e.t:lower():find(q, 1, true) or (e.d or ""):lower():find(q, 1, true)) then out[#out + 1] = e end
  end
  table.sort(out, function(a, b) return a.t:lower() < b.t:lower() end)
  return out
end
function G.Paint()
  if not (win and win:IsShown()) then return end
  local rows = {}
  for _, e in ipairs(G.List()) do rows[#rows + 1] = { a = e.t, b = first(e.d), tip = { e.t, e.d, e.cat } } end
  win:Set(rows, 0)
end
function G.Open(word)
  if not ns.Modules.IsOn("glossary") then return end
  local D = data(); if not D then return end
  if not win then
    local tabs = { { "all", "All" } }
    local short = { ["Roles and groups"] = "Groups", ["Stats and resources"] = "Stats", ["Gear and items"] = "Gear", ["World and travel"] = "World", ["Economy and slang"] = "Economy" }
    for _, c in ipairs(D.CATS or {}) do tabs[#tabs + 1] = { c, short[c] or c } end
    win = ns.LineWin.New({ key = "glossary", title = "Glossary", banner = { icon = "Interface\\Icons\\INV_Misc_Book_07", noun = "word", b = "What the game\'s words mean", tint = { .55, .75, 1 } }, w = 640, rows = 14, rh = 24, aw = 150, empty = "Nothing matches. Try a shorter word.", tabs = tabs,
      onTab = function(k) win.tab = k; G.Paint() end })
    local box = CreateFrame("EditBox", nil, win.body); box:SetAutoFocus(false); box:SetFontObject("ChatFontNormal"); box:SetTextInsets(8, 8, 0, 0); box:SetHeight(22); box:SetMaxLetters(30)
    box:SetPoint("BOTTOMLEFT", 0, 0); box:SetWidth(260)
    box.bg = box:CreateTexture(nil, "BACKGROUND"); box.bg:SetAllPoints(); ns.Theme.Fill(box.bg, "inset")
    box.hint = box:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); box.hint:SetPoint("LEFT", 8, 0); box.hint:SetText("Look a word up (Enter)"); ns.Theme.Text(box.hint, "dim")
    box:SetScript("OnEscapePressed", function(x) x:ClearFocus() end)
    box:SetScript("OnTextChanged", function(x) x.hint:SetShown((x:GetText() or "") == "") end)
    box:SetScript("OnEnterPressed", function(x) x:ClearFocus(); win.q = x:GetText() or ""; G.Paint() end)
    win.box = box
    win:HookScript("OnShow", G.Paint)
  end
  if word then win.q = tostring(word); win.tab = "all"; if win.box then win.box:SetText(win.q) end end
  win:Show(); win:Raise(); G.Paint()
end
-- the glossary words found in a text (each once, in order, at most 5): used for the "Words in this card" tooltip in the Learn guides
function G.TermsIn(text)
  local D = data(); local out, seen = {}, {}
  if not D then return out end
  for w in tostring(text or ""):lower():gmatch("%a+") do
    local e = D.Hover(w) or (w:sub(-1) == "s" and D.Hover(w:sub(1, -2))) or nil
    if e and not seen[e] then seen[e] = true; out[#out + 1] = e; if #out >= 5 then break end end
  end
  return out
end
function G.Report()
  local D = data(); local n, per = 0, {}
  for _, e in ipairs(D and D.For() or {}) do n = n + 1; per[e.cat or "?"] = (per[e.cat or "?"] or 0) + 1 end
  local t = {}; for _, c in ipairs(D and D.CATS or {}) do t[#t + 1] = ("%s %d"):format(c, per[c] or 0) end
  return ("Glossary | module %s | %d words | %s | window %s"):format(ns.Modules.StatusText("glossary"), n, table.concat(t, ", "), win and win:IsShown() and "open" or "closed")
end
function G.Preview()
  ns.Preview.Show("glossary", "Glossary preview", function(p)
    p:Box(0, 0, 300, 70, .09, .09, .12, .96); p:Text(8, 6, "DPS", 1, .82, .3); p:Text(8, 22, "Damage per second, and also the role that deals damage.", .8, .85, .95); p:Text(8, 44, "Tank", 1, .82, .3); p:Text(8, 58 - 6, "The role that takes the hits.", .8, .85, .95)
  end)
end
ns.Mark("Extras/Glossary")

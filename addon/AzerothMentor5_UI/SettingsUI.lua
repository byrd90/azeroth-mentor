-- SettingsUI: draws a module's declared settings (ns.Settings.Define) with the View layer: tabs when the module has more than one, two columns,
-- flat choices (no dropdowns), a tooltip on every row. Kinds: check, slider, choice, input, color. Loads only when a settings page is opened.
local ns = AzerothMentor5NS
local UI = {}
ns.SettingsUI = UI
local W, S = ns.Window, ns.Settings

-- size-like sliders (size, scale, width, height, font, spacing, length, distance) have no low ceiling: the top of the slider is three times the declared maximum
function UI.Range(sp) local lo, hi = sp.min or 0, sp.max or 100; local t = ((sp.key or "") .. " " .. (sp.label or "")):lower(); if t:find("size") or t:find("scale") or t:find("width") or t:find("height") or t:find("font") or t:find("spacing") or t:find("length") or t:find("distance") or t:find("thick") then hi = math.max(hi, math.floor(hi * 3)) end return lo, hi end
local function changed(module, key, v) S.Set(module, key, v); if ns.Preview and ns.Preview.win then ns.Preview.Refresh() end end

-- what can be picked for a font or a bar texture -> { label, value, font }
function UI.Media(sp)
  local t, seen = {}, {}; for _, c in ipairs(sp.choices or {}) do t[#t + 1] = { label = c[2], value = c[1] }; seen[c[2]] = true end
  if sp.font then
    local F = ns.Fonts; for _, it in ipairs(t) do if it.value == "mentor" and F then it.font = F.files.bold end end
    for _, it in ipairs(ns.Look and ns.Look.FontItems and ns.Look.FontItems() or {}) do if it.value ~= "" and not seen[it.label] then seen[it.label] = true; t[#t + 1] = { label = it.label, value = it.value, font = it.font or it.value } end end
  else
    local LS = _G.LibStub; local lsm = LS and LS.GetLibrary and LS:GetLibrary("LibSharedMedia-3.0", true)
    if lsm and lsm.List then for _, n in ipairs(lsm:List(sp.media) or {}) do if not seen[n] then local ok, path = pcall(lsm.Fetch, lsm, sp.media, n); if ok and type(path) == "string" then seen[n] = true; t[#t + 1] = { label = n, value = path } end end end end
  end
  return t
end
-- one setting as a row; label: a plainer name than the setting's own
function UI.Row(v, module, sp, again, label0)
    local own = sp.get ~= nil      -- not a setting of Mentor but an option of the game: it reads and writes itself
    local val, key; if own then val, key = sp.get(), sp.key else val, key = S.Get(module, sp.key), sp.key end
    local function put(x) if own then sp.set(x); if ns.Preview and ns.Preview.win then ns.Preview.Refresh() end else changed(module, key, x) end end
    local set = function(x) put(x); if sp.test then pcall(sp.test, x) end again() end      -- a setting may carry test(value): picking a sound plays it
    local label = label0 or sp.label or key
    if ns.News and ns.News.Key(module, key) then label = label .. "  |cff66e673New|r" end      -- 5.0.606: a setting added lately
    if sp.kind == "check" then v:Check(label, val, function(x) set(x) end, sp.tip)
    elseif sp.kind == "slider" then local lo, hi = UI.Range(sp); if sp.fixed then lo, hi = sp.min, sp.max end v:Slider(label, val, lo, hi, sp.step or 1, set, sp.tip)
    elseif sp.kind == "choice" and (sp.font or sp.media) then      -- a font or a bar texture: the short list, and what other addons bring; fonts are shown in their own letters
      local items = UI.Media(sp); local ch = {}; for _, it in ipairs(items) do ch[#ch + 1] = { it.value, it.label } end
      if val ~= nil then local known; for _, it in ipairs(items) do if it.value == val then known = true end end if not known then ch[#ch + 1] = { val, tostring(val):match("([^\\]+)%.%a+$") or tostring(val) } end end
      v:Dropdown(label, val, ch, set, sp.tip); if ns.Look and ns.Look.Drop and v.last and v.last.b then v.last.b:SetScript("OnClick", function(b) ns.Look.Drop(b, items, val, set) end) end
    elseif sp.kind == "choice" then if sp.dropdown then v:Dropdown(label, val, sp.choices or {}, set, sp.tip) else v:Choice(label, val, sp.choices or {}, set, sp.tip) end
    elseif sp.kind == "input" then v:Input(label, val, set, sp.tip)
    elseif sp.kind == "color" then v:Color(label, val, function(r, g, b) put({ r, g, b }); again() end, sp.tip) end
    local def = sp.default; if own then def = nil; if sp.def then def = sp.def() end if def == nil then def = val end end
    local same = val == def or (type(val) == "table" and type(def) == "table" and val[1] == def[1] and val[2] == def[2] and val[3] == def[3])
    v:OnReset((not same) and function() put(def); again() end or nil)      -- right-click a row: back to its default
    return key
end
function UI.Draw(parent, module, w, redraw, cards, all)
  parent.sui = parent.sui or { tab = {}, tabs = {}, v = ns.View.New(parent, w) }
  local st = parent.sui
  local v = st.v:Begin(w)
  for _, b in ipairs(st.tabs) do b:Hide() end
  if not st.strip then st.strip = W.fill(parent, "BACKGROUND", "inset") end
  st.strip:Hide()
  local specs, tabs, seen, count = S.List(module), {}, {}, {}
  for _, sp in ipairs(specs) do if S.Applies(sp) then local t = sp.tab or "General"; count[t] = (count[t] or 0) + 1; if not seen[t] then seen[t] = true; tabs[#tabs + 1] = t end end end
  -- in cards a tab with only a few settings is not worth a page of its own: it shows on the main page as a card, and only the bigger tabs sit behind the tab strip
  local big, small = {}, {}
  for _, t in ipairs(tabs) do if cards and (all or count[t] < 4) then small[t] = true else big[#big + 1] = t end end      -- all: a wide page shows every group at once, no tabs to click through
  local strip = cards and big or tabs
  st.tab[module] = st.tab[module] or strip[1] or tabs[1]
  local want = UI.want; local hitKey; if want and want[1] == module then UI.want = nil; hitKey = want[3]; for _, t in ipairs(strip) do if t == want[2] then st.tab[module] = t end end end      -- opened from the search: land on the tab that holds the setting
  local okTab = false; for _, t in ipairs(strip) do if t == st.tab[module] then okTab = true end end
  if not okTab then st.tab[module] = strip[1] or tabs[1] end
  local again = function() UI.Draw(parent, module, w, redraw, cards, all); if redraw then redraw() end end
  local top = 0
  if #strip > 1 then
    local tb = {}
    for i, t in ipairs(strip) do
      local b = st.tabs[i]; if not b then b = W.Button(parent, "", nil, 96, 22); b.flat = true; b.noIcon = true; b.ul = b:CreateTexture(nil, "OVERLAY"); b.ul:SetPoint("BOTTOMLEFT"); b.ul:SetPoint("BOTTOMRIGHT"); b.ul:SetHeight(2); st.tabs[i] = b end
      b:SetLabel(t); b:SetSelected(st.tab[module] == t); b.ul:SetColorTexture(ns.Theme.C("accent")); b.ul:SetShown(st.tab[module] == t); b:SetScript("OnClick", function() st.tab[module] = t; again() end); b:Show(); tb[#tb + 1] = b
    end
    local flowBottom = W.Flow(tb, 0, 0, w, 4, 20, 70)
    if flowBottom < -20 then flowBottom = W.Flow(tb, 0, 0, w, 2, 20, 40, 10) end      -- one tab alone on a second line: tighter tabs first
    st.strip:ClearAllPoints(); st.strip:SetPoint("TOPLEFT", parent, "TOPLEFT", -2, 3); st.strip:SetSize(w + 4, math.max(10, -flowBottom + 6)); st.strip:Show()      -- the tabs sit on one strip, like a segmented control
    top = -flowBottom + 8
  end
  v.y = top
  local function one(sp) if UI.Row(v, module, sp, again) == hitKey and hitKey and v.last then UI.hit = v.last.b or v.last.f or v.last.t end end      -- the search asked for this one: its row lights up
  local function tabSpecs(t) local l = {}; for _, sp in ipairs(specs) do if S.Applies(sp) and (sp.tab or "General") == t then l[#l + 1] = sp end end return l end
  if cards then v:Columns(math.max(1, math.min(3, math.floor((w + 10) / 240)))) end
  if cards then   -- the Prism mock-up: a card per group. Small tabs are one card each on the main page; the picked big tab is split into switches (a grid of check boxes) and sizes and looks
    for _, t in ipairs(tabs) do
      local mine = tabSpecs(t)
      if small[t] then
        v:Card(t); for _, sp in ipairs(mine) do one(sp) end; v:EndCard()
      elseif t == st.tab[module] then
        local sw, other = {}, {}
        for _, sp in ipairs(mine) do if sp.kind == "check" then sw[#sw + 1] = sp else other[#other + 1] = sp end end
        if #sw > 0 then v:Card(t); for _, sp in ipairs(sw) do one(sp) end; v:EndCard() end
        if #other > 0 then
          local title = #sw > 0 and "Options" or t      -- "Looks" only when that is what they are (Looting stood under LOOKS)
          if #sw > 0 then for _, sp in ipairs(other) do local n = (tostring(sp.key) .. " " .. tostring(sp.label)):lower(); for _, k in ipairs({ "size", "scale", "colo", "font", "opacity", "alpha", "width", "height", "style", "look", "theme", "border", "spacing", "shape", "texture" }) do if n:find(k, 1, true) then title = "Looks" end end end end
          if #other >= 8 and v.colY and #v.colY > 1 then   -- a long list is two cards (the columns fill evenly) instead of one tall strip beside an empty column
            local half = math.ceil(#other / 2)
            v:Card(title); for i = 1, half do one(other[i]) end; v:EndCard()
            v:Card("More"); for i = half + 1, #other do one(other[i]) end; v:EndCard()
          else v:Card(title); for _, sp in ipairs(other) do one(sp) end; v:EndCard() end
        end
      end
    end
  else for _, sp in ipairs(tabSpecs(st.tab[module])) do one(sp) end end
  -- resets and window options, the same on every page: this tab, or everything on the page (click twice)
  if #specs > 0 then
    v:Columns(1); v:Divider()
    local cur = st.tab[module]
    local function two(label, tipText, id, fn)
      local sure = st.sure == id
      v:Button(sure and "Sure? " .. label or label, function() if sure then st.sure = nil; fn() else st.sure = id; again() end end, tipText .. " Click twice.")
    end
    v:Columns(1); if w >= 300 then v.cols, v.cw = 3, math.floor((w - 16) / 3) end      -- the three on one line
    v.plain = true      -- words only: with a picture on one and not on the next they looked uneven
    two("Reset this tab", "Puts the settings on this tab back to their defaults. A right-click on a single row resets just that one.", "tab:" .. tostring(cur), function()
      for _, sp in ipairs(tabSpecs(cur)) do S.Set(module, sp.key, sp.default) end again()
    end)
    two("Reset all", "Puts every setting of this page back to its defaults. What the feature has learned stays.", "all:" .. module, function() S.Reset(module); again() end)
    v:Button("Options", function() ns.WinMgr.Show(module) end, "Size, opacity, title bar and reset for this feature's windows and cards. Works even when a title bar is off."); v.plain = nil
  end
  return v:End()
end

-- ====================================================================================================================================================
-- 5.0.848 A settings window made from a plan, for a feature with many settings: the pages down the left in plain words, a live preview that stays on top
-- (click a part of it to get to its settings), and under it a few short groups. What hangs on a switch shows only while that switch is on.
-- plan = { note = fn -> text, button, click; stage = fn(host, page, w, h) -> hot spots; groups = { { title, { page... } } } }
-- page = { id, label, icon, hint, on = key of its main switch, cards = { { title, { { key, label, needs }... }, need = } } }; needs: a key that is on, or a function
-- ====================================================================================================================================================
UI.Plans = { nameplates = function() return ns.PlateStyle and ns.PlateStyle.Plan end }
local wins = {}
local NAV, GAP, AREA, STAGE, FIND = 128, 14, 452, 168, 31
local function ok(module, need) if need == nil then return true end if type(need) == "function" then return need() and true or false end return S.Get(module, need) ~= false and S.Get(module, need) ~= nil end
local function pageOf(plan, id) for _, gr in ipairs(plan.groups) do for _, p in ipairs(gr[2]) do if p.id == id then return p end end end return plan.groups[1][2][1] end
local function specOf(module, r) local sp = r.spec or r[1] and S.Spec(module, r[1]); if sp and sp.have and not sp.have() then return nil end return sp end
-- the search of a plan window: every word has to be somewhere in the row, its card, its page or its explanation. People call things by other names, so those count too
local ALSO = { colour = "color", colours = "color", colors = "color", hp = "health", life = "health", aggro = "threat", dot = "debuff", dots = "debuff", letters = "font", letter = "font", opacity = "solid", alpha = "solid", transparent = "solid", transparency = "solid", visibility = "show", fontsize = "text size", big = "size", bigger = "size", small = "size", scale = "size", move = "up or down", offset = "up or down", position = "place", range = "reach", interrupt = "stop", kick = "stop", hunter = "pet", pets = "pet", totems = "totem", npcs = "npc", mob = "creature", mobs = "creature", enemy = "enem", enemies = "enem", outline = "outline", castbar = "cast", mana = "mana", guild = "guild", rename = "name for", names = "name", fonts = "font", sizes = "size", buff = "buff", cc = "debuff", width = "wid", thick = "height", high = "height" }
function UI.PlanFind(module, q)      -- -> { { page, card, rows = { { spec, label } }, draw } }, how many
  local plan = UI.Plans[module] and UI.Plans[module](); local out, n = {}, 0; if not plan then return out, 0 end
  local words = {}; for w in tostring(q or ""):lower():gmatch("%S+") do words[#words + 1] = { w, ALSO[w] } end if #words == 0 then return out, 0 end
  local function hit(hay) hay = hay:lower(); for _, w in ipairs(words) do if not (hay:find(w[1], 1, true) or w[2] and hay:find(w[2], 1, true)) then return false end end return true end
  for _, gr in ipairs(plan.groups) do for _, p in ipairs(gr[2]) do for _, c in ipairs(p.cards) do
    local at, rows = p.label .. " " .. c[1], {}
    for _, r in ipairs(c[2]) do local sp = specOf(module, r)
      if sp and S.Applies(sp) then local lb = r[2] or sp.label or ""
        if hit(lb .. " " .. at .. " " .. (sp.label or "")) then rows[#rows + 1] = { sp, lb, r[3], 1 } elseif hit(lb .. " " .. at .. " " .. (sp.tip or "")) then rows[#rows + 1] = { sp, lb, r[3], 2 } end
      end
    end
    if c.draw and hit(at .. " " .. (p.words or "") .. " " .. (p.hint or "")) then out[#out + 1] = { page = p, card = c, rows = {}, draw = c.draw, best = 1 }; n = n + 1 end
    if #rows > 0 then
      local best = hit(at) and 0 or 2; for _, r in ipairs(rows) do best = math.min(best, r[4]) end n = n + #rows
      -- a row that hangs on a switch that is off: the switch comes with it, or the change would show nothing
      for i = #rows, 1, -1 do local need = rows[i][3] or c.need; if type(need) == "string" and not ok(module, need) then local there; for _, x in ipairs(rows) do if x[1].key == need then there = true end end local sp = S.Spec(module, need); if sp and not there then local lb = sp.label; for _, x in ipairs(c[2]) do if x[1] == need then lb = x[2] or lb end end table.insert(rows, 1, { sp, lb, nil, 1 }) end end end
      out[#out + 1] = { page = p, card = c, rows = rows, best = best }
    end
  end end end
  -- what is named like that first, what only mentions it after
  local a = {}; for b = 0, 2 do for _, e in ipairs(out) do if e.best == b then a[#a + 1] = e end end end
  return a, n
end
local function pageWith(plan, key) for _, gr in ipairs(plan.groups) do for _, p in ipairs(gr[2]) do for _, c in ipairs(p.cards) do for _, r in ipairs(c[2]) do if r[1] == key then return p.id end end end end end end
function UI.PlanWindow(module, title, page)
  ns.Modules.Load(module, true)
  local plan = UI.Plans[module] and UI.Plans[module](); if not plan then return false end
  local f = wins[module]
  if not f then
    f = W.New({ key = "plan_" .. module, title = title, w = NAV + GAP + AREA + 30, h = 620 }); wins[module] = f
    local b = f.body; f.navs, f.heads, f.hots = {}, {}, {}
    f.line = W.fill(b, "ARTWORK", "line"); f.line:SetWidth(1)
    f.en = W.Button(b, "On", function() ns.Modules.SetEnabled(module, not ns.Modules.Enabled(module)); UI.PlanWindow(module, title) end, NAV, 24); f.en.noIcon = true; f.en:SetPoint("TOPLEFT", 0, 0); W.Tip(f.en, title, "Switches all of this on or off. While off nothing of it runs.", "ANCHOR_TOP")
    f.stage = CreateFrame("Frame", nil, b); f.stage:SetPoint("TOPLEFT", NAV + GAP, -FIND); f.stage:SetSize(AREA, STAGE); if f.stage.SetClipsChildren then f.stage:SetClipsChildren(true) end
    f.stage.edge = W.RTex(f.stage, "BACKGROUND", -4, "card"); f.stage.edge:SetAllPoints(); f.stage.edge:SetColorTexture(.30, .34, .40, 1)
    f.stage.bg = f.stage:CreateTexture(nil, "BACKGROUND", nil, -2); f.stage.bg:SetPoint("TOPLEFT", 2, -2); f.stage.bg:SetPoint("BOTTOMRIGHT", -2, 2); W.Grad(f.stage.bg, "V", .09, .12, .09, 1, .20, .25, .27, 1)
    f.stage.gr = f.stage:CreateTexture(nil, "BACKGROUND", nil, -1); f.stage.gr:SetPoint("BOTTOMLEFT", 2, 2); f.stage.gr:SetPoint("BOTTOMRIGHT", -2, 2); f.stage.gr:SetHeight(44); W.Grad(f.stage.gr, "V", .20, .24, .13, .9, .20, .24, .13, 0)
    f.host = CreateFrame("Frame", nil, f.stage); f.host:SetPoint("TOPLEFT"); f.host:SetSize(AREA, STAGE)
    f.tip = W.text(f.stage, "GameFontDisableSmall", "dim"); f.tip:SetPoint("BOTTOMLEFT", 9, 6); f.tip:SetPoint("BOTTOMRIGHT", -9, 6); f.tip:SetJustifyH("LEFT")
    -- the search over every page
    local e = CreateFrame("EditBox", nil, b); e:SetAutoFocus(false); e:SetFontObject("GameFontHighlightSmall"); e:SetTextInsets(24, 24, 0, 0); e:SetSize(AREA, 23); e:SetPoint("TOPLEFT", NAV + GAP, 0); e:SetMaxLetters(40); f.find = e
    e.edge = W.fill(e, "BACKGROUND", "line"); e.edge:SetPoint("TOPLEFT", -1, 1); e.edge:SetPoint("BOTTOMRIGHT", 1, -1); e.bg = W.fill(e, "BACKGROUND", "inset"); e.bg:SetAllPoints(); e.bg:SetDrawLayer("BACKGROUND", 1)
    e.ic = e:CreateTexture(nil, "ARTWORK"); e.ic:SetSize(13, 13); e.ic:SetPoint("LEFT", 7, -1); e.ic:SetTexture("Interface\\Common\\UI-Searchbox-Icon"); e.ic:SetVertexColor(.7, .74, .85)
    e.hint = W.text(e, "GameFontDisableSmall", "dim"); e.hint:SetPoint("LEFT", 25, 0); e.hint:SetText("Search every setting: font, color, pet, size...")
    e.x = W.Button(e, "x", function() e:SetText(""); e:ClearFocus() end, 18, 17); e.x.noIcon = true; e.x:SetPoint("RIGHT", -3, 0); e.x:Hide()
    e:SetScript("OnEscapePressed", function(x) x:SetText(""); x:ClearFocus() end); e:SetScript("OnEnterPressed", function(x) x:ClearFocus() end)
    e:HookScript("OnEditFocusGained", function(x) x.edge:SetColorTexture(ns.Theme.C("accent")) end); e:HookScript("OnEditFocusLost", function(x) x.edge:SetColorTexture(ns.Theme.C("line")) end)
    e:SetScript("OnTextChanged", function(x) local t = (x:GetText() or ""):match("^%s*(.-)%s*$"); x.hint:SetShown((x:GetText() or "") == ""); x.x:SetShown(t ~= ""); if t ~= (f.q or "") then f.q = t; f.sc:SetVerticalScroll(0); if f:IsShown() then UI.PlanWindow(module, title) end end end)
    f:HookScript("OnHide", function() if (f.q or "") ~= "" then f.q = ""; e:SetText(""); e:ClearFocus() end end)
    f.note = CreateFrame("Frame", nil, b); f.note:SetSize(AREA, 26); f.note.bg = W.fill(f.note, "BACKGROUND", "panel", 1, "small"); f.note.bg:SetAllPoints(); f.note.t = W.text(f.note, "GameFontHighlightSmall", "text"); f.note.t:SetPoint("LEFT", 9, 0); f.note.t:SetTextColor(1, .78, .35)
    f.note.b = W.Button(f.note, "", function() if f.note.fn then f.note.fn(); UI.PlanWindow(module, title) end end, 70, 19); f.note.b.noIcon = true; f.note.b:SetPoint("RIGHT", -5, 0)
    f.sc = CreateFrame("ScrollFrame", nil, b); f.sc:EnableMouseWheel(true); f.setf = CreateFrame("Frame", nil, f.sc); f.setf:SetSize(AREA, 100); f.sc:SetScrollChild(f.setf); f.v = ns.View.New(f.setf, AREA)
    f.sc:SetScript("OnMouseWheel", function(s, d) local mx = math.max(0, (tonumber(f.setf:GetHeight()) or 0) - (tonumber(s:GetHeight()) or 0)); s:SetVerticalScroll(math.max(0, math.min(mx, (s:GetVerticalScroll() or 0) - d * 44))); f.Bar() end)
    f.bar = b:CreateTexture(nil, "OVERLAY"); f.bar:SetWidth(4); ns.Theme.Fill(f.bar, "accent", .9)
    f.Bar = function() local h, v = tonumber(f.setf:GetHeight()) or 1, tonumber(f.sc:GetHeight()) or 1; local mx = h - v; f.bar:SetShown(mx > 1); if mx <= 1 then return end local bh = math.max(24, v * v / h); f.bar:SetHeight(bh); f.bar:ClearAllPoints(); f.bar:SetPoint("TOPLEFT", f.sc, "TOPRIGHT", 4, -(v - bh) * (f.sc:GetVerticalScroll() or 0) / mx) end
    f.wopt = W.Button(b, "Options", function() ns.WinMgr.Show(module) end, NAV, 20); f.wopt.noIcon = true; W.Tip(f.wopt, "Options", "Size, opacity, title bar and reset of this feature's windows and cards.", "ANCHOR_TOP")
    f.rp = W.Button(b, "Reset page", function()
      if f.sure ~= f.page then f.sure = f.page; f.rp:SetLabel("Sure?"); ns.Sched.After(3, function() f.sure = nil; f.rp:SetLabel("Reset page") end); return end
      f.sure = nil; f.rp:SetLabel("Reset page"); for _, c in ipairs(pageOf(plan, f.page).cards) do for _, r in ipairs(c[2]) do local sp = specOf(module, r); if sp and sp.get then local d = sp.def and sp.def(); if d ~= nil and d ~= sp.get() then sp.set(d) end elseif sp then S.Set(module, r[1], sp.default) end end end UI.PlanWindow(module, title)
    end, NAV, 20); f.rp.noIcon = true; W.Tip(f.rp, "Reset page", "Everything on this page back to its default. Click twice. Right-click one row: only that one.", "ANCHOR_TOP")
    f.dev = W.Button(b, "Tools", function() ns.Shell.SettingsWindow(module, title, true) end, NAV, 20); f.dev.noIcon = true; W.Tip(f.dev, "Tools", "The old list with its checks and defaults.", "ANCHOR_TOP")
    f.rp:SetPoint("BOTTOMLEFT", 0, 0); f.wopt:SetPoint("BOTTOMLEFT", f.rp, "TOPLEFT", 0, 4); f.dev:SetPoint("BOTTOMLEFT", f.wopt, "TOPLEFT", 0, 4)
  end
  f.wopt:SetLabel("Options"); f.wopt:SetSize(NAV, 20); f.dev:SetLabel("Tools"); f.dev:SetSize(NAV, 20)
  f.title:SetText(title); f.dev:SetShown(ns.DebugUI() and true or false)
  local want, hit = UI.want, nil; if want and want[1] == module then UI.want = nil; hit = want[3]; page = pageWith(plan, hit) or page end
  if page and (f.q or "") ~= "" then f.q = ""; f.find:SetText(""); f.find:ClearFocus() end      -- you went to a page: the search is over
  local was = f.page; f.page = page or f.page or plan.groups[1][2][1].id; local cur = pageOf(plan, f.page); f.page = cur.id
  local on = ns.Modules.Enabled(module); f.en:SetLabel(on and "On" or "Off"); f.en:SetSelected(on)
  -- the pages
  local y, nh, nn = 32, 0, 0
  for _, gr in ipairs(plan.groups) do
    nh = nh + 1; local h = f.heads[nh]; if not h then h = W.text(f.body, "GameFontNormalSmall", "dim"); f.heads[nh] = h end
    h:ClearAllPoints(); h:SetPoint("TOPLEFT", 4, -y); h:SetText(gr[1]:upper()); h:SetTextColor(ns.Theme.C("accent")); y = y + 17
    for _, p in ipairs(gr[2]) do
      nn = nn + 1; local n = f.navs[nn]
      if not n then
        n = CreateFrame("Button", nil, f.body); n:SetSize(NAV, 27); f.navs[nn] = n
        n.bg = W.RTex(n, "BACKGROUND", nil, "btn"); n.bg:SetAllPoints(); n.edge = n:CreateTexture(nil, "ARTWORK"); n.edge:SetPoint("TOPLEFT", 0, -5); n.edge:SetPoint("BOTTOMLEFT", 0, 5); n.edge:SetWidth(3)
        n.ic = n:CreateTexture(nil, "ARTWORK"); n.ic:SetSize(18, 18); n.ic:SetPoint("LEFT", 8, 0); n.ic:SetTexCoord(.08, .92, .08, .92); n.t = W.text(n, "GameFontHighlightSmall", "text"); n.t:SetPoint("LEFT", n.ic, "RIGHT", 7, 0)
        n.dot = W.RTex(n, "OVERLAY", nil, "knob"); n.dot:SetSize(7, 7); n.dot:SetPoint("RIGHT", -8, 0)
        n.hl = n:CreateTexture(nil, "HIGHLIGHT"); n.hl:SetAllPoints(); n.hl:SetColorTexture(1, 1, 1, .06)
        n:SetScript("OnClick", function(s) UI.PlanWindow(module, title, s.id) end)
      end
      n.id = p.id; n:ClearAllPoints(); n:SetPoint("TOPLEFT", 0, -y); y = y + 29; n.ic:SetTexture(p.icon); n.t:SetText(p.label)
      local sel = p.id == cur.id and (f.q or "") == ""; if sel then n.bg:SetColorTexture(ns.Theme.C("sel")); n.edge:SetColorTexture(ns.Theme.C("accent")) else n.bg:SetColorTexture(ns.Theme.C("panel")) end n.edge:SetShown(sel)
      n.dot:SetShown(p.on ~= nil); if p.on then if on and ok(module, p.on) then n.dot:SetColorTexture(.35, .9, .45, 1) else n.dot:SetColorTexture(.42, .45, .53, 1) end end
      W.Tip(n, p.label, p.hint .. (p.on and (ok(module, p.on) and " It is on." or " It is off.") or ""), "ANCHOR_LEFT")
    end
    y = y + 6
  end
  f.line:ClearAllPoints(); f.line:SetPoint("TOPLEFT", NAV + GAP / 2, 0); f.line:SetPoint("BOTTOMLEFT", NAV + GAP / 2, 0)
  -- the live preview and the parts you can click
  local okS, hot = pcall(plan.stage, f.host, cur.id, AREA, STAGE); if not okS then ns.Err("settings preview " .. module, hot); hot = {} end
  f.tip:SetText(#hot > 0 and "Click a part to change it" or cur.hint)
  for i, e in ipairs(hot) do
    local b = f.hots[i]
    if not b then b = CreateFrame("Button", nil, f.stage); f.hots[i] = b; b.l = {}; for k = 1, 4 do b.l[k] = b:CreateTexture(nil, "OVERLAY") end
      b.l[1]:SetPoint("TOPLEFT"); b.l[1]:SetPoint("TOPRIGHT"); b.l[1]:SetHeight(1); b.l[2]:SetPoint("BOTTOMLEFT"); b.l[2]:SetPoint("BOTTOMRIGHT"); b.l[2]:SetHeight(1); b.l[3]:SetPoint("TOPLEFT"); b.l[3]:SetPoint("BOTTOMLEFT"); b.l[3]:SetWidth(1); b.l[4]:SetPoint("TOPRIGHT"); b.l[4]:SetPoint("BOTTOMRIGHT"); b.l[4]:SetWidth(1)
      b.Lit = function(s, a) local r, g, bl = ns.Theme.C("accent"); for k = 1, 4 do s.l[k]:SetColorTexture(r, g, bl, a) end end
      b:SetScript("OnClick", function(s) UI.PlanWindow(module, title, s.to) end)
      b:HookScript("OnEnter", function(s) s:Lit(1); if GameTooltip then GameTooltip:SetOwner(s, "ANCHOR_TOP"); GameTooltip:SetText(s.nm); GameTooltip:AddLine("Click: its settings.", 1, 1, 1); GameTooltip:Show() end end); b:HookScript("OnLeave", function(s) s:Lit(s.to == f.page and .55 or 0); if GameTooltip then GameTooltip:Hide() end end) end
    b.to, b.nm = e[1], e[2]; b:ClearAllPoints(); b:SetPoint("TOPLEFT", e[3], "TOPLEFT", -3, 3); b:SetPoint("BOTTOMRIGHT", e[4], "BOTTOMRIGHT", 3, -3); b:SetFrameLevel((tonumber(f.host:GetFrameLevel()) or 1) + 30); b:Lit(e[1] == cur.id and .55 or 0); b:Show()
  end
  for i = #hot + 1, #f.hots do f.hots[i]:Hide() end
  -- the settings
  local top = FIND + STAGE + 8; local nt, nb, fn; if cur.plate and plan.note then nt, nb, fn = plan.note() end
  f.note:SetShown(nt ~= nil); if nt then f.note:ClearAllPoints(); f.note:SetPoint("TOPLEFT", NAV + GAP, -top); f.note.t:SetText(nt); f.note.b:SetLabel(nb); f.note.fn = fn; top = top + 31 end
  f.sc:ClearAllPoints(); f.sc:SetPoint("TOPLEFT", NAV + GAP, -top); f.sc:SetPoint("BOTTOMRIGHT", -10, 0)
  local v = f.v:Begin(AREA); local again = function() UI.PlanWindow(module, title) end; v:Columns(1)
  local q = f.q or ""; local found, nf = {}, 0; if q ~= "" then found, nf = UI.PlanFind(module, q); if nf == 0 then v:Text("Nothing found for \"" .. q .. "\". Try font, color, size, pet or threat.", true) end end
  for _, e in ipairs(found) do
    v:Card(e.page.label .. "  -  " .. e.card[1])
    if e.draw then e.draw(v, again) end
    for pass = 1, 2 do for _, r in ipairs(e.rows) do if (r[1].kind == "check") == (pass == 1) then UI.Row(v, module, r[1], again, r[2]) end end end
    v:EndCard()
  end
  f.rp:SetAlpha(q == "" and 1 or .35); f.rp:EnableMouse(q == "")
  for _, c in ipairs(q == "" and cur.cards or {}) do
    if c.draw and ok(module, c.need) then v:Card(c[1]); c.draw(v, again); v:EndCard()
    elseif ok(module, c.need) then
      local rows = {}; for _, r in ipairs(c[2]) do local sp = specOf(module, r); if sp and S.Applies(sp) and ok(module, r[3]) then rows[#rows + 1] = { sp, r[2] or sp.label } end end
      if #rows > 0 then
        v:Card(c[1])
        for pass = 1, 2 do for _, r in ipairs(rows) do if (r[1].kind == "check") == (pass == 1) then UI.Row(v, module, r[1], again, r[2]); if hit == r[1].key and v.last then UI.hit = v.last.b or v.last.f or v.last.t end end end end
        v:EndCard()
      end
    end
  end
  local used = tonumber(v:End()) or 200; f.setf:SetHeight(used + 6)
  if was ~= cur.id then f.sc:SetVerticalScroll(0) end
  f.fullH = math.max(y + 24 * 3 + 50, math.min(700, top + used + 56)); f:Apply(); f:Show(); if not f.up then f.up = true; f:Raise() end
  local mx = math.max(0, used + 6 - (tonumber(f.sc:GetHeight()) or 0)); if (f.sc:GetVerticalScroll() or 0) > mx then f.sc:SetVerticalScroll(mx) end f.Bar()
  return f
end
-- settings the plan forgot (the check report lists them)
function UI.PlanMissing(module)
  local plan = UI.Plans[module] and UI.Plans[module](); local out = {}; if not plan then return out end
  for _, sp in ipairs(S.List(module)) do if not pageWith(plan, sp.key) then out[#out + 1] = sp.key end end
  for _, gr in ipairs(plan.groups) do for _, p in ipairs(gr[2]) do for _, c in ipairs(p.cards) do for _, r in ipairs(c[2]) do if not r.spec and not S.Spec(module, r[1]) then out[#out + 1] = "unknown " .. r[1] end end end end end
  return out
end
ns.Mark("UI/SettingsUI")

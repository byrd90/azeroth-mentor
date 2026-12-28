-- SettingsUI: draws a module's declared settings (ns.Settings.Define) with the View layer: tabs when the module has more than one, two columns,
-- flat choices (no dropdowns), a tooltip on every row. Kinds: check, slider, choice, input, color. Loads only when a settings page is opened.
local ns = AzerothMentor5NS
local UI = {}
ns.SettingsUI = UI
local W, S = ns.Window, ns.Settings

-- size-like sliders (size, scale, width, height, font, spacing, length, distance) have no low ceiling: the top of the slider is three times the declared maximum
function UI.Range(sp) local lo, hi = sp.min or 0, sp.max or 100; local t = ((sp.key or "") .. " " .. (sp.label or "")):lower(); if t:find("size") or t:find("scale") or t:find("width") or t:find("height") or t:find("font") or t:find("spacing") or t:find("length") or t:find("distance") or t:find("thick") then hi = math.max(hi, math.floor(hi * 3)) end return lo, hi end
local function changed(module, key, v) S.Set(module, key, v); if ns.Preview and ns.Preview.win then ns.Preview.Refresh() end end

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
  local function one(sp)
    local val, key = S.Get(module, sp.key), sp.key
    local set = function(x) changed(module, key, x); if sp.test then pcall(sp.test, x) end again() end      -- a setting may carry test(value): picking a sound plays it
    local label = sp.label or key
    if ns.News and ns.News.Key(module, key) then label = label .. "  |cff66e673New|r" end      -- 5.0.606: a setting added lately
    if sp.kind == "check" then v:Check(label, val, function(x) set(x) end, sp.tip)
    elseif sp.kind == "slider" then local lo, hi = UI.Range(sp); v:Slider(label, val, lo, hi, sp.step or 1, set, sp.tip)
    elseif sp.kind == "choice" then if sp.dropdown then v:Dropdown(label, val, sp.choices or {}, set, sp.tip) else v:Choice(label, val, sp.choices or {}, set, sp.tip) end
    elseif sp.kind == "input" then v:Input(label, val, set, sp.tip)
    elseif sp.kind == "color" then v:Color(label, val, function(r, g, b) changed(module, key, { r, g, b }); again() end, sp.tip) end
    local def = sp.default
    local same = val == def or (type(val) == "table" and type(def) == "table" and val[1] == def[1] and val[2] == def[2] and val[3] == def[3])
    if hitKey == key and v.last then UI.hit = v.last.b or v.last.f or v.last.t end      -- the search asked for this one: its row lights up
    v:OnReset((not same) and function() changed(module, key, def); again() end or nil)      -- right-click a row: back to its default
  end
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
ns.Mark("UI/SettingsUI")

-- Profiles (ported from the 4.x Profiles.lua): save every Mentor setting and every module switch under a name, switch between names, and share them as a text string.
-- A profile holds only what you can change in Settings (the declared settings of every module, and which modules are on). Learned data (alts, history, prices, fight records,
-- window positions) is never in a profile. The text string is read by a small parser; it can never run code.
-- Differs from 4.6: 4.6 copied a list of its own settings keys; 5.0 reads the settings declarations, so every module's settings are covered without a second list.
-- The text starts with AMP5: (4.6 strings start with AMP1: and cannot be imported, they describe settings that no longer exist).
local ns = AzerothMentor5NS
local P = {}
ns.Profiles = P
local S, M, W = ns.Settings, ns.Modules, ns.Window
local MAX, MAXTEXT = 20, 300000

local function store() AzerothMentor5DB.profiles = type(AzerothMentor5DB.profiles) == "table" and AzerothMentor5DB.profiles or {}; local s = AzerothMentor5DB.profiles; s.list = type(s.list) == "table" and s.list or {}; return s end
local function clean(name) name = tostring(name or ""):gsub("^%s+", ""):gsub("%s+$", ""); return name:sub(1, 30) end
local function simple(v) local t = type(v); return t == "number" or t == "boolean" or t == "string" or t == "table" end
local function deep(v, d)
  if type(v) ~= "table" then return v end
  d = (d or 0) + 1; if d > 6 then return nil end
  local o = {}; for k, x in pairs(v) do if (type(k) == "string" or type(k) == "number") and simple(x) then o[k] = deep(x, d) end end
  return o
end

-- a module declares its settings when its folder loads, so load the folders of the modules that are on before reading or applying a profile (only when you ask for it)
local function loadAll()
  for _, k in ipairs(M.Keys()) do local d = M.Get(k); if d and d.group and M.Enabled(k) then pcall(ns.Load, d.group) end end
end
-- what makes up a profile: { mods = { key = false (only the ones that are off) }, set = { module = { key = value } (only values that differ from the default) } }
function P.Snapshot()
  loadAll()
  local snap = { mods = {}, set = {} }
  for _, k in ipairs(M.Keys()) do if not M.Enabled(k) then snap.mods[k] = false end end
  local m = AzerothMentor5DB.m or {}
  for _, mod in ipairs(S.Modules()) do
    local sv = m[mod]
    if type(sv) == "table" then
      for _, sp in ipairs(S.List(mod)) do
        local v = sv[sp.key]
        if v ~= nil and v ~= sp.default and simple(v) then snap.set[mod] = snap.set[mod] or {}; snap.set[mod][sp.key] = deep(v) end
      end
    end
  end
  return snap
end
function P.Names()
  local out = {}; for n in pairs(store().list) do out[#out + 1] = n end
  table.sort(out, function(a, b) return a:lower() < b:lower() end)
  return out
end
function P.Count() local n = 0; for _ in pairs(store().list) do n = n + 1 end return n end
function P.Save(name)
  name = clean(name); if name == "" then return nil, "Type a name first." end
  if not store().list[name] and P.Count() >= MAX then return nil, "That is " .. MAX .. " profiles. Delete one first." end
  store().list[name] = P.Snapshot(); store().active = name
  return true
end
-- put a snapshot into use: every declared setting takes the saved value or goes back to its default; every module is on unless the profile says off
function P.Apply(snap)
  loadAll()
  if type(snap) ~= "table" or type(snap.mods) ~= "table" or type(snap.set) ~= "table" then return nil, "That profile is empty." end
  local nSet, nMod = 0, 0
  for _, k in ipairs(M.Keys()) do
    local want = snap.mods[k] ~= false
    if M.Enabled(k) ~= want then M.SetEnabled(k, want); nMod = nMod + 1 end
  end
  for _, mod in ipairs(S.Modules()) do
    local saved = type(snap.set[mod]) == "table" and snap.set[mod] or {}
    for _, sp in ipairs(S.List(mod)) do
      local v = saved[sp.key]
      if v == nil or type(v) ~= type(sp.default) then v = sp.default end
      if S.Get(mod, sp.key) ~= v then S.Set(mod, sp.key, v); nSet = nSet + 1 end
    end
  end
  if type(snap.look) == "table" then AzerothMentor5DB.look = deep(snap.look); ns.Theme.Refresh() end
  return true, nil, nSet, nMod
end
function P.Use(name)
  local s = store().list[name]; if not s then return nil, "No such profile." end
  local ok, err, a, b = P.Apply(s)
  if ok then store().active = name end
  return ok, err, a, b
end
function P.Delete(name) store().list[name] = nil; if store().active == name then store().active = nil end end

-- ---------- text string (no code is ever run) ----------
local function esc(s) return (s:gsub("\\", "\\\\"):gsub('"', '\\"'):gsub("\n", "\\n")) end
local function ser(v, out, d)
  local t = type(v)
  if t == "number" then out[#out + 1] = ("%.14g"):format(v)
  elseif t == "boolean" then out[#out + 1] = v and "true" or "false"
  elseif t == "string" then out[#out + 1] = '"' .. esc(v) .. '"'
  elseif t == "table" and d < 8 then
    out[#out + 1] = "{"
    local keys = {}; for k in pairs(v) do if type(k) == "string" or type(k) == "number" then keys[#keys + 1] = k end end
    table.sort(keys, function(a, b) if type(a) ~= type(b) then return type(a) == "number" end return a < b end)
    for _, k in ipairs(keys) do
      local x = v[k]
      if simple(x) then ser(k, out, d + 1); out[#out + 1] = "="; ser(x, out, d + 1); out[#out + 1] = "," end
    end
    out[#out + 1] = "}"
  else out[#out + 1] = "false" end
end
function P.Export(snap) local out = {}; ser(snap or P.Snapshot(), out, 0); return "AMP5:" .. table.concat(out) end
function P.Parse(text)
  loadAll()
  text = tostring(text or ""):match("^%s*(.-)%s*$")
  if text:sub(1, 5) ~= "AMP5:" then
    if text:sub(1, 5) == "AMP1:" then return nil, "That string is from Azeroth Mentor 4.6. Its settings do not match 5.0, so it cannot be imported." end
    return nil, "That is not a Mentor settings string (it should start with AMP5:)."
  end
  if #text > MAXTEXT then return nil, "That string is too long." end
  local s, i, nodes = text, 6, 0
  local function fail(m) error(m, 0) end
  local function ws() while true do local c = s:sub(i, i); if c == " " or c == "\n" or c == "\t" or c == "\r" then i = i + 1 else break end end end
  local val
  val = function(d)
    if d > 8 then fail("nested too deep") end
    nodes = nodes + 1; if nodes > 30000 then fail("too big") end
    ws(); local c = s:sub(i, i)
    if c == "{" then
      i = i + 1; local t = {}
      while true do
        ws(); if s:sub(i, i) == "}" then i = i + 1; return t end
        local k = val(d + 1); if type(k) ~= "string" and type(k) ~= "number" then fail("bad key") end
        ws(); if s:sub(i, i) ~= "=" then fail("expected =") end; i = i + 1
        t[k] = val(d + 1)
        ws(); if s:sub(i, i) == "," then i = i + 1 end
      end
    elseif c == '"' then
      i = i + 1; local buf = {}
      while true do
        local ch = s:sub(i, i); if ch == "" then fail("unfinished text") end
        if ch == "\\" then local n = s:sub(i + 1, i + 1); buf[#buf + 1] = (n == "n") and "\n" or n; i = i + 2
        elseif ch == '"' then i = i + 1; return table.concat(buf)
        else buf[#buf + 1] = ch; i = i + 1 end
      end
    elseif s:sub(i, i + 3) == "true" then i = i + 4; return true
    elseif s:sub(i, i + 4) == "false" then i = i + 5; return false
    else
      local num = s:match("^-?%d+%.?%d*[eE]?[+-]?%d*", i)
      if not num or num == "" then fail("unexpected text at " .. i) end
      i = i + #num; local n = tonumber(num); if not n then fail("bad number") end; return n
    end
  end
  local ok, res = xpcall(val, function(e) return e end, 0)
  if not ok then return nil, "Could not read that string: " .. tostring(res) end
  if type(res) ~= "table" or type(res.mods) ~= "table" or type(res.set) ~= "table" then return nil, "That string holds no Mentor settings." end
  -- keep only modules and settings this version declares, with the right kind of value
  local snap = { mods = {}, set = {} }
  for _, k in ipairs(M.Keys()) do if res.mods[k] == false then snap.mods[k] = false end end
  local n = 0
  for mod, t in pairs(res.set) do
    if type(mod) == "string" and type(t) == "table" then
      for key, v in pairs(t) do
        local sp = S.Spec(mod, key)
        if sp and type(v) == type(sp.default) then snap.set[mod] = snap.set[mod] or {}; snap.set[mod][key] = v; n = n + 1 end
      end
    end
  end
  if n == 0 and not next(snap.mods) then return nil, "That string holds no settings this version knows." end
  return snap
end

-- ---------- window ----------
local st = { name = "", imp = "", confirm = nil }
local win, paint
local MODEWORD = { { "all", "Shared", "One set for all your characters." }, { "class", "Class", "One set for each class: your warlocks share one, your druids another." }, { "char", "Own", "This character has a set of its own." } }
function P.Mode(mode, def)
  loadAll()      -- so that every setting is known before a set is made
  local reload = S.SetMode(mode, def)
  if reload then st.reload = true elseif not def then st.reload = nil end
  paint()
end
local function modeRow(y, label, def, tip)
  local t = W.text(win.body, "GameFontHighlightSmall", "text"); t:SetPoint("TOPLEFT", 0, y - 4); t:SetText(label); local row = {}
  for i, m in ipairs(MODEWORD) do
    local b = W.Button(win.body, m[2], function() P.Mode(m[1], def) end, 70, 20); b:SetPoint("TOPLEFT", 110 + (i - 1) * 74, y); W.Tip(b, m[2], m[3] .. " " .. tip, "ANCHOR_TOP"); row[m[1]] = b
  end
  return row
end
paint = function()
  if not win then return end
  local mode, def = S.Mode(), S.DefaultMode()
  for k, b in pairs(win.mine) do b:SetSelected(k == mode) end
  for k, b in pairs(win.others) do b:SetSelected(k == def) end
  win.live:SetText("Now using " .. S.SlotName() .. "."); win.reload:SetShown(st.reload and true or false)
  local names = P.Names()
  local act = store().active
  win.state:SetText(act and ("In use: " .. act .. "  (saved settings are not changed until you save again)") or "No profile is in use yet.")
  win.none:SetShown(#names == 0)
  for i = 1, math.max(#names, #win.rows) do
    local n, r = names[i], win.rows[i]
    if n and not r then
      r = _G.CreateFrame("Frame", nil, win.body); r:SetSize(456, 24)
      r.use = W.Button(r, "", nil, 190, 20); r.use:SetPoint("LEFT", 8, 0)
      r.del = W.Button(r, "Delete", nil, 120, 20); r.del:SetPoint("LEFT", r.use, "RIGHT", 6, 0)
      r.share = W.Button(r, "Share", nil, 60, 20); r.share:SetPoint("LEFT", r.del, "RIGHT", 6, 0)
      win.rows[i] = r
    end
    if n then
      r:ClearAllPoints(); r:SetPoint("TOPLEFT", win.body, "TOPLEFT", 0, -236 - (i - 1) * 26); W.Dress(r, { i = i, edge = act == n and { .4, .9, .5 } or nil })
      r.use:SetLabel((act == n and "In use: " or "Use: ") .. n); r.use:SetSelected(act == n)
      r.use:SetScript("OnClick", function() local ok, err, a, b = P.Use(n); ns.Say(ok and ("Using profile " .. n .. ": " .. a .. " settings and " .. b .. " module switches changed.") or err); paint() end)
      r.del:SetLabel(st.confirm == n and "Click again to delete" or "Delete")
      r.del:SetScript("OnClick", function() if st.confirm == n then P.Delete(n); st.confirm = nil else st.confirm = n end; paint() end)
      r.share:SetScript("OnClick", function() ns.TestWin.Copy("Settings string for profile " .. n .. " (click in the box, Ctrl+A, Ctrl+C):\n\n" .. P.Export(store().list[n])) end)
      r:Show()
    elseif r then r:Hide() end
  end
  W.Banner(win, { icon = "Interface\\Icons\\INV_Misc_Book_09", a = S.SlotName():gsub("^%l", string.upper), b = act and ("Profile: " .. act) or "Window places are always shared", bar = #names / MAX, barl = #names .. " of " .. MAX .. " saved", barr = "" })
  local y = 236 + math.max(#names, 1) * 26 + 8
  win.imHead:ClearAllPoints(); win.band3:ClearAllPoints(); win.band3:SetPoint("TOPLEFT", win.body, "TOPLEFT", 0, -y); win.imHead:SetPoint("TOPLEFT", win.body, "TOPLEFT", 8, -y - 5)
  win.im:ClearAllPoints(); win.im:SetPoint("TOPLEFT", win.body, "TOPLEFT", 8, -y - 30)
  win.imBtn:ClearAllPoints(); win.imBtn:SetPoint("LEFT", win.im, "RIGHT", 8, 0)
  win.exBtn:ClearAllPoints(); win.exBtn:SetPoint("TOPLEFT", win.body, "TOPLEFT", 0, -y - 56)
  win.fullH = y + 124; win:Apply()
end
local function build()
  win = W.New({ key = "profiles", title = "Profiles", w = 480, h = 360 })
  local b = win.body
  win.help = W.text(b, "GameFontHighlightSmall", "dim"); win.help:SetPoint("TOPLEFT", 8, -106); win.help:SetWidth(440); win.help:SetJustifyH("LEFT")
  win.help:SetText("Who uses which set")
  local function band(y, c) local r = CreateFrame("Frame", nil, b); r:SetSize(456, 22); r:SetPoint("TOPLEFT", 0, y); r:SetFrameLevel(math.max(1, b:GetFrameLevel())); W.Dress(r, { head = true, rgb = c }); return r end
  band(-101); win.band2 = band(-178, { 1, .78, .3 }); win.band3 = band(-300, { .4, .8, 1 })
  win.mine = modeRow(-128, "This character", false, "A new set starts as a copy of what you have now.")
  win.others = modeRow(-152, "Other characters", true, "This is for characters that have not chosen yet.")
  win.live = W.text(b, "GameFontNormalSmall", "text"); win.live:SetPoint("TOPLEFT", 0, -72); win.live:Hide()
  win.reload = W.Button(b, "Reload", function() if _G.ReloadUI then _G.ReloadUI() end end, 70, 20); win.reload:SetPoint("TOPLEFT", 332, -128); win.reload:Hide()
  W.Tip(win.reload, "Reload", "That set already exists. It is taken when the interface loads.", "ANCHOR_TOP")
  win.namedHead = W.text(b, "GameFontNormalSmall", "accent"); win.namedHead:SetPoint("TOPLEFT", 8, -183); win.namedHead:SetText("Saved profiles")
  win.state = W.text(b, "GameFontNormalSmall", "text"); win.state:SetPoint("TOPLEFT", 0, -116); win.state:Hide(); win.state:SetWidth(455); win.state:SetJustifyH("LEFT")
  win.nm = _G.CreateFrame("EditBox", nil, b, "InputBoxTemplate"); win.nm:SetSize(200, 20); win.nm:SetPoint("TOPLEFT", 8, -208); win.nm:SetAutoFocus(false); win.nm:SetMaxLetters(30)
  win.nm:SetScript("OnTextChanged", function(s) st.name = s:GetText() end)
  win.nm:SetScript("OnEnterPressed", function(s) s:ClearFocus() end); win.nm:SetScript("OnEscapePressed", function(s) s:ClearFocus() end)
  win.save = W.Button(b, "Save", function() local ok, err = P.Save(st.name); ns.Say(ok and ("Profile saved: " .. clean(st.name)) or err); paint() end, 70, 22)
  win.save:SetPoint("LEFT", win.nm, "RIGHT", 10, 0)
  win.rows = {}
  win.none = W.text(b, "GameFontDisableSmall", "dim"); win.none:SetPoint("TOPLEFT", 4, -240); win.none:SetText("None yet. Type a name and press Save.")
  win.imHead = W.text(b, "GameFontNormalSmall", "text"); win.imHead:SetText("Share")
  W.Tip(win.band3, "Share", "Paste someone's settings string and press Import: it becomes a new profile. Export gives you your own string.", "ANCHOR_TOP"); win.band3:EnableMouse(true)
  win.im = _G.CreateFrame("EditBox", nil, b, "InputBoxTemplate"); win.im:SetSize(330, 20); win.im:SetAutoFocus(false); win.im:SetMaxLetters(0)
  win.im:SetScript("OnTextChanged", function(s) st.imp = s:GetText() end)
  win.im:SetScript("OnEnterPressed", function(s) s:ClearFocus() end); win.im:SetScript("OnEscapePressed", function(s) s:ClearFocus() end)
  win.imBtn = W.Button(b, "Import", function()
    local snap, err = P.Parse(st.imp); if not snap then ns.Say(err); return end
    if P.Count() >= MAX then ns.Say("That is " .. MAX .. " profiles. Delete one first."); return end
    local n, k = "Imported", 1
    while store().list[n] do k = k + 1; n = "Imported " .. k end
    store().list[n] = snap; ns.Say("Imported as profile " .. n .. ". Press Use next to it to switch to it."); st.imp = ""; win.im:SetText(""); paint()
  end, 70, 22)
  win.exBtn = W.Button(b, "Export mine", function() ns.TestWin.Copy("Your current settings (click in the box, Ctrl+A, Ctrl+C):\n\n" .. P.Export()) end, 110, 22)
end
function P.Open() if not win then build() end; win:Show(); win:Raise(); paint() end

function P.Report()
  local snap = P.Snapshot()
  local nm, ns2 = 0, 0
  for _ in pairs(snap.mods) do nm = nm + 1 end
  for _, t in pairs(snap.set) do for _ in pairs(t) do ns2 = ns2 + 1 end end
  local L = { "Profiles check", ("Module on: %s. Saved profiles: %d of %d. In use: %s"):format(tostring(M.IsOn("profiles")), P.Count(), MAX, tostring(store().active or "none")),
    ("Right now: %d modules switched off, %d settings changed from their defaults, string length %d"):format(nm, ns2, #P.Export()) }
  local back, err = P.Parse(P.Export())
  L[#L + 1] = "Export then read back: " .. (back and "ok" or tostring(err))
  local pp = AzerothMentor5DB.profiles; L[#L + 1] = ("This character: %s, others: %s, now using %s"):format(tostring((S.Mode())), S.DefaultMode(), S.SlotName())
  for k in pairs(pp.slots or {}) do L[#L + 1] = "  put away: " .. S.SlotName(k) end
  L[#L + 1] = "Not in a profile: window places, alts, history, prices, fight records, the setup draft."
  return table.concat(L, "\n")
end
function P.Preview()
  ns.Preview.Show("profiles", "Profiles preview", function(p)
    p:Box(0, 0, 330, 80, .09, .09, .12, .96); p:Text(8, 6, "In use: Healer", 1, .82, .3); p:Text(8, 26, "Use: Healer     Delete     Share", .8, .8, .8, 300); p:Text(8, 44, "Use: Tank     Delete     Share", .8, .8, .8, 300); p:Text(8, 62, "AMP5:{mods={...},set={...}}", .5, .7, 1, 310)
  end)
end

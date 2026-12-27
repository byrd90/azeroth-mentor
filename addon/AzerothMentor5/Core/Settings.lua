-- Core/Settings: every module declares its settings ONCE here (key, default, kind, label, tip, games, section, tab, preview, detect).
-- Saved per module in AzerothMentor5DB.m[module]; the settings page, the search and "Set default" all read the same declarations.
--   ns.Settings.Define("items", { { key = "sellIcon", default = true, kind = "check", label = "Sell price", tip = "..." } })
--   ns.Settings.Get("items", "sellIcon")    ns.Settings.Set("items", "sellIcon", false)    ns.Settings.OnChange("items", owner, fn)
-- The drawing of a page (ns.SettingsUI.Draw) lives in the UI folder and loads only when a page is opened.
local _, ns = ...
local S = {}
ns.Settings = S

local defs, order, subs = {}, {}, {}
local function db() AzerothMentor5DB = AzerothMentor5DB or {}; AzerothMentor5DB.m = AzerothMentor5DB.m or {}; return AzerothMentor5DB.m end

function S.Define(module, list)
  if not defs[module] then defs[module] = { list = {}, by = {} }; order[#order + 1] = module end
  local d = defs[module]
  for _, sp in ipairs(list) do
    if not d.by[sp.key] then d.list[#d.list + 1] = sp end
    d.by[sp.key] = sp
  end
  local p = type(AzerothMentor5DB) == "table" and AzerothMentor5DB.profiles; local k = type(p) == "table" and p.keys      -- a folder that loads later adds its settings to the list used for sets per character
  if k then k[module] = k[module] or {}; for _, sp in ipairs(list) do k[module][sp.key] = true end end
end
function S.List(module) local d = defs[module]; return d and d.list or {} end
function S.Modules() return order end
function S.Spec(module, key) local d = defs[module]; return d and d.by[key] end

function S.Get(module, key)
  local m = db()[module]
  local v = m and m[key]
  if v == nil then local sp = S.Spec(module, key); v = sp and sp.default end
  return v
end
function S.Set(module, key, v)
  local d = db(); d[module] = d[module] or {}
  local sp = S.Spec(module, key)
  if sp and v == sp.default then d[module][key] = nil else d[module][key] = v end   -- only what differs from the default is saved
  local l = subs[module]
  if ns.Modules and ns.Modules.Wake then ns.Modules.Wake(module) end
  if l then for _, x in ipairs(l) do local ok, e = pcall(x.fn, key, v); if not ok then ns.Err("settings " .. module .. " " .. tostring(x.owner), e) end end end
end
function S.OnChange(module, owner, fn) subs[module] = subs[module] or {}; table.insert(subs[module], { owner = owner, fn = fn }) end
function S.Notify(module) local l = subs[module]; if l then for _, x in ipairs(l) do pcall(x.fn, nil, nil) end end end
-- 5.0.742: a reset clears the feature's settings and where its buttons sit, nothing else. The same saved table also holds what the feature has learned (fights, recipes, tames, goals), and that used to go too.
local PLACE = { heal = true, manaitems = true, food = true }
function S.Reset(module)
  local t, d = db()[module], defs[module]
  if type(t) == "table" then
    if d then for k in pairs(d.by) do t[k] = nil end end
    if PLACE[module] then t.pos, t.order, t.off = nil, nil, nil end
    if next(t) == nil then db()[module] = nil end
  end
  if ns.Modules and ns.Modules.Wake then ns.Modules.Wake(module) end
  local l = subs[module]; if l then for _, x in ipairs(l) do pcall(x.fn, nil, nil) end end
end

-- every folder that holds settings, so a reset reaches features that have not been opened yet this session
function S.LoadFor(keys)
  if not (ns.Modules and ns.Load) then return end
  for _, k in ipairs(keys or ns.Modules.Keys()) do local m = ns.Modules.Get(k); if m and m.group then pcall(ns.Load, m.group) end end
end

-- does this setting apply to the running game? (games = { forever = true } or nil for all)
-- class = "HUNTER" (or { HUNTER = true, ... }) hides a setting from everyone else
local myClass
function S.Applies(sp)
  if sp.games ~= nil and sp.games[ns.Game.key] ~= true then return false end
  if sp.class ~= nil then
    if not myClass and _G.UnitClass then local _, t = _G.UnitClass("player"); if type(t) == "string" then myClass = t end end
    if myClass then
      if type(sp.class) == "table" then return sp.class[myClass] == true end
      return sp.class == myClass
    end
  end
  return true
end

-- search across every declared setting (label, tip, section, tab)
function S.Search(text)
  text = tostring(text or ""):lower(); local out = {}
  if text == "" then return out end
  for _, m in ipairs(order) do
    for _, sp in ipairs(defs[m].list) do
      local hay = ((sp.label or "") .. " " .. (sp.tip or "") .. " " .. (sp.section or "") .. " " .. (sp.tab or "")):lower()
      if hay:find(text, 1, true) and S.Applies(sp) then out[#out + 1] = { module = m, spec = sp } end
    end
  end
  return out
end

-- ---------- whose settings (5.0.733): shared by all characters, one set per class, or one of the character's own ----------
-- AzerothMentor5DB always holds ONE set in use (settings, module switches, look). The other sets wait in profiles.slots. The only swap is while the add-on loads, before anything has read a setting:
-- a character whose set is not the one in use puts that one away and takes its own. Learned data, window places and saved profiles are never touched.
-- profiles.keys = which saved values are settings (the same tables also hold learned data); it is written when you first choose, and added to as folders load.
-- 5.0.736: things you set by hand that are not on a settings page but belong to a set: where the item buttons and quest bars sit, and each button's order and skipped items
local BTN = { "pos", "order", "off", "custom" }
local EXTRA = { heal = BTN, manaitems = BTN, food = BTN }
local EXTRATOP = { "toastpos", "toastposbars" }
local MODES = { all = true, class = true, char = true }
local function pr() local d = AzerothMentor5DB; d.profiles = type(d.profiles) == "table" and d.profiles or {}; return d.profiles end
local function copy(v, n) if type(v) ~= "table" then return v end n = (n or 0) + 1; if n > 8 then return nil end local o = {}; for k, x in pairs(v) do o[k] = copy(x, n) end return o end
local function whoAmI()
  local ok, n = pcall(_G.UnitName, "player"); local ok2, r = pcall(_G.GetRealmName); local ok3, _, c = pcall(_G.UnitClass, "player")
  if not (ok and ok3 and type(n) == "string" and n ~= "" and n ~= "Unknown" and n ~= _G.UNKNOWNOBJECT and type(c) == "string") then return nil end
  return n .. "-" .. (ok2 and type(r) == "string" and r or "?"), c
end
function S.Mode() local p, me = pr(), whoAmI(); return p.use and me and p.use[me] or p.def or "all", p.use and me and p.use[me] ~= nil end
function S.DefaultMode() return pr().def or "all" end
local function slotOf(mode) local me, c = whoAmI(); if not me then return nil end return mode == "char" and "char:" .. me or mode == "class" and "class:" .. c or "all" end
function S.SlotName(slot) slot = slot or pr().live or "all"; local k, v = slot:match("^(%a+):(.+)$"); if k == "class" then return ((_G.LOCALIZED_CLASS_NAMES_MALE or {})[v] or v) .. " set" elseif k == "char" then return (v:gsub("%-.*$", "")) .. "'s own set" end return "the shared set" end
local function learnKeys()
  local k = pr().keys or {}; pr().keys = k
  for m, d in pairs(defs) do k[m] = k[m] or {}; for key in pairs(d.by) do k[m][key] = true end end
  return k
end
local function pack()      -- the set in use, as a copy
  local out, m = { set = {}, mods = copy(AzerothMentor5DB.mod or {}), look = copy(AzerothMentor5DB.look or {}) }, db()
  for mod, keys in pairs(pr().keys or {}) do
    local sv = m[mod]
    if type(sv) == "table" then for key in pairs(keys) do if sv[key] ~= nil then out.set[mod] = out.set[mod] or {}; out.set[mod][key] = copy(sv[key]) end end end
  end
  out.x, out.top = {}, {}
  for mod, keys in pairs(EXTRA) do local sv = m[mod]; out.x[mod] = {}; if type(sv) == "table" then for _, k in ipairs(keys) do out.x[mod][k] = copy(sv[k]) end end end
  for _, k in ipairs(EXTRATOP) do out.top[k] = copy(m[k]) end
  return out
end
local function unpackSet(s)
  local m = db()
  if s.x and s.top then      -- a set put away by an older version does not have these: then they stay as they are
    for mod, keys in pairs(EXTRA) do
      if type(m[mod]) == "table" or next(s.x[mod] or {}) then m[mod] = type(m[mod]) == "table" and m[mod] or {}; for _, k in ipairs(keys) do m[mod][k] = copy((s.x[mod] or {})[k]) end end
    end
    for _, k in ipairs(EXTRATOP) do m[k] = copy(s.top[k]) end
  end
  for mod, keys in pairs(pr().keys or {}) do
    local new = s.set and s.set[mod]
    if type(m[mod]) == "table" or new then
      m[mod] = type(m[mod]) == "table" and m[mod] or {}
      for key in pairs(keys) do m[mod][key] = new and copy(new[key]) or nil; if new and new[key] == false then m[mod][key] = false end end
    end
  end
  AzerothMentor5DB.mod = copy(s.mods or {}); AzerothMentor5DB.look = copy(s.look or {})
end
-- while the add-on loads: the right set for this character
function S.ScopeLogin()
  if type(AzerothMentor5DB) ~= "table" or type(AzerothMentor5DB.profiles) ~= "table" then return true end
  local p = pr(); if not p.keys then return true end      -- nobody ever chose anything but shared
  local want = slotOf((S.Mode())); if not want then return false end
  local live = p.live or "all"; if want == live then return true end
  p.slots = p.slots or {}
  p.slots[live] = pack()
  if p.slots[want] then unpackSet(p.slots[want]); p.slots[want] = nil end      -- a set that does not exist yet starts as a copy of the one in use
  p.live = want
  return true
end
-- you choose. A new set starts as a copy of what you have now and is in use at once. A set that already exists is taken at the next reload; returns true then.
function S.SetMode(mode, asDefault)
  if not MODES[mode] then return nil end
  local p, me = pr(), whoAmI(); if not me then return nil end
  learnKeys(); p.use = p.use or {}; p.slots = p.slots or {}
  if asDefault then
    if not p.use[me] then p.use[me] = (S.Mode()) end      -- the default is for the characters that have not chosen; this one stays as it is
    p.def = mode ~= "all" and mode or nil; return false
  end
  p.use[me] = mode
  local want, live = slotOf(mode), p.live or "all"
  if want == live then return false end
  if p.slots[want] then return true end
  p.slots[live] = pack(); p.live = want
  return false
end
do
  local f = CreateFrame("Frame"); f:RegisterEvent("ADDON_LOADED"); f:RegisterEvent("PLAYER_LOGIN")
  f:SetScript("OnEvent", function(s, e, name)
    if e == "ADDON_LOADED" and name ~= "AzerothMentor5" then return end
    if not s.done then local ok, done = pcall(S.ScopeLogin); if not ok then ns.Err("settings sets", done) end; s.done = not ok or done end
    if e == "PLAYER_LOGIN" then s:UnregisterAllEvents(); if type(AzerothMentor5DB) == "table" and pr().keys then learnKeys() end end
  end)
end

-- 4.6 saved variables (MentorNextDB): read once, never changed; the mapping is in Tools
function S.NeedsMigration()
  db()
  local m = AzerothMentor5DB.migrated; return type(_G.MentorNextDB) == "table" and (not m or (m.step or 0) < 8)
end
ns.Mark("Core/Settings")

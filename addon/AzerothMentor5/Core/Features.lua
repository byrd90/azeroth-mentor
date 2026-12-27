-- Core/Features: every feature registers here with a public-ready flag.
-- RULE: a feature that is not ready for the public build is OFF for everyone, and can only be switched on in Dev mode.
-- A release build ships with Dev mode off, so unfinished work can live in the tree and in the beta without ever reaching players.
--   ns.Feature("lab", { label = "Rotation Lab", ready = false })   register (ready = true when it is fit for the public)
--   if ns.FeatureOn("lab") then ... end                            ask before showing or running it
local _, ns = ...
ns.Features = ns.Features or {}
ns.featureOrder = ns.featureOrder or {}

local function db() AzerothMentor5DB = AzerothMentor5DB or {}; AzerothMentor5DB.features = AzerothMentor5DB.features or {}; return AzerothMentor5DB end

-- Two levels. DEBUG mode (/am5 debug): the tester tools, so a tester can send reports. DEV mode: the author's own: Set default, Resets, the Defaults window,
-- the collector and unfinished features. Dev needs the author's code, so a tester cannot set a default or a reset by accident. Dev also counts as Debug.
local function hash(s) local h = 5381; for i = 1, #s do h = (h * 33 + s:byte(i)) % 4294967291 end return h end
-- Dev mode: saved for the whole account (one switch for every character), stays on through updates, never shipped on.
function ns.DevMode()
  local d = db(); if d.devMode ~= nil then d.devMode = nil end      -- drops the old flag
  if d.devAccount == true then return true end
  local g = _G.UnitGUID and _G.UnitGUID("player")   -- a character that had it on before this change brings the whole account with it
  if type(g) == "string" and type(d.devChars) == "table" and d.devChars[g] == true then d.devAccount = true; d.devChars = nil; return true end
  return false
end
function ns.DebugMode() return db().debugMode == true or ns.DevMode() end
-- the Dev/Debug buttons that sit on each page (Set default, Open test marks, "did it work?" prompts, ...): Dev tools > Dev buttons hides them without leaving Dev mode (the Dev tools menu entry stays)
function ns.DevUI() return ns.DevMode() and db().hideDevUI ~= true end
function ns.DebugUI() return ns.DebugMode() and db().hideDevUI ~= true end
function ns.SetHideDevUI(on) db().hideDevUI = on and true or nil; if ns.OnFeatureChange then pcall(ns.OnFeatureChange) end end
function ns.SetDevMode(on)
  local d = db(); d.devMode = nil; d.devChars = nil; d.devAccount = on and true or nil
  if ns.OnFeatureChange then pcall(ns.OnFeatureChange) end
end
function ns.SetDebugMode(on) db().debugMode = on and true or nil; if ns.OnFeatureChange then pcall(ns.OnFeatureChange) end end
function ns.TryDev() ns.SetDevMode(not ns.DevMode()); return true end      -- /am5 dev switches Dev mode on or off. No code; the command is simply not listed anywhere in the addon.

function ns.Feature(key, o)
  o = o or {}
  if not ns.Features[key] then ns.featureOrder[#ns.featureOrder + 1] = key end
  ns.Features[key] = { key = key, label = o.label or key, ready = o.ready == true, note = o.note, tester = o.tester }
end

-- on = ready and not turned off by the player; or (not ready) Dev mode is on and it was not turned off
function ns.FeatureOn(key)
  local f = ns.Features[key]; if not f then return false end
  local saved = db().features[key]
  if f.ready then return saved ~= false end
  return (f.tester and ns.DebugMode() or ns.DevMode()) and saved ~= false
end

function ns.SetFeature(key, on)
  if not ns.Features[key] then return end
  if on == false then db().features[key] = false else db().features[key] = nil end
  if ns.OnFeatureChange then pcall(ns.OnFeatureChange, key) end
end

-- what the Dev window prints
function ns.FeatureReport()
  local L = { ("Dev mode: %s"):format(ns.DevMode() and "ON (features that are not public-ready can run)" or "off (public behaviour)") }
  for _, k in ipairs(ns.featureOrder) do
    local f = ns.Features[k]
    L[#L + 1] = ("  %-14s %-22s %s  %s"):format(k, f.label, f.ready and "public-ready" or "DEV ONLY", ns.FeatureOn(k) and "ON" or "off")
  end
  return table.concat(L, "\n")
end

ns.Feature("dev", { label = "Dev tools", ready = true })
ns.Feature("shell", { label = "Main window (design 1C/3A)", ready = true })
ns.Feature("collector", { label = "Data collector", ready = false, tester = true, note = "tester data (Debug mode)" })
ns.Feature("debug", { label = "Debug tools", ready = false, tester = true, note = "tester tools (Debug mode)" })
ns.Feature("testwin", { label = "Blank test windows", ready = true })
ns.Mark("Core/Features")

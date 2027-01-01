-- NextPress 2.0.0 - Init: namespace, version detection and THE VERSION RULE.
-- Display only: NextPress never casts, targets or presses anything. Author: byrd90. License: MIT.
--
-- VERSION RULE (see RULES.md, rule 1): every piece of game data (rotations, defensives, spell names,
-- item IDs) belongs to exactly one game version. Data files call NP:ForVersion("RETAIL"|"FOREVER"|"CLASSIC", fn).
-- Only the builder for the version you are playing ever runs; the others are dropped without being read,
-- so Classic data can never show in Forever or Retail (and the reverse). Saved rotations, defensives and
-- bug reports are stored under the version key too.
local ns = AzerothMentor5NS
local NP = {}
ns.NP = NP
NP.ADDON = "AzerothMentor5_NextPress"
NP.VERSION = "2.3.3"
NP.PREFIX = "|cff33ccffNextPress|r"

-- ===== Version detection =====
-- Retail (Midnight): WOW_PROJECT_ID == WOW_PROJECT_MAINLINE (1), interface 12xxxx.
-- WoW Forever: WOW_PROJECT_CAMELOT (18) on current builds; early beta builds reported 1, so the 16xxx interface
--   number is also checked. Forever uses the modern API with
--   Midnight's hidden ("secret") combat values.
-- Classic Era: WOW_PROJECT_CLASSIC (2), interface 115xx.
local function detect() return "FOREVER" end   -- 5.0 beta: Forever only
NP.FLAVOR = detect()
NP.FLAVOR_NAMES = { FOREVER = "WoW Forever" }
NP.FLAVOR_NAME = NP.FLAVOR_NAMES[NP.FLAVOR]
NP.IS_FOREVER = true
-- Retail and Forever share the modern API and hide combat values from addons.
NP.MODERN = true

-- ===== The version rule =====
NP.DATA = {}          -- class data for THIS version only: NP.DATA[CLASS] = { specs = {...}, defensives = {...} }
NP.dataSource = nil   -- note shown in options (where the default lists came from)
function NP:ForVersion(flavor, builder)
  if flavor ~= NP.FLAVOR then return false end -- other versions: never executed, never stored
  local ok, err = pcall(builder, NP.DATA, NP)
  if not ok then NP.pendingErrors = NP.pendingErrors or {}; table.insert(NP.pendingErrors, "data(" .. flavor .. "): " .. tostring(err)) end
  return ok
end

-- ===== Small shared helpers =====
local issecret = _G.issecretvalue
function NP.secret(v) return issecret ~= nil and issecret(v) or false end
local secret = NP.secret
-- Plain number only (secret or non-number -> nil).
function NP.num(v) if type(v) == "number" and not secret(v) then return v end end
-- Plain boolean only (secret -> nil).
function NP.bool(v) if type(v) == "boolean" and not secret(v) then return v end end
-- pcall that drops secret results (returns nothing when any result is secret).
-- AM-PERF: no table per call. Returns the first 12 results; nothing at all when any of them is secret.
local function pchk(ok, a, b, c, d, e, f, g, h, i, j, k, l)
  if not ok then return end
  if secret(a) or secret(b) or secret(c) or secret(d) or secret(e) or secret(f) or secret(g) or secret(h) or secret(i) or secret(j) or secret(k) or secret(l) then return end
  return a, b, c, d, e, f, g, h, i, j, k, l
end
function NP.P(fn, ...)
  if type(fn) ~= "function" then return end
  return pchk(pcall(fn, ...))
end
function NP.copy(v)
  if type(v) ~= "table" then return v end
  local c = {}
  for k, x in pairs(v) do c[k] = NP.copy(x) end
  return c
end
function NP.now() return GetTime() end
ns.Mark("NextPress/Init")
AzerothMentor5NS.disk = "5.0.814"      -- the version of these files (Core/Lazy.lua: Disk)

-- NextPress 2.0.0 - Bug reporter: catches NextPress errors (its own pcalls and the global Lua error handler),
-- keeps them per game version, and builds a plain-text report you can copy out (Export). Also hosts the shared
-- copy/paste text window used by the rotation text editor, import and export.
local ns = AzerothMentor5NS
local NP = ns.NP
local B = { pending = {}, seen = {} }
NP.Bugs = B
local MAX = 60

local function store()
  local db = NP.db
  if not db then return nil end
  db.bugs = db.bugs or {}
  db.bugs[NP.FLAVOR] = db.bugs[NP.FLAVOR] or {}
  return db.bugs[NP.FLAVOR]
end

-- Record one problem. kind = "error" | "warning" | "user". Duplicates only raise the count.
function B.Add(kind, where, msg, stack)
  msg = tostring(msg or "?")
  local key = (where or "") .. "|" .. msg
  local list = store()
  if not list then
    if #B.pending < 30 then B.pending[#B.pending + 1] = { kind, where, msg, stack } end
    return
  end
  for _, e in ipairs(list) do
    if e.key == key then e.count = (e.count or 1) + 1; e.last = date("%Y-%m-%d %H:%M:%S"); return e end
  end
  local _, class = UnitClass("player")
  local e = {
    key = key, kind = kind or "error", where = where or "?", msg = msg, stack = stack and tostring(stack):sub(1, 900) or nil,
    count = 1, first = date("%Y-%m-%d %H:%M:%S"), last = date("%Y-%m-%d %H:%M:%S"),
    version = NP.VERSION, flavor = NP.FLAVOR, build = (select(2, GetBuildInfo())), iface = (select(4, GetBuildInfo())),
    class = class, spec = NP.Profiles and NP.Profiles.ActiveSpecKey and NP.Profiles.ActiveSpecKey() or "?",
  }
  table.insert(list, 1, e)
  while #list > MAX do table.remove(list) end
  if kind == "error" and not B.seen[key] then
    B.seen[key] = true
    ns.Err("nextpress " .. tostring(where), msg)
  end
  if NP.Minimap and NP.Minimap.Refresh then pcall(NP.Minimap.Refresh) end
  return e
end

function B.Flush()
  for _, p in ipairs(B.pending) do B.Add(p[1], p[2], p[3], p[4]) end
  wipe(B.pending)
  for _, m in ipairs(NP.pendingErrors or {}) do B.Add("error", "data", m) end
  NP.pendingErrors = nil
end

function B.Count() local l = store(); return l and #l or 0 end
function B.Clear() local l = store(); if l then wipe(l) end; wipe(B.seen) end

-- Run fn safely; on error, log it once (with where) and return nil.
function NP.Safe(where, fn, ...)
  local r = { pcall(fn, ...) }
  if r[1] then return (unpack or table.unpack)(r, 2, #r) end
  B.Add("error", where, r[2], debugstack and debugstack(2, 8, 0) or nil)
end

-- ===== Report text =====
function B.Report(includeSnapshot)
  local out = {}
  local function add(s) out[#out + 1] = s end
  add("NextPress bug report")
  add(("NextPress %s | %s | build %s | interface %s | %s"):format(NP.VERSION, NP.FLAVOR_NAME, tostring((select(2, GetBuildInfo()))),
    tostring((select(4, GetBuildInfo()))), date("%Y-%m-%d %H:%M")))
  local _, class = UnitClass("player")
  add(("Character: %s level %s | spec: %s | locale: %s"):format(tostring(class), tostring(UnitLevel("player")),
    NP.Profiles and NP.Profiles.ActiveSpecName and NP.Profiles.ActiveSpecName() or "?", tostring(GetLocale())))
  if includeSnapshot and NP.Snapshot then
    add("")
    add("-- What NextPress can read right now --")
    local ok, lines = pcall(NP.Snapshot)
    if ok and type(lines) == "table" then for _, l in ipairs(lines) do add(l) end else add("snapshot failed: " .. tostring(lines)) end
  end
  add("")
  local list = store() or {}
  add(("-- Problems (%d) --"):format(#list))
  if #list == 0 then add("none recorded") end
  for i, e in ipairs(list) do
    add(("%d) [%s] x%d  %s  (%s -> %s)  v%s %s"):format(i, e.kind, e.count or 1, e.where, e.first or "?", e.last or "?", e.version or "?", e.spec or ""))
    add("   " .. tostring(e.msg))
    if e.stack then for line in tostring(e.stack):gmatch("[^\n]+") do add("     " .. line) end end
  end
  return table.concat(out, "\n")
end

-- every text the addon shows goes to Mentor's copy window (click, Ctrl+C)
function NP.ShowText(title, text) ns.TestWin.Copy((title and (title .. "\n\n") or "") .. tostring(text or "")) end

ns.Mark("NextPress/Bugs")

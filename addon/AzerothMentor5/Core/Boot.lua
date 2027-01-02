-- Core/Boot: the namespace, the version, one error funnel, and the lazy loader for modules. Nothing here talks to the game's UI.
local _, ns = ...
ns.version = "5.0.852"
_G.AzerothMentor5NS = ns       -- load-on-demand companion folders read the shared table from here
ns.mods = ns.mods or {}      -- module bodies registered by name; loaded on first ns.Need(name)
ns.loaded = ns.loaded or {}
ns.errors = ns.errors or {}
ns.marks = ns.marks or {}    -- load marks: one per file, written at the END of each file (time and memory since the previous mark = that file's cost)
ns.t0 = (type(_G.debugprofilestop) == "function") and debugprofilestop() or 0
-- A companion folder's first file used to be charged for everything since the last core file (the rest of the game's addons, the loading screen). ns.MarkBase() is called
-- right before a folder loads, so each file is measured from the moment its own folder started. ns.MarkCosts() returns the real per-file cost (base marks are not listed).
function ns.MarkBase(name)
  local t = (type(_G.debugprofilestop) == "function") and debugprofilestop() or 0
  ns.marks[#ns.marks + 1] = { name = name or "(folder start)", t = t, mem = collectgarbage("count"), base = true }
end
local mcCache, mcN
function ns.MarkCosts()
  if mcCache and mcN == #ns.marks then return mcCache end      -- 5.0.788: the report asked for this list several times in one go; the answer only changes when a mark is added
  local out, prev = {}, nil
  for _, m in ipairs(ns.marks) do
    if not m.base then
      local t0 = prev and prev.t or ns.t0 or m.t; local m0 = prev and prev.mem or m.mem
      out[#out + 1] = { name = m.name, ms = math.max(0, m.t - t0), kb = m.mem - m0, at = m.t - (ns.t0 or 0), late = m.late }
    end
    prev = m
  end
  mcCache, mcN = out, #ns.marks
  return out
end
function ns.Mark(name)
  local t = (type(_G.debugprofilestop) == "function") and debugprofilestop() or 0
  ns.marks[#ns.marks + 1] = { name = name, t = t, mem = collectgarbage("count"), late = ns.loggedIn }
end

-- ns.Log("text"): the debug log (a ring of the last 400 lines). Does nothing (one flag test) unless logging is on (Dev tools > Troubleshoot mode or Debug log).
ns.logBuf = ns.logBuf or {}
function ns.Log(msg)
  if not ns.logOn then return end
  local L = ns.logBuf
  L[#L + 1] = ("%s  %s"):format((_G.date and date("%H:%M:%S")) or "?", tostring(msg))
  if #L > 400 then table.remove(L, 1) end
end

-- one place every caught error goes (the Dev window shows this list later)
function ns.Err(label, e)
  ns.errCount = (ns.errCount or 0) + 1
  local key = tostring(label) .. ": " .. tostring(e)
  local last = ns.errors[#ns.errors]
  if last and ns.errKey == key then ns.errRepeat = (ns.errRepeat or 1) + 1; ns.errors[#ns.errors] = ns.errBase .. " (x" .. ns.errRepeat .. ")"; return end   -- the same error again: one line with a count
  ns.errKey, ns.errRepeat = key, 1
  local n = #ns.errors + 1
  if n > 200 then table.remove(ns.errors, 1); n = 200 end
  ns.errBase = ("[%s] %s: %s"):format((_G.date and date("%H:%M:%S")) or "?", tostring(label), tostring(e))
  ns.errors[n] = ns.errBase
  ns.Log("ERROR " .. tostring(label) .. ": " .. tostring(e))
  if tostring(e):find("ran too long", 1, true) and ns.Ev and ns.Ev.Note then ns.Ev.Note("script ran too long in " .. tostring(label) .. ": " .. tostring(e):sub(1, 160)) end      -- kept, with the feature's name
  local x = rawget(ns, "Sender"); if x then pcall(x.OnError, "AzerothMentor5") end      -- 5.0.788 Share: may ask once whether reports may be sent
end

-- run f and funnel its error; returns ok, result
function ns.Try(label, f, ...)
  local ok, r = pcall(f, ...)
  if not ok then ns.Err(label, r) end
  return ok, r
end

-- register a lazy module body: ns.Lazy("items", function(ns) ... end); ns.Need("items") runs it once
function ns.Lazy(name, body) ns.mods[name] = body end
function ns.Need(name)
  if ns.loaded[name] then return true end
  local body = ns.mods[name]; if not body then return false end
  ns.loaded[name] = true
  local ok = ns.Try("load " .. name, body, ns)
  return ok
end

ns.Mark("Core/Boot")

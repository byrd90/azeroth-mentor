-- Share my data (ported from 4.6 Data/Share, read from the real 4.6 code, same AMSHARE1 format so tools/decode_share.py and tools/merge_sv.sh read it unchanged).
-- Packs what Mentor has collected (the collector file AzerothMentor5Data: mobs, loot, vendors, trainers, quests ...) plus your settings and a small snapshot of the character
-- into one block of text to copy and paste to the developer, instead of sending the saved-variables file. The game cannot send anything itself; you copy the text.
-- Debug mode (/am5 debug) is enough: a tester gathers data and shares it. Left out on purpose: realm name and gold. The character name can still appear in the debug report.
local ns = AzerothMentor5NS
local S = {}; ns.Share = S
local PART_RAW = 1500000     -- raw characters per part (about 25 to 45 thousand characters after packing)
local RESET = 65000          -- the LZW dictionary restarts after this many codes (the decoder does the same)
local ALPHA = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local B64 = {}; for i = 1, 64 do B64[i - 1] = ALPHA:sub(i, i) end
S.ALPHA = ALPHA
local function now() if _G.debugprofilestop then return _G.debugprofilestop() end return (os.clock and os.clock() or 0) * 1000 end
local fmt, sub, byte, floor, concat = string.format, string.sub, string.byte, math.floor, table.concat

-- ---------- compact Lua serialiser ----------
local function ident(k) return type(k) == "string" and k:match("^[%a_][%w_]*$") and not ({ ["and"] = 1, ["break"] = 1, ["do"] = 1, ["else"] = 1, ["elseif"] = 1, ["end"] = 1, ["false"] = 1, ["for"] = 1, ["function"] = 1, ["if"] = 1, ["in"] = 1, ["local"] = 1, ["nil"] = 1, ["not"] = 1, ["or"] = 1, ["repeat"] = 1, ["return"] = 1, ["then"] = 1, ["true"] = 1, ["until"] = 1, ["while"] = 1 })[k] end
local function str(s) return (fmt("%q", s):gsub("\\\n", "\\n"):gsub("\r", "\\r")) end
local function num(v)
  if v ~= v or v == math.huge or v == -math.huge then return "0" end
  if v == floor(v) and v > -2 ^ 52 and v < 2 ^ 52 then return fmt("%d", v) end
  return fmt("%.12g", v)
end
local function ser(v, out, depth, seen)
  local t = type(v)
  if t == "string" then out[#out + 1] = str(v)
  elseif t == "number" then out[#out + 1] = num(v)
  elseif t == "boolean" then out[#out + 1] = v and "true" or "false"
  elseif t == "table" then
    if seen[v] or depth > 14 then out[#out + 1] = "{}"; return end
    seen[v] = true
    out[#out + 1] = "{"
    local n = 0
    while v[n + 1] ~= nil do n = n + 1; ser(v[n], out, depth + 1, seen); out[#out + 1] = "," end
    for k, x in pairs(v) do
      local tk, tx = type(k), type(x)
      if (tx == "string" or tx == "number" or tx == "boolean" or tx == "table") and not (tk == "number" and k >= 1 and k <= n and k == floor(k)) then
        if ident(k) then out[#out + 1] = k .. "="
        elseif tk == "string" then out[#out + 1] = "[" .. str(k) .. "]="
        elseif tk == "number" then out[#out + 1] = "[" .. num(k) .. "]="
        else out[#out + 1] = nil end
        if ident(k) or tk == "string" or tk == "number" then ser(x, out, depth + 1, seen); out[#out + 1] = "," end
      end
    end
    out[#out + 1] = "}"
    seen[v] = nil
  else out[#out + 1] = "nil" end
end

-- ---------- LZW + base64-like packing (mirrored by tools/decode_share.py) ----------
local function adler(s)
  local a, b = 1, 0
  for i = 1, #s do a = (a + byte(s, i)) % 65521; b = (b + a) % 65521 end
  return b * 65536 + a
end
S.Adler = adler
-- compressor state: feed text in slices with Step(max chars); returns true when finished
local function newComp(text)
  return { s = text, i = 1, len = #text, w = "", dict = {}, k = 0, width = 9, limit = 512, acc = 0, nb = 0, out = {}, n = 0, pow = {} }
end
local function emit(c, code)
  c.acc = c.acc + code * 2 ^ c.nb; c.nb = c.nb + c.width; c.n = c.n + 1
  while c.nb >= 6 do local v = c.acc % 64; c.out[#c.out + 1] = B64[v]; c.acc = (c.acc - v) / 64; c.nb = c.nb - 6 end
end
local function advance(c)
  c.k = c.k + 1
  if c.k >= RESET then c.dict = {}; c.k = 0; c.width = 9; c.limit = 512
  elseif 256 + c.k >= c.limit then c.width = c.width + 1; c.limit = c.limit * 2 end
end
local function codeOf(c, w) if #w == 1 then return byte(w) end return c.dict[w] end
function S.Step(c, maxChars)
  local s, dict, w, last = c.s, c.dict, c.w, math.min(c.len, c.i + maxChars - 1)
  for i = c.i, last do
    local ch = sub(s, i, i)
    local wc = w .. ch
    if #wc == 1 or c.dict[wc] then w = wc
    else
      emit(c, codeOf(c, w))
      c.dict[wc] = 256 + c.k
      advance(c)
      w = ch
    end
  end
  c.w, c.i = w, last + 1
  if c.i > c.len then
    if c.w ~= "" then emit(c, codeOf(c, c.w)); c.w = "" end
    if c.nb > 0 then c.out[#c.out + 1] = B64[c.acc % 64]; c.acc, c.nb = 0, 0 end
    return true
  end
  return false
end
function S.Pack(text)   -- all at once (used by tests and tiny inputs)
  local c = newComp(text); S.Step(c, #text + 1); return concat(c.out), c.n
end

-- ---------- what goes in ----------
local function snapshot()
  local o = { v = ns.version, game = "forever", date = _G.date and _G.date("%Y-%m-%d %H:%M:%S") or "" }
  local function try(key, fn) local ok, r = pcall(fn); if ok and r ~= nil then o[key] = r end end
  try("build", function() local v, b, d, toc = _G.GetBuildInfo(); return { v, b, d, toc } end)
  try("locale", function() return _G.GetLocale() end)
  try("class", function() return select(2, _G.UnitClass("player")) end)
  try("race", function() return select(2, _G.UnitRace("player")) end)
  try("level", function() return _G.UnitLevel("player") end)
  try("faction", function() return (_G.UnitFactionGroup("player")) end)
  try("zone", function() return { _G.GetRealZoneText and _G.GetRealZoneText() or _G.GetZoneText(), _G.GetSubZoneText() } end)
  try("equipped", function()
    local t = {}
    for slot = 1, 19 do local l = _G.GetInventoryItemLink("player", slot); if l then t[slot] = tonumber(l:match("item:(%d+)")) or l end end
    return t
  end)
  try("skills", function()
    local t = {}
    for i = 1, tonumber(_G.GetNumSkillLines()) or 0 do local nm, hdr, _, rank, _, _, maxr = _G.GetSkillLineInfo(i); if nm and not hdr then t[nm] = { rank, maxr } end end
    return t
  end)
  try("addons", function()
    local t = {}
    local n = tonumber((_G.C_AddOns and _G.C_AddOns.GetNumAddOns or _G.GetNumAddOns)()) or 0
    for i = 1, n do
      local nm, loaded
      if _G.C_AddOns and _G.C_AddOns.GetAddOnInfo then local info = _G.C_AddOns.GetAddOnInfo(i); nm = type(info) == "table" and info.name or info; loaded = _G.C_AddOns.IsAddOnLoaded(i)
      else nm = _G.GetAddOnInfo(i); loaded = _G.IsAddOnLoaded(i) end
      if nm and loaded then t[#t + 1] = nm end
    end
    return t
  end)
  try("health", function() if ns.Debug and ns.Debug.Health then return ns.Debug.Health() end end)   -- the short health report rides along, so one paste carries both
  return o
end
-- the pieces, in the order they are written: name, value, keys to leave out. The collector file goes last (the merge tool reads it to the end of the file).
local function pieces()
  local list = {}
  list[#list + 1] = { "AMShare", snapshot() }
  list[#list + 1] = { "AzerothMentor5DB", rawget(_G, "AzerothMentor5DB") or {}, { shareLast = true, savedReports = true, reports = true, logBuf = true } }
  list[#list + 1] = { "AzerothMentor5Data", rawget(_G, "AzerothMentor5Data") }
  return list
end

-- ---------- time-sliced build (never freezes the game) ----------
-- a small frame runs the next slice on each screen update (steadier than chaining timers); tests replace S.After with their own queue
function S.After(fn) if _G.C_Timer and _G.C_Timer.After then _G.C_Timer.After(0.02, fn) else fn() end end   -- one slice per tick (no OnUpdate script); tests replace S.After with their own queue
local function after(fn) S.After(fn) end
function S.Build(onProgress, onDone, onFail)
  local step
  S.token = (S.token or 0) + 1; local token = S.token
  local jobs, buf = {}, {}
  for _, p in ipairs(pieces()) do
    local name, val, skip = p[1], p[2], p[3]
    if type(val) == "table" then
      jobs[#jobs + 1] = function() buf[#buf + 1] = name .. " = {" end
      local keys = {}; for k in pairs(val) do if not (skip and skip[k]) then keys[#keys + 1] = k end end
      table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
      for _, k in ipairs(keys) do
        jobs[#jobs + 1] = function()
          local out = {}
          if ident(k) then out[1] = k .. "=" elseif type(k) == "number" then out[1] = "[" .. num(k) .. "]=" else out[1] = "[" .. str(tostring(k)) .. "]=" end
          local x = val[k]
          ser(x, out, 1, { [val] = true }); out[#out + 1] = ","
          buf[#buf + 1] = concat(out)
        end
      end
      jobs[#jobs + 1] = function() buf[#buf + 1] = "}\n" end
    end
  end
  local ji, text, parts, comp, ci = 1, nil, {}, nil, 0
  local nparts
  local function step0()
    local t0 = now()
    if ji <= #jobs then
      while ji <= #jobs and now() - t0 < 8 do pcall(jobs[ji]); ji = ji + 1 end
      if onProgress then onProgress(("Reading what Mentor has learned: %.0f%%"):format(floor(ji * 100 / (#jobs + 1)))) end
      return after(step)
    end
    if not text then
      text = concat(buf); buf = nil
      nparts = math.max(1, math.ceil(#text / PART_RAW)); ci = 0
    end
    if not comp then
      ci = ci + 1
      if ci > nparts then
        if onDone then onDone(parts, #text) end
        return
      end
      local raw = sub(text, (ci - 1) * PART_RAW + 1, ci * PART_RAW)
      comp = newComp(raw); comp.raw = raw; comp.sum = adler(raw)
    end
    local fin = false
    while not fin and now() - t0 < 8 do fin = S.Step(comp, 1500) end
    if onProgress then onProgress(("Packing part %.0f of %.0f: %.0f%%"):format(ci, nparts, floor(comp.i * 100 / math.max(1, comp.len)))) end
    if fin then
      local data = concat(comp.out)
      local lines = {}
      for i = 1, #data, 120 do lines[#lines + 1] = sub(data, i, i + 119) end
      parts[ci] = "AMSHARE1 part=" .. fmt("%.0f", ci) .. "/" .. fmt("%.0f", nparts) .. " codes=" .. fmt("%.0f", comp.n) .. " len=" .. fmt("%.0f", comp.len) .. " sum=" .. fmt("%.0f", comp.sum) .. " reset=" .. fmt("%.0f", RESET) .. " v=" .. tostring(ns.version) .. " game=" .. tostring(ns.game) .. "\n" .. concat(lines, "\n") .. "\nAMEND"
      comp = nil
    end
    after(step)
  end
  step = function() if S.token ~= token then return end local ok, e = pcall(step0); if not ok then S.building = nil; if onFail then onFail(tostring(e)) end end end
  S.token = token
  after(step)
end

-- ---------- window: the copy window every other tool uses, with the packing progress shown in it ----------
function S.Open(what)
  if what == "health" then ns.TestWin.Copy(ns.Debug.Health()); return end   -- /am5 health: the errors and slow-frame report
  if _G.InCombatLockdown and _G.InCombatLockdown() then if ns.Say then ns.Say("Share my data after the fight, please.") end return end
  local C = ns.TestWin.Copy
  S.token = (S.token or 0) + 1
  local lastShown = 0
  C("Share my data: Mentor is packing what it has collected. This takes a few seconds and does not freeze the game.")
  local D = ns.Debug; if D and D.Progress then D.Progress("Sending data report"); D.ProgressMsg("Packing what Mentor collected ...") end
  S.Build(function(msg) if D and D.ProgressMsg then D.ProgressMsg(msg) end local t = now(); if t - lastShown > 700 then lastShown = t; C("Share my data: " .. msg) end end, function(parts)
    local text = concat(parts, "\n")
    if D and D.ProgressDone then D.ProgressDone("Ready. The copy window is open: click the box, Ctrl+A, Ctrl+C and paste all of it to the developer. The game cannot send it for you.") end
    C("-- Share my data (" .. tostring(ns.version) .. "): click this box, Ctrl+A, Ctrl+C and paste all of it to the developer. Nothing is sent by the game. Leave these lines in.\n" .. text)
  end, function(err) if D and D.ProgressDone then D.ProgressDone("Stopped with an error: " .. tostring(err):sub(1, 160), true) end C("Share my data stopped with an error. Copy this and send it to the developer:\n" .. tostring(err)); if ns.Err then pcall(ns.Err, "share", err) end end)
end
ns.Mark("Tools/Share")

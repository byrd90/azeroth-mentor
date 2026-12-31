-- Macro ranks (ported from the 4.6 MacroRanks): a macro that says "Frostbolt(Rank 3)" is moved up to the highest rank you know when you learn a new one.
-- Only macros whose name starts with "AM " are touched unless you turn on "my own macros too". Every change is logged (Macro ranks check). Never in combat.
local ns = AzerothMentor5NS
local R = {}
ns.MacroRanks = R
local S, A = ns.Settings, ns.Api
local function get(k) return S.Get("macroranks", k) end
local function db() AzerothMentor5DB.m = AzerothMentor5DB.m or {}; local d = AzerothMentor5DB.m.macroranks or {}; AzerothMentor5DB.m.macroranks = d; d.log = d.log or {}; return d end
local function say(t) if ns.Say then ns.Say(t) end end
-- highest known rank of each spell: { ["Frostbolt"] = 4 }
local spellNameRank, topId      -- defined below; R.Known asks them when the spellbook list gives nothing
local function scanBook()
  local out = {}
  if not (_G.GetNumSpellTabs and _G.GetSpellTabInfo and _G.GetSpellBookItemName) then return out end
  local tabs = A.Safe(_G.GetNumSpellTabs)
  if type(tabs) ~= "number" then return out end
  for t = 1, math.min(tabs, 12) do
    local _, _, off, n = A.Safe(_G.GetSpellTabInfo, t)
    if type(off) == "number" and type(n) == "number" then
      for i = off + 1, math.min(off + n, off + 300) do
        local nm, sub = A.Safe(_G.GetSpellBookItemName, i, "spell")
        if type(nm) == "string" then
          local r = type(sub) == "string" and tonumber(sub:match("(%d+)")) or nil
          if r and r > (out[nm] or 0) then out[nm] = r end
        end
      end
    end
  end
  -- 5.0.793: on this client the spellbook list can come back empty ("spells with ranks known: 0"), which switched the whole feature off.
  -- A name not in the list is asked from the game directly: the highest rank you know of that name.
  return out
end
function R.Known()
  local out = scanBook()
  return setmetatable(out, { __index = function(t, nm)
    if type(nm) ~= "string" or nm == "" then return nil end
    local id = topId and topId(nm); local r
    if id then local _, rk = spellNameRank(id); r = rk end
    rawset(t, nm, r or false)
    return r or false
  end })
end

-- rewrite every "Name(Rank N)" in a body whose Name has a higher known rank. Returns newBody, changedList
function R.Rewrite(body, known)
  local changed = {}
  local nb = body:gsub("([%a][%a%s':%-]*)%(Rank (%d+)%)", function(lead, num)
    -- the captured text may begin with "cast " etc.: find the longest tail that is a known spell
    local words, start = {}, 1
    for w in lead:gmatch("%S+") do words[#words + 1] = w end
    for s = 1, #words do
      local nm = table.concat(words, " ", s)
      local top = known[nm]
      if top then
        local cur = tonumber(num) or 0
        if top > cur then
          changed[#changed + 1] = nm .. " " .. cur .. " > " .. top
          return (s > 1 and (table.concat(words, " ", 1, s - 1) .. " ") or "") .. nm .. "(Rank " .. top .. ")"
        end
        return nil
      end
    end
    return nil
  end)
  return nb, changed
end


-- 5.0.270: the action bars. A spell on a bar stays at the rank it was put there at; learning a higher rank did not move it (the client does not on Forever).
-- When a spell's highest rank went up since the last look, every bar slot that holds a lower rank of it gets the new rank. Never in combat.
-- The first look after this arrives only remembers the ranks (nothing is moved); the "Fix bars now" button moves every lower rank at once.
spellNameRank = function(id)
  local C = _G.C_Spell
  local nm, sub
  if C and C.GetSpellInfo then local ok, inf = pcall(C.GetSpellInfo, id); if ok and type(inf) == "table" and not A.IsSecret(inf.name) then nm = inf.name end end
  if not nm and ns.Api.Old.GetSpellInfo then nm = A.Safe(ns.Api.Old.GetSpellInfo, id) end
  if C and C.GetSpellSubtext then sub = A.Safe(C.GetSpellSubtext, id) elseif _G.GetSpellSubtext then sub = A.Safe(_G.GetSpellSubtext, id) end
  return type(nm) == "string" and nm or nil, type(sub) == "string" and tonumber(sub:match("(%d+)")) or nil
end
topId = function(name)
  local C = _G.C_Spell
  if C and C.GetSpellInfo then local ok, inf = pcall(C.GetSpellInfo, name); if ok and type(inf) == "table" and not A.IsSecret(inf.spellID) then return tonumber(inf.spellID) end end
  if ns.Api.Old.GetSpellInfo then local _, _, _, _, _, _, id = A.Safe(ns.Api.Old.GetSpellInfo, name); if type(id) == "number" then return id end end
end
local function pickup(id)
  local C = _G.C_Spell
  if C and C.PickupSpell then return pcall(C.PickupSpell, id) end
  if _G.PickupSpell then return pcall(_G.PickupSpell, id) end
  return false
end
local barsPending
function R.Bars(force, show)
  if not ns.Modules.IsOn("macroranks") or (get("bars") == false and not force) then return 0 end
  if not (_G.GetActionInfo and _G.PlaceAction and _G.ClearCursor) then return 0 end
  if A.InCombat() then barsPending = true; return 0 end
  local known = R.Known()
  local d = db(); local first = d.seen == nil
  d.seen = d.seen or {}
  local moved = 0
  for slot = 1, 180 do
    local kind, id = A.Safe(_G.GetActionInfo, slot)
    if kind == "spell" and type(id) == "number" and not A.IsSecret(id) then
      local nm, rank = spellNameRank(id)
      local top = nm and known[nm]
      -- 5.0.792: when the game gives no rank number for a spell (its rank text was not loaded yet, or this client shows none), go by the spell itself:
      -- the highest rank you know of that name is a different spell than the one on the bar, and it changed since the last look
      local nid = nm and topId(nm)
      local byId = nm and nid and nid ~= id and not (rank and top) and (force or (not first and d.seenId and d.seenId[nm] and d.seenId[nm] ~= nid))
      if nm and ((rank and top and top > rank and (force or (not first and (d.seen[nm] or top) < top))) or byId) then
        local _, nrank; if nid then _, nrank = spellNameRank(nid) end
        if byId and not rank then rank = 0 end
        if byId and not nrank then nrank = (rank or 0) + 1 end
        if nid and nid ~= id and nrank and nrank > rank then
          _G.ClearCursor()
          if pickup(nid) then
            A.Safe(_G.PlaceAction, slot)
            local k2, i2 = A.Safe(_G.GetActionInfo, slot)
            _G.ClearCursor()
            if k2 == "spell" and i2 == nid then
              moved = moved + 1
              local log = d.log
              table.insert(log, 1, (date and date("%m/%d %H:%M") or "") .. " bar slot " .. slot .. ": " .. nm .. " " .. (byId and ("spell " .. id .. " > " .. nid) or (rank .. " > " .. nrank)))
              while #log > 20 do table.remove(log) end
            else
              table.insert(d.log, 1, (date and date("%m/%d %H:%M") or "") .. " bar slot " .. slot .. ": could not place " .. nm .. " rank " .. tostring(nrank))
            end
          end
          _G.ClearCursor()
        end
      end
    end
  end
  for nm, top in pairs(known) do if top then d.seen[nm] = top end end
  d.seenId = d.seenId or {}      -- the highest known spell of every name on the bars, for spells without a rank number
  for slot = 1, 180 do
    local kind, id = A.Safe(_G.GetActionInfo, slot)
    if kind == "spell" and type(id) == "number" and not A.IsSecret(id) then local nm = spellNameRank(id); local nid = nm and topId(nm); if nm and nid then d.seenId[nm] = nid end end
  end
  if moved > 0 then say(moved == 1 and "One action bar spell moved up to the rank you just learned." or (moved .. " action bar spells moved up to the ranks you just learned.")) end
  if moved == 0 and show then say("Your action bars already hold the highest ranks you know.") end
  return moved
end

local pending
function R.Update(show)
  if not ns.Modules.IsOn("macroranks") or get("auto") == false then return 0 end
  if not (_G.GetMacroInfo and _G.GetMacroBody and _G.EditMacro) then return 0 end
  if A.InCombat() then pending = true; return 0 end
  local known = R.Known()
  local fixed, na, nc = 0, 0, 0
  if _G.GetNumMacros then na, nc = _G.GetNumMacros() end
  local maxA = _G.MAX_ACCOUNT_MACROS or 120
  local slots = {}
  for i = 1, (na or 0) do slots[#slots + 1] = i end
  for i = 1, (nc or 0) do slots[#slots + 1] = maxA + i end
  for _, idx in ipairs(slots) do
    local name = A.Safe(_G.GetMacroInfo, idx)
    if type(name) == "string" and (get("all") == true or name:sub(1, 3) == "AM ") then
      local body = A.Safe(_G.GetMacroBody, idx)
      if type(body) == "string" and body:find("(Rank ", 1, true) then
        local nb, ch = R.Rewrite(body, known)
        if #ch > 0 and nb ~= body then
          A.Safe(_G.EditMacro, idx, name, nil, nb)
          fixed = fixed + 1
          local log = db().log
          table.insert(log, 1, (date and date("%m/%d %H:%M") or "") .. " " .. name .. ": " .. table.concat(ch, ", "))
          while #log > 20 do table.remove(log) end
          say("Macro " .. name .. " now uses the new rank: " .. table.concat(ch, ", ") .. ".")
        end
      end
    end
  end
  if fixed == 0 and show then say("All your macro ranks are already the highest you know.") end
  return fixed
end
local function queue()
  if R.q then return end
  R.q = true
  ns.Sched.After(2, function() R.q = nil; R.Update(); R.Bars() end)
end
function R.OnLogin()
  ns.Ev.On("SPELLS_CHANGED", "macroranks", queue)
  ns.Ev.On("LEARNED_SPELL_IN_TAB", "macroranks", queue)
  ns.Ev.On("PLAYER_LEVEL_UP", "macroranks", queue)
  ns.Ev.On("PLAYER_REGEN_ENABLED", "macroranks", function() if pending or barsPending then pending = nil; barsPending = nil; queue() end end)
  ns.Sched.After(3, function() R.Update(); R.Bars() end)
end
function R.Status()
  local known = R.Known(); local n = 0; for _ in pairs(known) do n = n + 1 end      -- 0 here means the spellbook list is empty on this client; ranks are then asked per spell
  local L = { ("macro ranks: auto %s, my own macros too %s, spells in the spellbook list: %d (0 = this client gives no list; ranks are asked per spell)"):format(tostring(get("auto") ~= false), tostring(get("all") == true), n) }
  local nm = 0
  for i = 1, (select(1, _G.GetNumMacros and _G.GetNumMacros()) or 0) + 0 do nm = nm + 1 end
  L[#L + 1] = ("action bars: move spells to new ranks %s, ranks remembered %s"):format(tostring(get("bars") ~= false), tostring(db().seen ~= nil))
  -- 5.0.792: what the check sees on the bars, so a spell that did not move shows why
  local bars, shown = 0, 0
  if _G.GetActionInfo then for slot = 1, 180 do
    local kind, id = A.Safe(_G.GetActionInfo, slot)
    if kind == "spell" and type(id) == "number" and not A.IsSecret(id) then
      bars = bars + 1
      local nm, rank = spellNameRank(id); local top = nm and known[nm]; local nid = nm and topId(nm)
      if nm and ((rank and top and top > rank) or (nid and nid ~= id)) and shown < 30 then
        shown = shown + 1
        L[#L + 1] = ("  slot %d: %s  bar rank %s (spell %d)  highest known rank %s (spell %s)  remembered %s"):format(slot, nm, tostring(rank), id, tostring(top or "?"), tostring(nid), tostring(db().seen and db().seen[nm]))
      end
    end
  end end
  L[#L + 1] = ("bar spells: %d, of them behind the highest rank you know: %d (listed above). Fix bars now moves them."):format(bars, shown)
  L[#L + 1] = "recent changes (macros and bars):"
  for _, l in ipairs(db().log) do L[#L + 1] = "  " .. l end
  if #db().log == 0 then L[#L + 1] = "  none yet" end
  return table.concat(L, "\n")
end
function R.Preview()
  ns.Preview.Show("macroranks", "Macro ranks preview", function(p)
    p:Box(0, 0, 250, 52, .08, .08, .1, .95)
    p:Text(8, 6, "AM Frost", 1, .82, 0); p:Text(8, 22, "/cast Frostbolt(Rank 3)", .66, .68, .72); p:Text(8, 36, "learned rank 4  >  /cast Frostbolt(Rank 4)", .5, 1, .5)
  end)
end
S.Define("macroranks", {
  { key = "auto", default = true, kind = "check", label = "Macros", tip = "Keep spell ranks in my macros current. When you learn a higher rank, a macro that names the older rank is moved up. Never in combat.", tab = "Macros", preview = true },
  { key = "bars", default = true, kind = "check", label = "Action bars", tip = "Move my action bar spells to the new rank. When you learn a higher rank of a spell that sits on an action bar, that button gets the new rank. Never in combat. A spell you put on a bar at a lower rank on purpose is moved too, only when a new rank is learned.", tab = "Macros", preview = true },
  { key = "all", default = false, kind = "check", label = "All macros", tip = "Also touch my own macros (not only ones named AM ...). Off by default so your hand-written macros are never changed.", tab = "Macros" },
})
ns.Mark("Helpers/MacroRanks")

-- Tracking: keeps your minimap tracking (Find Herbs, Find Minerals, Find Treasure, Track Humanoids...) on. Dying, releasing and coming back removes it;
-- Mentor remembers what was on while you were alive and turns it back on a moment after you are alive again (and after a login or reload).
-- Turning tracking off yourself is respected: it is only restored when it vanished with your death or a loading screen, never right after you cancelled it.
-- Only the game's own tracking call is used (the same one the minimap menu uses), never in combat or while dead. Stored in AzerothMentor5DB.m.tracking.
local ns = AzerothMentor5NS
local T = {}
ns.Tracking = T
local S, A = ns.Settings, ns.Api
local function get(k) return S.Get("tracking", k) end
local function db() AzerothMentor5DB.m = AzerothMentor5DB.m or {}; local d = AzerothMentor5DB.m.tracking or {}; AzerothMentor5DB.m.tracking = d; d.last = d.last or {}; return d end

-- the game's tracking list, whichever form this client has: { { index, name, icon, active } ... }
local function list()
  local out = {}
  local CM = _G.C_Minimap
  if CM and CM.GetNumTrackingTypes and CM.GetTrackingInfo then
    local n = tonumber((A.Safe(CM.GetNumTrackingTypes))) or 0
    for i = 1, n do
      local r = A.Safe(CM.GetTrackingInfo, i)
      if type(r) == "table" and type(r.name) == "string" then out[#out + 1] = { i = i, name = r.name, icon = r.texture, active = r.active == true, modern = true } end
    end
  elseif _G.GetNumTrackingTypes and _G.GetTrackingInfo then
    local n = tonumber((A.Safe(_G.GetNumTrackingTypes))) or 0
    for i = 1, n do
      local name, icon, active = A.Safe(_G.GetTrackingInfo, i)
      if type(name) == "string" then out[#out + 1] = { i = i, name = name, icon = icon, active = active == true or active == 1 } end
    end
  end
  return out
end
local function setOn(e)
  if e.modern and _G.C_Minimap and _G.C_Minimap.SetTracking then return pcall(_G.C_Minimap.SetTracking, e.i, true) end
  if _G.SetTracking then return pcall(_G.SetTracking, e.i, true) end
  return false
end
local function activeNames() local o = {}; for _, e in ipairs(list()) do if e.active then o[#o + 1] = e.name end end; return o end

local guard = 0    -- until this time a "tracking is empty" reading is a death or loading screen, not you turning it off
local function dead() return A.Yes(_G.UnitIsDeadOrGhost, "player") end
local function now() return _G.GetTime and GetTime() or 0 end

local pending
function T.Restore()
  pending = nil
  if not get("keep") or dead() then return end
  if A.InCombat() then pending = true; return end
  local want = db().last; if #want == 0 then return end
  local have = {}; for _, n in ipairs(activeNames()) do have[n] = true end
  local lst = list()
  for _, n in ipairs(want) do
    if not have[n] then
      for _, e in ipairs(lst) do
        if e.name == n and not e.active then local ok = setOn(e); db().lastTry = n .. (ok and " (asked)" or " (the game would not)"); break end
      end
    end
  end
end
local function soon(sec) ns.Sched.After(sec, T.Restore) end

-- remember what is on while you are alive and settled
local function note()
  if dead() or now() < guard then return end
  local names = activeNames()
  if #list() == 0 then return end        -- the list is not there yet
  db().last = names
end

-- ---------- Swap (5.0.686): Find Herbs and Find Minerals in turn, for a character that has both ----------
-- The game shows only one of them at a time. While you travel, Mentor changes over every few seconds, so you see both. It uses the game's own tracking call, never in a fight, while you cast,
-- are dead, resting, or have a window open that a cast would close. It only runs while one of the two is on; pick any other tracking and it stops by itself.
local PAIR = { "Find Herbs", "Find Minerals" }
local swapN, lacks = 0, 0
local function busyNow()
  if A.InCombat() or dead() or A.Yes(_G.IsResting) or A.Yes(_G.UnitOnTaxi, "player") then return true end
  if A.Safe(_G.UnitCastingInfo, "player") or A.Safe(_G.UnitChannelInfo, "player") then return true end
  for _, n in ipairs({ "LootFrame", "MerchantFrame", "MailFrame", "GossipFrame", "QuestFrame", "BankFrame", "TradeFrame", "AuctionHouseFrame", "AuctionFrame" }) do local f = _G[n]; if type(f) == "table" and f.IsShown and A.Yes(f.IsShown, f) then return true end end
  local v = A.Num(A.Safe(_G.GetUnitSpeed, "player")); return not (v and v > 0)
end
-- 5.0.717: the change Mentor makes itself is not news. Mentor's own buff lines leave it out (CombatText asks T.Quiet), and when the game writes those lines itself, its text looks away for a second.
local swapAt, held = -99, false
function T.Quiet(name) return (name == PAIR[1] or name == PAIR[2]) and now() - swapAt < 2.5 end
local function hush()
  swapAt = now()
  local C, CT = _G.CombatText, ns.CombatText
  if held or type(C) ~= "table" or not C.UnregisterEvent or not C.IsEventRegistered then return end
  if CT and CT.GameShows and CT.GameShows("floatingCombatTextAuras_v2") == false then return end      -- the game writes no buff lines: nothing to hold back
  if A.Yes(C.IsEventRegistered, C, "COMBAT_TEXT_UPDATE") then
    held = pcall(C.UnregisterEvent, C, "COMBAT_TEXT_UPDATE")
    if held then
      local function back() if held then held = false; pcall(C.RegisterEvent, C, "COMBAT_TEXT_UPDATE"); ns.Ev.Off("PLAYER_REGEN_DISABLED", "trackhush") end end
      ns.Ev.On("PLAYER_REGEN_DISABLED", "trackhush", back); ns.Sched.After(1, back)      -- a fight starts: the text is back at once
    end
  end
end
function T.Swap()
  if busyNow() then return end
  local a, b; for _, e in ipairs(list()) do if e.name == PAIR[1] then a = e elseif e.name == PAIR[2] then b = e end end
  if not (a and b) then lacks = lacks + 1; if lacks >= 5 then ns.Sched.Stop("trackswap") end return end      -- this character does not have both: stop looking until the next login
  lacks = 0; if a.active == b.active then return end      -- exactly one of them on
  hush(); local ok = setOn(a.active and b or a); if ok then swapN = swapN + 1 end
end
function T.SwapApply()
  if ns.Modules.IsOn("tracking") and get("swap") == true then ns.Sched.Every("trackswap", tonumber(get("swapSecs")) or 6, T.Swap) else ns.Sched.Stop("trackswap") end
end
function T.OnLogin()
  T.SwapApply()
  guard = now() + 8
  soon(3)
  for _, ev in ipairs({ "PLAYER_UNGHOST", "PLAYER_ALIVE", "PLAYER_ENTERING_WORLD" }) do
    ns.Ev.On(ev, "tracking", function() guard = now() + 8; soon(2.5) end)
  end
  ns.Ev.On("PLAYER_DEAD", "tracking", function() guard = now() + 3600 end)    -- while dead nothing is recorded (a ghost has no tracking)
  ns.Ev.On("PLAYER_REGEN_ENABLED", "tracking", function() if pending then soon(1) end end)
  ns.Ev.On("MINIMAP_UPDATE_TRACKING", "tracking", function() ns.Sched.After(.5, note) end)
end

function T.Report()
  local L = { "Tracking check", "keep: " .. tostring(get("keep")), "tracking list found: " .. #list() .. " (" .. ((_G.C_Minimap and _G.C_Minimap.GetNumTrackingTypes) and "C_Minimap" or (_G.GetNumTrackingTypes and "GetNumTrackingTypes" or "none")) .. ")",
    "SetTracking: " .. ((_G.C_Minimap and _G.C_Minimap.SetTracking) and "C_Minimap.SetTracking" or (_G.SetTracking and "SetTracking" or "none")),
    "on now: " .. (#activeNames() > 0 and table.concat(activeNames(), ", ") or "nothing"), "swap: " .. tostring(get("swap")) .. ", changed over " .. swapN .. " times", "remembered: " .. (#db().last > 0 and table.concat(db().last, ", ") or "nothing"), "last try: " .. tostring(db().lastTry or "none") }
  for _, e in ipairs(list()) do L[#L + 1] = ("  %d %s%s"):format(e.i, e.name, e.active and "  (on)" or "") end
  return table.concat(L, "\n")
end

S.Define("tracking", {
  { key = "keep", default = true, kind = "check", label = "Keep tracking on", tip = "AUTOMATIC: after you die and come back, after a login or reload, Mentor turns your tracking (Find Herbs, Find Minerals, Find Treasure, Track Humanoids...) back on. If you turn tracking off yourself it stays off. Never in combat.", tab = "Tracking" },
  { key = "swap", default = true, kind = "check", label = "Swap", tip = "AUTOMATIC: for a character with both Herbalism and Mining. While you travel, Mentor changes between Find Herbs and Find Minerals every few seconds, so you see both on the minimap. Not in a fight, in town, while casting or with a window open.", tab = "Swap" },
  { key = "swapSecs", default = 6, kind = "slider", min = 3, max = 20, step = 1, label = "Seconds", tip = "How long each one stays on before the other takes over.", tab = "Swap" },
})
S.OnChange("tracking", "tracking", T.SwapApply)
ns.Mark("Extras/Tracking")
